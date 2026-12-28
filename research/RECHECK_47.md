# RECHECK_47 — DungeonViewport touch pipeline, screen-to-tile mapping and stationary special taps

Дата: 2026-12-27. Фокус: how a physical tap reaches the dungeon tile map, how camera gestures are separated from taps, and how special objects use a second stationary-tap signal.

## 1. Coordinate pipeline

`DungeonViewport` is a Control containing `WorldContainer/SubViewportContainer` and `WorldViewport/SubViewport`, with `DungeonFloorView` inside the SubViewport.

For a pointer position in DungeonViewport-local coordinates, the tile lookup is:

1. Check that the point is inside the DungeonViewport rect and the WorldContainer has nonzero size.
2. Convert from DungeonViewport local to WorldContainer local using `_world_container.get_transform().affine_inverse()`.
3. Check that the point is inside the WorldContainer rect.
4. Scale from displayed container dimensions to internal SubViewport dimensions:
   `container_position * Vector2(_world_viewport.size) / _world_container.size`.
5. Pass that viewport position to `DungeonFloorView.pick_cell()`.
6. `pick_cell()` applies the SubViewport canvas transform inverse (camera transform) and maps the resulting world position through `FloorLayer.local_to_map()`.

There is one deliberate hitbox override: when the tap is inside the matched authored room plate's exit_hit_rect and the stairs architecture is known, `pick_cell()` returns the stairs tile rather than the ordinary tile-map result.

This is why physical screen pixels cannot be converted to dungeon cells using a fixed cell-size division. SafeArea/UI scale, WorldContainer scaling, SubViewport dimensions and camera transform all participate.

## 2. Reverse projection and visibility flags

`DungeonFloorView.project_cell(tile, live)` projects a tile's map-local center through the viewport canvas transform and returns an anchor, cell rect, visible and occluded fields.

`DungeonViewport.project_cell()` then scales the SubViewport projection back into WorldContainer dimensions, applies the container transform and clips the rect to the DungeonViewport bounds. The visible flag is additionally gated by whether the projected rect intersects the viewport.

`live=false` uses architecture-known state; `live=true` uses the stricter live-tile-allowed predicate. This is an explicit distinction between known map architecture and currently authorized/live visual content.

`unproject(point)` performs the reverse screen/container/viewport/canvas transform to produce a world position. `presentation_metrics()` exposes renderer, hero movement, hero visual position/tile and pending movement segment count.

## 3. Tap, drag and pinch are separate gestures

- Touch input begins in `_gui_input`; the original press tile is calculated immediately and stored.
- TouchScrollManager owns the global touch gesture and defines `DRAG_THRESHOLD_PX = 10.0`.
- A touch is stationary only when it was not cancelled, not dragged, not armed for item drag, movement stayed below 10 px and press-to-release travel stayed below 10 px.
- A second touch cancels the pending tile tap and starts pinch/overview handling.
- A drag beyond the threshold cancels the pending tile tap and pans the camera only when `DungeonFloorView.can_pan_camera()` allows it.
- Pinch changes camera overview; camera pan deltas are converted through WorldContainer and SubViewport scale.
- Emulated mouse events from touch are filtered to avoid double-processing.
- Focus loss, app pause, visibility changes and explicit `cancel_tile_gesture()` clear pending map gestures and reset camera pan/overview.

Camera pan is disabled during camera intro, combat and secret-opening presentation. Presentation zoom accepts only 0.9, 1.0 or 1.1; overview is a separate blend.

## 4. Click signal semantics

For touch:
- `tile_clicked` is emitted at gesture completion only after a stationary tap passes the 10 px checks; it uses the original pressed tile.
- The release position is mapped again. `tile_stationary_tapped` is emitted only if the release still maps to that same original tile.

For mouse:
- `tile_clicked` is emitted immediately on left-button press.
- On release, `tile_stationary_tapped` is emitted only when the release remains on the original tile and the gesture stayed under the drag threshold.

