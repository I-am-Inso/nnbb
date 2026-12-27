# RECHECK_28 — App interruption, transition recovery and restoring in-progress dungeon state

Дата: 2026-12-27  
Фокус: application pause/focus loss, async Continue cancellation, transient presentation recovery and reconstruction of dungeon UI after save restore.

## 1. Application lifecycle signals handled by Main

Main distinguishes:
- `NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_WM_WINDOW_FOCUS_OUT`: stop foreground-play sampling; request autosave if a foreground sample was active; save league progression; clear simulation debt, prop tap approaches and dungeon swipe; flush audio preferences and pending saves.
- `NOTIFICATION_APPLICATION_FOCUS_IN` / `NOTIFICATION_WM_WINDOW_FOCUS_IN`: clear simulation debt so no accumulated time is replayed after focus returns.
- `NOTIFICATION_APPLICATION_PAUSED`: set `_application_paused=true`; clear foreground sampling and gestures; flush audio; request autosave; save league progression; flush pending saves and checkpoint daily/offline clocks.
- `NOTIFICATION_APPLICATION_RESUMED`: set `_application_paused=false`, refresh idle farm and age signals; online league additionally reauthenticates/resumes purchase/store/account services and recovers league journal.
- `NOTIFICATION_WM_CLOSE_REQUEST`: autosave/flush and quit.

There is no general “restore every overlay” routine on resume. The app generally resumes the same in-memory state if the process survives; individual presentations decide whether to cancel or continue.

Source: `Main.gd:3210-3278`.

## 2. Interruption policy by transition/presentation

| Surface | Focus out / app pause handling | Recovery behavior |
|---|---|---|
| SlotTransitionPresentation | Cancels if active and not yet committed on APPLICATION_PAUSED | Emits presentation_finished(false); Main cancels Continue async read; source panel restored. If already committed, it is not cancelled and destination/reveal can finish after resume. |
| DungeonTransitionOverlay | No app-pause cancel handler; PROCESS_MODE_ALWAYS | Remains in its current cover/reveal phase; Main awaits cover/finish. Underlying state change occurs while covered. |
| MetaMapView | Cancels pointer/press state on visibility loss, focus out, window focus out and app pause | Overlay remains, but in-flight node tap is discarded; user/bot must start a new gesture after resume. |
| DungeonViewport | Cancels tile gestures on focus out/window focus out/app pause/visibility change | No stale tile tap is committed after resume. |
| FountainRitualPresentation | Cancels on app pause, app focus out and window focus out | Emits ritual cancelled/finished; Main releases fountain pause ownership and clears scope; pending Meta Map may be replayed. |
| LoreRevealPresentation | Cancels on app pause/focus out | Emits presentation-finished(false); Main releases pause. Reading modal is separate and may remain. |
| TreasureDoorPresentation | Cancels on app pause/focus out; also ends if viewport resizes/host hides | Emits presentation-finished; Main resumes run timer and syncs keys-held bar. Underlying receipt/door state remains in run data. |
| Secret wall opening | DungeonFloorView cancels interrupted opening on app pause/focus out | Main receives finished and releases owned pause; floor state determines whether wall is still closed/open. |
| EliteEchoPresentation | Cancels on app pause | Emits finished(show_draft); may hand off to Echo Draft UI after resume. |
| ChestPresentation | No explicit app-pause cancel found; _exit_tree emits finished if active | Expected to remain suspended by OS and continue when process resumes; verify visual state if app process is recreated. |
| TrapLabNative | No explicit app-pause notification found in trap scripts | Main reuses/restores trap run state and creates a new native view if needed; standard dungeon tick remains blocked while view exists. |
| EventModal / TutorialPopup | No general Main-level cancel-on-pause path | Modal/tutorial state is reconstructed from persisted run/tutorial state or remains in-memory; exact per-modal behavior still needs inventory. |

### Why DungeonTransition is different

DungeonTransitionOverlay is `PROCESS_MODE_ALWAYS`, and does not cancel on application pause. Main waits for `covered`, mutates run/floor state under the covered screen, then waits for reveal. This is intentionally different from SlotTransition: the destination action is committed under cover, while SlotTransition can cancel before commit.

Sources: `DungeonTransitionOverlay.gd:116-119, 165-235`; `SlotTransitionPresentation.gd:433-505`; `MetaMapView.gd:431-452`; `DungeonViewport.gd:60-75`; `FountainRitualPresentation.gd:217-282`; `LoreRevealPresentation.gd:224-268`; `TreasureDoorPresentation.gd:249-282`; `EliteEchoPresentation.gd:141-172`; `DungeonFloorView.gd:1884+`.

