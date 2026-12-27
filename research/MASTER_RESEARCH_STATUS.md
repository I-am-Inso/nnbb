# MASTER_RESEARCH_STATUS — сводка исследования No Name Below

Дата обновления: 2026-12-27  
Репозиторий: https://github.com/I-am-Inso/nnbb  
Ветка: `research/full-gdc-decompilation`  
PR: https://github.com/I-am-Inso/nnbb/pull/2 (открыт; не сливать без прямой просьбы)

Этот файл — точка восстановления контекста между сессиями. Детальные доказательства, разборы и оговорки находятся в отчётах RECHECK. При расхождении краткой сводки с исходным отчётом приоритет у подробного отчёта.

## 1. Границы текущей работы

Текущая задача — исследование распакованных ресурсов APK No Name Below, проверка взаимосвязей и документирование потенциально полезных возможностей будущей модульной автоматизации.

**Запрещённые/нежелательные действия в рамках текущего этапа:**
- не собирать APK;
- не разрабатывать и не менять Android-бота;
- не запускать эксперименты на телефоне;
- не сливать исследовательский PR в main;
- не объявлять анализ завершённым, пока не проверены оставшиеся скрипты, сцены, шейдеры, данные и важные импортированные ресурсы.

Работать read-only по игровым ресурсам. Исследовательские документы добавлять только в ветку `research/full-gdc-decompilation`.

## 2. Состояние исходных ресурсов и декомпиляции

Инвентарь распакованного APK: 19,994 blob-файла:
- 252 `.gdc`
- 55 `.scn`
- 80 `.gdshader`
- 3 `.gdshaderinc`
- 72 `.json`
- 521 `.remap`
- 8,866 `.import`
- 6,470 `.ctex`
- 1,709 `.oggvorbisstr`
- 658 `.sample`
- 684 `.res`
- 266 `.png`
- 28 `.webp`

Godot 4.5; GDSC tokenizer version 101; Zstd stream at offset 12. GDRETools 2.7.4 с `--bytecode=4.5.0` восстановил 252/252 GDScript. Успешный workflow run: https://github.com/I-am-Inso/nnbb/actions/runs/51995202997. Это подтверждает восстановление исходников, но не означает, что все 252 скрипта полностью прочитаны и семантически проверены.

Рабочие восстановленные файлы ранее были распакованы в `/mnt/data/nnbb-all-gdscript-recovery/nnbb/nnbb/research/decompiled-all/`; локальные временные файлы не считать единственным долговременным хранилищем — канонические результаты и выводы сохранять в GitHub.

## 3. Подтверждённая архитектура и механики

### 3.1 Dungeon navigation / minimap
- `get_minimap_snapshot()` возвращает identity, size, cells, known, stairs, suppressed; RGBA8 cells имеют 1-texel blank border. Индекс: `((y+1)*(width+2)+(x+1))*4`.
- Known floor: R=255,G=0,A=255; B=255 если сейчас в sight. Known wall: R=0,G=255,A=255. Sketched floor: R=255,G=0,A=110,B=0. Sketched wall: R=0,G=255,A=110. Unknown — нули.
- Sketch появляется после входа в комнату либо когда примерно треть проходимых клеток комнаты увидена; скрытые секреты пропускаются; выход может sketch-иться до трёх клеток пола.
- `DungeonMinimap._nearest_mapped_floor()` ищет в радиусе 2, принимает known/sketched floor, но не полностью unknown.
- `get_minimap_markers()`: enemies Vector3, chests Vector2, doors Vector3; abs(z)=1 normal, abs(z)=2 locked, знак кодирует ориентацию; открытые двери не выдаются.
- Tap chain: minimap → nearest mapped floor → DungeonViewport.tile_clicked → Main → RunLifecycleService → RunController.request_move_to_tile.
- Pathfinding по внутренним tiles; BFS legacy или AStarGrid2D procgen v2; диагонали запрещены. Normal doors автоматически открываются при проходе. Locked doors блокируют без ключа, с ключом расходуют его и открываются. Маршрут заранее не обязан исключать locked door.
- Chests auto-collect при overlap; отдельная кнопка не требуется. Secret walls/special objects имеют отдельные stationary-tap paths.
- Встроенный auto-explore по умолчанию выключен; если включён, сначала ищет stairs, затем ближайшую fogged walkable tile в пределах до 2×vision radius.

### 3.2 Visibility / map generation
- Visibility использует recursive shadowcasting по 8 октантам; LOS блокируется, если клетка не точно floor; out-of-bounds блокирует. Дополнительно есть cardinal-floor reachability pruning.
- Генерация карты — pipeline из 10 проходов; seed: `floor_seed ^ int(dungeon_id.hash()) ^ (layer_index * 104729)`.
- Mission graph и physical space graph раздельные. Topologies: spiral, y_fork, bowtie, switchback, ring, hub_spoke.
- Проходы включают graph construction, room binding, corridor placeholders, secrets/branches, solvability BFS, density audit, decoration и emit.
- Door placement группирует corridor cells вне комнат, предпочитает клетки с двумя противоположными открытыми соседями, ограничивает spacing.
- Locked doors связываются с `floor_key_N`; возможны cross-floor keys. Secret branches удаляют клетки только если центры основных комнат остаются connected.

### 3.3 Movement, combat interruption, pickups
- `_advance_active_step`: interval/floor check → overweight cancellation → validate next cell → locked-door resolution → pop path → normal door/open + hero move + visibility + achievements → resource tick → enemy overlap → chest overlap/collect → enemy movement → second overlap → walk-on props → stairs if route empty → hero/fog update.
- Combat interrupts movement, но оставляет остаток `queued_path`; после боя путь может продолжиться. Locked door without key очищает queued route.
- Idle overlap также собирает сундук, если герой стоит на его клетке. При совпадении enemy/chest приоритет у enemy.
- Enemy roaming может происходить независимо от маршрута героя; normal doors обычно блокируют врагов. Props fountain/chest/shrine/merchant/lore используют отдельные trigger paths.

### 3.4 Enemies / combat skills
- 159 enemies; 203 уникальных ability IDs; все 203 ID разрешаются в 384 skill definitions.
- Enemy skill execution проверяет смерть, stun/freeze, pending action/impact, silence, cooldown и ресурсы. Затем запускает telegraph или немедленное применение. Telegraph log содержит enemy_id, enemy_slot, skill_id, skill_name, ticks_left. Pending actions могут быть прерваны.
- Эффекты enemy abilities: direct_damage 142, aoe_damage 19, enemy_debuff 25, self_buff 13, heal 4.
- Player skill catalog: direct_damage 192, aoe_damage 55, self_buff 49, enemy_debuff 39, passive 24, heal 12, summon 10, summon_command 3.
- `behavior_tags` присутствуют в JSON, но прямого GDScript consumer не найдено; не считать их управляющей логикой без новых доказательств.
- Boss rotations/phase transitions остаются на дальнейшую проверку.

