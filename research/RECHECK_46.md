# RECHECK_46 — DungeonDepthPass: rendered depth, decoration and navigation-state separation

Дата: 2026-12-27. Фокус: визуальная геометрия dungeon floor и граница между render-представлением, базовой картой и проходимостью.

## 1. What DungeonDepthPass is

`DungeonDepthPass.gd` is a rendering subsystem attached to the dungeon floor view. It creates:
- a SubViewport/SDF texture used by wall shading;
- wall-face sprite/material;
- depth ledges and rims;
- floor patches;
- furnishing and foreground Node2D layers;
- visual features, debris and room-purpose decorations.

It is configured by dungeon ID and cell size. `available_for(dungeon_id)` checks for the dungeon face texture resource. `configure()` then loads optional face/masonry/debris/face-kit/gateway art and visual feature/furnishing assets. If the required masonry/face data is unavailable, the pass is disabled and `configure()` returns false.

## 2. Rebuild consumes a render callback; it does not own the dungeon graph

`rebuild(is_wall, dimensions, doors, defer_reserved, square, corner_styles)`:
- copies the supplied wall predicate into a local render grid;
- derives gateway art and side wings from wall geometry and door positions;
- calculates cut shapes, diagonals, masonry regions, face lifts and a signed-distance field;
- places foreground, features and furnishings;
- redraws the visual layers.

The pass does not call RunController, RunLifecycleService, pathfinding or movement APIs. Static inspection found no CollisionObject2D/StaticBody2D/Area2D/NavigationRegion or collision-shape creation in this script. The nodes it creates are Sprite2D, Node2D, SubViewport and drawing/material objects.

`cut_cells()`, `is_cut()`, `is_furnished()` and `furniture_cells()` expose renderer-derived geometry/decoration metadata. They are not a navigation API.

## 3. Reserved and furnished cells are visual placement constraints

`set_reserved()` stores positions to avoid placing features/furnishings over protected visual locations. `set_rooms()` supplies room-purpose metadata for decorative placement. `_furnishable()`, `_place_furnishings()` and `_place_room_purposes()` choose visual props and focal patches.

These functions do not mark the RunController tile map blocked, do not add collision and do not change pathfinding. A table, rubble pile, hanging object or room focal prop rendered by this pass must not automatically be classified as an impassable tile.

## 4. DungeonFloorView has separate base-wall and render-wall predicates

In `DungeonFloorView.gd`:
- `_is_wall_at(x,y)` reads the base `_tiles` grid; out-of-bounds is treated as wall.
- `_is_render_wall_at(x,y)` returns true for a base wall, a hidden secret tile, or a temporary secret-opening cover tile.
- Wall/floor visual source selection and DungeonDepthPass rebuilding use render-wall geometry.

Therefore the visual wall envelope is deliberately broader than the simple base `TILE_WALL` predicate during secret-wall presentation. This is rendering state, not a universal substitute for movement/collision state. Secret interaction and movement are governed by their own game state and path logic.

## 5. Implications for screenshot-based observation

1. Do not infer walkability from the visible silhouette of a wall face, rim, ledge, shadow or furnishing.
2. Do not treat `is_furnished()` or `cut_cells()` as proof that a gameplay tile is blocked.
3. Distinguish the base tile/map and minimap knowledge from decorative world rendering.
4. During a secret-wall opening, the render-wall predicate can retain a visual cover while the secret interaction is settling; avoid interpreting that transient image as a stable normal wall state.
5. The depth pass may be disabled for a dungeon whose required art resources are missing; visual appearance can differ by dungeon without implying a different pathfinding model.

## 6. Evidence classification

- **CONFIRMED:** DungeonDepthPass node/render responsibilities, resource-gated activation, callback-based render-grid rebuild, visual-only furnishing/reserved metadata, no physics/navigation object creation in the recovered script.
- **CONFIRMED:** DungeonFloorView distinguishes base `_is_wall_at` from render-oriented `_is_render_wall_at`; hidden-secret and opening-cover tiles are included in render-wall.
- **PARTIAL:** the complete interaction between every room-purpose prop and all imported art resources is not exhaustively mapped; this report covers the navigation-relevant code boundary.
- **UNVERIFIED:** actual pixel occlusion, frame timing and touch hitboxes on Android devices.
- No conclusion is made about behavior outside restored GDScript and inspected scene resources.

No APK build, Android-bot changes or phone tests. No combat/skill mechanics were investigated.
