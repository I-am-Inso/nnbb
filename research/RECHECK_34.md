# RECHECK_34 — Online / League account flow and character lifecycle

Дата: 2026-12-27. Фокус: переход Main Menu ↔ offline/online, auth restore, online roster, создание/загрузка персонажа, stale responses и возврат из активного героя.

## 1. Разделение состояний

В коде различаются:
- league mode: пустой выбор, LEAGUE_OFFLINE или LEAGUE_ONLINE;
- awaiting-auth: ожидает ли Main результат авторизации;
- состояние PurchaseAuthService: signed_out, restoring_session, signing_in, refreshing, signed_in, offline, unavailable и др.;
- online character: активный онлайн-персонаж; пустое значение означает, что конкретный герой не загружен;
- LeagueClient: разрешена ли сеть, активные запросы и pending request bodies.

CONFIRMED: онлайн-режим и активный онлайн-герой — разные состояния. Открытый LeaguePanel/online menu ещё не доказывает, что персонаж загружен.

## 2. Главный экран и возрастной gate

Main Menu формирует видимые кнопки по режиму:
- mode empty: Continue Online — только если есть remembered session и age gate разрешает online; Login — если age gate разрешает online; Play Offline доступен отдельно; Quit скрывается на iOS;
- offline: New Game, Continue Game, League Back;
- online: обычный Main Menu скрывается, вместо него показывается LeaguePanel.

До завершения age signal Main временно запрещает online; _await_age_signal() ждёт settled state и затем настраивает purchase/auth bootstrap. Для under-13 Login/Continue Online не показываются, но offline path остаётся доступен.

## 3. Основные входы/выходы

### Play Offline
_on_play_offline_pressed() → _enter_offline_league():
- устанавливает LEAGUE_OFFLINE;
- запрещает сетевые запросы LeagueClient;
- переводит StoreService в deferred account mode;
- очищает online character/auth pending state;
- освобождает локальную purchase-auth session;
- выбирает offline orb owner.
Если offline account пустой и нет cloud restore/stash transfer block, игра автоматически начинает new-game flow в slot 0; иначе показывает Main Menu.

### Login
_on_login_menu_pressed():
- если PurchaseAuth уже signed_in — сразу входит в online league;
- иначе ставит awaiting-auth=true, откладывает Store account и открывает PurchaseAccountPanel.
После перехода auth state в signed_in Main закрывает account panel и запускает _enter_online_league().

### Continue Online
_on_continue_online_pressed() сразу ставит online mode и вызывает _league_connect().
- LeaguePanel показывает Connecting;
- если auth не сконфигурирован — показывает no-session error;
- signed_in → сразу enter online;
- offline → пробует resume session;
- restoring/refreshing или иные допустимые состояния → restore session;
- если восстановление не стартовало и нет допустимого промежуточного состояния — no-session error.

Это отдельный путь от кнопки Login: Continue Online пытается восстановить remembered session, Login открывает account UI для явного входа.

### Back из online/offline выбора
_on_league_back_pressed():
- очищает league mode и awaiting-auth;
- отключает сеть LeagueClient и освобождает local auth session;
- возвращает Main Menu;
- повторно проверяет remembered session.
В online roster list явная Back-кнопка скрыта, но Main всё равно содержит LeaguePanel как Back surface; системный Back может вернуть в выбор режима.

### Remembered Account
_on_remembered_account_pressed() открывает PurchaseAccountPanel как account view, а не запускает online league автоматически. Для этого пути устанавливается title-exit behavior. Это не то же самое, что Continue Online.

## 4. PurchaseAccountPanel — auth state machine

Поддерживаются доступные в конфигурации варианты:
- email/password sign-in;
- Apple / Google native sign-in, если platform backend и configuration capabilities доступны;
- signup с email verification code;
- recovery email → recovery code → новый пароль;
- remember-session option;
- account deletion flow;
- purchase restore и account/store controls.

Формы и кнопки сверяются с get_account_view() и capabilities: signup_available, verification_available, recovery_available, social availability и rate-limit countdown. Пока идет signing_in/refreshing/restoring, поля и кнопки блокируются.

PurchaseAuthService:
- sign-in начинает auth operation и меняет state на signing_in;
- signup проходит signup → signup_code;
- recovery имеет recovery_email, recovery_code и new_password states;
- restore_session читает сохранённый session envelope, проверяет его и обновляет токен;
- refresh/restore используют session epoch/context guards;
- close PurchaseAccountPanel вызывает cancel_flow, очищает поля и сбрасывает временный UI flow; это не является успешной авторизацией.

При успешной auth state Main может автоматически войти в online league, если awaiting-auth был выставлен. В обычном account view авторизация сама по себе не означает вход в roster.

## 5. League account request → roster

_enter_online_league():
1. устанавливает online mode;
2. отключает offline premium context / откладывает store account activation;
3. разрешает сеть LeagueClient;
4. подготавливает store catalog;
5. показывает Main Menu/LeaguePanel;
6. отправляет account request.

Успешный account response обновляет settings/craft rules/season metadata и список characters, затем LeagueCharacterPanel.show_characters() строит roster.

