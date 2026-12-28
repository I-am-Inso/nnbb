# RECHECK_16 — Room templates, dungeon bands and enemy skill graph

Дата: 2026-12-27  
Область: room_templates.json, dungeon/enemy/skill sections of runtime snapshot, MetaMapGenerator, RunController, DungeonFloorGenerator, CombatSimulator.  
Статус: PARTIAL — template and enemy-skill graph checked; full per-enemy ability mechanics and per-dungeon special rules remain.

## 1. Room templates are runtime geometry and interaction data

room_templates.json contains 8 templates:
- combat_default — 13×13 combat room, no interactable props;
- elite_arena — 13×13 arena with four corner bone pillars;
- event_corridor — 9×9 corridor with central event shrine;
- shop_chamber — 13×13 chamber with merchant, hero spawn and stairs encoded in layout/legend;
- blacksmith_workshop — 13×13 workshop with blacksmith prop;
- fountain_grotto — 11×12 grotto with fountain and presentation props;
- treasure_vault — 7×7 vault with guaranteed rare chest;
- boss_chamber — 15×15 chamber with boss spawn, altar and themed props.

These templates are not merely background art:
- layout rows + legend define wall/floor/spawn/stairs/prop positions;
- props and prop_attrs define interactable objects and their attributes;
- tile_palette_id selects tile palette;
- canvas_modulate_brightness and ambient_sfx control presentation.

### Runtime binding path

- ContentService loads and validates the room template catalog at startup.
- MetaMapGenerator._pick_template_id chooses a template by room_type and stores its ID in the meta-map node payload.
- RunController._resolve_room_template first uses payload.template_id, then falls back to the first template for room_type.
- RunController._parse_layout_room converts the layout/legend into actual tile arrays and props.
- Main.gd reads template metadata to choose tile palette and presentation.

Currently there is one template per room type, so the random selection among candidates does not produce visible variety for these eight categories.

### Optional blacksmith template

ContentService.REQUIRED_ROOM_TYPES checks combat, elite, event, shop, fountain, treasure and boss. It does not require blacksmith, even though blacksmith_workshop exists in the JSON. This makes blacksmith an optional template category rather than a required core room type. Its actual caller path should be traced alongside Atlas Tower blacksmith screens.

### Generator correction

DungeonFloorGenerator.pass_4_room_templates currently returns empty template bindings in the recovered GDScript. The actual template ID selection found in this path is MetaMapGenerator._pick_template_id, followed by RunController._resolve_room_template. Do not attribute template selection to pass_4 just because of its name.

## 2. Dungeon definitions give the bot a floor-aware threat catalog

The 22 runtime dungeon definitions span tiers 1–8 and 8–22 layers. They include:
- boss_id and boss loot table IDs;
- chest_rate;
- global enemy pool and layer multipliers;
- enemy_count_per_layer;
- enemy_room_bands, which define the eligible enemy IDs by floor range;
- special room bands, dungeon modifiers and progression data.

The chest_rate range across definitions is approximately 0.20–0.42. Enemy pool size ranges from 4 to 8. Enemy room bands progressively introduce later-tier enemy types and remove earlier ones, rather than drawing from the entire dungeon enemy pool on every floor.

### Future value

A floor-aware observer can use dungeon_id + floor_index to predict the set of likely enemy IDs, prepare recognition templates and classify unexpected enemies. This is more reliable than maintaining one global list of 159 enemies without context.

It also enables a future route/encounter planner to estimate:
- likely enemy archetypes on the next floor;
- expected combat difficulty;
- boss floor and expected boss identity;
- chest/loot opportunity by dungeon;
- which skills/status effects should be watched.

These are planning signals, not guarantees of the exact enemies in a generated room.

## 3. Enemy definitions link directly to skill definitions

The snapshot contains 159 enemy definitions. Every enemy has at least one ability ID:
- 203 enemy ability references in total;
- 203 unique ability IDs;
- all 203 IDs resolve to entries in the 384-skill catalog.

Enemy abilities are therefore not opaque strings: they point into the same skill definition catalog used by ContentService.get_skill.

