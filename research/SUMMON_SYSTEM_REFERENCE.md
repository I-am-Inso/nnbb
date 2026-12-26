# Summon system reference — 15 skills, 11 summons, 49 affixes

Дата: 2026-12-27  
Источники: `assets/ci/content_snapshot.json`; `scenes/ContentService.gd`; `scenes/RunController.gd`; `scenes/CombatSimulator.gd`; `scripts/combat/EquippedPassiveSkills.gd`; `scenes/CombatUIController.gd`.

## Skill records

В 15 `summon_system=true` records входят 10 summon skills, 3 summon commands и 2 equipped passives.

| Skill ID | Name | Effect | Subclass | Summon ID | Command | Auto rule | CD ticks | Cost |
|---|---|---|---|---|---|---|---:|---|
| `skill_necromancer_bone_servant` | Bone Servant | summon | necromancer | summon_bone_servant | — | missing_or_weak | 12 | 12 mana |
| `skill_necromancer_rotting_guard` | Rotting Guard | summon | necromancer | summon_rotting_guard | — | missing_or_weak | 16 | 15 mana |
| `skill_passive_necromancer_bone_covenant` | Bone Debt | passive | necromancer | — | — | — | — | — |
| `skill_necromancer_bone_sacrifice` | Bone Burst | summon_command | necromancer | — | sacrifice | below_30 | 16 | 10 mana |
| `skill_passive_occultist_soul_capture` | Captive Spirit | passive | occultist | summon_captured_spirit | — | — | — | — |
| `skill_occultist_soul_consume` | Consume Spirit | summon_command | occultist | — | consume | spirit_below_35 | 20 | 15 mana |
| `skill_chieftain_ancestor_totem` | Ancestor Totem | summon | chieftain | summon_ancestor_totem | — | ready | 8 | 12 mana |
| `skill_chieftain_guardian_totem` | Hearth Totem | summon | chieftain | summon_guardian_totem | — | ready | 4 | 12 mana |
| `skill_chieftain_ancestor_dance` | War Drum | summon_command | chieftain | — | dance | totem_alive_4s | 10 | 12 mana |
| `skill_pathfinder_wolf_companion` | Grey Wolf | summon | pathfinder | summon_wolf | beast_command | ready | 12 | 10 stamina |
| `skill_pathfinder_hawk_companion` | Hunting Hawk | summon | pathfinder | summon_hawk | beast_command | hawk_no_strong_mark | 16 | 10 stamina |
| `skill_pathfinder_boar_companion` | Old Boar | summon | pathfinder | summon_boar | beast_command | boar_rule | 20 | 12 stamina |
| `skill_pyromancer_fire_elemental` | Fire Elemental | summon | pyromancer | summon_fire_elemental | — | ready | 12 | 28 mana |
| `skill_cryomancer_ice_elemental` | Ice Elemental | summon | cryomancer | summon_ice_elemental | — | ready | 32 | 28 mana |
| `skill_stormcaller_ball_lightning` | Ball Lightning | summon | stormcaller | summon_ball_lightning | — | ready | 30 | 28 mana |

## Summon definitions

