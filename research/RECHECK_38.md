# RECHECK_38 — Settings, enemy roster, slot-card gestures and remaining UI roots

Дата: 2026-12-27. Фокус: navigation-relevant behavior in remaining exported UI scenes; combat/skill mechanics intentionally excluded.

## 1. SettingsPanel

SettingsPanel PackedScene is a thin root; the visible settings UI is built dynamically in _build_ui(). It includes:
- language selection;
- master/music/SFX/UI volume sliders and mute toggles;
- accessibility toggles: reduce screen shake, visual flashes, particle density and UI motion;
- privacy/terms links;
- tutorial skip and Tutorial Index;
- offline progress export/import;
- account button when available.

### Entry and pause ownership
- Main Menu Settings opens panel without run pause.
- Hub Gear opens panel without run pause.
- Run Settings requires active run, no training controller and panel closed; it sets _run_settings_pause_held and calls _pause_run_timer() before opening.
- If opened over FightOverlay, panel gets z_index=200 and Main hides visible combat VFX/flash/screen-fader layers; close restores exactly the layers it hid.
- Closing flushes audio preferences, dismisses the modal, hides it, emits panel_closed and restores prior focus. Main's panel_closed/visibility_changed handlers release the run-settings pause once; the held flag prevents duplicate resume.
- Back uses UIConstants.route_back_input() → Main dispatcher → _on_close_pressed(); its local _unhandled_key_input fallback is not a second independent close when dispatcher handled the event.

### Side effects
- Accessibility settings are written to AudioManager and marked dirty; UI motion/flash options affect presentations such as ChestPresentation.
- Account button opens PurchaseAccountPanel.
- Tutorial Index opens TutorialIndexPanel.
- Progress export/import is disabled in online mode and while transfer is busy. Export uses native file dialog when supported, otherwise clipboard. Import uses native file dialog or clipboard; successful import reloads Main scene, invalid/newer-version input displays an error status.

**CONFIRMED:** only Run Settings owns a run pause; Main Menu/Hub Settings do not.  
**CONFIRMED:** closing Settings flushes preferences and releases the pause owner.  
**PARTIAL:** all transfer/import validation branches are not exhaustively audited here.

## 2. EnemyRosterPanel → EnemyInfoModal

EnemyRosterPanel preallocates up to MAX_CELLS enemy cells plus a boss cell. set_dungeon() fills ids and determines revealed state from killed_ids and encountered_ids:
- unknown entries remain silhouettes;
- encountered/killed entries show revealed icon/style;
- boss has separate reveal pip: Unknown, Encountered or Slain ×N;
- newly revealed enemies can play staggered flash.

A non-empty enemy id is tappable even if currently shown as a silhouette; tapping emits enemy_clicked. Main routes this to EnemyInfoModal, so the cell tap opens an information modal rather than selecting a dungeon/starting a run.

EnemyInfoModal:
- creates a dynamic CanvasLayer at MODAL_LAYER_INDEX=128;
- uses its own close button and Main Back surface action _dismiss;
- left/right keyboard actions and horizontal swipe page through roster ids;
- downward swipe dismisses only when gesture began in header/portrait region;
- in-run bestiary entry sets _run_bestiary_pause_held and pauses run; modal visibility change/close releases that pause;
- TierSelect roster browsing does not acquire the in-run pause owner.

**CONFIRMED:** clicking an enemy cell is an info-navigation action, not a game-start action.  
**CONFIRMED:** in-run bestiary has explicit pause/release ownership.

## 3. SlotCard tap safety

SlotCard builds its layout dynamically and uses a separate Delete button signal. Card selection is not fired on any touch-down:
- tap is tracked by pointer id and origin;
- release must be on the same pointer and inside the same card;
- total drag distance must remain below 10 px;
- touch cancel, focus loss or visibility loss clears pending tap;
- empty/unloadable cards ignore tap unless explicitly marked empty_interactive;
- Delete emits a separate slot_card_delete_pressed signal.

This prevents a scroll/drag gesture from being treated as slot selection. Bot observer should wait for release and use the same-card tap; a touch-down alone is not a completed selection.

## 4. Remaining scene-root classification

| PackedScene | Static/dynamic observation | Current scope |
|---|---|---|
| SettingsPanel | thin root; UI built in script | analyzed above |
| EnemyRosterPanel | root panel; cells and labels created in script | analyzed above |
| EnemyInfoModal | root Control; CanvasLayer/card/chips built dynamically | navigation analyzed; enemy data mechanics excluded |
| SlotCard | root PanelContainer; layout built in _init | tap semantics analyzed |
| DungeonConditionCard | rich static card/scroll hierarchy; Main owns behavior | preparation logic already covered in earlier reports |
| CurrencyRow | simple HBox with name/value labels | reusable display component |
| InventoryItemRow | simple HBox with name/description; presentation only | no interaction or inventory mutation |
| ActiveSkillsPanel | substantial static hierarchy plus dynamic skill list | parked per current scope |
| OfflineReportPanel | static summary/scroll layout | idle/offline activity parked |
| IdlePickerPanel | static detail/loot/reward layout | idle activity parked |
| CosmeticsPanel | static scroll/page hierarchy plus dynamic content | account/cosmetics parked |
| SubclassPickPanel | static header/backdrop; choice content dynamic | progression choice parked |
| StudioIntro | thin root + script | intro/presentation coverage pending |
| ChestPresentation | analyzed in RECHECK_37 | done |

No conclusion is drawn from scene root alone about runtime child creation; scripts may add controls after instantiation.

## 5. Observer notes

- Settings visible during active run means run timer should be paused only when _run_settings_pause_held is true; after close verify resume rather than assuming it.
- EnemyInfoModal can appear over TierSelect or RunPanel. Determine its owner context before assuming a run pause.
- SlotCard selection requires completed tap/release; do not activate from touch-down or a dragged scroll.
- Accessibility motion/flash preferences can shorten or reduce presentation effects; do not use animation duration as the only state proof.

## 6. Next work

- Finish the remaining navigation-critical scene/script links: StudioIntro, subclass selection handoff, any remaining confirmation surfaces and dynamic CanvasLayers.
- Complete the full exported gameplay PackedScene inventory and 252-script coverage audit.
- IdlePicker/OfflineReport/Cosmetics remain parked unless the user expands scope.
- Skills/combat analysis remains parked.

Research is not complete. No APK build, bot changes or phone tests.
