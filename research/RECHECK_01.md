# Перепроверка выводов по первому пакету декомпиляции

Дата: 2026-12-26  
Основание: повторное чтение восстановленных исходников из artifact `17930255089`.

## 1. Существенная поправка: DungeonDepthPass

**Предыдущая трактовка была неверной.** Имя `DungeonDepthPass` могло создать впечатление, что файл управляет глубинами/этажами подземелья. По содержимому это не контроллер перехода между этажами.

Подтверждённое назначение:
- `extends Node2D`;
- загружает `dungeon_depth_walls.gdshader` и `dungeon_depth_sdf.gdshader`;
- строит depth/wall geometry и masonry;
- обрабатывает cuts, диагонали, модули, face lift, rims;
- управляет размещением foreground, features, debris и furnishings;
- содержит `draw_side_door()` и `light_occluder_rect()`.

Функции вроде `rebuild()`, `_build_masonry()`, `_render_distance_field()`, `_place_furnishings()`, `_draw_foreground()` указывают на визуальный/геометрический слой стен и окружения. Файл важен для понимания визуального представления этажа и возможных препятствий, но не является доказательством логики спуска на следующий этаж.

**Исправление:** анализ перехода между этажами должен идти через `RunController`, `RunLifecycleService`, `DungeonFloorGenerator`, `DungeonViewport`, `Main` и ресурсы/сцены лестницы/перехода. `DungeonDepthPass` относится к rendering/geometry.

## 2. ChestPresentation — не логика world chest

Исходник начинается с `extends CanvasLayer`, использует UI-ноды `Surface/Card/Artwork/RewardScroll/Action`, принимает `present_receipt(receipt)`, рендерит награды и управляет анимацией открытия/закрытия.

Это presentation/receipt overlay для показа результата сундука, а не контроллер размещения сундука в клетке, не pathfinding и не условие world interaction.

Для world chest нужно проверять:
- обработку chest anchors/metadata в генераторе;
- хранение chest state в RunController;
- момент overlap героя с chest tile;
- событие/receipt, передаваемый в ChestPresentation.

Предыдущий вывод «сундук автоматически собирается при наступании» должен подтверждаться именно RunController, а ChestPresentation описывает только последующую визуальную выдачу награды.

## 3. TreasureDoorPresentation — presentation слоя награды/события, не door pathfinding

Файл:
- `extends Control`;
- `configure(floor_view, context_provider, project_cell, playfield, key_provider, hero_provider)`;
- `present_receipt(receipt)`;
- проверяет `_matches_scope()` и `_matches_owning_room()`;
- проецирует/рисует receipt на экран, отслеживает геометрию viewport, может временно захватывать/обновлять ключ.

Это presentation overlay, привязанный к клетке/комнате и receipt. Само имя не означает, что именно этот скрипт решает, открыта ли дверь или можно ли через неё пройти. Door state/pathfinding следует подтверждать по RunController и генератору.

## 4. DungeonViewport — два разных типа нажатия

Подтверждено по исходнику:
- сигнал `tile_clicked(tile)`;
- отдельный сигнал `tile_stationary_tapped(tile)`;
- touch/mouse gesture сначала проходит через pending gesture;
- при drag/pinch жест не должен завершаться как stationary tap;
- `_complete_tile_gesture(position, stationary)` различает обычное нажатие и неподвижное нажатие;
- viewport создаёт `DungeonMinimap` и связывает её с `DungeonFloorView`.

Это поддерживает ранее сделанное различие: обычный клик по клетке и специальный stationary tap — не одно и то же. Нужно отдельно проследить, какие интерактивные объекты подписаны на каждый сигнал; не делать вывод, что любой клик по карте активирует секрет/объект.

## 5. Visibility — подтверждение алгоритма, но не всей системы exploration

Исходник `Visibility.gd` подтверждает:
- 8 октантов;
- recursive shadowcasting;
- клетка блокирует LOS, если её значение не равно строке `floor`;
- out-of-bounds считается блокирующим;
- видимость ограничена радиусом.

Однако сам файл не доказывает:
- как часто вызывается пересчёт видимости;
- как сохраняются посещённые клетки;
- как обновляется sketch комнат;
- как видимость связана с marker lists и minimap texture.

Эти связи должны быть проверены в `DungeonFloorView` и `RunController`.

## 6. Уровни достоверности

| Тезис | Статус после перепроверки |
|---|---|
| DungeonDepthPass — rendering/geometry стен, masonry, декора | CONFIRMED |
| DungeonDepthPass — контроллер перехода между этажами | REJECTED |
| ChestPresentation — UI receipt/reward overlay | CONFIRMED |
| ChestPresentation — world chest state machine | REJECTED |
| TreasureDoorPresentation — receipt/presentation overlay | CONFIRMED |
| TreasureDoorPresentation — источник door pathfinding/state | NOT SUPPORTED |
| DungeonViewport имеет отдельные tile_clicked и tile_stationary_tapped | CONFIRMED |
| Visibility использует recursive shadowcasting по 8 октантам | CONFIRMED |
| Visibility сам управляет всем exploration/minimap lifecycle | NOT SUPPORTED |

## 7. Что перепроверять дальше

1. RunController: не только путь и двери, но и переходы между этажами, лестницы, сундуки, ключи, бой, смерть/отступление, таймеры и состояние run.
2. RunLifecycleService: границы транзакций/состояний и условия смены этажа.
3. Main: все соединения сигналов и маршруты ввода; разделить world click, minimap click и stationary interaction.
4. DungeonFloorView: сопоставить floor tiles, wall render, furnishings, blockers, minimap snapshot, markers и stairs.
5. DungeonFloorGenerator + data JSON: проверить, какие данные реально потребляются runtime, а какие только CI/reference.

Каждый тезис должен иметь прямую ссылку на исходный метод/фрагмент или на несколько независимых мест в коде. Совпадение имени файла с предполагаемой функцией не считается доказательством.
