# RECHECK_13 — Event rooms, Trap Lab, fountains, lore and interactable props

Дата: 2026-12-27  
Область: EventModal, RunController event flow, TrapLabGenerator/Layout/Simulation/Native, fountain ritual, lore tablet and secret-room props.  
Статус: PARTIAL — основные execution paths восстановлены; content definitions and all trap layout packs still need full audit.

## 1. Event rooms — выбор, проверка условий и цепочки

### Room entry and presentation

- RunController.present_current_event проверяет, что текущий meta-map node существует, ещё не cleared, run status RUNNING и room_type равен event.
- Event definition берётся из ContentService по event_id из node payload или pending/chained state.
- Если у event нет choices, игра выполняет event-room resolution без модального выбора и очищает node.
- Если choices есть, RunController отправляет event_modal_requested; Main.gd открывает EventModal и передаёт player context, currencies, stats и choice_hints.

### Choice resolution

- EventModal отображает требования и отключает вариант, если требование по orb/currency или stat не выполнено.
- RunController повторно проверяет requirement на момент выбора; UI disabled state не является единственной защитой.
- Choice check может быть probability, threshold, always_succeed или always_fail.
- Выбранная ветка success/failure задаёт собственный набор effects.
- Effects применяются через _apply_event_effect; итог сохраняется в pending_event_outcome с event_id, choice_id, branch, effect summary и optional chain_event_id.
- Повторный вызов для уже разрешённого event возвращает pending outcome, а попытка разрешить другой event пока pending outcome не завершён блокируется.
- После Continue вызывается finalize_event_node; если есть chain event и лимит глубины не превышен, открывается следующий event вместо завершения комнаты.

### Без-choice event types

В _resolve_event_room найдены отдельные типы:
- shop — выдаёт room loot;
- buff_purchase — при наличии валюты списывает стоимость и добавляет floor buff на заданное число этажей;
- risk_reward — случайно выдаёт валюты либо наносит процентный урон HP;
- free_reward — выдаёт XP;
- skip_floor — отдельная ветка без дополнительного эффекта в этом методе.

### Потенциальная ценность

Для будущего event helper нужен отдельный decision layer:
1. распознать event ID/текст/варианты;
2. извлечь requirement и проверить ресурсы/характеристики;
3. оценить check probability или threshold;
4. сравнить success/failure effects и последствия;
5. учесть event chain;
6. после выбора дождаться outcome и подтверждения закрытия узла.

Нельзя считать все события «нажать лучший текстовый вариант»: часть выборов вероятностные, часть требуют валюту, а часть может инициировать цепочку событий.

## 2. Trap Lab — отдельная real-time puzzle activity

Trap room не является обычной комнатой с врагами и не управляется тем же простым dungeon-tile route.

### Архитектура

- RunController.get_trap_chamber проверяет текущий room type/status, инициализирует или восстанавливает trap chamber state и возвращает layout + run state.
- Main.gd загружает отдельную PackedScene TrapLabNative.tscn, создаёт отдельную trap view и связывает её сигналы chamber_finished, floor_state_changed и attempt_changed.
- Пока TrapLab view активна, основной dungeon simulation tick приостанавливается.
- Layout генерируется TrapLabGenerator по dungeon_id, run_seed, node_id и tier; предусмотрен legacy fallback по fingerprint из trap_layouts.json.
- Generator содержит пять pattern families и три геометрические формы, использует gates, levers, refuge cells и разные типы hazards.
- TrapLabLayout создаёт отдельную floor/fog/visibility representation, а TrapLabSimulation ведёт собственное время и состояние движения.

### Механика

- Player движется в непрерывных координатах, но pathfinding идёт по grid floor cells.
- Неоткрытые gates блокируют проходимость.
- Levers могут открыть gate и/или отключить один или несколько traps.
- Trap hazards имеют циклические фазы: telegraph, active и safe; некоторые saw traps патрулируют.
- Simulation учитывает trap bounds, projectile travel, beam clearance, collision footprint, player radius и invulnerability window.
- Tap destination строит путь; ручной input отменяет tap path.
- Есть objective route, optional route, possible_hazards, structural_validation и temporal_route — то есть код умеет анализировать не только геометрическую проходимость, но и временную безопасность маршрута.
- Structural validation проверяет достижимость входа/выхода комнат, наличие refuge, отсутствие overlap комнат и невозможность обойти обязательную trap section.
- На попадание trap наносится 20% max HP за hit (с guard reduction); при Chaos Inoculation урон рассчитывается от entry max ES. Урон запускает invulnerability cooldown; смерть переводит chamber в failed.
- После chest claim нужно дойти до exit: Layout.prepare_exit может разнести exit и chest, если они слишком близко.
- При claim chest RunController применяет chest reward и отмечает reward_claimed. Finish chamber принимает success только при claimed + reward_claimed; failure принимается при HP <= 0 и ведёт к defeat run settlement.

