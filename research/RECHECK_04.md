# Source recheck 04 — Atlas Tower segmented runs

Date: 2026-12-27  
Scope: static source and content-data cross-check only. No APK build, Android bot change, or phone test.

## 1. Tower mode is a specialized layer over the normal meta-map

The tower is not a separate movement engine. It reuses `MetaMapGenerator`, `RunController.select_meta_map_node`, ordinary floor generation, combat and room-clear handling, then modifies the generated meta-map through `AtlasTowerRun.shape_map`.

Confirmed start sequence in `RunController.start_run`:
1. If the active sigil contains `atlas_tower`, initialize `_state.atlas_tower` using `AtlasTowerRun.new_state`.
2. Apply already-selected tower picks to the run.
3. Generate a normal meta-map using `MetaMapGenerator.generate`.
4. Apply sigil affixes.
5. Call `atlas_tower.shape_map` to transform the graph for the tower segment.
6. Set the first node as current and initialize its floor.

The ordinary node-selection path calls `atlas_tower.enter_node` before generating the selected room. The floor index is adjusted through `atlas_tower.floor_index`; the floor seed also includes `atlas_tower.floor_salt()`.

## 2. Segment and checkpoint model

Cross-checked against `assets/ci/content_snapshot.json`:
- `max_layers = 100`, `run_layer_cap = 100`;
- checkpoint/milestone interval = 10;
- valid starts are layer 1 or unlocked checkpoints 11, 21, 31, ...;
- a checkpoint start requires a corresponding previous best layer;
- each ten-layer milestone ends in a milestone boss;
- the tier guardian is a separate one-room expedition.

The source uses `SEGMENT = 10`, `picks_at(layer) = 1 + floor((layer - 1) / 10)`, and `segment_rows` returns 10 rows for the initial segment and 11 rows for a later segment. The extra row is intentional overlap: a later segment regenerates the previous milestone-boss row as its first row, marks it already cleared, and presents its children as the next available choices. For example, a segment beginning at layer 11 includes layer 10 as the already-cleared first row, then layers 11–20.

At a milestone:
1. `AtlasTowerRun.node_cleared` detects the cleared node.
2. `_layer_cleared` records best layer, layer quota, currency and milestone count.
3. It awards first-clear milestone dust/orbs in offline mode.
4. It activates the milestone statue and creates pending screen state `statue`.
5. Leaving the statue changes pending state to `pick` and requests a modifier offer.
6. Choosing a valid modifier appends its pick index, reapplies the cumulative effects, rebuilds party stats, and calls `_start_next_segment`.
7. The next segment map is generated with the previous milestone boss already cleared, and the next route overlay is shown.

The final layer or run-layer cap calls `_complete`, which marks the run completed and finalizes it. Guardian expeditions use a separate path: defeating the guardian records the tier guardian as defeated (offline), grants its first-clear reward, and completes the run.

## 3. Tower-specific room types and special rooms

`AtlasTowerService.shape_segment_map`:
- marks the last node of each segment as `milestone_boss` and supplies the corresponding boss ID;
- for overlapping segments, marks the first node as the previously cleared milestone boss;
- places blacksmith rooms at seeded eligible layers, respecting a minimum gap and maximum per segment;
- ensures there is an elite room in the segment if the generated map does not already contain one.

The content snapshot's blacksmith settings match the code:
- spawn chance per eligible layer: 0.12;
- guaranteed layer in segment: 7;
- maximum: 2 per segment;
- minimum gap: 3 layers.

Blacksmith is a non-combat room. The room initialization emits a deferred blacksmith-entry signal. Executing a contract clears the current meta-map node and requests autosave. Leaving without a contract also clears the node. Content specifies one contract per visit, and that contract results are lost on death but retained on retreat or completion.

## 4. Tower progression and rewards

Confirmed:
- A layer clear increments run-local cleared count, best layer, and run currency.
- Elite rooms award their own currency once per layer, after the room has no remaining enemies.
- Milestone bosses grant extra currency and first-clear dust/orbs according to the milestone claim rules.
- Statue offers are deterministic from the tower seed and milestone number. A run can buy at most one boost at a given statue; a global per-run cap also applies. Restoration is a separate purchase.
- The modifier draft is deterministic from the tower seed and pick number; each selected pick is stored as an index and replayed to reconstruct the stack effects.
- Death loses run loot. Settlement preserves tower progression, adds dust, and grants orb cache only if the outcome was not death.
- Online/league runs skip the local offline progression mutation at layer/guardian clear; settlement/payload paths are handled separately.

## 5. Confirmed interaction with the generic route map

The generic `select_meta_map_node` still enforces:
- no self-jump;
- no backtracking to cleared nodes;
- selection only from `available_children`.

After selection, tower state is updated by `atlas_tower.enter_node`; then the regular dungeon floor is generated. This means tower automation should not assume that a visual map node is directly a floor index: its logical layer is calculated from the segment's `first_layer` offset.

## 6. Potential issues checked and not promoted to bugs

- The elite insertion in `shape_segment_map` indexes a random candidate only if no elite already exists. In the tower templates inspected, `tower_steps` is 10 or 11, which makes the generic generator request one elite and its placement window contains generated combat candidates. No reproducible empty-candidate case was established; do not report this as a bug.
- The later segment's 11 rows are not an accidental off-by-one: the first row is the previous milestone boss and is marked cleared. The route begins from its children.
- Blacksmith room insertion is seeded and content-aligned; no mismatch was found in the configured gap/maximum/guarantee.

## 7. Confidence

| Finding | Status |
|---|---|
| Tower reuses normal meta-map and floor systems | CONFIRMED |
| Tower state is initialized from active sigil context | CONFIRMED |
| Segments are 10 layers with 11-row overlap after first checkpoint | CONFIRMED |
| Previous milestone boss is marked cleared at segment rollover | CONFIRMED |
| Statue → modifier pick → next segment sequence | CONFIRMED |
| Milestone/guardian completion and offline reward flow | CONFIRMED |
| Blacksmith spawn parameters match content JSON | CONFIRMED |
| Generic node-selection validation remains active in tower mode | CONFIRMED |

## 8. Next checks

1. Trace the save/restore path for `atlas_tower.upgrade_map`, especially restoration while a milestone statue, pick, or blacksmith is pending.
2. Trace the public controller/UI wrappers for tower statue, pick, blacksmith and escape actions to confirm exactly when each action is enabled.
3. Audit retreat eligibility and final settlement across ordinary descent, tower and guardian runs.
4. Continue remaining gameplay-critical systems, then inspect packed scenes and remaining content/resource files.
