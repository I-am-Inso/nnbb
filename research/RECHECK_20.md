# RECHECK_20 — Summons, retinue, commands, talent/affix integration

Дата: 2026-12-27  
Статус: **CONFIRMED — content, runtime assembly, combat tick, command effects and UI observability**; PARTIAL — every passive synergy and all item affix consumers still need cross-system audit.

## 1. Scope and key correction

The snapshot contains 15 `summon_system=true` skills (10 summon, 3 command, 2 passive), 11 summon definitions, 15 summon talent nodes and 49 summon affixes. A major correction to the earlier “744-node tree” shorthand: 744 is the base JSON global tree. When `SUMMONS_ENABLED` is true (default), ContentService appends 15 summon nodes, so the runtime tree contains **759 nodes**. There are no duplicate IDs. ContentService also appends summon affixes and merges their IDs into existing affix pools.

## 2. ContentService startup merge

- `ContentService._load_snapshot` calls `_merge_summon_content()` only when FeatureFlags.summons_enabled() is true.
- `_merge_summon_content` appends 49 summon affixes to `affixes.affixes`, appends the provided pool IDs to matching existing pools, appends 15 summon nodes to `global_talent_tree`, and adds reciprocal adjacency to base-tree anchor nodes.
- `FeatureFlags.summons_enabled()` reads environment variable `SUMMONS_ENABLED`, default true.
- When disabled, `ContentService.list_skills()` filters summon_system records; RunController hides summon actions; load-time rederive clears allies. This is a true runtime feature gate, not a cosmetic UI switch.

Source: `ContentService.gd:100-151, 330-355, 937-944`; `feature_flags.gd:11-15, 40-42, 55-64`.

## 3. Retinue allocation and lifecycle

- Global retinue capacity is 2 places (`economy.summons.retinue_places`); the plan is built from the equipped skill loadout (up to 3 slots plus valid unique extra skill).
- First pass allocates one place per eligible place-taking skill in loadout order; second pass distributes additional places to skills with count_by_rank. Therefore slot allocation is order-dependent and some equipped summon skills can be inactive due to no place.
- Permanent non-spirit summons spawn when encounter opens. Temporary summons are triggered by a delayed opener (default 3 seconds). Captured spirits are restored from same-dungeon carry state.
- Summon records are rebuilt from current hero stats and progression after save/load; retained allies preserve HP ratio while derived stats are refreshed. Disabled summon feature clears ally state.
- UI shows per-skill place pips and current standing count; “No place” and unavailable commands disable the corresponding skill button.

Source: `RunController.gd:8896-8920, 9207-9238, 9241-9320, 9340-9448, 9457-9659, 9893-9935`; `CombatUIController.gd:11370-11460`.

## 4. Summon runtime stats are derived from hero build

`_summon_leash_base` snapshots hero flat damage by type, typed damage bonuses, all_damage_pct, crit, HP, ES, armor and resistances. `_build_ally_record` then derives:
- min/max summon damage from hero flat damage × summon damage_pct;
- typed damage and all-damage bonuses, with leash_tag_factor 0.5;
- minion_damage_pct, covenant bonuses, rank scaling and 2-place multipliers;
- summon max HP from a percentage of hero HP+ES, with minion_life_pct/covenant;
- attack rate from minion_attack_speed_pct;
- defenses/resistances from hero stats, default defence factor 0.5;
- Necromantic Aegis: defense factor 1.0 and +30% summon life.

Consequently a build analyzer needs the complete item/talent/skill graph; summon base rows alone are insufficient. `get_summon_stat_preview` returns derived ally records and attacks_per_second; `_retinue_pi_dps` estimates damage, splash, crit and temporary uptime but does not represent every support utility (auras, marks, slows, retreat and lifelink).

Source: `RunController.gd:9340-9448, 9851-9891`.

## 5. CombatSimulator behavior and boss interaction

- Allies have their own UID, HP, meter/pulse timer, expiry, retreat, source skill and combat log.
- Allies attack independently; can splash, chain or random-target; on-hit and DoT are applied by the simulator; retinue damage is tracked by source skill; lifelink can restore hero HP/ES.
- Targetable allies can intercept enemy basic hits. Global cap is 60% of the hero-target weighting; non-targetable allies cannot intercept. Enemy AoE can also affect allies through a separate path.
- Aura damage reduction has a 30% cap.
- **Critical boss exception:** `CombatSimulator._roll_enemy_ally_target` returns -1 during BossEncounterRules stage `pressure`; allies do not intercept enemy basic hits during that stage.
- Wolf/Boar have retreat-on-defeat behavior and return after 8 seconds with 50% HP; other allies are removed on death/expiry.

