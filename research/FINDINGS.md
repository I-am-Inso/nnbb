# Результаты исследования

Последнее обновление: 2026-12-26

## 1. Формат и структура проекта

### Подтверждено

- Игра использует **Godot Engine**.
- В дереве репозитория обнаружено около 20 525 файлов.
- Инвентаризация расширений дала ориентировочно:
  - 6 470 файлов `.ctex` — импортированные текстурные ресурсы Godot;
  - 8 866 файлов импорта/служебных данных;
  - 252 файла `.gdc` — скомпилированные GDScript;
  - 55 файлов `.scn` — сцены Godot;
  - 80 файлов `.gdshader` — текстовые шейдеры;
  - 72 файла `.json`.
- Основные исследовательские материалы находятся в `assets/scenes/`, `assets/assets/shaders/` и `assets/ci/`.

## 2. Мини-карта

Файл: [assets/assets/shaders/dungeon_minimap.gdshader](../assets/assets/shaders/dungeon_minimap.gdshader)

### Подтверждено содержимым шейдера

Шейдер описывает текстуру карты, где один texel соответствует одной клетке плюс пустая рамка:

- **R** — размеченный пол (mapped floor);
- **G** — размеченная стена (mapped wall);
- **B** — текущая видимость (current sight);
- **A** — состояние seen/sketched: 1.0 означает увиденную область, около 0.43 — предварительно намеченную.

В шейдере указано, что линейная фильтрация превращает сетку клеток в сглаженные контуры; порог 0.5 используется как край стены/пола. Есть uniforms `map_tex`, `prev_tex`, `tex_size`, `view_origin`, `px_per_tile`, `reveal`, `hero_pos`, `stairs_pos`.

Комментарий шейдера прямо ссылается на `DungeonFloorView.get_minimap_snapshot`. Это наиболее перспективная точка входа для дальнейшего исследования.

### Практический вывод

Мини-карта, вероятно, строится не только из готовой картинки: шейдер получает структурированную текстуру клеток и отдельно данные о герое, лестнице, видимости и предварительной разметке. Если удастся понять, как создаётся snapshot, можно уйти от ненадёжного распознавания мини-карты по цветам и контурам на скриншоте.

### Пока не подтверждено

- Можно ли получить `map_tex`/snapshot извне во время работы игры.
- Как именно `get_minimap_snapshot` формирует и упаковывает данные.
- Координатная система, ориентация осей и точное соответствие texel ↔ клетка игрового поля.
- Как отличить обычную закрытую дверь, запертую дверь и неизвестную область только по snapshot.
- Доступен ли снимок через Android/Godot runtime без модификации APK.

## 3. Генерация подземелий

Важные скомпилированные скрипты:

- `assets/scenes/DungeonFloorGenerator.gdc`
- `assets/scenes/DungeonFloorGenerator/AlgorithmRoomsAndMazes.gdc`
- `assets/scenes/DungeonFloorGenerator/RoomBlueprints.gdc`
- `assets/scenes/DungeonFloorGenerator/PostProcess.gdc`
- `assets/scenes/DungeonFloorGenerator/Visibility.gdc`

Их алгоритмы пока не подтверждены чтением исходного GDScript: файлы бинарные.

## 4. Данные подземелий

Файл: [assets/ci/content_snapshot.json](../assets/ci/content_snapshot.json)

### Подтверждено структурой JSON

- Содержит массив `dungeons` с данными о 22 подземельях.
- Есть параметры топологии, боссов, вероятностей сундуков/секретов, числа противников по слоям, профилей планировки, enemy IDs и `meta_map_template`.
- Встречаются топологии: `spiral`, `switchback`, `hub_spoke`, `bowtie`, `ring`, `y_fork`.
- `layout_profile` содержит параметры размеров комнат, промежутков, шаблонов комнат, shortcut count и долей вытянутых комнат/аспектов.

### Ограничение

`assets/ci/content_snapshot.json` лежит в папке `ci`. Его нельзя автоматически считать исчерпывающим описанием живой генерации каждого этажа. Нужна сверка с логикой `DungeonFloorGenerator.gdc`.

### Важное различие

`meta_map_template` выглядит как шаблон мета-прогресса между комнатами/узлами, а не как реальная клеточная карта текущего этажа. Не использовать его как координатную карту уровня без подтверждения.

## 5. Шаблоны комнат