| Summon ID | Kind/role | Lifetime | Damage | Life | Damage type | Targetable | On-hit | Aura |
|---|---|---|---|---|---|---|---|---|
| `summon_bone_servant` | body/fighter | permanent | 64% (+6/rank) | 20% (+2/rank) | physical | yes | — | — |
| `summon_rotting_guard` | body/guard | permanent | 36% (+8/rank) | 45% (+4.5/rank) | physical | yes | {"debuff":"enemy_attack_speed_pct","duration_s":3,"value":-10} | — |
| `summon_captured_spirit` | spirit/fighter | temporary | 80% (+10/rank) | 25% (+5/rank) | inherit | yes | — | — |
| `summon_ancestor_totem` | totem/fighter | temporary (10s) | 72% (+7.5/rank) | 0% (+0/rank) | fire | no | — | — |
| `summon_guardian_totem` | totem/support | temporary (8s) | 0% (+0/rank) | 0% (+0/rank) | none | no | — | {"enemy_attack_speed_pct":-10,"hero_damage_taken_pct":-10} |
| `summon_wolf` | companion/fighter | permanent | 44% (+6/rank) | 50% (+5/rank) | physical | yes | — | — |
| `summon_hawk` | companion/support | permanent | 18% (+2/rank) | 0% (+0/rank) | physical | no | {"debuff":"crit_mark_pp","duration_s":4,"every_n_hits":2,"value":10} | — |
| `summon_boar` | companion/guard | permanent | 31% (+5.5/rank) | 100% (+7.5/rank) | physical | yes | — | — |
| `summon_fire_elemental` | elemental/fighter | temporary (8s) | 75% (+7.5/rank) | 25% (+2.5/rank) | fire | yes | — | — |
| `summon_ice_elemental` | elemental/guard | temporary (12s) | 25% (+2.5/rank) | 45% (+4.5/rank) | frost | yes | {"debuff":"enemy_attack_speed_pct","duration_s":3,"value":-15} | — |
| `summon_ball_lightning` | elemental/support | temporary (10s) | 30% (+3/rank) | 0% (+0/rank) | lightning | no | — | — |

Дополнительно: `summon_fire_elemental` накладывает ignite (30% на 4s); `summon_ancestor_totem` имеет splash 30% и pulse 1.5s; `summon_ball_lightning` chain=1, random_target=true, pulse 1s; `summon_guardian_totem` aura содержит -10% enemy attack speed и -10% hero damage taken; `summon_wolf` и `summon_boar` уходят в retreat на 8s при потере HP и возвращаются с 50% жизни.

## Retinue economy and startup

- `economy.summons.retinue_places=2` — общий лимит мест, не два места на каждый навык.
- Allocation in `RunController._retinue_plan`: first pass gives one place to each eligible summon/passive in equipped skill loadout order; second pass distributes extra places up to `count_by_rank`. With more place-taking skills than slots, later skills can receive zero.
- Default `temporary_opener_s=3`: permanent non-spirit summons are spawned at encounter start; temporary summons are started by delayed opener after 3s. Carried spirit is restored separately.
- `_retinue_cast_places` handles body summons and count-by-rank; two places can increase number of bodies. Bone Servant rank 3+ can request 2 bodies; with two places each body damage is scaled by `damage_multiplier_two_places=0.58`.
- UI shows place pips below summon skills and disables skills with no place or unavailable command. It distinguishes allocated places from currently standing allies.
- The `SUMMONS_ENABLED` environment variable overrides the feature flag; default is true. When false, ContentService does not merge summon content, list_skills filters summon_system skills, summon actions are hidden and saved combat allies are cleared on load.

## Auto-cast rules

Defaults from `economy.summons.auto_cast` / RunController:
- `ready`: cast when generic blockers/cooldown/resource checks allow.
- `missing_or_weak=0.60`: summon if missing a place or an ally falls below 60% HP; sacrifice-aware exception avoids replacing a body that should be sacrificed below 30%.
- `below_30=0.30`: Bone Burst/sacrifice command when a body falls below 30%.
- `spirit_below_35=0.35`: Consume Spirit when a spirit falls below 35%.
- `totem_alive_4s=4`: War Drum when a totem is present with at least four seconds remaining.
- `boar_rule=0.50`: Old Boar command when at least two enemies live or hero HP is below 50%.
- `hawk_no_strong_mark`: requires positive hero crit chance and absence of strong crit mark on current target.

## Commands

- `sacrifice` / Bone Burst: removes one body; deals dark damage at 200% to primary target and 50% splash to other living enemies; resets the source summon cooldown.
- `consume` / Consume Spirit: consumes a spirit; restores 20% of spirit max HP as ES first if hero has ES, otherwise HP; grants +15% all damage for 6s.
- `dance` / War Drum: for 4s doubles totem pulse frequency and doubles aura strength; pulse damage multiplier remains 1.0 in the catalog.
- `beast_command` / companion command: wolf deals 150% and applies 30% bleed for 4s; hawk applies +20 percentage-point crit mark for 6s; boar attacks all enemies for 80% and pushes enemy meter by 30% (bosses 10%).

