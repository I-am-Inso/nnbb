# Source recheck 02 — full GDScript recovery and dungeon transition flow

Date: 2026-12-27

Scope: research and verification only. No Android bot implementation, APK build, or phone experiment.

## 1. Full decompilation result — independently checked

GitHub Actions run: [51995202997](https://github.com/I-am-Inso/nnbb/actions/runs/51995202997)

Artifact: `nnbb-all-gdscript-recovery`, ID `17929844882`, 2,514,830 bytes. SHA-256 reported by GitHub: `756ab5402dc6e5f66efc95955a3fd56dfbe51452a961bfab99ab975de1cc5add`. Retention expires 2027-01-25.

The ZIP was downloaded and inspected locally. Its log states:
- Discovered: 252
- Decompiled: 252
- Failed or timed out: 0

Independent archive check:
- Exactly 252 recovered `.gd` files.
- No `FAILED(...)` entries in the decompilation log.
- 252 `OK | ...` entries.

Important workflow-quality caveat: the shell loop records per-file failures but does not explicitly exit non-zero when the failure counter is greater than zero. Therefore, a green Actions conclusion by itself would not prove every file succeeded. In this run, the separate log and recovered-file count do prove 252/252 completed successfully.

## 2. Verified movement and click chain

The source confirms the following chain:

1. `DungeonViewport.tile_clicked` is connected in `Main.gd` to `_on_dungeon_tile_clicked(tile)`.
2. `_on_dungeon_tile_clicked` handles special targets first (trap-room secret-wall case, fountain, lore tablet, tutorial hotspot, cracked wall).
3. Ordinary targets go through `_request_dungeon_move(tile)`.
4. `Main._request_dungeon_move` rejects movement while certain presentations are busy, then delegates to `RunLifecycleService.request_move_to_tile`.
5. `RunLifecycleService.request_move_to_tile` is a thin guard/delegation to `RunController.request_move_to_tile`.
6. The controller resolves a walkable goal, finds a path, stores `queued_path` and `queued_target`, and emits `move_queued`.
7. `_advance_active_step` advances one path cell at a time, re-checking walkability, doors, enemies, chests and props.

This confirms that an ordinary minimap click is a movement request, not a direct object-interaction command. Special interactions have separate logic; stationary taps are separately wired to `_on_dungeon_tile_stationary_tapped`.

## 3. Door behavior — confirmed with an important distinction

At each movement step, the controller calls `_resolve_locked_door(current_floor, next_tile)` before moving.

- A normal door is not blocked by that check. The controller then calls `_resolve_door_open`, changes its state to `open`, mirrors the state into room metadata, emits `door_opened`, and proceeds onto the tile.
- A locked door without the required key returns `_DOOR_BLOCKED`; the current queued path and target are cleared, and the hero remains on the previous tile.
- A locked door with a matching key consumes the key, changes the door type/state to normal/open, and returns `_DOOR_KEY_UNLOCKED`. The current movement step returns immediately; the path is not consumed at that point. On a subsequent step/tick, the now-open door can be traversed.

So the earlier summary “normal doors open automatically; locked doors need a key” is correct, but it omitted the one-step pause after unlocking. A no-key locked door does not merely pause: it cancels the queued route.

## 4. Stair / descent flow — clarified

The source shows that reaching the stair area and actually moving to the next room are separate phases.

### 4.1 Stair area detection

`_is_in_stairs_descent_area` normally accepts the hero when:
- the stairs tile exists and is visible;
- the hero and stairs are walkable;
- the hero is within a 2-tile square around the stairs;
- a path to the stairs exists when the local boundary/closed normal doors are treated as blockers.

Exceptions:
- opening/tutorial floor: the hero must be exactly on the stairs tile;
- forced agent descent: exact stair tile;
- league sandbox, boss room, and trap room: ordinary stair-area detection is disabled.

When the hero enters the accepted area with no queued path, `_queue_stairs_choice` clears the queued route and sets status to `STATUS_AWAITING_STAIRS` (except for the opening-stage condition noted in source).

### 4.2 Pressing “Descend”

`Main._on_descend_button_pressed`:
- requires status `STATUS_AWAITING_STAIRS` or `room_clear_descend_armed`;
- rejects while a dungeon transition is active or the hero is overweight;
- checks for remaining *visible / non-fogged* chests and asks for confirmation before leaving them;
- calls `RunController.resolve_stairs_choice()`;
- if the room clear succeeds, the handler returns; it does not itself generate the next floor.

`resolve_stairs_choice()` validates the armed state and stair-area condition, then calls `_handle_room_exit_tile_reached()`.

### 4.3 Actual next-room creation

`_handle_room_exit_tile_reached()` clears the current meta-map node through `_clear_current_meta_map_node_and_emit()`.

That function records the node as cleared, stores its children in `available_children`, records the cleared floor, and schedules/emits the meta-map overlay request.

The user then selects one of the available child nodes. `Main._on_meta_map_node_selected()` calls `RunController.select_meta_map_node()`. That method validates the selected node against `available_children`, updates the current node, and calls `_initialize_dungeon_floor(...)` to create the next room/floor.

Therefore, the actual sequence is:

`walk near stairs → STATUS_AWAITING_STAIRS → press Descend → clear current meta-map node → show route map → select child node → generate next room`.

This is not a direct “stairs click instantly creates next floor” mechanic.

## 5. Chest behavior — verified at movement-step level

During normal movement, after moving onto a tile and checking for an overlapping enemy, the controller checks for an overlapping chest. If found, it removes that chest from the floor's chest list, applies the reward, and returns from the current movement step.

There is also an idle-position overlap check, so a chest on the hero's current tile can be consumed even when there is no queued movement. The chest reward/presentation path is separate from the minimap click handler.

The descent warning only sees chests whose tile is not fogged. It should not be described as a guarantee that every chest anywhere on the floor is detected by that warning.

## 6. Findings and confidence

| Finding | Status |
|---|---|
| 252 of 252 GDC files recovered with zero per-file failures | CONFIRMED |
| Ordinary minimap tile click enters the movement path | CONFIRMED |
| Stationary tap is a separate signal/handler | CONFIRMED |
| Normal doors open automatically during traversal | CONFIRMED |
| Locked door without key cancels the queued route | CONFIRMED |
| Unlocking with a key consumes it and defers movement to a later step | CONFIRMED |
| Stair proximity arms a descent choice; it does not itself create the next room | CONFIRMED |
| Next room is initialized only after selecting an available child node | CONFIRMED |
| Descent chest warning checks non-fogged chests | CONFIRMED |

## 7. Remaining analysis queue

1. Re-audit all gameplay-critical functions in `RunController.gd` against callers and state mutations, especially enemy/combat interruption, chest/prop triggers, floor initialization, retreat/terminal handling and special rooms.
2. Trace the meta-map generator and its data to verify whether every node type has the same descent/selection semantics.
3. Inspect the remaining 238 GDScript files by subsystem, prioritizing runtime systems, gameplay state and resource consumers; classify UI-only or editor/QA-only scripts separately.
4. Inspect the 55 packed scenes and their referenced scripts/resources. Recovered script coverage does not constitute scene-structure verification.
5. Inspect JSON data, shader inputs and resource remaps against actual runtime consumers.

Do not mark the whole APK analysis complete until these cross-reference checks and the scene/data/resource passes are finished.


## 8. Path-planning details — additional cross-check

The active pathfinder is selected by `FeatureFlags.dungeon_floor_procgen_v2()`:
- legacy pathfinder: breadth-first search in `_find_path_to_tile`;
- procgen v2: `AStarGrid2D` in `_find_path_to_tile_v2`, Manhattan heuristic and `DIAGONAL_MODE_NEVER`.

Both variants build paths from tile walkability. The v2 implementation marks non-walkable grid cells solid; neither pathfinder consults the door metadata array when building the route. The legacy function accepts an optional `blocked` dictionary, but the normal active-pathfinder call does not pass one.

Consequences confirmed from source:
- A route can be accepted even if it crosses a closed or locked door, because door tiles are still floor/walkable in the tile grid.
- Door state is resolved only when the hero reaches that next path cell in `_advance_active_step`.
- A locked door without a key then cancels the queued route; having a key unlocks the door and movement resumes on a later step.
- This is why a successful `request_move_to_tile()` return value means “a route was queued”, not “the destination is guaranteed to be reached”.

One additional nuance: `_walkable_goal_near()` only searches for a substitute target when the requested tile is a furniture obstacle or a solid-prop cell. It does not generally snap arbitrary walls/unknown cells to nearby floor. Its fallback search walks through floor cells and requires a valid path to the candidate.

Confidence: CONFIRMED from the two pathfinder implementations, the active-pathfinder selector, `request_move_to_tile`, and the movement-step door checks.