### 3.5 Dungeon content and room templates
- 22 dungeon definitions, tiers 1–8, примерно 8–22 layers; enemy pools 4–8; chest_rate 0.20–0.42; enemy_room_bands меняют доступные типы врагов по диапазонам этажей.
- Runtime room_templates.json содержит 8 шаблонов: combat_default, elite_arena, event_corridor, shop_chamber, blacksmith_workshop, fountain_grotto, treasure_vault, boss_chamber.
- Layout/legend задают geometry/spawn/stairs/props; props/prop_attrs задают интерактивные объекты; tile_palette_id и ambient_sfx/modulate — presentation.
- ContentService загружает templates; MetaMapGenerator._pick_template_id выбирает ID; RunController._resolve_room_template и _parse_layout_room строят фактическую комнату.
- Восемь категорий имеют по одному шаблону; blacksmith template не входит в REQUIRED_ROOM_TYPES.
- `DungeonFloorGenerator.pass_4_room_templates` в восстановленном коде — пустой binding stub; не приписывать ему активный выбор шаблонов.

### 3.6 Atlas Tower / retreat / settlement
- Atlas Tower использует MetaMapGenerator, RunController и обычную систему этажей, затем модифицирует карту через `AtlasTowerRun.shape_map`.
- Segment = 10; первый сегмент 10 rows, следующие 11 с overlap предыдущего milestone boss как уже пройденной первой строкой. Это намеренный overlap.
- Milestones: boss → statue → pick → next segment. Guardian expedition — отдельная однокомнатная ветка.
- Blacksmith: chance 0.12/layer, guaranteed layer 7, max 2/segment, one contract/visit.
- Manual retreat: RUNNING/AWAITING_STAIRS, no combat — immediate; unresolved combat — after default 180s.
- Auto-escape: after combat victory, layer>=2, HP ratio<=threshold default 0.4, predicted next-layer hero PI/median enemy PI <1.5. Setter caller обнаружен только в QA harness; player-facing UI не подтверждён.
- Settlement: dust начисляется даже при defeat, orb cache не выдаётся при defeat. Generic defeat loses run inventory; escape сохраняет разрешённые loot/XP. Settlement guarded by run ID + terminal status. Prepared-run save failure rolls back profile and restores old run state.

### 3.7 Enemy roaming / spawning
- Content: patrol radius 3, chase/leash 6, pursuit memory 6 beats, idle chance 0.35, idle duration 1–3 beats.
- Три enemy+dungeon пары могут открывать normal doors: cultist_priest/forsaken_halls, fallen_paladin/shadow_lair, shadow_priest/cursed_depths. Locked doors блокируют всех.
- V2 procgen включён по умолчанию и может быть переопределён DUNGEON_PROCGEN_V2. В v2 enemy anchors и chest tiles распределены по несовпадающим room categories, поэтому обычный overlap исключён по конструкции.
- В legacy fallback enemy/chest pools независимы; chest pool исключает hero, но не enemy. Возможен overlap — подтверждённый code-level risk, не подтверждение проблемы в default runtime.
- Legacy stairs selection выбирает наиболее удалённую walkable tile, но явное исключение enemy/chest позиций пока не подтверждено.

### 3.8 Runtime JSON and extra systems
- Важно: `assets/ci/content_snapshot.json` загружается runtime ContentService; каталог assets/ci не означает CI-only. Runtime также загружает `ci/room_templates.json`, `data/cosmetics.json`.
- Контент snapshot: 22 dungeons, 159 enemies, 705 items, 5,389 affixes, 384 skills, 96 events, 257 event choices, 744 global talent nodes, 11 summon types, 15 summon talent nodes.
- TrapLab: 66 layout records; generator v8, pack v1. Нужна полная связь layout → runtime controller → completion/failure.
- Tetris config существует (10×20, 10 daily attempts, seven pieces), но GDScript controller/UI caller не найден.
- Seasonal events есть в snapshot (4 monthly entries), но SeasonalEventService caller и ContentService getter не найдены.
- Daily/weekly challenge pools: 10/5; ChallengeService выбирает 3/2; GDScript caller не найден.
- Atlas/talent coordinates и часть visual JSON — display metadata; не трактовать автоматически как gameplay rules.

### 3.9 Talents / player automation
- Global talent tree: 744 nodes, four class roots; UI planner previews passive stats, keystones, point cost and PI delta.
- Unlock rules use adjacency, entry_origin, requires, cross_path; travel nodes require stat choice. Costs consume unspent_talent_points first, then skill_points.
- Refund algorithm regret_refund_v3 uses graph articulation points to protect connectivity; minor/notable cost 1 Orb of Regret, keystone 2. Granted active skill is removed from loadout when its node is refunded.
- Skill economy: 3 active slots, points from dungeon clear/prestige, subclass mastery progression.
- Player-facing combat modes: AUTO OFF, AUTO SKILLS, AUTO FULL. AUTO SKILLS casts eligible active skills according to cooldown/resources/effects/HP/summon rules; AUTO FULL enables ultimate at full charge.
- Suspected mismatch: AUTO mode sets consumable HP threshold, but _attempt_auto_use_consumable returns unless internal agent turbo. Static call-graph finding only; don't claim runtime bug.
- Auto escape remains separate QA/automation path, not confirmed ordinary UI.

### 3.10 Atlas Blacksmith
- Six contracts K1–K6; input requirements and transformations are documented in RECHECK_18.
- Auto-salvage queue items can also be blacksmith inputs; items are consumed from queue if used.
- Panel preview and execution revalidate; locked items need confirmation. Online K1/K5/K6 are sealed until server settlement. Death can lose results.
- Future automation must show exact instance IDs, inputs consumed, expected output, lock/sealed status and death-loss warning; never auto-commit risky craft without explicit approval.

## 4. Potentially useful future bot modules (not implementation tasks yet)

1. State observer: classify screen, run/floor, hero state, combat, modal/pending screen, loading, save/settlement.
2. Dungeon explorer: minimap decoding, known/sketched/unknown confidence, stairs, doors, enemies, chests, room graph, route recovery after combat.
3. Combat observer: enemy identity by dungeon/floor bands, telegraph and skill classification, boss phases, status effects, AUTO mode awareness.
4. Inventory/equipment analyst: item/affix graph, build comparisons, item valuation, safe salvage and crafting previews.
5. Build planner: talent graph legality, skill loadout, PI preview, subclass/mastery, respec cost.
6. Event/TrapLab assistant: option analysis, layout interpretation, timed hazard state and success/failure detection.
7. Atlas Tower module: segment/milestone state, statues/picks, blacksmith contracts, settlement and retreat risk.
8. Account/economy observer: currencies, daily/weekly tasks, idle farm, market, pets/summons, progression.
9. Persistence/safety layer: run ID, autosave checkpoints, backups, rollback, server settlement, idempotency and action confirmation.
10. Evidence/logging: timestamped observations, confidence, decision trace, before/after state verification.

