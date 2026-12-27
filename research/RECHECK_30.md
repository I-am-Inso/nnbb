# RECHECK_30 — Main.tscn control tree, static overlays and dynamically instantiated screens

Дата: 2026-12-27  
Фокус: точная структура экранов и UI anchors для будущего screen observer.

## 1. Источник и метод

Ветка содержит исходный exported Godot resource tree (20,568 files). Main scene binary:
`assets/.godot/exported/133200997/export-4a24720ee5e787dbe30abc634fa3679d-Main.scn` (77,437 bytes, PackedScene), attached script `res://scenes/Main.gd`.

Проверены:
- binary string/node-name inventory Main PackedScene;
- script's `@onready` node paths;
- packed scene attachments and runtime-created overlays;
- separate PackedScene resources for MetaMapSelectOverlay, MetaMapView, EventModal, SlotPickerPanel, ContinueGamePanel.

This is static scene structure, not a live runtime tree snapshot. Visibility, dynamically inserted controls and some modals depend on current state.

## 2. Main root hierarchy

Main has one main UI root:

```text
Main
└── UIRoot
    └── SafeAreaRoot
        ├── RunPanel
        ├── MainMenuPanel
        ├── GameMenuPanel
        ├── CharacterSelectPanel
        ├── TierSelectPanel
        ├── DungeonConditionOverlay
        ├── EnemyInfoModal
        ├── InventoryOverlay
        ├── ShopOverlay
        ├── SkillsOverlay
        ├── AchievementsOverlay
        ├── SigilsOverlay
        ├── OfflineReportPanel
        ├── ResultsPanel
        ├── MetaMapSelectOverlay
        ├── EventModal
        ├── SubclassPickPanel
        ├── ActiveSkillsPanel
        └── SettingsPanel
    └── DebugOverlay
```

Some packed scene instances and dynamically loaded panels are attached under SafeAreaRoot at runtime. DebugOverlay is a sibling of SafeAreaRoot under UIRoot.

## 3. RunPanel tree

The static RunPanel includes:

- `RunBgRect` and `RunMargin/VBox`.
- `RunHeaderCard/HeaderVBox`: dungeon title, room type, keys-held bar and other header/status controls.
- `FloorViewFrame/DungeonViewport`: `WorldContainer/WorldViewport` is a SubViewport containing `DungeonFloorView`; overlays and condition icons sit over this view.
- `RunVitalsCard`: hero HP and enemy HP bars.
- `ActionBar`: Character, Inventory, Talents, Skills, Descend and Escape buttons.
- Run status, room, health, enemy and encounter-counter labels.
- `FightOverlay` is a child of RunPanel, not a separate top-level screen. It has its own header, bars, enemy params, fight log, VFX and floaters.

This is important for classification: when RunPanel is visible, FightOverlay can still be the dominant interaction surface. The bot must model `RunPanel + FightOverlay visibility` as a nested state.

### Stable navigation anchors from Main.gd

| Action | Node path |
|---|---|
| Open inventory/backpack | `UIRoot/SafeAreaRoot/RunPanel/RunMargin/VBox/RunBackpackButton` |
| Descend | `.../ActionBar/DescendStack/DescendButton` |
| Retreat | `.../ActionBar/EscapeButton` |
| Character | `.../ActionBar/CharacterButton` |
| Inventory | `.../ActionBar/InventoryButton` |
| Talents | `.../ActionBar/TalentsButton` |
| Skills | `.../ActionBar/SkillsButton` |
| Dungeon view | `.../FloorViewFrame/DungeonViewport` |
| World map renderer | `.../DungeonViewport/WorldContainer/WorldViewport/DungeonFloorView` |

The RunPanel action buttons are static nodes, but their enabled/visible states depend on run status, opening tutorial locks, overweight, current room and other conditions.

## 4. Main Menu / Hub / Character / Tier / Results

### Main Menu
Static controls:
- Continue Online / Login / Play Offline (when the corresponding account/league context is available);
- New Game;
- Continue Game;
- Settings;
- League Back;
- Quit.

Some menu buttons are conditionally hidden or enabled based on account and save state. The visible main menu is not a fixed identical button set.

### GameMenuPanel / Hub
Contains hero summary, Dungeon CTA, primary tile grid (Character, Talents, Shop, Inventory, Skills, Idle Farm), secondary pills (Achievements, Sigils, Lore, Stash), system row and HubOverlay popup.
HubOverlay contains a TabContainer with Character, Inventory, Talents and Skills tabs, plus close/header controls. Some tabs use dynamic rows/cards.

### Character Select
Contains class portrait buttons (Warrior/Mage/Rogue/Cleric), class info card, hero option selector, hero name field, Start and Cancel. Additional portrait/stat-preview controls can be added by `_ensure_character_select_polish()` at runtime.

