# RECHECK_35 — Room handoffs and recovery: Shop, Fountain, Treasure Door, TrapLab, Atlas Tower

Дата: 2026-12-27. Фокус: переход из комнаты в её специальный UI/presentation, пауза симуляции, commit point, отмена/восстановление и возврат в MetaMap.

## 1. Shop room

### Вход
- Merchant prop walk-on проверяется отдельно: merchant не срабатывает, если shop_overlay_open уже true.
- RunController извлекает shop_inventory_seed из payload текущего MetaMap node, ставит shop_overlay_open=true, очищает queued_path/queued_target и испускает shop_overlay_requested.
- Main может сначала запустить Weigher narrative scene; если она не нужна, сразу открывает ShopOverlay.
- Weigher может показать intro → choice → answer; после завершения/skip открывается ShopOverlay с сохранённым seed. При stall/потере контекста сцена пропускается и shop открывается.

### Пауза и выход
- При открытии из RunPanel Main вызывает _pause_run_timer(), скрывает GameMenu, закрывает Hub Popup и Skills overlay, выставляет RunController.shop_overlay_open=true.
- При закрытии флаг сбрасывается, overlay исчезает после fade, исходный GameMenu восстанавливается если был виден, а run timer принудительно возобновляется.
- RunController не считает shop room очищенной, пока shop_overlay_open=true. После закрытия, когда герой достигает exit tile, room-clear path может очистить MetaMap node.
- Hub shop и in-run merchant shop используют общий overlay, но входной контекст и seed различаются; в Hub нет active-run pause.

### Online stock/buy
- В online hero stock request имеет scope: character_id, stock kind, а для in-run — league_run_id и canonical Atlas node.
- Ответ stock проверяется против текущего request/scope и stock key prefix. Если контекст изменился, старый ответ не принимается; при видимом shop выполняется reload.
- Buy привязан к stock id и offer index/day. Если run allowance доступен, покупка может использовать run currency; при allowance/insufficient-orbs refusal Main может повторить запрос из wallet. STOCK_CHANGED вызывает обновление stock.
- Offline покупка проходит через RunService.buy_item; online — через server request и отдельный response handler.

**CONFIRMED:** shop room не считается завершённой, пока overlay открыт; закрытие — обязательный handoff обратно к обычному dungeon flow.  
**PARTIAL:** Weigher narrative является отдельным предварительным экраном, а не частью stock UI.

## 2. Fountain ritual

### Scope и commit
RunController.begin_fountain_ritual() требует can_use_fountain(tile), очищает queued path и создаёт scope из run_id, seed, dungeon_id, floor_id, tile, interaction_tile и nonce. Main создаёт FountainRitualPresentation на CanvasLayer 121, привязывает floor viewport, tile/hero anchors и commit callback.

Presentation:
- стартует phase charge и испускает presentation_started;
- Main отменяет жесты, ставит pause owner и сбрасывает simulation debt;
- на отметке 4.22 s вызывает commit callback;
- commit повторно проверяет scope, run/seed/dungeon/floor и доступность fountain;
- RunController применяет prop effect, отмечает fountain claimed/drained, autosave checkpoint и очищает текущий MetaMap node;
- после commit skip-кнопка меняет смысл на Continue; сама анимация продолжается до 6.6 s либо отмены.

### Cancel/recovery
Back, app pause/focus loss, host hidden, geometry change, invalid anchor или context change отменяют presentation. Если commit ещё не произошёл — эффект не применяется и node не должен считаться очищенным. Если commit уже прошёл — отмена закрывает только presentation: эффект и node clear не откатываются. Main освобождает pause owner, очищает scope, обновляет summary и пытается повторно открыть pending MetaMap.

**CONFIRMED:** commit point — отдельный момент внутри анимации, а не её конец.  
**CONFIRMED:** отмена после commit не является rollback.

## 3. Treasure Door presentation

### Unlock transaction
RunController сначала выполняет сам unlock:
- меняет door state на normal/open;
- снимает locked с owning room;
- расходует ключ и обновляет keys_held;
- для owning room типа locked/treasure создаёт immutable receipt с run/dungeon/floor/room/tile/key identity;
- сохраняет autosave chokepoint и только затем испускает door_unlock_committed.