## Stat inheritance and damage

`RunController._summon_leash_base` captures hero damage breakdown by type, all damage, crit, max HP, max ES, armor, resistances and minion stats. `_build_ally_record` derives ally attack damage from hero flat damage and summon damage percentage; matching hero damage-type modifiers contribute through `leash_tag_factor=0.5`. Minion damage/life/attack-speed affixes and talents are added. Summon life is a percentage of hero max HP + max ES. Default defense factor is 0.5; Necromantic Aegis uses 1.0 defense factor and +30% more summon life. Retinue attack speed scales attack rate and totem pulse interval.

This means summon output depends on the hero's gear and typed damage breakdown, not only on the summon definition. The build evaluator must join item affixes, skill rank, minion level, passive covenant and keystone.

## Combat runtime behavior

- CombatSimulator owns allies as separate combat records with uid, HP, attack meter/pulse timer, expiry, retreat and source skill.
- Allies attack on their own speed meter or pulse schedule; can use splash/chain/random targeting; apply on-hit debuffs and DoT; lifelink can restore hero HP/ES.
- Enemy basic hits can be intercepted by targetable allies using relative weights. Interception is capped by `intercept_cap_ratio=0.6`; non-targetable allies (e.g. Hawk, totems, Ball Lightning) do not intercept.
- **Important boss exception:** `_roll_enemy_ally_target` returns no ally target during BossEncounterRules stage `pressure`. Do not assume summons protect the hero during that boss stage.
- Ally AoE exposure and aura damage reduction are separate mechanics; aura damage reduction is capped at 30% by rules.
- Companion retreat behavior is distinct from death: Wolf/Boar can disappear for 8s and return at 50% HP.
- At combat end, spirit capture is settled; run load reconstructs ally records from current progression and preserves HP ratio where possible.

## Summon talent nodes — runtime tree expansion

The JSON has 744 base global talent nodes plus 15 summon talent nodes, with no duplicate IDs. If summons are enabled, `ContentService._merge_summon_content` appends all 15 into `global_talent_tree` and patches reverse adjacency on base-tree anchor nodes. Thus runtime tree size is **759**, not 744, under the default enabled feature flag. The 15 nodes include three clusters (tempo, ward, damage) plus the Necromantic Aegis keystone and its adjacent +10 Intelligence node.

