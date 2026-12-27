# RECHECK_31 — Navigation button signal graph, enable gates and first-run path correction

Дата: 2026-12-27  
Фокус: navigation-only controls and screen transition preconditions/postconditions.

## 1. Important correction to RECHECK_24

The generic path `Character Select → Tier Select → Run` is **not universal**.

When a newly created profile is considered first-run (`hero_progression.ascendancy_completed == false`), `_on_character_start_pressed()` calls `_begin_first_run()` directly. That selects the fixed first-run dungeon `dungeon_rat_nest`, tier 1, and starts the opening tutorial run. Tier Select is bypassed.

For an already-established profile, Character Select returns to Hub; Tier Select is opened later from the Hub's Dungeon CTA.

Corrected flow:

```mermaid
flowchart TD
    A[Main Menu: Play Offline] --> B[New Game]
    B --> C[Slot Picker]
    C --> D[Character Select]
    D --> E{First run?}
    E -->|yes| F[Opening tutorial dungeon: Rat Nest T1]
    E -->|no| G[Hub]
    G --> H[Tier Select]
    H --> I[Selected dungeon run]
    F --> J[Run Panel]
    I --> J
```

This correction is CONFIRMED from `_on_character_start_pressed()`, `_is_first_run()` and `_begin_first_run()`.

## 2. Navigation callback graph

| Visible control / signal | Main callback | Preconditions / guard | Expected postcondition |
|---|---|---|---|
| Main Menu → New Game | `_on_new_game_button_pressed()` | No cloud restore block/pending restore | Slot Picker, or empty-account new-game path |
| Main Menu → Continue | `_on_continue_game_button_pressed()` | No cloud restore block/pending restore | Continue panel; button disabled if no filled slots |
| Slot card | `_on_slot_picker_slot_selected(slot)` | Valid slot index, no active transition, no pending stash intent | Slot transition → Character Select |
| Continue slot | `_on_continue_panel_slot_load_requested(slot)` | Slot summary loadable, no current read/transition, card exists | Async read → Continue transition → restore |
| Character portrait | `_on_portrait_pressed(class)` | Character Select visible | Selected class/portrait/hero option updates |
| Character Start | `_on_character_start_pressed()` | No pending stash/orb transfer for target slot | First run → tutorial dungeon; established profile → Hub |
| Character Cancel | `_on_cancel_character_select_pressed()` | No special busy state | Return Main Menu, clear pending slot |
| Hub Dungeon CTA | opens Tier Select | Hub state and any pending-choice gates | Tier Select reveal |
| Tier Start | `_on_tier_start_pressed()` | Not preparation busy, condition overlay closed, button enabled, no duplicate descend tap | Selected dungeon run starts |
| Tier Cancel | `_on_tier_cancel_pressed()` | Not already closing | Return Hub; close animation may be skipped for reduced motion/headless |
| Run Descend | `_on_descend_button_pressed()` | Status stairs_choice or room_clear_descend_armed; no transition; not overweight | Optional chest warning → resolve stairs → Meta Map if children exist |
| Run Escape | `_on_escape_button_pressed()` | Escape not tutorial-locked; `can_escape_dungeon()` true | Escape confirmation, simulation pause |
| Escape confirm | `_perform_escape_run()` | Revalidates tutorial lock and can_escape | end_run(escaped); on save failure run remains active |
| MetaMap child Enter | `_on_meta_map_node_selected(node_id)` | Child was confirmed by overlay and Main revalidates available child | Node transition → select node → new room |
| Event choice | `_on_event_choice_selected(event, choice)` | EventModal selected an enabled choice | Resolve event; show outcome |
| Event Continue/dismiss | `_on_event_dismissed(event)` | Outcome ready and modal dismissed | Finalize event; may chain another event or clear node |
| Results Back | `_on_results_back_to_hub_pressed()` | Results Back enabled; league settlement can be left | Hub or Main Menu depending on selected hero |
| Results Run Again | `_on_results_run_again_pressed()` | Run Again enabled; league result settled | Tier Select, or Atlas/Sigils branch for specific result states |