Файл: [assets/ci/room_templates.json](../assets/ci/room_templates.json)

В файле есть ASCII-схемы и легенда клеток, в том числе `#` wall, `.` floor, `H` hero spawn, `S` stairs, `B` boss, `A` altar. Присутствуют шаблоны combat room, elite arena, event corridor, shop chamber, blacksmith workshop, fountain grotto, treasure vault и boss chamber.

Это CI/reference-данные. Пока не доказано, что все live-комнаты создаются ровно по этим схемам.

## 6. Прочие игровые подсистемы

Найдены имена ресурсов/сцен и таблицы для врагов, навыков, предметов, рецептов, экономики, наград и достижений. Для текущей цели навигации их исследование имеет более низкий приоритет.

## 7. Статус декомпиляции

На момент последней проверки в доступной истории нет подтверждения, что исходники GDScript из `.gdc` уже были получены. Файлы `.gdc` из GitHub не читаются как UTF-8 исходники. Это бинарные данные; случайные печатные последовательности внутри бинарного содержимого не являются декомпиляцией.

Предложенный инструмент: [GDRETools/gdsdecomp](https://github.com/GDRETools/gdsdecomp). Следующий этап — восстановить проект/декомпилировать отдельные GDC и сохранить результаты отдельно от оригинальных файлов.

## 8. Уточнение формата GDC по бинарным заголовкам

### Подтверждено

Проверены первые байты нескольких ключевых файлов `.gdc` (включая `DungeonFloorView.gdc`, `DungeonMinimap.gdc`, `Visibility.gdc`, `RoomBlueprints.gdc`, `AlgorithmRoomsAndMazes.gdc`, `ChestPresentation.gdc`, `TreasureDoorPresentation.gdc`). У всех просмотренных файлов начало имеет структуру:

- ASCII-сигнатура `GDSC`;
- байт версии/формата (в просмотренных файлах — `0x65`);
- 4-байтовое поле размера;
- сигнатура Zstandard frame `28 B5 2F FD`.

Это подтверждает, что файлы упакованы в бинарный контейнер с Zstandard-сжатием. Это не читаемый исходник, но и оснований объявлять содержимое зашифрованным пока нет. Для восстановления нужен корректный парсер GDSC/Godot bytecode, а не простое открытие файла как текста.

### Подтверждение исходных путей скриптов

Файлы `.gd.remap` связывают имена исходных скриптов с соответствующими скомпилированными файлами, например:

- `assets/scenes/DungeonFloorView.gd.remap` → `res://scenes/DungeonFloorView.gdc`;
- `assets/scenes/DungeonMinimap.gd.remap` → `res://scenes/DungeonMinimap.gdc`;
- `assets/scenes/ChestPresentation.gd.remap` → `res://scenes/ChestPresentation.gdc`;
- `assets/scenes/TreasureDoorPresentation.gd.remap` → `res://scenes/TreasureDoorPresentation.gdc`.

## 9. Текстуры дверей и сундуков

Найдены исходные логические пути текстур и их Godot import metadata:

- `assets/assets/textures/props/door_closed.png.import`;
- `assets/assets/textures/props/door_locked.png.import`;
- `assets/assets/textures/props/door_open.png.import`;
- `assets/assets/textures/props/chest_closed.png.import`;
- `assets/assets/textures/props/chest_opened.png.import`.

Import-файлы указывают на импортированные ресурсы в `assets/.godot/imported/*.ctex`. Для нескольких дверных состояний также найдены отдельные dungeon-specific варианты: `door_closed`, `door_locked`, `door_open` внутри `assets/assets/textures/props/dungeon_<id>/`. Это подтверждает, что визуальные варианты дверей могут отличаться по подземельям.

В дереве проверены соответствующие пути PNG: в текущем снимке репозитория видны `.import`-метаданные и сгенерированные `.ctex`, но не сами исходные PNG по этим путям. Для просмотра изображений потребуется извлечь/конвертировать импортированные CTEX или восстановить оригинальные ассеты из исходного пакета.

## 10. Что именно загружено в репозиторий

По рекурсивному дереву `main` на 2026-12-26:

- В репозитории есть извлечённая структура Android APK и папка `assets/` с Godot-ресурсами, GDC, remap-файлами, CI JSON и импортированными ресурсами.
- В дереве не обнаружены `project.godot`, `.pck` или исходный `.apk`.
- Это важно для восстановления: сейчас в GitHub лежит большой набор извлечённых файлов, но не полный исходный комплект игры/проектный файл. GDRETools умеет принимать APK/PCK/EXE или директорию проекта; если recovery из `assets/` не распознает структуру, потребуется исходный APK или PCK с телефона/компьютера.

## 11. Новая рекомендация по восстановлению

Для полного восстановления предпочтителен режим **Recover project** в GDRETools, а не только Extract. Документация проекта указывает, что полный recovery декомпилирует GDScript, восстанавливает проектный файл и конвертирует импортированные ресурсы в исходные форматы. В GUI это пункт `RE Tools → Recover project...`; в CLI — `gdre_tools --headless --recover=<APK|PCK|EXTRACTED_DIR>`. Для отдельной декомпиляции GDC CLI требует также указать версию bytecode через `--bytecode`. Источник: [GDRETools README](https://github.com/GDRETools/gdsdecomp).

## 12. Дополнительный разбор ChestPresentation

### Подтверждено

В дереве найден экспортированный бинарный файл сцены презентации сундука:

assets/.godot/exported/133200997/export-d3fb65d1e958d3fc2ccd329a3eabfa9d-ChestPresentation.scn

Его размер — 5 339 байт. Заголовок начинается с RSRC, далее в строковых данных присутствуют PackedScene, Script, res://scenes/ChestPresentation.gd, Texture2D и ссылки на ресурсы:

- res://assets/ui/chest_presentation/chest_stage_v2.png;
- res://assets/ui/chest_presentation/chest_closed.png;
- res://assets/ui/chest_presentation/chest_opened.png.

Извлечённые имена нод сцены включают CanvasLayer, Surface, Scrim, Card, Stage, TitleRule, ContactShadow, Title, Artwork, Glow, Shockwave, Closed, Opened, InteriorLight, Rays, Shards, Motes, RewardScroll, Rows, Stored, Action. Также встречаются CPUParticles2D, TextureRect, Label, Button, ScrollContainer и VBoxContainer.

### Интерпретация с ограничением

Это сцена экранной презентации/открытия сундука с наградой, а не доказательство сцены сундука, размещённого в комнате. В её дереве есть закрытая/открытая иллюстрации и блоки наград/действия. Не использовать её напрямую как эталон распознавания сундука на игровом поле.

Бинарная сцена не декодирована полностью: извлечены только печатные строковые данные. Полную иерархию свойств/связей нужно получить через GDRETools resource conversion или Godot editor.

## 13. Уточнение по сценам мини-карты и этажа

В рекурсивном дереве репозитория найдены DungeonFloorView.gdc, DungeonMinimap.gdc и их .gd.remap, но не найдены соответствующие DungeonFloorView.tscn.remap, DungeonMinimap.tscn.remap или отдельные экспортированные .scn сцены с такими именами. Поэтому сейчас подтверждено наличие скриптов, но не отдельной сцены мини-карты в доступном дереве. Возможно, узлы создаются/подключаются из другой сцены или кодом; это пока гипотеза.

Файл ChestPresentation.tscn.remap ссылается на экспортированную бинарную сцену выше. Remap подтверждает связь исходного имени сцены и экспортированного ресурса.

## 14. Уточнение по текстурам дверей

Import metadata для дверей задаёт тип CompressedTexture2D и платформенный путь path.etc2 в res://.godot/imported/*.etc2.ctex; метаданные перечисляют форматы s3tc_bptc и etc2_astc, а для дверей включён vram_texture=true. Вариант UI-сундука использует отдельный путь в res://.godot/imported/ и vram_texture=false.

В дереве обнаружены три базовых варианта двери (closed/locked/open) и тематические варианты для 22 каталогов подземелий. Наличие .import подтверждает импортные ресурсы, но не гарантирует, что исходный PNG включён в текущий Git-экспорт. Для бота это пока каталог ассетов для будущей конвертации, а не готовые шаблоны распознавания.

## 15. Точная версия GDSC и размеры распакованного потока

На пяти ключевых файлах прочитан 12-байтовый заголовок. Все пять имеют сигнатуру GDSC, uint32 little-endian version=101, uint32 little-endian uncompressed_size и Zstandard frame с magic bytes 28 B5 2F FD по смещению 12.

| Файл | Размер на диске | Версия | Размер после Zstd |
|---|---:|---:|---:|
| assets/scenes/DungeonMinimap.gdc | 9 864 B | 101 | 33 792 B |
| assets/scenes/DungeonFloorView.gdc | 245 255 B | 101 | 797 236 B |
| assets/scenes/DungeonFloorGenerator.gdc | 47 840 B | 101 | 181 180 B |
| assets/scenes/DungeonFloorGenerator/Visibility.gdc | 3 011 B | 101 | 11 368 B |
| assets/scenes/ChestPresentation.gdc | 22 873 B | 101 | 76 380 B |

Сверка с таблицей версий GDRETools подтверждает, что GDSC tokenizer version 101 используется Godot 4.5. В таблице GDRETools версия 100 появляется в Godot 4.3, а 101 вводится в июне 2025 года и относится к ветке 4.5. Поэтому для декомпиляции выбран bytecode selector 4.5.0. Источник: GDRETools BYTECODE_HISTORY.md.

Важное уточнение терминологии: GDSC v101 — сериализованный токенизированный поток GDScript, а не исполняемый VM bytecode. Внутри находятся таблицы идентификаторов/констант, карта строк/колонок и поток токенов. Поэтому исходный код можно реконструировать из токенов; комментарии и исходное форматирование не восстанавливаются полностью.

## 16. Автоматизация декомпиляции в GitHub Actions

Добавлен workflow:

.github/workflows/research-decompile.yml

Он:
1. Загружает официальный Linux ZIP GDRETools v2.7.4.
2. Запускает декомпиляцию 11 приоритетных скриптов с --bytecode=4.5.0.
3. Сохраняет восстановленные .gd и журнал в artifact nnbb-priority-gdscript-recovery на 14 дней.
4. Не меняет оригинальные GDC и не коммитит декомпилированный код в репозиторий автоматически.

Первый запуск создан автоматически при добавлении workflow: run ID 51993498166. На момент записи статус был queued; результат ещё не проверен. Ссылка: https://github.com/I-am-Inso/nnbb/actions/runs/51993498166.

Использование официального GDRETools CLI подтверждено README: --decompile, --bytecode=<COMMIT_OR_VERSION>, --output. Официальный релиз v2.7.4 предоставляет Linux ZIP. Источники: https://github.com/GDRETools/gdsdecomp и https://github.com/GDRETools/gdsdecomp/releases/tag/v2.7.4.

## 17. Результаты реальной декомпиляции: мини-карта

Успешно декомпилированы 11 из 11 приоритетных скриптов с GDRETools v2.7.4 и bytecode 4.5.0. GitHub Actions run 51993498166 завершился success; artifact ID 17928994454, размер 153 265 байт, срок хранения до 2027-01-09.

Главный результат: get_minimap_snapshot() действительно возвращает клеточную RGBA8-карту, а не готовое изображение. Точная схема и формирование sketch описаны в research/MINIMAP.md.

Также подтверждено:
- карта имеет пустую рамку в 1 texel;
- R=пол, G=стена, B=текущая видимость, A=полностью известная/предварительно размеченная клетка;
- sketch-alpha = 110/255;
- при нажатии игра ищет ближайший mapped floor в радиусе 2, и этот фильтр принимает как A=255, так и sketch A=110;
- неизвестные клетки с R=G=0 не принимаются;
- закрытые двери, сундуки и враги имеют отдельные маркеры;
- нормальная/запертая дверь кодируется abs(z)=1/2, знак задаёт ориентацию.

Критическое уточнение для алгоритма бота: не нужно кликать по стенам или неизвестным клеткам. Если используем sketch, надо отдельно маркировать его как предварительный, а не как подтверждённо открытый коридор. Игра сама поддерживает выбор sketch-пола при нажатии, но правила реального перемещения по нему ещё нужно подтвердить через RunController/Main.

## 18. Следующий блок для декомпиляции

Добавлен второй запуск workflow с тремя управляющими скриптами:
- RunController.gdc;
- RunLifecycleService.gdc;
- Main.gdc.

Цель — найти обработчик DungeonViewport.tile_clicked и выяснить, как клик по клетке превращается в путь героя, как учитываются препятствия, двери, секретные области и очередь навигации. Run ID: 51993717358.

## 19. Успешная декомпиляция управляющего слоя

Второй запуск GitHub Actions 51993717358 завершился success. Успешно декомпилированы ещё три ключевых скрипта:
- Main.gdc → Main.gd (1 332 389 байт);
- RunController.gdc → RunController.gd (1 184 397 байт);
- RunLifecycleService.gdc → RunLifecycleService.gd (284 792 байт).

Итого теперь декомпилированы 14 ключевых скриптов, включая весь навигационный путь от UI до RunController.

### Новые подтверждённые выводы

- DungeonMinimap и обычное игровое поле испускают один и тот же сигнал DungeonViewport.tile_clicked.
- Main._on_dungeon_tile_clicked() вызывает _request_dungeon_move(), затем RunLifecycleService.request_move_to_tile() и RunController.request_move_to_tile().
- RunController использует BFS по четырём направлениям или AStarGrid2D без диагоналей (procgen v2).
- Путь рассчитывается по полной матрице tiles, а не только по видимым клеткам.
- Обычная дверь открывается автоматически при шаге героя на её клетку.
- Запертая дверь без ключа блокирует шаг и очищает очередь маршрута; при наличии ключа ключ расходуется и дверь разблокируется.
- Сундук собирается автоматически, когда герой наступает на его клетку; отдельный ввод «Открыть» в цикле сбора не требуется.
- Штатный auto-explore в RunController существует, но _auto_pathfind_enabled по умолчанию false.

Подробная цепочка и рекомендации для внешнего бота записаны в research/NAVIGATION.md.

## 20. Анализ генератора этажей

По DungeonFloorGenerator.gd и его модулям подтверждено:
- генерация детерминирована seed = floor_seed XOR hash(dungeon_id) XOR layer_index * 104729;
- используется конвейер из 10 этапов: профиль → mission graph → space graph → room template bindings → corridor pass → secrets/branches → solvability → density audit → decoration scatter → emit;
- физическая карта формируется в tiles как wall по умолчанию и carved_tiles как floor;
- mission_graph (логические связи/типы комнат) и space_graph (координаты/геометрия клеток) — разные структуры;
- генератор определяет двери в коридорных компонентах, выбирая проём с двумя противоположными открытыми соседями;
- базовая дверь normal/closed; часть дверей становится locked и связывается с key_id;
- секретные входы реализованы через cracked_walls и secret_entrances; генератор удаляет клетки у branch mouth только если основные комнаты остаются связными;
- pass_7_solvability выполняет BFS от spawn до stairs.

Подробности: research/GENERATION.md.

## 17. Перепроверка и актуализация статуса декомпиляции (2026-12-26)

Повторное чтение восстановленных исходников из artifact `17930255089` выявило и исправило несколько неточностей. Подробности и уровни достоверности: [RECHECK_01.md](RECHECK_01.md).

- `DungeonDepthPass.gdc` — это renderer/geometry component для depth walls, masonry, furnishing, debris и lighting occlusion. Это **не** контроллер перехода между этажами.
- `ChestPresentation.gdc` — CanvasLayer для receipt/reward overlay после получения награды; world chest logic находится в другом слое.
- `TreasureDoorPresentation.gdc` — presentation overlay, привязанный к receipt/комнате/клетке; не источник door pathfinding.
- `DungeonViewport.gdc` содержит два разных сигнала: `tile_clicked` и `tile_stationary_tapped`. Их подписчиков нельзя смешивать.
- `Visibility.gdc` подтверждает recursive shadowcasting по 8 октантам, но сам по себе не описывает полный lifecycle exploration.

### Исправление числа файлов

Ранний подсчёт около 20 535 включал каталоги. В Git tree на `main` обнаружено **19 994 blob-файла**. Полный подсчёт расширений и назначений: [ASSET_INVENTORY.md](ASSET_INVENTORY.md).

### Декомпиляция

- Первый приоритетный artifact содержит **14** восстановленных GDScript, а не 11.
- Последний приоритетный run: [51993717358](https://github.com/I-am-Inso/nnbb/actions/runs/51993717358), artifact `17930255089`.
- Полный inventory содержит **252** файла `.gdc`: 174 в `assets/scenes`, 75 в `assets/scripts`, 2 в addons и 1 в config.
- Полный workflow на 252 файла находится в PR [#2](https://github.com/I-am-Inso/nnbb/pull/2). Он запускает только GDRETools decompilation и сохраняет artifact; Android APK не собирается.

Исторические записи выше оставлены как журнал предыдущих этапов; этот раздел задаёт актуальное состояние.
