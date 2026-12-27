# RECHECK_37 — Chest reward receipt, presentation queue and release event bus

Дата: 2026-12-27. Фокус: фактический момент выдачи награды, отдельная ChestPresentation, Back semantics, multiple receipts, restore и роль RemoteControl event signal.

## 1. Важная коррекция: RemoteControl имеет две независимые функции

RemoteControl.gd совмещает:
1. debug control server (localhost WebSocket, screenshots/input/inspection/recording);
2. внутренний event signal event_emitted.

В _ready() non-debug build отключает process и возвращается до запуска TCP server. Но сам узел/сигнал не удаляется. emit_event() сначала всегда вызывает event_emitted.emit(event_type, payload), и только затем проверяет _enabled для записи события в debug ring buffer/передачи клиенту.

Следовательно:
- **CONFIRMED:** debug remote-control server выключен в non-debug build;
- **CONFIRMED:** внутренний event signal может продолжать доставлять события подписанным игровым системам, даже когда _enabled=false;
- **UNVERIFIED:** наличие autoload в каждой возможной экспортной конфигурации не доказывается одним GDScript; множество scripts обращаются к /root/RemoteControl как к общему autoload.

Это уточняет более раннее краткое описание RemoteControl как «debug-only»: сетевое управление debug-only, но event signal используется как внутриигровая шина.

## 2. Reward commit предшествует presentation

RunController._apply_chest_reward() применяет награду к state:
- изменяет currencies;
- добавляет items в inventory или auto-salvage queue;
- обрабатывает opening reward / treasure room flags;
- для treasure chest отмечает treasure_reward_claimed и prop opened.

После этого _emit_chest_reward_committed() сравнивает before/after snapshots, строит receipt:
- receipt_id (run/dungeon/floor/source/chest/tile/room identity);
- source (floor_chest или treasure_room);
- floor_id, tile, room_index, chest_quality;
- currencies delta;
- items delta (instance_id/item_id/quantity/rarity).

Receipt передаётся через _emit_grc_event() → RemoteControl.emit_event(). ChestPresentation подписана на event_emitted и вызывает present_receipt() при chest_reward_committed.

**CONFIRMED:** награда уже записана в run state до показа сундука. ChestPresentation — визуальный receipt/reward summary, а не место выдачи награды.

## 3. Очередь receipts и Back state machine

ChestPresentation:
- проверяет непустой receipt_id, наличие items/currencies и дедупликацию по receipt_id;
- добавляет receipt в очередь;
- если presentation не активна, сохраняет предыдущий focus, показывает surface, испускает presentation_started и начинает первый receipt;
- пока receipts в очереди, следующий открывается автоматически после закрытия предыдущего;
- presentation_finished испускается только когда очередь полностью опустела.

Back / ui_cancel:
- во время opening вызывает _reveal_now(): мгновенно завершает анимацию открытия и показывает rewards;
- после reveal и двух-frame guard вызывает _close_receipt();
- если в очереди есть следующий receipt, начинает его без освобождения общего pause owner;
- только после последнего receipt скрывает surface и испускает presentation_finished.

Кнопка Reveal/Continue следует той же двухфазной модели: первый press в opening reveal, следующий допустимый press закрывает receipt.

Следствие для автоматизации: один Back не всегда закрывает ChestPresentation. Первый Back во время открытия раскрывает reward; второй — закрывает его, если нет следующего receipt.

## 4. Pause ownership и связь с TrapLab

Main при создании ChestPresentation подключает:
- presentation_started → _pause_run_timer;
- presentation_finished → _on_chest_presentation_finished.

После завершения всей очереди Main:
1. возобновляет run timer;
2. обрабатывает drops, отложенные за chest presentation;
3. если текущая комната — trap и reward_claimed=true, deferred вызывает _on_trap_chamber_finished(true).

Это объясняет, почему TrapLab settlement может ожидать не только claimed flag, но и завершение chest reward presentation.

## 5. Restore и границы визуального receipt

reset_for_restore() очищает seen receipt ids и сбрасывает presentation queue/UI. Сами награды уже находятся в сохранённом run state и не зависят от того, успел ли пользователь закрыть receipt.

Поэтому после восстановления:
- не нужно повторно выдавать предметы из визуального receipt;
- отсутствие открытого chest animation не означает потерю loot;
- не считать receipt UI источником authoritative inventory state.

**CONFIRMED:** receipt animation и persisted reward state разделены.  
**PARTIAL:** точный порядок повторного визуального показа receipt после каждого типа autosave/restore зависит от момента сохранения; сам UI reset подтверждён.

## 6. Responsive geometry

ChestPresentation на viewport resize вызывает _layout():
- учитывает Android/iOS safe area, пересчитанную из physical display rect в viewport coordinates;
- центрирует карточку в safe rect;
- ограничивает ширину 632 px и высоту 1048 px;
- ограничивает artwork size и reward scroll;
- показывает постоянный scrollbar только если список наград не помещается;
- action button использует UIConstants.TAP_TARGET.

Значит, chest receipt coordinates также должны обновляться после orientation/viewport change.

## 7. Остальные экспортированные UI PackedScenes: инвентаризация

В экспортированном asset tree подтверждено 55 PackedScenes:
- 23 UI/gameplay scenes под .godot/exported/133200997;
- 32 hero look scenes под assets/assets/hero3d/looks/*/look.scn.

Из 23 gameplay scenes бинарные строки/script attachments просмотрены для:
TrapLabNative, SubclassPickPanel, SlotPickerPanel, EnemyRosterPanel, EnemyInfoModal, SlotDeleteConfirmModal, Main, DungeonConditionCard, EventModal, CurrencyRow, SettingsPanel, ActiveSkillsPanel, MetaMapSelectOverlay, SlotCard, ContinueGamePanel, OfflineReportPanel, CosmeticsPanel, StudioIntro, IdlePickerPanel, MetaMapView, ChestPresentation, InventoryPanel, InventoryItemRow.

Наблюдения:
- TrapLabNative scene — тонкий PackedScene с attached script; большая часть UI/presentation строится кодом.
- EnemyRosterPanel и EnemyInfoModal — тонкие scene roots; содержимое/ячейки создаются скриптами.
- SlotCard, CurrencyRow, InventoryItemRow — небольшие reusable components.
- DungeonConditionCard, ActiveSkillsPanel, OfflineReportPanel, CosmeticsPanel, IdlePickerPanel, ChestPresentation имеют более выраженную статическую иерархию.
- StudioIntro — thin scene + script.

Эта инвентаризация не означает, что все эти скрипты полностью закрыты. Idle/cosmetics/skills и некоторые account/utility surfaces остаются вне текущего приоритета.

## 8. Следующий проход

- Полностью пройти SettingsPanel, EnemyRosterPanel, DungeonConditionCard и reusable SlotCard/InventoryItemRow только в части screen/navigation states.
- Отдельно решить, включать ли IdlePicker/OfflineReport/Cosmetics в текущую карту игровых активностей; пока не возвращаться к skill/combat.
- Сопоставить оставшиеся 23 exported PackedScenes с attached scripts, динамическими child creation и Main callbacks.
- Затем проверить оставшиеся импортированные UI resources/shaders и сделать coverage audit всех 252 восстановленных GDScript.

Исследование не завершено. Без APK build, bot changes или phone tests.