### Tier Select
Contains dungeon selector/title/info, dungeon power/floor/level labels, modifier rows, Prev/Next and Tier Start/Cancel. The actual CTA can be disabled by pending preparation/requirements.

### Results
Contains status banner, combat summary, rewards, hero card, next-goals card, Run Again and Back. Results is a scrollable surface; actions may be below the fold on a small viewport.

## 5. Static vs dynamically loaded surfaces

### Static PackedScene children in Main
- MainMenuPanel, GameMenuPanel, CharacterSelectPanel, TierSelectPanel, RunPanel, ResultsPanel.
- InventoryOverlay/InventoryPanel, ShopOverlay, SkillsOverlay, AchievementsOverlay, SigilsOverlay.
- MetaMapSelectOverlay, EventModal, SubclassPickPanel, ActiveSkillsPanel, SettingsPanel.
- EnemyInfoModal, DungeonConditionOverlay, OfflineReportPanel, DebugOverlay.

### Dynamically added by Main / helper controllers
- SlotPickerPanel and ContinueGamePanel are loaded and added to SafeAreaRoot in `_initialize_save_slots()`; they are not permanent visible main-scene children.
- Escape confirmation, route confirmation, training result and lore codex panels are created dynamically.
- DungeonTransitionOverlay, SlotTransitionPresentation, NewGameIntro, DungeonOutroCinematic, FountainRitualPresentation, LoreRevealPresentation, TreasureDoorPresentation and EliteEchoPresentation are created as transient CanvasLayers/nodes.
- TrapLabNative is instantiated only for a trap room.
- AtlasTowerFlow creates Statue, Pick and Blacksmith screens based on pending tower state.

This means a static Main scene dump cannot describe all possible surfaces; script-driven dynamic creation is part of the actual UI architecture.

## 6. Separate scene resource structure

The exported PackedScenes confirm the following:

| Resource | Static tree | Dynamic content |
|---|---|---|
| Main.scn | Large root UI with many panels/controls | Additional overlays/panels at runtime |
| MetaMapSelectOverlay.scn | ContentPanel, MapDimOverlay, StatusScrimTop, ContentBox, Header, DungeonNameLabel, LayerProgressLabel, MapMargin, MetaMapView, KeysHeldBar, CloseButton | Node confirmation and escape confirmation |
| MetaMapView.scn | Root Control + MetaMapView.gd | Map nodes/edges/hit targets created from graph |
| EventModal.scn | Root Control + EventModal.gd | Choice buttons and outcome controls generated from event data |
| SlotPickerPanel.scn | Root Control + SlotPickerPanel.gd | Slot cards and overwrite confirmation UI generated at runtime |
| ContinueGamePanel.scn | Root Control + ContinueGamePanel.gd | Slot cards, load state and delete confirmation generated at runtime |
| TrapLabNative.scn | Root scene root | Trap grid, objects and native controls generated from layout/state |

**Confirmed:** MetaMapView/EventModal/SlotPickerPanel/ContinueGamePanel are not large fixed node trees with every button embedded in the scene resource. Their attached scripts construct controls dynamically.

Sources: exported scene resources listed above; `Main.gd:106-425, 4770-4810, 17135-17155, 22385-22410`; `MetaMapSelectOverlay.gd:1-130, 741-889`; `MetaMapView.gd:1-150, 286-343`; `EventModal.gd:1-322, 356-472`; `SlotPickerPanel.gd:1-220, 383-451`; `ContinueGamePanel.gd:1-220, 384-556`.

## 7. Observer implications

1. Use `SafeAreaRoot` as the coordinate parent for most screens, not the physical device edge.
2. RunPanel and FightOverlay are nested; identify both.
3. MainMenu, Hub, CharacterSelect, TierSelect and Results have stable static roots but dynamic visibility/conditional controls.
4. Slot, Continue and Event controls must be detected from current runtime content, not precomputed index positions.
5. MetaMap node hit targets are generated from the current graph and available_children; do not rely on fixed node coordinates.
6. Dynamic CanvasLayers can cover the entire UI without changing the underlying Main panel; inspect z-order/topmost surface.
7. For release-bot observation, rely on screenshot/text/geometry and known control semantics; debug RemoteControl UI descriptions are optional diagnostics only.

## 8. Next pass

- Extract complete signal/callback map for every navigation button and each screen's close/back behavior.
- Enumerate dynamic UI controls and their text/disabled state conditions.
- Map topmost CanvasLayer/z-order for every common modal/presentation.
- Compare portrait and landscape layouts for all navigation-critical surfaces.
- Then finish the room-specific handoff/recovery graph, especially TrapLab and Atlas Tower map screens.

No APK build, Android-bot change or device experiment.