Common reusable foundation should be screen/state recognition, event log, item/run identity, action preconditions, action result verification and safe interruption. Modules should not independently click based on stale screen assumptions.

## 5. Completed research documents

- RECHECK_01 — correction of early misinterpretations.
- RECHECK_02 — GDScript recovery workflow and validation.
- RECHECK_04 — Atlas Tower segmented runs.
- RECHECK_05 — Atlas UI, save restoration/migration, retreat.
- RECHECK_06 — manual/automatic retreat and terminal settlement.
- RECHECK_07 — movement step, combat interruption, enemies, chests, props.
- RECHECK_08 — spawn overlap and procgen v2 vs legacy fallback.
- RECHECK_09 — enemy patrol/chase/door opening.
- RECHECK_10 — Idle Farm, challenges/achievements, League telemetry and related systems.
- RECHECK_11 — inventory, item evaluation, crafting, auto-orb and auto-salvage.
- RECHECK_12 — saves, cloud, character transfer, daily rewards and progression.
- RECHECK_13 — events, TrapLab, fountains, lore and props.
- RECHECK_14 — market, pets, summons and seasonal service status.
- RECHECK_15 — all 72 JSON categories and runtime content snapshot.
- RECHECK_16 — room templates, dungeon enemy bands, enemy-skill graph.
- RECHECK_17 — talent tree, refunds and player AUTO modes.
- RECHECK_18 — Atlas Tower Blacksmith contracts.

RECHECK_03 отсутствует в текущем индексе; не придумывать его содержимое — проверить историю/ветку при необходимости.

## 6. Текущая точка остановки и следующий конкретный шаг

Последний законченный содержательный разбор: RECHECK_18 (Atlas Tower Blacksmith). Следующая работа должна продолжить анализ исходных файлов, а не переходить к разработке бота.

**Следующий приоритетный проход:**
1. Полная карта всех 384 skill definitions: id → effect → damage type → cooldown → resource cost → telegraph → duration → status/targeting → special rules.
2. Соединить 203 enemy ability references с конкретными skill records; сделать per-enemy threat sheet.
3. Разобрать BossEncounterRules: boss IDs → phase/rotation/telegraph/interrupt/transition conditions.
4. Проверить, какие hero skills и summon rules реально применяются в combat tick, и где только данные.
5. Затем перейти к 705 items + 5,389 affixes: schemas, generation, equip/stat calculation, rarity/rank rules, crafting and salvage consumers.

После этого — TrapLab полный execution path, все 22 dungeon progression rules, оставшиеся сцены/шейдеры и remap/resource graph.

## 7. Метод исследования и качество выводов

Для каждого следующего отчёта:
- указывать конкретные файлы/функции и цепочку вызовов;
- различать CONFIRMED, PARTIAL, DATA ONLY, STATIC RISK, UNVERIFIED;
- разделять данные из JSON и реальную исполняемую логику;
- проверять отрицательные выводы поиском всех callers/consumers, но формулировать «не найден в восстановленном GDScript», а не «не существует»;
- фиксировать исправления прошлых ошибок;
- записывать ценность для разных будущих модулей;
- не запускать игру/телефон и не выполнять сборку.

## 8. Ссылки

- Исследовательский PR: https://github.com/I-am-Inso/nnbb/pull/2
- Workflow восстановления GDScript: https://github.com/I-am-Inso/nnbb/actions/runs/51995202997
- README: https://github.com/I-am-Inso/nnbb/blob/research/full-gdc-decompilation/research/README.md
- FILE_QUEUE: https://github.com/I-am-Inso/nnbb/blob/research/full-gdc-decompilation/research/FILE_QUEUE.md


## 8. Новое продолжение исследования — RECHECK_19 (2026-12-27)

Последний законченный проход: `RECHECK_19.md` — полный индекс 384 skill definitions, точная связь 203 enemy ability IDs с каталогом навыков, цепочка исполнения enemy skills, 22 boss encounter profiles и два взаимодействующих механизма boss phases.

Новые машинно-проверяемые приложения:
- `SKILL_CATALOG_384.md` — все 384 навыка с ID, названием, effect/damage/target, cooldown, resource cost, telegraph, DoT/control и summon flag.
- `ENEMY_THREAT_SHEET_159.md` — все 159 врагов и их ability-to-skill cross-reference.
- `RECHECK_19.md` — методология, исходные функции, boss encounter rules, generic phase ladder и ограничения.

Новые подтверждения:
- Все 203 уникальных enemy ability IDs разрешаются в 384 skill definitions; unresolved = 0.
- Только 67 enemy-linked skills имеют authored telegraph; 136 не имеют authored warning. BossEncounterRules может увеличить предупреждение до profile warning_seconds.
- В snapshot 22 boss profiles, каждый привязан к dungeon boss. Отдельно существует 26 boss-tagged enemy records; четыре без boss_encounter profile не следует автоматически включать в 22-dungeon boss matrix.
- BossEncounterRules stage cycle (setup/pressure/recovery, objectives, follow-ups, healing budgets) — отдельная система от generic HP phase ladder (50%/25% HP, stat multipliers, shield/summon/berserk abilities).
- ContentService.list_skills() может скрывать summon_system skills при выключенном feature flag, хотя snapshot содержит их; get_skill(id) — прямой lookup.

Следующий этап: полный проход по 15 summon-system skills и 11 summon definitions: summon rules, retinue slots, lifetime, command skills, auto-cast rules, summon affixes/talents, save/UI/runtime paths. Затем 744 talent node graph cross-check и 705 items + 5,389 affixes.

Все прежние ограничения остаются: read-only исследование; не собирать APK, не менять Android-бота, не проводить телефонные тесты, не сливать PR #2.


## 9. Новое продолжение — RECHECK_20: summon/retinue (2026-12-27)

Отчёты: `RECHECK_20.md`, полный справочник `SUMMON_SYSTEM_REFERENCE.md`.

