# RECHECK_12 — Сохранения, ежедневные награды, progression и runtime status

Дата: 2026-12-27  
Область: SaveLoadService, CloudCharacterSaveService, CharacterTransferService, DailyRewardService, PrestigeService, TalentMechanics.  
Статус: PARTIAL — ключевые контракты и связи проверены; полная сверка account JSON, remote API и всех migration payloads продолжается.

## 1. SaveLoadService — центральный источник локального состояния

### Структура и версии

- Локально поддерживаются 10 save slots.
- Для каждого save path предусмотрено до 3 резервных копий.
- Текущий SAVE_VERSION — 33; ACCOUNT_VERSION — 32.
- Миграции профиля/забега идут последовательной цепочкой от старых версий к v33.
- Миграция v32 → v33 гарантирует наличие profile fields pending_dungeon_preparation, dungeon_modifier_sequence и dungeon_modifier_seed.
- Отдельно существует account file с shared stash, entitlements, purchase tokens и account-level state.
- Сохранение разделяет profile_state, account_state, run_state, hub_idle_grind и audio_settings.
- Для item arrays используется pointer schema: сохраняются только известные ключевые поля предмета, а не произвольный runtime/UI объект целиком.

### Проверка целостности и восстановление

- Сохранённые JSON-файлы имеют HMAC-SHA256 seal header; это проверка целостности/подлинности содержимого, не шифрование.
- При чтении проверяются подпись, JSON parse и paid numeric constraints.
- Если primary save не проходит проверку или не содержит playable character, загрузчик последовательно проверяет backup copies.
- Для старых форматов предусмотрен ограниченный legacy-read/reseal workflow.
- Запись использует staged temp files и commit/rename; есть восстановление незавершённых staged writes.
- Асинхронная загрузка повторно проверяет, что slot, owner, orb-access state и file signature не изменились, пока worker thread читал файл. Это защищает от принятия устаревшего результата после смены профиля/слота.

### Когда обычное сохранение запрещено

SaveLoadService.can_save_run запрещает сохранение во время активного боя или пока есть pending combat rewards; есть специальные исключения для post-defeat state и отдельные правила для League active sandbox. Также блокируется запись при pending cloud restore и незавершённых orb transfer.

### Ценность для будущего бота

- Сохранение — не просто JSON-файл: у игры есть versioning, integrity checks, owner binding, migration и транзакционные ограничения.
- Боту полезнее читать состояние через UI/официально доступный экспорт, чем самостоятельно менять файлы сохранений.
- Любая будущая система восстановления должна учитывать активный бой, pending rewards, save slot identity, account owner и возможные облачные конфликты.
- При анализе профиля нужно разделять profile, run, account, shared stash и server-owned League state.

## 2. CloudCharacterSaveService и CharacterTransferService — два разных cloud workflow

### CloudCharacterSaveService

- Фоновая синхронизация запускается при signed-in состоянии и локальных изменениях сохранений.
- Sync context связывает auth session с account/environment context от StoreService; одного факта «пользователь вошёл» недостаточно.
- Есть retry/backoff, busy state, dirty slots, ownership context, tombstones и remote/local conflict tracking.
- UI view предоставляет статусы, возможность restore и возможность keep local, но только при выполнении соответствующих условий.
- При смене auth context remote/conflict state очищается, а синхронизация начинается заново.

### CharacterTransferService

- Это отдельный ручной backup/transfer flow, протокол character_backup_v1.
- Поддерживает список удалённых backups, preview импортируемого персонажа, проверку revision, подтверждение импорта и экспорт выбранного локального slot.
- Перед импортом выполняются проверки контекста аккаунта, возможности transfer, состояния shared bank/stash и локальной версии.
- Импорт может учитывать server material debits и историю ранее импортированных character IDs.
- Remote backup revision сравнивается с локальным checkpoint; конфликт/замена не должны решаться только по времени файла.

### Важное различие

CloudCharacterSaveService синхронизирует локальные сохранения; CharacterTransferService управляет отдельными ручными резервными копиями и переносом персонажа. Их нельзя сводить к одной кнопке или считать взаимозаменяемыми.

## 3. DailyRewardService — календарь и анти-rollback logic

Подтверждено:
- Наградная цепочка имеет цикл в 30 дней.
- Состояние содержит last_claimed_day, streak_count, streak_longest и last_known_unix.
- Награда зависит от дня streak; bundle может содержать dust, orbs и materials.
- Dust multiplier зависит от максимального tier среди уже пройденных подземелий.
- Для определения локального дня используется timezone bias устройства.
- Сервис сохраняет clock sample и использует монотонный tick clock через общий IdleSimulationService.clock_delta_ms, а не полагается только на wall clock.
- Есть защита от движения времени назад; следующий claim не разрешается раньше рассчитанной границы. Минимальный интервал учитывает 23-часовую продолжительность дня для DST transitions.
- В обычном UI claim не открывается поверх активного run, League prompt, pending subclass choice или других модальных поверхностей.

### Транзакция claim

