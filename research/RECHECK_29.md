# RECHECK_29 — UI scaling, orientation, safe area and coordinate stability

Дата: 2026-12-27  
Фокус: screen observer geometry and reliable touch coordinates for Android automation.

## 1. The game has a virtual viewport, not a fixed device-pixel layout

**CONFIRMED.**
- Base virtual viewport: 720×1280 portrait; 1280×720 landscape.
- `UIScaleService._sync_orientation()` switches `Window.content_scale_size` when physical orientation changes.
- `UIScaleService._compute_scale()` derives a scale factor from screen DPI and screen resolution, clamped to 1.0–2.5; font multiplier is clamped to 1.0–2.0.
- UI root and SafeAreaRoot are kept at scale 1.0; theme constants, font sizes, minimum button sizes and layout margins are adjusted instead.
- `Main._on_root_size_changed()` calls `ThemeManager.apply_ui_scale()` and relayouts visible hub/inventory surfaces.

Thus the same game on two phones can have different viewport coordinates and text/button sizes even when the screenshots are resized to the same output dimensions.

Sources: `UIScaleService.gd:1-74`; `ThemeManager.gd:28-119`; `Main.gd:2771-2788, 1270-1285`.

## 2. SafeAreaRoot uses actual Android/iOS display safe area

`SafeAreaRoot._apply_safe_area()`:
- applies only on Android/iOS;
- reads `DisplayServer.get_display_safe_area()` and `DisplayServer.window_get_size()`;
- converts physical insets into virtual viewport coordinates using separate x/y scale ratios;
- recomputes on viewport resize;
- falls back to left/right 16 px and top/bottom 32 px if window/safe-area geometry is invalid or implausible.

Background rectangles can deliberately bleed under safe-area margins, while interactive controls stay inside SafeAreaRoot. Therefore visible artwork can reach screen edges while clickable controls are inset.

Sources: `scripts/ui/SafeAreaRoot.gd:1-96`; `scripts/ui/UiBackgroundInjector.gd:71-149`; `Main.gd:106, 2771-2778`.

## 3. Responsive layout changes actual button and panel geometry

`ThemeManager.apply_mobile_layout_tokens()`:
- subtracts SafeAreaRoot margins from the usable viewport;
- changes hub popup side margins based on width;
- sizes popup cards to current available width/height;
- changes hub bottom margin based on available vertical space and orientation;
- applies minimum width/height to primary controls;
- enforces minimum touch target dimensions across Button and OptionButton descendants;
- reapplies shop controls and navigation icons after layout.

Primary button groups include run backpack, descend, inventory, tier/character start/cancel, Continue, Quit, hub inventory/tier, Results Run Again and Results Back. A separate set of run action bar buttons is re-themed and receives press/hover feedback.

Source: `ThemeManager.gd:47-119, 125-151, 175-188`; `Main.gd:6380-6420`.

## 4. Meta Map has orientation-specific geometry

`MetaMapSelectOverlay._layout_route()`:
- portrait: MetaMapView receives minimum size 672×892 and can scroll vertically;
- landscape: minimum size is reset and map uses available width;
- when node confirmation is open, it reserves at least 480 px or card width on the right in landscape; portrait confirmation is arranged differently.
- SafeAreaRoot margins are included in related modal/card layouts.

MetaMapView positions and hit radii are computed from its current size and map graph; screen-space node positions therefore change when viewport dimensions, orientation, safe area or confirmation panel state changes.

Sources: `MetaMapSelectOverlay.gd:92-128, 130-185`; `MetaMapView.gd:286-343, 431-551`.

## 5. Dynamic content affects button positions

The following surfaces create their child controls at runtime:
- SlotPickerPanel / ContinueGamePanel create slot cards from the current save-slot summary and current viewport.
- EventModal creates choice buttons from the selected event definition and its current requirements.
- MetaMapSelectOverlay creates node confirmation/escape confirmation panels only after a selection.
- MetaMapView creates its map nodes/edges from the current graph and current available/cleared sets.
- TutorialPopup dynamically creates target spotlight and action controls.
- TrapLabNative creates its own native view from the saved/generated layout.

A fixed coordinate for “first card”, “Continue”, “Enter” or “event choice 1” is therefore not guaranteed to identify the same action across runs, save slots, events or device orientations.

## 6. Consequences for future bot coordinate system

1. Capture screenshot dimensions and orientation on every observation.
2. Detect viewport/safe-area boundaries and map screenshot pixels into normalized viewport coordinates; do not assume physical pixel coordinates equal Godot virtual coordinates.
3. Re-detect targets after orientation/viewport size changes, overlay appearance, popup confirmation, scroll/pan and transition completion.
4. Use semantic anchors first (known text, control role, panel context, enabled state); use relative geometry within the currently recognized panel second; use raw absolute coordinates only as a last resort.
5. For Meta Map, compute node target from the currently rendered map, then ensure tap-vs-pan gesture remains below the drag threshold.
6. For button taps, account for minimum touch target padding and dynamic card layout; target center of currently visible button bounds, not stale icon/text center.
7. Do not infer button enabled state from appearance alone when code has dynamic disabled requirements; verify the current state (e.g. event choice requirements or slot loadable).
8. After any viewport resize, keyboard appearance, safe-area change or panel relayout, invalidate cached coordinates.

## 7. Remaining work

- Inspect the exact Main scene root and attached scene resources to complete a control tree inventory; the GDScript recovery artifact contains scripts, while the repository's exported scene resources are binary PackedScene data.
- Build a complete panel-by-panel list of dynamically created controls and their stable semantic names/labels.
- Inspect touch input map and any app-level gesture routing that competes with dungeon viewport/map gestures.
- Compare portrait and landscape branches for RunPanel, slot screens, EventModal, tutorial, TrapLab and results.
- Then document coordinate-independent observer strategy for each surface.

No device testing, no APK build and no bot changes.