## 3. Continue async read cancellation is tied to transition cancellation

- `Main._on_continue_slot_selected()` begins `SaveLoadService.begin_game_read()` before slot transition.
- The worker reads a candidate while the slot transition is shown.
- If SlotTransition is cancelled before commit, its `presentation_finished(false)` callback calls `_cancel_continue_read()`.
- `SaveLoadService.cancel_game_read()` marks the job cancelled; `reap_cancelled_game_reads()` joins the worker and discards its output.
- If the read completes, `finish_game_read_async()` validates: job not cancelled; no cloud restore pending; active slot unchanged; orb owner/access state unchanged; save family signature unchanged; no pending write; selected file path still current; Main's selected/pending slot context still matches.
- Only then is the candidate passed to save migration/restore.

This prevents a stale slot read from restoring a character after the user has left the Continue flow or changed account/slot context.

Sources: `Main.gd:23383-23465`; `SaveLoadService.gd:578-665`.

## 4. What is persisted versus what is reconstructed

### Persistent state
The run state includes the actual `RunController._state`, including run identity, dungeon floor, meta-map current node/cleared nodes/available children, run status, opening tutorial progression, pending map overlay state, pending event outcome, trap chamber data and other gameplay progress.

### Ephemeral UI/presentation state
Not every UI surface is serialized. On restore:
- `RunController.load_state()` clears fountain ritual scope and hero/enemy presentation step queues.
- It resets `fight_overlay_closing` and `shop_overlay_open` rather than restoring those visual surfaces.
- Main resets active chest presentation via `reset_for_restore()`.
- Main cancels any old treasure-door presentation with reason `restore`.
- Active run UI is recreated from the restored state; it is not a byte-for-byte restoration of the previous visible modal stack.

### Replayed surfaces
- `_show_run_panel()` schedules `_restore_run_event()`; that calls `RunController.present_current_event()`. A pending event can therefore reappear after restore instead of leaving the user on a blank room.
- `_restore_saved_run()` calls `_try_replay_pending_meta_map()` for active runs; it waits until experience/fountain/transition/fight/tutorial/other modal blockers clear, then reopens the Meta Map if `meta_map_overlay_pending` and available children still exist.
- `Main._process()` calls `_resume_trap_chamber_if_needed()`; if restored current room is trap, it creates a fresh `TrapLabNative.tscn` view with a scope tied to run_id/dungeon_id/seed/node/fingerprint.
- Terminal status is routed to Results; if dungeon outro had not completed before process death, restore may show Results without replaying the transient outro.

### Trap restore details
`_resume_trap_chamber_if_needed()` validates run/controller identity and trap fingerprint, detaches a stale old view, then instantiates and configures TrapLabNative from saved layout/run/hero/floor data. If reward is already claimed, it finalizes the trap room rather than reopening the challenge.

Sources: `Main.gd:17135-17155, 23605-23755, 6174-6288, 3301-3410, 5935-5990`; `RunController.gd:26732-26820`; `RunLifecycleService.gd:4031-4045`.

## 5. Safe recovery conclusions

1. A process pause is not the same as process death. If the process survives, many surfaces simply resume or cancel themselves; if it dies, Main reconstructs from saved run state.
2. Transition state is generally ephemeral. The durable checkpoint is the underlying run state before/after the covered transition, not the overlay animation itself.
3. Slot transition cancellation before commit prevents an unintended new/continued destination; async Continue read is cancelled with it.
4. A pending Meta Map and event are intentionally replayable after restore. A bot should wait for the corresponding surface rather than tapping based on the last pre-crash screenshot.
5. Trap rooms are recoverable because the challenge state is persisted and the native view is recreated.
6. App pause autosave still has the previously documented restriction: active combat/pending rewards may make save unavailable. Flush only completes writes already accepted; it does not guarantee a new checkpoint.
7. For any interruption, restart observation from a fresh screen/state snapshot and re-derive run identity/floor identity before resuming actions.

## 6. Remaining uncertainties

- Whether all presentation overlays restore identically after Android kills the process at every animation phase has not been runtime-tested.
- Chest presentation has no explicit app-pause handler in the inspected GDScript; process recreation path is covered by reset_for_restore, but exact visual replay timing is unverified.
- EventModal outcome/chain recovery is statically supported by pending_event_outcome + present_current_event, but every chain/cinematic combination still needs a dedicated call-graph pass.
- Online league restore has additional auth/journal state and is not equivalent to offline save restore.

No APK build, Android-bot modification or phone test.
