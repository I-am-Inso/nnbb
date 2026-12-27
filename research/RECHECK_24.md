# RECHECK_24 — Game flow, screen state machine, dungeon navigation and persistence

Дата: 2026-12-27  
Фокус: **только работа игры как автомата экранов/состояний и исследование подземелий**. Навыки, билды, урон и боевая механика исключены, кроме случаев, когда combat state блокирует переход или сохранение.

Статусы доказательств: CONFIRMED — прямой кодовый путь; PARTIAL — подтверждена часть пути; STATIC RISK — риск из статического анализа; UNVERIFIED — нужен дополнительный разбор.

## 1. Главная архитектурная находка: один Main, несколько уровней состояния

**CONFIRMED.** В игре нет необходимости считать каждый экран отдельной сценой. `Main.gd` — основной root/controller, который держит ссылки на menu, character select, tier select, hub, run panel, results, continue/slot picker и множество overlay-панелей. `_hide_all_screens()` переключает видимость существующих панелей, а `_show_main_menu()`, `_show_game_menu()`, `_show_run_panel()`, `_show_results_panel()` управляют основными поверхностями.

Это означает, что одна только проверка наличия процесса/сцены Main не определяет текущий экран. Нужно отдельно классифицировать:
- верхнеуровневую поверхность;
- поверх неё открытые modal/overlay;
- состояние переходной анимации;
- внутреннее состояние run;
- состояние приложения foreground/background.

Источники: `Main.gd:1175-1430, 4162-4207, 9386-9410, 13143-13220, 17089-17150, 17216+`.

## 2. Верхнеуровневая карта экранов

```mermaid
flowchart TD
    A[Main Menu] -->|New Game| B[Slot Picker]
    B -->|slot + transition| C[Character Select]
    C --> D[Tier / Dungeon Select]
    D -->|Start + enter transition| E[Run Panel]
    A -->|Continue| F[Continue Slots]
    F -->|async read + transition| G{Restored state}
    G -->|run_state empty| H[Hub]
    G -->|active run| E
    G -->|terminal run| I[Results]
    E -->|room cleared / descend| J[Meta Map Overlay]
    J -->|select child + confirm| K[Node Transition]
    K --> E
    J -->|event node| L[Event Modal]
    L --> J
    E -->|completed / escaped / defeated| I
    I -->|Back to Hub| H
    I -->|Run Again| D
    H --> D
    H -->|Back| C
```

Схема — укрупнённая модель. League/online, tutorial, training, Atlas Tower и дополнительные модальные поверхности имеют собственные ветки и будут исследованы отдельно.

### Новый запуск

1. Main Menu → `_on_new_game_button_pressed()`.
2. В обычном offline path открывается Slot Picker; если offline account пустой, есть отдельная ветка создания.
3. Выбор слота проходит через `SlotTransitionPresentation` и `_complete_new_slot()`.
4. Затем Character Select → Tier Select.
5. `_on_tier_start_pressed()` защищён от повторного нажатия через `_descend_tap_busy`; вызывает `_begin_new_run()`.
6. `_begin_new_run()` ставит `_dungeon_entry_intro_in_progress`, ждёт закрытия dungeon transition и только под закрытым переходом создаёт run.
7. `RunLifecycleService.start_run()` вызывает `RunController.start_run()`; тот создаёт run ID/seed, meta-map, выбирает первый node и инициализирует первую комнату.
8. После старта Main показывает Run Panel, обновляет floor view, вызывает autosave и только затем заканчивает переход/entry intro.

**Важный вывод для автоматики:** не нажимать следующий элемент только потому, что предыдущая кнопка исчезла. У каждого шага есть промежуточный transition/busy flag. Успешный запуск подтверждается одновременно появлением Run Panel и наличием активного run identity/status.

Источники: `Main.gd:18030-18038, 18267+, 20860-20890, 22104-22325`; `RunLifecycleService.gd:159-197`; `RunController.gd:864-1055`.

### Continue / восстановление

1. Continue Game → Continue panel.
2. Карточка слота проверяется через `peek_slot_summary()`; не-loadable слот не запускает чтение.
3. `begin_game_read()` запускает чтение файла в WorkerThreadPool.
4. `_start_slot_transition("continue", ...)` показывает отдельную переходную анимацию.
5. По завершении вызывается `_complete_continue_slot()`, который дожидается результата чтения и проверяет, что контекст чтения всё ещё актуален.
6. Восстановление идёт через `SaveLoadService.restore_run_state()` → `RunController.load_state()`, затем загружается profile.
7. Если run_state пустой — восстанавливается hub. Если run активен — Run Panel. Если статус уже terminal — Results Panel.

