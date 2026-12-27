# Очередь исследования файлов

Последнее обновление: 2026-12-26

Статусы: **DONE** — содержимое прочитано и выводы записаны; **PARTIAL** — часть данных разобрана; **TODO** — требуется анализ; **BLOCKED** — нужен декомпилятор/доступ к runtime.

## P0 — мини-карта и видимость

| Приоритет | Файл | Статус | Зачем изучать / следующий шаг |
|---|---|---|---|
| P0 | `assets/assets/shaders/dungeon_minimap.gdshader` | DONE | Прочитать каналы RGBA, uniforms и формулу отображения. Найти, как текстуры создаются и передаются. |
| P0 | `assets/scenes/DungeonFloorView.gdc` | BLOCKED | Самый важный кандидат: найти реализацию `get_minimap_snapshot`, создание `map_tex`/`prev_tex`, координаты героя и лестницы. |
| P0 | `assets/scenes/DungeonMinimap.gdc` | BLOCKED | Понять UI-обвязку мини-карты, масштаб, смещение, сигналы/обновление и связь с snapshot. |
| P0 | `assets/scenes/DungeonFloorGenerator/Visibility.gdc` | BLOCKED | Понять правила видимости, explored/seen и предварительной разметки комнат/выходов. |

## P1 — генерация геометрии уровня

| Приоритет | Файл | Статус | Зачем изучать / следующий шаг |
|---|---|---|---|
| P1 | `assets/scenes/DungeonFloorGenerator.gdc` | BLOCKED | Главный координатор генерации этажа; выяснить структуры данных и порядок этапов. |
| P1 | `assets/scenes/DungeonFloorGenerator/AlgorithmRoomsAndMazes.gdc` | BLOCKED | Алгоритм построения комнат, коридоров и соединений. |
| P1 | `assets/scenes/DungeonFloorGenerator/RoomBlueprints.gdc` | BLOCKED | Как выбираются/применяются шаблоны комнат и их координаты. |
| P1 | `assets/scenes/DungeonFloorGenerator/PostProcess.gdc` | BLOCKED | Постобработка геометрии, проходы, двери и корректировки связности. |
| P1 | `assets/ci/content_snapshot.json` | PARTIAL | Структура и поля dungeons рассмотрены; нужна сверка с реальной генерацией после декомпиляции. |
| P1 | `assets/ci/room_templates.json` | PARTIAL | ASCII-шаблоны и легенда рассмотрены; проверить, используются ли они live-кодом. |

## P2 — двери, сундуки и интерактивные объекты

| Приоритет | Файл | Статус | Зачем изучать / следующий шаг |
|---|---|---|---|
| P2 | `assets/scenes/ChestPresentation.gdc` | TODO | Состояния сундука, зона взаимодействия, анимация/сигналы открытия. |
| P2 | `assets/scenes/TreasureDoorPresentation.gdc` | TODO | Типы дверей, признаки запертой/обычной двери, взаимодействие и визуальные состояния. |
| P2 | Ресурсы `door_open`, `stairs_down`, `stairs_descent`, `opening_chest_closed`, `opening_chest_opened` | TODO | Найти оригинальные текстуры и сопоставить с объектами/сценами. |

## P3 — расширенный анализ игры

| Приоритет | Материалы | Статус | Зачем изучать |
|---|---|---|---|
| P3 | Данные врагов, навыков, предметов, рецептов, экономики, наград и достижений | PARTIAL | Полезно для будущего анализа боевой системы и прогрессии; не блокирует навигацию. |
| P3 | Остальные сцены `.scn`, импортированные ресурсы `.ctex` и UI | TODO | Исследовать по мере появления конкретных вопросов. |

## Следующая последовательность

1. Получить декомпилированный исходник `DungeonFloorView.gdc`.
2. Найти и разобрать `get_minimap_snapshot`.
3. Разобрать `DungeonMinimap.gdc` и `Visibility.gdc`.
4. Составить спецификацию данных мини-карты: координаты, размеры, RGBA-состояния, обновление.
5. Только затем разбирать генератор комнат, чтобы сопоставить snapshot с реальной геометрией.

## Дополнительные находки: формат GDC и визуальные ресурсы

| Приоритет | Файл/группа | Статус | Зачем изучать / следующий шаг |
|---|---|---|---|
| P0 | Заголовки `.gdc` | DONE (контейнер) | Подтверждены сигнатура GDSC и Zstandard frame; декомпиляция исходного кода всё ещё BLOCKED. |
| P2 | `assets/scenes/*.gd.remap` | DONE | Remap-файлы подтверждают соответствие исходных имён .gd и скомпилированных .gdc. Использовать для восстановления дерева исходников. |
| P2 | `assets/assets/textures/props/door_*.png.import` | PARTIAL | Есть import metadata и ссылки на CTEX; оригинальные PNG в ожидаемых путях не найдены. Извлечь/конвертировать CTEX. |
| P2 | `assets/assets/textures/props/dungeon_*/door_*.png.import` | PARTIAL | Найдены тематические варианты закрытых/открытых/запертых дверей для разных подземелий; сравнить их после конвертации. |
| P2 | `assets/.godot/exported/*ChestPresentation.scn` | TODO | Экспортированная сцена может раскрыть структуру UI/нод сундука, если удастся прочитать SCN. |

### Уточнённая следующая последовательность

1. Восстановить/декомпилировать `DungeonFloorView.gdc` через GDRETools; формат файла — бинарный GDSC с Zstandard-сжатием.
2. Найти `get_minimap_snapshot` и структуру возвращаемых данных.
3. Разобрать `DungeonMinimap.gdc` и `Visibility.gdc`.
4. Конвертировать/извлечь CTEX дверей и сундуков для визуальной классификации состояний.
5. Затем анализировать генератор комнат и сцены взаимодействия.

## P0 — восстановление проекта / исходников

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Весь каталог `assets/` из репозитория | PARTIAL | Попробовать GDRETools Recover project на этой директории; проверить, распознаёт ли её как extracted project. |
| P0 | Исходный APK или PCK | MISSING FROM REPO | В GitHub-дереве не найден. Если recovery из каталога assets не сработает, нужен исходный APK/PCK. |
| P0 | `project.godot` | MISSING FROM REPO | В дереве не найден; должен быть восстановлен GDRETools при успешном full recovery. |

## Результаты текущей сессии (2026-12-26)

| Материал | Статус | Вывод / действие |
|---|---|---|
| assets/.godot/exported/133200997/export-d3fb65d1e958d3fc2ccd329a3eabfa9d-ChestPresentation.scn | PARTIAL | Бинарная PackedScene; извлечены строки и имена UI-нод. Это экранная презентация сундука, не сундук в мире. Полный разбор — после resource conversion. |
| assets/scenes/ChestPresentation.tscn.remap | DONE | Подтверждает связь исходной сцены с экспортированным SCN. |
| assets/scenes/DungeonFloorView.gd.remap | DONE | Подтверждён путь к DungeonFloorView.gdc. |
| assets/scenes/DungeonMinimap.gd.remap | DONE | Подтверждён путь к DungeonMinimap.gdc. |
| assets/scenes/DungeonFloorGenerator.gd.remap | DONE | Подтверждён путь к DungeonFloorGenerator.gdc. |
| assets/scenes/DungeonFloorGenerator/Visibility.gd.remap | DONE | Подтверждён путь к Visibility.gdc. |
| assets/scenes/TreasureDoorPresentation.gdc | TODO | Пока только бинарный скрипт; отдельная сцена TreasureDoorPresentation в дереве не найдена. Проверить, создаётся ли presentation программно/из общей сцены. |
| assets/scenes/DungeonViewport.gdc | TODO | Изучить как возможную точку связи между этажом, камерой, UI и вводом. |
| assets/scenes/DungeonDepthPass.gdc | TODO | Крупный сценарий перехода/прохождения глубины; исследовать после карты, если потребуется понять цикл этажа. |

### Важное ограничение

Строки, извлечённые из бинарной .scn, дают имена ресурсов и нод, но не являются полной декомпиляцией сцены. Не делать выводы о порядке сигналов, координатах, условиях видимости и логике кнопок только по этим строкам.

