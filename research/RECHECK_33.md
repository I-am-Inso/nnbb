# RECHECK_33 — Destructive confirmations, slot replacement and salvage commit paths

Дата: 2026-12-27. Фокус: точная семантика Confirm/Cancel/Back для слотов, удаления персонажа, salvage, снятия условий и предупреждения перед спуском.

## 1. Двухшаговая модель

`SlotDeleteConfirmModal.gd` — общий компонент для `kind="overwrite"` (SlotPickerPanel) и `kind="delete"` (ContinueGamePanel). Хранит slot index, step, kind и summary. Confirm испускает `confirmed(slot_idx, step, kind)`; если обработчик переключил step 1 → 2, окно остаётся открытым. Если step не изменился, окно закрывается. Cancel испускает `cancelled` и закрывает окно.

## 2. Перезапись существующего offline slot

Цепочка:
1. Выбор занятого слота → `open_first_confirm()`.
2. Confirm #1 → `open_second_confirm()`; отображается Final Confirmation, имя персонажа или Recovery needed.
3. Confirm #2 → `slot_selected.emit(slot_idx)`.
4. Main проверяет transition, индекс, pending stash intent; flush pending saves; запускает SlotTransition.
5. После transition `_complete_new_slot()` устанавливает `_pending_character_slot` и открывает Character Select.
6. **Фактический reset профиля происходит только при Character Start:** `_on_character_start_pressed()` вызывает `reset_profile_for_new_game()`, затем активирует выбранный slot.
7. Далее first-run может сразу войти в Rat Nest T1 tutorial; established profile — в Hub.

**CONFIRMED:** второе подтверждение ещё не означает, что слот перезаписан или игра запущена. Между ним и reset — transition и Character Select. Cancel на любом шаге очищает pending character name и не меняет слот.

## 3. Удаление персонажа из Continue Game

Два подтверждения: первый открывает Final Confirmation, второй запускает commit.

- **Offline:** `SaveLoadService.delete_slot(slot_idx)`, затем `refresh()`. Это локальная операция после второго Confirm.
- **League:** испускается `entry_delete_requested(entry_id)`; Main проверяет busy state и отправляет `hero_delete` через League client. Успех приходит отдельным server response, после чего очищаются связанные локальные run/kept-save/preferences и обновляется roster. Возможны отказы из-за active expedition, busy, account review или сезонного лимита.

Cancel сбрасывает pending delete index/data. Online нельзя считать удаление завершённым после нажатия кнопки — нужно ждать server success и исчезновения героя из roster.

## 4. Salvage: mark → preview → commit

1. Вход в salvage mode очищает прежние отметки и показывает footer.
2. Выбор предметов меняет только `_salvage_marked`; уничтожения пока нет.
3. Tally строит preview count/Dust/orbs; Confirm disabled при нулевом count.
4. Salvage открывает `SalvageConfirmModal` с количеством и reward breakdown.
5. Back/Cancel в modal закрывает только confirmation и очищает ghost preview. Salvage mode и отмеченные предметы остаются.
6. Отдельная footer Cancel вызывает `_exit_salvage_mode()`, очищает marked set и выходит из режима.
7. Confirm испускает `salvage_items_requested(instance_ids)`.

### Offline
Main направляет список в `InventoryUIController.on_salvage_items_requested()`. Повторно проверяется opening-action lock и RunService; фактическая операция — `RunService.salvage_items()`. Затем UI выходит из режима, обновляет инвентарь/run summary и показывает результат. Preview — не commit; итог берётся из результата операции.

### Online / League
`_league_salvage()` разделяет eligible stash items, допустимые league drops и pending/run-locked/unsettled items. Eligible items отправляются server batches; drops текущего run могут быть локально переведены в paid/settled receipt; недоступные элементы попадают в blocked/found branch. `_league_on_salvaged()` применяет server-confirmed dust/orbs/contracts, обновляет item views и продолжает очередь. Commit асинхронный и может быть частичным.

**CONFIRMED:** Back в confirmation modal не выходит из salvage mode; footer Cancel — отдельная команда выхода.

## 5. Generic styled confirmations: Back ≠ Cancel button

`_create_styled_confirm_dialog()` строит Cancel button, который удаляет overlay и затем вызывает optional `on_cancel`. Но Back dispatcher для некоторых overlay вызывает только `queue_free`, не выполняя этот callback.

Проверено:
- Escape confirmation: Back удаляет overlay; timer resumes через `tree_exiting`; retreat callback не вызывается.
- Unclaimed chest warning: Back удаляет warning; bound `_on_descend_button_pressed(true)` не вызывается — спуска нет.
- Remove Condition confirmation: Back удаляет окно; `_remove_condition()` не вызывается — условие остаётся.
- Condition removal error dialog: Close/Back только закрывает сообщение.
- Training Results: Back вызывает отдельный `_close_training_results()`.
- League Run dialog: Back вызывает `_league_run_dialog_back()`, закрывает окно и затем `_on_back_to_title_pressed()`; это не обязательно эквивалент кнопке Cancel.
- Вложенный Active Skills refund dialog не указан самостоятельным back candidate; candidate — родительский ActiveSkillsPanel, поэтому Back закрывает родительскую панель.

**CONFIRMED:** безопасная семантика Back должна проверяться отдельно от callback кнопки Cancel. **STATIC RISK:** новые generic dialogs могут иметь значимый optional `on_cancel`, который не будет вызван при прямом `queue_free`.

## 6. Descend warning

Если на этаже остался сундук, Descend открывает `UnclaimedChestWarning`. Confirm вызывает `_on_descend_button_pressed(true)`, где повторно проверяются run status, transition и overweight; затем разрешается stairs/MetaMap. Back удаляет warning без вызова confirm callback.

## 7. Модель состояний наблюдателя

| Сценарий | Последний Confirm | Надёжный признак успеха |
|---|---|---|
| Slot overwrite | Slot Transition → Character Select | Character Start завершён, активен новый профиль/слот |
| Offline delete | delete_slot + refresh | слот исчез из summary/list |
| League delete | server request pending | server success и герой исчез из roster |
| Offline salvage | local RunService commit | предметы отсутствуют, inventory refreshed, reward receipt |
| League salvage | server batch queue | server response и обновлённые item views/rewards |
| Descend with chest | stairs resolution | MetaMap/node transition или другой ожидаемый run state |
| Remove condition | modifier removal | condition/preparation state обновлён |

Исчезновение модалки не доказывает успех: это может быть cancel, Back, transition, server wait или следующий шаг двухэтапного подтверждения.

## 8. Остаток

**PARTIAL:** основные destructive flows разобраны, но полный каталог всех call sites `_create_styled_confirm_dialog()` и всех вложенных confirm modals ещё не закрыт. Следом — online/League account flow, затем room-specific handoffs/recovery для shop, fountain, treasure door, TrapLab и Atlas Tower.

Без APK build, bot changes или phone tests.