Асинхронное чтение специально отбрасывает устаревший результат, если изменился active slot, orb owner/access state, подпись семейства save-файлов, файл/backup или UI context. Это сильная защита от гонки при переключении слотов/сохранений.

Источники: `Main.gd:23345-23535, 23600-23720`; `SaveLoadService.gd:549-665, 952-1008`.

## 3. Внутренний автомат подземелья: это граф комнат, а не один непрерывный этаж

**CONFIRMED.** В начале run `RunController.start_run()` строит `meta_map`, ставит `current_node_id` в первый узел первого слоя и создаёт `dungeon_floor` для этого узла. После завершения комнаты узел отмечается cleared, а его children становятся `available_children`. Выбор child меняет current_node_id и создаёт новое состояние комнаты.

Основные данные:
- `meta_map.current_node_id` — текущая комната/узел;
- `meta_map.nodes` — граф узлов и их room_type/payload/children;
- `meta_map.cleared_node_ids` — уже пройденные узлы;
- `meta_map.available_children` — допустимые следующие узлы;
- `meta_map_overlay_pending` — карта маршрута ожидает показа;
- `dungeon_floor` — геометрия текущей комнаты, герой, fog, stairs, enemies, chests, doors;
- `run_id`, `dungeon_id`, `seed` — идентичность конкретного run.

`select_meta_map_node()` отвергает self-jump, уже пройденный узел и любой node, отсутствующий в `available_children`. При выборе очищает children, меняет current_node_id, вызывает `_initialize_dungeon_floor()` и обновляет слой/модификаторы.

**Практическое следствие:** бот должен считать карту маршрута отдельным уровнем навигации. Миникарта ведёт героя внутри текущей комнаты; Meta Map выбирает следующую комнату в графе. Это два разных типа целей и два разных цикла подтверждения.

Источники: `RunController.gd:864-1055, 6235-6275, 6521-6615`.

## 4. Исследование комнаты и выход на карту маршрута

### Внутри комнаты

- `DungeonViewport` преобразует экранные координаты в tile через projection/pick-cell.
- `DungeonMinimap` преобразует координату тапа по миникарте в tile и передаёт `tile_clicked` в viewport host.
- `DungeonMinimap._nearest_mapped_floor()` ищет ближайшую клетку пола в радиусе SNAP_RADIUS; не принимает стены и неизвестные нулевые клетки. Sketch floor допустим, потому что имеет floor channel даже с меньшей alpha.
- `Main._on_dungeon_tile_clicked()` обрабатывает специальные цели (fountain/lore/secret/trap) отдельно, а обычную клетку отправляет в `_request_dungeon_move()`.
- `_request_dungeon_move()` отклоняет ввод во время активных presentation/ritual/secret-opening и просит RunLifecycleService/RunController построить маршрут.
- Принятый маршрут остаётся в `dungeon_floor.queued_path` / `queued_target`; движение исполняется пошагово игровым симулятором. Это не мгновенная телепортация к точке.

Миникарта возвращает `identity` конкретного floor, `size`, RGBA cells, known bounds, stairs и suppressed. Новый identity — надёжный признак, что floor state сменился и прежние tile coordinates больше нельзя использовать.

Источники: `DungeonMinimap.gd:155-185, 271-324`; `DungeonViewport.gd:60-206`; `Main.gd:5445-5470, 29071-29137`; `DungeonFloorView.gd:7616-7724`.

### Достижение выхода

1. Когда герой попадает в stairs descent area, `RunController._queue_stairs_choice()` очищает queued path и меняет status на `AWAITING_STAIRS`.
2. В UI это состояние отражается доступностью descend action; отдельно существует `room_clear_descend_armed`.
3. `Main._on_descend_button_pressed()` проверяет статус/armed, блокировку перехода и overweight.
4. Если на исследованной части карты остался сундук, сначала показывается подтверждение «оставить сундук».
5. После этого вызывается `resolve_stairs_choice()`; оно перепроверяет положение героя и тип текущей комнаты, затем очищает текущий meta-map node.
6. Если у узла есть children, игра передаёт их в Meta Map Overlay. Если это terminal boss без children — завершает run.

