# RECHECK_25 — MetaMap interaction, event modal lifecycle, tutorial blockers and slot confirmations

Дата: 2026-12-27  
Фокус: UI/interaction states, navigation and screen automation. Боевые/skill mechanics не рассматриваются.

## 1. MetaMapView: что именно пользователь может нажать

**CONFIRMED.** `MetaMapView` не является простой картинкой. Это интерактивный Control с собственным input handling, pan, hit-test и набором допустимых узлов.

### Входные наборы состояния
При `set_meta_map()` карта получает:
- полный `meta_map` graph;
- `current_node_id`;
- `cleared_node_ids` → `_cleared_set`;
- `available_children` → `_available_set`;
- optional `return_node_id`;
- held keys and optional Atlas strip mapping.

### Hit testing и selection
- Позиции узлов вычисляются из layers/rows, ширины карты, child graph и deterministic noise от `_map_seed`.
- `_hit_test()` возвращает node ID только при попадании в hit radius соответствующего room type.
- На touch выбор фиксируется только если touch released на том же node, на котором начался press, и accumulated vertical drag меньше 8 px.
- Mouse selection аналогична: press/release на том же node, drag меньше 8 px.
- Vertical drag / PanGesture / mouse wheel перемещает карту; drag не должен превращаться в выбор узла.
- После hit-test node всё равно должен быть в `_available_set` либо совпадать с `_return_node_id`. Любой другой видимый узел не кликабелен.

**Критический вывод для бота:** карта может показывать уже пройденные и будущие узлы, но это не означает, что они доступны. Источник истины — `available_children`, а не цвет/положение/видимость узла. На тачскрине важна разница между коротким tap и вертикальным drag; случайный scroll может отменить выбор.

Источники: `MetaMapView.gd:431-551, 589-645, 686-898, 1370-1388`.

## 2. Meta Map confirmation: второй экран внутри карты

После успешного hit-test:
1. `MetaMapView.node_selected` испускает реальный node ID.
2. `MetaMapSelectOverlay._on_map_node_selected()` проверяет доступность child или разрешённого return node.
3. `_show_node_confirm_panel()` отключает hit-testing карты и создаёт отдельную confirmation surface.
4. На карточке есть Cancel и Enter (или Return to the Dungeon).
5. Только Enter испускает `child_selected`; Cancel удаляет confirmation и снова включает карту.

Это отдельное состояние UI, а не часть самой карты. Нельзя делать второй tap в той же координате автоматически: сначала нужно подтвердить, что появился нужный confirmation panel и его Enter действительно активен.

Источники: `MetaMapSelectOverlay.gd:347-379, 741-868`.

## 3. Event Modal: не все event nodes одинаковы

### Вход в event
`RunController.present_current_event()`:
- проверяет, что current node существует, ещё не cleared, run status RUNNING и room_type=event;
- извлекает event ID из pending outcome, active chain или node payload;
- если event definition отсутствует — очищает node;
- если choices пусты — автоматически разрешает event и очищает node без Event Modal;
- иначе испускает `event_modal_requested`.

Следовательно, event node может пройти автоматически и не показать окно выбора.

### Обычный event с choices
1. Main получает `event_modal_requested`, формирует player context и показывает Meta Map под Event Modal, если карта ещё не видна.
2. EventModal строит кнопки выбора динамически.
3. Choice requirement может отключить кнопку: текущая реализация проверяет orb/currency или stat amount.
4. При выборе кнопки все доступные choices сразу отключаются; EventModal отправляет один `event_choice_selected`.
5. Main вызывает `RunController.resolve_event_choice()`, отображает outcome.
6. Outcome panel показывает эффекты и кнопку Continue; если включена cinematic presentation, кнопка/состояние могут завершаться позже.
7. Только после Continue EventModal скрывается и испускает `event_dismissed`.
8. Main вызывает `finalize_event_node()`.

### Event chains
Если outcome содержит `chain_event_id` и chain depth ещё не достиг лимита, `finalize_event_node()` очищает pending outcome, поднимает следующий Event Modal и **не очищает текущий meta-map node**. Только после окончания цепочки вызывается `_clear_current_meta_map_node_and_emit()`.

**Критический вывод:** закрытие одного outcome не всегда означает возврат на выбор следующей комнаты. Может открыться следующий event в той же комнате. Бот должен считать event завершённым только когда модалка закрыта, нет нового pending event и meta-map node действительно перешёл в cleared/available-children состояние.

Источники: `RunController.gd:6290-6320, 7149-7224`; `Main.gd:7039-7055, 7502-7528`; `EventModal.gd:356-395, 435-472, 569-615, 833-870`.

## 4. Tutorial surfaces: отдельный persistent state и блокировки

**CONFIRMED.** Есть два связанных, но разных уровня tutorial state:

1. `TutorialDirector`: каталог карточек из ContentService, seen/completed/skipped, active lesson, skip-all. Состояние сохраняется в отдельный tutorial state file через `_save_state()`.
2. Opening tutorial: состояние находится внутри hero progression/run state и управляет специальными этапами первого запуска. Его нельзя считать тем же самым, что глобальный список tutorial cards.

`TutorialPopup.show_guide()`:
- устанавливает target/context;
- показывает spotlight/guide;
- задаёт `guide_pauses_simulation = reading`;
- reading card имеет Continue; non-reading guide имеет Close/другую action logic.
`show_opening_guide()` вызывает show_guide с reading=false и затем оформляет специальную речь/портрет.

Main проверяет `_tutorial_holds_simulation()`; если guide pausing, simulation debt сбрасывается и игровой tick не продвигается. Кроме того, tutorial popup может закрывать/откладывать карточки в зависимости от текущего overlay, tutorial readiness, event modal, results и других поверхностей.

**Практическое следствие:** tutorial popup не всегда блокирует симуляцию, но он может блокировать нужный tap или перехватывать внимание. Бот должен иметь отдельное состояние `tutorial_surface`, распознавать Continue/Close/Skip и не считать любой tutorial исчезнувшим после одного произвольного нажатия.

Источники: `TutorialDirector.gd:25-71, 94-129, 180-255`; `TutorialPopup.gd:49-152, 533-591, 1107-1247`; `Main.gd:1407-1416, 18344-18345, 18542-18620`.

## 5. Slot Picker / Continue: опасные повторные нажатия

### Новый слот
- Empty slot: один tap сразу испускает `slot_selected`.
- Existing slot: tap не выбирает слот, а открывает первый overwrite confirmation.
- Подтверждение первого уровня открывает второй confirmation.
- Только второй confirm испускает `slot_selected`.

### Continue slot
- В обычном режиме slot card не загружает, если `peek_slot_summary().loadable` false.
- Valid slot испускает `slot_load_requested`.
- Delete — отдельный destructive flow с двумя confirmations; есть блокировка удаления в некоторых account/league contexts.

**Практическое следствие:** одинаковый tap по существующей карточке нового слота может открыть confirmation, а не начать игру. Второй tap по тому же месту не должен автоматически считаться согласием. В автоматике все destructive confirmations должны быть распознаны отдельно и требовать явного решения.

Источники: `SlotPickerPanel.gd:383-451`; `ContinueGamePanel.gd:384-398, 487-556`; `Main.gd:23472-23535`.

## 6. Уточнённая модель UI states для бота

К предыдущей модели RECHECK_24 добавляются следующие независимые под-состояния:

| Подсистема | Состояния, которые нужно различать | Почему |
|---|---|---|
| Meta Map | map idle / panning / node pressed / confirmation / transition | tap, drag и confirm — разные действия |
| Event | choice list / choice selected / outcome / cinematic / continue / chained event / dismissed | Continue может открыть следующий event |
| Tutorial | hidden / opening speech / reading guide (pause) / non-pausing guide / card queue | некоторые подсказки блокируют tick и/или input |
| Slot Picker | empty slot / existing slot / overwrite confirm 1 / overwrite confirm 2 | повторный tap может привести к destructive action |
| Continue | loadable / non-loadable / async read / transition / restore / results | экран слота не доказывает успешное восстановление |
| App | foreground / focus lost / paused / resumed | gesture cancellation и autosave behavior зависят от lifecycle |

## 7. Новые требования к безопасной навигации

1. Meta Map: выбирать только ID из `available_children`; визуально видимый узел не равен доступному.
2. Различать tap и pan; для тач-управления проверять press/release на одном узле.
3. После выбора узла ждать confirmation panel; Enter — отдельная операция.
4. Event flow считать закрытым только после `event_dismissed` и отсутствия chained event/pending outcome.
5. Если event не имеет choices, ожидать auto-clear и не искать несуществующую кнопку.
6. Tutorial state — отдельная блокирующая поверхность; не отправлять действия под ней.
7. Existing save slot при New Game требует двойного подтверждения; destructive actions должны быть gated.
8. Любой overlay/action должен иметь postcondition, иначе повторный tap может выбрать не то действие.

## 8. Следующий focused pass

- Полная таблица всех `Main` back surfaces, modal layers и UI signal connections.
- Полный state/status matrix RunController и условия автоматического/ручного открытия Meta Map.
- Opening tutorial stage machine: этапы, входные события, действия, когда скрывается minimap и что блокирует navigation.
- Все room types с отдельными экранными ветками: shop, fountain, treasure, blacksmith, trap, event, boss; только экранный/state flow.
- Recovery при закрытии приложения на map confirm/event outcome/tutorial/transition.
- Затем сцены: Main.tscn → attached script paths → конкретные controls, чтобы определить стабильные anchors для будущего screen observer.

Никаких тестов на устройстве не проводилось; это статический анализ восстановленных GDScript.