| Node ID | Name | Kind | Lane | Effects | Adjacency |
|---|---|---|---|---|---|
| `proposal_tempo_r0` | Retinue Haste | minor | cluster_summons_tempo | {"minion_attack_speed_pct":2} | hw_mid_sw_s_1, proposal_tempo_r1 |
| `proposal_tempo_r1` | Retinue Drill | minor | cluster_summons_tempo | {"minion_damage_pct":3} | proposal_tempo_r0, proposal_tempo_n0, proposal_tempo_n1 |
| `proposal_tempo_n0` | Swift Pursuit | notable | cluster_summons_tempo | {"minion_attack_speed_pct":4} | proposal_tempo_r1 |
| `proposal_tempo_n1` | Coordinated Strike | notable | cluster_summons_tempo | {"minion_attack_speed_pct":2,"minion_damage_pct":3} | proposal_tempo_r1 |
| `proposal_ward_r0` | Retinue Formation | minor | cluster_summons_ward | {"minion_damage_pct":3} | hw_cardinal_east_0, proposal_ward_r1, proposal_ward_r2 |
| `proposal_ward_r1` | Retinue Bulwark | minor | cluster_summons_ward | {"minion_life_pct":8} | proposal_ward_r0, proposal_ward_n0 |
| `proposal_ward_r2` | Watch Strike | minor | cluster_summons_ward | {"minion_damage_pct":3} | proposal_ward_r0, proposal_ward_n1 |
| `proposal_ward_n0` | Unbroken Host | notable | cluster_summons_ward | {"minion_life_pct":16} | proposal_ward_r1 |
| `proposal_ward_n1` | Countercharge | notable | cluster_summons_ward | {"minion_damage_pct":4,"minion_life_pct":8} | proposal_ward_r2 |
| `proposal_damage_r0` | Retinue Strength | minor | cluster_summons_damage | {"minion_damage_pct":4} | hw_mid_se_s_1, proposal_damage_r1 |
| `proposal_damage_r1` | Retinue Focus | minor | cluster_summons_damage | {"minion_damage_pct":4} | proposal_damage_r0, proposal_damage_n0, proposal_damage_n1 |
| `proposal_damage_n0` | Legion's Hunger | notable | cluster_summons_damage | {"minion_damage_pct":9} | proposal_damage_r1 |
| `proposal_damage_n1` | Retinue Onslaught | notable | cluster_summons_damage | {"minion_attack_speed_pct":2,"minion_damage_pct":5} | proposal_damage_r1 |
| `manual_1796560548673` | Intelligence | minor | keystone_ks_22 | {"int_flat":10} | ks_22, hw_outer_south_14 |
| `ks_22` | Necromantic Aegis | keystone | keystone_ks_22 | {} | manual_1796560548673 |

Eight retired legacy summon talent IDs are still recognized by ContentService as minimal refund-cost placeholders; do not treat them as live nodes.

## Summon affixes

There are 49 summon affix records (minion_damage: 16, minion_life: 16, minion_speed: 16, spell_levels: 1) merged into the general affix catalog at ContentService startup when summons are enabled. Nine existing affix pools receive additional summon affix IDs. This means summon affixes participate in ordinary item generation/affix selection, rather than a separate inventory-only mechanic.