Thus `tile_clicked` means a movement/target selection request; `tile_stationary_tapped` is a stricter second-stage signal intended for stationary interactions. A small touch drift can preserve the original movement target but suppress the stationary interaction if the release maps to a different cell.

## 5. Main's tile-click routing

Main connects:
- `tile_clicked` → `_on_dungeon_tile_clicked(tile)`
- `tile_stationary_tapped` → `_on_dungeon_tile_stationary_tapped(tile)`

The first handler clears prior pending special-object context, then routes the pressed tile:
- In a Trap room, it gates the action, requests movement to the tile and records the pending tile/room for the stationary attempt.
- Fountain, lore tablet and cracked-wall tiles do not use ordinary direct movement. They set a pending special target and wait for the stationary signal.
- Opening-tutorial hotspots resolve to their authored stand tile; if the hero is not there, Main requests movement to that stand tile and records the pending hotspot.
- Ordinary tiles call the normal dungeon move request; an enemy on the selected tile can trigger encounter-art preparation.

## 6. Stationary special-object routing

The stationary handler first verifies that:
- the tapped tile equals the pending tile;
- the current meta-map room ID still equals the room ID captured at press time;
- the run/controller still exists.

Then:
- Trap room: calls `interact_trap_at(tile)` and updates the trap attempt/finish state.
- Fountain: selects an adjacent walkable approach tile around the multi-cell fountain footprint, requests movement and starts the fountain-approach tracker.
- Lore tablet: uses the current hero tile if already adjacent; otherwise selects a reachable adjacent approach and starts the lore-approach tracker.
- Cracked wall: selects a reachable cardinal neighbor and starts the secret-wall approach tracker.

The approach search uses the RunController's walkability and active pathfinder. It also respects opening-tutorial step bounds where applicable.

The special interaction gate rejects actions when the run is inactive, the viewport is hidden, simulation/tutorial is paused, combat/fight-overlay closing is active, the fight overlay is visible, any registered modal/back surface is visible, the target is not currently visible (unless the trap path explicitly disables that check), or secret-opening presentation is still active.

## 7. Bot implications

1. A direct dungeon tap and a stationary special-object tap are not interchangeable. The latter requires a clean stationary gesture and release on the same tile.
2. Avoid micro-drags near the 10 px threshold; they can preserve movement selection while suppressing the special interaction.
3. For special objects, wait for the approach state and resulting modal/presentation; do not assume the initial tap directly opens the object.
4. If a modal/back surface is visible, special taps are deliberately rejected. Close the overlay before retrying.
5. After room transitions, pending special-object actions are guarded by the captured meta-map room ID; do not replay a tap against the previous room.
6. Recompute screen-to-tile mapping after viewport resize, orientation change, safe-area change, camera pan/overview or zoom. Never use a fixed physical-pixel-to-cell ratio.
7. For map observation, distinguish architecture-known projection from live-visible projection.

## 8. Evidence classification

- **CONFIRMED:** SubViewport/WorldContainer coordinate transforms, camera inverse in pick_cell, authored exit-hitbox override, reverse projection, 10 px gesture threshold, touch/mouse signal timing, multi-touch/pan/pinch cancellation, special-tap routing and modal/room guards.
- **PARTIAL:** exact Android physical coordinate to DungeonViewport-local mapping depends on the active SafeArea/UI layout and was not measured on a device.
- **STATIC RISK:** a touch drift that remains below 10 px but crosses a tile boundary can emit tile_clicked for the original press tile while suppressing tile_stationary_tapped.
- **UNVERIFIED:** actual Android touch jitter, frame timing, screen-coordinate calibration and device-specific event ordering.
- No conclusion is made about behavior outside restored GDScript and inspected scene resources.

No APK build, Android-bot changes or phone tests. No combat/skill mechanics were investigated.