Подтверждено по восстановленным скриптам и runtime snapshot:
- 15 summon_system skills = 10 summon + 3 command + 2 passive; 11 summon definitions; 49 summon affixes; 15 summon talent nodes.
- Важная коррекция дерева талантов: 744 — базовый JSON `global_talent_tree`; при `SUMMONS_ENABLED=true` ContentService добавляет 15 summon nodes, так что live tree = **759** (дубликатов ID нет). Обновлять будущий talent graph именно до 759 узлов при включённой функции.
- ContentService также добавляет 49 summon affixes к общему affix catalog и включает их IDs в 9 стандартных item pools. Это часть обычной генерации предметов.
- Retinue capacity = 2 общих места; allocation зависит от порядка equipped skill loadout. Первая проходка выдаёт по одному месту, вторая распределяет дополнительные места по count_by_rank.
- Permanent summons создаются при открытии боя; temporary summons используют delayed opener (default 3s). Captive Spirit может переносить допустимых духов между боями только в том же dungeon.
- Summon stats выводятся из hero damage breakdown/crit/HP+ES/armor/resists + minion affixes/talents/covenant; Necromantic Aegis меняет defense factor и life.
- Ally targeting/intercept ограничен 60% weighting cap; **во время boss encounter stage=pressure союзники не перехватывают базовые удары врагов**.
- Команды sacrifice/consume/dance/beast_command имеют разные фактические эффекты и проверяются на наличие нужного союзника/цели.
- UI отображает retinue place pips, standing ally count и блокирует summon/command при отсутствии места/цели.

Следующий этап скорректирован: полный аудит объединённого 759-node talent graph (prerequisites, unlock/refund, effect consumers, summon synergies), затем 705 items + 5,389 affixes. Сохранить read-only ограничения: не собирать APK, не менять Android-бота, не проводить телефонные тесты, не сливать PR #2.


## 10. RECHECK_21 — полный runtime talent graph (2026-12-27)

Отчёт: `RECHECK_21.md`.

- Подтверждён эффективный размер дерева при включённых summons: 759 nodes (744 base + 15 appended).
- Все IDs уникальны; adjacency references разрешаются; ContentService добавляет обратные рёбра к четырём base anchors. С учётом четырёх class `entry_origin` связей runtime graph целиком связен.
- 16 `entry_origin` (по 4 на класс); текущий snapshot не использует `requires` и `cross_path`, хотя runtime код их поддерживает.
- Runtime lookup, unlock, stat projection, keystone collection, refund Tarjan и full reset используют merged tree.
- Важная деталь unlock payment: если unspent_talent_points >= cost, платятся они; если их 0, разрешены skill_points; частичный остаток меньше cost не дополняется skill_points.
- Summon Necromantic Aegis node попадает в стандартный keystone collector; 14 других summon nodes используют обычный passive stat projection.

Следующий этап: 705 items + 5,389 affixes — полная цепочка base item → slot/type → affix pool → tier/weight/range → stat projection → equipment consumer → craft/salvage.


## 11. RECHECK_22 — item/affix first pass (2026-12-27)

Отчёт: `RECHECK_22.md`. Полные каталоги: `ITEM_CATALOG_705.md`, `AFFIX_CATALOG_RUNTIME_5480.md`.

Ключевые уточнения:
- 705 base items; 53 unique item definitions (52 enabled; 37 v3, 15 v2, 1 legacy base); 9 item sets; 16 item qualities.
- 5,389 base affix definitions уже содержат 4,512 unique-affix definitions. 1,664 уникальных fixed-affix IDs из unique item definitions разрешаются без пропусков.
- Runtime merge при включённых summons: +49 summon affixes +42 weapon outgoing-conversion affixes = **5,480 runtime affix definitions**. Проверено: 5,480 уникальных ID; все pool references разрешаются.
- Weapon conversion overlay отдельно расширяет две существующие семьи (`phys_taken_elemental`, `phys_taken_magic`) на weapon item type и четыре weapon pools, не создавая новых definitions.
- Rare roll: минимум 1 prefix + 1 suffix, guaranteed total 3, max 3 каждого side (при поддержке item/pool — до 6); common 0; uncommon guaranteed1, max1.
- Unique drop conversion offline: базовый шанс 0.00036 × Atlas Tower unique loot factor × pet unique-find; online league conversion отключён.
- ItemMath суммирует фактические `stat_bonuses`; отдельное `roll` поле не является дополнительным множителем статов.

Следующий этап: полный stat consumer graph для 5,480 affix definitions, затем 53 unique item tuning mechanics и drop → inventory/auto-salvage path; после — craft/reforge/enhance/quality, Atlas scaling и item sets.


## 12. RECHECK_23 — affix stat consumer first pass (2026-12-27)

Отчёт: `RECHECK_23.md`.

Новые подтверждения:
- ItemMath canonical aliases: mana_flat→max_mana; es_flat→energy_shield_flat; cast_speed_local/cast_speed_pct→skill_cooldown_recovery_pct.
- Weapon outgoing physical conversion cap = 35%; types processed in CombatSimulator.DAMAGE_TYPES order (fire, frost, poison, holy, dark, magic, lightning). Excess conversion clipped by that order; applied to weapon-local physical base damage.
- Incoming physical taken-as cap = 75%; over-cap shares proportionally scaled. phys_taken_as_elemental splits evenly across fire/frost/lightning/dark/holy; magic direct. Destination resistance/penetration then applies.
- Equipment skill-level bonuses require learned skill + matching hero class + active subclass; bonus capped 0..1; ultimate excluded. Minion skill levels separate and capped 0..1.
- Four minion stats are gated by SUMMONS_ENABLED and flow to retinue, not ordinary hero DPS.

Следующий этап: 53 unique item tuning mechanics and their per-ID consumers; then close full 82-key stat consumer map and craft/reforge/quality.


## 15. RECHECK_24 — смена приоритета на game flow / dungeon exploration (2026-12-27)

Отчёт: `RECHECK_24.md`.

**Новое указание пользователя имеет приоритет над прежней очередью:** временно не исследовать skills, combat mechanics, damage, talents, builds, items/affixes. Сосредоточиться на том, как игра работает как автомат состояний для будущей screen-based автоматизации: переходы между экранами, меню/слоты/персонаж/выбор подземелья, вход/выход, Meta Map, исследование комнат, minimap/viewport, модальные окна, пауза, сохранения и восстановление.

Подтверждения RECHECK_24:
- Main — единый root/controller с переключением видимости панелей; экраны не являются независимыми сценами. Поверхности и modal/transition states нужно распознавать отдельно.
- Новый run flow: Main Menu → Slot Picker → Character Select → Tier Select → Dungeon Transition → Run Panel. Continue flow: async save read → slot transition → restore → hub/run/results depending on run_state/status.
- Подземелье — граф комнат: MetaMap node → floor state → исследование комнаты → stairs/descend → available children → MetaMap → выбор следующего node.
- MetaMap selection — двухэтапная (выбор узла → confirm Enter → Main повторно валидирует и создаёт следующий floor); event nodes идут отдельным Event Modal path.
- AWAITING_STAIRS — только готовность выхода; сама карта появляется после descend action/room-clear flow. Не путать status и открытый экран.
- DungeonTransition и SlotTransition — реальные блокирующие состояния с cover/commit/reveal; фиксированные sleep-задержки ненадёжны.
- Android Back обрабатывается центральным topmost-surface dispatcher; во время run без overlay может открыть retreat confirmation.
- Save v33: run_state/profile/account; async read guard against stale slot/file/owner context; tmp+backup rotation. Autosave не гарантирован во время active combat/pending rewards, даже при app pause; подтверждать completion.
- Найден debug-only RemoteControl: loopback 127.0.0.1:9876, debug build only, screenshot/tap/scene tree/UI describe/events/asserts/watches/clip. Не считать доступным в release и не строить на нём основной бот.