Main получает receipt и вызывает TreasureDoorPresentation.present_receipt().

### Validation и presentation
Presentation принимает receipt только если:
- receipt id уникален для текущего run;
- room_type=treasure;
- run_id/dungeon_id/floor_id совпадают с текущим context;
- room_index/room_id соответствуют owning room;
- owning room имеет тип locked/treasure;
- receipt tile действительно входит в door_tiles;
- floor/playfield видимы, projection попадает в bounds и DungeonFloorView принимает begin_treasure_door_presentation.

После старта Main ставит pause owner. Presentation показывает proximity → charge/anticipation → impact → reveal; по завершении вызывает end presentation и освобождает pause. Main обновляет held-key UI.

### Cancel/recovery
Back, app pause/focus loss, viewport resize, playfield geometry change, host hidden, run/floor/room context change отменяют только presentation. Unlock уже committed и key уже consumed; анимация не является транзакцией открытия двери. Receipt id предотвращает повторный показ той же presentation в пределах run.

**CONFIRMED:** unlock state и cinematic — два разных этапа.  
**CONFIRMED:** пропуск анимации не возвращает ключ и не закрывает дверь обратно.

## 4. TrapLab room

### Handoff
После выбора trap MetaMap node Main запускает dungeon transition под cover. Затем:
- собирает generation job с scope: RunController instance, run_id, dungeon_id, seed, hero_id, node id, league mode/account identity и revision;
- ждёт завершения worker-generated TrapLabLayout;
- повторно проверяет scope/ownership transition после каждого await;
- создаёт TrapLabNative из сохранённых layout/run/hero state;
- скрывает MetaMap, подключает chamber_finished/floor_state_changed/attempt_changed;
- под cover вызывает prepare_entry(), ждёт _entry_ready, обновляет dungeon floor и завершает transition.

### Simulation и state sync
Обычный Main run simulation пропускает шаги, пока TrapLabNative существует. TrapLabNative имеет собственный process loop и вызывает Simulation.advance_run() через pause/speed/hero-pace providers. При pause освобождает destination controls, hit feedback и audio. Floor changes копируются в RunController.dungeon_floor; attempt changes синхронизируют trap party, обновляют summary signature и помечают autosave dirty.

Trap state сохраняется в run state: layout, run, fingerprint, reward flags. При восстановлении Main сверяет scope; валидный view сохраняет своё состояние, stale view detach/queue_free и пересоздаётся. Если reward уже claimed, chamber settlement может быть deferred до окончания ChestPresentation.

### Settlement
TrapLabNative при status won/failed останавливает свой process и испускает chamber_finished.
RunController.finish_trap_chamber():
- completed требует chamber.run.claimed и reward_claimed;
- defeat path требует HP <= 0;
- sync-ит party;
- если HP <= 0 — удаляет trap_chamber и завершает run как defeated;
- иначе очищает текущий MetaMap node, удаляет trap_chamber и отправляет autosave chokepoint.

### Back behavior — важный нюанс
TrapLabNative не найден среди Main back-surface candidates и в его GDScript не найден отдельный ui_cancel/close handler. Поэтому Back не закрывает TrapLab как обычную модалку. Если нет другой верхней Back surface, Main fallback видит RunPanel и вызывает _on_escape_button_pressed(). При обычном running run и отсутствии combat escape gate это открывает Retreat confirmation. Сам retreat требует отдельного confirm и повторной проверки can_escape_dungeon().

**CONFIRMED:** системный Back в TrapLab не является «закрыть TrapLab»; он может вести к Retreat confirmation.  
**STATIC RISK:** поведение зависит от can_escape_dungeon(), opening locks и текущего run status.

## 5. Atlas Tower flow

AtlasTowerFlow — отдельный child node, который bind-ится к AtlasTowerRun и слушает layer_started, milestone_cleared, pick_requested и blacksmith_entered. Он восстанавливает pending screen через pending_screen() после bind/restore.