Sources: `Main.gd:18030-18040, 18267-18345, 20860-20910, 23345-23465, 23472-23535, 6019-6115, 7502-7528, 26958-27095, 27349-27405`.

## 3. Main Menu conditional visibility

`_refresh_main_menu_league_buttons()` derives the visible set from `_league_mode`, remembered online session and age eligibility:

- league mode empty: Continue Online/Login/Play Offline (subject to account and age conditions);
- offline mode: New Game/Continue Game/League Back;
- iOS hides Quit;
- online mode hides normal MainMenu content and shows LeaguePanel instead.

The Continue Game button is disabled if a cloud restore is pending or there are no filled save slots. New Game and Continue handlers independently recheck cloud restore state; a visible button is not a guarantee that the operation can proceed.

Sources: `Main.gd:9422-9455, 28820-28842`.

## 4. Tier Select dynamic gates

- `TierStartButton.disabled` reflects the selected tier's locked state, except paywall-locked options deliberately keep the button enabled so the click can open the paywall.
- The handler separately rejects if dungeon preparation is busy, condition overlay is open, button disabled or a previous start is still in progress.
- Preparation can be asynchronous and is refreshed after dungeon selection; clicking during preparation is rejected.
- Prev/Next cycle the selected dungeon and trigger UI/room preparation; Cancel returns to Hub.

Therefore visual caption “DESCEND” alone is not enough. The bot must read current selected dungeon, lock/preparation state and verify that the Run Panel actually appears after Start.

Sources: `Main.gd:7782-7805, 8910-9010, 20860-20910`.

## 5. Descend / Escape / Results gates

### Descend
- `_update_run_descend_state(can_descend)` sets `disabled = !can_descend`, lock visual and attention.
- `can_descend` is derived from RunController state and is further suppressed for active league sandbox.
- Handler rechecks status/armed and overweight.
- If any chest remains, the first press opens a warning; second press with `chest_confirmed=true` continues.
- `resolve_stairs_choice()` can handle the transition itself; otherwise Main reads available children and opens Meta Map.
- No available children means no map is opened; terminal completion path is separate.

### Escape
- Escape is hidden during opening tutorial (except its later map-introduction phase).
- Handler checks `can_escape_dungeon()` before opening confirmation and again before committing.
- If `end_run(escaped)` save fails, Main displays error and leaves run active. The bot must not assume retreat succeeded just because the confirmation button was pressed.

### Results
- Results buttons are disabled while reveal animation is still running.
- Run Again can remain disabled while league result is unsettled or missing receipt.
- Results Back and Run Again are not always the same destination; Atlas Tower/defeat has a Sigils branch.

Sources: `Main.gd:16732-16742, 17060-17080, 20260-20290, 26958-27095, 27349-27405`.

## 6. Input/action transaction protocol

For every navigation control, the safe sequence is:

1. Recognize current surface and target control.
2. Check enabled/disabled/visible state and relevant modal/transition gates.
3. Tap once (complete press/release).
4. Wait for the matching state transition, not just button animation.
5. Verify the destination screen plus expected run/slot/node identity.
6. If no state change, inspect status/error/confirmation before retrying.

Examples:
- New Game: after slot tap, wait for Character Select; do not tap portrait while slot transition is active.
- Character Start: determine whether first-run branch should open tutorial dungeon or established profile should return to Hub.
- Descend: chest warning is a separate confirmation; map opens only after actual route resolution.
- Escape: successful end requires terminal escaped status and settlement/results, not only modal close.
- Results Run Again: inspect Atlas branch before expecting Tier Select.

## 7. Remaining navigation work

- Complete full list of screen surfaces and dynamic controls with exact visible/disabled gates.
- Map all modal confirmation buttons to callbacks and their cancel/back paths.
- Verify every transition's postcondition event (screen_arrived, node selected, floor identity changed, results visible).
- Inspect online/league account branch separately; it has additional login/create/restore screens.
- Finish topmost z-order and Back dispatcher precedence.

No APK build, Android-bot change or device experiment.