Важно: status `AWAITING_STAIRS` — не то же самое, что уже открытая карта. Это состояние готовности к действию выхода. Сам UI descend может быть отдельным следующим шагом.

Источники: `RunController.gd:3978-3993, 4529-4625, 6521-6615`; `Main.gd:26958-27013`.

## 5. Meta Map: два шага выбора и отдельный event flow

**CONFIRMED.** Открытие карты:
- Main принимает `meta_map_overlay_requested`, останавливает run tick timer;
- при первом открытии запускает transition kind `map`;
- показывает `MetaMapSelectOverlay.show_for()`;
- overlay вызывает `Main._pause_run_timer()`.

Выбор обычного node — двухшаговый:
1. `MetaMapView` выдаёт `node_selected`.
2. Overlay проверяет, что node является available child (либо разрешённым возвратом в текущую комнату), открывает confirmation panel и испускает `node_previewed`.
3. Только кнопка Enter испускает `child_selected`.
4. Main повторно валидирует доступность node, показывает transition, вызывает `RunController.select_meta_map_node()`, скрывает карту и инициализирует следующую комнату.

Таким образом, один тап по узлу карты не означает вход в комнату: после него может появиться карточка подтверждения. Автоматике нужно дождаться подтверждения/новой комнаты.

### Возврат к текущей комнате

Карта может показывать Return to current node только при валидном `_meta_map_return_scope`: run/controller instance, run_id, dungeon_id, seed и current node должны совпадать; run должен быть активным, floor существовать, текущая комната не должна быть event. Это не универсальная кнопка закрытия карты.

### Event node

Event node имеет отдельный путь: Main вызывает `select_meta_map_node()`, затем `present_current_event()` и открывает Event Modal. Не следует ожидать стандартный room transition и обычный dungeon floor для event node. После выбора события игра отдельно завершает event node и возвращается к маршруту.

### Escape из Meta Map

Закрытие карты/уход из подземелья — не один и тот же action. Escape из карты показывает отдельное подтверждение с кнопками Press On и Flee Dungeon; только Flee Dungeon испускает `escape_requested`.

Источники: `Main.gd:5877-6018, 6019-6115`; `MetaMapSelectOverlay.gd:243-289, 331-380, 741-889`; `RunController.gd:6235-6275`.

## 6. Переходные анимации — реальные блокирующие состояния

### DungeonTransitionOverlay

- `_begin_dungeon_transition()` создаёт CanvasLayer layer 122, сбрасывает simulation debt и запускает cover.
- Переход имеет signal `covered`; код меняет игровое состояние после cover, пока экран закрыт.
- `_finish_dungeon_transition()` ждёт `reveal()`, освобождает текущую ссылку и удаляет overlay.
- `_owns_covered_dungeon_transition()` проверяет, что transition всё ещё тот же объект и действительно полностью закрыл экран.
- Во время живого transition ввод должен считаться заблокированным; `_handle_back_request()` сразу возвращается, если transition активен.

Переходы используются для enter/map/node/boss/elite. Headless mode пропускает визуальный overlay, поэтому визуальная длительность не универсальна.

### SlotTransitionPresentation

Новая игра и Continue используют отдельный CanvasLayer:
- новый слот: default duration около 7.2 s;
- Continue: около 5.9 s;
- есть Skip;
- destination вызывается только после commit под чёрным экраном;
- после destination идёт reveal.

**Вывод:** не строить автоматику на фиксированных задержках. Переходы имеют разные длительности, могут быть пропущены, отменены, сокращены motion settings или вообще отсутствовать в headless. Нужны признаки завершения и подтверждение следующего состояния.

Источники: `Main.gd:5814-5848, 23495-23535, 22104-22325`; `DungeonTransitionOverlay.gd:116-269`; `SlotTransitionPresentation.gd:108-164, 172-194, 433-485`.

## 7. Back / Android Back — центральный dispatcher

**CONFIRMED.** `Main._handle_back_request()` сначала ищет верхнюю активную поверхность из списка back surfaces и выбирает topmost по CanvasLayer/layer/z-order. Если найдена — вызывает связанное действие закрытия. Если поверхностей нет, fallback зависит от главного состояния:
- hub → character surface;
- run panel → escape confirmation;
- results → back to hub;
- offline main menu → выход из offline mode;
- иначе autosave/flush и quit.

Во время slot/new-game/dungeon/boss transition back игнорируется. Поэтому Android Back — не безопасная универсальная команда «закрыть окно». Во время run он может инициировать retreat confirmation.