**Текущий рабочий приоритет:** P0 — полная матрица screen/modal states и входов/выходов; MetaMapView graph presentation; event modal choices; RunController status transition matrix; app pause/resume/save recovery. P1 — 55 scenes UI anchors, input/gesture map, все 252 scripts классифицировать по screen/controller/service/presentation. Навыки/бой/предметы отложены.


## 16. RECHECK_25 — MetaMap input, event lifecycle, tutorial and slot confirmation (2026-12-27)

Отчёт: `RECHECK_25.md`.

- MetaMapView показывает весь graph, но hit-test принимает только `available_children` либо валидный return node. Touch selection требует press/release на одном узле и drag <8px; vertical drag/pan/wheel скроллит.
- Выбор узла Meta Map — hit → confirmation panel → Enter; один tap по node не начинает room.
- Event node может auto-resolve без modal, если choices пусты. Обычный event: choices → одна выбранная кнопка (все disabled) → outcome → Continue → finalize. Chained event может снова открыть modal без очистки текущего node; только после chain completion node clears.
- TutorialDirector state и opening tutorial state — два разных persistence layers. Reading guide pauses simulation; non-reading/opening guide may not pause but still overlays input.
- Existing slot in New Game requires two overwrite confirmations; Continue delete is also separate multi-step destructive flow.

Следующий этап: full Main back-surface/modal inventory, RunController status transition matrix, opening tutorial stage machine, screen flow of special room types and interrupted-transition recovery.


## 17. RECHECK_26 — run status, opening tutorial, Back and special room UI (2026-12-27)

Отчёт: `RECHECK_26.md`.

- RunController statuses: running, stairs_choice, completed, defeated, escaped, timed_out. `has_active_run()` true только для running/stairs_choice; pause не является run status.
- Pending MetaMap emit, pending event outcome, fight overlay closing и simulation pause — отдельные состояния, не следует сводить их в один loading flag.
- Opening tutorial — отдельный fixed-floor navigation mode; minimap intentionally suppressed, movement/actions gated by stage. Stages include arrival → kit → equip → enemy → transmute → secret/salvage/enhance (conditional) → talent → descend → meta_map → complete.
- Back dispatcher уточнён: EventModal и Echo draft имеют empty action; MetaMap Back закрывает только confirmation (не саму карту); map close/Flee — отдельная кнопка и confirmation; Run Panel Back без overlay открывает retreat.
- Special room paths: shop/fountain/treasure door pause run timer; trap replaces standard floor simulation with TrapLabNative view; boss/outro/finale may delay Results.
- Terminal completed does not guarantee immediate Results; DungeonOutroCinematic/finale can intervene.

Следующий этап: полный inventory pause owners/room-type entry-exit call chains, затем Main.tscn and 55 scenes UI anchors, app interruption/recovery during transitions.


## 18. RECHECK_27 — pause ownership and screen observer anchors (2026-12-27)

Отчёт: `RECHECK_27.md`.

- Полная первая карта pause owners: MetaMap, inventory, talent overlay, hub popup, shop, achievements, sigils, run settings, bestiary, active skills, escape confirm, condition details, fountain, lore, chest, treasure door, secret wall, fight journal, Atlas Tower screens.
- Main имеет три разных слоя блокировки: pause depth, process guards и special presentation/view instances. TrapLab заменяет normal room simulation; tutorial reading может останавливать tick без pause depth.
- `_resume_run_timer_if_needed()` уменьшает depth; `_force_resume_run_timer()` сбрасывает depth в ноль и закрывает run reference panels. Возможное пересечение owners отмечено STATIC RISK, не подтверждённый runtime bug.
- Найдены устойчивые semantic paths для главного меню и Run Panel. Часть сцен — thin roots, дочерние controls/cards создаются динамически; статический scene tree недостаточен для всех экранов.
- MetaMap touch gesture отменяется при focus loss/app pause; pause acquisition очищает незавершённые tile/prop gestures.

Следующий этап: overlap/cleanup matrix для pause owners; все runtime-created controls; app interruption during transitions; room-type handoff scopes.


## 19. RECHECK_28 — interruption and restore matrix (2026-12-27)

Отчёт: `RECHECK_28.md`.

- Main обрабатывает focus out, app pause/resume и window close отдельно; focus out/application pause очищают gestures, simulation debt, flush preferences and pending saves.
- SlotTransition cancels before commit on app pause; for Continue this also cancels async save read. After commit it continues/reveals on resume.
- DungeonTransition does not cancel on app pause; PROCESS_MODE_ALWAYS and cover → mutate state → reveal model means transition can continue after resume.
- Fountain, lore reveal, treasure door, secret wall and EliteEcho presentations cancel on pause/focus loss and release their owned pause via completion signals.
- Continue read has layered stale-context validation (job cancelled, active slot, orb owner/access, file signature/path, pending write, UI selected/pending slot).
- Restore reconstructs UI from persistent run state: current event is re-presented, pending MetaMap is replayed, TrapLabNative view recreated from saved trap state/scope; transient chest/treasure/shop/fight-closing UI flags are reset/cancelled.
- Terminal run restores Results; transition animations themselves are ephemeral, underlying run state is checkpoint.

Следующий этап: UI scaling/orientation/safe area, full dynamic control/anchor inventory and gesture input; then complete room-specific handoff/recovery paths.


## 20. RECHECK_29 — UI geometry and touch coordinate stability (2026-12-27)

Отчёт: `RECHECK_29.md`.

- Base viewport 720×1280 portrait / 1280×720 landscape; UIScaleService derives scale 1.0–2.5 from DPI/resolution and font multiplier 1.0–2.0.
- SafeAreaRoot converts physical Android/iOS display safe area into virtual viewport insets; recalculates on viewport resize; fallback margins if geometry invalid.
- ThemeManager recalculates panel/card sizes and min touch targets; orientation/viewport/overlay confirmation changes actual button and map-node positions.
- MetaMap portrait layout uses min size 672×892 and vertical scrolling; landscape has different sizing and reserves confirmation card width.
- Slot/event/map/tutorial/trap child controls are created dynamically; absolute coordinates and button indexes are not stable identifiers.

Следующий этап: Main scene + dynamic control tree, panel-by-panel semantic anchors, touch input routing and portrait/landscape comparison.


## 21. RECHECK_30 — Main scene tree and dynamic navigation surfaces (2026-12-27)

Отчёт: `RECHECK_30.md`.

