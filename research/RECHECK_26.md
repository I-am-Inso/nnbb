# RECHECK_26 — Run status matrix, opening tutorial state machine, back dispatch and special room UI branches

Дата: 2026-12-27  
Фокус: game flow, dungeon navigation, screen/modal transitions and recovery only.

## 1. Run status matrix

RunController has six declared statuses:

| Status | Meaning | Entry/transition evidence | What the UI/automation should do |
|---|---|---|---|
| `running` | Normal run simulation and room exploration | `start_run()`; `select_meta_map_node()`; resumed stairs choice | Continue observing room/map state; movement may be accepted if no overlay/pause. |
| `stairs_choice` | Hero is in stairs descent area and the exit choice is armed | `_queue_stairs_choice()` | Do not assume map is already open; use descend flow and verify children/map overlay. |
| `completed` | Dungeon run completed | Final boss node with no children / terminal completion | Wait for possible dungeon outro/finale before results. |
| `defeated` | Run ended by death/failure | HP reaches zero, trap defeat, or explicit end_run(defeated) | Wait for result settlement and results surface; run no longer active. |
| `escaped` | User accepted retreat | `end_run(escaped)`, only if `can_escape_dungeon()` | Wait for settlement/results; do not treat as ordinary map close. |
| `timed_out` | Simulation timeout | `simulate_until_terminal(max_ticks)`; league active sandbox 18,000-step limit | Terminal handling path; ordinary live-device occurrence not confirmed. |

### Two distinctions that matter

- `RunLifecycleService.has_active_run()` returns true only for `running` and `stairs_choice`. A terminal run may remain loaded for Results but is no longer an active run.
- Pause is not a RunController status. `_sim_paused`, SceneTree pause, pause-depth and active presentation/modal state live in Main/UI layer. Therefore `status=running` does not mean the simulation is currently advancing.

### Pending overlays are also not statuses

- `meta_map_overlay_pending` means the next Meta Map surface is due.
- `_pending_overlay_emit` stores children and optional dwell countdown.
- `pending_event_outcome` means an event result is awaiting Continue/finalization.
- `fight_overlay_closing` and pending rewards can delay the map/next action.

A bot should not collapse these into one generic “loading” state. They represent different handoffs with different completion conditions.

Sources: `RunController.gd:186-191, 1084-1277, 1308-1450, 3978-3993, 6521-6665`; `RunLifecycleService.gd:2385-2395`; `Main.gd:3310-3410, 6582-6595`.

## 2. First-run opening tutorial is a separate navigation mode

**CONFIRMED.** First-run tutorial is not just text over the normal game. It changes floor generation, movement permissions, action availability and minimap visibility.

### Fixed tutorial floor
- `RunController._initialize_opening_floor()` builds a fixed layout from economy opening_tutorial config, with fixed spawn, lore tablet, kit chest, secret wall/chest, enemies and stairs.
- It does not use the normal procedural floor generator for the active opening stage.
- `DungeonFloorView.get_minimap_snapshot()` returns `suppressed=true` for opening floor. A blank/hidden minimap here is intentional.
- Opening target tiles are supplied separately by `get_opening_tutorial_state()` (kit/lore, first enemy, cracked wall, stairs).

### Stage machine

| Stage | What changes / required progress | Navigation/UI restriction |
|---|---|---|
| `arrival` | Opening speech acknowledged → `kit` | Movement restricted; initial intro. |
| `kit` | Read/close initial lore, then open starting kit chest → `equip` | Movement constrained to arrival bounds; kit chest cannot be collected before lore closes. |
| `equip` | Equip all required gear and assign consumables → `enemy` | Movement blocked; inventory remains the required surface. |
| `enemy` | First marked enemy is engaged/defeated; grants transmutation orb → `transmute` | Only first marked enemy may engage in this stage; movement constrained to pre-orb bounds. |
| `transmute` | Apply orb to weapon → `secret` | Movement blocked while the inventory lesson is active. |
| `secret` | Reach/open cracked wall and enter secret section | Secret target has special visible/range checks; later opening encounter may grant salvage item. |
| `salvage` | Salvage the tutorial item → `secret` | Movement blocked while inventory lesson is active. |
| `enhance` (conditional) | Final opening encounter can grant binding tablet; enhance armor, then return to prior stage | Movement blocked during the inventory lesson. |
| `talent` | Claim secret chest XP; unlock talent → `descend` | Movement blocked until talent action completes. |
| `descend` | Walk to stairs and activate Descend → `meta_map` | Ordinary navigation resumes, but opening tutorial still controls map introduction. |
| `meta_map` | Map hint/speech acknowledged → `complete` | Opening tutorial ends; standard room graph navigation now applies. |
| `complete` | Normal mode | Ordinary minimap/procgen navigation. |

