# RECHECK_36 — Portrait/landscape navigation matrix and screen observer model

Дата: 2026-12-27. Фокус: orientation-dependent layouts, safe area, base screen vs overlays, stable transition signals and action postconditions.

## 1. Orientation model

UIScaleService uses two logical content sizes:
- portrait: 720×1280;
- landscape: 1280×720.

On window size change it switches Window.content_scale_size according to width > height. It calculates scale from physical screen DPI and resolution, clamps scale factor to 1.0–2.5 and font multiplier to 1.0–2.0. Minimum touch target starts at 44 px × scale.

SafeAreaRoot applies physical display safe-area margins only on Android/iOS. It converts window safe-area coordinates into viewport coordinates; invalid/implausible margins fall back to fixed 16 px left/right and 32 px top/bottom. It recomputes on viewport resize.

ThemeManager reapplies UI scale and mobile layout tokens after root-window resize. It enforces minimum touch targets and updates hub popup/skills widths. Inventory has its own deferred viewport layout refresh; other complex panels connect their own resized callbacks.

**CONFIRMED:** fixed screenshot coordinates are not stable across orientation, device scale, safe area or keyboard visibility.  
**CONFIRMED:** portrait and landscape are two authored logical layouts, not simply the same screen stretched.

## 2. Navigation-critical orientation matrix

| Surface | Portrait | Landscape | Observer implication |
|---|---|---|---|
| Main Menu | Base 720×1280 content; safe-area inset | Base 1280×720 content; safe-area inset | Prefer button labels + panel visibility; no fixed button coordinates |
| Character Select | 720-wide canvas; 4 class portraits in 2×2 grid; class info and name/actions lower in the panel | Width capped at 1480; portrait selection on left ~47%, detail panel on right; name/start/cancel pinned along bottom | Recompute class portrait and Start/Cancel targets after orientation |
| Character sheet in Hub | 720×1280 design; equipment-room visual hidden; summary and attributes use portrait rows | 1590×854 design; equipment-room and summary frame visible; detail pane on right | Same character tab has different node visibility and geometry |
| Tier Select | Enemy roster 688×212; compact roster; no side info plate; preparation hint/add controls return to bottom/action row | Enemy roster 360×420; dungeon info plate and subtitle on left; roster and actions on right; subtitle can scroll | Detect panel by title and Start button, not roster position |
| MetaMap | Map view min size 672×892; node confirmation overlays map with stronger scrim | Map unconstrained; node confirmation reserves at least 480 px side column and lighter scrim | Selected node confirmation shifts map geometry; recalc tap target after opening it |
| Inventory | Card width 720; equipment/currency belt and items in vertical arrangement; backpack list is one column | Full-rect card; equipment and belt reparent into a vertical stack; backpack can use 4 columns | List item rows and grid cells are different targets; preserve item identity across resize |
| Shop overlay | Restores authored portrait offsets; detail/exchange layout uses compact text | Three-column buy / currency exchange / detail layout; exchange controls move into central column; buy action may move/hide depending on exchange mode | Item row/detail/Buy anchors move; also stock can be async |
| Hub popup / Skills overlay | Popup margins 12/24 based on available width; skills card constrained to safe width | Reduced horizontal inset; popup/skills cards use full available height/width constraints | Safe-area width changes panel bounds |

### Specific responsive behavior

- Character Select listens to panel resize and recalculates portrait size, grid origin, info card, name input and Start/Cancel controls.
- Tier Select listens to panel resize. In portrait, the info plate is removed and original offsets restored; in landscape it is created and controls are explicitly positioned in two columns.
- MetaMapSelectOverlay listens to resize. In portrait node confirmation occupies the map area; in landscape it moves into a right-side reserve column. Return-to-current-layer button is anchored bottom-right and is shown only when the map is scrolled away from current layer.
- InventoryPanel re-parents controls when orientation changes. It also preserves visible list anchor when switching one-column list ↔ four-column grid; salvage mode can suppress grid behavior.
- ShopOverlay recalculates columns when resized; portrait offsets are restored before applying compact detail layout.
- Character name keyboard lift is separately computed from virtual keyboard height; after submit the keyboard is hidden and lift resets.

## 3. Base screen and overlay hierarchy

The observer must distinguish a base screen from overlays that leave it visible underneath.

Base screen candidates:
- MainMenuPanel;
- GameMenuPanel (Hub);
- CharacterSelectPanel;
- TierSelectPanel;
- RunPanel;
- ResultsPanel;
- LeaguePanel;
- Training screen.

Overlay/presentation examples:
- RunPanel + nested FightOverlay;
- RunPanel + MetaMapSelectOverlay;
- RunPanel + EventModal;
- RunPanel + TrapLabNative;
- RunPanel or Hub + ShopOverlay;
- RunPanel + AtlasTowerFlow CanvasLayer screen;
- RunPanel + fountain/treasure/chest/cinematic presentation;
- any base panel + confirmation modal.

Therefore one boolean such as RunPanel.visible cannot identify the active interaction surface.

## 4. Screen-change signals are incomplete

Main emits screen_changed / screen_arrived events for:
- main_menu;
- game_menu (Hub);
- character_select;
- run_panel;
- training.

The inspected Main implementation does not emit a matching screen_changed event for ResultsPanel, and MetaMap/Shop/Event/TrapLab/Atlas special overlays are not base-screen changes. ResultsPanel is set visible separately and uses reveal animation/action gating.

Thus a future observer should use:
1. base panel visibility;
2. visible modal/presentation stack;
3. run status and current room/node;
4. transition/pending operation state;
5. semantic UI labels/buttons and enabled state.

