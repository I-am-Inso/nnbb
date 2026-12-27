# RECHECK_32 — Back dispatcher, modal precedence and CanvasLayer stack

Дата: 2026-12-27  
Фокус: Android/system Back, `ui_cancel`, фактический выбор верхней поверхности, подтверждения и статические CanvasLayer/z-index.

## 1. Краткий вывод

В игре нет простого правила «Back закрывает последний открытый экран». Main поддерживает централизованный список back-surfaces, но выбирает действие не по порядку списка: он проверяет видимость кандидатов, затем сравнивает фактический CanvasLayer, сумму z-index по цепочке родителей и, при равенстве, порядок узлов в дереве сцены.

Это означает, что для корректного наблюдателя недостаточно знать, какой экран был открыт последним. Нужно определить текущую видимую поверхность, её реальный слой и доступное действие Back. Некоторые поверхностные окна намеренно имеют пустое действие и поглощают Back без закрытия.

Классификация:
- **CONFIRMED** — прямо следует из восстановленного GDScript.
- **PARTIAL** — подтверждён основной путь, но не все динамические варианты.
- **STATIC RISK** — возможная неоднозначность по статической логике; runtime-дефект не утверждается.
- **UNVERIFIED** — нужен runtime/визуальный материал, который в этом read-only этапе не используется.

## 2. Два входных пути Back

### 2.1 Android / оконное системное событие

В `Main.gd` обработчик уведомлений получает `NOTIFICATION_WM_GO_BACK_REQUEST` и напрямую вызывает `_handle_back_request()`. Это отдельный путь от обычного `ui_cancel`.

При закрытии окна (`NOTIFICATION_WM_CLOSE_REQUEST`) выполняются autosave, сохранение league progression, flush pending saves и затем `get_tree().quit()`. Это не эквивалент обычному Back.

### 2.2 Клавиатурный / action-путь

`scripts/ui/ui_constants.gd::route_back_input(event)`:
1. принимает только событие действия `ui_cancel`, которое нажато;
2. находит `/root/Main`;
3. проверяет наличие `_handle_back_request` и флаг `_back_dispatching`;
4. для не-repeat события вызывает Main dispatcher;
5. помечает input handled и возвращает true.

Повтор клавиши (echo) не запускает повторный dispatch, но событие всё равно помечается обработанным.

Многие модальные/экранные скрипты вызывают `UIConstants.route_back_input(event)` в начале своего input handler. Если функция вернула true, их локальный обработчик уже не выполняет второе закрытие. Main также имеет ранние guards в `_input`: активный dungeon transition блокирует input; ряд cinematic/presentation поверхностей передаёт Back в dispatcher или перехватывает его.

**CONFIRMED:** Android system Back и `ui_cancel` сходятся к одному центральному диспетчеру, но входят в него разными путями.  
**CONFIRMED:** `Main._unhandled_input()` сам по себе не является общим Back dispatcher — в исследованном коде он обрабатывает F8 для DebugOverlay.  
**CONFIRMED:** `NOTIFICATION_WM_GO_BACK_REQUEST` напрямую вызывает dispatcher.

## 3. Как Main выбирает поверхность

Источник: `Main.gd::_back_surface_entries()`, `_handle_back_request()`, `_back_surface_layer()`, `_back_surface_z()`.

Алгоритм:
1. Собирается список кандидатов с парой `[node, action]`.
2. Невалидные, queued-for-deletion и невидимые кандидаты пропускаются. Для CanvasLayer проверяется `visible`; для CanvasItem — `is_visible_in_tree()`.
3. CanvasLayer-значение берётся у самого узла, если это CanvasLayer, иначе ищется ближайший родительский CanvasLayer; если его нет, слой равен 0.
4. Приоритет сравнивается по CanvasLayer.
5. При равном CanvasLayer сравнивается сумма z-index по цепочке CanvasItem с учётом `z_as_relative`.
6. При равном слое и z-index выбирается узел, который позже в порядке дерева сцены (`is_greater_than()`).
7. Вызывается ровно одно выбранное действие. Если строка действия пустая, dispatcher всё равно завершает обработку: Back поглощён без закрытия.

