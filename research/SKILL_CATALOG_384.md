# Skill catalog — 384 definitions

Дата: 2026-12-27  
Источник данных: `assets/ci/content_snapshot.json` (runtime ContentService snapshot), branch `research/full-gdc-decompilation`.  
Скрипт lookup: `scenes/ContentService.gd`, `get_skill()` и `list_skills()`.

## Поля и покрытие

- Всего: 384 definitions; 360 active, 24 passive.
- Effect types: direct_damage: 192, aoe_damage: 55, self_buff: 49, enemy_debuff: 39, passive: 24, heal: 12, summon: 10, summon_command: 3.
- Target modes: single: 236, self: 91, aoe: 57.
- Damage types: physical: 96, none: 75, dark: 71, poison: 37, magic: 31, holy: 29, lightning: 21, frost: 14, fire: 10.
- Resource costs: mana: 175, rage: 106, stamina: 79, no cost: 24.
- Авторский telegraph: 67 definitions; ticks: none: 317, 2: 65, 3: 1, 7: 1.
- DoT payload: 149; types: none: 235, corruption: 44, poison: 40, bleed: 30, consecration: 21, ignite: 7, frostbite: 7.
- Control payload: 39; types: unknown: 345, stun: 20, silence: 19.
- Class-bound skills: 176; subclass-bound: 176.

**Important:** this is a content catalog, not proof every record is enabled or executable in every build. Runtime `ContentService.list_skills()` filters records with `summon_system=true` when `FeatureFlags.summons_enabled()` is false; `get_skill(id)` performs indexed lookup directly. The feature flag default in `config/feature_flags.gd` is true unless overridden.

## Full catalog

