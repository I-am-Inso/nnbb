[CmdletBinding()]
param(
    [string]$ExtractRoot = 'D:\NNB_Extract\split_assetPackInstallTime',
    [string]$OutputRoot = 'D:\NNB_Extract\NNB_Minimap_Patch_Preparation'
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ExpectedGdcSha256 = '5851F1D52BA78B4160F4AF4F6AB40B01BD80DD4D076C879D09977F1BDE8A6F66'
$GdreVersion = 'v2.7.4'
$GdreUrl = 'https://github.com/GDRETools/gdsdecomp/releases/download/v2.7.4/GDRE_tools-v2.7.4-windows.zip'
$ExpectedGdreZipSha256 = 'AF24C563EEE501EFFB194D83595DE64696C32547B2246034DBFB891A24BFA0AD'
$PatcherUrl = 'https://raw.githubusercontent.com/I-am-Inso/nnbb/c55cc02b9befbdfc2529c6e5db984ed42d20dd6c/research/patches/patch_full_minimap.py'

function Write-Stage([string]$Message) {
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

try {
    Write-Stage 'Check fresh original asset'
    $GdcPath = Join-Path $ExtractRoot 'assets\scenes\DungeonFloorView.gdc'
    if (-not (Test-Path -LiteralPath $GdcPath -PathType Leaf)) {
        throw "Не найден исходный файл: $GdcPath"
    }
    $OriginalGdcHash = (Get-FileHash -LiteralPath $GdcPath -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($OriginalGdcHash -ne $ExpectedGdcSha256) {
        throw "SHA-256 DungeonFloorView.gdc не совпадает с зафиксированной свежей базой. Ожидалось $ExpectedGdcSha256, получено $OriginalGdcHash. Ничего не изменено."
    }
    Write-Host "Оригинальный GDC подтверждён: $OriginalGdcHash" -ForegroundColor Green

    Write-Stage 'Check Python'
    $PythonLauncher = Get-Command 'py.exe' -ErrorAction SilentlyContinue
    if (-not $PythonLauncher) {
        throw 'Не найден Python Launcher (py.exe). Установи Python 3 и повтори запуск; исходные файлы не затронуты.'
    }
    & $PythonLauncher.Source -3 --version
    if ($LASTEXITCODE -ne 0) { throw 'Python 3 не запускается через py -3.' }

    $Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $WorkDir = Join-Path $OutputRoot $Stamp
    $ToolsDir = Join-Path $WorkDir 'tools'
    $RecoveredDir = Join-Path $WorkDir 'decompiled'
    $PatchedDir = Join-Path $WorkDir 'patched'
    New-Item -ItemType Directory -Force -Path $ToolsDir, $RecoveredDir, $PatchedDir | Out-Null

    Write-Stage 'Download and verify GDRETools'
    $GdreZip = Join-Path $ToolsDir 'GDRE_tools-v2.7.4-windows.zip'
    Invoke-WebRequest -Uri $GdreUrl -OutFile $GdreZip -UseBasicParsing
    $GdreZipHash = (Get-FileHash -LiteralPath $GdreZip -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($GdreZipHash -ne $ExpectedGdreZipSha256) {
        throw "Контрольная сумма GDRETools не совпала. Ожидалось $ExpectedGdreZipSha256, получено $GdreZipHash."
    }
    Expand-Archive -LiteralPath $GdreZip -DestinationPath $ToolsDir -Force
    $GdreExe = Get-ChildItem -LiteralPath $ToolsDir -Filter '*gdre*tools*.exe' -File -Recurse | Select-Object -First 1
    if (-not $GdreExe) {
        $GdreExe = Get-ChildItem -LiteralPath $ToolsDir -Filter '*.exe' -File -Recurse | Select-Object -First 1
    }
    if (-not $GdreExe) { throw 'В архиве GDRETools не найден исполняемый файл.' }
    Write-Host "GDRETools: $($GdreExe.FullName)"
    & $GdreExe.FullName --version
    if ($LASTEXITCODE -ne 0) { throw 'GDRETools не запустился.' }

    Write-Stage 'Decompile only the target GDScript'
    $DecompileLog = Join-Path $WorkDir 'decompile.log'
    & $GdreExe.FullName --headless "--decompile=$GdcPath" --bytecode=4.5.0 "--output=$RecoveredDir" *> $DecompileLog
    $DecompileExitCode = $LASTEXITCODE
    if ($DecompileExitCode -ne 0) {
        Get-Content -LiteralPath $DecompileLog -Tail 80 | Write-Host
        throw "GDRETools завершился с кодом $DecompileExitCode."
    }
    $RecoveredSources = @(Get-ChildItem -LiteralPath $RecoveredDir -Filter 'DungeonFloorView.gd' -File -Recurse)
    if ($RecoveredSources.Count -ne 1) {
        Get-Content -LiteralPath $DecompileLog -Tail 80 | Write-Host
        throw "Ожидался один DungeonFloorView.gd, найдено: $($RecoveredSources.Count)."
    }
    $RecoveredSource = $RecoveredSources[0].FullName
    $RecoveredSourceHashBefore = (Get-FileHash -LiteralPath $RecoveredSource -Algorithm SHA256).Hash.ToUpperInvariant()

    Write-Stage 'Download the reviewed patcher'
    $PatcherPath = Join-Path $ToolsDir 'patch_full_minimap.py'
    Invoke-WebRequest -Uri $PatcherUrl -OutFile $PatcherPath -UseBasicParsing
    $PatchedSource = Join-Path $PatchedDir 'DungeonFloorView.gd'
    $PatchLog = Join-Path $WorkDir 'patch.log'
    & $PythonLauncher.Source -3 $PatcherPath $RecoveredSource $PatchedSource --diff *> $PatchLog
    $PatchExitCode = $LASTEXITCODE
    if ($PatchExitCode -ne 0 -or -not (Test-Path -LiteralPath $PatchedSource -PathType Leaf)) {
        Get-Content -LiteralPath $PatchLog -Tail 100 | Write-Host
        throw "Патчер остановился с кодом $PatchExitCode. Свежий исходник не изменён."
    }

    $RecoveredSourceHashAfter = (Get-FileHash -LiteralPath $RecoveredSource -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($RecoveredSourceHashBefore -ne $RecoveredSourceHashAfter) {
        throw 'Контрольная сумма восстановленного исходника изменилась. Проверка целостности не пройдена.'
    }
    $PatchedSourceHash = (Get-FileHash -LiteralPath $PatchedSource -Algorithm SHA256).Hash.ToUpperInvariant()

    $Report = @(
        'No Name Below — full minimap source preparation',
        "Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss K')",
        "Original GDC: $GdcPath",
        "Original GDC SHA256: $OriginalGdcHash",
        "GDRETools: $GdreVersion",
        "GDRETools ZIP SHA256: $GdreZipHash",
        "Recovered source: $RecoveredSource",
        "Recovered source SHA256: $RecoveredSourceHashBefore",
        "Patched source: $PatchedSource",
        "Patched source SHA256: $PatchedSourceHash",
        'Original GDC and recovered source were not modified.',
        'No APK was built, repacked, signed, installed, or changed.'
    )
    $ReportPath = Join-Path $WorkDir 'REPORT.txt'
    $Report | Set-Content -LiteralPath $ReportPath -Encoding UTF8

    Write-Stage 'Preparation completed'
    Write-Host "Патчированный исходник: $PatchedSource" -ForegroundColor Green
    Write-Host "Отчёт: $ReportPath" -ForegroundColor Green
    Write-Host "SHA-256 patched source: $PatchedSourceHash"
    Write-Host 'APK не собирался. Следующий этап — отдельная проверка/компиляция GDScript.' -ForegroundColor Yellow
}
catch {
    Write-Host "`nОШИБКА: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