Следовательно, порядок элементов в массиве `_back_surface_entries()` — не фиксированный приоритет «первый в списке всегда сверху». Это лишь набор кандидатов; фактическое решение динамическое.

**CONFIRMED:** выбранная поверхность определяется фактическим слоем/z/tree-order.  
**STATIC RISK:** при совпадающих CanvasLayer и z-index итог зависит от текущего порядка узлов в дереве; для динамически созданных слоёв он может отличаться между разными состояниями интерфейса.

## 4. Инвентарь значимых CanvasLayer

Это значения, найденные в восстановленном GDScript, а не полный runtime-снимок всех возможных слоёв.

| Layer | Найденное назначение | Примечание |
|---:|---|---|
| 50 | Main VFX layer | Эффекты; не обязательно back-surface |
| 60 | Achievement unlock banner | Визуальный баннер |
| 62 | Elite Echo presentation; Lore Codex | Разные динамические поверхности; проверять видимость и родителя |
| 63 | Lore reveal modal; Tutorial Index | Разные типы UI |
| 64 | Salvage confirmation, Echo Draft, Stash, Speed Boost, Atlas panels, Pet/Tenure reveal | Один слой используется несколькими независимыми окнами |
| 65 | Tutorial Popup | Может иметь собственный input |
| 66 | Market Panel; Hero Thought Presenter | Не все узлы на этом слое — модальные окна |
| 68 | Dungeon Talent Reward Popup | В списке Back имеет `request_back` |
| 70 | New Game Intro, Ending Cinematic, Finale Approach, window reveal | Разные presentation paths |
| 71 | Dungeon Outro Cinematic | Финальная presentation |
| 72–76 | Orb Store 72; Premium Paywall 73; Purchase Account / Atlas Reveal 74; Finale Congrats / External Checkout 75; Craft Odds 76 | Несколько account/economy/finale поверхностей |
| 95 | League toast | Визуальное сообщение, не back surface |
| 100 | EnemyInfo modal (128) is separate; Subclass committing treated as 100 | Subclass state override в back priority |
| 115 | Pickup floaters | Визуальные reward labels |
| 118 | MomentPresentation default | Может быть blocking/non-blocking по параметрам presentation |
| 119 | Currency fly animations / orb grant animations | Визуальные эффекты |
| 121 | Fountain Ritual and Lore Reveal presentations | Room interaction presentation |
| 122 | DungeonTransition; prop callout layer | Main блокирует Back, пока dungeon transition существует |
| 125 | SlotTransitionPresentation | Отдельный переход между слотами |
| 128 | EnemyInfoModal internal CanvasLayer; VFXManager flash layer | Самый высокий найденный числовой слой в этой выборке |
| 199 | MainMenuPresentation cover layer | Отдельное меню/presentation покрытие |

Дополнительные подтверждённые места:
- `DungeonTransitionOverlay.gd::_init()`: layer 122, `PROCESS_MODE_ALWAYS`.
- `SlotTransitionPresentation.gd`: layer 125.
- `MomentPresentation.gd`: слой берётся из опции, default 118; `request_back()` пропускает только если текущая presentation допускает skip и достигнут `skip_at`.
- `FountainRitualPresentation` и `LoreRevealPresentation` создаются Main на layer 121.
- `EnemyInfoModal` создаёт собственный CanvasLayer 128.
- `MainMenuPresentation` использует cover layer 199.
- Pickup floaters / currency fly layers 115/119 и toast 95 — визуальные поверхности, не следует автоматически считать интерактивными модалками.

**PARTIAL:** значения и назначения из восстановленного кода собраны для навигационно значимых слоёв. Это не доказательство, что в runtime никогда не создаются другие CanvasLayer или не меняются z-index.

## 5. Back surface action map

