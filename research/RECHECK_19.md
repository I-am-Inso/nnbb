# RECHECK_19 — Skill catalog, enemy threat links and boss encounter mechanics

Дата: 2026-12-27  
Статус: **PARTIAL → DATA MAP CONFIRMED / EXECUTION PATH CONFIRMED / FULL BOSS MATRIX PARTIAL**.  
Область: `assets/ci/content_snapshot.json`, `ContentService.gd`, `CombatSimulator.gd`, `BossEncounterRules.gd`, `RunController.gd`, `feature_flags.gd`, `DungeonAchievementRules.gd`.

## 1. Skill catalog — full data inventory

The runtime snapshot contains exactly 384 skill definitions. Counts by effect: direct_damage: 192, aoe_damage: 55, self_buff: 49, enemy_debuff: 39, passive: 24, heal: 12, summon: 10, summon_command: 3. Active/passive: active: 360, passive: 24. Target modes: single: 236, self: 91, aoe: 57. Damage types: physical: 96, none: 75, dark: 71, poison: 37, magic: 31, holy: 29, lightning: 21, frost: 14, fire: 10.

**CONFIRMED — content lookup:** `ContentService.get_skill(id)` resolves through the indexed skill catalog. `list_skills()` returns the catalog but filters records with `summon_system=true` if `FeatureFlags.summons_enabled()` is false. In `config/feature_flags.gd`, that flag defaults to true, but environment/config override remains possible. Therefore “384 in snapshot” and “visible to a given runtime UI” are not always identical.

### Schema coverage

- All 384 have: `id`, `name`, `description`, `effect_type`, `damage_type`, `params`, `tags`, `target_mode`, `targeting`, `type`.
- 360 active records have `cooldown_ticks` and `resource_cost`; 24 passive records do not.
- 181 have `max_level`; 161 have `rank_unlocks`; 149 `applies_dot`; 39 `applies_control`; 67 `telegraph_ticks` + `telegraph_clock`; 52 `initial_cooldown_ticks`; 20 `is_ultimate`; 15 `summon_system`.
- Control payloads: stun 20, silence 19.
- DoT payload types: none: 235, corruption: 44, poison: 40, bleed: 30, consecration: 21, ignite: 7, frostbite: 7.
- Resource types: mana: 175, rage: 106, stamina: 79, none: 24.

The complete per-skill index is in [SKILL_CATALOG_384.md](SKILL_CATALOG_384.md). All records retain their IDs so the table can be joined back to source JSON.

## 2. Enemy ability references — exact join

**CONFIRMED:** 159 enemy definitions contain 203 ability references; they resolve to 203 unique skill IDs, with 0 unresolved IDs. This validates the previous RECHECK_16 count.

Linked enemy-skill effect distribution: direct_damage=142, enemy_debuff=25, self_buff=13, aoe_damage=19, heal=4. Of these, 67 have authored telegraph fields and 136 do not. This is important: do not assume every enemy action has a wind-up warning.

The per-enemy joined sheet is in [ENEMY_THREAT_SHEET_159.md](ENEMY_THREAT_SHEET_159.md). It maps enemy ID → ability ID/name → effect/damage/target → cooldown/resource/telegraph/DoT/control.

## 3. Enemy action execution — source-confirmed chain

- `ContentService.get_skill` / enemy skill resolver retrieves the definition by ID.
- `CombatSimulator._attempt_auto_enemy_skill_casts` checks enemy alive, stun/freeze, pending action/impact, abilities present and silence; then selects a skill.
- Normal enemies use the ready-skill picker (first affordable/off-cooldown skill in ability order); boss-tagged enemies without a BossEncounterRules owner may use the random picker.
- BossEncounterRules owners use `next_skill` and a deterministic rotation index.
- On cast selection the simulator sets cooldown and spends matching resource; authored/default telegraph ticks are applied. BossEncounterRules can extend the warning to at least profile warning_seconds.
- Pending actions are resolved by the telegraph advancement path; `_resolve_enemy_skill` and `_resolve_enemy_skill_result` execute contact/effects and call `BossEncounterRules.skill_resolved`.
- Stun, freeze and silence can prevent selection or resolution. Boss follow-up actions are a separate scheduled path.

Key locations: `CombatSimulator.gd:5421-5510`, `:5881-5960`; `BossEncounterRules.gd:50-66, 68-98, 151-278`.

## 4. Boss encounter layer — distinct from generic boss phase ladder

There are **22 dungeon boss profiles** in the snapshot. Their mechanic-specific controller is `BossEncounterRules.gd`. Initialization stores boss slot, mechanic, stage, pressure, rotation index, timers, objective slots, heal/shell budgets, anchor charges, and follow-up state.

Common profile defaults across these 22: pressure_max 100, protection 0.35, vulnerability 0.25, setup 8 seconds, warning 1.5 seconds, recovery 3 seconds. A boss ability list with three entries is interpreted by role: role 0 = opening/attack, role 1 = setup/buff, role 2 = release/finisher; role progression advances only after a resolved action. One-skill bosses exist, so the role model must not be blindly assumed for all boss-tagged enemies.

