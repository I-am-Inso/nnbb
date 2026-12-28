# Source recheck 03 — meta-map graph and room selection

Date: 2026-12-27  
Scope: static source analysis only. No APK build, Android bot change, or phone test.

## 1. Runtime call chain

- `RunController.start_run` calls `MetaMapGenerator.generate(dungeon_id, gen_seed, tier, dungeon, content_service)`.
- The generated map is stored in run state with `current_node_id = "L0_0"`, empty `available_children`, and empty `cleared_node_ids`.
- On clearing a room, `_clear_current_meta_map_node_and_emit` copies the current node's children into `available_children` and requests the route overlay.
- `Main._on_meta_map_node_selected` validates that the selected node is in `available_children`, then calls `RunController.select_meta_map_node`.
- `select_meta_map_node` rejects the current node, already-cleared nodes and non-child nodes; it updates `current_node_id`, clears `available_children`, and calls `_initialize_dungeon_floor` for the selected room.

This independently confirms that the meta-map is the authoritative room progression graph; the physical staircase is the trigger for clearing the current node, not a direct floor teleport.

## 2. Graph construction

From `MetaMapGenerator.generate`:

- Default layer count is `6 + tier * 2`, clamped to 6–24; a dungeon template can override it with `layers_per_tier` or `tower_steps`.
- First and final layers have one node each.
- Intermediate layer widths are seeded-random, based on the configured range, but `width_max` is capped at 4.
- Default `paths_per_run` is 10. For non-tower maps the generator lays those paths through successive layers and builds parent/child adjacency from them.
- Edges are constrained by `_clamp_no_cross`; duplicate edges are collapsed. If a node has more than `MAX_CHILDREN = 4`, the least-used child edge is dropped.
- Node IDs use `L<layer>_<slot>`; the first node is `L0_0`, and the final single node is the boss.
- The graph stores both `children` and `parents` for each node.

This means a user selects one of the currently available child nodes at each cleared room; not every room in the graph is necessarily visited in one run.

## 3. Room types and quotas

The generator initially marks all nodes as combat, then places special types using seeded quotas:
- elite: approximately one per five layers, clamped to 1–5 (tower mode uses one);
- fountain: approximately one per seven layers, clamped to 1–3;
- shop: approximately one per ten layers, clamped to 1–2;
- event: approximately one per four layers, clamped to 2–6.

Placement avoids the same special room type being adjacent through a shared parent/child relation. The first node is forced to combat and the last to boss. The pre-boss layer is also constrained: if it has multiple nodes, the generator ensures a fountain and a treasure node; if it has only one node, it ensures a fountain.

These are quota attempts, not an unconditional guarantee that every planned special type will fit: `_place_special_quota` can place fewer than its requested quota when candidates fail its constraints.

## 4. Key / treasure pairing

The key/treasure budget is:
- tiers 1–3: 1 pair;
- tiers 4–6: 2 pairs;
- tiers 7+: 3 pairs.

The generator assigns treasure depths, then earlier key depths, and chooses a key node from the treasure node's ancestors at the selected depth. It stores a shared ID such as `key_1` in both nodes' payload metadata and records the paired node IDs. The key node is changed to room type `key`; the paired node is `treasure`.

If the requested number of valid depth pairs cannot be constructed, unpaired treasure nodes are converted back to combat. This is meta-map key/treasure placement; it is separate from the physical locked-door metadata inside a generated room.

## 5. Confirmed suspicious / possibly stale code

Within `MetaMapGenerator.gd`:
- `generate()` reads `meta_map_template.room_type_weights` into a local variable.
- `_sample_room_type()` exists and accepts those weights, but there is no call to it anywhere in the decompiled source tree.
- The local `room_type_weights` variable is not read again after assignment.
- `_enforce_no_shop_adjacent_elite()` also exists but has no caller in the decompiled source tree.

Therefore, as currently recovered, `room_type_weights` does not influence room-type assignment in `MetaMapGenerator.generate()`; actual room selection is driven by the hard-coded special-room quotas and constraints above. This is a confirmed observation about the source, not yet a conclusion about whether the unused configuration/helpers are an intentional legacy path or a defect. We should inspect the actual dungeon JSON templates and their runtime consumers before deciding that.

## 6. Confidence and remaining checks

| Finding | Status |
|---|---|
| Meta-map generation is called from RunController run start | CONFIRMED |
| Current node / available child validation controls progression | CONFIRMED |
| First node is combat and final node is boss | CONFIRMED |
| Layer count, width cap, path count and child cap as described | CONFIRMED |
| Special room types placed via quotas | CONFIRMED |
| Key/treasure pair IDs are assigned in meta-map payloads | CONFIRMED |
| `room_type_weights` is unused by current generator implementation | CONFIRMED CODE FACT; INTENT UNKNOWN |
| `_enforce_no_shop_adjacent_elite` has no caller | CONFIRMED CODE FACT; INTENT UNKNOWN |
| Whether the unused weight field is a live balance/config defect | NOT YET DETERMINED |

Next: compare actual dungeon template JSON values with the generator, inspect callers of room-type and key payload fields, and trace AtlasTowerRun's segmented-map path separately from ordinary dungeons.


## 7. Cross-check against the actual dungeon data

The recovered `assets/ci/content_snapshot.json` parses successfully and contains 22 dungeon definitions. All 22 include a `meta_map_template.room_type_weights` object with the same early/mid/pre-boss probability tables. The decompiled source tree contains no call to `_sample_room_type` and no other reader of those weights outside the unused local assignment/helper. `RunController.start_run` passes the dungeon definition directly into `MetaMapGenerator.generate`, then stores the returned graph; no subsequent room-type-weight application appears in that start path.

This strengthens the conclusion: the shipped content data contains nontrivial room probabilities, but the currently recovered runtime generator does not use them. The generator instead applies its quota placement rules. The likely explanation is stale or unfinished balancing code, but the original developer intent cannot be proven from static source alone.

## 8. Pre-boss single-node edge case to verify

The order in `generate()` is:
1. `_enforce_pre_boss_constraints(...)`;
2. `_assign_key_and_treasure_nodes(...)`.

If the pre-boss layer has exactly one node, step 1 assigns that node `fountain` and returns. But for ordinary dungeon tiers 1+, `_key_treasure_budget` requests at least one pair, and `_assign_key_and_treasure_nodes` initially includes the pre-boss depth in `treasure_depths`. With a one-node pre-boss layer, the only node is then reassigned to `treasure`. Thus the single-node branch's fountain guarantee can be overwritten by the later key/treasure assignment.

This is a real ordering interaction in the source, but whether it occurs in practical seeds depends on whether the graph generator can produce a one-node pre-boss layer with the shipped path/width settings. It is recorded as **POTENTIAL EDGE-CASE BUG — seed reproduction required**, not as a confirmed gameplay bug.