| ID | Name | Type/effect | Damage | Target | CD ticks | Cost | Telegraph | DoT | Control | Summon system |
|---|---|---|---|---|---:|---|---|---|---|---|
| `skill_cleave` | Cleave | active/aoe_damage | physical | aoe/all_enemies | 10 | 20 rage | — | — | — | — |
| `skill_firebolt` | Firebolt | active/direct_damage | fire | single/single_enemy | 8 | 20 mana | — | ignite, 4 ticks | — | — |
| `skill_backstab` | Backstab | active/direct_damage | physical | single/single_enemy | 12 | 15 stamina | — | bleed, 5 ticks | — | — |
| `skill_smite` | Smite | active/direct_damage | holy | single/single_enemy | 10 | 15 mana | — | — | — | — |
| `skill_auto_cast` | Auto Cast | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_rampart_strike` | Rampart Strike | active/direct_damage | physical | single/single_enemy | 10 | 15 rage | — | — | — | — |
| `skill_earthshatter` | Earthshatter | active/aoe_damage | physical | aoe/all_enemies | 12 | 28 rage | — | — | — | — |
| `skill_juggernaut_charge` | Crushing Impact | active/direct_damage | physical | single/single_enemy | 14 | 20 rage | — | — | — | — |
| `skill_iron_bastion` | Iron Bastion | active/self_buff | none | self/self | 24 | 22 rage | — | — | — | — |
| `skill_concussive_blow` | Concussive Blow | active/direct_damage | physical | single/single_enemy | 12 | 18 rage | — | — | — | — |
| `skill_bulwark_resonance` | Bulwark Resonance | active/heal | none | self/self | 16 | 12 rage | — | — | — | — |
| `skill_champion_valor_strike` | Valor Strike | active/direct_damage | physical | single/single_enemy | 10 | 15 rage | — | — | — | — |
| `skill_champion_warbanners` | War Banners | active/aoe_damage | holy | aoe/all_enemies | 12 | 25 rage | — | — | — | — |
| `skill_champion_rallying_cry` | Rallying Cry | active/self_buff | none | self/self | 14 | 10 rage | — | — | — | — |
| `skill_champion_conquerors_oath` | Conqueror's Oath | active/self_buff | none | self/self | 12 | 12 rage | — | — | — | — |
| `skill_champion_expose_weakness` | Expose Weakness | active/direct_damage | physical | single/single_enemy | 10 | 18 rage | — | — | — | — |
| `skill_champion_second_wind` | Second Wind | active/heal | none | self/self | 20 | 20 rage | — | — | — | — |
| `skill_savage_rend` | Savage Rend | active/direct_damage | physical | single/single_enemy | 10 | 15 rage | — | bleed, 8 ticks | — | — |
| `skill_whirling_carnage` | Whirling Carnage | active/aoe_damage | physical | aoe/all_enemies | 12 | 30 rage | — | bleed, 6 ticks | — | — |
| `skill_berserk_lunge` | Berserk Lunge | active/direct_damage | physical | single/single_enemy | 12 | 18 rage | — | bleed, 6 ticks | — | — |
| `skill_bloodrage_stance` | Bloodrage Stance | active/self_buff | none | self/self | 22 | 20 rage | — | — | — | — |
| `skill_berserker_lacerate` | Lacerate | active/direct_damage | physical | single/single_enemy | 10 | 18 rage | — | bleed, 8 ticks | — | — |
| `skill_blood_frenzy` | Blood Frenzy | active/heal | none | self/self | 14 | 12 rage | — | — | — | — |
| `skill_decapitate` | Decapitate | active/direct_damage | physical | single/single_enemy | 10 | 20 rage | — | — | — | — |
| `skill_cleaving_sweep` | Cleaving Sweep | active/aoe_damage | physical | aoe/all_enemies | 12 | 28 rage | — | — | — | — |
| `skill_slayer_charge` | Relentless Strike | active/direct_damage | physical | single/single_enemy | 12 | 15 rage | — | — | — | — |
| `skill_endless_hunger` | Endless Hunger | active/self_buff | none | self/self | 22 | 18 rage | — | — | — | — |
| `skill_sundering_blow` | Sundering Blow | active/direct_damage | physical | single/single_enemy | 12 | 17 rage | — | — | — | — |
| `skill_overkill_feast` | Battle Feast | active/heal | physical | single/single_enemy | 18 | 10 rage | — | — | — | — |
| `skill_gladiator_shield_bash` | Shield Bash | active/direct_damage | physical | single/single_enemy | 10 | 15 rage | — | — | — | — |
| `skill_gladiator_arena_sweep` | Arena Sweep | active/aoe_damage | physical | aoe/all_enemies | 12 | 28 rage | — | — | — | — |
| `skill_gladiator_shield_charge` | Shield Batter | active/direct_damage | physical | single/single_enemy | 14 | 20 rage | — | — | — | — |
| `skill_gladiator_deflect_stance` | Deflect Stance | active/self_buff | none | self/self | 20 | 10 rage | — | — | — | — |
| `skill_gladiator_challenger` | Challenger | active/direct_damage | physical | single/single_enemy | 10 | 18 rage | — | — | — | — |
| `skill_gladiator_blood_rebound` | Blood Rebound | active/heal | none | self/self | 18 | 12 rage | — | — | — | — |
| `skill_death_bolt` | Death Bolt | active/direct_damage | dark | single/single_enemy | 8 | 18 mana | — | — | — | — |
| `skill_plague_nova` | Plague Nova | active/aoe_damage | poison | aoe/all_enemies | 10 | 28 mana | — | — | — | — |
| `skill_grave_step` | Grave Veil | active/self_buff | none | self/self | 12 | 15 mana | — | — | — | — |
| `skill_shroud_of_undeath` | Shroud of Undeath | active/self_buff | none | self/self | 18 | 25 mana | — | — | — | — |
| `skill_wither_curse` | Wither Curse | active/enemy_debuff | none | single/single_enemy | 14 | 20 mana | — | — | — | — |
| `skill_soul_siphon` | Soul Siphon | active/direct_damage | dark | single/single_enemy | 8 | 25 mana | — | — | — | — |
| `skill_void_lance` | Void Lance | active/direct_damage | dark | single/single_enemy | 10 | 25 mana | — | — | — | — |
| `skill_abyssal_eruption` | Abyssal Eruption | active/aoe_damage | dark | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_void_step` | Void Recovery | active/self_buff | none | self/self | 12 | 15 mana | — | — | — | — |
| `skill_null_shroud` | Null Shroud | active/self_buff | none | self/self | 20 | 20 mana | — | — | — | — |
| `skill_hex_of_frailty` | Hex of Frailty | active/enemy_debuff | none | single/single_enemy | 14 | 20 mana | — | — | — | — |
| `skill_covenant_of_void` | Covenant of Void | active/self_buff | none | self/self | 20 | 30 mana | — | — | — | — |
| `skill_pyro_incinerate` | Incinerate | active/direct_damage | fire | single/single_enemy | 8 | 22 mana | — | — | — | — |
| `skill_pyro_pyroclasm` | Pyroclasm | active/aoe_damage | fire | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_pyro_flame_dash` | Flame Focus | active/self_buff | none | self/self | 12 | 15 mana | — | — | — | — |
| `skill_pyro_heat_shield` | Heat Shield | active/self_buff | none | self/self | 18 | 25 mana | — | — | — | — |
| `skill_pyro_sear` | Sear | active/enemy_debuff | none | single/single_enemy | 14 | 20 mana | — | — | — | — |
| `skill_pyro_phoenix_pulse` | Phoenix Pulse | active/direct_damage | fire | single/single_enemy | 10 | 25 mana | — | — | — | — |
| `skill_cryo_ice_lance` | Ice Lance | active/direct_damage | frost | single/single_enemy | 8 | 22 mana | — | — | — | — |
| `skill_cryo_blizzard` | Blizzard | active/aoe_damage | frost | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_frost_step` | Frost Focus | active/self_buff | none | self/self | 12 | 15 mana | — | — | — | — |
| `skill_glacial_ward` | Glacial Ward | active/self_buff | none | self/self | 20 | 25 mana | — | — | — | — |
| `skill_chill_curse` | Chill Curse | active/enemy_debuff | none | single/single_enemy | 14 | 20 mana | — | — | — | — |
| `skill_frozen_reservoir` | Frozen Reservoir | active/self_buff | none | self/self | 16 | 20 mana | — | — | — | — |
| `skill_arc_bolt` | Arc Bolt | active/direct_damage | lightning | single/single_enemy | 8 | 22 mana | — | — | — | — |
| `skill_galvanic_step` | Galvanic Focus | active/self_buff | none | self/self | 14 | 15 mana | — | — | — | — |
| `skill_storm_ward` | Storm Ward | active/self_buff | lightning | self/self | 18 | 20 mana | — | — | — | — |
| `skill_conductivity_hex` | Conductivity Hex | active/enemy_debuff | none | single/single_enemy | 14 | 20 mana | — | — | — | — |
| `skill_voltaic_feedback` | Voltaic Feedback | active/direct_damage | lightning | single/single_enemy | 10 | 20 mana | — | — | — | — |
| `skill_puncture_strike` | Puncture Strike | active/direct_damage | physical | single/single_enemy | 10 | 15 stamina | — | bleed, 6 ticks | — | — |
| `skill_razor_cyclone` | Razor Cyclone | active/aoe_damage | physical | aoe/all_enemies | 12 | 25 stamina | — | bleed, 4 ticks | — | — |
| `skill_shadow_step` | Precision Cut | active/direct_damage | physical | single/single_enemy | 12 | 10 stamina | — | bleed, 3 ticks | — | — |
| `skill_smoke_veil` | Smoke Veil | active/self_buff | none | self/self | 18 | 20 stamina | — | — | — | — |
| `skill_rupture_mark` | Rupture Mark | active/enemy_debuff | none | single/single_enemy | 14 | 18 stamina | — | — | — | — |
| `skill_blood_feast` | Blood Feast | active/direct_damage | physical | single/single_enemy | 12 | 12 stamina | — | bleed, 5 ticks | — | — |
| `skill_venom_barb` | Venom Barb | active/direct_damage | physical | single/single_enemy | 10 | 15 stamina | — | poison, 10 ticks | — | — |
| `skill_spore_burst` | Spore Burst | active/aoe_damage | physical | aoe/all_enemies | 12 | 22 stamina | — | poison, 12 ticks | — | — |
| `skill_phantom_step` | Phantom Tempo | active/self_buff | physical | self/self | 10 | 10 stamina | — | — | — | — |
| `skill_wisp_veil` | Wisp Veil | active/self_buff | none | self/self | 16 | 18 stamina | — | — | — | — |
| `skill_toxin_curse` | Toxin Curse | active/enemy_debuff | none | single/single_enemy | 12 | 12 stamina | — | — | — | — |
| `skill_feint_recovery` | Feint Recovery | active/self_buff | none | self/self | 14 | 0 stamina | — | — | — | — |
| `skill_snipe` | Snipe | active/direct_damage | physical | single/single_enemy | 10 | 18 stamina | — | — | — | — |
| `skill_rain_of_arrows` | Rain of Arrows | active/aoe_damage | physical | aoe/all_enemies | 12 | 25 stamina | — | — | — | — |
| `skill_phase_arrow` | Phase Arrow | active/direct_damage | physical | single/single_enemy | 12 | 10 stamina | — | — | — | — |
| `skill_eagle_eye` | Eagle Eye | active/self_buff | none | self/self | 16 | 20 stamina | — | — | — | — |
| `skill_marked_target` | Marked Target | active/enemy_debuff | none | single/single_enemy | 14 | 12 stamina | — | — | — | — |
| `skill_predators_breath` | Predator's Breath | active/direct_damage | physical | single/single_enemy | 12 | 15 stamina | — | — | — | — |
| `skill_viper_strike` | Viper Strike | active/direct_damage | poison | single/single_enemy | 10 | 15 stamina | — | poison, 5 ticks | — | — |
| `skill_poison_cloud` | Poison Cloud | active/aoe_damage | poison | aoe/all_enemies | 12 | 22 stamina | — | poison, 6 ticks | — | — |
| `skill_saboteur_smoke_bomb` | Smoke Bomb | active/self_buff | none | self/self | 14 | 12 stamina | — | — | — | — |
| `skill_alchemical_ward` | Alchemical Ward | active/self_buff | none | self/self | 18 | 20 stamina | — | — | — | — |
| `skill_paralytic_curse` | Venom Brand | active/enemy_debuff | dark | single/single_enemy | 14 | 18 stamina | — | — | — | — |
| `skill_bleed_feast` | Venom Feast | active/direct_damage | poison | single/single_enemy | 12 | 14 stamina | — | poison, 4 ticks | — | — |
| `skill_rapid_shot` | Rapid Shot | active/direct_damage | physical | single/single_enemy | 8 | 14 stamina | — | poison, 8 ticks | — | — |
| `skill_verdant_cloud` | Verdant Cloud | active/aoe_damage | physical | aoe/all_enemies | 12 | 22 stamina | — | poison, 10 ticks | — | — |
| `skill_kiting_lunge` | Hampering Shot | active/direct_damage | physical | single/single_enemy | 10 | 10 stamina | — | — | — | — |
| `skill_pathfinder_predators_breath` | Predator's Breath | active/self_buff | none | self/self | 16 | 18 stamina | — | — | — | — |
| `skill_hunters_mark` | Hunter's Mark | active/enemy_debuff | none | single/single_enemy | 14 | 14 stamina | — | — | — | — |
| `skill_venom_harvest` | Venom Harvest | active/direct_damage | physical | single/single_enemy | 12 | 20 stamina | — | poison, 8 ticks | — | — |
| `skill_radiant_lance` | Radiant Lance | active/direct_damage | holy | single/single_enemy | 8 | 20 mana | — | — | — | — |
| `skill_consecrated_ground` | Consecrated Ground | active/aoe_damage | holy | aoe/all_enemies | 12 | 28 mana | — | consecration, 6 ticks | — | — |
| `skill_luminous_ward` | Luminous Ward | active/self_buff | none | self/self | 18 | 20 mana | — | — | — | — |
| `skill_sanctum_shield` | Sanctum Shield | active/self_buff | none | self/self | 18 | 25 mana | — | — | — | — |
| `skill_litany_of_ruin` | Litany of Ruin | active/enemy_debuff | holy | single/single_enemy | 12 | 20 mana | — | — | — | — |
| `skill_convocation_of_light` | Convocation of Light | active/self_buff | none | self/self | 12 | 25 mana | — | — | — | — |
| `skill_emberstrike` | Emberstrike | active/direct_damage | physical | single/single_enemy | 10 | 20 mana | — | — | — | — |
| `skill_molten_cleave` | Molten Cleave | active/aoe_damage | physical | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_warbrand_charge` | Warbrand Impact | active/direct_damage | physical | single/single_enemy | 12 | 18 mana | — | — | — | — |
| `skill_ancestral_ward` | Ancestral Ward | active/self_buff | none | self/self | 16 | 20 mana | — | — | — | — |
| `skill_shatter_guard` | Shatter Guard | active/direct_damage | physical | single/single_enemy | 10 | 18 mana | — | bleed, 8 ticks | — | — |
| `skill_ember_harvest` | Ember Harvest | active/heal | physical | single/single_enemy | 16 | 20 mana | — | — | — | — |
| `skill_judgment_bolt` | Judgment Bolt | active/direct_damage | holy | single/single_enemy | 8 | 22 mana | — | — | — | — |
| `skill_righteous_immolation` | Righteous Immolation | active/aoe_damage | holy | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_divine_step` | Judgment Focus | active/self_buff | none | self/self | 14 | 20 mana | — | — | — | — |
| `skill_conviction_shield` | Conviction Shield | active/self_buff | none | self/self | 18 | 25 mana | — | — | — | — |
| `skill_inquisitor_heretics_mark` | Heretic's Mark | active/enemy_debuff | holy | single/single_enemy | 12 | 20 mana | — | — | — | — |
| `skill_soul_recovery` | Soul Recovery | active/heal | none | self/self | 14 | 18 mana | — | — | — | — |
| `skill_holy_smite` | Holy Smite | active/direct_damage | holy | single/single_enemy | 8 | 20 mana | — | — | — | — |
| `skill_sanctuary_burst` | Sanctuary Burst | active/aoe_damage | holy | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_phalanx_advance` | Brace | active/self_buff | none | self/self | 16 | 20 mana | — | — | — | — |
| `skill_bulwark` | Bulwark | active/self_buff | none | self/self | 20 | 25 mana | — | — | — | — |
| `skill_vow_of_silence` | Warder's Mark | active/enemy_debuff | holy | single/single_enemy | 12 | 20 mana | — | — | — | — |
| `skill_divine_recovery` | Divine Recovery | active/heal | none | self/self | 24 | 32 mana | — | — | — | — |
| `skill_spellblade_strike` | Spellblade Strike | active/direct_damage | holy | single/single_enemy | 10 | 20 mana | — | — | — | — |
| `skill_arcane_sweep` | Arcane Sweep | active/aoe_damage | magic | aoe/all_enemies | 12 | 28 mana | — | — | — | — |
| `skill_flicker_sigil` | Flicker Sigil | active/direct_damage | magic | single/single_enemy | 12 | 16 mana | — | — | — | — |
| `skill_mana_ward` | Mana Ward | active/self_buff | none | self/self | 20 | 25 mana | — | — | — | — |
| `skill_spellburn_mark` | Spellburn Mark | active/enemy_debuff | holy | single/single_enemy | 12 | 16 mana | — | — | — | — |
| `skill_runic_leech` | Runic Leech | active/self_buff | holy | single/single_enemy | 10 | 20 mana | — | — | — | — |
| `skill_juggernaut_weight_of_stone` | Weight of Stone | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 rage | — | bleed, 10 ticks | — | — |
| `skill_champion_raise_the_standard` | Raise the Standard | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 rage | — | — | — | — |
| `skill_berserker_bloodrage_apex` | Bloodrage Apex | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 rage | — | bleed, 12 ticks | — | — |
| `skill_slayer_headsmans_due` | Headsman's Due | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 rage | — | bleed, 8 ticks | — | — |
| `skill_gladiator_crimson_reckoning` | Crimson Reckoning | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 rage | — | bleed, 10 ticks | — | — |
| `skill_necromancer_sanguine_tithe` | Sanguine Tithe | active/aoe_damage | dark | aoe/all_enemies | 0 | 0 mana | — | corruption, 16 ticks | — | — |
| `skill_occultist_voidward_collapse` | Voidward Collapse | active/aoe_damage | dark | aoe/all_enemies | 0 | 0 mana | — | corruption, 10 ticks | — | — |
| `skill_pyromancer_scorched_earth_doctrine` | Scorched Earth Doctrine | active/aoe_damage | fire | aoe/all_enemies | 0 | 0 mana | — | ignite, 20 ticks | — | — |
| `skill_cryomancer_dead_of_winter` | Dead of Winter | active/aoe_damage | frost | aoe/all_enemies | 0 | 0 mana | — | frostbite, 12 ticks | — | — |
| `skill_stormcaller_chain_strike` | Storm Burst | active/aoe_damage | lightning | aoe/all_enemies | 12 | 24 mana | — | — | — | — |
| `skill_stormcaller_open_channel` | Open Channel | active/aoe_damage | lightning | aoe/all_enemies | 0 | 0 mana | — | — | — | — |
| `skill_assassin_perfect_incision` | Perfect Incision | active/direct_damage | physical | single/single_enemy | 0 | 0 stamina | — | bleed, 14 ticks | — | — |
| `skill_trickster_nobody_home` | Nobody Home | active/direct_damage | poison | single/single_enemy | 0 | 0 stamina | — | poison, 14 ticks | — | — |
| `skill_deadeye_the_mark_holds` | The Mark Holds | active/direct_damage | physical | single/single_enemy | 0 | 0 stamina | — | bleed, 12 ticks | — | — |
| `skill_saboteur_contingency_fire` | Contingency Fire | active/direct_damage | poison | single/single_enemy | 0 | 0 stamina | — | poison, 14 ticks | — | — |
| `skill_pathfinder_long_game` | Long Game | active/direct_damage | poison | single/single_enemy | 0 | 0 stamina | — | poison, 16 ticks | — | — |
| `skill_hierophant_undying_devotion` | Undying Devotion | active/aoe_damage | holy | aoe/all_enemies | 0 | 0 mana | — | consecration, 8 ticks | — | — |
| `skill_chieftain_ancestors_forge` | Ancestor's Forge | active/aoe_damage | physical | aoe/all_enemies | 0 | 0 mana | — | bleed, 10 ticks | — | — |
| `skill_inquisitor_proven_guilty` | Proven Guilty | active/aoe_damage | holy | aoe/all_enemies | 0 | 0 mana | — | consecration, 14 ticks | — | — |
| `skill_guardian_inviolable_ward` | Inviolable Ward | active/aoe_damage | holy | aoe/all_enemies | 0 | 0 mana | — | consecration, 6 ticks | — | — |
| `skill_battlemage_bound_discipline` | Bound Discipline | active/aoe_damage | magic | aoe/all_enemies | 0 | 0 mana | — | consecration, 10 ticks | — | — |
| `skill_passive_berserker_blood_rhythm` | Blood Rhythm | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_juggernaut_indomitable_weight` | Indomitable Weight | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_slayer_finishing_instinct` | Finishing Instinct | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_gladiator_reply_right` | Right of Reply | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_gladiator_steel_mirror` | Steel Mirror | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_champion_steady_formation` | Steady Formation | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_pyromancer_crucible` | Crucible | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_cryomancer_cold_presence` | Cold Presence | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_stormcaller_closed_circuit` | Closed Circuit | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_necromancer_plague_shroud` | Plague Shroud | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_occultist_silent_limit` | Silent Limit | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_assassin_perfect_incision` | Perfect Incision | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_trickster_slipping_shadow` | Slipping Shadow | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_deadeye_single_target` | Single Target | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_saboteur_saturated_reagent` | Saturated Reagent | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_pathfinder_toxic_shelter` | Toxic Shelter | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_inquisitor_relentless_judgment` | Relentless Judgment | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_hierophant_healing_echo` | Healing Echo | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_guardian_guardian_veil` | Guardian Veil | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_chieftain_forge_heat` | Forge Heat | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_passive_battlemage_mana_armor` | Mana into Armor | passive/passive | none | self/self | — | — | — | — | — | — |
| `skill_necromancer_bone_servant` | Bone Servant | active/summon | physical | self/self | 12 | 12 mana | — | — | — | yes |
| `skill_necromancer_rotting_guard` | Rotting Guard | active/summon | physical | self/self | 16 | 15 mana | — | — | — | yes |
| `skill_passive_necromancer_bone_covenant` | Bone Debt | passive/passive | none | self/self | — | — | — | — | — | yes |
| `skill_necromancer_bone_sacrifice` | Bone Burst | active/summon_command | dark | aoe/all_enemies | 16 | 10 mana | — | — | — | yes |
| `skill_passive_occultist_soul_capture` | Captive Spirit | passive/passive | none | self/self | — | — | — | — | — | yes |
| `skill_occultist_soul_consume` | Consume Spirit | active/summon_command | none | self/self | 20 | 15 mana | — | — | — | yes |
| `skill_chieftain_ancestor_totem` | Ancestor Totem | active/summon | fire | self/self | 8 | 12 mana | — | — | — | yes |
| `skill_chieftain_guardian_totem` | Hearth Totem | active/summon | none | self/self | 4 | 12 mana | — | — | — | yes |
| `skill_chieftain_ancestor_dance` | War Drum | active/summon_command | none | self/self | 10 | 12 mana | — | — | — | yes |
| `skill_pathfinder_wolf_companion` | Grey Wolf | active/summon | physical | single/single_enemy | 12 | 10 stamina | — | — | — | yes |
| `skill_pathfinder_hawk_companion` | Hunting Hawk | active/summon | physical | single/single_enemy | 16 | 10 stamina | — | — | — | yes |
| `skill_pathfinder_boar_companion` | Old Boar | active/summon | physical | aoe/all_enemies | 20 | 12 stamina | — | — | — | yes |
| `skill_pyromancer_fire_elemental` | Fire Elemental | active/summon | fire | self/self | 12 | 28 mana | — | — | — | yes |
| `skill_cryomancer_ice_elemental` | Ice Elemental | active/summon | frost | self/self | 32 | 28 mana | — | — | — | yes |
| `skill_stormcaller_ball_lightning` | Ball Lightning | active/summon | lightning | self/self | 30 | 28 mana | — | — | — | yes |
| `enemy_skill_slime_green_dissolution_spit` | Dissolution Spit | active/direct_damage | poison | single/single_enemy | 12 | 8 mana | — | poison, 4 ticks | — | — |
| `enemy_skill_slime_acidic_corrosive_seep` | Corrosive Seep | active/enemy_debuff | poison | single/single_enemy | 12 | 8 stamina | — | poison, 4 ticks | — | — |
| `enemy_skill_rat_giant_ravenous_bite` | Ravenous Bite | active/direct_damage | physical | single/single_enemy | 10 | 8 stamina | — | bleed, 4 ticks | — | — |
| `enemy_skill_bat_cave_dive_strike` | Dive Strike | active/direct_damage | physical | single/single_enemy | 14 | 8 stamina | — | — | — | — |
| `enemy_skill_spider_cave_binding_bite` | Binding Bite | active/enemy_debuff | poison | single/single_enemy | 10 | 8 stamina | — | poison, 4 ticks | — | — |
| `enemy_skill_rat_moldfang_septic_bite` | Septic Bite | active/direct_damage | poison | single/single_enemy | 10 | 8 stamina | — | poison, 4 ticks | — | — |
| `enemy_skill_gauntlet_webspinner_web_snare` | Web Snare | active/enemy_debuff | poison | single/single_enemy | 10 | 8 stamina | — | poison, 4 ticks | — | — |
| `enemy_skill_slime_tarspawn_tar_dissolution` | Tar Dissolution | active/direct_damage | poison | single/single_enemy | 12 | 8 rage | — | poison, 4 ticks | — | — |
| `enemy_skill_rat_nest_packrat_brute_crushing_smash` | Crushing Smash | active/direct_damage | physical | single/single_enemy | 16 | 9 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_rat_nest_pup_swarmer_litter_rush` | Litter Rush | active/aoe_damage | physical | aoe/all_enemies | 10 | 8 stamina | — | — | — | — |
| `enemy_skill_gauntlet_ironbound_sentinel_march_strike` | March Strike | active/direct_damage | physical | single/single_enemy | 12 | 9 rage | — | — | — | — |
| `enemy_skill_slime_pits_spitter_caster_acid_volley` | Acid Volley | active/direct_damage | poison | single/single_enemy | 12 | 9 mana | — | poison, 4 ticks | — | — |
| `enemy_skill_rat_king_boss_tail_strike` | Knotted Tail Strike | active/direct_damage | physical | single/single_enemy | 18 | 12 rage | 2 (logical) | — | stun, 3 ticks | — |
| `enemy_skill_rat_king_boss_warren_roar` | Warren Roar | active/self_buff | physical | self/self | 24 | 24 rage | 2 (logical) | — | — | — |
| `enemy_skill_rat_king_boss_twelve_feast` | Twelve-Fanged Feast | active/direct_damage | physical | single/single_enemy | 30 | 40 rage | 2 (logical) | bleed, 5 ticks | — | — |
| `enemy_skill_gauntlet_matriarch_chitin_slash` | Chitin Slash | active/direct_damage | poison | single/single_enemy | 12 | 12 stamina | 2 (logical) | — | — | — |
| `enemy_skill_gauntlet_matriarch_web_snare` | Matriarch's Snare | active/enemy_debuff | poison | single/single_enemy | 18 | 24 stamina | 2 (logical) | — | — | — |
| `enemy_skill_gauntlet_matriarch_venom_flood` | Venom Flood | active/aoe_damage | poison | aoe/all_enemies | 26 | 40 stamina | 2 (logical) | poison, 5 ticks | — | — |
| `enemy_skill_slime_sovereign_corrosive_lash` | Corrosive Lash | active/direct_damage | poison | single/single_enemy | 14 | 13 mana | 2 (logical) | — | — | — |
| `enemy_skill_slime_sovereign_absorbed_memory` | Absorbed Memory | active/heal | poison | self/self | 20 | 26 mana | 2 (logical) | — | — | — |
| `enemy_skill_slime_sovereign_memory_pulse` | Memory Pulse | active/aoe_damage | poison | aoe/all_enemies | 28 | 44 mana | 2 (logical) | poison, 6 ticks | — | — |
| `enemy_skill_skeleton_warrior_drill_strike` | Drill Strike | active/direct_damage | physical | single/single_enemy | 10 | 10 stamina | — | bleed, 3 ticks | — | — |
| `enemy_skill_skeleton_archer_marrow_shot` | Marrow Shot | active/direct_damage | physical | single/single_enemy | 10 | 10 stamina | — | bleed, 3 ticks | — | — |
| `enemy_skill_zombie_shambler_ravenous_lunge` | Ravenous Lunge | active/direct_damage | physical | single/single_enemy | 10 | 10 stamina | — | — | — | — |
| `enemy_skill_ghost_haunt_grief_channel` | Grief Channel | active/direct_damage | dark | single/single_enemy | 12 | 10 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_skeleton_mage_stolen_fire` | Stolen Fire | active/direct_damage | dark | single/single_enemy | 12 | 10 mana | — | — | — | — |
| `enemy_skill_zombie_brute_dead_weight` | Dead Weight | active/direct_damage | physical | single/single_enemy | 16 | 10 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_bone_sovereign_levy_strike` | Levy Strike | active/direct_damage | physical | single/single_enemy | 18 | 15 rage | 2 (logical) | — | stun, 3 ticks | — |
| `enemy_skill_bone_sovereign_throne_edict` | Throne Edict | active/self_buff | physical | self/self | 24 | 30 rage | 2 (logical) | — | — | — |
| `enemy_skill_bone_sovereign_throne_collapse` | Throne Collapse | active/aoe_damage | physical | aoe/all_enemies | 30 | 50 rage | 2 (logical) | bleed, 5 ticks | — | — |
| `enemy_skill_drowned_warden_cold_passage` | Cold Passage | active/direct_damage | dark | single/single_enemy | 14 | 15 mana | 2 (logical) | — | silence, 4 ticks | — |
| `enemy_skill_drowned_warden_hall_binding` | Hall Binding | active/enemy_debuff | dark | single/single_enemy | 20 | 30 mana | 2 (logical) | — | — | — |
| `enemy_skill_drowned_warden_flood_surge` | Flood Surge | active/aoe_damage | dark | aoe/all_enemies | 28 | 50 mana | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_crypt_lantern_guard_cold_vigil` | Cold Vigil | active/direct_damage | holy | single/single_enemy | 12 | 10 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_catacomb_drownsworn_mist_strike` | Mist Strike | active/direct_damage | frost | single/single_enemy | 12 | 10 mana | — | frostbite, 4 ticks | — | — |
| `enemy_skill_vat_crawler_reagent_burst` | Reagent Burst | active/direct_damage | physical | single/single_enemy | 16 | 9 rage | — | — | — | — |
| `enemy_skill_slag_amalgam_furnace_slam` | Furnace Slam | active/direct_damage | fire | single/single_enemy | 16 | 11 rage | — | ignite, 4 ticks | — | — |
| `enemy_skill_fume_wraith_dissolving_drift` | Dissolving Drift | active/direct_damage | poison | single/single_enemy | 12 | 10 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_alembic_sentinel_chamber_sweep` | Chamber Sweep | active/direct_damage | physical | single/single_enemy | 10 | 11 stamina | — | — | — | — |
| `enemy_skill_calcified_brute_cliff_fall` | Cliff Fall | active/direct_damage | physical | single/single_enemy | 16 | 12 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_acid_thrall_formula_still_running` | Formula Still Running | active/direct_damage | poison | single/single_enemy | 12 | 10 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_wreckage_prime_homunculus_reagent_spike` | Reagent Spike | active/direct_damage | poison | single/single_enemy | 14 | 15 mana | 2 (logical) | poison, 4 ticks | — | — |
| `enemy_skill_wreckage_prime_homunculus_lab_override` | Lab Override | active/self_buff | poison | self/self | 20 | 30 mana | 2 (logical) | — | — | — |
| `enemy_skill_wreckage_prime_homunculus_vat_rupture` | Vat Rupture | active/aoe_damage | poison | aoe/all_enemies | 28 | 50 mana | 2 (logical) | poison, 6 ticks | — | — |
| `enemy_skill_crypt_bone_whisper_niche_dart` | Niche Dart | active/direct_damage | dark | single/single_enemy | 12 | 10 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_catacomb_ironwarden_guard_still_water_swing` | Still Water Swing | active/direct_damage | frost | single/single_enemy | 10 | 11 stamina | — | frostbite, 4 ticks | — | — |
| `enemy_skill_wreckage_aether_conduit_relay_burst` | Relay Burst | active/direct_damage | magic | single/single_enemy | 12 | 10 mana | — | — | — | — |
| `enemy_skill_skeleton_captain_condemned_order` | Condemned Order | active/direct_damage | dark | single/single_enemy | 16 | 14 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_ghoul_stalker_lunge_and_rake` | Lunge and Rake | active/direct_damage | physical | single/single_enemy | 10 | 12 stamina | — | poison, 4 ticks | — | — |
| `enemy_skill_cultist_priest_forbidden_hymn` | Forbidden Hymn | active/direct_damage | magic | single/single_enemy | 12 | 14 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_keep_rimebound_thrall_glacial_strike` | Glacial Strike | active/direct_damage | frost | single/single_enemy | 10 | 14 stamina | — | frostbite, 4 ticks | — | — |
| `enemy_skill_shadow_crypt_umbra_whispered_sentence` | Whispered Sentence | active/direct_damage | dark | single/single_enemy | 12 | 14 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_storm_wisp_static_discharge` | Soundless Arc | active/direct_damage | dark | single/single_enemy | 10 | 12 mana | — | — | — | — |
| `enemy_skill_spire_sentry_golem_corridor_sweep` | Corridor Sweep | active/direct_damage | lightning | single/single_enemy | 16 | 15 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_arc_hound_spine_burst` | Spine Burst | active/direct_damage | lightning | single/single_enemy | 10 | 12 stamina | — | — | — | — |
| `enemy_skill_storm_conduit_relay_bolt` | Relay Bolt | active/direct_damage | lightning | single/single_enemy | 12 | 14 mana | — | — | — | — |
| `enemy_skill_voltaic_warden_charge_release` | Charge Release | active/direct_damage | frost | single/single_enemy | 16 | 15 rage | — | — | — | — |
| `enemy_skill_fulgurant_lens_focused_arc` | Focused Arc | active/direct_damage | lightning | single/single_enemy | 12 | 12 mana | — | — | — | — |
| `enemy_skill_frostfallen_glacial_sentinel_rampart_slam` | Rampart Slam | active/direct_damage | frost | single/single_enemy | 16 | 15 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_frostfallen_void_cultist_dual_invocation` | Dual Invocation | active/direct_damage | frost | single/single_enemy | 12 | 14 mana | — | frostbite, 4 ticks | — | — |
| `enemy_skill_frostfallen_wraith_archer_glacial_silence` | Glacial Silence | active/direct_damage | frost | single/single_enemy | 10 | 14 stamina | — | — | silence, 3 ticks | — |
| `enemy_skill_shadow_crypt_darkmantle_tank_vault_press` | Vault Press | active/direct_damage | dark | single/single_enemy | 16 | 15 rage | — | — | — | — |
| `enemy_skill_shadow_crypt_voidcaller_elite_inverted_liturgy` | Inverted Liturgy | active/direct_damage | dark | single/single_enemy | 12 | 15 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_shadow_crypt_void_conduit_faster_shadow` | Faster Than Shadow | active/direct_damage | dark | single/single_enemy | 12 | 14 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_thunder_vanguard_champion_calibration_strike` | Calibration Strike | active/direct_damage | lightning | single/single_enemy | 16 | 15 rage | — | — | — | — |
| `enemy_skill_thunder_orrery_navigator_predicted_arc` | Predicted Arc | active/enemy_debuff | lightning | single/single_enemy | 12 | 14 mana | — | — | — | — |
| `enemy_skill_bone_warden_sentinel_blow` | Sentinel's Blow | active/direct_damage | physical | single/single_enemy | 18 | 20 rage | — | — | — | — |
| `enemy_skill_bone_warden_vigil_stance` | Vigil Stance | active/self_buff | physical | self/self | 24 | 39 rage | — | — | — | — |
| `enemy_skill_bone_warden_empty_vault_slam` | Empty Vault Slam | active/direct_damage | physical | single/single_enemy | 30 | 65 rage | — | bleed, 5 ticks | — | — |
| `enemy_skill_frostbound_tyrant_tyrants_lash` | Tyrant's Lash | active/direct_damage | frost | single/single_enemy | 18 | 20 rage | — | — | stun, 3 ticks | — |
| `enemy_skill_frostbound_tyrant_ice_made_lesson` | Ice Made Lesson | active/enemy_debuff | frost | single/single_enemy | 24 | 39 rage | — | frostbite, 5 ticks | — | — |
| `enemy_skill_frostbound_tyrant_ice_prison` | Ice Prison | active/aoe_damage | frost | aoe/all_enemies | 30 | 65 rage | — | frostbite, 6 ticks | — | — |
| `enemy_skill_arc_sovereign_archivist_arc` | Archivist's Arc | active/direct_damage | lightning | single/single_enemy | 14 | 21 mana | — | — | — | — |
| `enemy_skill_arc_sovereign_storm_charge` | Storm Charge | active/self_buff | lightning | self/self | 20 | 42 mana | — | — | — | — |
| `enemy_skill_arc_sovereign_full_discharge` | Full Discharge | active/aoe_damage | lightning | aoe/all_enemies | 28 | 70 mana | — | — | — | — |
| `enemy_skill_cathedral_choir_wraith_hymn_of_ruin` | Hymn of Ruin | active/direct_damage | holy | single/single_enemy | 12 | 18 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_forsaken_duelist_killing_answer` | Killing Answer | active/direct_damage | dark | single/single_enemy | 16 | 18 stamina | — | bleed, 4 ticks | — | — |
| `enemy_skill_plague_crypt_rotchanter_burial_litany` | Burial Litany | active/direct_damage | dark | single/single_enemy | 12 | 18 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_tempest_drake_arc_dive` | Arc Dive | active/direct_damage | dark | single/single_enemy | 10 | 18 stamina | — | consecration, 3 ticks | — | — |
| `enemy_skill_bone_cathedral_ardent_warden_radiant_vigil` | Radiant Vigil | active/direct_damage | holy | single/single_enemy | 10 | 18 rage | — | consecration, 4 ticks | — | — |
| `enemy_skill_bone_cathedral_resplendent_inquisitor_searing_testimony` | Searing Testimony | active/enemy_debuff | magic | single/single_enemy | 10 | 18 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_bone_cathedral_luminant_acolyte_burning_prayer` | Burning Prayer | active/direct_damage | dark | single/single_enemy | 12 | 18 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_forsaken_halls_revenant_warden_oath_of_iron` | Oath of Iron | active/direct_damage | dark | single/single_enemy | 10 | 18 rage | — | corruption, 4 ticks | — | — |
| `enemy_skill_forsaken_halls_memory_wraith_final_inscription` | Final Inscription | active/enemy_debuff | magic | single/single_enemy | 12 | 18 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_forsaken_halls_void_scribe_caster_mid_incantation` | Mid-Incantation | active/direct_damage | dark | single/single_enemy | 12 | 18 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_plague_crypts_plague_knight_miasma_advance` | Miasma Advance | active/direct_damage | poison | single/single_enemy | 16 | 18 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_plague_crypts_plague_cultist_rotten_benediction` | Rotten Benediction | active/enemy_debuff | dark | single/single_enemy | 12 | 18 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_plague_crypts_miasma_herald_bellows_burst` | Bellows Burst | active/direct_damage | poison | single/single_enemy | 12 | 18 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_hall_sentinel_oath_strike` | Oath Strike | active/direct_damage | physical | single/single_enemy | 18 | 24 rage | 2 (logical) | — | stun, 3 ticks | — |
| `enemy_skill_hall_sentinel_oathbound_stance` | Oathbound Stance | active/self_buff | physical | self/self | 24 | 48 rage | 2 (logical) | — | — | — |
| `enemy_skill_hall_sentinel_guardian_crash` | Guardian Crash | active/aoe_damage | holy | aoe/all_enemies | 30 | 80 rage | 2 (logical) | — | — | — |
| `enemy_skill_forsaken_revenant_cursed_strike` | Cursed Strike | active/direct_damage | dark | single/single_enemy | 18 | 24 rage | 2 (logical) | corruption, 4 ticks | — | — |
| `enemy_skill_forsaken_revenant_oath_made_curse` | Oath Made Curse | active/enemy_debuff | dark | single/single_enemy | 24 | 48 rage | 2 (logical) | — | — | — |
| `enemy_skill_forsaken_revenant_broken_litany` | Broken Litany | active/aoe_damage | dark | aoe/all_enemies | 30 | 80 rage | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_plague_hierophant_contagion_word` | Contagion Word | active/direct_damage | dark | single/single_enemy | 14 | 24 mana | 2 (logical) | — | silence, 4 ticks | — |
| `enemy_skill_plague_hierophant_plague_mark` | Plague Mark | active/enemy_debuff | dark | single/single_enemy | 20 | 48 mana | 2 (logical) | poison, 5 ticks | — | — |
| `enemy_skill_plague_hierophant_rotting_hymn` | Rotting Hymn | active/aoe_damage | dark | aoe/all_enemies | 18 | 80 mana | 2 (logical) | poison, 6 ticks | — | — |
| `enemy_skill_death_knight_sundering_blow` | Sundering Blow | active/direct_damage | dark | single/single_enemy | 16 | 21 rage | — | corruption, 5 ticks | — | — |
| `enemy_skill_banshee_wailer_keening_shriek` | Keening Shriek | active/direct_damage | magic | single/single_enemy | 12 | 21 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_cursed_wraith_coldfire_drain` | Coldfire Drain | active/direct_damage | physical | single/single_enemy | 16 | 21 mana | — | corruption, 5 ticks | — | — |
| `enemy_skill_bone_colossus_ossuary_slam` | Ossuary Slam | active/direct_damage | dark | single/single_enemy | 10 | 21 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_shadow_priest_unholy_utterance` | Unholy Utterance | active/direct_damage | poison | single/single_enemy | 12 | 21 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_lich_apprentice_necrotic_bolt` | Necrotic Bolt | active/direct_damage | magic | single/single_enemy | 10 | 21 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_abomination_fleshstitch_rending_smash` | Rending Smash | active/direct_damage | poison | single/single_enemy | 16 | 21 rage | — | poison, 5 ticks | — | — |
| `enemy_skill_war_golem_march_protocol` | March Protocol | active/direct_damage | dark | single/single_enemy | 10 | 21 rage | — | — | — | — |
| `enemy_skill_plague_wraith_spore_exhale` | Spore Exhale | active/direct_damage | poison | single/single_enemy | 10 | 21 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_dread_necromancer_void_reading` | Void Reading | active/direct_damage | poison | single/single_enemy | 12 | 21 mana | — | corruption, 5 ticks | — | — |
| `enemy_skill_depths_hexkeeper_binding_seal` | Binding Seal | active/direct_damage | poison | single/single_enemy | 12 | 21 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_wastes_blightmaw_spore_crunch` | Spore Crunch | active/direct_damage | physical | single/single_enemy | 16 | 21 stamina | — | poison, 5 ticks | — | — |
| `enemy_skill_forge_cinderhulk_slag_burst` | Slag Burst | active/direct_damage | physical | single/single_enemy | 10 | 21 rage | — | ignite, 4 ticks | — | — |
| `enemy_skill_stormcaller_mage_arc_discharge` | Arc Discharge | active/direct_damage | magic | single/single_enemy | 12 | 21 mana | — | — | — | — |
| `enemy_skill_plague_wastes_bloatguard_tank_miasma_press` | Miasma Press | active/enemy_debuff | poison | single/single_enemy | 10 | 21 rage | — | poison, 4 ticks | — | — |
| `enemy_skill_plague_wastes_plaguecaller_elite_putrid_litany` | Putrid Litany | active/direct_damage | magic | single/single_enemy | 12 | 21 mana | — | poison, 5 ticks | — | — |
| `enemy_skill_plague_wastes_fogcaller_caster_doctrine_exhale` | Doctrine Exhale | active/enemy_debuff | dark | single/single_enemy | 12 | 21 mana | — | poison, 4 ticks | — | — |
| `enemy_skill_shattered_forge_iron_sentinel_heat_slam` | Heat Slam | active/direct_damage | fire | single/single_enemy | 16 | 21 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_shattered_forge_arc_trooper_discharge_stroke` | Discharge Stroke | active/direct_damage | fire | single/single_enemy | 16 | 21 stamina | — | ignite, 4 ticks | — | — |
| `enemy_skill_shattered_forge_arc_magus_ranged_caster_volley_conduit` | Volley Conduit | active/direct_damage | magic | single/single_enemy | 12 | 21 mana | — | — | — | — |
| `enemy_skill_plague_sovereign_dark_bolt` | Dark Bolt | active/direct_damage | magic | single/single_enemy | 14 | 28 mana | 2 (logical) | corruption, 4 ticks | — | — |
| `enemy_skill_plague_sovereign_withering_edict` | Withering Edict | active/enemy_debuff | dark | single/single_enemy | 20 | 57 mana | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_plague_sovereign_plague_curse` | Plague Curse | active/aoe_damage | dark | aoe/all_enemies | 28 | 95 mana | 2 (logical) | poison, 6 ticks | — | — |
| `enemy_skill_pestilent_abomination_miasma_strike` | Miasma Strike | active/direct_damage | poison | single/single_enemy | 12 | 28 rage | 2 (logical) | poison, 4 ticks | — | — |
| `enemy_skill_pestilent_abomination_plague_fortification` | Plague Fortification | active/self_buff | poison | self/self | 18 | 57 rage | 2 (logical) | — | — | — |
| `enemy_skill_pestilent_abomination_plague_burst` | Plague Burst | active/aoe_damage | poison | aoe/all_enemies | 26 | 95 rage | 2 (logical) | poison, 6 ticks | — | — |
| `enemy_skill_forge_colossus_overload_strike` | Overload Strike | active/direct_damage | lightning | single/single_enemy | 18 | 28 rage | 2 (logical) | — | stun, 3 ticks | — |
| `enemy_skill_forge_colossus_heat_frenzy` | Heat Frenzy | active/self_buff | lightning | self/self | 24 | 57 rage | 2 (logical) | — | — | — |
| `enemy_skill_forge_colossus_molten_eruption` | Molten Eruption | active/aoe_damage | lightning | aoe/all_enemies | 30 | 28 rage | 2 (logical) | ignite, 6 ticks | — | — |
| `enemy_skill_lich_overseer_directive_bolt` | Directive Bolt | active/direct_damage | magic | single/single_enemy | 12 | 25 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_abyssal_hydra_sevenfold_venom` | Sevenfold Venom | active/direct_damage | poison | single/single_enemy | 10 | 25 rage | — | poison, 5 ticks | — | — |
| `enemy_skill_void_stalker_null_pounce` | Null Pounce | active/direct_damage | magic | single/single_enemy | 16 | 25 rage | — | corruption, 4 ticks | — | — |
| `enemy_skill_abyss_guardian_hollow_concussion` | Hollow Concussion | active/direct_damage | magic | single/single_enemy | 16 | 25 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_corrupt_cherub_butcher_hymn` | Butcher's Hymn | active/direct_damage | holy | single/single_enemy | 16 | 24 rage | — | consecration, 4 ticks | — | — |
| `enemy_skill_lair_gloommaw_lightswallow` | Lightswallow | active/enemy_debuff | dark | single/single_enemy | 10 | 24 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_sanctum_void_disciple_ward_detonation` | Ward Detonation | active/direct_damage | magic | single/single_enemy | 12 | 25 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_thunderlord_tempest_hammer` | Tempest Hammer | active/direct_damage | physical | single/single_enemy | 16 | 26 rage | — | ignite, 4 ticks | — | — |
| `enemy_skill_corrupted_cathedral_bishop_tank_verdict_strike` | Verdict Strike | active/direct_damage | holy | single/single_enemy | 16 | 26 rage | — | consecration, 4 ticks | — | — |
| `enemy_skill_corrupted_cathedral_choirwraith_elite_sung_lance` | Sung Lance | active/direct_damage | holy | single/single_enemy | 12 | 25 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_corrupted_cathedral_archon_nearboss_judgment_edict` | Judgment Edict | active/direct_damage | holy | single/single_enemy | 12 | 28 mana | — | consecration, 5 ticks | — | — |
| `enemy_skill_corrupted_cathedral_cantor_caster_inverted_verse` | Inverted Verse | active/enemy_debuff | holy | single/single_enemy | 12 | 25 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_corrupted_cathedral_cherub_skirmisher_dark_dart` | Dark Dart | active/direct_damage | dark | single/single_enemy | 10 | 22 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_corrupted_cathedral_priest_support_rite_of_silence` | Rite of Silence | active/direct_damage | magic | single/single_enemy | 12 | 25 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_shadow_lair_voidweaver_caster_dissolution_weave` | Dissolution Weave | active/direct_damage | dark | single/single_enemy | 12 | 25 mana | — | corruption, 5 ticks | — | — |
| `enemy_skill_void_sanctum_voidstone_colossus_fold_crush` | Fold Crush | active/direct_damage | magic | single/single_enemy | 16 | 28 rage | — | — | stun, 2 ticks | — |
| `enemy_skill_void_sanctum_unmaking_disciple_geometry_word` | Geometry Word | active/enemy_debuff | dark | single/single_enemy | 10 | 25 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_void_sanctum_voidwalker_ascendant_erasure_strike` | Erasure Strike | active/direct_damage | magic | single/single_enemy | 10 | 26 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_void_sanctum_unmaker_caster_void_lance` | Void Lance | active/direct_damage | magic | single/single_enemy | 12 | 25 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_void_sanctum_shard_skirmisher_splinter_burst` | Splinter Burst | active/direct_damage | magic | single/single_enemy | 10 | 22 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_void_sanctum_entropy_priest_unwriting_decree` | Unwriting Decree | active/direct_damage | magic | single/single_enemy | 12 | 25 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_void_colossus_void_strike` | Void Strike | active/direct_damage | dark | single/single_enemy | 18 | 33 rage | 2 (logical) | corruption, 4 ticks | — | — |
| `enemy_skill_void_colossus_void_fortification` | Void Fortification | active/self_buff | dark | self/self | 24 | 66 rage | 2 (logical) | — | — | — |
| `enemy_skill_void_colossus_void_collapse` | Void Collapse | active/aoe_damage | dark | aoe/all_enemies | 8 | 22 rage | 3 (logical) | corruption, 6 ticks | — | — |
| `enemy_skill_shadow_titan_shadow_strike` | Shadow Strike | active/direct_damage | dark | single/single_enemy | 12 | 33 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_shadow_titan_eclipse_mantle` | Eclipse Mantle | active/enemy_debuff | dark | single/single_enemy | 18 | 66 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_shadow_titan_shadow_fall` | Shadow Fall | active/aoe_damage | dark | aoe/all_enemies | 26 | 110 stamina | — | corruption, 6 ticks | — | — |
| `enemy_skill_corrupted_seraph_broken_hymn_bolt` | Broken Hymn Bolt | active/direct_damage | magic | single/single_enemy | 14 | 33 mana | 2 (logical) | — | silence, 4 ticks | — |
| `enemy_skill_corrupted_seraph_radiant_corruption` | Radiant Corruption | active/self_buff | magic | self/self | 20 | 66 mana | 2 (logical) | — | — | — |
| `enemy_skill_corrupted_seraph_inverted_blessing` | Inverted Blessing | active/aoe_damage | magic | aoe/all_enemies | 28 | 110 mana | 2 (logical) | consecration, 6 ticks | — | — |
| `enemy_skill_void_herald_heralding_mark` | Heralding Mark | active/enemy_debuff | dark | single/single_enemy | 12 | 29 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_fallen_paladin_judgment_brand` | Judgment Brand | active/direct_damage | holy | single/single_enemy | 16 | 29 rage | — | consecration, 4 ticks | — | — |
| `enemy_skill_void_weaver_reality_fray` | Reality Fray | active/direct_damage | dark | single/single_enemy | 12 | 29 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_bastion_ruinblade_consecrated_ruin` | Consecrated Ruin | active/direct_damage | holy | single/single_enemy | 16 | 23 rage | 2 (logical) | consecration, 4 ticks | — | — |
| `enemy_skill_spire_starseer_fated_strike` | Fated Strike | active/direct_damage | magic | single/single_enemy | 12 | 29 mana | 2 (logical) | — | — | — |
| `enemy_skill_citadel_abyss_watcher_abyssal_mark` | Abyssal Mark | active/enemy_debuff | dark | single/single_enemy | 10 | 29 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_voltaic_horror_overload_strike` | Overload Strike | active/direct_damage | lightning | single/single_enemy | 16 | 23 rage | 2 (logical) | — | — | — |
| `enemy_skill_spectral_colossus_spectral_touch` | Spectral Touch | active/direct_damage | dark | single/single_enemy | 14 | 38 mana | 2 (logical) | — | silence, 4 ticks | — |
| `enemy_skill_spectral_colossus_spectral_incorporeality` | Spectral Incorporeality | active/self_buff | dark | self/self | 20 | 75 mana | 2 (logical) | — | — | — |
| `enemy_skill_spectral_colossus_soul_rake` | Soul Rake | active/direct_damage | dark | single/single_enemy | 28 | 125 mana | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_dread_colossus_deliberate_slam` | Deliberate Slam | active/direct_damage | physical | single/single_enemy | 18 | 38 rage | 2 (logical) | — | stun, 3 ticks | — |
| `enemy_skill_dread_colossus_immovable_stance` | Immovable Stance | active/self_buff | physical | self/self | 24 | 75 rage | 2 (logical) | — | — | — |
| `enemy_skill_dread_colossus_abyssal_crush` | Abyssal Crush | active/direct_damage | physical | single/single_enemy | 30 | 125 rage | 2 (logical) | bleed, 5 ticks | — | — |
| `enemy_skill_soul_devourer_void_consumption` | Void Consumption | active/direct_damage | dark | single/single_enemy | 6 | 32 stamina | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_void_sovereign_soul_draught` | Soul Draught | active/heal | dark | self/self | 16 | 32 rage | — | — | — | — |
| `enemy_skill_eternal_lich_undying_vigil` | Undying Vigil | active/self_buff | dark | self/self | 12 | 32 mana | 2 (logical) | — | — | — |
| `enemy_skill_abyssal_reaver_hatred_made_flesh` | Hatred Made Flesh | active/direct_damage | physical | single/single_enemy | 16 | 32 rage | — | bleed, 5 ticks | — | — |
| `enemy_skill_void_ravager_assembly_strike` | Assembly Strike | active/direct_damage | physical | single/single_enemy | 10 | 32 stamina | 2 (logical) | — | — | — |
| `enemy_skill_throne_starforged_starlight_brand` | Starlight Brand | active/direct_damage | magic | single/single_enemy | 12 | 32 mana | 2 (logical) | consecration, 5 ticks | — | — |
| `enemy_skill_skyforge_titan_orbital_strike` | Orbital Strike | active/direct_damage | lightning | single/single_enemy | 8 | 32 mana | 2 (logical) | — | — | — |
| `enemy_skill_abyssal_emperor_dark_strike` | Emperor's Dark Strike | active/direct_damage | dark | single/single_enemy | 14 | 42 mana | 2 (logical) | — | — | — |
| `enemy_skill_abyssal_emperor_sovereigns_hunger` | Sovereign's Hunger | active/heal | dark | self/self | 20 | 84 mana | 2 (logical) | — | — | — |
| `enemy_skill_abyssal_emperor_abyssal_decree` | Abyssal Decree | active/aoe_damage | dark | aoe/all_enemies | 28 | 140 mana | 2 (logical) | corruption, 6 ticks | — | — |
| `enemy_skill_cosmic_lich_dark_bolt` | Cosmic Dark Bolt | active/direct_damage | dark | single/single_enemy | 14 | 42 mana | 2 (logical) | — | silence, 4 ticks | — |
| `enemy_skill_cosmic_lich_deathless_restoration` | Deathless Restoration | active/heal | dark | self/self | 20 | 84 mana | 2 (logical) | — | — | — |
| `enemy_skill_cosmic_lich_cosmic_curse` | Cosmic Curse | active/aoe_damage | dark | aoe/all_enemies | 28 | 140 mana | 2 (logical) | corruption, 6 ticks | — | — |
| `enemy_skill_bastion_gate_warden_portcullis_crash` | Portcullis Crash | active/direct_damage | physical | single/single_enemy | 16 | 29 rage | 2 (logical) | — | stun, 2 ticks | — |
| `enemy_skill_bastion_crossbow_sentinel_quarrel_true` | Quarrel True | active/direct_damage | physical | single/single_enemy | 10 | 29 stamina | — | — | — | — |
| `enemy_skill_bastion_broken_chaplain_wrong_burning_ray` | Wrong-Burning Ray | active/direct_damage | holy | single/single_enemy | 12 | 29 mana | — | consecration, 4 ticks | — | — |
| `enemy_skill_bastion_hollow_soldier_void_occupancy` | Void Occupancy | active/enemy_debuff | dark | single/single_enemy | 12 | 29 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_bastion_pennon_runner_void_sprint_strike` | Void-Sprint Strike | active/direct_damage | physical | single/single_enemy | 10 | 29 stamina | — | — | — | — |
| `enemy_skill_spire_shard_golem_reclaim_fall` | Reclaim Fall | active/direct_damage | physical | single/single_enemy | 16 | 29 rage | 2 (logical) | — | stun, 2 ticks | — |
| `enemy_skill_spire_nightsky_orderly_catalogued_attention` | Catalogued Attention | active/enemy_debuff | dark | single/single_enemy | 12 | 29 mana | — | corruption, 4 ticks | — | — |
| `enemy_skill_spire_glasssinger_resonant_note` | Resonant Note | active/direct_damage | magic | single/single_enemy | 12 | 29 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_spire_shardfletch_crystal_draw` | Crystal Draw | active/direct_damage | physical | single/single_enemy | 10 | 29 stamina | — | bleed, 4 ticks | — | — |
| `enemy_skill_spire_eclipse_runner_shadow_overtake` | Shadow Overtake | active/direct_damage | dark | single/single_enemy | 10 | 29 stamina | — | corruption, 4 ticks | — | — |
| `enemy_skill_citadel_sigil_keeper_brand_of_unmaking` | Brand of Unmaking | active/enemy_debuff | dark | single/single_enemy | 12 | 29 mana | — | corruption, 8 ticks | — | — |
| `enemy_skill_citadel_abyssal_hound_void_lunge` | Void Lunge | active/direct_damage | physical | single/single_enemy | 10 | 29 stamina | — | bleed, 4 ticks | — | — |
| `enemy_skill_citadel_nameless_courtier_silent_verdict` | Silent Verdict | active/direct_damage | magic | single/single_enemy | 12 | 29 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_citadel_throne_headsman_sentence` | Final Sentence | active/direct_damage | physical | single/single_enemy | 16 | 32 rage | — | bleed, 5 ticks | — | — |
| `enemy_skill_citadel_tide_caller_abyssal_surge` | Abyssal Surge | active/enemy_debuff | dark | single/single_enemy | 12 | 32 mana | 2 (logical) | corruption, 5 ticks | — | — |
| `enemy_skill_throne_architect_weight_of_ages` | Weight of Ages | active/direct_damage | physical | single/single_enemy | 16 | 32 rage | 2 (logical) | — | stun, 2 ticks | — |
| `enemy_skill_throne_null_priest_unmaking` | Unmaking | active/direct_damage | dark | single/single_enemy | 12 | 32 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_throne_cosmic_herald_pronouncement` | Pronouncement | active/direct_damage | lightning | single/single_enemy | 12 | 32 mana | — | — | — | — |
| `enemy_skill_throne_supernal_scribe_future_written` | Future Written | active/direct_damage | magic | single/single_enemy | 12 | 32 mana | — | — | silence, 3 ticks | — |
| `enemy_skill_throne_nebula_stalker_primal_strike` | Primal Strike | active/direct_damage | physical | single/single_enemy | 10 | 32 stamina | 7 (logical) | bleed, 5 ticks | — | — |
| `enemy_skill_throne_light_eater_consumption` | Consumption | active/direct_damage | dark | single/single_enemy | 16 | 32 rage | — | corruption, 5 ticks | — | — |

## Interpretation notes

- `cooldown_ticks` is the authoritative runtime tick field in combat; seconds are present only on a subset of records.
- `telegraph_ticks` and `telegraph_clock` are not interchangeable with UI animation length. Enemy action scheduling decides whether to use authored ticks or boss warning override.
- `params`, `rank_unlocks`, `applies_dot`, `applies_control`, `summon_system` and tags carry important mechanics omitted by a name-only list. This index surfaces the most reusable top-level fields; inspect the original JSON record for exact rank-specific parameters.
- 24 passive definitions have no cooldown/resource cost; 360 active definitions carry both fields.