## Новый этап: GDSC v101 и автоматизированная декомпиляция

| Материал | Статус | Следующий шаг |
|---|---|---|
| GDSC header пяти приоритетных скриптов | DONE | Все проверенные скрипты version 101, Zstd payload; для GDRETools выбран --bytecode=4.5.0. |
| .github/workflows/research-decompile.yml | CREATED | Автоматически запускается при push изменений workflow/GDC и вручную через workflow_dispatch. |
| GitHub Actions run 51993498166 | QUEUED at last check | Проверить conclusion; если failed — изучить decompile-log artifact и исправить CLI invocation. |
| Artifact nnbb-priority-gdscript-recovery | PENDING | После успешного запуска получить восстановленные исходники и начать с DungeonFloorView.gd. |

Список в workflow: DungeonFloorView, DungeonMinimap, DungeonFloorGenerator, Visibility, AlgorithmRoomsAndMazes, RoomBlueprints, PostProcess, ChestPresentation, TreasureDoorPresentation, DungeonViewport, DungeonDepthPass.

Решение по хранению: workflow пока публикует результат как временный Actions artifact на 14 дней и не коммитит декомпилированные скрипты в main. Это сохраняет оригинальные файлы нетронутыми и позволяет отдельно решить, где хранить восстановленный код.

## Подтверждённые результаты по мини-карте

| Материал | Статус | Вывод |
|---|---|---|
| DungeonFloorView.get_minimap_snapshot() | DONE | Возвращает структурированный RGBA8 snapshot с размером, identity, known rect, stairs и suppressed. |
| Каналы RGBA | DONE | R=floor, G=wall, B=current sight, A=255 known / 110 sketch. |
| Sketch rooms and exit stubs | DONE | Комната размечается после входа или при >= примерно 1/3 увиденных проходимых клеток; выходы распространяются до 3 клеток. |
| Minimap tap snapping | DONE | Поиск ближайшего mapped floor в квадрате радиусом 2; фильтр принимает R>0.5,G<0.5 независимо от A/B. |
| Door/chest/enemy markers | DONE | Получены точные условия отображения и кодировка normal/locked door. |
| Visibility | DONE | Recursive shadowcasting по 8 октантам + BFS pruning по 4 сторонам. |
| Tile click -> path handler | BLOCKED | Нужно декомпилировать RunController.gdc, RunLifecycleService.gdc и Main.gdc. Run 51993717358 выполняется. |

### Важное для бота

Неизвестные пиксели не являются допустимой целью. Sketched floor — отдельный класс с пониженной уверенностью; игра позволяет его выбрать, но это не равно фактически исследованному полу. Бот должен хранить как минимум четыре состояния: unknown, sketched_floor, known_floor, known_wall, а текущую видимость и двери/сундуки вести отдельными признаками.

## Управляющий слой и маршрут героя

| Материал | Статус | Вывод |
|---|---|---|
| Main.gdc / Main.gd | DONE | Подключает DungeonViewport.tile_clicked к _on_dungeon_tile_clicked и вызывает запрос движения. |
| RunLifecycleService.gdc / .gd | DONE | Промежуточный сервис вызова request_move_to_tile. |
| RunController.gdc / .gd | DONE | Полный путь, BFS/AStar, автоматическое открытие дверей, блокировка locked door, сбор сундуков. |
| Door opening | DONE | Normal door auto-opens on stepping onto its tile; locked door needs key. |
| Chest collection | DONE | Chest is consumed and reward applied on hero tile overlap. |
| Auto explore | DONE | Встроенная логика есть, но флаг по умолчанию выключен. |
| Реальное поведение на locked door | TODO | Проверить на игровом видео/логах; затем добавить recovery в бота. |
| Визуальная классификация RGBA/shader | PARTIAL | Дискретная схема подтверждена; нужны реальные скриншоты для цветовых порогов. |

## Генерация этажей

| Материал | Статус | Вывод |
|---|---|---|
| DungeonFloorGenerator.gd | DONE | Конвейер из 10 этапов и итоговая структура floor metadata разобраны. |
| AlgorithmRoomsAndMazes.gd | PARTIAL | Изучена роль в генерации rooms/corridors/branches; углублённый разбор отдельных топологий не нужен для первого этапа бота. |
| RoomBlueprints.gd | PARTIAL | Наборы blueprint и методы floor/wall/validation обнаружены; полный каталог можно исследовать при необходимости. |
| PostProcess.gd | PARTIAL | Найдены операции narrowing, dead-end pruning, orphan cleanup и pocket repair; пока достаточно для понимания назначения. |
| research/GENERATION.md | CREATED | Зафиксированы pipeline, логика дверей, ключей и секретных ветвей. |


---

## Результаты перепроверки исходников (2026-12-26)

- `DungeonDepthPass.gdc`: **RECLASSIFIED** — это визуальная геометрия depth walls/masonry, furnishing, debris и lighting occlusion, а не контроллер перехода между этажами. См. `RECHECK_01.md`.
- `ChestPresentation.gdc`: **CONFIRMED PRESENTATION ONLY** — CanvasLayer с receipt/reward overlay; world chest logic находится в другом слое.
- `TreasureDoorPresentation.gdc`: **CONFIRMED PRESENTATION ONLY** — receipt overlay, привязанный к комнате/клетке; door state/pathfinding этим файлом не подтверждается.
- `DungeonViewport.gdc`: **CONFIRMED INPUT DISTINCTION** — отдельные `tile_clicked` и `tile_stationary_tapped`; анализировать подписчиков отдельно.
- `Visibility.gdc`: **CONFIRMED CORE ALGORITHM** — recursive shadowcasting по 8 октантам; полный lifecycle exploration ещё проверяется.

## Полная декомпиляция

- Обнаружено 252 файла `.gdc` в assets tree.
- Подготовлен полный инвентарь: `GDC_INVENTORY.md`.
- Подготовлен workflow для пакетной декомпиляции всех GDC, включая `assets/scripts`, `assets/scenes`, `assets/config` и addons.
- Следующий этап — восстановить весь массив скриптов и затем анализировать его группами, а не останавливаться на первых 14.


---

## Актуализация после полной декомпиляции и перепроверки (2026-12-27)

**Эта секция имеет приоритет над более ранними статусами BLOCKED/PENDING выше.** Старые строки оставлены как историческая запись на момент предыдущего этапа.