Ниже — действия, которые Main связывает с видимыми кандидатами. Фактическое срабатывание зависит от выбора верхнего кандидата по алгоритму из раздела 3.

### 5.1 Room/run presentations и переходы

| Поверхность | Back action | Значение |
|---|---|---|
| Blocking MomentPresentation | `request_back` | Пропускает только после достижения заданного skip threshold; ранний Back не обязан закрыть presentation |
| SlotTransition | `request_back` | Просит переход отмениться; поведение до/после commit отличается |
| Fountain / Lore Reveal / Elite Echo | `request_back` | Запрос отмены/закрытия presentation; owned pause освобождается соответствующим completion/cancel path |
| Treasure Door / Chest | `request_back` | Делегирует отмену конкретной презентации |
| DungeonTransition | ранний guard в Main | Пока объект перехода существует, dispatcher не продолжает; Back не должен менять run state посреди cover/mutate/reveal |
| Dungeon Outro / New Game Intro / Ending Cinematic | `_input` с синтезированным Escape | Передаётся собственному input state machine |
| Finale Approach / Finale Choice / Finale Congrats / Atlas Reveal | пустое действие | Back поглощается; пользовательский путь — предусмотренные кнопки/выборы либо завершение presentation |

### 5.2 Основные UI overlays

Back action делегируется конкретному владельцу:
- Inventory, Shop, Skills, Achievements, Sigils — соответствующий Main close callback.
- Settings — `_on_close_pressed`; настройки audio/preferences flush-ятся перед скрытием.
- Active Skills, Active Stash, Market, Orb Store, Premium Paywall, Craft Odds, Purchase Account, Speed Boost, Profile — собственные close/request_back callbacks.
- Hub reference panel, Hub popup, Offline Report, Idle Picker, Daily Reward — собственные close/back callbacks.
- Enemy Info — `_dismiss`.
- Tier Select — `_on_tier_cancel_pressed`.
- Character Select — `_on_cancel_character_select_pressed`.
- Continue Game / Slot Picker — `_on_back_button_pressed`.
- League Panel — `_on_league_back_pressed`.

### 5.3 Поверхности с пустым Back action

В списке Main явно присутствуют:
- EventModal;
- EchoDraftModal;
- FinaleChoiceModal;
- FinaleCongratsModal;
- FinaleApproachCinematic;
- AtlasRevealCeremony.

Для этих кандидатов выбранное действие — пустая строка. Dispatcher не пытается закрыть нижележащий экран и не выполняет fallback-навигацию. Это **не no-op всего UI**: поверхностные кнопки/сигналы могут продолжать работать, но Back сам по себе не закрывает эту поверхность.

Особенно важно для EventModal: выбор события и Continue/outcome остаются отдельными явными действиями; нельзя считать Android Back эквивалентом выбора/отказа от event choice.

## 6. Подтверждения и отмена

| Подтверждение | Back/cancel path | Что НЕ происходит от Back |
|---|---|---|
| Escape confirmation | `queue_free` у confirmation overlay | Не вызывает retreat; run остаётся активным |
| MetaMap node confirmation | `dismiss_confirmation()` закрывает node confirmation | Не выбирает узел и не закрывает всю MetaMap |
| MetaMap close confirmation | тот же метод закрывает close confirmation | Не закрывает MetaMap напрямую и не инициирует retreat |
| Salvage confirmation | `_on_cancel_pressed()`, emits `cancelled`, затем close | Не подтверждает уничтожение предметов |
| Slot delete/overwrite confirmation | `_on_cancel_pressed()`, emits `cancelled` с slot/step/kind, затем close | Не удаляет/не перезаписывает слот |
| Continue slot modal | `_on_cancel_pressed()` | Не начинает загрузку |
| Condition remove confirmation | `queue_free` | Не снимает условие |
| Run route confirmation | `queue_free` | Не подтверждает выбранный маршрут |
| Atlas modifier/statue/blacksmith/progress panels | `request_back` | Не равнозначно commit/покупке/применению |

