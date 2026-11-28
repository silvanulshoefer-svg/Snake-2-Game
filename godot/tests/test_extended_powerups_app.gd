extends RefCounted
const Main = preload("res://scenes/main.tscn")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
var _tree: SceneTree
var failures: Array[String] = []
var _paths: Array[String] = []
var _case: String = ""

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var passed: int = 0
	for method in ["test_catalog", "test_sprint_input", "test_sprint_pause_and_shop", "test_sprint_collisions", "test_breeder_round_pause", "test_extra_direct_currency", "test_cosmic_many_and_time", "test_time_shop_completion", "test_gold_king_and_no_fake", "test_fire_actual_steps", "test_king_lure_and_destroy", "test_black_normal_contact", "test_black_boss_and_unstoppable", "test_reset_and_disable", "test_extreme_all_levels"]:
		_case = method
		var before: int = failures.size()
		await call(method)
		if before == failures.size(): passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var target: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(target): DirAccess.remove_absolute(target)
	return {"passed": passed, "failures": failures}

func expect(ok: bool, message: String) -> void:
	if not ok: failures.append("Galactic Main / %s: %s" % [_case, message])

func settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func app(number: int = 2):
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var value = Main.instantiate()
	var stem: String = "user://tests/extended_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	value.database_path = stem + ".sqlite3"
	value.preferences_path = stem + ".cfg"
	value.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([value.database_path, value.preferences_path, value.display_preferences_path])
	value.automatic_ticks = false
	value.import_legacy_scores = false
	value.death_duration = 0.02
	_tree.root.add_child(value)
	value.activate("profile:unlocked")
	await settle()
	value.set_process(false)
	expect(value.screen == "main" and value.database_error.is_empty(), "actual Main and isolated storage initialize")
	value.activate("sandbox:open")
	value.activate("sandbox:round:%d" % number)
	if value.screen == "boss_intro": value.activate("skip_boss_intro")
	return value

func grant(value, id: String, level: int = 1) -> void:
	if value.screen != "sandbox_menu": value.activate("sandbox:open")
	value.activate("sandbox:level:%s:%d" % [id, level])
	value.activate("sandbox:resume")

func clear_enemies(value) -> void:
	value.enemy_director.clear()
	value._clear_enemy_status()

func pose(value, cells: Array[Vector2i], heading: Vector2i) -> void:
	value.rules.snake.cells.assign(cells)
	value.rules.snake.direction = heading
	value.rules.clear_turns()
	value.rules.food = Vector2i(22, 18)
	value.rules.food_in_flight = false
	value.elapsed = 0.0
	value.board_view.reset_visuals(value.rules)

func dispose(value) -> void:
	value.queue_free()
	await settle()

func collect_one(value, golden: bool = false) -> void:
	value.rules.food = Vector2i(0, 0)
	value.rules.food_golden = golden
	value.rules.golden_chance = 0.0
	var before: int = value.rules.score
	value._try_claim_magnet_food()
	expect(value.rules.food_in_flight and value.apple_flight.active and value.apple_flight.cosmic, "far real apple reserved immediately by cosmic mode")
	for step in range(40):
		value._advance_magnet(0.01)
		if value.rules.score > before: break
	expect(value.rules.score == before + 1, "one arrival credits one real collection")