Source: `CombatSimulator.gd:3090-3148, 3167-3339, 3426-3790`.

## 6. Commands and their actual effects

| Command | Skill | Runtime effect |
|---|---|---|
| sacrifice | Bone Burst | Consumes a body; dark 200% primary + 50% splash; resets the originating summon cooldown. |
| consume | Consume Spirit | Consumes spirit; restores 20% spirit max HP as ES first or HP; adds +15% all damage for 6s. |
| dance | War Drum | 4s; totem pulse frequency ×2 and aura strength ×2; pulse damage multiplier remains ×1 in current data. |
| beast_command | Grey Wolf | 150% hit + 30% bleed for 4s. |
| beast_command | Hunting Hawk | Strong +20 percentage-point crit mark for 6s. |
| beast_command | Old Boar | 80% hit against all living enemies; enemy meter push 30%, boss 10%. |

Source: `CombatSimulator.gd:3250-3360`; rules and auto-cast checks: `RunController.gd:9663-9845`.

## 7. Captive Spirit and Bone Debt

- Bone Debt passive ranks scale body summon damage/life; rank 5 adds 2% lifelink. `_retinue_covenant` applies these values to body allies.
- Captive Spirit captures normal/elite enemies killed by hero or retinue, excludes bosses/summons/boss objectives, and carries survivors between battles only within the same dungeon. Rank 4 allows two spirits.
- Captured spirit records inherit the killed enemy definition's attack damage type if summon row damage_type is `inherit`.

Source: `EquippedPassiveSkills.gd:7-22`; `RunController.gd:9321-9338, 9480-9580, 9630-9645`.

## 8. Equipment, talents and itemization

- 49 summon affixes: 16 minion damage, 16 minion life, 16 minion attack speed, 1 minion skill level. They are merged into 9 existing item pools, including amulet, caster/melee/spellblade weapon pools, 2H pools, slot orb and tome.
- The 15 summon nodes are three clusters (tempo, ward, damage) plus Necromantic Aegis and its +10 Intelligence connector. Their passive effects are consumed by normal global talent tree stat projection.
- `_MINION_EQUIPMENT_KEYS` includes minion_damage_pct, minion_life_pct, minion_attack_speed_pct, minion_skill_levels. Minion skill level bonus is clamped to 0..1.
- UI skill panel previews summon damage/life/count and displays 2-place damage penalty. This is useful evidence for a future build comparison and item-value module.

## 9. New bot/observer opportunities beyond dungeon clearing

1. Retinue state observer: allocated places, standing allies, HP, expiry, retreat, current source skill and command availability.
2. Summon build planner: combine hero damage breakdown, minion affixes, global talent nodes, Bone Debt, minion skill level and retinue capacity.
3. Combat coach: detect when allies cannot intercept during boss pressure, monitor aura cap and companion retreat/return.
4. Capture/collection tracker: identify eligible non-boss/non-summon kills and same-dungeon carried spirit state.
5. UI state recognizer: retinue pips, no-place disabled state, ally logs and command-specific cooldown reset.
6. Item evaluator: summon affixes participate in ordinary affix pools; their value is build-dependent and cannot be scored independently from equipped summon skills.

## 10. Confidence and next step

- **CONFIRMED:** 15 skills/11 summon rows/15 talent nodes/49 affixes; runtime merge; retinue allocation; combat tick; commands; stat inheritance; UI pips; save rederive; boss pressure intercept exception.
- **PARTIAL:** all passive/unique interactions and exact retinue contribution to Power Index need a separate audit.
- **UNVERIFIED:** visual accuracy of ally/pip recognition on device and any native/server override.

Next: audit 744 base + 15 appended talent nodes as a combined 759-node runtime graph (prerequisites, unlock/refund paths, effect consumers), then 705 items + 5,389 affixes with particular attention to summon affixes now known to be merged into ordinary pools. No APK build, bot changes or phone tests.
