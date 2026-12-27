# RECHECK_27 — Simulation pause ownership, special overlays and stable UI anchors

Дата: 2026-12-27  
Фокус: run pause/resume, UI state ownership, touch-safe input and screen-observer anchors. Навыки/боёвка не анализируются.

## 1. Как игра реально останавливает движение

There are three separate mechanisms, not one pause flag:

1. **Run timer pause depth** — `Main._pause_run_timer()` increments `_run_timer_pause_depth`, sets `_sim_paused=true`, cancels pending tile/prop gestures, stops the timer and clears render accumulator.
2. **Main process guards** — `Main._process()` advances `RunController.advance_step()` only when active run exists, `_sim_paused=false`, no trap view, no transition, no boss cinematic/intro, no tutorial/hero-thought hold and no other guard is active.
3. **Special presentation ownership** — trap, boss intro/outro, tutorial reading, transition and some cinematic states block the normal process through their own flags/view instances, not necessarily through pause depth.

Therefore reading `_sim_paused` alone is not sufficient. A bot should detect the actual blocking surface and transition flags where possible.

## 2. Pause owner inventory

| Owner / surface | Opens / acquires pause | Releases pause | Mechanism |
|---|---|---|---|
| Meta Map | `MetaMapSelectOverlay.show_for()` | `hide_overlay()` | pause then force-resume |
| Inventory | `InventoryUIController.open_inventory()` | `finish_inventory_close_restore()` | pause then force-resume |
| Talent/skills overlay | `SkillTreeUIController.open_skills_overlay()` | `close_skills_overlay()` | pause then force-resume |
| Hub popup from run | `Main._open_hub_popup()` | `_close_hub_popup()` | pause then force-resume |
| Shop from run | `_open_shop_overlay()` | `_close_shop_overlay()` | pause then force-resume |
| Achievements from run | `_open_achievements_overlay()` | `_close_achievements_overlay()` | pause then force-resume |
| Sigils/Atlas view from run | `_open_sigils_overlay()` | `_close_sigils_overlay()` | pause then force-resume |
| Run settings | `_on_run_settings_pressed()` | `_release_run_settings_pause()` | owned bool + decrementing resume |
| Enemy bestiary | `_on_run_bestiary_pressed()` | `_release_run_bestiary_pause()` | owned bool + decrementing resume |
| Active skills panel | visibility changed → pause | visibility changed → resume | owned bool + decrementing resume |
| Escape confirmation | `_on_escape_button_pressed()` | confirmation tree_exiting | pause then decrementing resume |
| Condition details | `_open_run_condition_details()` | `_close_condition_details()` | pause then decrementing resume |
| Fountain ritual | `_on_fountain_ritual_started()` | `_on_fountain_ritual_finished()` | owned bool + decrementing resume |
| Lore reveal presentation | `_on_lore_presentation_started()` | `_on_lore_presentation_finished()` | pause then decrementing resume |
| Lore reading modal | `_open_lore_entries()` | `_finish_lore_reading()` | separate owned bool + decrementing resume |
| Chest presentation | presentation_started signal | `_on_chest_presentation_finished()` | signal pair |
| Treasure door | `_on_treasure_door_started()` | `_on_treasure_door_finished()` | signal pair |
| Secret wall opening | `_update_secret_wall_approach()` | `_on_secret_opening_finished()` | owned bool + decrementing resume |
| Fight journal | `CombatUIController` opens journal | panel tree_exited | signal/one-shot tree exit |
| Atlas statue/pick/blacksmith | `AtlasTowerFlow._show_screen()` | screen tree_exited | pause + tree exit |
| Atlas modifier strip details | details_opened signal | details_closed signal | signal pair |

Tutorial reading cards can stop the run through `_tutorial_holds_simulation()` without acquiring pause depth. Trap chamber replaces normal room simulation with its own view and has its own pause/speed controls.

Sources: `Main.gd:4839-4849, 7682-7710, 7205-7233, 7338-7445, 9290-9298, 13334-13406, 14592-14669, 14862-14904, 15203-15260, 23762-23795, 24880-24952, 27045-27051, 27743-27750, 29304-29338`; `InventoryUIController.gd:120-213`; `SkillTreeUIController.gd:180-260`; `CombatUIController.gd:1435-1448`; `AtlasTowerFlow.gd:45-120`; `MetaMapSelectOverlay.gd:275-345`.

## 3. Pause-depth semantics and static risk

- `_pause_run_timer()` increments a shared depth counter.
- `_resume_run_timer_if_needed()` decrements by one and resumes only when depth reaches zero and run status is active.
- `_force_resume_run_timer()` closes run reference panels, resets depth to zero and resumes if run status is active.
- Several overlays use force-resume rather than releasing their own counted pause. Their open paths generally close conflicting overlays first, but this is not a single central owner registry.

