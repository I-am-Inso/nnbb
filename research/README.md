# No Name Below — исследование файлов игры

Последнее обновление: 2026-12-27  
Репозиторий: [I-am-Inso/nnbb](https://github.com/I-am-Inso/nnbb), исследовательская ветка `research/full-gdc-decompilation`.

## Назначение

Постоянный журнал анализа распакованных файлов No Name Below. Цель текущего этапа — разобраться во внутреннем устройстве игры и перепроверить выводы по исходникам, сценам, данным и ресурсам. Разработка Android-бота и телефонные эксперименты отложены.

## Документы

- [FINDINGS.md](FINDINGS.md) — подтверждённые находки, гипотезы и ограничения.
- [FILE_QUEUE.md](FILE_QUEUE.md) — очередь файлов и статусы анализа.
- [MINIMAP.md](MINIMAP.md) — исследование мини-карты и её данных.
- [ASSET_INVENTORY.md](ASSET_INVENTORY.md) — сводка всех 19 994 файлов и основных типов ресурсов.
- [GDC_INVENTORY.md](GDC_INVENTORY.md) — список всех 252 скомпилированных GDScript.
- [RECHECK_01.md](RECHECK_01.md) — перепроверка первого пакета исходников и исправленные трактовки.
- [RECHECK_02.md](RECHECK_02.md) — проверка полной декомпиляции и подробная сверка движения, дверей и спуска.
- [RECHECK_03.md](RECHECK_03.md) — генерация meta-map, типы комнат и пары ключ/сокровище.
- [RECHECK_04.md](RECHECK_04.md) — сегментированные забеги Atlas Tower, контрольные точки, боссы, статуи и кузнец.
- [RECHECK_05.md](RECHECK_05.md) — UI Atlas Tower, восстановление сохранений, миграция и отступление.
- [RECHECK_06.md](RECHECK_06.md) — условия ручного отступления, авто-отступление и терминальное сохранение наград.
- [RECHECK_07.md](RECHECK_07.md) — порядок шагов движения, прерывание маршрута боем, враги, сундуки и интерактивные объекты.
- [RECHECK_08.md](RECHECK_08.md) — размещение врагов/сундуков, procgen v2 и риск пересечений в legacy fallback.
- [RECHECK_09.md](RECHECK_09.md) — патрулирование врагов, преследование, память цели и исключения для открытия дверей.

## Правила ведения

1. **Подтверждено** — прямо следует из исходника, данных или проверенного результата инструмента.
2. **Гипотеза** — правдоподобное объяснение, которое ещё надо проверить.
3. **Не исследовано** — файл найден, но содержимое/логика не разобраны.
4. После каждого этапа перепроверять не только функцию, но и её вызовы, изменения состояния и связанные ресурсы.
5. Сохранять точные пути файлов и отмечать исправления предыдущих трактовок.
6. Не объявлять весь APK разобранным до завершения проверки сцен, данных, шейдеров и импортированных ресурсов.

## Текущий статус GDScript

Полная декомпиляция 252/252 файлов прошла успешно. ZIP-артефакт и лог независимо проверены: 252 восстановленных `.gd`, 252 успешных записи, 0 ошибок/таймаутов. Результат и оговорка о проверке workflow описаны в [RECHECK_02.md](RECHECK_02.md).

## Текущий приоритет

Перекрёстная проверка gameplay-кода: движение, прерывания маршрута, двери, сундуки, интерактивные объекты, комнаты особых типов, переходы между узлами и завершение забега. Затем — остальные скрипты, 55 packed scenes, JSON-данные, шейдеры и resource remaps.

## Ограничения проекта

- Не собирать APK и не менять Android-бота.
- Не запускать эксперименты на телефоне.
- Исследовательские изменения вести в отдельной ветке и PR; не сливать PR автоматически.
- Workflow восстановления GDScript только читает игровые ресурсы и публикует временный Actions artifact; он не собирает Android-приложение.


## Дополнительные игровые системы

- [RECHECK_10.md](RECHECK_10.md) — Idle Farm, задания и достижения, League combat telemetry, биомные угрозы, тренировочная зона и следующие направления расширения анализа.

- [RECHECK_11.md](RECHECK_11.md) — инвентарь, оценка предметов, вероятностный crafting planner, auto-orb, auto-salvage и внутренние agent/turbo hooks.

- [RECHECK_12.md](RECHECK_12.md) — локальные и облачные сохранения, перенос персонажа, ежедневные награды, progression economy и runtime-статусы талантов.

- [RECHECK_13.md](RECHECK_13.md) — event choices and chains, Trap Lab real-time puzzle, fountain commit, lore tablets and room props.

- [RECHECK_14.md](RECHECK_14.md) — account/League Market, pets and passive bonuses, retinue summons, enemy possession and seasonal service status.

- [RECHECK_15.md](RECHECK_15.md) — runtime ContentService snapshot, counts of gameplay data, 66 TrapLab layouts, Tetris/seasonal/challenge wiring status and all 72 JSON categories.

- [RECHECK_16.md](RECHECK_16.md) — runtime room templates, floor-specific dungeon enemy pools, enemy ability-to-skill graph and telegraphed combat execution.

- [RECHECK_17.md](RECHECK_17.md) — 744-node talent tree planner, graph-safe refunds, skill progression and player-facing AUTO SKILLS/AUTO FULL logic.

- [RECHECK_18.md](RECHECK_18.md) — six Atlas Tower Blacksmith contracts, item eligibility, preview/commit, online sealed settlement and death-loss risks.
- [RECHECK_19.md](RECHECK_19.md) — full 384-skill catalog, 203 enemy ability links, enemy skill execution and boss encounter mechanics.
- [SKILL_CATALOG_384.md](SKILL_CATALOG_384.md) — complete index of all 384 skill definitions.
- [ENEMY_THREAT_SHEET_159.md](ENEMY_THREAT_SHEET_159.md) — 159 enemies and joined ability-to-skill threat summary.
- [RECHECK_20.md](RECHECK_20.md) — summon/retinue lifecycle, commands, stat inheritance, combat tick, talent and affix integration.
- [SUMMON_SYSTEM_REFERENCE.md](SUMMON_SYSTEM_REFERENCE.md) — 15 summon skills, 11 summons, 15 talent nodes and 49 summon affixes.
- [RECHECK_21.md](RECHECK_21.md) — effective 759-node runtime talent graph, unlock/stat/refund/reset consumers.
- [RECHECK_22.md](RECHECK_22.md) — item/affix inventory, runtime overlays, affix roll pipeline and unique drop conversion.
- [ITEM_CATALOG_705.md](ITEM_CATALOG_705.md) — full 705-item and 53-unique-item index.
- [AFFIX_CATALOG_RUNTIME_5480.md](AFFIX_CATALOG_RUNTIME_5480.md) — merged runtime affix catalog with 5,480 definitions.
- [RECHECK_23.md](RECHECK_23.md) — weapon/defensive physical conversion, skill-level affixes and stat projection.\n- [RECHECK_24.md](RECHECK_24.md) — game screen flow, dungeon exploration state machine, Meta Map, transitions, Back handling, save/pause behavior and debug-only RemoteControl.\n- [RECHECK_25.md](RECHECK_25.md) — MetaMap hit-testing and pan, event modal/chains, tutorial blockers and slot overwrite confirmations.\n- [RECHECK_26.md](RECHECK_26.md) — six run statuses, opening tutorial navigation mode, Back edge cases and special-room UI branches.\n- [RECHECK_27.md](RECHECK_27.md) — pause owner inventory, simulation blocking layers, semantic UI anchors and gesture cancellation.\n- [RECHECK_28.md](RECHECK_28.md) — app pause/focus loss, transition interruption, async Continue cancellation and run-state UI reconstruction.\n- [RECHECK_29.md](RECHECK_29.md) — virtual viewport, UI scaling, Android/iOS safe area, responsive panels and touch-coordinate stability.\n- [RECHECK_30.md](RECHECK_30.md) — Main PackedScene screen tree, RunPanel hierarchy and dynamically instantiated navigation surfaces.\n- [RECHECK_31.md](RECHECK_31.md) — navigation callbacks, button gates and first-run path correction.\n- [RECHECK_32.md](RECHECK_32.md) — Android Back dispatcher, modal precedence, confirmation cancel paths and CanvasLayer stack.\n- [RECHECK_33.md](RECHECK_33.md) — two-step slot overwrite/delete, salvage preview/commit and generic confirmation callback paths.\n- [RECHECK_34.md](RECHECK_34.md) — offline/online entry, auth restore, League roster, character create/load and stale-session guards.\n- [RECHECK_35.md](RECHECK_35.md) — Shop/Fountain/Treasure Door/TrapLab/Atlas Tower handoffs, commit points and recovery behavior.\n- [RECHECK_36.md](RECHECK_36.md) — portrait/landscape layouts, safe area, base screen vs overlays and observer pre/postconditions.\n- [RECHECK_37.md](RECHECK_37.md) — chest reward receipt queue, Back behavior, pause release and RemoteControl event signal.\n- [RECHECK_38.md](RECHECK_38.md) — Settings pause/focus, EnemyRoster → EnemyInfo and SlotCard tap-vs-drag behavior.\n- [RECHECK_39.md](RECHECK_39.md) — CanvasLayer/Back inventory, parent-owned pet reveal and RatePrompt system-Back risk.\n- [RECHECK_40.md](RECHECK_40.md) — StudioIntro/Main Menu handoff, LoreCodex replay Back and Tutorial Index parent pause.\n- [RECHECK_41.md](RECHECK_41.md) — HeroThoughtPresenter/Weigher choice timing, non-combat CanvasLayer owners and Back fallthrough risks.\n- [RECHECK_42.md](RECHECK_42.md) — complete Main Back candidate inventory, fallback routes and static risk matrix.\n- [RECHECK_43.md](RECHECK_43.md) — Hub hero-page navigation, reference panel, ProfilePanel nested Back stack and Hub fallback.
- [RECHECK_44.md](RECHECK_44.md) — DungeonConditionOverlay, Tier/Atlas preparation host, read-only in-run inspection, pause release and nested Back/remove confirmation behavior.
- [RECHECK_45.md](RECHECK_45.md) — Atlas of Scars dungeon picker, pending-sigil validation, offline/online run start, prepared rollback and transition run_id guard.
- [RECHECK_46.md](RECHECK_46.md) — DungeonDepthPass render-only geometry, decoration metadata and base-wall vs render-wall distinction for secret walls.
- [RECHECK_47.md](RECHECK_47.md) — DungeonViewport screen-to-tile transforms, 10 px gesture threshold, stationary special taps and Main routing for fountain/lore/secret/trap targets.


## Точка восстановления контекста

**Главная сводка:** [MASTER_RESEARCH_STATUS.md](MASTER_RESEARCH_STATUS.md) — консолидированные выводы по всем направлениям, ограничения текущего этапа и точный следующий шаг.

**Последние завершённые темы:** RECHECK_19–23 — навыки и босс-механики, summons/retinue, runtime talent graph, предметы/аффиксы и первый проход stat consumers.

**Текущий следующий проход:** navigation-critical audit of the remaining 252 GDScripts and 23 gameplay PackedScenes, focusing on dungeon exploration, screen transitions, room-specific UI, Back/pause semantics and restore/recovery. Skills, combat, item tuning and affix mechanics are parked until the user changes priority.

Продолжать только read-only исследование распакованных файлов. Не собирать APK, не менять бота, не проводить телефонные тесты, PR #2 не сливать.
