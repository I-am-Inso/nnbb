# RECHECK_39 — Back-surface completeness audit and uncovered edge cases

Дата: 2026-12-27. Фокус: cross-check всех scripts, которые наследуют CanvasLayer, против Main._back_surface_entries() и проверка parent-owned overlays.

## 1. Cross-check inventory

В восстановленном GDScript найдено 35 classes, наследующих CanvasLayer. Большинство интерактивных экранов явно присутствуют в Main._back_surface_entries(): ChestPresentation, SlotTransition, Fountain/Lore/Treasure/Elite presentations, Tutorial, PurchaseAccount, Market, Store/Paywall, Stash, Atlas panels, Settings, Inventory/Shop/Skills/Achievements/Sigils, OfflineReport/IdlePicker, Profile, Subclass, etc.

Не каждый CanvasLayer должен иметь Back candidate:
- passive visuals/effects: AchievementUnlockBanner, HeroThoughtPresenter, LoreBeatFlash, ScreenFader, PerfHud, VFX layers;
- intentional blocking story surfaces: FinaleApproach/Choice/Congrats and AtlasRevealCeremony are explicit candidates with empty action;
- child overlay owned by parent: PetAdoptionReveal is not its own candidate, but CosmeticsPanel is and handles the child first.

Это разделение важно: отсутствие CanvasLayer в Back list само по себе не доказывает ошибку; нужно проверить, есть ли собственный input handler или parent owner.

## 2. PetAdoptionReveal — parent-owned two-stage Back

PetAdoptionReveal создаётся как child CosmeticsPanel, CanvasLayer layer 64. Main Back list содержит CosmeticsPanel request_close, но не сам PetAdoptionReveal.

CosmeticsPanel.request_close():
1. если PetAdoptionReveal существует — вызывает _pet_reveal.close() и возвращается;
2. только при следующем request_close закрывает сам CosmeticsPanel.

PetAdoptionReveal.close():
- если это первичное adoption reveal (rename=false), имя ещё не подтверждено и _pet_name непустое, emits named(_pet_name);
- при rename=true named не эмитится;
- затем emits closed и queue_free.

CosmeticsPanel._name_pet() записывает имя в CosmeticState; _pet_reveal_closed() запускает celebration.

Следовательно:
- **CONFIRMED:** первый Back/close на adoption reveal закрывает дочерний экран и сохраняет текущее/default имя питомца; второй Back закрывает CosmeticsPanel.
- **CONFIRMED:** Back во время rename закрывает rename UI без named emit, то есть не сохраняет новое имя.
- **Observer implication:** исчезновение pet reveal не всегда cancel; для первичного adoption это commit default/current name.

Cosmetics/питомцы остаются вне текущего игрового приоритета, но parent-child navigation зафиксирована.

## 3. RatePromptPanel — возможный пропуск в Main Back dispatcher

RatePromptPanel:
- является CanvasLayer с layer=70;
- создаётся после возврата в Hub, когда нет active run, experience busy, other back surfaces и ряда tutorial/paywall guards;
- имеет Later и Rate buttons; click по scrim выбирает Later;
- _unhandled_input(ui_cancel) вызывает _choose_later().

Но RatePromptPanel отсутствует в Main._back_surface_entries(). Main._handle_back_request() при отсутствии кандидата выполняет fallback:
- если GameMenuPanel видим — вызывает _on_hub_characters_pressed();
- затем RunPanel → Escape;
- ResultsPanel → Back;
- offline Main Menu → League Back;
- иначе autosave/quit.

Поскольку RatePrompt открывается поверх видимого Hub, Android NOTIFICATION_WM_GO_BACK_REQUEST, который идёт напрямую в Main dispatcher, **может** попасть в Hub fallback вместо закрытия RatePrompt. Клавиатурный ui_cancel может закрыть RatePrompt через её _unhandled_input, но это отдельный input path.

**STATIC RISK:** RatePromptPanel не включён в Back candidate list, хотя является модальным CanvasLayer и имеет локальный ui_cancel handler. Runtime Android behavior не проверялся. Нужен безопасный source-level fix proposal или дальнейшая проверка до вывода о реальном дефекте; ничего в игру не менялось.

## 4. SplitScreenIntroOverlay — PARKED

SplitScreenIntroOverlay используется для boss intro, имеет собственный skip button и ui_cancel handler, но не входит в Main Back list. Его _input сначала вызывает UIConstants.route_back_input(); Main dispatcher имеет early return при _boss_intro_in_flight. Поэтому локальный ui_cancel skip path может не выполниться, а skip button остаётся отдельным способом завершить intro.

Это затрагивает combat/boss intro, который сейчас отложен по приоритету пользователя. Зафиксировано только как coverage gap; дальнейший анализ не выполнялся.

## 5. Остальные неперечисленные CanvasLayer classes

- PetAdoptionReveal: parent-owned, см. раздел 2.
- RatePromptPanel: потенциально пропущен, см. раздел 3.
- SplitScreenIntroOverlay: parked, см. раздел 4.
- AchievementUnlockBanner / HeroThoughtPresenter / LoreBeatFlash / ScreenFader / PerfHud / VFXManager layers: визуальные/presentation overlays; не являются самостоятельными обычными Back destinations в inspected Main dispatcher.
- FinaleApproach, FinaleChoice, FinaleCongrats, AtlasRevealCeremony: явно зарегистрированы с пустым Back action; Back поглощается.
- Любые будущие CanvasLayer должны быть классифицированы как interactive back surface, parent-owned overlay, passive visual или intentional no-op.

## 6. Следующий шаг

1. Разобрать оставшиеся non-combat interactive surfaces и проверить owner/back action: StudioIntro, LoreCodex, tutorial index, RatePrompt.
2. Отдельно закрыть dynamic CanvasLayer registry и проверить все Back candidates на наличие callable и правильную cancel/close semantics.
3. После этого провести полный coverage audit 252 GDScripts + 23 gameplay PackedScenes.
4. Combat/boss intro remains parked.

Research is not complete. Без APK build, bot changes или phone tests.