**STATIC RISK (not a confirmed runtime bug):** if two independently paused surfaces overlap and one uses force-resume while the other still expects to own a pause, the simulation may resume earlier than that second surface expects. The code has some cleanup/close ordering, but a full modal overlap audit is still needed. Future automation should never infer “paused” from only one flag or assume closing one overlay always means the simulation has resumed.

Also, `_run_timer_was_running` is assigned by pause/resume code but no read consumer was found in Main.gd. Do not treat it as an authoritative resume-state field.

## 4. Surfaces that look like modal windows but have different pause semantics

- Event Modal sits over Meta Map, whose pause is already held; EventModal itself does not call pause.
- Tutorial Popup may pause only when `guide_pauses_simulation=true` (reading mode); opening guide can be visible without this flag.
- Shop, inventory, talent overlay and some account overlays can be opened from either hub or run; they only acquire run pause when `*_opened_from_run` is true.
- TrapLabNative is not just a modal: Main's normal `advance_step` loop is disabled while its view exists; its own simulation updates floor state.
- Dungeon transition/boss intro/outro block simulation through separate booleans/instances, not pause depth.

This distinction is important for state classification: visible overlay, paused simulation, and independent simulation view are three different states.

## 5. Stable UI anchors discovered in Main.gd

The main scene has stable semantic paths in code. These are better future observer anchors than raw pixel coordinates, subject to runtime visibility and layout changes.

### Top-level menu
- `UIRoot/SafeAreaRoot/MainMenuPanel/MenuMargin/MenuVBox/NewGameMenuButton`
- `.../ContinueGameMenuButton`
- `.../SettingsMenuButton`
- `.../QuitMenuButton`

### Run panel
- `UIRoot/SafeAreaRoot/RunPanel`
- `RunPanel/RunMargin/VBox/FloorViewFrame/DungeonViewport`
- `DungeonViewport/WorldContainer/WorldViewport/DungeonFloorView`
- `DungeonViewport/ConditionIcons`
- `RunPanel/RunMargin/VBox/RunStatusLabel`
- `RunPanel/RunMargin/VBox/RunRoomLabel`
- `RunPanel/RunMargin/VBox/RunHealthLabel`
- `RunPanel/RunMargin/VBox/RunEnemyLabel`
- `RunPanel/RunMargin/VBox/ActionBar/DescendStack/DescendButton`
- `.../ActionBar/EscapeButton`
- `.../ActionBar/InventoryButton`
- `.../ActionBar/TalentsButton`
- `.../ActionBar/SkillsButton`

### Meta Map / slot / event
- Meta Map root: `MetaMapSelectOverlay`; `MetaMapView` is an embedded PackedScene with its own input/graph logic.
- Slot Picker and Continue panels create cards dynamically; card index is not equivalent to a permanent screen coordinate.
- EventModal creates its choice buttons dynamically from the event definition; choice list can vary per event and disabled requirements.

### Dynamic scene construction
Several UI scene resources are only thin roots with attached scripts; their children/cards/buttons are built at runtime. For example `MetaMapView` is a root Control with script, while `MetaMapSelectOverlay` embeds MetaMapView and builds confirmation panels dynamically; SlotPickerPanel/ContinueGamePanel build layout/cards in scripts; EventModal builds choice buttons per event.

**Implication:** do not assume the .scn file alone defines every visible button. For future screen recognition, combine script-defined semantic paths, runtime text, enabled/disabled state and image geometry. If a debug RemoteControl build is ever available, `ui_describe` can expose paths/roles/bboxes; in release, visual recognition must remain sufficient.

Sources: `Main.gd:107-110, 247, 304-323, 375, 408-425, 6390-6410`; `MetaMapView.gd:286-343, 589-645`; `MetaMapSelectOverlay.gd:741-889`; `SlotPickerPanel.gd:103-220, 383-451`; `ContinueGamePanel.gd:97-220, 384-556`; `EventModal.gd:133-322, 356-395, 435-472`.

## 6. Input cancellation and gesture safety

Pause acquisition cancels in-flight DungeonViewport tile gestures and clears prop tap approaches. MetaMapView resets pointer gestures on focus loss, application pause or visibility loss. This avoids a held press being committed after a modal/transition interrupts the gesture.

Future bot action protocol should:
1. wait for input surface to be visible and stable;
2. send a complete press/release pair;
3. verify the target accepted the action;
4. wait for any gesture cancellation or animation;
5. re-read the surface before the next action.

A long press/drag interrupted by app backgrounding must be treated as cancelled, not as a valid node/tile selection.

## 7. Next pass

- Complete the pause/overlay overlap matrix and identify all force-resume callers and their cleanup order.
- Inspect scene resources and all runtime-created controls for the Main, Meta Map, slot, event and special-room surfaces.
- Trace app pause/focus loss during each transition/presentation and whether the view/state is recreated or resumed.
- Audit special room handoffs (trap/shop/fountain/treasure/Atlas) with run/node/floor identity scopes.
- Continue excluding skill/combat build mechanics.

Никаких APK не собирали; Android-бот не меняли; устройство не использовали.
