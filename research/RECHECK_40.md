# RECHECK_40 — Boot intro, Main Menu handoff, Lore Codex and tutorial index

Дата: 2026-12-27. Фокус: non-combat interactive surfaces and startup navigation; no combat/skill mechanics.

## 1. StudioIntro — before Main exists

StudioIntro is the initial presentation scene before Main.tscn:
- _ready() sets full-rect input surface, reads reduced-motion preference, builds visuals, prefetches content snapshot and starts background Main scene load;
- if LaunchNotice.should_show(), LaunchNotice is displayed first; while it exists, StudioIntro ignores touch and keyboard skip;
- otherwise reduced motion uses static studio state and boot warmup; normal motion plays video;
- tap/click anywhere skips intro and starts crossfade;
- ui_accept/ui_cancel in _unhandled_key_input also skips;
- crossfade waits for threaded Main scene load and BootWarmup, captures opening_frame and opening_skipped metadata, then changes to Main scene.

MainMenuPresentation consumes opening_frame/opening_skipped:
- opening_frame creates CanvasLayer cover at layer 199;
- normal non-skipped path begins menu presentation at time 0, duration 4.2 s;
- skipped/reduced-motion path begins at duration and only completes the cover handoff;
- while presentation runs, buttons have mouse_filter IGNORE and focus disabled;
- ui_accept/ui_cancel or touch on cover completes the intro;
- _finish removes cover, restores button interaction/focus and emits opening_menu_ready through RemoteControl event signal.

**CONFIRMED:** first-run visual path is StudioIntro → asynchronous Main preload/warmup → MainMenuPresentation → interactive Main Menu.  
**CONFIRMED:** the menu can be visible while its buttons are intentionally not yet interactive.

## 2. Startup Back edge

MainMenuPresentation has a local _input handler for ui_accept/ui_cancel, but it is not a candidate in Main._back_surface_entries(). Main._handle_back_request() fallback when no candidate:
- if Hub visible → opens Characters/Continue flow;
- if RunPanel visible → Escape;
- if Results visible → Results Back;
- if offline Main Menu visible → League Back;
- otherwise autosaves and quits.

At initial startup the mode may be empty and Main Menu visible. If Android system Back arrives as NOTIFICATION_WM_GO_BACK_REQUEST rather than a ui_cancel input event, Main can take the no-candidate fallback instead of the local MainMenuPresentation skip path.

**STATIC RISK:** MainMenuPresentation is a transient interaction surface not registered as a Back candidate. Keyboard/action Back can skip; system notification path may fall through to quit/mode navigation. No device test was run.

## 3. LoreCodex nested replay

LoreCodexPanel is in Main Back list and its own _input routes ui_cancel through UIConstants. On Back:
- if a replay cinematic is active, it calls replay cinematic _on_skip_pressed() and keeps LoreCodex open;
- otherwise it closes LoreCodex and emits closed.

Therefore Back is two-stage when a replay is active: skip replay first, close Codex second. The panel is normally opened from Hub Lore button; no run pause owner is acquired by _open_lore_codex().

## 4. TutorialIndex nested inside Settings

TutorialIndexPanel is created during Main initialization, but opens only when Settings emits tutorial_index_requested.
- open(director) rebuilds card list and fades visible;
- Back routes to Main dispatcher, whose candidate is TutorialIndexPanel _input; local handler closes it and emits closed;
- SettingsPanel remains underneath;
- if Settings was opened through Run Settings, its _run_settings_pause_held remains true until Settings itself closes; closing Tutorial Index must not resume run.

**CONFIRMED:** Tutorial Index close is not Settings close and must not release the parent pause owner.

## 5. RatePromptPanel system Back risk — refinement

RatePromptPanel is created after a completed run has returned to Hub and review-prompt guards pass. It is layer 70 and has a local _unhandled_input(ui_cancel) → Later action. It is not in Main._back_surface_entries().

When the Android Back notification goes directly to Main, Main does not see RatePrompt as top candidate and may execute Hub fallback. The prompt's local ui_cancel path is separate.

This remains **STATIC RISK**, not a confirmed runtime defect. The source-level candidate registry is the missing link; no patch was made.

## 6. Non-combat Back matrix

| Surface | Back path | Result |
|---|---|---|
| StudioIntro | touch / ui_accept / ui_cancel | skip startup scene; Main loads after warmup |
| MainMenuPresentation | local ui_accept/ui_cancel or cover touch | finish menu reveal, enable buttons |
| LoreCodex with replay | replay _on_skip_pressed | Codex remains open |
| LoreCodex without replay | close | returns to Hub |
| TutorialIndex | close | Settings remains open |
| Settings opened from Run | close Settings only | releases run-settings pause |
| RatePrompt | local ui_cancel | Later; Android system notification path is not registered in Main Back list |

## 7. Next work

- Inspect any remaining non-combat transient CanvasLayers and parent-owned overlays.
- Complete callable/visibility/parent-owner audit for Main._back_surface_entries().
- Propose a source-only correction for RatePrompt/MainMenuPresentation only if user later authorizes code changes; this research branch remains documentation-only.
- Combat/boss intro remains parked.

Research is not complete. No APK build, bot changes or phone tests.
