# RECHECK_14 — League Market, pets, retinue summons, possession and seasonal service

Дата: 2026-12-27  
Область: MarketPanel, LeagueClient/Main market orchestration, CosmeticState/CosmeticCatalog, RunController retinue/possession, SeasonalEventService.  
Статус: PARTIAL — client-side contracts traced; server-side market semantics and catalog JSON not fully inspected.

## 1. Market — separate account and League execution paths

### Shared UI, different backend paths

MarketPanel can be configured in two ways:
- account market: Auth + StoreService + account stash session;
- online League market: League client + online character context.

The same panel supports search/filter/sort, item inspection, pricing, listing, cancellation, buying and delivery/claim, but the operation is not the same under both configurations.

### Listing and capacity rules

Confirmed constants in MarketPanel:
- regular trade slots: 2;
- League trade slots: 20;
- free League listings: 5;
- League maximum price: 1,000,000;
- League listing duration: 7 days;
- listing price is denominated in a selected orb.

League listing requires owner/session consistency, item eligibility, and (where applicable) moving/depositing the item into stash and server attestation before publishing. Market buy is open to everyone according to the panel help text; listing is premium-gated above the free listing allowance. Access can also depend on tier/activity requirements returned by the League service.

### Operation safety and reliability

- User actions create operation IDs; list/buy/cancel are explicit operations with confirmation UI.
- MarketPanel checks current owner/session key and epoch before completing delayed UI operations.
- League path keeps unconfirmed operations and asks the user to retry confirmation rather than assuming failure or success.
- Main.gd enforces a market API call budget per minute, checks action busy state, and handles rate limiting.
- Before a League list action, Main may deposit the item into stash and attest it; if the server rejects the listing, it attempts to move the item back.
- After successful or certain rejected actions, League state is reloaded and character_load is awaited.
- Account-market buy can deliver to backpack asynchronously; delivery is separately received/acknowledged, and the UI distinguishes delivered from pending backpack delivery.
- A stale owner/account change clears panel data instead of applying the old response to the new account.

### Bot value

This is a strong model for any future account-facing automation:
1. distinguish browse-only from mutation actions;
2. check account owner and session epoch;
3. preview exact item/price/currency;
4. require confirmation for list/buy/cancel;
5. assign idempotency operation ID;
6. handle timeout as unconfirmed, not as failure;
7. refresh and verify settlement;
8. separately verify item delivery to stash/backpack.

Do not infer that a visual “Buy” tap completed the transaction; the server settlement and item delivery are separate states.

## 2. Pets — cosmetic collection also affects game economy

CosmeticState.owned_pet_bonuses iterates all catalog pet entries and sums bonuses for every unlocked pet. It does not check which pet is currently equipped. Main.gd passes this aggregate into RunLifecycleService/RunController for local runs.

The visible pet presentation is a separate concern: Main chooses the equipped pet for DungeonFloorView and CombatUIController, while passive bonus aggregation comes from all unlocked pet entries.

Confirmed bonus consumers in RunController include:
- pet_orb_find_pct — orb source drop chance multiplier;
- item_rarity_pct — item rarity multiplier;
- item_quantity_pct — reward roll quantity.

Online League is different: Main derives pet reward bonuses from server-supplied pet_rewards on the League run object, and RunController reads league_pet_rewards for that run. It does not simply trust local CosmeticState bonuses for the online run.

### Bot value

- A future build/account analyzer should read all unlocked pet bonuses, not only the equipped pet's name or appearance.
- Keep visual companion identity and passive account bonuses as separate fields.
- Local and League bonus sources must remain distinct.

## 3. Retinue — summon actors and captured spirits

RunController has a substantial summon/retinue subsystem, gated by FeatureFlags.summons_enabled.

### Build and allocation

- _retinue_plan reads the active skill loadout and learned skill ranks.
- Only skills with summon_system and rank >=1 participate.
- Each summon skill is mapped to a summon row, power rank and requested count.
- A shared retinue_places budget is allocated across skills; some summons reserve one place and can receive additional places.
- Retinue covenant can add damage, life and lifelink effects.
- Summon stats are derived from hero damage breakdown, crit, HP/ES, defenses, minion bonuses, keystone state and skill rank.

