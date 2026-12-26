# Source recheck 08 — spawn placement and overlap safety

Date: 2026-12-27  
Scope: static source and content-data analysis only. No APK build, Android bot change, or phone test.

## 1. Active generator selection

`RunController._generate_floor_layout_dispatch` uses procgen v2 when:
- `FeatureFlags.dungeon_floor_procgen_v2()` is true; and
- room type is one of combat, elite, key or treasure.

`FeatureFlags.dungeon_floor_procgen_v2()` defaults to true. It can be overridden by environment variable `DUNGEON_PROCGEN_V2`; values `1/true/yes/on` enable it, any other non-empty value disables it. The result is cached.

Boss rooms use their authored boss-room layout path. Shop/fountain/blacksmith use their non-combat template path. Event rooms use their event flow. These do not use the ordinary random enemy+chest fallback path.

## 2. Procgen v2 separates enemy and chest room types

In `DungeonFloorGenerator._build_room_entry`:
- enemy anchors are placed only for room types combat, elite and boss;
- chest tiles are assigned only for chest-room, treasure, secret and locked room types;
- the ordinary room type list means combat/elite rooms do not get chest anchors, while treasure/secret/locked rooms do not get enemy anchors.

The generator also excludes spawn, stairs, door, enemy-anchor and chest-anchor cells from decoration placement. Its output metadata carries the explicit room anchors into `RunController._spawn_floor_enemies` and `_spawn_chests`.

Thus the v2 room-generation path prevents the ordinary enemy/chest overlap by construction through mutually exclusive room categories. This confirms that the collision concern from the generic movement order is not a normal v2 spawn behavior.

## 3. Legacy fallback path has an overlap risk

When procgen v2 is disabled or a room type is not v2-eligible, `_generate_floor_layout_dispatch` returns the legacy random tile layout and empty v2 metadata.

Then:
- `_spawn_floor_enemies` builds a list of all walkable cells and randomly removes cells as it places enemies;
- `_spawn_chests` independently rebuilds a fresh list of all walkable cells, excluding only the hero's tile;
- it does **not** exclude the enemy tiles from the chest candidate list.

The content snapshot confirms all 22 dungeon definitions have positive `chest_rate` values (0.20–0.42), so the legacy fallback path places at least one chest and at least one enemy on ordinary combat/treasure/key fallback floors. Independent candidate lists mean the same tile can be selected by both routines.

This is a **confirmed code-level overlap risk gated by legacy fallback**, not evidence that the default v2 path has the issue. The shipped/default flag value in the recovered GDScript is true; whether any build/runtime environment overrides it must be checked separately.

## 4. Potential gameplay effect

If an enemy and chest share a tile:
- the movement loop checks for an enemy before checking for a chest;
- the enemy is removed from the floor and combat begins;
- the chest remains on that tile;
- if the hero's queued route ends on that tile, the idle-overlap check can collect the chest after combat;
- if the route continues beyond that tile, the hero may move away before the idle-overlap check and leave the chest behind.

This can explain a chest remaining behind after an encounter only when the legacy overlap path is active and the hero's route continues past the shared tile. It should not be generalized to the default v2 generator.

## 5. Stairs placement caveat

The legacy `_pick_stairs_tile` selects the farthest walkable tile from the hero but does not explicitly exclude enemy/chest positions. The v2 generator supplies a dedicated stairs tile in metadata and excludes it from decoration anchors. Whether a legacy stairs/enemy/chest overlap can affect progression needs a separate path-level check; it is not promoted to a confirmed gameplay bug here because the hero can arm descent from the accepted area around stairs, and the remaining room-exit conditions have not yet been exhaustively modeled.

## 6. Confidence

| Finding | Status |
|---|---|
| Procgen v2 defaults to enabled and has environment override | CONFIRMED |
| V2 is used for combat/elite/key/treasure only | CONFIRMED |
| V2 enemy/chest anchors are assigned to mutually exclusive room types | CONFIRMED |
| Legacy enemy and chest placement use independent walkable-cell pools | CONFIRMED |
| Legacy chest placement does not exclude enemy cells | CONFIRMED |
| All 22 dungeon definitions have positive chest_rate | CONFIRMED |
| Legacy fallback can place enemy and chest on the same tile | CONFIRMED CODE-LEVEL RISK |
| Default v2 runtime actually has such overlaps | NOT INDICATED BY SOURCE |
| A particular shipped build overrides DUNGEON_PROCGEN_V2 | NOT DETERMINED |

## 7. Next checks

1. Trace legacy stairs placement and room-exit behavior.
2. Inspect enemy movement pathfinding and configured roaming exceptions.
3. Inspect the remaining event/trap completion paths.
4. Continue to packed scenes and content/resource cross-reference.
