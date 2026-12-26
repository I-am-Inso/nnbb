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
