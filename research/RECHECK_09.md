# Source recheck 09 — enemy roaming and door-opening exceptions

Date: 2026-12-27  
Scope: static source and content-data analysis only. No APK build, Android bot change, or phone test.

## 1. Enemy roaming parameters from shipped content

`assets/ci/content_snapshot.json` defines:
- patrol radius: 3 tiles;
- chase radius / leash: 6 tiles;
- pursuit memory: 6 beats;
- idle chance: 0.35;
- idle duration: 1–3 beats.

Door-opening allowlist:
- `cultist_priest` in `dungeon_forsaken_halls`;
- `fallen_paladin` in `dungeon_shadow_lair`;
- `shadow_priest` in `dungeon_cursed_depths`.

No general “all enemies open doors” behavior exists.

## 2. Initialization and home area

On first roaming update, `_initialize_enemy_roaming`:
- resolves the enemy's room from `room_index` and floor metadata;
- uses its `home_tile` or tries to recover a matching spawn anchor;
- assigns patrol bounds from opening bounds or the room rectangle;
- marks boss enemies as stationary;
- initializes a random idle-beat counter.

The enemy's home tile is therefore the anchor for both patrol and chase leash behavior.

## 3. Chase, memory and return-to-home logic

`_determine_enemy_step`:
1. Does nothing if enemy and hero already share a tile.
2. Checks Manhattan distance to hero and distance from enemy home.
3. If hero is within the default contact range and within the home leash, it attempts a path to the hero. A valid short path establishes contact, records `last_known_hero_tile`, and resets pursuit memory.
4. If contact is lost, pursuit memory decreases. While memory remains and the last known target is still within leash, the enemy attempts to follow that position.
5. If it cannot reach the remembered target, or memory expires, it clears the target and enters return-home mode.
6. Return-home mode paths back to the home tile; if needed, it may use a broader fallback path.
7. Otherwise, stationary enemies remain still; non-stationary enemies wait through idle beats or choose a legal cardinal patrol step, preferring forward motion where possible.

Boss enemies are explicitly marked stationary during initialization. Their combat encounter is triggered by the player reaching them, not by normal patrol pursuit.

## 4. Door behavior for enemies

`_build_closed_door_set` marks a closed door cell and its adjacent walkable cells as blocked for enemy pathfinding. It can build either:
- all closed doors; or
- locked doors only.

In `_move_enemies_toward_goal`:
- ordinary enemies path around all closed doors;
- allowlisted enemy+dungeon combinations use the locked-only blocked set, so they can approach/pass a normal closed door;
- when such an enemy has a remembered hero target and its next step is a normal closed door, the controller opens the door but keeps the enemy on its current tile for that beat;
- locked doors remain blocked even for these exceptions.

This is consistent with the earlier observation that normal doors are normally opened by the hero's traversal, with a small enemy-specific exception list.

## 5. Confirmed vs not established

| Finding | Status |
|---|---|
| Patrol/chase/leash/memory/idle parameters match content JSON | CONFIRMED |
| Only three enemy IDs have dungeon-specific normal-door opening exceptions | CONFIRMED |
| Bosses are marked stationary for roaming | CONFIRMED |
| Enemy chase is constrained by both contact range and home leash | CONFIRMED |
| Enemies remember the hero's last known tile for a limited number of beats | CONFIRMED |
| Enemies return to their home area after losing pursuit | CONFIRMED |
| Enemies can open locked doors | FALSE — code blocks them |
| Exact perception/visibility requirement for enemy aggro | NOT FULLY VERIFIED; chase logic uses tile distance/path checks, but the complete perception model needs a separate pass |

## 6. Next checks

1. Trace enemy pathfinding and aggro against visibility/fog rules.
2. Inspect event and trap room completion/failure paths.
3. Continue the remaining runtime scripts, then packed scenes and content/resource consumers.
