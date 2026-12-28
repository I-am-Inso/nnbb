# RECHECK_11 — Инвентарь, оценка предметов, крафт и автоматизационные hooks

Дата: 2026-12-27  
Область: ItemScorer, ItemMath, AutoCraftPlanner, AutoCraftPanel, AutoOrbEnhancer, AutoSalvagePanel, RunController, RunLifecycleService.  
Статус: PARTIAL — связи и защитные условия проверены; полная сверка affix/economy JSON и всех серверных контрактов остаётся впереди.

## 1. Оценка экипировки: важное уточнение о назначении ItemScorer

ItemScorer содержит три вида оценки:
- score_full / score_full_hub: сравнение power index полного инвентаря/экипировки до и после подстановки кандидата;
- pick_displaced_ring / pick_displaced_ring_hub: выбор кольца, которое следует заменить, когда слоты колец заняты;
- score_fast: более дешёвая взвешенная оценка характеристик с поправками на класс героя, tier и enhanced stats.

### Проверенная связь вызовов

Поиск всех вызовов во всём восстановленном GDScript tree показал:
- RunController._compute_item_score вызывает только ItemScorer.score_fast.
- _compute_item_score найден как вызываемый только из _observe_higher_achievement_gear, где проверяется условие достижения «найден предмет лучше сохранённого пресета».
- score_full и score_full_hub в просмотренном дереве имеют только внутренние вызовы из ring-displacement helpers самого ItemScorer; внешних callers не найдено.

**Коррекция важна:** нельзя считать ItemScorer доказательством того, что игра автоматически экипирует лучшие предметы по этой формуле. В текущем найденном графе вызовов быстрый scorer служит achievement-evidence check, а не общим auto-equip controller.

### Ценность для будущего бота

- Можно использовать как reference-модель оценки экипировки, но только после проверки всех stat aliases, ItemMath и реального PI расчёта.
- Для принятия решений лучше сравнивать не только score предмета, но и итоговые характеристики всей сборки: HP, defenses, resistances, damage, speed, block/evasion, resource pools.
- Кольца требуют отдельной логики выбора displaced slot: игра допускает два кольца и рассматривает замену каждого отдельно.

## 2. ItemMath — единый слой нормализации характеристик

ItemMath.gd содержит:
- canonical stat keys и aliases;
- нормализацию/слияние damage maps по типам урона;
- обработку implicit/base stats и локальных модификаторов;
- вычисление totals для affixes, quality, definition и prepared/local affixes;
- enhancement scaling и применение enhanced stats;
- отдельную обработку Atlas item bases/implicit growth.

Это важный кандидат на основу единого слоя интерпретации предметов. Внешне одинаковые названия статов могут иметь aliases, а часть модификаторов зависит от item-local контекста. Нельзя просто суммировать сырые поля item JSON без канонизации.

## 3. AutoCraftPlanner — не простая последовательность кликов

AutoCraftPlanner.gd — полноценный планировщик вероятностного процесса улучшения аффиксов.

Подтверждённая цепочка:
1. AutoCraftPanel получает возможные target families через Planner.targets.
2. Planner.build строит модель допустимых состояний предмета и доступных действий с учётом rarity, prefix/suffix caps, affix pool, tier threshold, keep/only-target и текущих affix rules.
3. Планировщик строит граф состояний и решает policy; есть итерационные лимиты, ограничение числа шагов симуляции и обработка недостижимых состояний.
4. Planner.next_action выбирает следующее допустимое действие с учётом текущего запаса валюты; возможны ответы done, replan и stop:<reason>.
5. AutoCraftPanel применяет действие через hooks: local path вызывает RunLifecycleService reforge/apply_currency_to_item; online path отправляет League action и ждёт подтверждения/изменения серверного состояния.
6. При смене affix_rules план пересобирается; при неуспехе/недоступности валюты/отсутствии цели операция останавливается.

Planner.estimate содержит ожидаемые затраты, p50/p90 и вероятность успеха с заданным запасом, но прямой UI caller estimate в просмотренном AutoCraftPanel не найден. Не считать, что весь расчётный отчёт обязательно показывается пользователю.

### Ценность

- Будущий помощник по экипировке может оценивать стоимость получения желаемого affix, а не тратить сферы вслепую.
- Нужно сохранять target, min tier, keep existing affixes, only target и stock constraints как параметры решения.
- Любые действия расхода валют должны иметь preview/confirmation, журнал расхода и проверку результата после каждого действия.
- Online League нельзя обрабатывать как локальную операцию: там есть асинхронный server acknowledgement, op_count/busy state и retry/timeout.

## 4. AutoOrbEnhancer — защитная эвристика, но не универсальная

AutoOrbEnhancer.apply_rolling_flow:
- отказывается обрабатывать пустой/consumable/currency slot;
- не улучшает предмет ниже текущего требуемого tier;
- common предмет сначала пытается transmute в uncommon;
- для некоторых слотов (ring/necklace) используется отдельный regal path;
- для остальных uncommon предметов может применить augmentation, затем до 4 alterations;
- после появления ценных affix groups прекращает reroll и может попробовать regal;
- возвращает подробный event receipt: использованные сферы, число alterations, причина отказа, rarity до/после и valuable_at_exit.