### Потенциальная ценность

Это самостоятельный будущий модуль с отдельной моделью восприятия:
- распознавать top-down trap chamber view, а не dungeon minimap;
- определять игрока, ворота, рычаги, refuge cells и текущие фазы traps;
- строить маршрут по безопасным временным окнам;
- активировать рычаги до пересечения hazard zones;
- различать «сундук получен» и «комната полностью завершена выходом».

Обычный BFS по открытым клеткам недостаточен: маршрут может быть геометрически допустимым, но проходить через активную ловушку.

## 3. Fountain — подход и commit разделены

- Fountain prop занимает 2×2 клетки.
- RunController.can_use_fountain требует отсутствие combat/echo offer, допустимый run status, видимость interact tile и положение героя рядом с fountain.
- Main.gd сначала организует подход героя к fountain; после остановки маршрута и settled geometry запускает FountainRitualPresentation.
- Presentation имеет отдельные phases и commit callback; отмена/смена контекста может прервать ритуал.
- RunController.begin_fountain_ritual создаёт scope, привязанный к run_id, seed, dungeon_id, floor_id, tile и nonce; движение останавливается.
- commit_fountain_ritual повторно проверяет scope и актуальное состояние перед _trigger_prop_effect.
- Успешный commit отмечает fountain drained/triggered, применяет room prop effect, отправляет autosave chokepoint и очищает node.

Для бота важен факт: достижение соседней клетки — это ещё не подтверждение использования fountain. Нужен commit/изменение состояния prop.

## 4. Lore tablet и secret-room interactions

- Lore tablet должна быть видимой, interactable, не triggered; герой должен стоять не дальше Manhattan distance 1.
- Interaction прекращает текущий queued path, помечает tablet triggered/read и вызывает _grant_secret_room_lore.
- Main.gd использует отдельный approach scope, привязанный к run_id и текущему secret room node, затем вызывает interaction только после settled geometry.
- LoreService умеет выбирать случайный unseen lore entry по dungeon и seed, выдавать парные narrative entries по event_seq/narrative_seq, intro/outro dungeon beats, enemy residue, threshold beats и finale choice entries.
- Для уже собранного lore есть collected lore IDs, journal и отдельная обработка account spirit lore eligibility.

Для будущего бота это отдельный класс «контентной активности»: нужно распознавать tablet/прочитано/не прочитано и подтверждать изменение lore state, а не просто касание prop.

## 5. Treasure / event shrine / merchant props

В _trigger_prop_effect есть разные prop-specific flows:
- treasure chest prop: сначала _apply_room_prop_effect("treasure"), затем triggered/opened, cinematic и clear node;
- event shrine: triggered, затем present_current_event;
- merchant: shop_overlay_open, очищение route и shop_overlay_requested с shop_inventory_seed;
- fountain: ritual claim, room effect, drained, autosave, node clear;
- lore tablet: reveal lore, mark read and autosave.

Это подтверждает, что взаимодействие с prop не является универсальным «тап по объекту». У каждого prop своя проверка, presentation, эффект и commit.

## 6. Что нужно проверить дальше

1. Сверить event definitions и effects с economy/content JSON: полный перечень эффектов, check formulas, requirements, chain depth.
2. Проверить TrapLab layout pack и все generator patterns: hazard timings, gate/lever mappings, optional route, reward chest, failure/exit behavior.
3. Разобрать trap chamber save/resume и fingerprint/version migration.
4. Сверить FountainRitualPresentation callbacks с UI cancel/resume and autosave timing.
5. Проверить LoreService data volume, pair sequencing, locale fallback, secret-room lore grants and account spirit sync.
6. Продолжить merchant/shop inventory and purchase flow отдельно от event room shop event type.

## 7. Уверенность и ограничения

- Event, trap, fountain and lore flow connections are explicitly visible in GDScript and marked confirmed.
- TrapLabGenerator's data pack and other JSON payloads were not fully audited in this pass.
- The Trap Lab's temporal safety model is confirmed in code, but no real gameplay performance testing was performed.
- No APK build, bot changes or phone tests were performed.