Для бота нужен собственный безопасный back policy: сначала определить точную верхнюю поверхность и только затем нажимать соответствующую кнопку; не посылать back вслепую.

Источник: `Main.gd:2574-2710`.

## 8. Игровой tick, пауза и блокирующие поверхности

Main не просто вызывает «один шаг на кадр». Он накапливает simulation debt, умножает время на run pace и вызывает `RunController.advance_step()` ограниченное число раз за frame. Цикл останавливается/сбрасывает debt при:
- `_sim_paused` или SceneTree pause;
- активном transition;
- dungeon entry intro;
- boss intro/cinematic;
- fight moment;
- trap chamber view;
- tutorial/hero-thought hold;
- открывшейся Meta Map;
- некоторых pending reward/overlay handoffs.

Meta Map явно останавливает run tick timer и берёт pause ownership. Отдельные presentation (например chest) также подключены к pause/resume timer.

**Практическое следствие:** экран может визуально оставаться Run Panel, но симуляция уже остановлена из-за modal/presentation. И наоборот, overlay может закрыться, но simulation не возобновится, пока не отпущен pause depth. Экранный классификатор должен иметь отдельный флаг `simulation_running/paused`, а не выводить его только из видимости Run Panel.

Источники: `Main.gd:3201-3278, 3310-3410, 4839-4850, 7682-7710`; `RunController.gd:1084-1277`.

## 9. Save/load как часть игрового автомата

### Формат и восстановление

- Текущий `SAVE_VERSION=33`; миграции идут от старых версий к актуальной.
- Payload разделяет `profile_state`, `account_state`, `run_state`, idle grind и audio settings.
- `run_state` пустой — сохранён hub; непустой — run state восстанавливается.
- Новый формат save sealed HMAC-SHA256; legacy CRC/старые JSON читаются по compatibility path, если разрешено состоянием reseal.
- Запись идёт во временный `.tmp`, затем текущий файл перемещается в ротацию до трёх backup и temp переименовывается в основной путь.
- При невалидном основном save `_read_game_candidate()` пытается прочитать .bak1–.bak3.
- SaveLoadService также выполняет migration и validation перед выдачей payload.

### Autosave

- В run каждый продвинутый logic tick помечает состояние dirty.
- Периодический autosave interval: 15 секунд.
- Отдельные изменения используют debounce около 1 секунды.
- На application pause/focus out/close вызывается autosave и flush уже ожидающих async writes.
- Async save имеет completion signal; Main проверяет request_id и path, а событие `autosave_committed` появляется только после успешного completion в подходящем запросе.

**Критически важное ограничение:** `SaveLoadService.can_save_run()` запрещает сохранение во время активного боя или pending combat rewards (кроме специального post-defeat case). Поэтому вызов autosave при application pause не гарантирует, что активный run реально записан. `flush_pending_sync()` завершает уже поставленные записи, но не делает разрешённым новый save в запрещённом состоянии. Кроме того, Main сбрасывает dirty flag после постановки async save; при неуспехе ошибка отражается в completion/status. Для надёжного бота нужно проверять именно успешный commit, а не факт вызова save или потери фокуса.

Источники: `SaveLoadService.gd:316-420, 422-547, 549-705, 705-795, 952-1008, 3094-3180`; `Main.gd:3201-3278, 23275-23340, 26741-26772`.

## 10. Диагностический интерфейс RemoteControl — очень полезен, но только debug

**CONFIRMED.** В APK есть `RemoteControl.gd`:
- работает только при `OS.is_debug_build()`;
- запускается при `GRC_ENABLE=1` или автоматически на Android debug;
- TCP listener привязан к `127.0.0.1`, default port 9876;
- WebSocket команды поддерживают screenshot, tap/tap_at, drag, input record/replay, scene tree, node state, list buttons, UI describe, wait_for, property reads, event poll/wait, assertions, watches и pre/post-event video clips;
- `Main._emit_grc_event()` отправляет screen/run/modal events в RemoteControl;
- event ring ограничен 2,000 событиями и сообщает, если старые записи были отброшены.

Это может быть отличным диагностическим каналом для будущих тестов на debug-сборке: вместо OCR можно получать точные видимые controls, node paths, enabled/disabled, bounding boxes и события. Но release build отключает RemoteControl; в обычной установленной игре нельзя считать его доступным. `eval` позволяет выполнять Godot Expression в контексте узла, поэтому это инструмент тестирования с высоким уровнем доступа, а не публичный безопасный API. Никаких действий через него сейчас не выполнялось.

