# RECHECK_45 — Atlas of Scars descent picker, run-start branches and recovery boundary

Дата: 2026-12-27. Фокус: non-combat alternate dungeon entry through Atlas of Scars, picker lifecycle, offline/online run start and persistence boundary.

## 1. Entry gate and picker construction

Main._on_atlas_descend_requested(sigil) rejects the request when:
- the supplied sigil is empty;
- another Atlas dungeon picker instance is still valid;
- an idle session is running;
- the supplied sigil is not exactly equal to the profile's current pending_atlas_sigil.

The available list is built from PrestigeService.get_atlas_dungeons(depth, profile, ContentService). Main adds atlas_stage and atlas_ordinal presentation fields. If the list is empty, it reports cancellation and returns without consuming the sigil.

The selected default is profile.selected_dungeon_id when that ID is in the unlocked list; otherwise the first available dungeon is selected. The picker shows dungeon name, thumbnail and Atlas tier/ordinal. It is a dynamically created CanvasLayer at layer 64, attached directly to Main, not part of the Sigils overlay's Control tree.

## 2. Picker selection, Cancel and Back

- Selecting a row changes the highlighted selection; it does not start a run.
- Confirm emits dungeon_chosen(selected_dungeon_id), then starts the picker fade/close.
- Cancel emits dismissed and closes the picker.
- Main wires dungeon_chosen to close the Sigils overlay and call _start_descent_run_for_dungeon(captured_sigil, dungeon_id).
- Main wires dismissed only to update the status text. No sigil-consumption call occurs in the cancel handler.
- Main's Back candidate inventory explicitly includes _atlas_dungeon_picker with _on_cancel_pressed as its action. This is the intended Android Back path; it is not left to the generic Hub fallback.
- The picker guard prevents a second picker while the first instance remains valid.

Thus Cancel/Back exits the selection surface while leaving the pending sigil available for another attempt.

## 3. Offline run-start branches

Main._start_descent_run_for_dungeon first validates service/sigil/dungeon IDs and blocks while an idle session is running.

For an offline hero:
- Main reads pending dungeon preparation for the chosen dungeon.
- If preparation exists and the sigil is not a Guardian sigil, it calls RunLifecycleService.start_prepared_run(..., sigil).
- Otherwise it calls RunLifecycleService.start_descent_run(sigil, dungeon_id, ...).

RunLifecycleService.start_descent_run revalidates the sigil:
- Tower expedition must match its host and freshly reconstructed expedition descriptor.
- Free Atlas entry must match a freshly reconstructed atlas expedition.
- Non-free sigil must still equal profile.pending_atlas_sigil.
- PrestigeService must confirm the dungeon is currently startable and required descent references are available.
- It starts RunController state and clears pending_atlas_sigil only after a non-empty run has been returned. Failed validation/start does not reach that clear step.

### Prepared descent is transactional

start_prepared_run captures the previous profile, serialized run state, RNG state and several run-start bookkeeping fields. It then starts the prepared descent, clears pending_dungeon_preparation and synchronously saves. If the save fails, it restores the prior profile, run state, RNG and bookkeeping values. This is a genuine rollback boundary in the restored source.

### Unprepared descent uses a different persistence boundary

For an unprepared offline descent, start_descent_run creates the run and clears pending_atlas_sigil after the RunController start succeeds. Main then performs the dungeon transition, shows RunPanel, and requests an autosave.

That autosave is asynchronous. On failure, Main reports that changes remain in memory; it does not perform the same explicit rollback used by start_prepared_run. The source does not establish what the user will see after a process crash between run creation and a committed save. Treat this as a crash-consistency question, not as proof that the sigil or run is lost.

## 4. Online run-start branch

For an online hero, Main calls _league_start_run(dungeon_id, LeagueAtlas.run_params(sigil, equipped_ids), sigil) before local RunLifecycleService.start_league_run.

The source-level sequence includes:
- reject when an unsettled previous run exists or run_start/craft/tablet is busy;
- persist the run-start request journal before waiting for the server;
- retry selected transient failures while the character/session remains current;
- validate server response state, run ID, map seed, dungeon ID and rules versions;
- persist the accepted run journal and server-returned preparation/drops metadata;
- then create the local League RunController state through start_league_run.

If the server start fails, Main shows a status/toast and returns without starting the local run. Selected rejection reasons trigger a League reload. No live server/session was exercised in this research.

## 5. Transition and stale-run guard

After a non-empty run is created:
- Main resolves the dungeon background and begins the enter transition;
- waits for transition.covered;
- re-checks that an active run still exists and that its run_id still equals the ID captured before the transition;
- if the run is no longer current, it finishes the transition and returns without rebuilding RunPanel around stale state;
- otherwise it wires run signals, resets run UI/pause state, hides other screens, shows RunPanel, sets the current dungeon, requests autosave, plays entry zoom and finishes the transition.

This run_id check is an important observer/recovery boundary: do not infer that a transition animation completing necessarily means the original run is still active.

## 6. State and recovery matrix

| Situation | Pending sigil | Local run | Expected navigation |
|---|---|---|---|
| Picker Cancel / Android Back | Remains pending | Not created | Return to Atlas/Sigils host |
| No unlocked dungeons | Remains pending | Not created | Status message; remain in host |
| Offline validation/start rejected | Not cleared by the rejected path | Not created | Status/toast; no RunPanel transition |
| Prepared descent save fails | Restored with prior profile snapshot | Prior run state restored | No committed prepared run |
| Prepared descent save succeeds | Consumed as part of successful start | Active run | Enter transition → RunPanel |
| Unprepared descent starts | Cleared after successful RunController start | Active in memory | Enter transition → RunPanel → async autosave |
| Online server start rejected | Not consumed locally | No local run | Toast/status; optional League reload |
| Transition completes but run_id changed / run inactive | Depends on terminal/current run path | Not assumed active | Transition is finished; stale RunPanel rebuild is skipped |

## 7. Evidence classification

- **CONFIRMED:** picker entry guards, unlocked dungeon list, default selection, Cancel/Back behavior, pending-sigil equality check, offline start branches, prepared-run rollback, transition run_id guard.
- **PARTIAL:** online server start/retry/journal path is statically traced; no live League account or network session was used.
- **STATIC RISK:** unprepared offline descent relies on a later asynchronous autosave and does not use the prepared-run rollback path. Crash consistency during that window remains unverified.
- **UNVERIFIED:** actual Android Back delivery, animation timing, server timing and real process interruption behavior.
- No conclusion is made about behavior outside restored GDScript and inspected scene resources.

No APK build, Android-bot changes or phone tests. No combat/skill mechanics were investigated.
