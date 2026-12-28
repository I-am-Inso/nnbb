# RECHECK_15 — Runtime content snapshot and full JSON data audit

Дата: 2026-12-27  
Источник: публичное дерево репозитория main для исходных asset JSON; runtime consumers проверены по восстановленному GDScript.  
Статус: PARTIAL — все 72 JSON paths классифицированы; основной snapshot, TrapLab pack и несколько каталогов разобраны структурно, остальные визуальные JSON требуют выборочной проверки.

## 1. Критически важное уточнение: content_snapshot.json загружается в runtime

Хотя файл лежит в каталоге assets/ci, ContentService.SNAPSHOT_PATH указывает на res://ci/content_snapshot.json. ContentService.load_snapshot по умолчанию загружает именно его, при необходимости использует background prefetch, строит индексы, объединяет дополнительные данные и вызывает validate_snapshot.

Следовательно, assets/ci/content_snapshot.json — не просто отчёт CI. Это основной runtime content snapshot игры. Это уточняет прежнюю осторожную формулировку «CI/reference data»: для этого файла она неверна.

Отдельно ContentService загружает:
- res://data/cosmetics.json — самостоятельный cosmetics catalog;
- res://ci/room_templates.json — отдельный room template catalog.

В snapshot также выполняются runtime merge operations:
- summon_affixes добавляются к основному affix catalog при включённом summon feature flag;
- summon_talent_nodes объединяются с global_talent_tree;
- weapon conversion и outgoing conversion affixes объединяются с основными affix data.

Это означает, что итоговый runtime каталог не всегда совпадает с одним сырым JSON-разделом: часть контента собирается из нескольких секций при загрузке.

## 2. Объём основного runtime content snapshot

Структурный подсчёт актуального snapshot:

| Раздел | Количество / состав |
|---|---:|
| Dungeons | 22 |
| Enemies | 159 |
| Heroes/classes | 4 |
| Items | 705 |
| Affixes | 5,389 |
| Skills | 384 |
| Global talent tree nodes | 744 |
| Summon talent nodes | 15 |
| Summon definitions | 11 |
| Event definitions | 96 |
| Daily challenge pool | 10 |
| Weekly challenge pool | 5 |
| Seasonal event definitions | 4 |
| Crafting recipes | 8 |
| Item sets | 9 |
| Ordinary drop tables | 33 |

В snapshot также находятся economy, loot tables, achievements, echoes, lore/lore beats, sigils, Atlas Tower data, tutorials, hero thoughts, unique items, weapon conversion rules, summon affixes и прочие системы.

### Что это меняет для будущего бота

- Можно построить справочник игры не по тексту UI, а по ID: dungeon_id, enemy_id, skill_id, item_id, affix_id, event_id.
- Один и тот же ID связывает конфигурацию, боевую логику, генерацию и presentation.
- Нужна версионность данных: content snapshot имеет schema_version и version_sha256; нельзя без проверки смешивать сведения из разных игровых версий.
- Для предметов и навыков полезнее хранить normalized semantic catalog, а не только названия, OCR-текст и координаты кнопок.

## 3. Events — 96 событий и сотни вариантов

В snapshot 96 event definitions. У события есть ID, название, flavor text, dungeon tags, min_floor, spawn_chance и choices.

Подсчёт choices:
- 257 choice entries;
- 257 probability checks;
- 43 always_fail checks;
- 58 always_succeed checks.

Ветви success/failure используют эффекты:
- apply_run_buff;
- apply_run_debuff;
- gain_currency_reward;
- gain_orb;
- lose_currency;
- gain_item;
- gain_xp;
- gain_hp;
- lose_hp;
- nothing.

В economy.events есть общие check formula parameters и caps для цепочек/эффектов. Поэтому EventModal и RunController — только механизм исполнения; содержание и баланс вариантов находятся в snapshot.

Для future event decision support нужно связать:
1. event definition и spawn eligibility;
2. choice check stat/type;
3. success/failure branch effects;
4. длительность run modifier;
5. currency/item/HP effects;
6. chain depth и next event.

## 4. TrapLab pack — 66 сохранённых layout records

assets/assets/data/trap_layouts.json:
- pack version = 1;
- generatorVersion = 8;
- 66 layout records;
- tiers 1–7 имеют по 9 records, tier 8 имеет 3 records.

В layout присутствуют routeShape, macroForm, encounterOrder, rooms, traps, corridors, gates, levers, objectives, branches, spawn, exit, chest, tiles, route, optionalRoute, validation и generation metadata.

Подсчёт trap objects по типу во всём pack:
- flame: 576;
- spikes: 280;
- darts: 268;
- saw: 119;
- piston: 87;
- darkbeam: 22;
- fireball: 22;
- lightning: 17;
- arcane: 5.

Pack содержит config для конкретного tier: move speed, player radius, interaction range, fixed simulation step, hazard timing, hit cooldown, max HP, damage per hit, refuge periods и solver tolerances.

### Связь с GDScript

TrapLabGenerator генерирует текущие layouts по seed/version; TrapLabLayout содержит legacy pack/fingerprint path. Следовательно, 66 JSON layouts не следует автоматически считать полным перечнем всех возможных современных trap rooms: это сохранённый pack/legacy reference, а генератор версии 8 способен создавать layouts по runtime parameters.

## 5. Tetris minigame — data есть, контроллера в GDScript не найдено

В snapshot есть minigames.tetris:
- поле 10×20;
- до 10 попыток в день;
- семь стандартных типов фигур I/O/T/S/Z/J/L;
- base gravity interval 1 second, ускорение 0.1 per level;
- scoring: 100 single, 250 double, 500 triple, 800 Tetris.

