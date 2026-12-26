# Source recheck 05 — Atlas Tower UI, save restoration and retreat

Date: 2026-12-27  
Scope: static source analysis only. No APK build, Android bot change, or phone test.

## 1. UI flow is a thin controller over AtlasTowerRun

`AtlasTowerFlow._process` opens a screen based on `AtlasTowerRun.pending_screen()`:
- `statue` → statue panel;
- `pick` → modifier pick modal;
- `blacksmith` → blacksmith panel.

Opening any of these screens pauses the run timer; closing resumes it.

Actions:
- Statue boost and restoration call `buy_boost` / `buy_restore`; the panel refreshes only if the purchase succeeds.
- Closing the statue calls `leave_statue`, which changes pending state to `pick`, requests the pick offer and autosaves at the statue checkpoint.
- Picking a modifier calls `choose_pick`; invalid choices request the screen again.
- Blacksmith contract execution calls `blacksmith_execute`; successful execution displays the result. Leaving the blacksmith clears the current map node and requests the route overlay.

No separate gameplay/pathfinding logic is implemented in this UI controller; it delegates to `AtlasTowerRun`.

## 2. Save serialization and restoration

`RunController.serialize_state()` deep-copies the current run state (with optimized snapshots for selected large collections), removes non-serializable runtime callables from combat state, and stores the RNG state as a string.

`RunController.load_state()`:
- deep-copies the saved state into the controller;
- validates/restores sigil effect data;
- restores combat runtime callbacks and normalizes active combat;
- normalizes trap layout and disabled trap nodes;
- rebuilds runtime caches and consumable state;
- calls `atlas_tower.upgrade_map()` before finishing state restoration.

### Legacy tower-map migration

`AtlasTowerRun.upgrade_map()` immediately returns unless:
- tower mode is active;
- kind is `tower`;
- the saved meta-map exists;
- and the map does **not** already have `first_layer`.

Thus current segmented maps are not regenerated on every load. The migration path applies to an older map shape without `first_layer`. It regenerates the appropriate segment, preserves the current room type and payload where possible, and restores whether the current node had already been cleared. If the restored node is already cleared but the tower's recorded best layer is behind, it calls `_layer_cleared()` to reconcile progression.

This is a compatibility/migration path, not normal runtime progression. A remaining test gap is whether old saves taken at every pending screen state (statue, pick, blacksmith) migrate without duplicate rewards or lost pending actions. Static inspection did not establish a defect.

## 3. Retreat eligibility

`RunController.can_escape_dungeon()` allows retreat only when:
- the opening tutorial is not active;
- run status is `STATUS_RUNNING` or `STATUS_AWAITING_STAIRS`;
- and either there is no active combat, or the active combat is unresolved and has exceeded the configured escape delay (default 180 seconds).

It does not explicitly reject tower pending states such as statue, pick or blacksmith. The UI flow pauses the run timer while those screens are open, but the run status remains running. Therefore the controller-level escape predicate can remain true during those tower screens; the Main escape flow also checks this predicate before showing/performing retreat.

During escape:
1. Main asks for confirmation.
2. RunLifecycleService ends the run with `STATUS_ESCAPED`.
3. Descent settlement is requested.
4. For an Atlas Tower run, `finalize_descent_reward` delegates to `AtlasTowerRun.settle`.
5. Settlement adds accumulated scar dust to profile progression; accumulated orbs are banked if the outcome is not defeat; run currency and pending screen state are cleared.

The generic escape confirmation says earned loot and XP are banked. The tower's own content data says blacksmith contract results are retained on retreat or completion, but lost on death.

## 4. Defeat vs retreat — important distinction

- Defeat: generic `RunController.end_run` moves non-start-stash run inventory to `lost_inventory`, clears run loot, and preserves only eligible starting-stash items. Tower settlement does not bank the orb cache on defeat.
- Retreat: generic lifecycle processing follows the escaped path and retains eligible run loot/XP/currencies; tower settlement banks accumulated dust and orbs.
- Completion: tower finalization marks the run completed and uses the tower settlement path.

This distinction is explicit in the controller, lifecycle service, tower settlement and content snapshot. It should not be simplified to “all tower rewards are lost on death” because scar dust is still added by tower settlement; the orb cache is the reward explicitly withheld on defeat.

## 5. Confirmed vs remaining uncertainty

| Finding | Status |
|---|---|
| Statue/pick/blacksmith UI is driven by pending_screen | CONFIRMED |
| Tower panels pause/resume the run timer | CONFIRMED |
| Current segmented maps bypass upgrade_map migration | CONFIRMED |
| upgrade_map is a compatibility path for older map state | CONFIRMED |
| Controller retreat predicate does not inspect tower pending screen | CONFIRMED |
| Tower settlement banks dust on defeat but not orb cache | CONFIRMED |
| Legacy saves at every pending UI state restore without duplication/loss | NOT VERIFIED |
| Escape button is visually usable while every tower modal is open | NOT VERIFIED; controller eligibility alone does not prove unobstructed UI |

## 6. Next checks

1. Inspect RunLifecycleService terminal processing for exact retained inventory, XP, currencies and tower progression across escape/defeat/completion.
2. Verify autosave chokepoints and state serialization around milestone, pick and blacksmith transitions.
3. Audit ordinary descent escape eligibility and automatic escape conditions.
4. Continue remaining gameplay systems, then inspect packed scenes and content/resource consumers.
