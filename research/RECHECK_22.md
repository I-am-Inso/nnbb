# RECHECK_22 — Item/affix inventory, runtime overlays and roll pipeline (first pass)

Дата: 2026-12-27  
Статус: **PARTIAL — schemas, runtime merge, affix candidate and drop conversion paths confirmed; full stat consumer map and crafting/salvage still pending.**

## 1. Inventory counts and correction

- Base items: 705 (`items.items`).
- Unique item definitions: 53 (52 enabled, 1 disabled); 37 have `refresh_v3`, 15 have `refresh` v2, 1 legacy base revision. Nine item sets and 16 item qualities exist separately.
- Base affix definitions: 5,389. Of these, 4,512 have IDs beginning `unique_` and are fixed unique-item affix variants; they are already inside the 5,389 count.
- Additional runtime overlays: 49 summon affixes + 42 weapon outgoing-conversion affixes. When summons are enabled, runtime affix catalog = **5,480 definitions**.
- Unique item definitions reference 1,664 distinct fixed-affix IDs; all resolve in the base affix catalog (zero unresolved).
- 22 base affix pools. Weapon conversion overlay does not add new affix records: it admits two existing affix families into four weapon pools and extends their `allowed_item_types` with `weapon`.

Full inventories: [ITEM_CATALOG_705.md](ITEM_CATALOG_705.md) and [AFFIX_CATALOG_RUNTIME_5480.md](AFFIX_CATALOG_RUNTIME_5480.md).

## 2. Base item distribution

- Types: 261 weapons; 48 each armor, helmet, gloves, boots, legs, belt and shield; 41 consumables; 28 amulets; 24 rings; 15 currency items.
- Base definition rarity values are mostly common (698), but do **not** mean generated instances are always common. RunLifecycleService rolls rarity at drop time using economy weights and item/Atlas context.
- 649 base items expose `max_affixes=3`; 41 consumables have zero; 15 currency items do not use normal affix capacity.
- Item definitions connect to one or more affix pools through `affix_pool_ids`; pool membership plus item type, item tier, pool max tier and affix restrictions determines legal candidates.

## 3. Affix catalog shape and overlay order

ContentService startup order:
1. `_merge_weapon_conversion_affixes()`: for groups `phys_taken_elemental` and `phys_taken_magic`, add `weapon` to allowed item types and include their existing IDs in `pool_weapon_melee`, `pool_weapon_caster`, `pool_weapon_2h_melee`, `pool_weapon_2h_caster`.
2. `_merge_summon_content()`: append 49 summon affixes and their IDs to nine pools.
3. `_merge_weapon_outgoing_conversion_affixes()`: append 42 suffix affixes (7 conversion types × tiers 3–8) to the same four weapon pools.
4. Build indexes.

Outgoing conversion stats are `phys_to_fire/frost/lightning/holy/dark/poison/magic_pct`, seven types across tiers 3–8. They are suffixes in `physical_conversion` group. Spellblade pools do not receive the 42 outgoing conversion affixes through this overlay.

## 4. Affix roll pipeline — source confirmed

- `_affix_side_caps` combines item `max_prefixes/max_suffixes` with economy rarity caps. Common: 0/0. Uncommon: max 1/1, guaranteed total 1. Rare: min 1 prefix + 1 suffix, guaranteed total 3, max 3 prefix + 3 suffix. Therefore rare rolls can reach up to six affixes where item caps/pool support them; do not interpret `max_affixes=3` alone as a hard total cap.
- `_base_affix_candidates` unions all item pools, carries pool max-tier, excludes affixes above item tier/pool max tier, filters by `allowed_item_types`, positive weight, item restrictions and (for bow) bow tags/subtype.
- `_legal_affix_candidates` excludes already-used IDs and duplicate `affix_group` (after rules remapping), while respecting prefix/suffix caps.
- `_weighted_affix` uses each definition's weight. A chosen affix removes its entire group from the remaining candidate list.
- `_roll_affix_definition` rolls each stat key inside its authored range and stores a separate `roll` value 0.8–1.2. `ItemMath.affix_totals` sums the stored `stat_bonuses` directly; it does not multiply them by `roll`. The `roll` field is also used by crafting odds/identity validation and should be treated as separate roll metadata, not a second stat multiplier.
- `ContentService.affix_roll_group` maps group `brilliance` to `mana_prefix` when item affix rules >=3, preventing duplicate-group selection under that rule set.

Sources: `RunController.gd:16200-16415`; `ItemMath.gd:381-407, 503-720`; `ContentService.gd:160-265, 221-222`.

## 5. Unique item generation and eligibility

- `ContentService.eligible_unique_item_ids(base_id)` checks enabled + positive weight and validates each unique against a compatible base item. It chooses v3 revision when `refresh_v3` exists, otherwise v2 when `refresh` exists.
- `get_item("unique_<id>__<base_item_id>")` validates slot, base slots, required tags and required base stats, then creates a unique variant from the base item. Unique variants have no random affix pools or random affix capacity; they use fixed affix IDs and tier-specific implicit bonuses.
- `get_unique_affix_definitions` selects the highest tier in each fixed-affix family that is not above the item's tier (or current Atlas cycle tier), then resolves the effective Atlas version.
- Offline drop conversion chance defaults to 0.00036 and is multiplied by Atlas Tower unique loot factor and pet unique-find multiplier. Online league loot sets this conversion chance to zero; league settlement is a separate path. Eligible unique candidates are then selected by each unique's weight.
- Crafting has a separate unique conversion chance in economy data; exact craft action/currency conditions remain for the next pass.

Sources: `ContentService.gd:373-425, 437-480`; `RunController.gd:11855-11880, 12426-12450`.

## 6. Reusable value for future modules

1. Item identity and base/unique revision resolution for inventory observer.
2. Affix candidate legality, tier cap, duplicate-group and weighted roll model for loot evaluator.
3. Unique chance and compatibility mapping for drop-probability estimator.
4. ItemMath canonical stat totals and local-vs-global modifiers for equipment comparison.
5. Craft odds and reforge preview can reuse the same candidate set and group rules.
6. Auto-salvage and Atlas Blacksmith need item instance identity, lock state, affix group and fixed/unique status; never infer safety from rarity alone.

## 7. Next subpasses

- Trace all 5,480 affix stat keys through `ItemMath`, hero stat projection, combat simulator and special unique/weapon conversion consumers.
- Inspect 53 unique item mechanics and their `unique_tuning` consumers; distinguish enabled, disabled and stale revisions.
- Trace drop table → rarity/pity → unique conversion → ItemFactory → inventory/auto-salvage.
- Then craft/reforge/enhance/quality, Atlas scaling and item set bonuses.

No APK build, Android-bot modification or phone experiment.