| Affix ID | Name | Group | Prefix/suffix | Tier | Stat range | Allowed item types |
|---|---|---|---|---:|---|---|
| `prefix_minion_damage_t1` | Beckoning | minion_damage | prefix | T1 | {"minion_damage_pct":[6,10]} | weapon, shield, amulet |
| `prefix_minion_damage_t2` | Calling | minion_damage | prefix | T2 | {"minion_damage_pct":[12,18]} | weapon, shield, amulet |
| `prefix_minion_damage_t3` | Rallying | minion_damage | prefix | T3 | {"minion_damage_pct":[20,30]} | weapon, shield, amulet |
| `prefix_minion_damage_t4` | Commanding | minion_damage | prefix | T4 | {"minion_damage_pct":[28,42]} | weapon, shield, amulet |
| `prefix_minion_damage_t5` | Marshalling | minion_damage | prefix | T5 | {"minion_damage_pct":[40,60]} | weapon, shield, amulet |
| `prefix_minion_damage_t6` | Dominating | minion_damage | prefix | T6 | {"minion_damage_pct":[73,109]} | weapon, shield, amulet |
| `prefix_minion_damage_t7` | Overlord's | minion_damage | prefix | T7 | {"minion_damage_pct":[132,198]} | weapon, shield, amulet |
| `prefix_minion_damage_t8` | Legion-Lord's | minion_damage | prefix | T8 | {"minion_damage_pct":[240,360]} | weapon, shield, amulet |
| `prefix_minion_damage_t1_2h` | Beckoning | minion_damage | prefix | T1 | {"minion_damage_pct":[10.2,17]} | weapon, shield, amulet |
| `prefix_minion_damage_t2_2h` | Calling | minion_damage | prefix | T2 | {"minion_damage_pct":[20.4,30.6]} | weapon, shield, amulet |
| `prefix_minion_damage_t3_2h` | Rallying | minion_damage | prefix | T3 | {"minion_damage_pct":[34,51]} | weapon, shield, amulet |
| `prefix_minion_damage_t4_2h` | Commanding | minion_damage | prefix | T4 | {"minion_damage_pct":[47.6,71.4]} | weapon, shield, amulet |
| `prefix_minion_damage_t5_2h` | Marshalling | minion_damage | prefix | T5 | {"minion_damage_pct":[68,102]} | weapon, shield, amulet |
| `prefix_minion_damage_t6_2h` | Dominating | minion_damage | prefix | T6 | {"minion_damage_pct":[124,185.3]} | weapon, shield, amulet |
| `prefix_minion_damage_t7_2h` | Overlord's | minion_damage | prefix | T7 | {"minion_damage_pct":[224.4,336.6]} | weapon, shield, amulet |
| `prefix_minion_damage_t8_2h` | Legion-Lord's | minion_damage | prefix | T8 | {"minion_damage_pct":[408,612]} | weapon, shield, amulet |
| `prefix_minion_life_t1` | Bonded | minion_life | prefix | T1 | {"minion_life_pct":[2,4]} | weapon, shield, amulet |
| `prefix_minion_life_t2` | Sworn | minion_life | prefix | T2 | {"minion_life_pct":[4,6]} | weapon, shield, amulet |
| `prefix_minion_life_t3` | Faithful | minion_life | prefix | T3 | {"minion_life_pct":[6,10]} | weapon, shield, amulet |
| `prefix_minion_life_t4` | Loyal | minion_life | prefix | T4 | {"minion_life_pct":[10,14]} | weapon, shield, amulet |
| `prefix_minion_life_t5` | Devoted | minion_life | prefix | T5 | {"minion_life_pct":[14,22]} | weapon, shield, amulet |
| `prefix_minion_life_t6` | Unbroken | minion_life | prefix | T6 | {"minion_life_pct":[19,29]} | weapon, shield, amulet |
| `prefix_minion_life_t7` | Deathless | minion_life | prefix | T7 | {"minion_life_pct":[26,38]} | weapon, shield, amulet |
| `prefix_minion_life_t8` | Everlasting Host's | minion_life | prefix | T8 | {"minion_life_pct":[32,48]} | weapon, shield, amulet |
| `prefix_minion_life_t1_2h` | Bonded | minion_life | prefix | T1 | {"minion_life_pct":[3.4,6.8]} | weapon, shield, amulet |
| `prefix_minion_life_t2_2h` | Sworn | minion_life | prefix | T2 | {"minion_life_pct":[6.8,10.2]} | weapon, shield, amulet |
| `prefix_minion_life_t3_2h` | Faithful | minion_life | prefix | T3 | {"minion_life_pct":[10.2,17]} | weapon, shield, amulet |
| `prefix_minion_life_t4_2h` | Loyal | minion_life | prefix | T4 | {"minion_life_pct":[17,23.8]} | weapon, shield, amulet |
| `prefix_minion_life_t5_2h` | Devoted | minion_life | prefix | T5 | {"minion_life_pct":[23.8,37.4]} | weapon, shield, amulet |
| `prefix_minion_life_t6_2h` | Unbroken | minion_life | prefix | T6 | {"minion_life_pct":[32.3,49.3]} | weapon, shield, amulet |
| `prefix_minion_life_t7_2h` | Deathless | minion_life | prefix | T7 | {"minion_life_pct":[44.2,64.6]} | weapon, shield, amulet |
| `prefix_minion_life_t8_2h` | Everlasting Host's | minion_life | prefix | T8 | {"minion_life_pct":[54.4,81.6]} | weapon, shield, amulet |
| `suffix_minion_speed_t1` | of the Pack | minion_speed | suffix | T1 | {"minion_attack_speed_pct":[5,7]} | weapon, shield, amulet |
| `suffix_minion_speed_t2` | of the Hunt | minion_speed | suffix | T2 | {"minion_attack_speed_pct":[8,10]} | weapon, shield, amulet |
| `suffix_minion_speed_t3` | of Urging | minion_speed | suffix | T3 | {"minion_attack_speed_pct":[11,13]} | weapon, shield, amulet |
| `suffix_minion_speed_t4` | of Driving | minion_speed | suffix | T4 | {"minion_attack_speed_pct":[14,16]} | weapon, shield, amulet |
| `suffix_minion_speed_t5` | of the Lash | minion_speed | suffix | T5 | {"minion_attack_speed_pct":[17,19]} | weapon, shield, amulet |
| `suffix_minion_speed_t6` | of Frenzy | minion_speed | suffix | T6 | {"minion_attack_speed_pct":[20,22]} | weapon, shield, amulet |
| `suffix_minion_speed_t7` | of the Stampede | minion_speed | suffix | T7 | {"minion_attack_speed_pct":[23,25]} | weapon, shield, amulet |
| `suffix_minion_speed_t8` | of the Wild Host | minion_speed | suffix | T8 | {"minion_attack_speed_pct":[26,29]} | weapon, shield, amulet |
| `suffix_minion_speed_t1_2h` | of the Pack | minion_speed | suffix | T1 | {"minion_attack_speed_pct":[8.5,11.9]} | weapon, shield, amulet |
| `suffix_minion_speed_t2_2h` | of the Hunt | minion_speed | suffix | T2 | {"minion_attack_speed_pct":[13.6,17]} | weapon, shield, amulet |
| `suffix_minion_speed_t3_2h` | of Urging | minion_speed | suffix | T3 | {"minion_attack_speed_pct":[18.7,22.1]} | weapon, shield, amulet |
| `suffix_minion_speed_t4_2h` | of Driving | minion_speed | suffix | T4 | {"minion_attack_speed_pct":[23.8,27.2]} | weapon, shield, amulet |
| `suffix_minion_speed_t5_2h` | of the Lash | minion_speed | suffix | T5 | {"minion_attack_speed_pct":[28.9,32.3]} | weapon, shield, amulet |
| `suffix_minion_speed_t6_2h` | of Frenzy | minion_speed | suffix | T6 | {"minion_attack_speed_pct":[34,37.4]} | weapon, shield, amulet |
| `suffix_minion_speed_t7_2h` | of the Stampede | minion_speed | suffix | T7 | {"minion_attack_speed_pct":[39.1,42.5]} | weapon, shield, amulet |
| `suffix_minion_speed_t8_2h` | of the Wild Host | minion_speed | suffix | T8 | {"minion_attack_speed_pct":[44.2,49.3]} | weapon, shield, amulet |
| `skill_levels_minion_t3` | Retinue Attunement | spell_levels | prefix | T3 | {"minion_skill_levels":[1,1]} | amulet |