### Dungeon boss profiles

| Boss | Mechanic key | Objective | Timers (setup/warning/recovery) | Protection/vulnerability | Rotation skills |
|---|---|---|---|---|---|
| Rat King (`rat_king_boss`) | `rat_king_boss` | 2 × rat | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Knotted Tail Strike<br>2. Warren Roar<br>3. Twelve-Fanged Feast |
| Gauntlet Matriarch (`gauntlet_matriarch`) | `gauntlet_matriarch` | 1 × web | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Chitin Slash<br>2. Matriarch's Snare<br>3. Venom Flood |
| Slime Sovereign (`slime_sovereign`) | `slime_sovereign` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Corrosive Lash<br>2. Absorbed Memory<br>3. Memory Pulse |
| Bone Sovereign (`bone_sovereign`) | `bone_sovereign` | 2 × guard | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Levy Strike<br>2. Throne Edict<br>3. Throne Collapse |
| Drowned Warden (`drowned_warden`) | `drowned_warden` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Cold Passage<br>2. Hall Binding<br>3. Flood Surge |
| Bone Warden (`bone_warden`) | `bone_warden` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Sentinel's Blow<br>2. Vigil Stance<br>3. Empty Vault Slam |
| Frostbound Tyrant (`frostbound_tyrant`) | `frostbound_tyrant` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Tyrant's Lash<br>2. Ice Made Lesson<br>3. Ice Prison |
| Hall Sentinel (`hall_sentinel`) | `hall_sentinel` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Oath Strike<br>2. Oathbound Stance<br>3. Guardian Crash |
| Forsaken Revenant (`forsaken_revenant`) | `forsaken_revenant` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Cursed Strike<br>2. Oath Made Curse<br>3. Broken Litany |
| Plague Hierophant (`plague_hierophant`) | `plague_hierophant` | 1 × congregant | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Contagion Word<br>2. Plague Mark<br>3. Rotting Hymn |
| Plague Sovereign (`plague_sovereign`) | `plague_sovereign` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Dark Bolt<br>2. Withering Edict<br>3. Plague Curse |
| Pestilent Abomination (`pestilent_abomination`) | `pestilent_abomination` | 1 × boil | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Miasma Strike<br>2. Plague Fortification<br>3. Plague Burst |
| Forge Colossus (`forge_colossus`) | `forge_colossus` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Overload Strike<br>2. Heat Frenzy<br>3. Molten Eruption |
| Void Colossus (`void_colossus`) | `void_colossus` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Void Strike<br>2. Void Fortification<br>3. Void Collapse |
| Shadow Titan (`shadow_titan`) | `shadow_titan` | 1 × echo | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Shadow Strike<br>2. Eclipse Mantle<br>3. Shadow Fall |
| Corrupted Seraph (`corrupted_seraph`) | `corrupted_seraph` | 1 × singer | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Broken Hymn Bolt<br>2. Radiant Corruption<br>3. Inverted Blessing |
| Spectral Colossus (`spectral_colossus`) | `spectral_colossus` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Spectral Touch<br>2. Spectral Incorporeality<br>3. Soul Rake |
| Dread Colossus (`dread_colossus`) | `dread_colossus` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Deliberate Slam<br>2. Immovable Stance<br>3. Abyssal Crush |
| Abyssal Emperor (`abyssal_emperor`) | `abyssal_emperor` | 0 × — | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Emperor's Dark Strike<br>2. Sovereign's Hunger<br>3. Abyssal Decree |
| Cosmic Lich (`cosmic_lich`) | `cosmic_lich` | 1 × anchor | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Cosmic Dark Bolt<br>2. Deathless Restoration<br>3. Cosmic Curse |
| Prime Homunculus (`wreckage_prime_homunculus`) | `wreckage_prime_homunculus` | 1 × apparatus | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Reagent Spike<br>2. Lab Override<br>3. Vat Rupture |
| Arc Sovereign (`arc_sovereign`) | `arc_sovereign` | 1 × conductor | 8s / 1.5s / 3s | 0.35 / 0.25 | 1. Archivist's Arc<br>2. Storm Charge<br>3. Full Discharge |

### Mechanic-specific behavior confirmed in GDScript