- Изучен Main PackedScene binary: единый UIRoot/SafeAreaRoot со статическими MainMenu, Hub, CharacterSelect, TierSelect, RunPanel, Results и modal/overlay surfaces.
- RunPanel содержит DungeonViewport/WorldViewport/DungeonFloorView и nested FightOverlay; FightOverlay — под-состояние RunPanel, не отдельный top-level screen.
- MetaMapSelectOverlay static children: ContentPanel, MapDimOverlay, StatusScrimTop, ContentBox, Header, DungeonNameLabel, LayerProgressLabel, MapMargin, MetaMapView, KeysHeldBar, CloseButton; confirm/escape panels динамические.
- MetaMapView/EventModal/SlotPickerPanel/ContinueGamePanel PackedScenes являются thin root controls; карты/choices/slot cards/confirm controls строятся runtime.
- SlotPickerPanel/ContinueGamePanel dynamically added under SafeAreaRoot; transient CanvasLayers include slot/dungeon transitions, new-game intro, dungeon outro, fountain/lore/treasure/elite presentations; TrapLabNative and AtlasTower screens instantiate on demand.

Следующий этап: полный signal/callback map навигационных controls, динамические enabled/disabled условия, topmost CanvasLayer/z-order и portrait/landscape layouts.


## 22. RECHECK_31 — navigation callback graph and first-run path correction (2026-12-27)

Отчёт: `RECHECK_31.md`.

**Correction to RECHECK_24:** Character Select does not always lead to Tier Select. For a first-run profile (`ascendancy_completed=false`), Character Start bypasses Hub/Tier Select and starts the fixed `dungeon_rat_nest` T1 opening tutorial. Established profiles return to Hub, then use Dungeon CTA → Tier Select → run.

- Mapped main navigation controls and callbacks: New Game, Continue, slot, Character Select, Tier Select, Descend, Escape, MetaMap Enter, Event choice/Continue, Results Back/Run Again.
- Main Menu visibility depends on league mode, age eligibility and remembered online session; Continue disabled when no filled slots or cloud restore pending.
- Tier Start gate: preparation busy, condition overlay, locked state, duplicate start tap; paywall-locked option can still be enabled to open paywall.
- Descend requires stairs_choice or room_clear_descend_armed, no transition/overweight; unclaimed chest creates separate confirmation; resolve_stairs_choice can own transition.
- Escape requires can_escape, confirmation and successful end_run save; save failure leaves run active.
- Results actions gated by reveal and league settlement; Run Again may route to Atlas/Sigils instead of Tier Select.

Следующий этап: full modal confirmation/back map, topmost z-order, screen-arrived postconditions and online/league account flow.


## 23. RECHECK_32 — Back dispatcher, modal precedence and CanvasLayer stack (2026-12-27)

Отчёт: `RECHECK_32.md`.

- Android `NOTIFICATION_WM_GO_BACK_REQUEST` и `ui_cancel` сходятся к `Main._handle_back_request()`, но входят разными путями; `UIConstants.route_back_input()` помечает событие handled и не повторяет echo.
- Main выбирает верхнюю видимую back-surface динамически: CanvasLayer → accumulated z-index → порядок узлов в scene tree. Порядок массива кандидатов не является фиксированным приоритетом.
- Пустое действие у EventModal, EchoDraftModal и ряда finale/reveal surfaces поглощает Back без закрытия; это не запускает fallback к нижнему экрану.
- Escape confirmation Back только отменяет подтверждение; MetaMap Back закрывает только текущую confirmation; salvage/slot-delete confirmations вызывают cancel callbacks, не destructive confirm.
- Зафиксирован первый статический inventory значимых CanvasLayer: room presentations 121, dungeon transition 122, slot transition 125, EnemyInfo 128, MainMenu cover 199 и др.
- Swipe-to-dismiss — отдельный ограниченный канал с allowlist и геометрическими условиями.
- Границы: одновременные runtime overlays, визуальное перекрытие и реальное поведение device Back не проверялись.

**Текущий приоритет (заменяет старые очереди, связанные с боёвкой/скиллами):** продолжать исследование игрового UI и жизненного цикла подземелий — confirmation callback graph, online/league account flow, room-specific handoffs/recovery (shop/fountain/treasure/TrapLab/Atlas), затем portrait/landscape navigation matrix и screen observer pre/postconditions. Боёвку и скиллы не возобновлять без отдельного запроса.


## 24. RECHECK_33 — destructive confirmations and transaction commit paths (2026-12-27)

Отчёт: `RECHECK_33.md`.

- Slot overwrite требует два подтверждения, затем Slot Transition → Character Select; фактический `reset_profile_for_new_game()` происходит только после Character Start.
- Character delete тоже двухэтапный: offline удаляет локальный save после второго Confirm, League отправляет асинхронный server request с busy/refusal/success paths.
- Salvage: mark → preview → confirmation → commit. Back в confirmation сохраняет marked set; footer Cancel отдельно выходит из salvage mode и очищает отметки.
- Offline salvage повторно проверяет gates и выполняет RunService commit; online salvage разделяет eligible batches, pending/unsettled items и server responses.
- Generic styled Cancel button и Back могут иметь разные callback paths. Back на chest warning не descends; Back на condition-removal confirmation не снимает condition; League Run dialog Back использует отдельный title-navigation callback.

Следующий приоритет: online/League account flow и room-specific handoffs/recovery.


## 25. RECHECK_34 — online / League account and character lifecycle (2026-12-27)

Отчёт: RECHECK_34.md.

- Разделены league mode, auth state, awaiting-auth и active online hero; online roster не равен загруженному персонажу.
- Main Menu age gate определяет видимость Login/Continue Online; Play Offline остаётся отдельным путём.
- Login открывает PurchaseAccountPanel и после signed_in входит в online; Continue Online пытается восстановить remembered session; Play Offline запрещает League network и освобождает auth session.
- Account response строит roster; Create идёт через Character Select → server character_create → roster append → отдельный character_load.
- Character load проверяет selected character id и auth subject, распаковывает progression и учитывает kept-save revision/nonces.
- LeagueClient проверяет network/auth/session epoch и отбрасывает stale responses; Main дополнительно отбрасывает left_online/left_character.
- Смена auth subject во время активного героя вызывает безопасный выход из текущего hero и повторный вход в roster другого аккаунта.

Следующий приоритет: room-specific handoffs/recovery для Shop, Fountain, Treasure Door, TrapLab и Atlas Tower.


## 26. RECHECK_35 — room handoffs and recovery (2026-12-27)

Отчёт: RECHECK_35.md.

