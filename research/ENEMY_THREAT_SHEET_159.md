# Enemy threat sheet — 159 enemies / 203 ability links

Дата: 2026-12-27  
Источник: `assets/ci/content_snapshot.json`; exact lookup by `enemy.abilities[] -> skills[].id`.

- Enemies: 159.
- Ability references: 203.
- Unique ability IDs: 203; unresolved: 0.
- Enemy skill effects: direct_damage: 192, aoe_damage: 55, self_buff: 49, enemy_debuff: 39, passive: 24, heal: 12, summon: 10, summon_command: 3 (all catalog); for enemy-linked subset: direct_damage: 142, enemy_debuff: 25, self_buff: 13, aoe_damage: 19, heal: 4.
- Enemy-linked skills with authored telegraph: 67; no authored telegraph: 136.
- Boss-tagged enemy records: 26; boss encounter profiles: 22; tagged bosses without a profile: lich_overseer, void_sovereign, eternal_lich, thunderlord, skyforge_titan.

| Enemy ID | Name | Tier | Role metadata | Ability → skill summary |
|---|---|---:|---|---|
| `slime_green` | Green Slime | 1 | simple | Dissolution Spit [direct_damage/poison; no authored warning; damage_multiplier=1.2; DoT=poison] |
| `slime_acidic` | Acidic Slime | 1 | debuff | Corrosive Seep [enemy_debuff/poison; no authored warning; armor_multiplier=0.7, duration_ticks=8; DoT=poison] |
| `rat_giant` | Giant Rat | 1 | aggressive | Ravenous Bite [direct_damage/physical; no authored warning; damage_multiplier=1.35; DoT=bleed] |
| `bat_cave` | Cave Bat | 1 | ranged_harass | Dive Strike [direct_damage/physical; no authored warning; damage_multiplier=0.94] |
| `spider_cave` | Cave Spider | 1 | aggressive | Binding Bite [enemy_debuff/poison; no authored warning; duration_ticks=4, speed_multiplier=0.8; DoT=poison] |
| `rat_king_boss` | Rat King | 1 | boss | Knotted Tail Strike [direct_damage/physical; 2t warning; damage_multiplier=0.9; stun]; Warren Roar [self_buff/physical; 2t warning; duration_ticks=8, speed_multiplier=1.3]; Twelve-Fanged Feast [direct_damage/physical; 2t warning; damage_multiplier=1.7; DoT=bleed] |
| `gauntlet_matriarch` | Gauntlet Matriarch | 1 | boss | Chitin Slash [direct_damage/poison; 2t warning; damage_multiplier=1.25]; Matriarch's Snare [enemy_debuff/poison; 2t warning; duration_ticks=8, speed_multiplier=0.65]; Venom Flood [aoe_damage/poison; 2t warning; damage_multiplier=1.55; DoT=poison] |
| `slime_sovereign` | Slime Sovereign | 1 | boss | Corrosive Lash [direct_damage/poison; 2t warning; damage_multiplier=1.25]; Absorbed Memory [heal/poison; 2t warning; heal_ratio=0.05]; Memory Pulse [aoe_damage/poison; 2t warning; damage_multiplier=1.65; DoT=poison] |
| `skeleton_warrior` | Skeleton Warrior | 2 | aggressive | Drill Strike [direct_damage/physical; no authored warning; damage_multiplier=1.3; DoT=bleed] |
| `skeleton_archer` | Skeleton Archer | 2 | ranged_focus | Marrow Shot [direct_damage/physical; no authored warning; damage_multiplier=1.35; DoT=bleed] |
| `zombie_shambler` | Shambling Zombie | 2 | slow_brute | Ravenous Lunge [direct_damage/physical; no authored warning; damage_multiplier=1.28] |
| `ghost_haunt` | Haunting Ghost | 2 | ranged_focus | Grief Channel [direct_damage/dark; no authored warning; damage_multiplier=0.65; silence] |
| `skeleton_mage` | Skeleton Mage | 2 | support_caster | Stolen Fire [direct_damage/dark; no authored warning; damage_multiplier=1.38] |
| `zombie_brute` | Zombie Brute | 2 | slow_brute | Dead Weight [direct_damage/physical; no authored warning; damage_multiplier=0.75; stun] |
| `bone_sovereign` | Bone Sovereign | 2 | boss | Levy Strike [direct_damage/physical; 2t warning; damage_multiplier=0.9; stun]; Throne Edict [self_buff/physical; 2t warning; attack_multiplier=1.5, duration_ticks=8]; Throne Collapse [aoe_damage/physical; 2t warning; damage_multiplier=1.65; DoT=bleed] |
| `drowned_warden` | Drowned Warden | 2 | boss | Cold Passage [direct_damage/dark; 2t warning; damage_multiplier=0.8; silence]; Hall Binding [enemy_debuff/dark; 2t warning; attack_multiplier=0.7, duration_ticks=10]; Flood Surge [aoe_damage/dark; 2t warning; damage_multiplier=1.7; DoT=corruption] |
| `skeleton_captain` | Skeleton Captain | 4 | leader, aggressive | Condemned Order [direct_damage/dark; no authored warning; damage_multiplier=0.75; stun] |
| `ghoul_stalker` | Ghoul Stalker | 4 | assassin | Lunge and Rake [direct_damage/physical; no authored warning; damage_multiplier=1.4; DoT=poison] |
| `cultist_priest` | Cultist Priest | 4 | healer, support_caster | Forbidden Hymn [direct_damage/magic; no authored warning; damage_multiplier=1.3; DoT=corruption] |
| `bone_warden` | Bone Warden | 3 | boss | Sentinel's Blow [direct_damage/physical; no authored warning; damage_multiplier=1.3]; Vigil Stance [self_buff/physical; no authored warning; armor_multiplier=1.5, duration_ticks=10]; Empty Vault Slam [direct_damage/physical; no authored warning; damage_multiplier=1.85; DoT=bleed] |
| `frostbound_tyrant` | Frostbound Tyrant | 3 | boss | Tyrant's Lash [direct_damage/frost; no authored warning; damage_multiplier=0.9; stun]; Ice Made Lesson [enemy_debuff/frost; no authored warning; duration_ticks=10, speed_multiplier=0.6; DoT=frostbite]; Ice Prison [aoe_damage/frost; no authored warning; damage_multiplier=1.3; DoT=frostbite] |
| `death_knight` | Death Knight | 5 | leader, aggressive | Sundering Blow [direct_damage/dark; no authored warning; damage_multiplier=1.55; DoT=corruption] |
| `banshee_wailer` | Banshee Wailer | 4 | ranged_focus, debuff | Keening Shriek [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `cursed_wraith` | Cursed Wraith | 4 | ranged_focus, debuff | Coldfire Drain [direct_damage/physical; no authored warning; damage_multiplier=1.5; DoT=corruption] |
| `bone_colossus` | Bone Colossus | 5 | slow_brute, defensive | Ossuary Slam [direct_damage/dark; no authored warning; damage_multiplier=0.75; stun] |
| `shadow_priest` | Shadow Priest | 5 | healer, support_caster | Unholy Utterance [direct_damage/poison; no authored warning; damage_multiplier=0.65; silence] |
| `hall_sentinel` | Hall Sentinel | 4 | boss | Oath Strike [direct_damage/physical; 2t warning; damage_multiplier=0.9; stun]; Oathbound Stance [self_buff/physical; 2t warning; attack_multiplier=1.5, duration_ticks=10]; Guardian Crash [aoe_damage/holy; 2t warning; damage_multiplier=2] |
| `forsaken_revenant` | Forsaken Revenant | 4 | boss | Cursed Strike [direct_damage/dark; 2t warning; damage_multiplier=1.079; DoT=corruption]; Oath Made Curse [enemy_debuff/dark; 2t warning; duration_ticks=10, evasion_multiplier=0.6, speed_multiplier=0.6]; Broken Litany [aoe_damage/dark; 2t warning; damage_multiplier=1.65; DoT=corruption] |
| `plague_hierophant` | Plague Hierophant | 4 | boss | Contagion Word [direct_damage/dark; 2t warning; damage_multiplier=0.8; silence]; Plague Mark [enemy_debuff/dark; 2t warning; block_multiplier=0.55, duration_ticks=10, energy_shield_multiplier=0.55, evasion_multiplier=0.55, speed_multiplier=0.55; DoT=poison]; Rotting Hymn [aoe_damage/dark; 2t warning; damage_multiplier=1.6; DoT=poison] |
| `lich_apprentice` | Lich Apprentice | 5 | support_caster | Necrotic Bolt [direct_damage/magic; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `abomination_fleshstitch` | Fleshstitch Abomination | 5 | slow_brute | Rending Smash [direct_damage/poison; no authored warning; damage_multiplier=1.5; DoT=poison] |
| `lich_overseer` | Lich Overseer | 5 | boss | Directive Bolt [direct_damage/magic; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `war_golem` | War Golem | 5 | slow_brute, defensive | March Protocol [direct_damage/dark; no authored warning; damage_multiplier=1.45] |
| `plague_wraith` | Plague Wraith | 5 | debuff, assassin | Spore Exhale [direct_damage/poison; no authored warning; damage_multiplier=1.3; DoT=poison] |
| `dread_necromancer` | Dread Necromancer | 5 | healer, support_caster | Void Reading [direct_damage/poison; no authored warning; damage_multiplier=1.4; DoT=corruption] |
| `plague_sovereign` | Plague Sovereign | 5 | boss | Dark Bolt [direct_damage/magic; 2t warning; damage_multiplier=1.35; DoT=corruption]; Withering Edict [enemy_debuff/dark; 2t warning; duration_ticks=10, evasion_multiplier=0.6; DoT=corruption]; Plague Curse [aoe_damage/dark; 2t warning; damage_multiplier=1.46; DoT=poison] |
| `pestilent_abomination` | Pestilent Abomination | 5 | boss | Miasma Strike [direct_damage/poison; 2t warning; damage_multiplier=1.35; DoT=poison]; Plague Fortification [self_buff/poison; 2t warning; attack_multiplier=1.25, duration_ticks=10]; Plague Burst [aoe_damage/poison; 2t warning; damage_multiplier=1.75; DoT=poison] |
| `forge_colossus` | Forge Colossus | 5 | boss | Overload Strike [direct_damage/lightning; 2t warning; damage_multiplier=0.9; stun]; Heat Frenzy [self_buff/lightning; 2t warning; attack_multiplier=1.3, duration_ticks=8, speed_multiplier=1.3]; Molten Eruption [aoe_damage/lightning; 2t warning; damage_multiplier=1.8; DoT=ignite] |
| `void_colossus` | Void Colossus | 6 | boss | Void Strike [direct_damage/dark; 2t warning; damage_multiplier=1.35; DoT=corruption]; Void Fortification [self_buff/dark; 2t warning; attack_multiplier=1.2, duration_ticks=10]; Void Collapse [aoe_damage/dark; 3t warning; damage_multiplier=1.9; DoT=corruption] |
| `abyssal_hydra` | Abyssal Hydra | 5 | aggressive, enraged | Sevenfold Venom [direct_damage/poison; no authored warning; damage_multiplier=1.4; DoT=poison] |
| `shadow_titan` | Shadow Titan | 6 | defensive, boss | Shadow Strike [direct_damage/dark; no authored warning; damage_multiplier=1.18; DoT=corruption]; Eclipse Mantle [enemy_debuff/dark; no authored warning; duration_ticks=8, speed_multiplier=0.6; DoT=corruption]; Shadow Fall [aoe_damage/dark; no authored warning; damage_multiplier=1.17; DoT=corruption] |
| `corrupted_seraph` | Corrupted Seraph | 6 | boss | Broken Hymn Bolt [direct_damage/magic; 2t warning; damage_multiplier=0.8; silence]; Radiant Corruption [self_buff/magic; 2t warning; duration_ticks=8, speed_multiplier=1.35]; Inverted Blessing [aoe_damage/magic; 2t warning; damage_multiplier=1.8; DoT=consecration] |
| `void_herald` | Void Herald | 7 | support_caster, debuff | Heralding Mark [enemy_debuff/dark; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=corruption] |
| `spectral_colossus` | Spectral Colossus | 7 | boss | Spectral Touch [direct_damage/dark; 2t warning; damage_multiplier=0.8; silence]; Spectral Incorporeality [self_buff/dark; 2t warning; armor_multiplier=1.6, duration_ticks=8]; Soul Rake [direct_damage/dark; 2t warning; damage_multiplier=2.05; DoT=corruption] |
| `fallen_paladin` | Fallen Paladin | 7 | aggressive, enraged | Judgment Brand [direct_damage/holy; no authored warning; damage_multiplier=1.45; DoT=consecration] |
| `void_weaver` | Void Weaver | 7 | support_caster, debuff | Reality Fray [direct_damage/dark; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `dread_colossus` | Dread Colossus | 7 | boss | Deliberate Slam [direct_damage/physical; 2t warning; damage_multiplier=0.9; stun]; Immovable Stance [self_buff/physical; 2t warning; armor_multiplier=1.5, duration_ticks=8, speed_multiplier=1.2]; Abyssal Crush [direct_damage/physical; 2t warning; damage_multiplier=1.85; DoT=bleed] |
| `abyssal_emperor` | Abyssal Emperor | 8 | boss | Emperor's Dark Strike [direct_damage/dark; 2t warning; damage_multiplier=1.35]; Sovereign's Hunger [heal/dark; 2t warning; heal_ratio=0.1]; Abyssal Decree [aoe_damage/dark; 2t warning; damage_multiplier=1.7; DoT=corruption] |
| `soul_devourer` | Soul Devourer | 8 | assassin, aggressive | Void Consumption [direct_damage/dark; 2t warning; damage_multiplier=1.4; DoT=corruption] |
| `cosmic_lich` | Cosmic Lich | 8 | boss | Cosmic Dark Bolt [direct_damage/dark; 2t warning; damage_multiplier=0.8; silence]; Deathless Restoration [heal/dark; 2t warning; heal_ratio=0.025]; Cosmic Curse [aoe_damage/dark; 2t warning; damage_multiplier=1.65; DoT=corruption] |
| `void_sovereign` | Void Sovereign | 8 | boss | Soul Draught [heal/dark; no authored warning; heal_ratio=0.03] |
| `eternal_lich` | Eternal Lich | 8 | boss | Undying Vigil [self_buff/dark; 2t warning; armor_multiplier=1.45, duration_ticks=8] |
| `void_stalker` | Void Stalker | 6 | assassin, aggressive | Null Pounce [direct_damage/magic; no authored warning; damage_multiplier=1.5; DoT=corruption] |
| `abyss_guardian` | Abyss Guardian | 6 | defensive, slow_brute | Hollow Concussion [direct_damage/magic; no authored warning; damage_multiplier=0.75; stun] |
| `abyssal_reaver` | Abyssal Reaver | 8 | aggressive, enraged | Hatred Made Flesh [direct_damage/physical; no authored warning; damage_multiplier=1.55; DoT=bleed] |
| `void_ravager` | Void Ravager | 8 | slow_brute, defensive | Assembly Strike [direct_damage/physical; 2t warning; damage_multiplier=1.45] |
| `rat_moldfang` | Moldfang Scavenger | 1 | aggressive | Septic Bite [direct_damage/poison; no authored warning; damage_multiplier=1; DoT=poison] |
| `gauntlet_webspinner` | Gauntlet Webspinner | 1 | aggressive, debuff | Web Snare [enemy_debuff/poison; no authored warning; duration_ticks=4, speed_multiplier=0.75; DoT=poison] |
| `slime_tarspawn` | Tarspawn Slime | 1 | debuff | Tar Dissolution [direct_damage/poison; no authored warning; damage_multiplier=1.25; DoT=poison] |
| `crypt_lantern_guard` | Crypt Lantern Guard | 2 | aggressive, defensive | Cold Vigil [direct_damage/holy; no authored warning; damage_multiplier=1.3; DoT=consecration] |
| `catacomb_drownsworn` | Drownsworn Remnant | 2 | ranged_harass | Mist Strike [direct_damage/frost; no authored warning; damage_multiplier=1.25; DoT=frostbite] |
| `keep_rimebound_thrall` | Rimebound Thrall | 3 | aggressive | Glacial Strike [direct_damage/frost; no authored warning; damage_multiplier=1.4; DoT=frostbite] |
| `shadow_crypt_umbra` | Umbra Archivist | 3 | ranged_harass, debuff | Whispered Sentence [direct_damage/dark; no authored warning; damage_multiplier=0.65; silence] |
| `cathedral_choir_wraith` | Choir Wraith | 4 | ranged_harass | Hymn of Ruin [direct_damage/holy; no authored warning; damage_multiplier=1.35; DoT=consecration] |
| `forsaken_duelist` | Forsaken Duelist | 4 | aggressive | Killing Answer [direct_damage/dark; no authored warning; damage_multiplier=1.5; DoT=bleed] |
| `plague_crypt_rotchanter` | Rotchanter | 4 | debuff, ranged_harass | Burial Litany [direct_damage/dark; no authored warning; damage_multiplier=1.3; DoT=poison] |
| `depths_hexkeeper` | Hexkeeper Jailer | 5 | debuff, ranged_harass | Binding Seal [direct_damage/poison; no authored warning; damage_multiplier=0.65; silence] |
| `wastes_blightmaw` | Blightmaw | 5 | slow_brute, aggressive | Spore Crunch [direct_damage/physical; no authored warning; damage_multiplier=1.5; DoT=poison] |
| `forge_cinderhulk` | Cinderhulk | 5 | slow_brute, defensive | Slag Burst [direct_damage/physical; no authored warning; damage_multiplier=1.161; DoT=ignite] |
| `corrupt_cherub` | Blighted Cherub | 6 | assassin, aggressive | Butcher's Hymn [direct_damage/holy; no authored warning; damage_multiplier=1.305; DoT=consecration] |
| `lair_gloommaw` | Gloommaw | 6 | aggressive, assassin | Lightswallow [enemy_debuff/dark; no authored warning; duration_ticks=8, speed_multiplier=0.65; DoT=corruption] |
| `sanctum_void_disciple` | Void Disciple | 6 | defensive, ranged_harass | Ward Detonation [direct_damage/magic; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `bastion_ruinblade` | Ruinblade Templar | 7 | aggressive | Consecrated Ruin [direct_damage/holy; 2t warning; damage_multiplier=1.4; DoT=consecration] |
| `spire_starseer` | Starseer of the Spire | 7 | ranged_harass, debuff | Fated Strike [direct_damage/magic; 2t warning; damage_multiplier=1.45] |
| `citadel_abyss_watcher` | Abyss Watcher | 7 | ranged_harass, defensive | Abyssal Mark [enemy_debuff/dark; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=corruption] |
| `throne_starforged` | Starforged Attendant | 8 | ranged_harass, assassin | Starlight Brand [direct_damage/magic; 2t warning; damage_multiplier=1.35; DoT=consecration] |
| `storm_wisp` | Void Wisp | 3 | ranged_harass, skirmisher | Soundless Arc [direct_damage/dark; no authored warning; damage_multiplier=1.3] |
| `tempest_drake` | Tempest Drake | 4 | flanker, ranged_harass | Arc Dive [direct_damage/dark; no authored warning; damage_multiplier=1.45; DoT=consecration] |
| `stormcaller_mage` | Stormcaller Mage | 5 | ranged_harass, support_caster | Arc Discharge [direct_damage/magic; no authored warning; damage_multiplier=1.4] |
| `thunderlord` | Thunderlord | 5 | boss | Tempest Hammer [direct_damage/physical; no authored warning; damage_multiplier=1.55; DoT=ignite] |
| `voltaic_horror` | Voltaic Horror | 7 | berserker, ranged_harass | Overload Strike [direct_damage/lightning; 2t warning; damage_multiplier=1.55] |
| `skyforge_titan` | Skyforge Titan | 8 | boss | Orbital Strike [direct_damage/lightning; 2t warning; damage_multiplier=1.5] |
| `vat_crawler` | Vat Crawler | 2 | aggressive | Reagent Burst [direct_damage/physical; no authored warning; damage_multiplier=1.12] |
| `slag_amalgam` | Slag Amalgam | 2 | slow_brute | Furnace Slam [direct_damage/fire; no authored warning; damage_multiplier=1.36; DoT=ignite] |
| `fume_wraith` | Fume Wraith | 2 | ranged_focus | Dissolving Drift [direct_damage/poison; no authored warning; damage_multiplier=1.28; DoT=poison] |
| `alembic_sentinel` | Alembic Sentinel | 2 | aggressive, defensive | Chamber Sweep [direct_damage/physical; no authored warning; damage_multiplier=1.33] |
| `calcified_brute` | Calcified Brute | 2 | slow_brute | Cliff Fall [direct_damage/physical; no authored warning; damage_multiplier=0.75; stun] |
| `acid_thrall` | Acid Thrall | 2 | ranged_harass | Formula Still Running [direct_damage/poison; no authored warning; damage_multiplier=1.3; DoT=poison] |
| `wreckage_prime_homunculus` | Prime Homunculus | 2 | boss | Reagent Spike [direct_damage/poison; 2t warning; damage_multiplier=1.32; DoT=poison]; Lab Override [self_buff/poison; 2t warning; attack_multiplier=1.45, duration_ticks=9]; Vat Rupture [aoe_damage/poison; 2t warning; damage_multiplier=1.6; DoT=poison] |
| `spire_sentry_golem` | Spire Sentry Golem | 3 | defensive, aggressive | Corridor Sweep [direct_damage/lightning; no authored warning; damage_multiplier=0.75; stun] |
| `arc_hound` | Arc Hound | 3 | assassin | Spine Burst [direct_damage/lightning; no authored warning; damage_multiplier=1.35] |
| `storm_conduit` | Storm Conduit | 3 | ranged_harass, debuff | Relay Bolt [direct_damage/lightning; no authored warning; damage_multiplier=1.25] |
| `voltaic_warden` | Voltaic Warden | 3 | defensive, aggressive | Charge Release [direct_damage/frost; no authored warning; damage_multiplier=1.55] |
| `fulgurant_lens` | Fulgurant Lens | 3 | ranged_focus, debuff | Focused Arc [direct_damage/lightning; no authored warning; damage_multiplier=1.35] |
| `arc_sovereign` | Arc Sovereign | 3 | boss | Archivist's Arc [direct_damage/lightning; no authored warning; damage_multiplier=1.3]; Storm Charge [self_buff/lightning; no authored warning; attack_multiplier=1.55, duration_ticks=8]; Full Discharge [aoe_damage/lightning; no authored warning; damage_multiplier=1.44] |
| `rat_nest_packrat_brute` | Packrat Brute | 1 | slow_brute, defensive | Crushing Smash [direct_damage/physical; no authored warning; damage_multiplier=0.75; stun] |
| `rat_nest_pup_swarmer` | Rat Pup | 1 | aggressive | Litter Rush [aoe_damage/physical; no authored warning; damage_multiplier=1.1] |
| `gauntlet_ironbound_sentinel` | Ironbound Sentinel | 1 | aggressive, slow_brute | March Strike [direct_damage/physical; no authored warning; damage_multiplier=1.3] |
| `slime_pits_spitter_caster` | Acid Spitter | 1 | ranged_focus, debuff | Acid Volley [direct_damage/poison; no authored warning; damage_multiplier=1.25; DoT=poison] |
| `crypt_bone_whisper` | Bone Whisper | 2 | aggressive, skirmisher | Niche Dart [direct_damage/dark; no authored warning; damage_multiplier=0.65; silence] |
| `catacomb_ironwarden_guard` | Ironwarden Guard | 2 | slow_brute, defensive, aggressive | Still Water Swing [direct_damage/frost; no authored warning; damage_multiplier=1.38; DoT=frostbite] |
| `wreckage_aether_conduit` | Aether Conduit | 2 | support_caster, ranged_focus | Relay Burst [direct_damage/magic; no authored warning; damage_multiplier=1.35] |
| `frostfallen_glacial_sentinel` | Glacial Sentinel | 3 | defensive, slow_brute | Rampart Slam [direct_damage/frost; no authored warning; damage_multiplier=0.75; stun] |
| `frostfallen_void_cultist` | Void Cultist | 3 | support_caster, aggressive | Dual Invocation [direct_damage/frost; no authored warning; damage_multiplier=1.3; DoT=frostbite] |
| `frostfallen_wraith_archer` | Wraith Archer | 3 | ranged_harass, debuff | Glacial Silence [direct_damage/frost; no authored warning; damage_multiplier=0.65; silence] |
| `shadow_crypt_darkmantle_tank` | Darkmantle Guardian | 3 | defensive, slow_brute | Vault Press [direct_damage/dark; no authored warning; damage_multiplier=1.45] |
| `shadow_crypt_voidcaller_elite` | Voidcaller Apostate | 3 | ranged_harass, debuff | Inverted Liturgy [direct_damage/dark; no authored warning; damage_multiplier=1.3; DoT=corruption] |
| `shadow_crypt_void_conduit` | Void Conduit | 3 | ranged_harass, debuff | Faster Than Shadow [direct_damage/dark; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `thunder_vanguard_champion` | Vanguard Champion | 3 | defensive, aggressive | Calibration Strike [direct_damage/lightning; no authored warning; damage_multiplier=1.25] |
| `thunder_orrery_navigator` | Orrery Navigator | 3 | ranged_harass, debuff | Predicted Arc [enemy_debuff/lightning; no authored warning; duration_ticks=8, speed_multiplier=0.7] |
| `bone_cathedral_ardent_warden` | Ardent Warden | 4 | slow_brute, defensive | Radiant Vigil [direct_damage/holy; no authored warning; damage_multiplier=1.3; DoT=consecration] |
| `bone_cathedral_resplendent_inquisitor` | Resplendent Inquisitor | 4 | ranged_harass, debuff, elite | Searing Testimony [enemy_debuff/magic; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=consecration] |
| `bone_cathedral_luminant_acolyte` | Luminant Acolyte | 4 | ranged_harass, ranged_focus | Burning Prayer [direct_damage/dark; no authored warning; damage_multiplier=1.25; DoT=consecration] |
| `forsaken_halls_revenant_warden` | Revenant Warden | 4 | slow_brute, defensive | Oath of Iron [direct_damage/dark; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `forsaken_halls_memory_wraith` | Memory Wraith | 4 | ranged_harass, debuff | Final Inscription [enemy_debuff/magic; no authored warning; duration_ticks=8, speed_multiplier=0.65; DoT=corruption] |
| `forsaken_halls_void_scribe_caster` | Void Scribe | 4 | ranged_harass, debuff | Mid-Incantation [direct_damage/dark; no authored warning; damage_multiplier=0.65; silence] |
| `plague_crypts_plague_knight` | Plague Knight | 4 | slow_brute, defensive | Miasma Advance [direct_damage/poison; no authored warning; damage_multiplier=0.75; stun] |
| `plague_crypts_plague_cultist` | Plague Cultist | 4 | debuff, support_caster | Rotten Benediction [enemy_debuff/dark; no authored warning; armor_multiplier=0.7, duration_ticks=8; DoT=poison] |
| `plague_crypts_miasma_herald` | Miasma Herald | 4 | ranged_harass, ranged_focus | Bellows Burst [direct_damage/poison; no authored warning; damage_multiplier=1.4; DoT=poison] |
| `plague_wastes_bloatguard_tank` | Bloatguard | 5 | slow_brute, defensive, aggressive | Miasma Press [enemy_debuff/poison; no authored warning; duration_ticks=8, speed_multiplier=0.65; DoT=poison] |
| `plague_wastes_plaguecaller_elite` | Plaguecaller | 5 | support_caster, ranged_harass, elite, debuff | Putrid Litany [direct_damage/magic; no authored warning; damage_multiplier=1.35; DoT=poison] |
| `plague_wastes_fogcaller_caster` | Fogcaller | 5 | ranged_harass, ranged_focus | Doctrine Exhale [enemy_debuff/dark; no authored warning; duration_ticks=8, evasion_multiplier=0.65; DoT=poison] |
| `shattered_forge_iron_sentinel` | Iron Sentinel | 5 | slow_brute, defensive | Heat Slam [direct_damage/fire; no authored warning; damage_multiplier=0.75; stun] |
| `shattered_forge_arc_trooper` | Arc Trooper | 5 | aggressive, elite | Discharge Stroke [direct_damage/fire; no authored warning; damage_multiplier=1.45; DoT=ignite] |
| `shattered_forge_arc_magus_ranged_caster` | Arc-Magus Artificer | 5 | ranged_focus, ranged_harass | Volley Conduit [direct_damage/magic; no authored warning; damage_multiplier=1.4] |
| `corrupted_cathedral_bishop_tank` | Desecrated Bishop | 6 | slow_brute, defensive | Verdict Strike [direct_damage/holy; no authored warning; damage_multiplier=1.5; DoT=consecration] |
| `corrupted_cathedral_choirwraith_elite` | Choir Wraith | 6 | ranged_harass, debuff, elite | Sung Lance [direct_damage/holy; no authored warning; damage_multiplier=1.35; DoT=consecration] |
| `corrupted_cathedral_archon_nearboss` | Desecrated Archon | 6 | support_caster, debuff, elite, defensive | Judgment Edict [direct_damage/holy; no authored warning; damage_multiplier=1.4; DoT=consecration] |
| `corrupted_cathedral_cantor_caster` | Corrupted Cantor | 6 | ranged_harass, support_caster | Inverted Verse [enemy_debuff/holy; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=consecration] |
| `corrupted_cathedral_cherub_skirmisher` | Twisted Cherub-Flock | 6 | aggressive, assassin | Dark Dart [direct_damage/dark; no authored warning; damage_multiplier=1.3; DoT=corruption] |
| `corrupted_cathedral_priest_support` | Desecration Priest | 6 | support_caster, debuff | Rite of Silence [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `shadow_lair_voidweaver_caster` | Void Weaver | 6 | ranged_focus, debuff | Dissolution Weave [direct_damage/dark; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `void_sanctum_voidstone_colossus` | Voidstone Colossus | 6 | slow_brute, defensive | Fold Crush [direct_damage/magic; no authored warning; damage_multiplier=0.75; stun] |
| `void_sanctum_unmaking_disciple` | Unmaking Disciple | 6 | support_caster, debuff, ranged_harass | Geometry Word [enemy_debuff/dark; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=corruption] |
| `void_sanctum_voidwalker_ascendant` | Voidwalker Ascendant | 6 | aggressive, elite, ranged_focus | Erasure Strike [direct_damage/magic; no authored warning; damage_multiplier=1.4; DoT=corruption] |
| `void_sanctum_unmaker_caster` | Void Unmaker | 6 | ranged_focus, support_caster | Void Lance [direct_damage/magic; no authored warning; damage_multiplier=1.35; DoT=corruption] |
| `void_sanctum_shard_skirmisher` | Void Shard Flock | 6 | aggressive, assassin | Splinter Burst [direct_damage/magic; no authored warning; damage_multiplier=1.3; DoT=corruption] |
| `void_sanctum_entropy_priest` | Entropy Priest | 6 | support_caster, debuff | Unwriting Decree [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `bastion_gate_warden` | Gate Warden | 7 | tank_anchor | Portcullis Crash [direct_damage/physical; 2t warning; damage_multiplier=0.75; stun] |
| `bastion_crossbow_sentinel` | Crossbow Sentinel | 7 | ranged_harass | Quarrel True [direct_damage/physical; no authored warning; damage_multiplier=1.38] |
| `bastion_broken_chaplain` | Broken-Vow Chaplain | 7 | support_caster | Wrong-Burning Ray [direct_damage/holy; no authored warning; damage_multiplier=1.32; DoT=consecration] |
| `bastion_hollow_soldier` | Hollow Soldier | 7 | aggressive | Void Occupancy [enemy_debuff/dark; no authored warning; armor_multiplier=0.65, duration_ticks=8; DoT=corruption] |
| `bastion_pennon_runner` | Pennon Runner | 7 | swarm_skirmisher | Void-Sprint Strike [direct_damage/physical; no authored warning; damage_multiplier=1.35] |
| `spire_shard_golem` | Shard Golem of the Spire | 7 | tank_anchor | Reclaim Fall [direct_damage/physical; 2t warning; damage_multiplier=0.75; stun] |
| `spire_nightsky_orderly` | Nightsky Orderly | 7 | support_caster | Catalogued Attention [enemy_debuff/dark; no authored warning; duration_ticks=8, speed_multiplier=0.65; DoT=corruption] |
| `spire_glasssinger` | Glass-Throated Singer | 7 | ranged_harass | Resonant Note [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `spire_shardfletch` | Shardfletch | 7 | ranged_harass | Crystal Draw [direct_damage/physical; no authored warning; damage_multiplier=1; DoT=bleed] |
| `spire_eclipse_runner` | Eclipse Runner | 7 | swarm_skirmisher | Shadow Overtake [direct_damage/dark; no authored warning; damage_multiplier=1.32; DoT=corruption] |
| `citadel_sigil_keeper` | Sigil Keeper | 7 | ranged_harass, support_caster | Brand of Unmaking [enemy_debuff/dark; no authored warning; armor_multiplier=0.6, duration_ticks=8; DoT=corruption] |
| `citadel_abyssal_hound` | Abyssal Hound | 7 | aggressive, swarm_skirmisher | Void Lunge [direct_damage/physical; no authored warning; damage_multiplier=1.4; DoT=bleed] |
| `citadel_nameless_courtier` | Nameless Courtier | 7 | support_caster | Silent Verdict [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `citadel_throne_headsman` | Throne Headsman | 8 | tank_anchor, aggressive | Final Sentence [direct_damage/physical; no authored warning; damage_multiplier=1.65; DoT=bleed] |
| `citadel_tide_caller` | Abyssal Tide Caller | 8 | ranged_harass, support_caster | Abyssal Surge [enemy_debuff/dark; 2t warning; armor_multiplier=0.6, duration_ticks=8; DoT=corruption] |
| `throne_architect` | Throne Architect | 8 | tank_anchor | Weight of Ages [direct_damage/physical; 2t warning; damage_multiplier=0.75; stun] |
| `throne_null_priest` | Null Priest | 8 | support_caster | Unmaking [direct_damage/dark; no authored warning; damage_multiplier=0.65; silence] |
| `throne_cosmic_herald` | Cosmic Herald | 8 | ranged_harass | Pronouncement [direct_damage/lightning; no authored warning; damage_multiplier=1.5] |
| `throne_supernal_scribe` | Supernal Scribe | 8 | support_caster | Future Written [direct_damage/magic; no authored warning; damage_multiplier=0.65; silence] |
| `throne_nebula_stalker` | Nebula Stalker | 8 | aggressive | Primal Strike [direct_damage/physical; 7t warning; damage_multiplier=1.4; DoT=bleed] |
| `throne_light_eater` | Light Eater | 8 | aggressive | Consumption [direct_damage/dark; no authored warning; damage_multiplier=1.55; DoT=corruption] |

## Threat-reading rules

1. Prefer the actual `abilities[]` list and skill payload over `behavior_tags`; the latter are descriptive metadata and no direct GDScript consumer was identified in the earlier full-tree scan.
2. A telegraph is a pending action, not merely a visual animation. CombatSimulator logs `enemy_telegraph_start`, advances `ticks_left`, and can cancel the pending action on stun/interrupt paths.
3. Boss encounter owners do not use the normal first-ready-skill selection; BossEncounterRules selects the next ability by rotation index.
4. Enemy identity must be interpreted together with dungeon/floor bands from dungeon definitions; the global catalog is not a guarantee of encounter appearance.