### Screen scheduling
- request_screen() включает process.
- _process ждёт, пока RunPanel видим и Main не занят experience presentation.
- pending_screen определяет statue, pick или blacksmith.
- _show_screen() ставит run timer на pause и связывает tree_exiting с resume.

### Statue
Statue screen показывает Votive Embers, offers, restore и Leave. Buy boost/restore изменяют tower/run state. Leave вызывает AtlasTowerRun.leave_statue(): pending становится pick, autosave checkpoint, испускается pick_requested.
Back request у StatuePanel лишь сообщает, что панель видима; он не закрывает её и не делает leave. Нужно нажать Leave.

### In-run modifier pick
AtlasTowerRun.pick_data() строит offer без cancellable=true. Поэтому AtlasModifierPickModal не показывает Cancel; request_back не испускает cancelled. Выбор modifier записывается, pending очищается, picks применяются, party stats пересобираются, начинается следующий segment и выполняется autosave.
Это обязательный in-run pick, а не произвольно закрываемое окно.

### Pre-run layered descent pick
Отдельный start_descent() до запуска run собирает нужное количество picks_at(start), помечает offer cancellable=true, может предложить Repeat last set. Cancel закрывает modal и не запускает expedition. После выбора всех шагов создаётся sigil и запускается descent.

### Blacksmith
BlacksmithPanel Back действует ступенчато:
1. завершает активную strike animation;
2. закрывает tooltip;
3. закрывает nested grid;
4. если confirm state не открыт — вызывает leave_requested.
AtlasTowerRun.leave_blacksmith() очищает текущий MetaMap node и продолжает путь; это не просто скрытие UI. Если confirm открыт, Back не делает leave.
Contract commit выполняется отдельно через blacksmith_execute(), затем clear current node + autosave; sealed result имеет отдельные settlement rules.

### Tier Progress
AtlasTierProgressPanel request_back вызывает close; guardian action отдельно запускает guardian expedition. Закрытие progress screen не начинает run.

**CONFIRMED:** pending Atlas screens являются частью сериализованного run lifecycle и могут быть повторно открыты после restore.  
**CONFIRMED:** Back семантика зависит от конкретного Atlas screen; Statue/mandatory pick не закрываются обычным Back.

## 6. Cross-room observer rules

| Room/screen | Commit point | Back / interruption | Postcondition |
|---|---|---|---|
| Shop | отдельная покупка; room clear только после закрытия и exit handling | Close overlay; run resumes | shop_overlay_open=false, затем room clear |
| Fountain | commit callback примерно на 4.22 s | до commit — cancel без эффекта; после — только cancel animation | fountain claimed/drained, node cleared, pending MetaMap replay |
| Treasure Door | key consumption + door state update до presentation | cancel animation only | door remains open, key remains consumed |
| TrapLab | chamber won/failed + reward settlement | Back may open Retreat confirmation, not close view | trap node cleared or run defeated/retreated |
| Atlas Statue | leave_statue → pending pick | Back no-op | pick screen |
| Atlas in-run Pick | modifier chosen | Back no-op when not cancellable | next segment + autosave |
| Atlas Blacksmith | contract execute or explicit Leave | nested UI first, then Leave | node cleared |
| Atlas pre-run pick | all required picks selected | Cancel closes pre-run modal | descent starts only after final pick |

Для бота нельзя сводить все эти поверхности к одному действию Back. Нужны room type + active presentation + commit state + expected postcondition.

## 7. Границы

- CONFIRMED — основные handoffs и callbacks восстановлены из GDScript.
- PARTIAL — shop/Atlas UI имеет дополнительные purchase/account/contract branches; здесь описаны только navigation-critical paths.
- STATIC RISK — возможны сочетания overlays и pause owners, которые не наблюдались в runtime.
- UNVERIFIED — фактические визуальные задержки и touch hitboxes на конкретном Android устройстве.

Следующий проход: portrait/landscape navigation matrix и полный screen observer pre/postconditions; затем вернуться к оставшимся UI assets/scenes и account/store subflows по приоритету.

Без APK build, bot changes или phone tests.