func key(value, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	value._input(event)

func test_catalog() -> void:
	var value = await app()
	value.activate("sandbox:open")
	expect(value.context().sandbox.powerups.size()==30,"all actual registered powers listed")
	for id in Manager.MORE_IDS:
		var maximum: int = 3 if id == "sprint" else value.power_up_manager._definitions[id].max_level
		for level in range(1,maximum+1):
			value.activate("sandbox:level:%s:%d"%[id,level])
			expect(value.power_up_manager.ability_level(id)==level,"all direct Sandbox upgrades")
		value.activate("sandbox:reset:"+id)
		expect(value.power_up_manager.ability_level(id)==0,"individual reset")
	await dispose(value)

func test_sprint_input() -> void:
	var value = await app(1)
	grant(value,"sprint",3);clear_enemies(value)
	for difficulty in ["easy","normal","hard","extreme"]:
		value.difficulty=difficulty
		var ordinary:float=value.step_seconds()
		value.elapsed=ordinary*0.5
		key(value,true)
		expect(is_equal_approx(value.movement_step_seconds(),ordinary/1.5),"exact relative multiplier every difficulty")
		expect(is_equal_approx(value.elapsed/value.movement_step_seconds(),0.5),"activation preserves interpolation progress")
		value.elapsed=0
		value.rules.request_turn(Vector2i.DOWN)
		value.advance(ordinary/1.5)
		expect(value.rules.snake.direction==Vector2i.DOWN,"queue survives sprint step")
		key(value,false)
		expect(is_equal_approx(value.movement_step_seconds(),ordinary),"release ends speed immediately")
	var center := Vector2i(12,10)
	for heading in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		pose(value,[center,center-heading,center-heading*2],heading)
		key(value,true)
		var interval:float=value.movement_step_seconds()
		expect(is_equal_approx(interval,value.step_seconds()/1.5),"sprint multiplier is direction-independent")
		value.advance(interval)
		expect(value.rules.snake.head==center+heading,"sprint moves one raster cell in each cardinal direction")
		key(value,false)
	pose(value,[center,center-Vector2i.RIGHT,center-Vector2i.RIGHT*2],Vector2i.RIGHT)
	key(value,true)
	var turns:Array[Vector2i]=[Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN]
	for index in range(turns.size()):
		expect(value.rules.request_turn(turns[index]),"three legal queued turns fit before sprint movement")
	for index in range(turns.size()):
		value.advance(value.movement_step_seconds())
		expect(value.rules.snake.direction==turns[index],"sprint preserves queued direction changes")
		expect(value.extended.sprinting(),"sprint remains active through queued direction changes")
	key(value,false)
	await dispose(value)

func test_sprint_pause_and_shop() -> void:
	var value=await app(1)
	grant(value,"sprint",2);clear_enemies(value)
	key(value,true);value.advance(0.1);key(value,false)
	var stamina:float=value.extended.stamina
	value._on_pause();value.advance(5)
	expect(value.extended.stamina==stamina and not value.extended.sprinting(),"pause stops hold and stamina clock")
	value._on_pause();value.advance(0.1)
	expect(value.extended.stamina>stamina,"resume regenerates")
	stamina=value.extended.stamina
	value._open_screen("shop");value.advance(5)
	expect(value.extended.stamina==stamina,"shop does not regenerate")
	await dispose(value)

func test_sprint_collisions() -> void:
	var value=await app(1)
	grant(value,"sprint",3);clear_enemies(value)
	value.activate("sandbox:open");value.activate("sandbox:immortal");value.activate("sandbox:resume")
	var edge := Vector2i(value.rules.board.columns-1,10)
	pose(value,[edge,edge-Vector2i.RIGHT,edge-Vector2i.RIGHT*2],Vector2i.RIGHT)
	key(value,true);value.advance(value.movement_step_seconds())
	expect(value.screen=="dying","sprint does not skip lethal wall")
	await dispose(value)

func test_breeder_round_pause() -> void:
	var value=await app(1)
	grant(value,"apple_breeder",3);clear_enemies(value)
	value.advance(8.9)
	expect(value.rules.extra_food.is_empty(),"no premature spawn during full real-time remainder")
	value.activate("sandbox:open");value.advance(5)
	expect(value.rules.extra_food.is_empty(),"F1 freezes breeder")
	value.activate("sandbox:resume");value.advance(0.1)
	expect(value.rules.extra_food.size()==1,"actual nine-second spawn")
	value.activate("sandbox:open");value.activate("sandbox:round:2")
	expect(value.rules.extra_food.is_empty() and value.extended.breed_elapsed==0,"new round clears extras and timer")
	await dispose(value)

func test_extra_direct_currency() -> void:
	var value=await app(1)
	clear_enemies(value)
	var apple:Dictionary=spawn(value)
	value.rules.extra_food[0].cell=value.rules.snake.head+Vector2i.RIGHT
	value.rules.extra_food[0].golden=true
	value.advance(value.step_seconds())
	expect(value.round_manager.wallet.balance==5 and value.rules.snake.cells.size()==4 and value.rules.extra_food.is_empty(),"actual direct golden extra uses one standard reward/growth")
	value.advance(0.01)
	expect(value.round_manager.wallet.balance==5,"cannot collect twice")
	await dispose(value)

func test_cosmic_many_and_time() -> void:
	var value=await app(1)
	for id in [Manager.COSMIC,"apple_breeder","time_thief"]:grant(value,id,1 if id==Manager.COSMIC else 3)
	clear_enemies(value)
	for i in range(3):spawn(value)
	value.rules.extra_food[0].golden=true
	var before:float=value.round_manager.remaining_seconds
	var money:int=0
	var count:int=0
	for i in range(20):
		value._advance_magnet(0.01)
		if value.rules.extra_food.is_empty():break
	count=value.rules.score
	money=value.round_manager.wallet.balance
	expect(count>=3 and money==count+4,"all concurrent extras and regular rewards counted exactly once")
	expect(is_equal_approx(value.round_manager.remaining_seconds,before-count*1.5),"time thief triggered per real arrival including gold once")
	await dispose(value)

func test_time_shop_completion() -> void:
	var value=await app(1)
	grant(value,"time_thief",3);clear_enemies(value)
	# Switch only the test session to normal round completion routing.
	var owned: Dictionary=value.power_up_manager._owned.duplicate(true)
	value.sandbox.active=false;value.mode="roguelike";value.power_up_manager.set_sandbox_enabled(false)
	value.power_up_manager._owned=owned
	value.round_manager.advance_time(19)
	value.rules.food=value.rules.snake.head+Vector2i.RIGHT
	value.advance(value.step_seconds())
	expect(value.screen=="shop" and value.round_manager.remaining_seconds==0,"actual time thief zero opens ordinary shop")
	expect(value.round_manager.wallet.balance==1,"collection credited before shop")
	await dispose(value)

func test_gold_king_and_no_fake() -> void:
	var value=await app(1)
	grant(value,"snake_king",3);clear_enemies(value)
	for i in range(3):value._credit_real_apple(5)
	expect(value.round_manager.wallet.balance==15 and value.extended.decoys.size()==1,"three golden apples count three not fifteen summons")
	var score:int=value.extended.apple_count
	value._apply_enemy_pickups()
	expect(value.extended.apple_count==score,"non-collection never increments counter")
	await dispose(value)

func test_fire_actual_steps() -> void:
	var value=await app(1)
	grant(value,"fire_tail",3);clear_enemies(value)
	var previous:Vector2i=value.rules.snake.head
	value.advance(value.step_seconds())
	expect(value.extended.flames.size()==1 and value.extended.flames[0].cell==previous,"real successful head move deposits stationary fire")
	value.activate("sandbox:open");value.advance(5)
	expect(value.extended.flames.size()==1,"paused fire lifetime")
	value.activate("sandbox:resume");value.extended.advance(2,value.power_up_manager,value.rules,value.enemy_director)
	expect(value.extended.flames.is_empty(),"two active seconds expires")
	await dispose(value)

func test_king_lure_and_destroy() -> void:
	var value=await app(3)
	grant(value,"snake_king",3)
	for i in range(3):value._credit_real_apple(1)
	var ghost:Dictionary=value.extended.decoys[0]
	value._configure_extended_enemies()
	var target:Vector2i=ghost.cells[0]
	value.rules.enemy_lure=target
	expect(value.enemy_director.enemy._target_for(value.rules)==target,"tracking opponent prioritizes helper")
	value.rules.enemy_lure=Vector2i(-1,-1)
	var enemy=value.enemy_director.enemy
	enemy._activate(value.rules)
	ghost.cells.assign(enemy.body_cells_at(enemy.cell).slice(0,3))
	value.extended.advance(0.01,value.power_up_manager,value.rules,value.enemy_director)
	expect(value.extended.decoys.is_empty(),"enemy contact destroys helper without player reward")
	await dispose(value)

func test_black_normal_contact() -> void:
	var value=await app(2)
	grant(value,"black_hole")
	value.enemy_director.enemy.cell=value.rules.snake.cells.back()
	value.enemy_director.enemy.next_cell=value.enemy_director.enemy.cell
	value.enemy_director.enemy._activate(value.rules)
	value.advance(0.01)
	expect(value.screen=="playing" and value.enemy_director.actors.is_empty(),"normal tail collision safely destroys with black hole alone")
	await dispose(value)

func test_black_boss_and_unstoppable() -> void:
	for number in [10,20]:
		var value=await app(number)
		grant(value,"black_hole");grant(value,Manager.UNSTOPPABLE)
		var boss=value.enemy_director.enemy
		value.enemy_director.set_unstoppable(true)
		value.enemy_director.resolve_unstoppable_contact(boss.body_cells_at(boss.cell))
		value.advance(2)
		expect(value.screen=="playing" and boss.phase in ["active","waiting","spawn_warning"],"combined galactics preserve safe boss return")
		grant(value,Manager.UNSTOPPABLE,0)
		value.sandbox.immortal=false
		expect(value._fail_from_enemy(),"black hole alone never grants boss/projectile immunity")
		await dispose(value)

func test_reset_and_disable() -> void:
	var value=await app(1)
	for id in Manager.MORE_IDS:grant(value,id,1)
	value.activate("sandbox:open");value.activate("sandbox:reset_all")
	expect(value.power_up_manager.owned_snapshot().is_empty() and value.extended.snapshot(value.power_up_manager,value.rules).products.is_empty(),"global reset clears new inventory")
	value.activate("sandbox:exit")
	expect(value.extended.decoys.is_empty() and value.extended.flames.is_empty() and value.extended.flights.is_empty(),"exit clears round helpers")
	await dispose(value)

func test_extreme_all_levels() -> void:
	var value=await app(1)
	value.difficulty="extreme"
	for level in range(1,4):
		for id in Manager.MORE_IDS:grant(value,id,1 if id=="black_hole" else level)
		expect(value.step_seconds()==0.070,"extreme base speed retained")
		key(value,true)
		expect(is_equal_approx(value.movement_step_seconds(),0.05),"extreme sprint exact once")
		key(value,false)
		expect(value.context().abilities.extended.products.size()==7,"HUD exposes seven owned symbols")
	await dispose(value)


func spawn(value) -> Dictionary:
	var empty: Array[Vector2i] = []
	return value.rules.spawn_extra(empty)