RunLifecycleService:
1. проверяет orb access и восстанавливает незавершённый daily reward transaction;
2. получает clock checkpoint;
3. рассчитывает reward bundle;
4. применяет валюту к profile и, если run активен, синхронизирует соответствующие run currencies/baseline;
5. сохраняет daily reward;
6. при ошибке save откатывает staged run state и run-start currencies.

SaveLoadService отдельно хранит account-level daily reward state и pending transaction; при миграции может агрегировать daily history из всех локальных slots и backups.

### Ценность

Для будущего помощника Daily Reward — отдельная повторяемая hub-активность с состояниями claimable / not claimable / pending save / already claimed. Нельзя считать нажатие кнопки доказательством получения: нужно подтвердить обновлённый streak/reward state.

## 4. PrestigeService — отдельная progression economy

PrestigeService — не только Atlas Tower helper. В нём сосредоточены:
- доступность descent/Atlas progression;
- расчёт Atlas dungeon index и progression records;
- enemy power factors, threat percentages, host ratios и power-budget references;
- разблокировка глубины и progression rings;
- покупка и forge Echo Sigils;
- расчёт forge costs, affix pool и affix roll;
- расход forge currencies;
- расчёт descent rewards и scar dust.

Часть этих функций уже была рассмотрена в RECHECK_04..06; этот проход подтверждает, что PrestigeService — общий слой progression/economy, который связывает UI Atlas, RunController и RunLifecycleService.

Для будущего бота это означает, что Atlas/descent нельзя рассматривать как обычный выбор dungeon_id: перед запуском важны unlocked depth, expedition validity, sigil configuration, host dungeon eligibility, currency requirements и соответствующий progression state.

## 5. TalentMechanics — runtime combat state, а не только экран талантов

TalentMechanics.gd активно вызывается из CombatSimulator.gd. Вызовы покрывают:
- подготовку удара и расчёт hit multipliers;
- defensive/incoming damage modifiers;
- критические эффекты, lucky rolls и projectile pierce;
- DoT, ignite, poison и status/ailment rules;
- leech, block, evade, thorns и другие after-hit hooks;
- временные stacks и cooldowns.

Отдельно есть status_snapshot(state, slot), который читает hero.talent_effects и talent_runtime, валидирует активные эффекты и строит представление статусов с количеством stacks и сроком действия. Это потенциально ценный источник семантики для будущей диагностики боёв: одинаковая полоска HP может иметь разный прогноз в зависимости от активных баффов, дебаффов, DoT и временных защитных эффектов.

Не следует путать:
- SkillTreeView / SkillTreeUIController — выбор и отображение постоянных талантов;
- TalentMechanics — применение талантов в runtime бою;
- EquippedPassiveSkills — классификация/подключение пассивных навыков;
- CombatSimulator — фактический tick-by-tick combat engine.

## 6. Карта состояния для будущего наблюдателя

На основании этих связей полезно проектировать будущую модель наблюдения как несколько независимых слоёв:

| Слой | Примеры состояния | Источник в игре |
|---|---|---|
| Run | статус забега, этаж, комната, queued route, combat state | RunController / RunLifecycleService |
| Profile | уровень, таланты, достижения, dungeon clears | profile_state / QuestService / AchievementService |
| Inventory | item instance IDs, affixes, equipped/locked/protected | RunController / ItemFactory / ItemMath |
| Account | shared stash, entitlements, purchase tokens | SaveLoadService account state |
| Calendar | daily streak, claimable reward, next claim boundary | DailyRewardService |
| Cloud | sync status, remote revision, ownership/conflict | CloudCharacterSaveService |
| Transfer | backup roster, import preview, transfer eligibility | CharacterTransferService |
| Progression modes | Atlas depth, sigils, tower segment, forge state | PrestigeService / AtlasTowerRun |
| Combat runtime | HP/ES, cooldowns, status stacks, DoT, hazards | CombatSimulator / TalentMechanics / T3BiomeHazards |

Это не требование к немедленной реализации. Это разделение предотвращает смешивание данных разных владельцев и жизненных циклов.

## 7. Следующие проверки

1. Разобрать account file migration и shared stash transfer/recovery, включая provenance materials и pending intents.
2. Сверить CloudCharacterSaveService конфликтные сценарии: remote newer, local dirty, owner changed, pending restore, offline retry.
3. Разобрать CharacterTransferService preview/confirm transaction полностью, включая rollback и import history.
4. Сверить DailyRewardPanel и account JSON reward ladder с DailyRewardService.
5. Продолжить runtime status analysis: связать TalentMechanics.status_snapshot, CombatUIController и combat log entries.
6. Затем перейти к оставшимся packed scenes и JSON data consumers.

## 8. Уверенность и ограничения

- Save/load contracts, version constants, migration chain and explicit callers подтверждены восстановленным GDScript.
- Cloud protocol behavior описан только на уровне client-side orchestration; server-side semantics требуют отдельного анализа backend/API contract.
- Внутренние integrity mechanisms не означают, что save data зашифрованы.
- Никакие файлы сохранений пользователя не читались и не менялись; никаких сборок, игровых запусков или тестов на телефоне не выполнялось.