Источники: `RemoteControl.gd:1-202, 528-573, 808-875, 1135-1270, 1439-1517, 2113-2155`; `Main.gd:29777-29845`.

## 11. События, которые можно использовать как контрольные точки

В Main обнаружены event names:
- `screen_changed` и `screen_arrived_main_menu/character_select/hub/run_panel`;
- `dungeon_entry`;
- `meta_map_overlay_opened`;
- `floor_descent_started`;
- `meta_map_node_selected`;
- `autosave_committed`;
- `ui_modal_opened` / `ui_modal_closed_heavy`.

Но telemetry не является полной картой UI: не каждый modal/overlay обязан генерировать отдельный `screen_changed`. Событие screen_changed может появиться до окончания fade/transition. В будущем event должен быть подсказкой для классификатора, а не единственным подтверждением экрана.

Источник: `Main.gd:5877-6115, 9386-9410, 13143-13220, 17135-17150, 22270-22285, 29777-29845`.

## 12. Архитектурные требования к будущему боту (пока только выводы)

1. Иметь иерархический State Observer: app foreground → top-level screen → modal/overlay → transition → run phase → persistence status.
2. Использовать composite run identity: `run_id + dungeon_id + seed + current_node_id + floor identity`. Не применять координаты/решения от предыдущего floor.
3. Разделить Room Navigator (tile path внутри комнаты) и MetaMap Navigator (выбор следующего node).
4. Любое действие выполнять как transaction: precondition → один input → ожидание → postcondition. Повторять tap только после проверки, что первый не был принят.
5. Не считать исчезновение анимации доказательством завершения действия. Проверять новую поверхность и соответствующее state identity.
6. Не использовать Android Back как универсальное закрытие. Сначала определить topmost overlay и ожидаемое действие.
7. Для выхода проверять сундуки/подтверждение, статус AWAITING_STAIRS/room_clear_descend_armed и появление доступных children.
8. Для сохранений проверять completion/success, а при активном бою не считать app pause надёжным checkpoint.
9. Если debug RemoteControl когда-либо доступен в отдельном тестовом окружении, использовать его для диагностической телеметрии; не делать его зависимостью release-бота.

## 13. Следующая очередь именно по выбранному фокусу

P0:
- Полный inventory верхнеуровневых экранов, overlay/modal surfaces и их входных/выходных сигналов.
- Разобрать `MetaMapView.gd`: как визуальный граф показывает available/cleared/current nodes, скрывает/скроллит ветки и что именно кликабельно.
- Разобрать все ветки Event Modal → choice → node clear → next map.
- Разобрать полный state/status matrix RunController: RUNNING, AWAITING_STAIRS, COMPLETED, DEFEATED, ESCAPED, TIMED_OUT и переходы между ними.
- Проверить recovery при app pause/resume, focus loss, process recreation, corrupted save, async read cancel, cloud restore pending.

P1:
- 55 scene resources: установить связи Main.tscn → panels/overlays → script attachments, control paths и стабильные UI anchors.
- Все 252 скрипта: классифицировать оставшиеся screen/controller/service/presentation scripts и их call graph.
- Полный input map: touch, mouse, swipe, pinch, hardware back, modal back, gesture cancellation.
- Проверить загрузку ресурсов/прогрев и причины задержек при смене комнаты/дungeons.

P2:
- TrapLab и прочие специальные комнаты только как отдельные state branches (не как боевой анализ).
- Atlas Tower map/segment UI, если он использует другой экранный flow.
- Online/league flows отдельно от базового offline path.

## 14. Ограничения и уверенность

- **CONFIRMED:** single-Main panel architecture, new-game/continue flow, run/meta-map state machine, two-step map-node selection, transition cover/reveal, back dispatcher, save/autosave restrictions, debug-only RemoteControl.
- **PARTIAL:** полная матрица всех модальных поверхностей, event flows и всех terminal statuses ещё не завершена.
- **STATIC RISK:** autosave on app pause may be rejected while active combat/pending rewards; only completion verifies success.
- **UNVERIFIED:** фактическое поведение на текущей установленной версии/устройстве и release/debug configuration. Игра не запускалась, телефон не использовался.

Никаких APK не собирали; Android-бот не меняли; телефонные эксперименты не проводили.