Some steps are conditional (salvage/enhance) and stage returns depend on the exact opening encounter/reward path. This table describes the confirmed state transitions, not a mandatory identical sequence for every account/league variant.

### Action gating
- `Main._opening_action_locked()` gates inventory, talents, closing inventory/talents, escape, skills and gear destruction based on stage.
- `RunController._opening_can_step()` blocks all movement during arrival/equip/transmute/salvage/enhance/talent; during kit/enemy only allows movement inside configured rectangles.
- `_opening_enemy_can_engage()` permits only the first marked enemy in enemy stage; later opening enemies become eligible in secret/descend.
- `_set_opening_stage()` clears queued_path and queued_target every time the stage changes.
- Opening tutorial progress is stored inside hero progression/run save; global TutorialDirector seen/completed/skipped state is stored separately.

**Implication:** the bot needs an explicit `opening_tutorial_mode`. Before `complete`, don't use ordinary minimap routing, don't assume all controls are enabled, and don't interpret blocked movement as pathfinding failure.

Sources: `RunController.gd:3120-3285, 3285-3415, 4530-4545, 12145-12165, 23715-23735, 24805-24825, 25640-25660`; `Main.gd:18997-19035, 20386-20565`; `DungeonFloorView.gd:7616-7650`.

## 3. Back dispatcher: exact semantics and important no-op surfaces

Main enumerates dozens of possible back surfaces and picks the topmost visible one by CanvasLayer/layer/z-order. It does not simply close the most recently opened window.

### Important entries

| Surface | Back action | Actual behavior |
|---|---|---|
| Slot transition | `request_back` | Skip/commit the transition, not cancel the slot choice. |
| New Game intro | `_input` | Passes Escape to intro; can skip/advance intro. |
| Dungeon transition | Early return before dispatch | Back ignored while transition exists. |
| Tutorial popup | `_input` | Popup-specific behavior; may dismiss/advance/skip. |
| Event Modal | Empty action | Dispatcher consumes Back; event remains until choice/outcome Continue. |
| Echo draft modal | Empty action | Back does not automatically resolve it. |
| MetaMap overlay | `dismiss_confirmation` | Closes a node/escape confirmation if one exists; with no confirmation it does not close the map. |
| Shop overlay | Main close handler | Closes shop and resumes run timer if opened from run. |
| Escape confirm overlay | `queue_free` | Dismisses confirmation, not necessarily run. |
| Run panel (no overlay) | `_on_escape_button_pressed` | Opens retreat/escape flow, not menu. |
| Results panel | `_on_results_back_to_hub_pressed` | Returns to hub. |

### Correction/clarification: Meta Map Back is not Flee
`MetaMapSelectOverlay.dismiss_confirmation()` only frees `_close_confirm_overlay` or `_node_confirm_panel`; it does not hide the map when no confirmation exists. The map's own close button opens a separate confirmation with Press On / Flee Dungeon. Only Flee Dungeon emits `escape_requested`.

**Automation rule:** don't send hardware Back as a substitute for any named button. First identify the topmost surface and its registered action; if action is empty or no-op, use the actual UI control or wait for the state to change.

Sources: `Main.gd:2574-2710`; `MetaMapSelectOverlay.gd:860-889`; `SlotTransitionPresentation.gd:453-485`.