### Полная декомпиляция GDScript
- Workflow run [51995202997](https://github.com/I-am-Inso/nnbb/actions/runs/51995202997) завершён.
- Проверен Actions artifact `nnbb-all-gdscript-recovery` (ID `17929844882`).
- Лог: Discovered 252 / Decompiled 252 / Failed or timed out 0.
- ZIP проверен отдельно: ровно 252 файла `.gd`, 252 записи `OK`, 0 записей `FAILED`.
- Следовательно, восстановление GDScript больше не BLOCKED. Но семантический аудит всех 252 скриптов ещё не завершён.

### Обновлённые статусы управляющего слоя
| Материал | Актуальный статус | Подтверждение |
|---|---|---|
| `DungeonViewport.tile_clicked` → `Main._on_dungeon_tile_clicked` | DONE | Сигнал подключён; обычная клетка передаётся в `_request_dungeon_move`. |
| `Main._request_dungeon_move` → `RunLifecycleService.request_move_to_tile` → `RunController.request_move_to_tile` | DONE | Сверены вызовы и делегирование. |
| Движение по `queued_path` | DONE | `_advance_active_step` проверяет клетку, дверь, врагов, сундуки и props перед/после перемещения. |
| Обычная дверь | DONE | `_resolve_door_open` открывает дверь и синхронизирует room metadata перед шагом героя. |
| Запертая дверь без ключа | DONE | Возвращает BLOCKED, очищает queued_path/queued_target. |
| Запертая дверь с ключом | DONE | Ключ расходуется, дверь становится normal/open; перемещение продолжается на следующем шаге/tick. |
| Лестница и спуск | DONE | Зона лестницы вооружает STATUS_AWAITING_STAIRS; кнопка подтверждает очистку текущего узла. |
| Переход к следующей комнате | DONE | После очистки показывается meta-map; выбор доступного child node вызывает select_meta_map_node и _initialize_dungeon_floor. |
| Сундуки | DONE | Проверено автоматическое потребление при overlap с клеткой героя; предупреждение перед спуском проверяет только не затуманенные сундуки. |

Подробные условия и важные исключения: [RECHECK_02.md](RECHECK_02.md).

### Следующий этап
1. Продолжить полный аудит RunController: прерывания движения боем, поведение при props, особые комнаты, награды, retreat/terminal states и сериализация состояния.
2. Проследить генератор meta-map и проверить переходы для каждого room_type.
3. Разобрать оставшиеся GDScript по подсистемам и отделить runtime от UI/QA/editor-only.
4. Перейти к 55 packed scenes, затем JSON, shaders и remaps.
5. Не считать APK полностью исследованным, пока не выполнена перекрёстная проверка сцен и данных.


## Дополнительная проверка meta-map (2026-12-27)

Подробности: [RECHECK_03.md](RECHECK_03.md).

- `MetaMapGenerator.generate` вызывается из `RunController.start_run`; map хранит `current_node_id`, `available_children`, `cleared_node_ids`, parents/children.
- Очистка комнаты переводит её в cleared и показывает доступные дочерние узлы; выбор узла вызывает `select_meta_map_node` и инициализирует новую комнату.
- Подтверждены лимиты генератора: до 4 детей на узел; первая комната combat, последняя boss; специальные типы распределяются через квоты.
- Пары key/treasure создаются на уровне meta-map отдельно от запертых дверей внутри физической комнаты.
- В коде `room_type_weights` считывается, но не используется; helper `_sample_room_type` не вызывается. `_enforce_no_shop_adjacent_elite` также не имеет callers. Факт использования/намерения требует сверки с JSON и runtime-потребителями; не объявлять это багом до такой проверки.


### Сверка meta-map с content_snapshot.json (2026-12-27)

- JSON успешно разобран: 22 dungeon definitions.
- Все 22 содержат `meta_map_template.room_type_weights` с непустыми весами.
- Ни одна функция в восстановленном GDScript не вызывает `MetaMapGenerator._sample_room_type`; фактическая генерация использует quotas.
- Записано в [RECHECK_03.md](RECHECK_03.md): вероятно, поле весов является устаревшей/неиспользуемой настройкой; намерение автора не доказано.
- Отмечен потенциальный edge case: если pre-boss layer имеет ширину 1, fountain, назначенный constraint helper, может быть перезаписан на treasure последующим key/treasure assignment. Нужна проверка генерацией seeds; пока не называть подтверждённым игровым багом.


### Atlas Tower — сегментированные забеги (2026-12-27)

Подробности: [RECHECK_04.md](RECHECK_04.md).

- Подтверждено, что Atlas Tower повторно использует обычный MetaMapGenerator и RunController, но преобразует карту в сегменты.
- Настройки JSON: 100 слоёв, контрольные точки через 10, вход на 1-й или открытые слои 11/21/31/... .
- Первый сегмент имеет 10 рядов; каждый следующий — 11, включая предыдущего уже побеждённого milestone boss. Это намеренное перекрытие, не off-by-one.
- Цепочка milestone: boss → statue → pick → генерация следующего сегмента.
- Подтверждены отдельный guardian expedition, чёрные кузнечные комнаты, награды, локальная/offline progression и generic child-node validation.
- Сверены blacksmith parameters из JSON с кодом: 12% шанс, гарантированный слой 7, максимум 2 на сегмент, интервал минимум 3.
- Явных воспроизводимых ошибок в этом проходе не установлено.

Следующий фокус: сохранение/восстановление tower-состояния во время pending statue/pick/blacksmith, UI wrappers, retreat и settlement.


### Atlas Tower — UI, save/load и retreat (2026-12-27)

Подробности: [RECHECK_05.md](RECHECK_05.md).

- Проверена связка AtlasTowerFlow → AtlasTowerRun для statue, pick и blacksmith; UI сам не реализует игровую логику.
- Проверены serialize_state/load_state и вызов upgrade_map при восстановлении.
- Современная сегментированная карта с `first_layer` не перестраивается при загрузке; upgrade_map предназначен для миграции старого формата.
- can_escape_dungeon не блокирует retreat из-за pending statue/pick/blacksmith как таковых; но видимость/доступность кнопки поверх каждого modal отдельно не подтверждена.
- Settlement: dust начисляется даже при defeat; orb cache не выдаётся при defeat. Generic defeat теряет run inventory, escape следует пути сохранения допустимых loot/XP.
- Нужна проверка старых сохранений в pending UI состояниях на отсутствие дублирования наград/потери pending actions.


### Обычный descent — ручной retreat, авто-retreat и terminal settlement (2026-12-27)

Подробности: [RECHECK_06.md](RECHECK_06.md).

- Ручной retreat: доступен в RUNNING/AWAITING_STAIRS, без боя сразу; в незавершённом бою — только после 180 секунд (или значения из economy).
- Auto-retreat — отдельный выключенный по умолчанию механизм. Проверяется после победы в бою: слой >=2, HP ниже заданного порога (default 40%), прогноз PI героя / медианного PI врагов следующего слоя <1.5.
- Флаг auto-retreat по восстановленному GDScript включается через QA/automation setter; обычного игрового вызова не найдено.
- Terminal settlement защищён от повторного применения по run_id/status. Для prepared runs save failure откатывает профиль и загружает прежнее состояние забега.
- Отмечен вопрос: fallback prediction ratio=1.0 при недоступных данных может вызвать auto-retreat при низком HP, если механизм включён. Намерение неизвестно.


### RunController — точный порядок шага движения и encounter interruption (2026-12-27)

Подробности: [RECHECK_07.md](RECHECK_07.md).

- Зафиксирован точный порядок: проверка клетки → дверь → движение героя → враг на клетке → сундук → движение врагов → повторная проверка врага → walk-on props → лестница.
- Встреча с врагом приостанавливает движение, но остаток queued_path не очищается; после боя маршрут может продолжиться.
- Запертая дверь без ключа, в отличие от боя, очищает queued_path.
- Обычные сундуки автоматически собираются при overlap; idle-проверка собирает сундук, если герой стоит на его клетке.
- Враги двигаются по собственной логике, обычно не проходят закрытые двери; открывать обычные двери могут только allowlisted enemy+dungeon пары.
- Fountain, treasure chest, event shrine, merchant и lore tablet имеют разные trigger paths.
- Возможное пересечение enemy/chest на одной клетке не подтверждено; требуется проверить spawn placement.


### Spawn placement — enemy/chest overlap and procgen feature flag (2026-12-27)

Подробности: [RECHECK_08.md](RECHECK_08.md).

- Procgen v2 включён по умолчанию, управляется env `DUNGEON_PROCGEN_V2`.
- В v2 враги размещаются в combat/elite/boss rooms, сундуки — в treasure/secret/locked/chest rooms; категории взаимно исключаются.
- В legacy fallback враги и сундуки выбирают клетки из независимых списков; chest selection исключает героя, но не врагов. Все 22 dungeon definitions имеют положительный chest_rate.
- Следовательно, совпадение enemy/chest tile возможно в legacy fallback. Это подтверждённый code-level риск, но не доказательство проблемы при стандартном v2 режиме.
- Отмечен отдельный непроверенный риск пересечения stairs с enemy/chest в legacy path.


### Enemy roaming — patrol, chase, pursuit memory and door exceptions (2026-12-27)

Подробности: [RECHECK_09.md](RECHECK_09.md).

- JSON parameters: patrol radius 3, chase/leash 6, pursuit memory 6 beats, idle chance 35%, idle 1–3 beats.
- Только три enemy+dungeon пары могут открывать обычные закрытые двери: cultist_priest/Forsaken Halls, fallen_paladin/Shadow Lair, shadow_priest/Cursed Depths.
- Boss enemies получают stationary flag; обычные враги используют home tile, patrol bounds, chase/leash, last-known hero tile и возврат домой.
- Locked doors блокируют врагов даже из allowlist.
- Полная модель агро/видимости ещё требует проверки.


## Расширение анализа: системы вне обычного dungeon loop (2026-12-27)

Подробности: [RECHECK_10.md](RECHECK_10.md).

| Подсистема | Статус | Вывод / следующий шаг |
|---|---|---|
| Idle Farm | PARTIAL | Отдельный offline/online lifecycle, прогноз добычи, 24h cap, collection/save path; сверить экономические JSON и server path. |
| Quests / achievements | PARTIAL | QuestConditionEvaluator общий для прогресса; AchievementService связан с завершением dungeon; проверить полный каталог условий и claim flow. |
| Daily/weekly challenges | PARTIAL | ChallengeService выбирает 3 daily / 2 weekly детерминированно, но прямые GDScript callers не найдены; сверить сцены/сервер. |
| League combat telemetry | PARTIAL | Собирает combat metrics и build snapshot только для league_run_id; полезная модель для диагностики, но не общий local logger. |
| T3 biome hazards | DONE (code path) | Gravefrost и Static discharge имеют tick timers, warnings и environment damage; проверить config values and combat UI. |
| Training Grounds | PARTIAL | Отдельный dummy training screen; эквивалентность реальному combat simulator не доказана. |
| Inventory/equipment/crafting | TODO | Следующий приоритет: ItemScorer, ItemMath, AutoOrbEnhancer, AutoCraftPlanner, CraftingService, AutoSalvagePanel. |
| Progression / save / sync | TODO | Далее TalentMechanics, DailyRewardService, PrestigeService, SaveLoadService, CloudCharacterSaveService, LeagueClient. |
| Other room activities | TODO | Event/shrine/merchant/trap/lore/secret rooms: trigger, completion, reward and UI flow. |

### Важные ограничения
- Idle Farm не равен обычному реальному dungeon run: расчёт активной добычи использует фиксированный маршрут и исключает ряд активностей.
- Локальный idle session commit явно сохраняет death_prob_per_min=0.0; не переносить это на online League/server flow.
- Отсутствие найденного caller у ChallengeService пока не доказывает, что challenges не используются.
- Ни одна из этих находок не означает, что бот сейчас нужно расширять или собирать. Текущий этап — исследование.


## Инвентарь, экипировка и crafting (2026-12-27)

Подробности: [RECHECK_11.md](RECHECK_11.md).

| Подсистема | Статус | Вывод / следующий шаг |
|---|---|---|
| ItemScorer | PARTIAL | score_fast найден в achievement gear evidence, не в общем auto-equip; score_full ring helpers не имеют внешних callers в GDScript tree. |
| ItemMath | PARTIAL | Канонизация stat aliases, damage maps, affix/quality totals, enhancement и Atlas item math; сверить с JSON/PI. |
| AutoCraftPlanner | PARTIAL | Вероятностный state-graph/policy planner для affix crafting; local/League execution различается. |
| AutoOrbEnhancer | PARTIAL | Transmute/augment/alter/regal flow с valuable affix groups; вызывающий agent pass не найден. |
| Auto Salvage | DONE (core guards) | Premium-gated queue, preview, confirmation, immutable ID check, protected/locked/equipped/preset/consumable exclusions; League seeded drops separate. |
| Agent/turbo hooks | PARTIAL | Setters и fast-paths существуют; только skip-combat-review имеет найденный QA caller. Turbo/force-descend и auto-orb/salvage pass callers не найдены. |
| ItemFactory / LeagueItems | TODO | Разобрать source provenance, instance IDs, server-seeded drops, codec and item migration. |

### Важная коррекция
ItemScorer не подтверждает наличие автоматического экипирования по score: единственный найденный внешний вызов score_fast — проверка higher gear для achievement evidence. Не строить auto-equip выводы на этом файле без отдельного caller trace.


## Save/load, cloud, daily rewards and progression (2026-12-27)

Подробности: [RECHECK_12.md](RECHECK_12.md).

| Подсистема | Статус | Вывод / следующий шаг |
|---|---|---|
| SaveLoadService | PARTIAL | 10 slots, up to 3 backups, save v33, account v32, migration chain, HMAC integrity seal, staged writes, async stale-read guards. Разобрать account/stash transactions. |
| CloudCharacterSaveService | PARTIAL | Background sync, owner/account context, retry/backoff, dirty slots, tombstones, conflict resolution. Server semantics не исследованы. |
| CharacterTransferService | PARTIAL | Отдельный manual backup/restore flow с revision checks, preview/confirm, shared-bank settlement and import history. |
| DailyRewardService | DONE (core flow) | 30-day streak, timezone-aware clock, monotonic clock checkpoint, anti-rollback, DST-aware minimum interval, transactional claim. Сверить reward JSON/UI. |
| PrestigeService | PARTIAL | Общая progression/economy для Atlas/descent, sigils, forge, enemy power and rewards; tower pieces already covered in RECHECK_04..06. |
| TalentMechanics | PARTIAL | Runtime status/effect engine actively used by CombatSimulator; status_snapshot can expose stacks and expiry. Связать с UI/logs. |

### Важное для архитектуры будущего наблюдателя
Не смешивать run/profile/account/calendar/cloud/transfer/progression/combat-runtime state. Они имеют разные источники истины и разные жизненные циклы.


## Event, trap, fountain and lore activities (2026-12-27)

Подробности: [RECHECK_13.md](RECHECK_13.md).

| Подсистема | Статус | Вывод / следующий шаг |
|---|---|---|
| Event rooms | PARTIAL | Requirements + probability/threshold checks + success/failure effects + chained events + pending outcome/finalize gate. Сверить content event definitions. |
| Trap Lab | PARTIAL | Отдельная real-time puzzle simulation, temporal hazards, gates/levers/refuges, chest + exit settlement. Проверить layout pack and save/resume. |
| Fountain | DONE (core flow) | 2x2 prop, approach, delayed presentation, scope-bound commit, autosave and node clear. |
| Lore tablet / secret lore | PARTIAL | Visibility/adjacency/interactable guards, separate approach scope, LoreService paired/random/narrative progression. |
| Treasure / shrine / merchant props | PARTIAL | Each prop has separate trigger/effect/presentation flow; shop stock seed is node payload. |
| Merchant purchase flow | TODO | Разобрать shop overlay inventory, currency spend, item ownership and League server path. |

### Важная архитектурная поправка
Trap Lab — отдельная реальная puzzle activity с непрерывным движением и time-dependent hazards. Обычный minimap BFS и обычный dungeon route logic для неё недостаточны.


## Market, pets, retinue and possession (2026-12-27)

Подробности: [RECHECK_14.md](RECHECK_14.md).

| Подсистема | Статус | Вывод / следующий шаг |
|---|---|---|
| Account / League Market | PARTIAL | Shared UI, separate backends, operation IDs, owner/session guards, confirmation, attestation, rate limits, pending settlement and delivery. Backend contracts still TODO. |
| Pets | PARTIAL | All unlocked pets contribute passive bonuses locally; equipped pet is visual identity. League run receives server-supplied pet_rewards. Audit catalog bonuses/unlocks. |
| Retinue summons | PARTIAL | Active summon skills allocate places, scale from hero stats, capture eligible non-boss spirits and carry survivors to next encounter in same dungeon. Map all content definitions. |
| Enemy possession | PARTIAL | Stable-seed possession type affects combat/reward context; verify exact multipliers and effects in config. |
| SeasonalEventService | PARTIAL / caller not found | Monthly day-window event + XP/drop multipliers, but no GDScript caller found. Check scene/native/content wiring before treating as active. |
| Stash / cosmetics / Seal Shop | TODO | Separate account custody, provider entitlement, hideout, appearance and seal currency paths. |
| Atlas leaderboard | TODO | Trace request/response freshness and ranking semantics. |

### Важная поправка
Пассивные pet bonuses агрегируются по всем unlocked pets, а не только по выбранному внешнему виду. В online League run источник бонусов другой — server-supplied pet_rewards.


## Runtime content snapshot and 72 JSON audit (2026-12-27)

Подробности: [RECHECK_15.md](RECHECK_15.md).

| Data group | Status | Findings / next step |
|---|---|---|
| ContentService snapshot | DONE (runtime loading) | res://ci/content_snapshot.json is loaded by ContentService at runtime; 22 dungeons, 159 enemies, 705 items, 5,389 affixes, 384 skills, 96 events, etc. |
| Room templates | PARTIAL | Separate runtime JSON at res://ci/room_templates.json; next: trace templates to MetaMapGenerator and room assembly. |
| Trap layout pack | PARTIAL | 66 records, pack v1, generator v8; current generator and legacy fingerprint path are separate. |
| Tetris minigame | CONTENT ONLY | Tetris config (10x20, 10 daily attempts, seven pieces) present, no GDScript controller or UI caller found. |
| Seasonal events | DATA PRESENT / SERVICE UNWIRED | Four monthly events in snapshot; SeasonalEventService has no caller and ContentService lacks get_seasonal_events. |
| Daily/weekly challenges | DATA + SERVICE / CALLER NOT FOUND | Pools 10/5; ChallengeService selects 3/2, but no GDScript caller found. |
| Atlas/talent coordinates | PARTIAL | Coordinate/heading JSON are display graph data; compare to runtime tree and view logic. |
| Visual metadata | CLASSIFIED | 10 hideout ambient, 4 class portrait animation, 22 dungeon live metadata, 23 decoration JSON; mostly presentation. |
| Remaining gameplay data | TODO | Full consumers pass for dungeon/enemy/skill/item/affix/economy data. |

### Важная коррекция
The directory name assets/ci is misleading for the main content file: ContentService explicitly loads content_snapshot.json and room_templates.json at runtime.


## Room templates, dungeon bands and enemy skill graph (2026-12-27)

Подробности: [RECHECK_16.md](RECHECK_16.md).

| Data group | Status | Findings / next step |
|---|---|---|
| Room templates | DONE (core path) | 8 runtime templates; layout/legend define geometry and props; MetaMapGenerator picks ID, RunController builds room tiles. Blacksmith template is optional. |
| Dungeon catalog | PARTIAL | 22 dungeons, tiers 1–8, 8–22 layers, floor-specific enemy bands, chest rates 0.20–0.42. Audit all progression/special room constraints. |
| Enemy ability graph | DONE (reference matching) | All 159 enemies have abilities; 203 unique ability IDs all resolve to skill definitions. |
| Enemy behavior_tags | DATA ONLY / consumer not found | Metadata includes aggressive/ranged_harass/support_caster etc.; no GDScript reader found. |
| Enemy skill execution | PARTIAL | CombatSimulator checks status, cooldown, resource, telegraph and interruption; trace all boss rotations and exact skill effects. |
| Hero skill catalog | PARTIAL | 384 skills across direct/AoE/buff/debuff/passive/heal/summon; map to UI loadouts and actual runtime use. |

### Важная коррекция
DungeonFloorGenerator.pass_4_room_templates is currently an empty binding stub in recovered code. Actual template ID selection is in MetaMapGenerator._pick_template_id and room assembly in RunController.


## Talent tree and built-in combat automation (2026-12-27)

Подробности: [RECHECK_17.md](RECHECK_17.md).

| Subsystem | Status | Findings / next step |
|---|---|---|
| Global talent tree | PARTIAL | 744 nodes, four class roots, world-map planner previews passive stats/keystones/point cost/PI delta. Map all node prerequisites. |
| Talent unlock/refund | DONE (core rules) | Adjacency/requires/cross_path, travel stat choice, point currencies; regret_refund_v3 uses articulation graph to protect connectivity. |
| Skill progression | PARTIAL | 3 active slots, skill points from clears/prestige, rank costs and subclass mastery. Trace full subclass flow. |
| AUTO SKILLS | DONE (core path) | Player-facing combat toggle auto-casts eligible active skills based on cooldown/resource/effect/health/summon rules. |
| AUTO FULL consumables | SUSPECTED MISMATCH | Mode writes HP threshold, but consumable attempt returns unless internal agent turbo; no ordinary setter caller found. Static finding only. |
| Auto escape | QA PATH / NOT PLAYER UI | Config key exists; separate setter found only in QATestHarness, not ordinary gameplay UI. |
| Build observer | HIGH VALUE | Skill tree snapshot already exposes nodes, levels, active loadout, automation state, points and refund eligibility. |

### Важная оговорка
Не предполагать, что AUTO FULL реально использует расходники. По статическому call graph эта ветка gated behind agent turbo; device verification is intentionally out of scope.


## Atlas Tower Blacksmith contracts (2026-12-27)

Подробности: [RECHECK_18.md](RECHECK_18.md).

| Subsystem | Status | Findings / next step |
|---|---|---|
| Blacksmith room | DONE (core flow) | Atlas Tower pending screen, 0.12/layer spawn, guaranteed layer 7, max 2/segment, one contract/visit. |
| K1 Three Uniques | PARTIAL | 3 uniques above rank 8 → random host-dungeon unique at minimum input rank; online sealed. |
| K2 Shared Affix | PARTIAL | 3 rares share family; promote selected base affix one rank, preserve relative value. |
| K3 Isolate Affix | PARTIAL | 3 magic/rare same family + same rank → chosen item retains only that affix. |
| K4 Clean Base | PARTIAL | 3 same base → clean common copy at max input rank. |
| K5 Unique Reforge | PARTIAL | 1 unique + 2 rares same slot → reroll one variable value; online sealed. |
| K6 Rank Reforge | PARTIAL | 3 same-slot non-unique → selected target gets one random unlocked affix rank change; online sealed. |
| Blacksmith settlement | PARTIAL | Online K1/K5/K6 consume inputs and await server settlement; results lost on death per content. |
| Salvage queue interaction | DONE (core dependency) | Auto-salvage queued items are eligible blacksmith inputs; execution consumes them from queue. |

### Важное для безопасной автоматизации
Preview is recomputed at commit; exact instance IDs, locked-item confirmation, sealed status and death-loss warning must be checked before any future automated contract.


## Точка остановки / следующий проход (2026-12-27)

Полная сводка: [MASTER_RESEARCH_STATUS.md](MASTER_RESEARCH_STATUS.md).

Последний завершённый тематический отчёт: RECHECK_18 — Atlas Tower Blacksmith. Следующая очередь:
1. Все 384 skill definitions: эффекты, тип урона, cooldown, resource cost, telegraph, duration, target/status rules.
2. Полная enemy → ability ID → skill запись (203 уникальные ссылки), таблица угроз по каждому врагу.
3. BossEncounterRules: фазы, последовательности, телеграфы, прерывания, переходы.
4. Реальные runtime consumers hero skills и summon auto_cast_rule.
5. Затем 705 items + 5,389 affixes: schemas, generation, equip/stat calculations, rarity/rank, crafting/salvage.
6. Затем полный TrapLab execution path и dungeon progression; после — 55 scenes, 80 shaders, remap/import/resource links.

**Рабочие ограничения:** read-only; не собирать APK; не менять Android-бота; не тестировать на телефоне; PR #2 не сливать. Для каждого вывода маркировать CONFIRMED / PARTIAL / DATA ONLY / STATIC RISK / UNVERIFIED.


---

## Продолжение после RECHECK_18 — актуально на 2026-12-27

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | `assets/ci/content_snapshot.json` → `skills` | DONE | Полный индекс 384 записей сохранён в `research/SKILL_CATALOG_384.md`. |
| P0 | `enemies[].abilities[]` → `skills[].id` | DONE | Все 203 уникальных ссылки разрешены; таблица 159 врагов — `research/ENEMY_THREAT_SHEET_159.md`. |
| P0 | `CombatSimulator.gd` enemy skill execution | DONE | Проверены выбор навыка, cooldown/resource, telegraph, interruption и resolution. См. RECHECK_19. |
| P0 | `BossEncounterRules.gd` + boss profiles | PARTIAL | 22 профиля и state machine разобраны; нужен отдельный полный per-boss mechanics matrix, включая все pressure/recovery/phase edge cases. |
| P1 | 15 summon-system skill records + 11 summon definitions | TODO | Связать skill → summon row → retinue places/lifetime/commands → auto_cast_rule → combat tick → UI/save. |
| P1 | Summon affixes and 15 summon talent nodes | TODO | Выяснить реальные stat consumers, stacking and ownership. |
| P1 | 744 talent nodes | PARTIAL | После summon pass сделать полный graph export и cross-check grants_skill_id/rank_unlocks/auto rules. |
| P2 | 705 items + 5,389 affixes | TODO | Схемы, генерация, экипировка, стат-калькулятор, rarity/rank, consumers, crafting/salvage. |
| P2 | TrapLab full execution path | TODO | Layout → generator → controller → tick/hazard → success/failure/settlement. |
| P3 | 55 scenes, 80 shaders, remap/import/resource links | TODO | После игровых систем — ресурсный граф и presentation audit. |

### RECHECK_19 corrections
- 384 skills — это snapshot count; `ContentService.list_skills()` может фильтровать summon_system при выключенном feature flag.
- 203 enemy ability IDs полностью разрешаются, но только 67 имеют authored telegraph; нельзя считать все атаки заранее предупреждаемыми.
- 22 dungeon boss profiles не равны всем 26 boss-tagged enemy records.
- BossEncounterRules stage cycle и generic boss HP phase ladder — две взаимодействующие, но разные системы.


---

## RECHECK_20 — summon system (2026-12-27)

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Summon skills / 11 summon rows / retinue lifecycle | DONE | Полный справочник `research/SUMMON_SYSTEM_REFERENCE.md`; цепочки вызовов в `RECHECK_20.md`. |
| P0 | Summon affixes and pools | DONE | 49 affixes merged into 9 normal affix pools; audit generation consumers later with item pass. |
| P0 | Summon talent nodes | DONE | 15 nodes merged into 744 base global tree → 759 runtime nodes when enabled. |
| P0 | Summon combat tick and commands | DONE | Ally tick, targeting/intercept, aura, sacrifice/consume/dance/beast command traced. |
| P1 | Combined 759-node talent graph | TODO | Full graph legality, unlock/refund, stat projection, consumers and summon-specific synergies. |
| P1 | Summon PI contribution | PARTIAL | Verify how `get_summon_stat_preview` / `_retinue_pi_dps` feed actual hero Power Index and what support utility is excluded. |
| P2 | 705 items + 5,389 affixes | TODO | Schemas, generation, equipment/stat calculation, rarity/rank, crafting/salvage and affix pool consumer graph. |

### New corrections
- 744 is base tree size; runtime becomes 759 when summon feature enabled.
- 49 summon affixes are merged into ordinary affix pools; not a separate disconnected loot system.
- Retinue slots are shared and allocation is order-dependent.
- Allies do not intercept basic enemy attacks during boss pressure stage.


---

## RECHECK_21 — runtime talent graph (2026-12-27)

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Effective talent graph | DONE | 759 nodes with summons enabled; merge, anchors, entry_origin and runtime consumers documented in RECHECK_21. |
| P0 | Unlock / stat projection / refund / reset | DONE | Runtime paths verified; point payment and articulation behavior documented. |
| P1 | 81 talent_effects + 148 passive stat keys | PARTIAL | Full effect consumer map during item/affix pass; include summon stat keys. |
| P0 | 705 items + 5,389 affixes | NEXT | Trace item base → pool → tier/weight/range → stat projection → equipment consumers → crafting/salvage. |


---

## RECHECK_22 — items and affixes first pass (2026-12-27)

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | 705 base item catalog + 53 uniques | INVENTORY DONE | Full index in `ITEM_CATALOG_705.md`; next trace unique tuning and drop conversion. |
| P0 | 5,389 base affixes + runtime overlays | INVENTORY DONE | Runtime catalog has 5,480 definitions with summons enabled; `AFFIX_CATALOG_RUNTIME_5480.md`. |
| P0 | Affix candidate/roll pipeline | PARTIAL DONE | Pools, tier, side caps, weights, duplicate groups, roll ranges traced; map stat consumers next. |
| P1 | 148 passive keys + 5,480 affix stat keys | TODO | Join stat key → ItemMath → RunController stats → combat consumer. |
| P1 | Unique item tuning mechanics | TODO | 53 records, enabled/revision, unique_tuning and special consumer paths. |
| P1 | Loot → unique conversion → inventory/auto-salvage | PARTIAL | Offline unique conversion chance and eligibility mapped; full path next. |
| P2 | Craft/reforge/enhance/quality/item sets | TODO | Full action preconditions, costs, reroll odds, item locks and set bonuses. |


---

## RECHECK_23 — stat consumers first pass (2026-12-27)

| Приоритет | Материал | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Weapon outgoing physical conversion | DONE | 35% cap and deterministic type order documented. |
| P0 | Incoming physical taken-as conversion | DONE | 75% cap, proportional scaling and elemental split documented. |
| P0 | Equipment skill-level and minion stat keys | DONE | Learned/class/subclass gates and 0..1 caps documented. |
| P1 | 53 unique item tuning mechanics | NEXT | Trace each unique ID/tuning keys to ItemView/RunController/CombatSimulator and unique_runtime. |
| P1 | Full 82-key stat consumer map | PARTIAL | Finish all direct/dynamic consumers with source references. |
| P2 | Craft/reforge/enhance/quality/item sets | TODO | Full action and economy graph. |


---

## RECHECK_24 — focus shift to game flow and dungeon exploration (2026-12-27)

**User priority update:** temporarily suspend skills, combat analysis, damage, talents, builds, items and affixes. Research how the game itself works from the perspective of screen-based dungeon automation.

| Priority | Research area | Status | Next action |
|---|---|---|---|
| P0 | Main screen/state architecture | FIRST PASS DONE | Complete every top-level screen and modal surface entry/exit matrix. |
| P0 | New Game / Continue / slot transitions | FIRST PASS DONE | Verify edge cases, cancellation, stale async load and transition skip paths. |
| P0 | Room exploration → stairs → Meta Map → next node | FIRST PASS DONE | Audit MetaMapView visual graph, map scroll/selection and all room/event return paths. |
| P0 | RunController status transition matrix | PARTIAL | Trace RUNNING/AWAITING_STAIRS/terminal statuses and all causes. |
| P0 | Event modal → choice → node clear → map | TODO | Full call chain and confirmation/close states. |
| P0 | App pause/resume/focus loss and save recovery | PARTIAL | Corrupt save, backups, cloud restore pending, async read cancel, interrupted autosave. |
| P1 | 55 scene resources and UI anchors | TODO | Link Main.tscn and attached scripts to stable buttons/panels/overlays. |
| P1 | Input/gesture map | PARTIAL | Touch, tap, swipe, pinch, viewport/minimap and hardware Back. |
| P1 | 252 scripts classification | TODO | Screen/controller/service/presentation call graph; exclude combat domain. |
| PAUSED | Skills/combat/talents/items/affixes | DEFERRED | Resume only when user asks to switch focus back. |

Detailed first-pass evidence: `RECHECK_24.md`.


---

## RECHECK_25 — MetaMap, events, tutorial and slot dialogs (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | MetaMap hit-test / pan / available-node gate | DONE | Tap vs pan, available_children and confirmation semantics documented. |
| P0 | Event modal lifecycle | PARTIAL DONE | Choice/outcome/continue/chains and auto-resolve no-choice path documented; inspect all event close/recovery edge cases. |
| P0 | Tutorial overlay blockers | PARTIAL | Separate persistent director vs opening tutorial; reading pause behavior documented; opening stage machine next. |
| P0 | Slot overwrite / Continue delete confirmations | DONE | Existing slot requires double overwrite confirmation; delete is destructive separate flow. |
| P0 | Main back surfaces + RunController statuses | NEXT | Full modal stack/back dispatch and status transition matrix. |
| P1 | Special room screen branches | TODO | shop/fountain/treasure/blacksmith/trap/event/boss as UI/state paths only. |
| P1 | Transition interruption recovery | TODO | App close/focus loss during transition, modal and event outcome. |


---

## RECHECK_26 — run statuses, opening tutorial and special-room UI (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Six RunController statuses | DONE | Status semantics and has_active_run distinction documented. |
| P0 | Opening tutorial navigation mode | FIRST PASS DONE | Fixed floor, hidden minimap, stage gates and stage transitions documented. |
| P0 | Back dispatcher edge cases | DONE | Empty-action EventModal/Echo; MetaMap Back only dismisses confirmation; flee separate. |
| P0 | Special room screen branches | FIRST PASS DONE | Shop/fountain/treasure/trap/boss/outro high-level paths documented. |
| P0 | Pause owner inventory | NEXT | Find every pause start/release and cancellation/recovery pairing. |
| P1 | 55 scene UI anchors | NEXT | Main.tscn → attached scenes/scripts → stable control paths/z-order. |
| P1 | App interruption during transitions | TODO | Focus loss/pause/process recreation and stale overlay cleanup. |


---

## RECHECK_27 — pause owners and screen observer anchors (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Pause owner inventory | FIRST PASS DONE | Verify overlap/cleanup order and every force-resume caller. |
| P0 | Main/RunPanel semantic anchors | FIRST PASS DONE | Map runtime-created children and exact visibility/disabled conditions. |
| P0 | Gesture cancellation on pause/focus loss | CONFIRMED | Include in input transaction recovery. |
| P0 | App interruption during transitions | NEXT | Trace each overlay/presentation focus-out and process recreation. |
| P1 | Main scene + dynamic UI controls | PARTIAL | Static scene tree plus script-created children and z-order. |
| P1 | Special-room scope/recovery | PARTIAL | Verify run/node/floor identity for all overlays and handoffs. |


---

## RECHECK_28 — interruption and restore matrix (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | App pause/focus out/close | FIRST PASS DONE | Verify remaining overlay-specific recovery and Android process-death edge cases. |
| P0 | Slot vs dungeon transition interruption | DONE | Slot pre-commit cancels; dungeon transition remains covered/reveals after resume. |
| P0 | Async Continue read cancellation | DONE | Context/signature/slot/owner checks documented. |
| P0 | Restore event/map/trap state | FIRST PASS DONE | Test static replay call chains for every special room and pending UI outcome. |
| P1 | UI scale/orientation/safe area | NEXT | Map viewport scaling, safe-area changes and control anchors. |
| P1 | Dynamic controls and gestures | PARTIAL | Build semantic control inventory across menu/run/map/modal screens. |


---

## RECHECK_29 — UI scale and safe-area coordinates (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Viewport scale/orientation | DONE | 720×1280 / 1280×720; scale and font multiplier documented. |
| P0 | Android/iOS safe area | DONE | Physical safe rect → virtual viewport margins; resize recomputation. |
| P0 | Responsive panel/tap target layout | FIRST PASS DONE | Recalculate after orientation, resize, modal and content changes. |
| P1 | Main scene + runtime control tree | NEXT | Exact stable semantic anchors for every navigation screen. |
| P1 | Touch routing/gesture competition | PARTIAL | Viewport, MetaMap, scroll, tutorial and overlay input priority. |
| P1 | Portrait vs landscape screen matrix | TODO | Run, map, slot, event, tutorial, trap and results. |


---

## RECHECK_30 — Main scene tree and dynamic navigation surfaces (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Main PackedScene screen inventory | FIRST PASS DONE | Full navigation signal/callback map. |
| P0 | RunPanel nested FightOverlay | CONFIRMED | Keep as hierarchical state, not independent screen. |
| P0 | MetaMapSelectOverlay static/dynamic controls | DONE | Confirmation panels are dynamic. |
| P0 | Event/slot/continue thin scenes | DONE | Runtime choices/cards/confirm controls built by scripts. |
| P1 | Topmost CanvasLayer/z-order | NEXT | Modal precedence and back-surface map. |
| P1 | Portrait/landscape control layout | TODO | Navigation-critical surfaces. |
| P1 | Enabled/disabled conditions | TODO | Every primary screen transition control. |


---

## RECHECK_31 — navigation callback graph and first-run correction (2026-12-27)

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | New Game / Continue / slot / character / tier callbacks | FIRST PASS DONE | Complete modal confirmation/back routes. |
| P0 | First-run vs established profile flow | DONE | First-run Character Start directly enters Rat Nest T1 tutorial; established profile returns Hub. |
| P0 | Descend / Escape / Results gates | DONE | Include chest warning, save failure, reveal and league settlement. |
| P0 | Main Menu conditional visibility | DONE | League mode, age, remembered session, save/cloud state. |
| P1 | Topmost z-order and Back precedence | PARTIAL | Full modal stack and screen-specific close callbacks. |
| P1 | Online/league account screen flow | TODO | Login/create/continue/restore branches. |


## RECHECK_32 — Back dispatcher and modal precedence

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Android Back / ui_cancel ingress | DONE | Keep system notification and action input as separate ingress paths |
| P0 | Back surface candidate selection | DONE | CanvasLayer → accumulated z-index → scene-tree order |
| P0 | Empty-action surfaces | DONE | Event/Echo/finale Back is consumed without fallback |
| P0 | Confirmation cancel paths | FIRST PASS DONE | Full confirm/cancel callback graph and destructive flows |
| P1 | CanvasLayer inventory | PARTIAL | Runtime combinations and additional dynamic layers |
| P1 | Swipe-to-dismiss | FIRST PASS DONE | Verify remaining panel-specific gesture boundaries from source |


## RECHECK_33 — confirmation transaction paths

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Slot overwrite 2-step flow | DONE | Character Start — реальный postcondition reset |
| P0 | Offline / League character deletion | FIRST PASS DONE | Остальные auth/refusal/restore edges в online flow |
| P0 | Salvage mark/preview/commit | DONE | Не смешивать offline и server-backed League paths |
| P0 | Generic confirmation Back vs Cancel | FIRST PASS DONE | Проверить оставшиеся call sites и nested dialogs |
| P1 | Descend chest warning | DONE | Проверять postcondition после route resolution |


## RECHECK_34 — online / League account lifecycle

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Offline / Login / Continue Online / Back | DONE | Keep distinct entry paths and age gate |
| P0 | Auth restore / email / social capability gates | FIRST PASS DONE | Account deletion, purchase restore and bank reconciliation details |
| P0 | League account → roster | DONE | Verify room handoffs only after active hero |
| P0 | Online create → character_load | DONE | Preserve server create and load as separate states |
| P0 | Stale response / auth subject guards | DONE | Apply to room transitions and interrupted requests |
| P1 | Room-specific handoffs/recovery | NEXT | Shop, fountain, treasure door, TrapLab, Atlas Tower |


## RECHECK_35 — room handoffs / recovery

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Shop room open/close + run pause | FIRST PASS DONE | Complete purchase error and stale response postconditions |
| P0 | Fountain commit/cancel | DONE | Keep commit boundary distinct from cinematic |
| P0 | Treasure Door unlock/receipt/presentation | DONE | Keep unlock state distinct from animation |
| P0 | TrapLab entry/simulation/settlement/Back | FIRST PASS DONE | Verify restore edge and retreat postcondition |
| P0 | Atlas Tower pending screens and Back | FIRST PASS DONE | Verify all nested panel/confirm branches |
| P1 | Portrait/landscape observer matrix | NEXT | Compare navigation-critical screens and anchors |
| P1 | Screen observer pre/postconditions | NEXT | Define visible proof for each transition |


## RECHECK_36 — responsive navigation and observer

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Logical orientation / safe area | FIRST PASS DONE | No device measurements; source-only |
| P0 | Character Select / Tier Select / MetaMap layouts | FIRST PASS DONE | Remaining dynamic UI surfaces |
| P0 | Inventory / Shop layouts | FIRST PASS DONE | Reacquire targets after reparent/layout |
| P0 | Base screen vs overlay model | DONE | Keep overlay stack separate from base screen |
| P0 | Screen-change event coverage | DONE | Results and transient overlays need visibility/state checks |
| P0 | Action pre/postconditions | FIRST PASS DONE | Final observer coverage audit |
| P1 | Remaining imported UI resources and PackedScenes | NEXT | Link assets to screen states |
| P1 | 252 GDScript + 55 PackedScene coverage audit | TODO | Confirm no navigation-critical gaps |


## RECHECK_37 — chest receipts and remaining scene coverage

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Chest reward commit vs presentation | DONE | Keep run state authoritative |
| P0 | Chest receipt queue / Back / pause | DONE | One Back may reveal; another closes |
| P0 | RemoteControl internal event signal | DONE | Debug socket disabled does not imply signal disabled |
| P1 | SettingsPanel / EnemyRosterPanel / DungeonConditionCard | NEXT | Navigation-critical states only |
| P1 | Remaining exported gameplay PackedScenes | PARTIAL | Attached scripts and dynamic children |
| P1 | IdlePicker / OfflineReport / Cosmetics | PARKED | Revisit only if scope expands |
| P1 | 252 GDScript coverage audit | TODO | Confirm all navigation-critical scripts covered |


## RECHECK_38 — remaining navigation-critical UI

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Settings pause/focus/Back | DONE | Keep run-settings pause distinct from menu settings |
| P0 | EnemyRoster → EnemyInfo navigation | DONE | Info modal only; no run start |
| P0 | SlotCard tap vs drag | DONE | Require same-pointer release <10 px |
| P1 | StudioIntro / SubclassPick handoff | NEXT | Trace entry/exit and pause owners |
| P1 | Remaining dynamic CanvasLayers | PARTIAL | Find any missing Back candidates and restore paths |
| P1 | Full script/scene coverage audit | TODO | 252 GDScripts + 23 gameplay PackedScenes |
| PARKED | IdlePicker / OfflineReport / Cosmetics / ActiveSkills | PAUSED BY SCOPE | Do not expand without request |


## RECHECK_39 — Back surface completeness

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | CanvasLayer vs Back candidate inventory | FIRST PASS DONE | Final callable/visibility/parent-owner audit |
| P0 | PetAdoptionReveal parent close semantics | DONE | Keep first close distinct from parent close |
| P0 | RatePromptPanel system Back | STATIC RISK | Inspect safe source-level remediation; no edits |
| PARKED | SplitScreenIntroOverlay / boss intro | OUT OF SCOPE | Do not resume combat path |
| P1 | StudioIntro / LoreCodex / Tutorial Index | NEXT | Non-combat interactive surface audit |
| P1 | Full 252 GDScript / 23 gameplay scene coverage | TODO | Confirm no navigation-critical gaps |


## RECHECK_40 — startup and nested non-combat Back

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | StudioIntro → Main warmup | DONE | Keep boot and Main screen as separate states |
| P0 | MainMenuPresentation interaction gate | FIRST PASS DONE | System Back candidate risk |
| P0 | LoreCodex replay → close | DONE | Back skips nested replay first |
| P0 | TutorialIndex nested in Settings | DONE | Parent Settings pause remains held |
| P0 | RatePrompt system Back | STATIC RISK | Candidate registry correction proposal only if authorized |
| P1 | Remaining non-combat CanvasLayers | NEXT | Final parent-owner and Back callable audit |
| PARKED | Boss intro / combat presentation | OUT OF SCOPE | Do not resume |


## RECHECK_41 — non-combat interactive CanvasLayer audit

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | HeroThoughtPresenter / Weigher choice Back | STATIC RISK | Verify candidate/choice behavior source-only; no patch |
| P0 | MainMenuPresentation / RatePrompt system Back | STATIC RISK | Keep separate from local ui_cancel |
| P0 | LoreBeatFlash / Achievement banner classification | DONE | Passive/transient visual, not base screen |
| P0 | Parent-owned overlays | FIRST PASS DONE | Verify all parent close semantics |
| P1 | Every Back candidate callable audit | NEXT | Validate methods and visibility |
| P1 | Full script/scene coverage audit | TODO | 252 GDScripts + 23 gameplay scenes |
| PARKED | Combat/boss intro | OUT OF SCOPE | Do not resume |


## RECHECK_42 — final Back fallback safety

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Main Back candidate list | SOURCE INVENTORY DONE | Runtime combinations remain unverified |
| P0 | Base-screen fallback routes | DONE | Keep distinct Hub/Run/Results/Menu outcomes |
| P0 | RatePrompt / MainMenuPresentation | STATIC RISK | Patch proposal only if explicitly authorized |
| P0 | HeroThoughtPresenter / Weigher choice | STATIC RISK | Decide intended Back policy; no code change |
| P0 | PetAdoptionReveal parent owner | DONE | Keep parent-first close semantics |
| P1 | 252 GDScript coverage audit | NEXT | Trace navigation-critical unreviewed scripts |
| P1 | 23 gameplay PackedScenes + imported UI | TODO | Link scenes, scripts and UI resources |
| PARKED | SplitScreenIntro / boss intro | OUT OF SCOPE | Do not resume combat path |


## RECHECK_43 — Hub navigation and profile

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Hub hero page navigation | DONE | Keep page switch distinct from base-screen change |
| P0 | HubReferencePanel | DONE | Close returns to opener/host |
| P0 | ProfilePanel nested Back | DONE | Unwind inner state before closing |
| P0 | Hub fallback | DONE | Offline → ContinueGame; online → roster |
| P1 | Profile furnishing transactions | PARTIAL | Audit placement/restore side effects |
| P1 | Full script/scene coverage | NEXT | 252 GDScripts + 23 gameplay scenes |
| PARKED | Skills mechanics | OUT OF SCOPE | Only page navigation covered |


## RECHECK_44 — Dungeon condition overlay lifecycle

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Tier/Atlas condition details host ownership | DONE | Keep as host overlay, not base screen |
| P0 | In-run condition inspection and pause release | DONE | Treat stationary run as intentional pause |
| P0 | Nested Remove confirmation + Android Back | DONE / STATIC RISK | Back closes parent card; never infer removal |
| P1 | League tablet async host/sequence behavior | PARTIAL | Static path traced; live online path unverified |
| P1 | 252 GDScript / 23 gameplay scenes | NEXT | Continue navigation-critical coverage |
| P1 | Room-specific UI handoffs and restore | NEXT | Audit remaining non-combat paths |
| PARKED | Skills/combat mechanics | OUT OF SCOPE | Do not resume unless user changes priority |


## RECHECK_45 — Atlas of Scars descent picker and run-start recovery

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Picker validation, unlocked list and default selection | DONE | Keep sigil identity check before showing choices |
| P0 | Cancel/Android Back leaves pending sigil intact | DONE | Keep explicit Main Back candidate |
| P0 | Prepared descent rollback on save failure | CONFIRMED | Preserve as distinct transaction path |
| P1 | Unprepared descent async autosave window | STATIC RISK | Crash consistency not yet runtime-verified |
| P1 | Online run_start journal/retry/local commit | PARTIAL | Static path only; live server not exercised |
| P0 | Transition run_id revalidation | DONE | Do not assume original run survives transition |
| P1 | Remaining room-specific screens and restore | NEXT | Continue navigation-critical coverage |
| PARKED | Combat/skills mechanics | OUT OF SCOPE | Do not resume unless user changes priority |


## RECHECK_46 — DungeonDepthPass rendering/navigation boundary

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | DungeonDepthPass render-only responsibilities | DONE | Keep visual geometry separate from navigation |
| P0 | Furnishing/reserved/cut metadata vs blocked tiles | DONE | Do not use renderer metadata as passability |
| P0 | Base wall vs render wall during secret presentation | DONE | Respect secret interaction/transient state |
| P1 | Pixel occlusion and device frame timing | UNVERIFIED | Only investigate if screenshot observer requires it |
| P1 | Remaining room-specific transitions and restore | NEXT | Continue game-flow coverage |
| PARKED | Combat/skills mechanics | OUT OF SCOPE | Do not resume unless user changes priority |


## RECHECK_47 — DungeonViewport touch-to-tile pipeline

| Приоритет | Область | Статус | Следующий шаг |
|---|---|---|---|
| P0 | Screen/container/SubViewport/camera coordinate transforms | DONE | Recompute after resize, pan or zoom |
| P0 | 10 px tap-vs-drag threshold and touch/mouse signal timing | DONE | Preserve stationary-tap requirement |
| P0 | Normal movement vs special-object stationary tap | DONE | Treat as separate action paths |
| P0 | Room/modal/pause guards for special interactions | DONE | Re-check active room and overlay state |
| P1 | Physical Android coordinate calibration | UNVERIFIED | Device measurement only if later authorized |
| P1 | Remaining room-specific interaction and restore paths | NEXT | Continue source/scene audit |
| PARKED | Combat/skills mechanics | OUT OF SCOPE | Do not resume unless user changes priority |