- Shop room: shop_overlay_open блокирует room clear; закрытие overlay снимает флаг и возобновляет run; online stock/buy использует scope guards и async response.
- Fountain: отдельный commit point внутри ритуала (~4.22 s); до commit cancel не применяет эффект, после commit отменяется только presentation.
- Treasure Door: ключ расходуется и дверь становится open до cinematic; receipt проверяет run/room/tile; Back/focus/resize отменяют только presentation.
- TrapLab: отдельный simulation loop и сериализованный chamber state; settlement требует reward claimed или defeat HP<=0. TrapLab не имеет отдельного Back candidate; системный Back может открыть Retreat confirmation.
- AtlasTowerFlow: pending statue/pick/blacksmith screens восстанавливаются из run state; Statue и обязательный in-run pick не закрываются обычным Back; Blacksmith Back сначала закрывает nested state, затем может выполнить Leave/clear node.
- Следующий приоритет: portrait/landscape navigation matrix и screen observer pre/postconditions.


## 27. RECHECK_36 — responsive navigation matrix and screen observer model (2026-12-27)

Отчёт: RECHECK_36.md.

- Logical viewport switches between portrait 720×1280 and landscape 1280×720; SafeAreaRoot converts Android/iOS display safe area; UI scale/touch targets are recomputed.
- Documented orientation differences for Character Select, Character Sheet, Tier Select, MetaMap, Inventory, Shop and Hub popup.
- Base screen and overlays must be tracked separately; RunPanel may remain visible beneath MetaMap/Event/Shop/TrapLab/Atlas/presentations.
- Main screen_changed events cover main_menu, game_menu, character_select, run_panel and training, but not ResultsPanel and most overlays.
- Defined observer cues from panel visibility, run status, room/node, modal stack, transaction state and semantic controls.
- Added action preconditions/postconditions and coordinate invalidation rules for orientation, safe area, keyboard and dynamic panel re-layout.
- Research remains incomplete: remaining imported UI resources/scenes and final coverage audit of 252 GDScripts + 55 PackedScenes.

Следующий проход: remaining dynamic UI surfaces and imported screen resources, then full file coverage audit.


## 28. RECHECK_37 — chest reward receipt and release event signal (2026-12-27)

Отчёт: RECHECK_37.md.

- Уточнено различие RemoteControl debug TCP server и внутреннего event_emitted signal: non-debug build выключает remote server, но emit_event() испускает signal до _enabled guard.
- RunController сначала применяет chest rewards к state, затем создаёт immutable receipt с currency/item deltas; ChestPresentation показывает receipt, а не выдаёт loot.
- ChestPresentation держит очередь receipts; Back во время opening раскрывает reward, следующий допустимый Back закрывает; следующая запись открывается без освобождения общего pause owner.
- Main resumes run only after the whole chest receipt queue finishes, then drains deferred drops and may settle TrapLab.
- Restore resets presentation UI/seen IDs; persisted reward state remains authoritative.
- Подтверждена инвентаризация 55 PackedScenes: 23 gameplay/UI + 32 hero looks; attached scripts and static-vs-dynamic scene complexity recorded.

Следующий приоритет: remaining navigation-critical UI scripts and exported PackedScene coverage.


## 29. RECHECK_38 — Settings, enemy roster and remaining UI roots (2026-12-27)

Отчёт: RECHECK_38.md.

- SettingsPanel dynamically builds language/audio/accessibility/tutorial/transfer controls. Only Run Settings pauses the active run; close flushes preferences, restores hidden combat layers if applicable and releases pause.
- EnemyRosterPanel shows silhouettes until encountered/killed; clicking any non-empty enemy id opens EnemyInfoModal, not a dungeon action. In-run bestiary owns a separate pause flag.
- SlotCard commits selection only on same-pointer release within 10 px and inside the card; drag/focus loss cancels; Delete is separate.
- Classified remaining exported UI PackedScenes; IdlePicker/OfflineReport/Cosmetics/ActiveSkills/Subclass progression remain parked as scope requires.

Следующий приоритет: remaining navigation-critical scene links and dynamic CanvasLayers, then full 252-script/23-gameplay-PackedScene coverage audit.


## 30. RECHECK_39 — Back-surface completeness and uncovered edge cases (2026-12-27)

Отчёт: RECHECK_39.md.

- Сопоставлены 35 CanvasLayer scripts с Main._back_surface_entries(); разделены interactive Back surfaces, parent-owned overlays, passive visuals и intentional no-op story surfaces.
- PetAdoptionReveal управляется через CosmeticsPanel: первый Back закрывает reveal и сохраняет current/default name; при rename=true Back закрывает без named commit; следующий Back закрывает CosmeticsPanel.
- RatePromptPanel layer 70 имеет локальный ui_cancel handler, но отсутствует в Main Back candidate list. При Android system notification и видимом Hub возможен fallback в _on_hub_characters_pressed() вместо Later — STATIC RISK, runtime не проверялся.
- SplitScreenIntroOverlay отсутствует в Back list; boss intro/combat path parked per user priority, дальнейший анализ не выполнялся.
- Passive visual CanvasLayers и deliberate no-op finale surfaces не следует автоматически считать пропущенными Back handlers.

Следующий приоритет: remaining non-combat interactive surfaces (StudioIntro, LoreCodex, Tutorial Index, RatePrompt) and full Back candidate registry audit.


## 31. RECHECK_40 — startup intro and non-combat nested Back paths (2026-12-27)

Отчёт: RECHECK_40.md.

- StudioIntro runs before Main; it prefetches content, loads Main asynchronously, waits for BootWarmup and supports touch/keyboard skip. MainMenuPresentation then owns a layer-199 cover and temporarily disables button input for its reveal.
- MainMenuPresentation has local ui_cancel skip but is absent from Main Back candidates; system WM_GO_BACK notification may take Main's no-candidate fallback. STATIC RISK, no device test.
- LoreCodex Back is two-stage during replay: first skip replay, second close Codex.
- TutorialIndex closes independently; Settings remains underneath and retains any Run Settings pause owner.
- RatePromptPanel is shown over Hub after settlement; local ui_cancel selects Later, but it is absent from Main Back candidates. STATIC RISK refined.
- Next: final non-combat CanvasLayer/parent-owner audit; combat intro remains parked.


## 32. RECHECK_41 — remaining CanvasLayer owners and narrative Back risks (2026-12-27)

Отчёт: RECHECK_41.md.

- HeroThoughtPresenter is an interactive CanvasLayer (lines, plate, skip, choice buttons) but is not a Main Back candidate. Choices auto-select first option after timeout_s (default 6 s).
- Weigher flow uses HeroThoughtPresenter before ShopOverlay. Main Escape fallback does not check active Weigher choice; Back may open Retreat confirmation while choice timeout continues — STATIC RISK, no runtime test.
- LoreBeatFlash and AchievementUnlockBanner are transient/passive presentation layers, not base navigation screens.
- MainMenuPresentation and RatePromptPanel remain unregistered Back surfaces with local ui_cancel handlers and possible system Back fallthrough.
- Owner audit classifies surfaces as explicit Back candidate, parent-owned, passive visual or intentional no-op.

