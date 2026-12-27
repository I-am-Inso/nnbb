# RECHECK_42 — Main Back candidate audit and fallback safety matrix

Дата: 2026-12-27. Фокус: финальная сверка Main._back_surface_entries(), missing candidates, parent-owned overlays и последствия fallback.

## 1. Dispatcher model — final source-level summary

Main._handle_back_request():
1. if a focused Shop exchange LineEdit exists, releases focus and stops;
2. if DungeonTransition exists, stops;
3. gathers Main._back_surface_entries();
4. filters invalid, queued-for-deletion and invisible candidates;
5. chooses top candidate by CanvasLayer → accumulated z-index → scene-tree order;
6. calls one action; empty action consumes Back without fallback;
7. only when no candidate exists uses base-screen fallback.

Fallback:
- GameMenuPanel visible or hub hidden for menu → _on_hub_characters_pressed();
- RunPanel visible or run world hidden for menu → _on_escape_button_pressed();
- ResultsPanel visible → _on_results_back_to_hub_pressed();
- offline Main Menu visible → _on_league_back_pressed();
- otherwise autosave/flush and quit.

This fallback is not a generic “close top visual layer”. It is a navigation action tied to base screen.

## 2. Registered candidate categories

The full Main list includes:
- explicit presentation owners: Blocking Moment, SlotTransition, Fountain/Lore/Treasure/Elite/Chest presentations, DungeonTalentRewardPopup;
- transition/cinematic handlers: EncounterIntro, NewGameIntro, EndingCinematic, DungeonOutroCinematic;
- intentional empty-action surfaces: FinaleApproach, FinaleChoice, FinaleCongrats, AtlasRevealCeremony, EventModal, EchoDraftModal;
- tutorial/lore surfaces: TutorialPopup, TutorialIndexPanel, LoreRevealModal, LoreCodexPanel;
- account/store/economy: ExternalCheckout, PurchaseAccount, CraftOdds, OrbStore, PremiumPaywall, Market sale/market panel, SpeedBoost;
- inventory and item subflows: Stash, preset dialog/manager, CosmeticsPanel, AutoSalvage, AutoCraft, SalvageConfirm, SlotDeleteConfirm, ContinueConfirm;
- dungeon navigation and confirmations: DailyReward, AtlasDungeonPicker, EnemyInfoModal, SubclassPick, ConditionOverlay/RemoveConfirm, MetaMap confirmation, EscapeConfirm, UnclaimedChestWarning;
- Atlas: modifier details, pick modal, statue, blacksmith, tier progress, forge modal;
- base UI overlays: Settings, ActiveSkills, Inventory, Shop, Skills, Achievements, Sigils, OfflineReport, IdlePicker, HubReference, HubPopup;
- Results/training and base navigation: LeagueRunDialog, TrainingResult, FightOverlay when training, TierSelect, ContinueGame, SlotPicker, LeaguePanel, CharacterSelect.

Empty-action entries are deliberate consumption surfaces; they prevent Back from falling through to a lower screen.

## 3. Parent-owned or passive surfaces not independently registered

| Surface | Why not a separate candidate | Effective behavior |
|---|---|---|
| PetAdoptionReveal | child of CosmeticsPanel | Parent request_close closes child first; adoption close may commit current/default name |
| MainMenuPresentation | child of MainMenuPanel; has local input | local ui_cancel/touch completes reveal; system notification may hit fallback |
| RatePromptPanel | Main child CanvasLayer layer 70 | local ui_cancel chooses Later; system notification may hit Hub fallback |
| HeroThoughtPresenter | Main child CanvasLayer layer 66 | plate tap/skip/choice; no ui_cancel; not a normal Back surface |
| LoreBeatFlash | transient lore CanvasLayer | touch dismiss threshold; visual beat, no Back |
| AchievementUnlockBanner | passive layer-60 queue | sequential notification; no Back |
| StudioIntro | separate initial scene before Main | touch/ui_accept/ui_cancel skip; Main dispatcher not yet active |
| ScreenFader / PerfHud / VFX | visual/debug | not navigation destinations |
| SplitScreenIntroOverlay | boss intro | parked; combat path not audited further |

## 4. Fallback risks

### 4.1 RatePromptPanel
Opened after run settlement when Hub is visible and no registered Back surface is open. It is not registered. If Android sends WM_GO_BACK_REQUEST directly to Main, fallback can call _on_hub_characters_pressed() instead of Later. Local ui_cancel uses RatePromptPanel._unhandled_input and is a different path.

Status: **STATIC RISK**.

### 4.2 MainMenuPresentation
The layer-199 cover and menu reveal are not candidates. Local ui_cancel/touch finishes reveal and enables buttons. If Android system Back arrives as WM_GO_BACK_REQUEST while mode is empty, no candidate exists and fallback can reach autosave/quit rather than skip.

Status: **STATIC RISK**.

### 4.3 HeroThoughtPresenter / Weigher choice
Not a candidate and no ui_cancel handler. A Weigher choice has timeout_s (default 6 s) and auto-picks the first option. During active run, Main fallback can open Retreat confirmation if can_escape_dungeon() permits. The thought choice timer may continue while run timer is paused.

Status: **STATIC RISK**; no runtime validation.

### 4.4 PetAdoptionReveal
Not a missing owner: CosmeticsPanel is registered and explicitly handles child before parent. However first close of adoption reveal may emit named and save current/default name; rename close does not emit named.

Status: **CONFIRMED parent ownership**.

### 4.5 SplitScreenIntroOverlay
Not registered; local ui_cancel first routes through Main. Main has _boss_intro_in_flight early return. Combat/boss intro is parked per user priority; no fix conclusion.

Status: **PARKED**.

## 5. Safe implementation recommendations — documentation only

No code was changed. If the user later authorizes a source patch, evaluate these narrowly:
1. Add RatePromptPanel as an explicit Back candidate with a Later/close callback.
2. Add MainMenuPresentation as a candidate only while its reveal is active, with a skip/finish callback.
3. Decide whether HeroThoughtPresenter choices should consume Back, skip the line, cancel the choice, or intentionally allow Retreat; make that policy explicit and prevent accidental fallback.
4. Keep parent-owned PetAdoptionReveal behavior explicit; do not register both child and parent with competing same-layer actions.
5. Keep intentional empty-action story surfaces explicitly documented.

Do not change Android bot or production game code without approval.

## 6. Completion status

- Main candidate list: source inventory completed.
- Method/action callable validation: first pass completed; dynamic nullability and runtime combinations remain PARTIAL.
- Non-candidate interactive owners: gaps classified; 3 static risks and 1 parked combat case.
- Remaining work: full 252 GDScript coverage audit, remaining 23 gameplay PackedScenes, imported UI assets/shaders and source-level consistency pass.

Research is not complete. No APK build, bot changes or phone tests.
