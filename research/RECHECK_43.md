# RECHECK_43 — Hub navigation, hero pages, reference panel and profile back stack

Дата: 2026-12-27. Фокус: non-combat Hub navigation, page switching, profile overlay, reference/help surface and Back unwinding.

## 1. Hub hero navigation

HubUIController.setup_hero_navigation() builds a shared navigation strip for:
- InventoryPanel header;
- CharacterTab/CharacterRoot;
- ActiveSkillsPanel header.

The strip has Character / Inventory / Skills destinations. On landscape it shows icon + text and buttons about 198×50; on portrait it shows icon-only buttons about 54×50. It refreshes on viewport size change and recalculates the Character sheet layout.

Switching:
- rejects same page, concurrent transition, invisible button and opening-action locks;
- rejects locked Skills page;
- rejects page switching while active combat is in progress;
- closes the old page with page-specific cleanup;
- opens the destination through Main's normal callbacks;
- animates the destination card from the direction of the page change;
- resets retained Inventory selection and ActiveSkills slot selection when leaving their page.

This strip is page navigation inside the Hub/hero sheet, not a base-screen transition. The base GameMenuPanel can remain visible underneath the page overlay.

## 2. HubReferencePanel

HubReferencePanel is a dynamically built Control, not a CanvasLayer. Main owns one instance and reparents it to the active host:
- resource/reference mode uses compact card width up to 584 px;
- mechanics mode uses width up to 652 px, tabs and a continuation affordance;
- open() stores the opener and focuses Close;
- close() hides panel and releases/restores focus to opener according to the last input modality;
- Main Back list includes this panel and calls close().

It does not own run pause. It is a reference/help overlay over the current host.

## 3. ProfilePanel as a nested Back stack

Main._show_profile() opens ProfilePanel and hides GameMenuPanel after the profile reveal. When profile closes, Main restores Hub and may retain source atlases briefly for smooth reopen.

ProfilePanel.request_back() unwinds in this exact order:
1. close currently inspected furnishing;
2. close room/furnishing picker;
3. exit arranging mode;
4. close currently selected card;
5. wall mode → hideout mode;
6. hideout mode → showcase mode;
7. otherwise close ProfilePanel.

This means one Back does not necessarily close ProfilePanel. It may only unwind the current nested editor/view state. The order is intentional and is encoded in the panel's own state.

ProfilePanel.close() also closes furnishing and room picker, emits closed, then uses window/iris/fade transition depending on origin and current state. On close, Main restores Hub if it had hidden it. Profile decoration action closes ProfilePanel to-book and opens Inventory decoration path instead.

## 4. Hub Back fallback

When no explicit Back candidate is visible and GameMenuPanel is visible, Main fallback calls _on_hub_characters_pressed():
- offline hero → flush pending save and show ContinueGamePanel;
- online hero → save progression, clear active online hero context and show LeagueCharacterPanel roster.

This is not equivalent to closing the Hub or going to title. It is the Hub's character-switch/roster route.

## 5. Hub popup and reveal ownership

Hub popup open/close is owned by Main. HubWindowReveal is a transition helper; it is not an independent Back surface. Main's HubPopup candidate closes the popup through _on_hub_popup_close_pressed(), which cancels/finishes reveal state and restores Hub tab/focus.

When switching Hub hero pages, HubUIController may close the character popup or Inventory/Skills page before opening the destination. Back on the popup closes the whole popup; it does not reverse the hero-page navigation history.

## 6. Observer implications

| Visible state | Back meaning | Expected next state |
|---|---|---|
| Hub base, no popup | Character/roster route | ContinueGamePanel or League roster |
| Hub character popup | Close popup | Hub base |
| Hub ReferencePanel | Close reference panel | Same Hub host |
| Profile showcase | Close ProfilePanel | Hub restored |
| Profile hideout | Return to showcase | Profile remains open |
| Profile wall mode | Return to hideout | Profile remains open |
| Profile arranging | Exit arrange mode | Same profile page |
| Profile room picker | Close picker | Profile hideout remains |
| Profile furnishing detail | Close detail | Picker/profile remains |
| Hero page switching | Wait for transition | Target page and correct retained selection |

Do not treat Back on ProfilePanel as a single close. Do not treat Hub fallback as app exit.

## 7. Remaining coverage

- **CONFIRMED:** Hub hero page navigation, responsive controls, reference panel and ProfilePanel nested Back order.
- **PARTIAL:** all ProfilePanel furnishing placement transactions and save/restore side effects are not re-audited here.
- **PARKED:** ActiveSkills content and skill progression mechanics; only page-navigation wrapper described.
- Next: final remaining non-combat CanvasLayers and full script/scene coverage audit.

No APK build, bot changes or phone tests.