Но поиск по всем восстановленным GDScript не обнаружил Tetris controller, piece simulation, input handlers или UI. ContentService требует minigames как Dictionary, но не предоставляет get_minigames; прямых consumers этого раздела в GDScript tree нет.

Классификация: **content-only / implementation not found**. Возможны native implementation, удалённая/неактивная функция или остаток контента; по имеющимся данным нельзя утверждать, что мини-игра доступна в текущем Android runtime.

## 6. Seasonal events — конфигурация есть, текущая связка не подтверждена

В snapshot определены четыре сезонных окна:
- Winter Siege: дни 1–7, Frostfallen Keep, отдельный loot table;
- Void Tide: дни 9–15, Abyssal Citadel;
- Blood Moon: дни 17–23, Shadow Lair;
- Ancient Ruins: дни 25–31, Cursed Depths.

Каждое событие задаёт XP/drop-rate multipliers и exclusive loot table.

Однако:
- SeasonalEventService не имеет найденного caller в восстановленном GDScript;
- ContentService не реализует get_seasonal_events, хотя SeasonalEventService проверяет наличие именно такого метода;
- прямого runtime consumer seasonal_events в GDScript tree не найдено.

Классификация уточнена с RECHECK_14: это **данные, присутствующие в runtime snapshot, но сервисная связка в восстановленном GDScript не подключена**. Не считать сезонные бонусы активными без подтверждения другого runtime/native/server пути.

## 7. Challenges — конфигурация и evaluator связаны, UI caller не найден

Snapshot содержит daily pool из 10 и weekly pool из 5 заданий. ChallengeService выбирает 3 daily и 2 weekly детерминированно по day/week seed и проверяет условия через QuestConditionEvaluator.

ContentService предоставляет get_challenges(), поэтому доступ к данным существует. Но прямых callers ChallengeService в GDScript tree не найдено. Это отличается от SeasonalEventService: здесь getter существует, но вызов самого сервиса не обнаружен.

Классификация: **service + data present, runtime integration not found**.

## 8. Остальные JSON: что это за данные

72 JSON-файла распределяются по группам:

| Группа | Количество | Назначение |
|---|---:|---|
| Trap layout pack | 1 | Сохранённые trap chamber layouts / legacy fingerprints |
| Atlas coordinates | 2 | Геометрия Atlas of Scars/progression map |
| Hideout ambient | 10 | Ambient presentation settings для backdrops |
| Summon talent coordinates | 1 | Визуальная раскладка summon tree |
| Talent tree coordinates/headings | 2 | Позиции узлов и display headings |
| Class portrait animation | 4 | Анимационные метаданные портретов классов |
| Live dungeon animation metadata | 22 | Визуальные данные dungeon presentation |
| Decoration tilesets | 23 | Универсальный + dungeon-specific decoration data |
| Main content snapshot | 1 | Runtime game content |
| Room templates | 1 | Runtime room templates |
| Atlas map manifest | 1 | Atlas map tile/host manifest |
| Class histories | 1 | История/нарратив классов |
| Cosmetics catalog | 1 | Runtime cosmetics catalog |
| Kotlin tooling metadata | 1 | Build/tooling metadata, не игровой content |

Итого: 72.

### Приоритеты по этим группам

- Высокий: room_templates, content_snapshot, trap_layouts, Atlas progression coords, talent tree coords.
- Средний: cosmetics catalog, class histories, Atlas map manifest.
- Presentation-only/низкий для логики бота: hideout ambient, class portrait animation, dungeon live animation metadata, decoration tilesets.
- Не игровой контент: kotlin-tooling-metadata.json.

## 9. Важные корректировки к предыдущим отчётам

1. RECHECK_10: seasonal/challenge data — не просто «неизвестные JSON». Основной snapshot реально загружается ContentService в runtime. Но наличие секции не доказывает, что конкретный сервис/экран подключён.
2. RECHECK_13: TrapLab pack имеет 66 records и generatorVersion 8; текущий generator path и legacy pack path следует рассматривать отдельно.
3. RECHECK_14: SeasonalEventService не только не имеет caller — ожидаемый им ContentService.get_seasonal_events отсутствует в восстановленном ContentService.
4. Tetris config существует, но GDScript implementation не найден.

## 10. Следующие проверки

1. Разобрать room_templates.json: room types, template constraints, generation callers and collision/prop semantics.
2. Сверить 22 dungeon records с RunController/MetaMapGenerator: enemy pools, layer multipliers, boss/chest rates, room bands and special modifiers.
3. Сверить 159 enemy definitions с EnemyAI/CombatSimulator: behavior tags, resistances, attack types, ability triggers and special cases.
4. Разобрать 384 skill definitions и 744 talent nodes как граф выбора/исполнения: prerequisites, costs, rank scaling, effect types and active skill semantics.
5. Разобрать 705 items + 5,389 affixes через ItemMath/ItemFactory/LeagueItems, выделив runtime vs legacy/Atlas/League rules.
6. Выделить все economy sections, связать их с конкретными consumers и отметить неиспользуемые ключи.

## 11. Ограничения

- Snapshot был прочитан из публичного GitHub main; восстановленные GDScript — из decompilation artifact. При финальной сверке нужно зафиксировать, что обе стороны относятся к одной и той же версии APK.
- Числа описывают JSON data, а не число реально доступных пользователю экранов или активностей.
- «Не найден caller» означает отсутствие caller в восстановленном GDScript tree; native code, dynamic invocation or server-owned logic остаются открытыми.
- Никаких APK builds, phone tests, bot changes or game account operations не выполнялось.