Pool IDs: pool_amulet (25), pool_slot_orb (24), pool_slot_tome (24), pool_weapon_2h_caster (24), pool_weapon_2h_melee (8), pool_weapon_2h_spellblade (8), pool_weapon_caster (24), pool_weapon_melee (8), pool_weapon_spellblade (8).

## Passive skill details

- **Bone Debt** (`skill_passive_necromancer_bone_covenant`): ranks grant +15/20/25/30/35% summon damage and +10/15/20/25/30% summon life; rank 5 adds 2% lifelink. `RunController._retinue_covenant` folds this into body summon records.
- **Captive Spirit** (`skill_passive_occultist_soul_capture`): captures ordinary/elite enemies killed by hero or retinue, excluding bosses, summons and boss objectives; rank 4 allows two captured spirits. One surviving spirit follows between battles in the same dungeon; on a victory, the last surviving captured spirits within the rank/slot limit are carried forward.

## UI and observability

`CombatUIController._retinue_skill_facts`, `_sync_retinue_pips`, and `_apply_retinue_block` expose summon type, slot allocation, current standing ally count, no-place state and command availability. The combat log emits ally_spawn, ally_attack, ally_heal, ally_retreat, ally_return, ally_expire, ally_death, ally_command and enemy_hit_ally. This gives a future observer a high-signal state stream for retinue count, survival, damage, utility and commands.