Дополнительные локальные правила:
- `EnemyInfoModal` закрывается через `_dismiss`; стрелки влево/вправо листают страницы.
- `LoreRevealModal` закрывается по `ui_cancel` или `ui_accept`.
- `SettingsPanel` закрывается собственным callback с flush preferences.
- `TutorialPopup`: при активном `guide_id` Back скрывает/пропускает guide только если это не opening guide; opening guide не эмитит обычный `guide_skipped`. В обычной карточке Back/Accept проходит через primary action.
- `DungeonTalentRewardPopup.request_back()` скрывает popup и восстанавливает прежний focus.
- `MomentPresentation.request_back()` проверяет `block` и `skip_at`; раннее нажатие не обязано прервать анимацию.

**CONFIRMED:** отмена подтверждения — отдельное действие и не выполняет confirm callback.  
**CONFIRMED:** MetaMap Back закрывает текущую confirmation panel, а не саму карту. Это согласуется с RECHECK_25/26.

## 7. Swipe-to-dismiss — отдельный канал

Main получает `TouchScrollManager.swipe_dismiss_requested` и вызывает тот же dispatcher с `swipe_origin`.

Для свайпа действует дополнительный allowlist: Inventory, Shop, Skills, Achievements, Active Skills, Active Stash, Idle Picker, Offline Report, Lore Codex и Hub Popup. Если верхняя Back surface не входит в allowlist, свайп не закрывает её и не проваливается к нижнему экрану.

Дополнительные геометрические ограничения:
- Skills: свайп из области ниже заголовка (с запасом 32 px) игнорируется.
- Idle Picker: начало должно находиться внутри header plate.
- Остальные перечисленные панели используют общий back-surface hit/gesture path.

Это не означает, что произвольный edge-swipe эквивалентен Android Back.

## 8. Безопасная модель наблюдателя

Для автоматического управления интерфейсом из этого кода следует такая последовательность:

1. Распознать экран и видимые модальные поверхности.
2. Определить, есть ли transition/presentation guard, который блокирует ввод.
3. Среди известных back-surfaces выбрать фактически верхнюю по CanvasLayer → accumulated z-index → tree order.
4. Проверить, что действие для выбранной поверхности не пустое и его семантика понятна.
5. Если действие — cancel, после Back убедиться, что confirmation исчезла, а underlying screen остался прежним.
6. Если действие — close/back, дождаться фактического изменения видимости/экрана.
7. Если action пустой или transition активен — не повторять Back циклически; ждать явного UI-события или использовать предусмотренную кнопку.

Для бота особенно опасны два неверных предположения:
- «Back всегда закрывает самый верхний визуальный слой» — нет, в dispatcher участвует только его список кандидатов; визуальные VFX/toast layers могут не иметь Back action.
- «Если Back обработан, значит экран закрылся» — нет, пустое действие поглощает Back, а часть presentation допускает skip только после временного порога.

## 9. Границы и следующие проверки

- **PARTIAL:** полный статический inventory Back candidates Main разобран, но runtime-сочетания одновременно видимых поверхностей и реальный порядок их создания не наблюдались.
- **STATIC RISK:** несколько независимых модалок используют одинаковые layer values; фактический победитель зависит от z-index и порядка дерева.
- **UNVERIFIED:** визуальное перекрытие, focus owner, touch interception и реальная реакция Android device Back при одновременных overlays.
- Не делается вывод, что найденные пустые действия — ошибка игры: это может быть намеренная блокировка Back для сюжетного/обязательного шага.

Следующий проход:
1. Пройти каждый тип confirmation через полный open → cancel → confirm callback graph, включая destructive slot overwrite/delete и item salvage.
2. Отдельно разобрать online/league account flow и все auth/restore modals.
3. Закрыть room-specific handoff/recovery для shop, fountain, treasure, TrapLab и Atlas Tower.
4. Затем собрать portrait/landscape navigation surface matrix и окончательные screen observer pre/postconditions.

Никаких изменений Android-бота, APK build или телефонных тестов.
