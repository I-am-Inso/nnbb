# Source recheck 07 — movement steps, enemy interception and automatic interactions

Date: 2026-12-27  
Scope: static source analysis only. No APK build, Android bot change, or phone test.

## 1. One movement step: verified order

In `RunController._advance_active_step`, the ordinary queued-movement branch proceeds in this order:

1. Respect movement interval and reject movement if the floor is missing.
2. Cancel the queued route if overweight.
3. Validate the next path cell against opening-tutorial rules and tile walkability.
4. Resolve a locked door before moving:
   - no key → clear queued path and target, keep hero on current tile;
   - key consumed / door unlocked → return immediately; next movement step can enter it.
5. Pop the next cell from the route.
6. Resolve/open a normal door, move the hero, recompute visibility and record walk achievements.
7. Apply the out-of-combat resource tick.
8. Check for an enemy already on the hero's new tile; if present, start combat and return.
9. Check for a chest on the hero's tile; if present, remove it, apply reward and return.
10. Move remaining enemies toward the hero; check again for an enemy that moved onto the hero; if present, start combat and return.
11. Check walk-on props and trigger them; merchant approach is handled separately.
12. If the route is now empty and the hero is in the accepted stairs area, arm descent (or force-descend in agent mode).
13. Save the updated hero tile and fog state.

This order matters: enemy collision is checked before chest collection and before props. The code does not show a special “open chest” command for ordinary floor chests; stepping onto the chest tile consumes it and applies the reward.

## 2. Combat interrupts movement but preserves the remaining route

The movement step removes the encountered enemy from the floor's enemy array, stores the encounter tile, and creates the active combat state. The remaining `queued_path` is not cleared by `_start_enemy_encounter`; the current step already stored the route after popping the cell just reached.

Therefore combat interrupts the movement loop, but does not inherently cancel the destination route. After combat resolves and the run returns to world movement, the remaining queued route can continue, subject to the normal validation checks on each next step.

This is different from a locked door without a key, which explicitly clears the route.

## 3. Enemy movement and doors

After the hero moves (or while idle with no queued path), enemies can advance toward the hero. The roaming logic:
- builds sets of closed and locked doors;
- tracks occupied cells to avoid enemy overlap;
- applies enemy-specific roaming/patrol behavior and opening-tutorial bounds;
- normally treats closed doors as blocked;
- allows only configured enemy IDs in configured dungeons to open doors;
- even for those exceptions, locked doors remain blocked by the navigation set;
- if an allowed enemy opens a normal door while pursuing, the enemy stays on its current tile for that step and visibility is recomputed.

Enemy movement is therefore independent of the hero's route planner and has its own door restrictions.

## 4. Idle behavior when no hero route exists

If `queued_path` is empty:
1. Optional built-in auto-pathfind may select an exploration target and queue a new route.
2. If no route is queued, an overlapping chest on the hero's current tile is consumed.
3. Enemies move toward the hero.
4. If an enemy overlaps the hero, combat starts.

The idle chest check means a chest can be collected while the hero is stationary on its tile, not only immediately after a movement step.

## 5. Walk-on props and special interactions

The generic walk-on-prop pass explicitly skips `prop_lore_tablet`, `prop_fountain` and `prop_merchant`; these use their own interaction/approach logic.

Confirmed trigger effects:
- `prop_fountain`: one-time fountain effect, marks drained, emits autosave chokepoint, clears the current meta-map node.
- `prop_treasure_chest`: applies treasure-room reward, marks opened, requests cinematic, clears the current meta-map node.
- `prop_event_shrine`: marks triggered and presents the event; completion is handled by the event flow.
- `prop_merchant`: resolves the inventory seed from the current meta-map node, opens shop overlay and clears the hero's queued route.
- `prop_lore_tablet`: marks read, grants secret-room lore and may update opening-tutorial progression; it does not use the generic walk-on-prop path.

The special click/stationary-tap handling previously confirmed in `DungeonViewport`/Main remains consistent with these separate interaction paths.

## 6. Important caveat for chest/enemy ordering

The source checks an enemy at the hero's new tile before checking for a chest. If both were ever allowed to occupy the same tile, combat would take priority and chest collection would be deferred. The inspected movement code alone does not establish whether the generation/spawn pipeline can create that overlap; this is not reported as a bug without checking spawn-placement constraints.

## 7. Confidence

| Finding | Status |
|---|---|
| Movement-step order listed above | CONFIRMED |
| Enemy collision has priority over chest collection on the same tile | CONFIRMED CODE ORDER |
| Combat preserves the remaining queued route | CONFIRMED |
| Locked door without key cancels the queued route | CONFIRMED |
| Normal chest is auto-consumed on tile overlap | CONFIRMED |
| Enemy door-opening exceptions are allowlisted by enemy and dungeon | CONFIRMED |
| Fountain/treasure/merchant/lore/event props have separate trigger paths | CONFIRMED |
| Enemy and chest can actually spawn on the same tile | NOT DETERMINED |

## 8. Next checks

1. Inspect floor-generation spawn-placement rules for hero, enemy, chest, stairs and props; confirm collision/overlap guarantees.
2. Audit enemy roaming path selection and enemy-specific door-opening content.
3. Trace event-room and trap-room completion/failure into the shared meta-map state machine.
4. Continue remaining gameplay systems and then inspect scenes and resource consumers.
