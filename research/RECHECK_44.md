# RECHECK_44 — Dungeon condition overlay, preparation host and in-run inspection lifecycle

Дата: 2026-12-27. Фокус: non-combat dungeon UI, preparation details, run-time condition inspection, nested removal confirmation and Back/pause semantics.

## 1. Ownership and scene placement

- Main owns a single `DungeonConditionOverlay` and its `DungeonConditionCard`; the card is not an independent navigation screen.
- The overlay is initially located under `UIRoot/SafeAreaRoot`. Main reparents the same overlay to the active host rather than creating a second instance.
- Tier preparation uses `_tier_select_panel` as host and sets overlay `z_index = 11`; other preparation host (Atlas) uses z-index 0. The overlay is full-rect within its host.
- Closing returns the overlay to `_safe_area_root`, resets z-index to 0 and clears its transient detail context.
- This is a parent-owned Control overlay, not a separate CanvasLayer. The host/base screen remains underneath.

## 2. Two distinct data modes

### Pre-run preparation mode

`_open_preparation_condition_details(dungeon_id, host)` reads `RunLifecycleService.get_pending_dungeon_preparation(dungeon_id)`. It opens only when the state is valid and at least one modifier exists, then stores:
- pending preparation snapshot;
- dungeon ID;
- preparation sequence;
- `_condition_showing_run = false`.

In this mode:
- condition rows show Remove controls;
- Apply remains visible and is disabled while the tablet operation is busy, the three slots are full, the state is invalid, or the tablet wallet is empty;
- the card shows the preparation reward channels and modifier details;
- after Apply/Remove, Main refreshes the relevant host (Tier picker or Atlas) and re-reads the pending state;
- an empty pending state closes the details overlay.

The same overlay is used from the Tier picker and Atlas preparation surface. The host is inferred from the overlay's parent when committing Apply/Remove.

### In-run inspection mode

`_open_run_condition_details()` copies `dungeon_preparation` from the active run snapshot. It returns without opening if no modifiers exist. Otherwise it sets `_condition_showing_run = true`, calls `_pause_run_timer()`, and displays the same card.

In this mode:
- the card is read-only;
- Remove controls are hidden;
- Apply is hidden;
- it is an inspection overlay, not a preparation transaction;
- closing calls `_resume_run_timer_if_needed()` and releases the pause owner.

The RunPanel condition icon strip is populated from the run snapshot. Its buttons carry accessibility names/descriptions for each condition and are the entry point to this in-run inspection.

## 3. Nested remove confirmation

- Each condition row gets a dynamically created `RemoveModifier` button during `_setup_condition_card()`; it is hidden unless the overlay is in pre-run mode.
- A remove tap creates `RemoveConditionConfirm` as a child of `DungeonConditionOverlay`.
- The confirmation captures the current dungeon ID, modifier ID and preparation sequence. The actual mutation is only called by the explicit Remove confirmation callback.
- Cancel does not invoke the mutation callback.
- The confirmation is not a separate top-level Back candidate in Main's dispatcher. The dispatcher sees the parent condition overlay and calls `_close_condition_details()`.
- Therefore Android Back while the nested remove confirmation is visible closes the entire condition-details overlay (and destroys the nested confirmation), rather than merely dismissing the confirmation and leaving the card open. This is a UI-stack behavior, not a data-loss path: the remove callback is not invoked by Back.
- This is safe against accidental removal, but it means Back and the visible Cancel button do not have identical navigation outcomes.

## 4. Stale state and operation guards

- Preparation reads carry a sequence number; Apply/Remove pass the captured sequence to `RunLifecycleService`.
- A stale sequence is surfaced as a refresh/review error rather than blindly applying an old modifier state.
- Main blocks opening a second remove confirmation, blocks removal while the run snapshot is displayed, and blocks mutations while preparation/League tablet work is busy.
- After successful offline removal, Main refreshes the correct host, re-reads the pending state and either closes the overlay or redraws the updated rows.
- Online tablet operations use the League tablet request path with a host tag (`picker` or `atlas`). The reply handler updates the current host only when the reply is still current; if the overlay is no longer visible, the result does not force the overlay back open.
- Preparation overlay state is transient UI state. The underlying pending preparation or active-run snapshot is the persisted/domain state; the open card itself is not a separate save object.

## 5. Pause and Back semantics

| Context | Back/close result | Simulation |
|---|---|---|
| Tier picker → condition details | Close details, return to Tier picker | Not a dungeon run; no run timer pause |
| Atlas → condition details | Close details, return to Atlas | No dungeon run pause |
| RunPanel → condition icons/details | Close details, return to RunPanel | Run timer resumes through pause-depth owner |
| Remove confirmation nested in pre-run details | Back closes the entire details overlay; no removal callback | No run pause |
| Explicit Remove confirmation | Remove selected modifier using captured sequence, then refresh | No run pause |

The close handler also frees the nested confirmation if it is still parented to the overlay, hides the overlay, restores its parent to SafeAreaRoot, and clears dungeon/sequence/run-mode fields.

## 6. Bot observer implications

1. Treat the condition card as an overlay over its host, not as a new base screen.
2. Distinguish the pre-run version from the in-run version: Remove/Apply controls are valid only in pre-run mode.
3. When the card is open during a dungeon run, do not interpret a stationary character as pathfinding failure; the run timer is intentionally paused.
4. After a tap on a condition icon, wait for the overlay to settle and then use the visible Close control or the known Back behavior.
5. If a remove confirmation is visible, Back returns to the host by closing the whole card. It does not confirm removal.
6. Re-check the host after closing: Tier picker and Atlas are different parents, while the in-run overlay returns to RunPanel.
7. Do not infer modifier state from the visual card alone after an async operation; wait for refreshed rows/sequence and host UI.

## 7. Evidence classification and remaining checks

- **CONFIRMED:** shared overlay ownership, Tier/Atlas reparenting, in-run snapshot mode, run pause/resume, pre-run mutation controls, sequence guards and nested Back behavior.
- **PARTIAL:** League tablet reply behavior is statically traced through the host-tagged request/response path; no live online account or network session was exercised.
- **STATIC RISK:** Back from the nested Remove confirmation closes the parent card instead of only dismissing the confirmation. It is non-destructive, but the observer should expect a host-level return.
- **UNVERIFIED:** runtime animation timing, touch hitboxes and actual Android Back delivery on a device.
- No conclusion is made about behavior outside the restored GDScript and inspected scene resources.

No APK build, Android-bot changes or phone tests. No combat/skill mechanics were investigated.
