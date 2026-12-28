# RECHECK_41 — Remaining CanvasLayer owners, thought choices and Back fallthrough risks

Дата: 2026-12-27. Фокус: non-combat overlays omitted from Main Back registry, owner handling and timed narrative choice behavior.

## 1. HeroThoughtPresenter is interactive but not a Back candidate

HeroThoughtPresenter is a CanvasLayer with:
- line/voice presentation;
- tap-to-advance plate;
- optional skip pill;
- choice box with dynamically created buttons;
- cinematic_hold signal used by Main to clear simulation debt and block ordinary run simulation;
- queued/deferred thought progression persisted in hero progression.

It is not present in Main._back_surface_entries() and has no ui_cancel handler. Its choice box is not a separate Main Back surface.

show_choice(choice):
- creates buttons for options;
- uses timeout_s from content, default 6 seconds;
- after timeout, automatically picks the first option;
- _pick emits choice_made and clears the choice state.

### Weigher/shop narrative interaction
Main's Weigher flow uses HeroThoughtPresenter:
- holds a named plate and shows a skip control;
- progresses through meet/lowered/kept/chosen narrative phases;
- after the choice prompt, choice_made records the choice in hero progression;
- after finish it opens ShopOverlay and releases the plate/skip state.

Main._on_escape_button_pressed() does not check _weigher_scene or HeroThoughtPresenter.is_choosing(); it checks opening action lock, RunController availability and can_escape_dungeon(). If no other Back surface is active, Main's Back fallback from RunPanel can therefore open Retreat confirmation while a Weigher choice is still visible. The choice timeout uses a process-independent tween and may continue while the run timer is paused.

**STATIC RISK:** system Back during a timed Weigher choice may open Retreat confirmation rather than cancel/skip the choice; the choice may auto-select its first option while the confirmation is open. No runtime test was run.

## 2. LoreBeatFlash and AchievementUnlockBanner are visual/presentation owners

LoreBeatFlash is a CanvasLayer that presents lore threshold/residue text and audio. Its _input handles touch/mouse release and dismiss threshold; it does not expose a normal ui_cancel Back action and is not in Main Back list. It is treated as a transient visual beat, not a navigation screen.

AchievementUnlockBanner is a queued banner presentation on layer 60. It serializes queued payloads and plays them sequentially; no Back action is defined. It is passive notification UI.

HeroThoughtPresenter and LoreBeatFlash can still affect screen appearance and tap interception; their presence should be treated as an overlay/experience state, not as an independent base screen.

## 3. MainMenuPresentation and RatePromptPanel gaps remain

As recorded in RECHECK_40:
- MainMenuPresentation layer-199 opening cover is not a Main Back candidate; it locally handles ui_accept/ui_cancel, while system WM_GO_BACK may use Main fallback.
- RatePromptPanel layer 70 is not a Main Back candidate; it locally handles ui_cancel→Later, while system WM_GO_BACK may use Hub fallback.

These remain STATIC RISKS. No code change or device verification.

## 4. Owner audit conclusions

| Surface | CanvasLayer | Main Back candidate | Owner/behavior |
|---|---:|---|---|
| HeroThoughtPresenter | 66 | No | Narrative line/choice; choice timeout may auto-pick |
| LoreBeatFlash | 55 | No | Transient lore beat; touch dismiss only |
| AchievementUnlockBanner | 60 | No | Passive queued notification |
| MainMenuPresentation cover | 199 | No | Local ui_cancel/touch skip; system Back risk |
| RatePromptPanel | 70 | No | Local ui_cancel Later; system Back risk |
| PetAdoptionReveal | 64 | Parent CosmeticsPanel | First parent Back closes child; adoption name may commit |
| Finale/Atlas reveal surfaces | varies | Yes, empty action | Intentional Back swallow |

No general rule can infer Back behavior from CanvasLayer visibility alone. Each overlay needs one of:
- explicit Back candidate and callable action;
- parent-owned close semantics;
- explicit passive visual classification;
- explicit intentional no-op.

## 5. Next checks

1. Final callable audit of every Main._back_surface_entries action, including dynamic nested candidates.
2. Check if any non-combat CanvasLayer has an interactive button/input surface but neither a Back candidate nor a parent owner.
3. Review all uses of _create_styled_confirm_dialog() and ensure Back path is safe relative to optional on_cancel.
4. Then complete full 252-script/23-gameplay-PackedScene coverage audit.

Combat/boss intro remains parked. No APK build, bot changes or phone tests.