### Spirit capture

- On eligible non-boss, non-summon enemy kills, _capture_retinue_spirits can create a spirit record based on that enemy definition.
- Existing allies of the same source skill may be replaced to respect capture_max and allocated places.
- Surviving captured spirits are carried to the next encounter only within the same dungeon; they are spawned by _spawn_opening_retinue and then the carried list is cleared.
- Bosses, boss objectives and summons are excluded from spirit capture.
- After loading a saved combat, _rederive_retinue_after_load reconstructs summon records from current progression and preserves valid ally HP ratios.
- Retinue damage is aggregated into run-level retinue_damage.

### Bot value

A future combat observer must distinguish:
- hostile enemies;
- allied summoned bodies;
- captured spirit allies;
- temporary summons and their expiry;
- summon commands / aura / lifelink effects.

Treating every non-hero combatant as an enemy would corrupt target detection, damage attribution and danger estimates.

## 4. Enemy possession — enemy modifiers also change reward value

RunController._stamp_enemy_possession deterministically rolls a possession type from a stable seed based on run seed, dungeon, current node, spawn identity, enemy ID and tile.

- Possession is skipped for opening floors, event enemies, summons and boss objectives.
- Chance differs for normal, elite and boss enemies and is affected by dungeon and Scar Atlas modifiers.
- A possessed enemy receives one of the combat damage types.
- _possession_reward_factor applies an economy reward multiplier to eligible possessed enemies.
- Possession also contributes a tag/context for Scar Atlas reward logic and has a dedicated EnemyPossessionPresentation.

This means possession is not merely a visual aura: it is both a combat classification and a reward context. The exact combat stat changes and reward multiplier values still need JSON/config cross-check.

## 5. SeasonalEventService — present in code, but no caller found

SeasonalEventService:
- reads seasonal events from ContentService;
- selects an event by day-of-month window (active_day_start + active_days_per_month);
- returns XP and drop-rate bonus multipliers.

A full GDScript-tree search found no caller for SeasonalEventService. Mark as **PARTIAL / caller not found**, not as a confirmed active gameplay feature. It may be unused, dynamically called or intended for a different build path. Need inspect seasonal event content and scene wiring before relying on it.

## 6. Other connected activity surfaces

- StashPanel and LeagueStashSource are the inventory/account custody layer used by MarketPanel.
- SealShopPage is a separate account-currency shop; it should not be confused with dungeon merchant or player-to-player Market.
- CosmeticState includes pets, hideout layouts/additions/transforms, portrait/appearance/effects and provider entitlements.
- AtlasLeaderboardService and AtlasLeaderboardPanel form a separate ranking/reporting path; no assumptions about server freshness should be made until its request/response path is checked.

## 7. Next checks

1. Trace MarketPanel account-market and League market request/response contracts, including listing fees, claim/delivery, expiry and cancellation.
2. Inspect StashPanel/LeagueStashSource item movement, stash tab ownership and account custody constraints.
3. Audit CosmeticCatalog pet bonuses and unlock sources; distinguish account-wide passive effects from equipped appearance.
4. Trace all summon skill definitions and retinue rules from content data; map temporary/command skills and summon-specific UI/logs.
5. Check possession combat effect and reward multipliers against economy JSON.
6. Verify whether SeasonalEventService is referenced by scenes, native code or content loading outside GDScript.

## 8. Confidence and limitations

- Market operation and account/session guards are confirmed in client GDScript; backend settlement semantics are not independently verified.
- Pet bonus aggregation and local/League source split are confirmed in callers.
- Retinue summon and spirit capture logic is confirmed in RunController/CombatSimulator call paths.
- SeasonalEventService has no discovered GDScript caller; this is not proof of dead code.
- No account actions, market operations, APK builds, bot changes or phone tests were performed.