## 4. Special room UI/state branches

These are not all ordinary dungeon floor interactions. Some create a separate modal/presentation; some replace the normal room view.

| Room/interaction | UI branch | Simulation behavior | Completion condition |
|---|---|---|---|
| Event | EventModal over Meta Map | Map stays visible; event choice/outcome handoff | EventModal Continue → finalize; possible chained event. |
| Shop | Shop overlay | Pauses run if opened from run; `shop_overlay_open=true` | Close animation completes; state flag false; force-resume run timer. |
| Fountain | FountainRitualPresentation | Begins a scoped ritual, clears nav path, pauses timer; commits only after presentation callback | Ritual finished/cancelled, scope cleared, resume timer, replay pending Meta Map if any. |
| Treasure door | TreasureDoorPresentation | Starts presentation and pauses timer | Presentation finished receipt; resume timer and sync keys-held bar. |
| Trap chamber | Instantiates `TrapLabNative.tscn` | Normal RunController `advance_step()` returns immediately for trap; separate TrapLab view drives its own state and syncs floor state | chamber_finished → finish_trap_chamber; reward must be claimed for success; zero HP failure can end run. |
| Boss/elite entry | DungeonTransition + room preparation/EncounterIntro | Transition/cinematic blocks normal run tick | Covered transition, room ready, reveal; boss intro/outro may add more gates. |
| Dungeon completion | DungeonOutroCinematic / possible finale | Results may be deliberately suppressed while cinematic plays | Outro finished → autosave → Results surface. |

### Trap scope identity
Trap view is tied to a scope tuple including RunController instance, run_id, dungeon_id, seed, current node and trap fingerprint. If any identity changes, the old view is detached. This is a useful pattern for future automation: never let an overlay from a prior run/node remain authoritative.

### Shop and presentation pause ownership
Shop, fountain, treasure door and chest presentations do not all share one pause API. Some use pause depth, some maintain their own scope/flag. The bot should observe the actual presentation surface and wait for its completion rather than infer that every overlay behaves like Meta Map.

Sources: `Main.gd:6174-6305, 6774-6820, 7172-7240, 7527-7545, 14584-14670, 22951-23010`; `RunController.gd:1084-1095, 1308-1375, 1428-1450, 4484-4510`.

## 5. Terminal completion is not always immediate Results

A terminal status can trigger more presentation:
- RunController marks `completed` and finalizes dungeon progression.
- Main may suppress Results and start `DungeonOutroCinematic`.
- On outro finish, Main marks it seen, autosaves, fades and then shows Results using the stored summary.
- Finale/Atlas flows can introduce additional surfaces.

Therefore a bot should detect terminal status/result state and then wait for the actual Results panel. A screen transition directly from Run Panel to Results is not guaranteed.

## 6. State observer implications

The bot's internal state should include at least:
- `run_status` (six values above);
- `simulation_paused` and `pause_owner`;
- `opening_tutorial_stage`;
- `room_type`;
- `topmost_surface`;
- `transition_kind/phase`;
- `pending_event_outcome/chain`;
- `meta_map_overlay_pending`;
- `floor_identity`;
- `terminal_presentation_pending`.

The same visible Run Panel can represent ordinary exploration, a paused shop/fountain/door presentation, a trap-room handoff, a tutorial-locked stage, or a terminal outro handoff. A single screenshot label is insufficient.

## 7. Next focused pass

1. Complete every room type's entry/exit signal chain, including treasure/fountain/shop/trap and Atlas-specific blacksmith/statue/checkpoint.
2. Enumerate all pause owners and ensure every start has a matching completion/cancel/recovery path.
3. Inspect Main.tscn and 55 scenes to map stable control paths, z-order and anchors.
4. Trace all ways the app can be interrupted while a transition/presentation is active; confirm restore behavior and stale overlay cleanup.
5. Audit the remaining screen/controller/presentation scripts, excluding skills/combat mechanics.

Никаких APK не собирали; Android-бот не меняли; устройство не использовали.
