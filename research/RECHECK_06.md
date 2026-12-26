# Source recheck 06 — ordinary descent escape and terminal settlement

Date: 2026-12-27  
Scope: static source analysis only. No APK build, Android bot change, or phone test.

## 1. Manual retreat predicate

`RunController.can_escape_dungeon()`:
- rejects while the opening tutorial is active;
- accepts only statuses `STATUS_RUNNING` and `STATUS_AWAITING_STAIRS`;
- accepts immediately when there is no active combat;
- during an unresolved active combat, accepts only after `combat_escape_after_seconds` (default 180 seconds).

The fight retreat button visibility is tied to this predicate. Main checks the same predicate before opening and again before executing the retreat confirmation.

This is different from the auto-escape mechanism below: manual escape can become available during a long unresolved combat, whereas the auto-escape code runs after a combat victory.

## 2. Auto-escape is a combined condition, not simply low HP

The controller's auto-escape flag defaults to false. When enabled, `_finish_victory_teardown` checks:
1. current logical layer is at least 2;
2. hero HP / max HP is at or below the configured threshold (default 0.4 if no positive override);
3. predicted next-layer hero/enemy power ratio is below 1.5.

Only when all three conditions hold does it call `force_escape_now()`. That method marks the run `STATUS_ESCAPED`, clears active combat and tracks the run end.

`predict_next_layer_survival`:
- selects the next layer's enemy pool, falling back through enemy room bands and then the dungeon-wide enemy list;
- calculates enemy power indices for the pool;
- sorts them and uses the median enemy PI (for even pool size, the average of the two central PIs);
- returns hero PI / median enemy PI as `ratio`.

The prediction's informational `survives` flag uses a much lower threshold of 0.55, while the auto-escape trigger uses 1.5. Thus the auto-escape rule is deliberately more conservative than the bare survival boolean.

If prediction data is unavailable, the fallback ratio is 1.0. With auto-escape enabled and low HP, that fallback also satisfies the ratio-below-1.5 condition. This is a conservative fallback behavior; whether it is intended should be confirmed by QA before relying on it.

The setter is exposed through RunLifecycleService and used in the QA simulation harness. The controller flag is false by default; no ordinary gameplay activation call was found in the recovered GDScript tree.

## 3. Terminal settlement is idempotent and rollback-aware

Manual retreat in Main:
1. checks `can_escape_dungeon`;
2. opens confirmation and pauses the run timer;
3. calls `RunLifecycleService.end_run(STATUS_ESCAPED)`;
4. if the run used a prepared dungeon, the lifecycle service snapshots both profile and run state before ending;
5. calls `_finalize_terminal_run` to apply progression, currency and inventory retention;
6. if the required preparation save fails, restores the old profile and calls `RunController.load_state(run_before)`, then returns `save_failed = true`;
7. on success, Main requests descent payout finalization, autosaves and shows the results panel.

`_finalize_terminal_run` is guarded by run ID + terminal status so the same terminal result is not applied twice. `finalize_if_terminal` provides a second path to finalize a terminal run if the status has changed outside the normal manual-retreat handler.

For non-league runs:
- escape and completion settle the auto-salvage queue;
- escape banks progression, currencies and run inventory;
- defeat merges progression selectively from the run-start snapshot, records lost items/currencies, and does not bank run loot;
- completion banks inventory/currency through the normal completion path.

League runs take a separate report/verification path and may withhold pending loot until verification. Active league sandbox runs bypass the ordinary lifecycle settlement path.

## 4. Important scope distinction for future automation

The game has two distinct safety mechanisms:
- **Manual retreat**: controller/UI availability predicate, including the 180-second unresolved-combat delay.
- **Optional auto-retreat**: disabled-by-default QA/automation flag, evaluated after victory, requiring low HP plus a conservative next-layer power-ratio check.

They should not be conflated when later designing an external bot's retreat policy. The recovered code does not establish that the game's optional auto-retreat is enabled in normal player sessions.

## 5. Confidence

| Finding | Status |
|---|---|
| Manual retreat conditions and default 180-second combat delay | CONFIRMED |
| Fight retreat button uses can_escape_dungeon | CONFIRMED |
| Auto-escape requires layer ≥2, low HP and predicted ratio <1.5 | CONFIRMED |
| Prediction uses median next-layer enemy PI | CONFIRMED |
| Auto-escape flag defaults false | CONFIRMED |
| No ordinary gameplay activation call found in recovered GDScript | CONFIRMED WITHIN RECOVERED TREE |
| Fallback ratio 1.0 can trigger auto-escape when enabled and HP is low | CONFIRMED CODE BEHAVIOR |
| Whether fallback-trigger behavior is intentional | UNKNOWN |
| Whether external runtime/native code can enable the flag | NOT DETERMINED |

## 6. Next checks

1. Inspect remaining enemy/combat interruption and reward-commit paths.
2. Inspect all callers of `force_escape_now`, `simulate_with_escape` and `set_auto_escape_on_low_hp_enabled`.
3. Inspect autosave signal consumers and save failure recovery around all chokepoints.
4. Continue remaining gameplay systems, then packed scenes, JSON consumers and imported resources.