- **Objective mechanics:** objectives are spawned into enemy slots (up to two) with low HP based on boss max HP. Destroying an objective clears its slot and associated effects/marks, decreases pressure, and can open recovery. This is not just an extra enemy wave: it is part of the boss's damage/protection rules.
- **Rat King:** creates two rat objectives; the release can heal based on surviving objectives. Evidence tracks denying the first feast and defeating the boss with objective conditions.
- **Gauntlet Matriarch:** web objective; destroying it clears setup effects.
- **Bone Sovereign:** guard objectives; breaking one flips protection state and contributes to recovery.
- **Slime Sovereign:** phase behavior includes shell restoration/spending; boss damage reduction depends on whether energy shield remains.
- **Drowned Warden / Frostbound Tyrant / Plague Sovereign / Pestilent Abomination:** opening role and pressure mechanics interact; Frostbound Tyrant can freeze the hero when pressure is high and the hero did not brace.
- **Hall Sentinel / Void Colossus / Forge Colossus:** incoming boss damage can reduce pressure; Hall Sentinel can be stunned when pressure breaks.
- **Bone Warden:** stores damage during pressure and increases release multiplier based on stored damage, capped by profile ratio.
- **Forsaken Revenant:** pressure rises with hero offensive casts (up to four) during the pressure stage.
- **Plague Sovereign:** pressure reduces recovery effectiveness, but not below profile recovery_floor (0.6 in this profile).
- **Pestilent Abomination:** destroying the boil objective can accumulate controlled-release damage; release is pressure-dependent.
- **Corrupted Seraph:** alternates holy/dark damage type by cycle; singer objective affects the release/healing interaction.
- **Shadow Titan:** creates echo objective; release can schedule a delayed follow-up. Destroying the relevant echo before due time cancels the follow-up and opens recovery.
- **Dread Colossus:** release is also a delayed follow-up; its damage multiplier is reduced, but the follow-up still needs to be tracked as a pending action.
- **Cosmic Lich:** anchor objective/charges gate healing and objective respawns; objective spawning stops in boss phase 3 or when charges are exhausted.
- **Prime Homunculus:** apparatus objective; setup effects can be cleared by destroying it; special bounded healing/attack multiplier behavior.
- **Arc Sovereign / Plague Hierophant:** objective count scales release multiplier; their adds should be treated as mechanics, not generic minions.
- **Abyssal Emperor:** bounded hunger healing is tied to damage events; direct boss heal skill is suppressed in its profile path.

Source: `BossEncounterRules.gd:10-31, 50-66, 68-98, 100-149, 151-278, 280-425, 432-570`; exact achievement evidence in `DungeonAchievementRules.gd`.

## 5. Generic boss phase ladder — a second independent system

**CONFIRMED:** `CombatSimulator._check_boss_phase_ladder` is separate from the BossEncounterRules stage cycle. It applies to any combatant with `is_boss=true`:
- Phase 2 trigger defaults to 50% HP, overridable by `phase_script.trigger_hp_pct`.
- Phase 3 triggers at 25% HP.
- Phase stat multipliers: phase 2 attack ×1.2, speed ×1.08, armor ×1.05; phase 3 attack ×1.3, speed ×1.12, armor ×1.08 (multiplicative from current values as phases enter).
- Phase ability is selected from `special_mechanic` or `phase_script.phase2_ability`: shield, summon, berserk/enrage family, or encounter marker.
- Shield phase absorbs three direct non-DoT/non-ally hits; summon phase adds a servant with 15% boss max HP and 50% boss attack/armor.
- Phase change emits `boss_phase_changed` with phase and ability, consumed by CombatUIController for banner/cinematic presentation.
- BossEncounterRules owners resolve phase ability as `encounter`; their bespoke pressure/objective cycle remains separate. Void Colossus and Cosmic Lich additionally inspect `boss_phase` for their own mechanics.

Source: `CombatSimulator.gd:274-278, 2910-3050`; presentation: `CombatUIController.gd:2135, 10704-11031`.

## 6. Important correction / implications

1. Do not model all boss behavior as one simple HP-threshold phase switch. The game has at least two interacting state machines: generic boss phase ladder (HP thresholds/stat buffs/adds/shields) and BossEncounterRules stage cycle (setup → pressure → recovery, objectives, follow-ups, healing budgets).
2. A UI phase banner is a presentation event; the underlying encounter state is more detailed and has its own timers and objective slots.
3. A boss can have no telegraph in the base skill data but still receive a profile warning override.
4. Boss telegraphs and follow-ups must be tracked separately from normal enemy telegraphs; pending action, due step, boss_followup and objective generation matter.
5. Achievements are tightly coupled to boss action timing and player actions (brace, consumable, active cast, objective break, recovery). The same encounter log could support a future “fight coach” / achievement assistant without changing gameplay.

## 7. Confidence and next checks

- **CONFIRMED:** full 384 skill snapshot index; all 203 enemy ability links resolve; enemy skill execution chain; 22 boss profiles; BossEncounterRules cycle; generic phase ladder constants and thresholds.
- **PARTIAL:** per-boss mechanics summarized from source switch branches; complete human-readable per-boss damage/pressure table and all exact boss phase scripts still need a separate exhaustive pass.
- **DATA ONLY:** tags/descriptions/rank unlocks are not runtime proof without a corresponding consumer.
- **UNVERIFIED:** visual cues for individual telegraphs and objectives, exact timing as displayed on device, and runtime overrides from native/server components.

Next: map all 744 skill-tree nodes and cross-reference active skills/rank_unlocks/auto-cast rules; then trace all 15 summon-system skills and summon definitions through combat state and UI. After that continue 705 items + 5,389 affixes.

No APK build, Android-bot modification or phone experiment was performed.