Enemy behavior_tags are also present. The most common tags include aggressive, ranged_harass, support_caster, defensive, debuff, boss, slow_brute, ranged_focus, enrage, assassin and healer.

However, a full GDScript-tree search found no direct read of the behavior_tags field. The tags are useful metadata for future classification, but they are not confirmed inputs to the current enemy decision logic.

## 4. CombatSimulator executes enemy skills as telegraphed actions

The enemy skill loop is explicit:

1. Skip dead enemies, stunned/frozen enemies, enemies with a pending action or pending impact, and silenced enemies.
2. Read the enemy's abilities list.
3. For boss encounters, delegate skill sequencing to BossEncounterRules; otherwise use the normal ready-skill picker (bosses outside that ownership path may use a random picker).
4. Check cooldown and resource affordability.
5. Resolve the skill definition from ContentService.
6. Apply cooldown and spend resource.
7. Start a telegraph if telegraph_ticks > 0; otherwise resolve immediately.
8. Telegraph start is logged with enemy_id, enemy_slot, skill_id, skill_name and ticks_left.
9. On completion, resolve the effect; pending actions can be interrupted and produce an interruption log.

The normal non-boss picker walks the enemy's ability list and chooses the first skill that is off cooldown and affordable. Boss encounter owners use their separate sequence/rotation rules.

### Enemy ability effect distribution

Across the 203 unique enemy ability definitions:
- direct_damage: 142;
- aoe_damage: 19;
- enemy_debuff: 25;
- self_buff: 13;
- heal: 4.

This is a compact combat threat taxonomy. The bot could use it to distinguish a wind-up for direct damage from a debuff, AoE, enemy buff or heal.

### Future value for combat observer

- Enemy skill telegraph is a strong early warning signal; it can be detected from battle log text/visual cues or inferred from enemy action state.
- skill_id can be mapped to skill name, effect_type, damage type, cooldown and telegraph data.
- Interrupting an enemy cast may be a tactical objective; the combat observer should recognize interrupted vs resolved.
- A healer or support enemy can be prioritized differently from a basic damage enemy, but that priority must be based on the resolved skill definition, not behavior_tags alone.

## 5. Hero skill catalog distribution

The 384 skill definitions are grouped by effect_type:
- direct_damage: 192;
- aoe_damage: 55;
- self_buff: 49;
- enemy_debuff: 39;
- passive: 24;
- heal: 12;
- summon: 10;
- summon_command: 3.

This supports a future build analyzer that understands skill function and effect semantics rather than only skill names. It also confirms that combat is not just damage rotation: a meaningful share of skills are buffs, debuffs, healing and summons.

## 6. Important data/code boundaries

- room_templates.json controls room geometry and prop placement; dungeon definitions control which room/enemy content can appear; RunController assembles the actual floor state.
- enemy abilities point to skill definitions; CombatSimulator controls timing, affordability, telegraphs and resolution.
- behavior_tags are present but no GDScript consumer was found.
- The DungeonFloorGenerator.pass_4_room_templates name is misleading in the recovered implementation; the active template selection is in MetaMapGenerator.
- A JSON record is a content possibility, not proof that the corresponding room/skill/enemy appears in every run.

## 7. Next checks

1. Build a full enemy → ability ID → skill definition map with effect details, cooldown, telegraph and damage type.
2. Trace BossEncounterRules rotations for all boss IDs and their phase transitions.
3. Compare behavior_tags to actual CombatSimulator behavior to identify metadata that is descriptive only.
4. Audit all 22 dungeon definitions against room generation and floor caps, including boss layer and special-room eligibility.
5. Trace blacksmith_workshop template into Atlas Tower UI/room creation.
6. Inspect room_templates layout parsing and prop_attrs for exact interaction coordinates and state changes.

## 8. Confidence and limitations

- Runtime template loading and selection callers are confirmed in ContentService, MetaMapGenerator and RunController.
- Counts and distributions are derived from the runtime content snapshot on main.
- Enemy ability ID matching is exact: all 203 unique references resolve to a skill definition.
- Behavior tags are not read by recovered GDScript; native/server usage remains unknown.
- No APK build, bot changes or phone tests were performed.