Следующий приоритет: final callable/owner audit of every Main Back candidate and all non-combat interactive CanvasLayers.


## 33. RECHECK_42 — Main Back candidate audit and fallback safety (2026-12-27)

Отчёт: RECHECK_42.md.

- Сведён полный source-level Back fallback: без кандидата Back может открыть Hub Characters/Continue flow, Escape confirmation, Results Back, League Back или quit.
- Main Back candidate inventory классифицирован по presentation, tutorial/lore, account/store, inventory, dungeon, Atlas, base overlays, Results/training и base navigation.
- Parent-owned PetAdoptionReveal не является пропуском: CosmeticsPanel закрывает child первым; adoption close может сохранить current/default name.
- STATIC RISKS: RatePromptPanel (system Back может уйти в Hub fallback), MainMenuPresentation (может уйти в quit/mode fallback), HeroThoughtPresenter/Weigher choice (таймер выбора продолжает auto-pick при возможном Retreat confirmation).
- SplitScreenIntroOverlay остаётся PARKED как combat/boss intro.
- Никакой код игры/бота не изменялся.

Следующий приоритет: full 252 GDScript + 23 gameplay PackedScene coverage audit, imported UI resources/shaders and consistency review.


## 34. RECHECK_43 — Hub navigation and profile Back stack (2026-12-27)

Отчёт: RECHECK_43.md.

- HubUIController builds responsive hero page navigation across Inventory, Character and Skills; portrait icon-only, landscape icon+text; switching is guarded and animated.
- HubReferencePanel is a parent-owned reference overlay with opener focus restoration; Back closes it without run pause.
- ProfilePanel has a seven-step nested Back stack: furnishing detail → room picker → arranging → card → wall → hideout → showcase → close.
- Main's Hub fallback opens ContinueGamePanel offline or League roster online; it is not app exit.
- Hub popup reveal is owned by Main; Back closes the popup rather than reversing page history.
- Skill mechanics remain parked; only the Hub page wrapper is documented.

Следующий приоритет: navigation-critical 252-script/23-gameplay-scene coverage, focusing on dungeon state, room handoffs, UI, pause and restore. Skills/combat mechanics remain parked.


## 35. RECHECK_44 — Dungeon condition overlay lifecycle (2026-12-27)

Отчёт: RECHECK_44.md.

- Main owns one DungeonConditionOverlay/DungeonConditionCard and reparents it between Tier Select, Atlas and SafeAreaRoot; it is a host overlay, not a base screen or independent CanvasLayer.
- Pre-run mode reads pending preparation state and permits Apply/Remove; in-run mode reads the active run snapshot, is read-only and pauses the run timer until closed.
- RunPanel condition icons are the in-run entry point; a stationary character while this card is open is expected because simulation is paused.
- Remove confirmation is nested under the overlay. Android Back closes the parent card and destroys the confirmation, but does not invoke the destructive remove callback.
- Sequence guards and busy checks protect offline mutations; League tablet path is only statically traced.
- No combat/skill mechanics, APK build, bot changes or phone tests.

Следующий приоритет: continue the 252-script/23-scene audit on dungeon navigation, room-specific UI handoffs, pause ownership, restore and state transitions; keep skills/combat parked.


## 36. RECHECK_45 — Atlas of Scars descent picker and run-start recovery (2026-12-27)

Отчёт: RECHECK_45.md.

- Atlas descent picker is a Main-owned CanvasLayer (layer 64); Main explicitly registers it as an Android Back candidate. Cancel/Back closes selection without consuming the pending sigil.
- Picker validates the exact pending sigil and lists only dungeons returned as unlocked for that Atlas depth; selected profile dungeon is used when still available, otherwise first unlocked entry.
- Offline descent revalidates the sigil and target dungeon in RunLifecycleService. Prepared descent has explicit rollback of profile, run state, RNG and bookkeeping if save fails.
- Unprepared offline descent clears the pending sigil after in-memory run creation and then relies on Main's asynchronous autosave; crash consistency in that window remains unverified.
- Online descent uses server run_start journal/retry/response validation before creating local League run state; no live account was exercised.
- After transition cover, Main revalidates active run_id before rebuilding RunPanel.
- No combat/skill mechanics, APK build, bot changes or phone tests.

Следующий приоритет: continue navigation-critical coverage of remaining gameplay scripts/scenes, especially room-specific screens and state restoration; keep combat/skills parked.


## 37. RECHECK_46 — DungeonDepthPass rendering/navigation boundary (2026-12-27)

Отчёт: RECHECK_46.md.

- DungeonDepthPass is a renderer: wall faces, ledges/rims, floor patches, SDF shading, foreground, debris, features and room-purpose furnishings.
- It consumes a wall predicate and local render grid; it does not own the dungeon graph or call movement/pathfinding services.
- Recovered script creates render nodes (Sprite2D/Node2D/SubViewport) and contains no physics bodies, collision shapes or navigation regions.
- Reserved/furnished/cut cells are render metadata, not proof of blocked gameplay tiles.
- DungeonFloorView separates base _is_wall_at from _is_render_wall_at; hidden secret and opening-cover tiles are included in render-wall geometry.
- For the bot, visible wall faces, ledges, shadows and furnishings must not replace minimap/gameplay walkability evidence.
- No combat/skill mechanics, APK build, bot changes or phone tests.

Следующий приоритет: continue navigation-critical source/scene coverage, especially remaining room-specific transitions, observer-visible state and restore behavior; keep combat/skills parked.


## 38. RECHECK_47 — DungeonViewport touch-to-tile pipeline (2026-12-27)

Отчёт: RECHECK_47.md.

- Physical touch passes through DungeonViewport → WorldContainer/SubViewport scale → SubViewport canvas transform inverse → FloorLayer.local_to_map; a room-exit hitbox can override the ordinary tile lookup when stairs architecture is known.
- TouchScrollManager uses a 10 px drag threshold. Touch movement, pan, pinch and stationary taps are distinct paths; focus/app pause/visibility changes cancel gestures.
- Touch tile_clicked uses the original pressed tile; tile_stationary_tapped requires release to map to the same tile. Small drift can preserve movement but suppress special interaction.
- Main routes normal movement, tutorial hotspots, trap interactions, fountain/lore-tablet approach and cracked-wall approach through separate handlers.
- Special taps require an active, unpaused run and no visible modal/back surface; pending actions are guarded by current meta-map room ID.
- Screen-to-cell conversion is dynamic; never assume a fixed physical-pixel-to-tile ratio.
- No combat/skill mechanics, APK build, bot changes or phone tests.

Следующий приоритет: continue remaining navigation-critical script/scene coverage, especially room-specific interaction states and app-restore transitions; keep combat/skills parked.
