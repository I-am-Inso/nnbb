# RECHECK_21 — Runtime talent graph integration and unlock/refund audit

Дата: 2026-12-27  
Статус: **CONFIRMED — content merge, runtime lookup, stat projection, unlock and refund consumers**.

## 1. Runtime graph size and integrity

- Base `global_talent_tree`: 744 nodes.
- Separate `summon_talent_nodes`: 15 nodes.
- When `SUMMONS_ENABLED=true`, ContentService appends summon nodes before `_build_indexes()`: runtime `get_global_talent_tree()` returns **759 nodes**.
- IDs are unique across all 759 records.
- All adjacency references resolve to existing nodes; no missing IDs.
- The 15 appended summon nodes connect to the base graph through four base anchors: `hw_mid_sw_s_1`, `hw_cardinal_east_0`, `hw_mid_se_s_1`, and `hw_outer_south_14` / `ks_22` path. ContentService adds reverse adjacency on base nodes during merge.
- When the four class `entry_origin` relationships are treated as graph edges (the same relationship used by unlock/refund logic), all 759 nodes form one connected graph. Four class center nodes are pre-unlocked origins; they have no ordinary adjacency in the raw JSON.
- Node kinds: minor=534, notable=202, keystone=23.
- Costs: 1=736, 2=18, 0=5.
- 16 nodes use `entry_origin` (four per class). Current snapshot has 0 nodes with `requires` and 0 with `cross_path`; those fields are supported by the runtime code but not used in this snapshot.
- 81 nodes have `talent_effects[]`; 148 distinct keys appear across `passive_effects`; only four nodes have `grants_skill_id` (the four class origins).

## 2. Load/merge/lookup chain

1. `ContentService._load_snapshot()` reads JSON.
2. If summons are enabled, `_merge_summon_content()` appends summon affixes and nodes, patches reverse adjacency for base anchors, then the service builds indexes.
3. `ContentService.get_global_talent_tree()` returns the merged array.
4. `RunController._build_skill_tree_lookup(hero)` prefers that global tree over hero-local fallback trees and caches nodes by ID.
5. Unlock, refund, full reset and stat projection all use the merged lookup/tree.

Source: `ContentService.gd:100-151, 947-953`; `RunController.gd:14538-14566, 23570-23720, 23750-23890`.

## 3. Unlock conditions in actual runtime

`RunController._are_skill_node_requirements_met` and `unlock_skill_node` implement:
- If `entry_origin` is set and that origin is already unlocked, the node is admitted through that origin path.
- Otherwise, if `adjacency` is non-empty: normal nodes require at least one adjacent unlocked node; `cross_path=true` nodes require every listed adjacent node.
- If there is no adjacency, `requires[]` must all be unlocked.
- Travel nodes require a chosen stat from STR/DEX/INT.
- Point payment uses unspent talent points when enough are available; when unspent talent points are zero, skill points can pay. A partial talent-point balance smaller than the node cost does not get topped up from skill points in this function.

In the current snapshot, `entry_origin` is active (16 nodes); `requires` and `cross_path` are dormant schema branches, not active content rules. The four class origins are pre-unlocked and grant the starter skill.

## 4. Stat and proc consumers

- `RunController._derive_talent_tree_bonuses` walks unlocked nodes and sums `passive_effects`; travel nodes contribute the chosen +10 primary stat.
- `_collect_active_talent_effects` collects `talent_effects[]` only from unlocked notable/keystone nodes, adding `source_node_id` for downstream event/proc handling.
- `_collect_active_keystones` reads `keystone_id` from unlocked keystone nodes. The new `ks_22` therefore activates `necromantic_aegis`, which is consumed by summon stat derivation.
- `_derive_unlocked_skill_levels` maps `grants_skill_id` from unlocked nodes; current four grants are the class-origin skills.

This confirms the 15 summon nodes are not a side panel: their passive effects participate in the ordinary talent stat pipeline, and Necromantic Aegis participates in the ordinary keystone collection pipeline.

## 5. Refund and reset compatibility

- `TalentRefundRules.get_refund_eligible` builds an undirected graph from the authored tree and currently unlocked node set, adds `entry_origin` links to the class root, then runs iterative Tarjan articulation-point detection.
- A node is refundable only if it is not the root, exists in the authored tree, is not pre-unlocked, does not disconnect the unlocked graph, and passes cross-path checks.
- Orb cost is 1 for minor/notable and 2 for keystone. The point cost of the node is returned to unspent talent points.
- Refunding a node with `grants_skill_id` removes that skill from equipped active loadout.
- Full talent reset resolves nodes through the merged global tree; pre-unlocked and starter nodes are preserved. Retired summon node IDs have a compatibility placeholder lookup and should not be reintroduced as active graph nodes.

Source: `PaidTalentProjection.gd:1-99`; `RunController.gd:23750-23890`; `ContentService.gd:937-944`.

## 6. Implications for future build planner

1. Build planner must load the effective runtime graph after feature flags, not only raw `global_talent_tree` JSON.
2. It must include 15 summon nodes, four new anchor edges, entry-origin rules and the Necromantic Aegis keystone.
3. Unlock preview must model point payment semantics exactly; no silent mixing of partial talent points with skill points.
4. Refund preview must run graph articulation analysis against the current unlocked subset, not merely identify leaf nodes by degree.
5. Passive stats, notable/keystone proc effects, skill grants and keystones are separate consumers and should be shown separately in build explanations.
6. Because `requires` and `cross_path` are currently unused by the JSON snapshot, mark them as supported runtime schema rather than active current rules.

## 7. Confidence and next step

- **CONFIRMED:** 759 runtime nodes when summons enabled; unique IDs; valid adjacency; merge anchors; runtime tree consumers; unlock/stat/refund/reset paths.
- **PARTIAL:** full semantic inventory of all 81 `talent_effects` and all 148 passive stat keys still needs a consumer-by-consumer map; earlier RECHECK_17 covers the general planner but not every effect handler.
- **UNVERIFIED:** runtime override from any server/native feature flag or account migration not represented in snapshot.

Next: start the item/equipment/affix audit (705 items, 5,389 affixes) with explicit joins from item base → allowed slot/type → affix pool → tier/weight/range → stat projection → equipment consumer → crafting/salvage. Revisit all 148 passive keys when matching affixes to stat consumers. No APK build, Android-bot change or phone experiment.
