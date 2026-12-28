# RECHECK_23 — Affix stat consumers: damage conversion, skill levels and stat projection

Дата: 2026-12-27  
Статус: **PARTIAL — high-impact affix families traced end-to-end; complete 82-key consumer inventory still pending.**

## 1. Runtime stat flow

1. Item affix definitions are filtered by item pools, item tier, allowed item type, restrictions, weight, rarity side caps and duplicate-group rules.
2. `_roll_affix_definition` stores concrete rolled values in `affix.stat_bonuses`; `ItemMath.affix_totals` aggregates those concrete values.
3. `ItemMath.totals` combines item base stats, implicit bonuses, affixes, quality and local modifiers, normalizes aliases, and merges global damage/resistance maps.
4. `RunController._equipped_bonuses` / `_resolve_hero_base_stats` derive the effective hero stats from equipped items, attributes, talents, class/subclass and progression.
5. CombatSimulator consumes the resulting stats for damage, mitigation, resource, crit, leech and status systems. Specialized keys (skill levels, minion stats, physical conversion) have additional dedicated consumers.

Source: `ItemMath.gd:381-407, 503-720`; `RunController.gd:13025-13250, 14989-15050, 17260-17295, 18840-18920`; `CombatSimulator.gd:4900-5105, 5288-5330`.

## 2. Canonical stat aliases

`ItemMath.STAT_KEY_ALIASES` maps:
- `mana_flat` → `max_mana`;
- `es_flat` → `energy_shield_flat`;
- `cast_speed_local` and `cast_speed_pct` → `skill_cooldown_recovery_pct`.

The item evaluator must compare canonicalized values, not raw JSON key strings. `hp_flat` is separately treated as `hp_bonus` for implicit/item stat handling.

## 3. Weapon outgoing physical conversion

**CONFIRMED:** 42 outgoing conversion affixes are seven destination types × six tiers (T3–T8). They are suffixes in `physical_conversion` and are admitted to melee/caster one-hand and two-hand weapon pools.

- `ItemMath.WEAPON_CONVERSION_CAP_PCT = 35`.
- It iterates `CombatSimulator.DAMAGE_TYPES`: physical, fire, frost, poison, holy, dark, magic, lightning; skips physical. Thus conversion processing order is fire → frost → poison → holy → dark → magic → lightning.
- Each `phys_to_<type>_pct` consumes remaining conversion capacity; total applied conversion cannot exceed 35%.
- Conversion applies to the weapon's local physical base damage range, subtracts from physical and adds to the destination damage range. `local_affixes` tracks these values so they are not double-counted as generic global bonuses.
- Multiple conversion affixes above the cap are clipped in the fixed type iteration order, not proportionally scaled. This is a deterministic implementation detail and a possible build-evaluator edge case.

Source: `ItemMath.gd:25-30, 695-740`; `CombatSimulator.gd:169-170`.

## 4. Defensive physical damage taken-as conversion

**CONFIRMED:** CombatSimulator has a separate incoming-damage conversion layer:
- Combined `phys_taken_as_*` share cap = 75%.
- All positive configured shares are proportionally scaled if their sum exceeds 75%.
- `phys_taken_as_elemental_pct` splits its share evenly across fire, frost, lightning, dark and holy (not poison).
- `phys_taken_as_magic_pct` converts directly to magic.
- Individual `phys_taken_as_fire/frost/lightning/holy_pct` keys are supported by runtime code, but the current affix overlay only supplies the elemental and magic families.
- Converted portions are mitigated using the destination type's resistance/penetration; remaining physical damage stays physical.

Source: `CombatSimulator.gd:280-295, 4950-5025, 5288-5330`.

## 5. Skill-level affixes

- 11 spell-level stats: fire, frost, lightning, dark, poison, holy spell levels plus attack, guard, recovery, empowerment and curse skill levels.
- `RunController.equipment_skill_level_delta` only grants a bonus if the skill is already learned, its class matches the hero (when specified), and its subclass is active/committed. The equipment bonus is clamped to 0..1; it is not an unlimited level increase.
- Family skill-level keys are selected by skill metadata `equipment_level_scaling.family`; spell families use `_spell_levels`, the five named non-spell families use `_skill_levels`.
- Ultimate skills are excluded from equipment skill-level bonus.
- `minion_skill_levels` is separate: it is clamped to 0..1 and contributes to summon rank/power via `_minion_level_bonus` when summons are enabled.

Source: `RunController.gd:14989-15050, 9219-9320`; `ItemMath.gd:40-85`.

## 6. Minion stats

Four equipment keys are explicitly gathered when `SUMMONS_ENABLED` is true: `minion_damage_pct`, `minion_life_pct`, `minion_attack_speed_pct`, `minion_skill_levels`. They feed `_summon_leash_base` and `_build_ally_record`, not the ordinary hero attack formula. Do not rank minion affixes by generic hero DPS alone.

## 7. Other stat families and current confidence

- Attributes/derived defenses: STR/DEX/INT, HP, armor, evasion, ES, block, accuracy, resistances, resource maxima/regeneration.
- Damage output: physical/magic and typed damage ranges, typed damage %, crit chance/multiplier, attack/cast speed, projectile/AoE/DoT, penetration.
- Sustain: life/mana/ES leech, mana on hit, stamina on evade, regen.
- Combat effects: skill cooldown recovery and status-related values are handled in RunController/CombatSimulator and dedicated mechanics scripts.

This pass confirms the key consumer classes and high-risk conversion/skill-level rules; it does not yet claim every one of the 82 stat keys has been mapped to every downstream effect. Literal grep misses dynamically generated keys such as `phys_to_<type>_pct`; code-level loops must be inspected before marking a key unconsumed.

## 8. Build evaluator and bot implications

1. Keep item-local weapon modifiers separate from global hero bonuses.
2. Apply outgoing physical conversion cap/order before comparing weapon damage types.
3. Apply incoming taken-as cap and destination resistances when estimating survivability.
4. Check skill learned/class/subclass eligibility before crediting skill-level affixes.
5. Treat minion affixes as a separate retinue damage/survival model.
6. Track actual rolled `stat_bonuses`; the separate `roll` field is not an additional multiplier in ItemMath.

## 9. Next step

Continue with unique item mechanics: 53 unique definitions, 52 enabled, their tuning keys, `ItemView.unique_effect`, `CombatSimulator.unique_has/value`, RunController/CombatSimulator per-ID consumers, online/offline restrictions, unique seals/extra skills/cooldown bindings and persistent `unique_runtime`. Then finish all 82 stat keys with consumer references and audit craft/reforge/quality.