Do not rely only on screen_changed events or only on a screen title.

## 5. Stable source-level state cues

### Base screen
- MainMenuPanel, GameMenuPanel, CharacterSelectPanel, TierSelectPanel, RunPanel, ResultsPanel and LeaguePanel visibility.
- Character Select: selected class state, name field, Start/Cancel.
- Tier Select: selected dungeon/tier, preparation state, Start enabled/disabled.
- RunPanel: dungeon title/tier, room label, floor/layer pips, status line, HP/resource, Descend/Escape enabled state.
- ResultsPanel: status banner/outcome, rewards, Back/Run Again buttons.

### Run and room
RunController.get_run_status_lite() includes status, run_id, dungeon_id, rooms_cleared, current_room_index, total_rooms/floors, elapsed_ticks, party HP/resource, awaiting_stairs, room_clear_descend_armed, in_combat/has_active_combat, current_enemy_id, meta_map_layer and meta_map_node_id.

Full state contains MetaMap, run status, current node, pending event, trap chamber and other persisted state. These are source-level internal data shapes, not a guaranteed public interface for a release Android bot.

Main QA helpers expose snapshots such as qa_get_run_state_snapshot() and qa_get_current_room_type(); RemoteControl is debug-only and disabled in release. Do not design production automation around QA-only calls unless the app is deliberately built with debug instrumentation.

### Overlay state
- MetaMap visible + node confirmation visible + available_children.
- EventModal visible + event id + choices/outcome.
- ShopOverlay visible + shop_overlay_open flag + stock loading/buying state.
- TrapLabNative instance + trap_scope + entry_ready + chamber status/reward_claimed.
- AtlasTowerFlow pending_screen and current CanvasLayer panel.
- Fountain/Treasure presentation active/committed/revealed/cancel reason.
- Escape/route/condition confirmation visible.

## 6. Transition preconditions and postconditions

| Action | Preconditions | Expected postcondition | Do not assume |
|---|---|---|---|
| Main Menu → New Game | no cloud restore block; slot selection accepted | SlotPicker visible, then Character Select after slot flow | Slot picker immediately creates profile |
| Slot overwrite | occupied slot; both confirms accepted | Slot Transition → Character Select | second confirm already reset profile |
| Character Start, first run | valid class/name, no transition busy | RunPanel; opening tutorial Rat Nest T1; minimap intentionally suppressed | normal Hub/Tier Select flow |
| Character Start, established profile | valid class/name | Hub/GameMenuPanel | immediate dungeon |
| Hub → Tier Select | hub dungeon CTA accepted | TierSelect visible with current dungeon selection | start run before Start action |
| Tier Start | prep/condition/paywall/duplicate guards pass | DungeonTransition then RunPanel active run | tap accepted before transition finishes |
| Run → MetaMap | room clear / stairs state; not overweight; no blocking chest warning | MetaMap visible with available children | every drawn node is selectable |
| MetaMap node select | available child/return scope; tap+confirm | DungeonTransition then new room state | node selection complete at first tap |
| Event choice | choice requirements pass | outcome displayed; Continue finalizes node; possible chained event | Back chooses/cancels event |
| Shop open | merchant or Hub shop action accepted | ShopOverlay visible; in-run pause and shop flag true | room clear while shop open |
| Fountain | valid adjacent interactable fountain and matching scope | commit claim + node clear at internal commit point; map replay after presentation | animation end is commit point |
| Treasure Door | key valid; door transaction accepted | key consumed/door open; optional presentation | skip animation rolls back unlock |
| TrapLab | trap node selected; generation scope valid; entry ready | native chamber view; own simulation state | Back closes TrapLab |
| Atlas screen | pending screen state valid | relevant panel shown and run paused | all Atlas panels close via Back |
| Run terminal | completed/defeated/escaped and settlement accepted | ResultsPanel visible; actions only after reveal/settlement | terminal status alone means Results buttons are ready |
| Results Back | reveal finished and no league settlement lock | Hub or Main Menu depending selected hero | always returns to Hub |

## 7. Coordinate invalidation and safe tap protocol

Invalidate cached coordinates after:
- orientation change;
- root/window resize or safe-area change;
- virtual keyboard show/hide;
- opening/closing MetaMap node confirmation;
- Shop portrait/landscape re-layout or switching exchange/detail state;
- Inventory list/grid reparent;
- any panel animation that changes bounds;
- Fountain/Treasure presentation cancellation caused by geometry change.

Before each tap:
1. Re-identify base screen and top modal/presentation.
2. Confirm target semantic label and current enabled state.
3. Re-read viewport dimensions and safe-area bounds.
4. Tap once.
5. Wait for the expected state transition; do not repeat tap while transition/request is pending.
6. Verify postcondition from panel visibility + room/node/status/transaction state.

## 8. Evidence limits

- CONFIRMED: authored responsive branches and logical viewport sizes.
- CONFIRMED: major base screen visibility transitions and several source-level run state snapshots.
- PARTIAL: some transient screens (cinematics, overlays and Atlas panels) have independent resize/layout logic not fully catalogued.
- UNVERIFIED: actual touch hitboxes, safe-area values, font metrics and timing on a physical Android device.
- STATIC RISK: orientation changes can cancel room presentations; observer must re-acquire state after the cancellation and not assume the underlying transaction rolled back.

Следующий проход: remaining imported screen resources / scene links and all remaining dynamic UI surfaces; then final coverage audit of all 252 recovered scripts and 55 PackedScenes. Research is not complete.

Без APK build, bot changes или phone tests.