Список VALUABLE_GROUPS включает offensive, defensive, resistance, leech, resource и speed affix families. Кольца и ожерелья считаются ценными без проверки конкретного affix.

### Критическое ограничение по доступности

В RunController есть _agent_auto_orb_pass_v2, который вызывает AutoOrbEnhancer, но в восстановленном GDScript tree прямой caller этого метода не найден. Сам setter set_agent_turbo_mode также не имеет найденного внутреннего вызова, кроме passthrough-метода RunLifecycleService. Поэтому это существующая automation-oriented ветка кода, но её обычная доступность в пользовательском runtime не доказана.

## 5. Auto Salvage — система фильтров с явными защитами

Подтверждённый flow:
- при создании loot entry RunController.matches_auto_salvage проверяет настройки фильтра;
- если фильтр подходит, предмет помещается в auto-salvage queue, а не сразу уничтожается;
- AutoSalvagePanel показывает очередь и preview наград; пользователь подтверждает commit;
- перед commit панель повторно сравнивает список instance IDs с подтверждённым списком, чтобы не выполнить устаревшее подтверждение;
- RunLifecycleService передаёт изменения в autosave и обновляет inventory/lifetime signals.

Фильтр ограничен premium access. Он поддерживает rarity + item type/property facets для оружия, брони, offhand и jewelry; правила хранятся в progression, есть preset save/load/reset.

### Защиты от уничтожения

_Is_item_salvageable отказывает, если предмет:
- locked;
- salvage_protected;
- equipped;
- consumable;
- входит в preset/loadout;
- имеет ограничения league_run_locked без допустимого seeded pending state;
- конфликтует с tutorial opening salvage gate.

Есть отдельный set_item_salvage_protected, который не позволяет менять защиту экипированного или consumable предмета и имеет tutorial guard. Для online League salvage возможен только для подходящих seeded drops; результат и claims обрабатываются отдельно.

### Ценность

Это готовая модель безопасной массовой операции:
1. классифицировать кандидатов;
2. исключить защищённые/особые объекты;
3. сформировать очередь;
4. показать preview;
5. запросить подтверждение;
6. перед commit сверить неизменность набора;
7. выполнить транзакцию и сохранить receipt.

Для будущего бота аналогичный принцип нужен не только для salvage, но и для любых необратимых действий: продажи, крафта, расхода редких ресурсов, изменения экипировки и claim/convert.

## 6. Внутренние agent/turbo hooks — полезная находка, но не API

RunController содержит:
- set_agent_turbo_mode;
- set_agent_skip_combat_review;
- set_agent_force_descend_on_stairs;
- ветки ускоренного/сокращённого combat flow;
- отключение части presentation/log work;
- специальные ветки enrichment inventory;
- функции _agent_auto_orb_pass_v2 и _agent_salvage_useless_items.

RunLifecycleService пробрасывает setters к RunController. В найденном GDScript tree:
- QATestHarness вызывает set_agent_skip_combat_review;
- внутреннего caller для set_agent_turbo_mode не найдено;
- внутреннего caller для set_agent_force_descend_on_stairs не найдено;
- прямых callers _agent_auto_orb_pass_v2 и _agent_salvage_useless_items не найдено.

Это говорит о наличии специального automation/test-oriented слоя в коде игры, но не доказывает, что он включён в обычной Android-сборке, доступен извне или может быть безопасно вызван. Не считать его публичным API и не строить будущую архитектуру на предположении, что эти методы доступны через UI.

## 7. Другие важные взаимосвязи

- ItemFactory создаёт и валидирует экземпляры предметов с разными источниками: loot, idle, shop, quest, starter, rebank. Это полезно для определения происхождения и гарантий предмета.
- LeagueItems и LeagueCraftCodec участвуют в серверной модели предметов/аффиксов; local item crafting и League crafting используют разные execution paths.
- RunController хранит instance IDs, loot counters, league loot ledger и auto-salvage receipts; идентификатор предмета — важнее его визуальной позиции в списке.
- AutoCraftPanel и AutoSalvagePanel — UI поверх сервисов, а не сами источники правил. Источники правил — RunController, ItemMath, ItemScorer, ContentService и economy/config data.

## 8. Следующие проверки

1. Сверить ItemMath stat aliases и ItemScorer scoring weights с content JSON и фактическими формулами PI.
2. Проверить AutoCraftPlanner на representative item definitions: prefix/suffix limits, locked affixes, min tier, keep/only-target и currency costs.
3. Разобрать salvage rules catalog, premium gating, league seeded drops и salvage receipt/claims.
4. Проследить RunController agent/turbo branches до их callers в QA harness, remote control и не-GDScript entrypoints; пока не считать их доступным runtime API.
5. Перейти к DailyRewardService, PrestigeService, TalentMechanics, SaveLoadService и CloudCharacterSaveService.

## 9. Уверенность и ограничения

- Вызовы и защитные проверки, явно присутствующие в восстановленных GDScript, подтверждены кодом.
- Отсутствие caller означает только «не найден caller в восстановленном GDScript tree», а не доказательство недоступности из native/plugin/server code.
- Стоимостные/вероятностные выводы AutoCraftPlanner требуют проверки конфигураций и конкретных item pools.
- Никакие игровые действия, сборки, изменения бота или тесты на телефоне не выполнялись.