Состояния LeagueCharacterPanel:
- Connecting: spinner/status; все действия скрыты.
- Error: Retry, Login, Play Offline, Back.
- Character list: показывает доступных героев; Create доступна пока roster < 12; Retry/Login/Offline/Back buttons скрыты.
- Empty roster: предлагает создать первого online character.

CONFIRMED: roster — самостоятельный экран после account response; он не является экраном загруженного героя.

## 6. Создание online character

1. Create устанавливает _league_online_create_pending=true.
2. Может быть показан NewGameIntro, затем открывается Character Select.
3. Character Start при pending online create вызывает _submit_league_character_create() и возвращается, не выполняя offline reset_profile_for_new_game().
4. Main отправляет character_create с выбранным class/name и tutorial preference.
5. Успех: созданный character добавляется в roster, запускается entry presentation, затем автоматически отправляется character_load.
6. NAME_TAKEN: возвращает пользователя в Character Select, показывает toast и фокусирует поле имени.
7. Другие ошибки переводят LeaguePanel в error state.

CONFIRMED: онлайн Create — server create → roster append → отдельный character_load; не следует смешивать с offline new-game slot flow.

## 7. Загрузка online character

Выбор roster card:
- LeagueCharacterPanel испускает character_selected и запускает entry presentation;
- Main запоминает selected character id и текущий auth subject;
- отправляет character_load.

При успешном ответе Main принимает его только если loaded id совпадает с текущим selected id и auth subject не изменился. Затем:
- очищает offline active slot selection;
- распаковывает progression, проверяет корректность packed save;
- пытается восстановить kept save только при совпадении revision/nonces; при конфликте загружает более новую server copy и показывает сообщение;
- восстанавливает progression и активный online hero;
- запускает claim/paid-orb и последующие account hooks.

Если payload некорректен, progression не распаковывается или ответ устарел — герой не должен считаться загруженным; LeaguePanel показывает error либо запрос помечается left_character.

## 8. LeagueClient: request ownership и stale response protection

LeagueClient:
- имеет явный ACTIONS allowlist;
- не допускает второй in-flight request того же action;
- требует разрешённую сеть и актуальную bearer session;
- для ряда изменяющих операций сохраняет request/op id в pending state;
- после await сравнивает session key/epoch/origin с текущей session; при смене auth context возвращает session_changed вместо применения старого ответа;
- различает offline, no_session, waiting/202, rejected, server, unauthorized и rate_limited;
- при 401 инициирует refresh rejected session; при 429 применяет backoff;
- Main дополнительно проверяет, что league mode и selected character всё ещё соответствуют ответу.

При выходе в Offline/Back поздний ответ старой online-сессии не должен трактоваться как актуальное изменение экрана: Main отбрасывает его как left_online/left_character.

## 9. Смена аккаунта во время активного online hero

Если PurchaseAuth переходит в signed_in, но subject отличается от владельца активного online character:
- Main вызывает _league_leave_hero() deferred;
- закрывает открытые UI surfaces и transient room presentations;
- возвращается на title;
- если обнаружен другой account subject, повторно входит в online league и загружает roster уже другого аккаунта.

Если subject тот же, вместо выхода запускаются entitlement/cosmetics/retry/run-finish hooks.

Если активный online hero получает no_session/unauthorized, Main может один раз запросить sign-in. Повторный отказ/сессия другого account subject обрабатываются отдельно; не следует продолжать операции старого героя с новой учётной записью.

## 10. Модель состояний наблюдателя

| Наблюдаемое состояние | Смысл | Следующее безопасное ожидание |
|---|---|---|
| Main Menu, mode empty | Выбор offline/login/continue online | Проверить age gate и remembered-session button |
| PurchaseAccountPanel | Auth/account flow, не игровой roster | Дождаться signed_in/error/cancel |
| LeaguePanel Connecting | Auth restore или account request | Ждать response/error |
| LeaguePanel Error | Login/retry/offline/back доступны | Выбрать явное действие |
| League roster | Account загружен, герой ещё не выбран | Create или выбрать существующего героя |
| Character Select с online create pending | Создание ещё не отправлено/не подтверждено | Character Start → server create |
| League entry/loading | character_load в процессе | Проверить selected id/subject и ждать завершения |
| Active online hero | online character заполнен, progression восстановлен | Только теперь считать героя активным |

## 11. Ограничения и следующие шаги

CONFIRMED: основной account/login/create/load/offline/back lifecycle и главные stale-response guards восстановлены из GDScript.
PARTIAL: все UI-подсостояния PurchaseAccountPanel (account deletion, store restore, bank reconciliation, social identity linking) ещё не разобраны целиком.
UNVERIFIED: фактическая доступность Apple/Google/email features в конкретной сборке и реальные сетевые ответы сервера; код показывает capability gates, но не гарантирует runtime availability.
UNVERIFIED: визуальные переходы и реальные задержки login/roster/character entry.

Следующий проход: room-specific handoffs/recovery — Shop, Fountain, Treasure Door, TrapLab, Atlas Tower; затем portrait/landscape matrix и screen observer postconditions.

Без APK build, bot changes или phone tests.
