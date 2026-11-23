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
	for method in ["test_suction_growth_limit", "test_simultaneous_suction_growth", "test_long_extreme_and_other_growth"]:
		_case = method
		var before: int = failures.size()
		await call(method)
		if before == failures.size(): passed += 1
	for method in ["test_catalog_and_independent_switches", "test_global_normal_and_gold", "test_successors_are_bounded_and_automatic", "test_magnet_and_ghost_cannot_double_collect", "test_fake_apples_unchanged", "test_suction_works_underground", "test_normal_enemy_body_contact", "test_hazards_do_not_consume_defences", "test_unlimited_walls_and_preserved_portal_charges", "test_self_beats_all_defences_and_sandbox", "test_released_tail_is_legal", "test_boss_destroy_respawn_and_pause", "test_boss_destruction_does_not_end_round", "test_disable_restores_normal_collision", "test_death_and_new_run_reset_passives", "test_both_together_and_unchanged_difficulties", "test_suction_during_both_bosses"]:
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
	var stem: String = "user://tests/galactic_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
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

func test_catalog_and_independent_switches() -> void:
	var value = await app()
	value.activate("sandbox:open")
	var catalog: Array = value.context().sandbox.powerups
	expect(catalog.size() == 22, "sandbox exposes all twenty_two actual products")
	for id in Manager.GALACTIC_IDS:
		value.activate("sandbox:level:" + id + ":1")
		expect(value.power_up_manager.passive_owned(id), "each passive independently enabled without activation key")
		value.activate("sandbox:level:" + id + ":0")
		expect(not value.power_up_manager.passive_owned(id), "each passive independently disabled")
	await dispose(value)

func test_suction_growth_limit() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	clear_enemies(value)
	var cells: Array[Vector2i] = []
	for x in range(20, 1, -1): cells.append(Vector2i(x, 10))
	pose(value, cells, Vector2i.RIGHT)
	for index in range(4): collect_one(value, index == 3)
	expect(value.rules.snake.cells.size() == 19 and value.rules.pending_growth_count() == 1, "only one of four arrivals reserves growth from length nineteen")
	expect(value.round_manager.wallet.balance == 8 and value.rules.score == 4, "all normal and golden rewards are credited at the cap")
	value.rules.step()
	expect(value.rules.snake.cells.size() == Manager.COSMIC_MAX_LENGTH and value.rules.pending_growth_count() == 0, "normal grid movement applies the final segment exactly once")
	collect_one(value, true)
	expect(value.rules.pending_growth_count() == 0 and value.round_manager.wallet.balance == 13, "gold still gives five at twenty without growth")
	expect(value.rules.collect_claimed_food(Manager.COSMIC_MAX_LENGTH) == 1, "successor reservation remains a separate real apple")
	expect(value.rules.collect_claimed_food(Manager.COSMIC_MAX_LENGTH) == 0, "a claimed apple cannot be collected twice")
	await dispose(value)

func test_simultaneous_suction_growth() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	clear_enemies(value)
	var cells: Array[Vector2i] = []
	for x in range(20, 2, -1): cells.append(Vector2i(x, 10))
	pose(value, cells, Vector2i.RIGHT)
	for id in range(1, 5):
		value.rules.extra_food.append({"id": id, "cell": Vector2i(id, 0), "golden": id == 4, "claimed": false})
	for frame in range(100):
		value._advance_magnet(0.01)
		if value.rules.extra_food.is_empty(): break
	expect(value.rules.extra_food.is_empty() and value.extended.flights.is_empty(), "all distant extra apples arrive through actual suction flights")
	expect(value.rules.pending_growth_count() == 2 and value.rules.snake.cells.size() == 18, "parallel main/extra arrivals reserve at most the two available segments")
	expect(value.round_manager.wallet.balance == value.rules.score + 4 and value.rules.score >= 4, "gold premium and every simultaneous apple credited once")
	var score: int = value.rules.score
	for id in range(1, 5): expect(value.rules.collect_extra(id) == 0, "removed extra apple IDs cannot credit twice")
	expect(value.rules.score == score, "duplicate callbacks do not change collection count")
	await dispose(value)

func test_long_extreme_and_other_growth() -> void:
	var value = await app()
	value.activate("sandbox:open")
	value.activate("sandbox:difficulty:extreme")
	value.activate("sandbox:open")
	value.activate("sandbox:saved_apples:25")
	value.activate("sandbox:round:2")
	grant(value, Manager.COSMIC)
	clear_enemies(value)
	var length: int = value.rules.snake.cells.size()
	expect(value.difficulty == "extreme" and length > 20, "actual Extreme restart supplies a long initial snake")
	collect_one(value, true)
	expect(value.rules.snake.cells.size() == length and value.rules.pending_growth_count() == 0 and value.round_manager.wallet.balance == 5, "Extreme body preserved while suction rewards continue without growth")
	grant(value, Manager.COSMIC, 0)
	value.rules.claim_food()
	expect(value.rules.collect_claimed_food() > 0 and value.rules.pending_growth_count() == 1, "ordinary magnet collection above twenty remains uncapped without cosmic")
	var occupied: Array[Vector2i] = []
	var extra: Dictionary = value.rules.spawn_extra(occupied)
	expect(value.rules.collect_extra(int(extra.id)) > 0 and value.rules.pending_growth_count() == 2, "other real-apple collection paths retain their own normal growth")
	await dispose(value)

func test_global_normal_and_gold() -> void:
	for golden in [false, true]:
		var value = await app()
		grant(value, Manager.COSMIC)
		clear_enemies(value)
		collect_one(value, golden)
		expect(value.round_manager.wallet.balance == (5 if golden else 1) and value.rules.pending_growth_count() == 1, "same real wallet and existing growth reservation")
		expect(value.rules.food_in_flight and value.apple_flight.active, "successor is immediately attracted")
		await dispose(value)

func test_successors_are_bounded_and_automatic() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	clear_enemies(value)
	value.rules.golden_chance = 0
	for step in range(100): value._advance_magnet(0.05)
	expect(value.rules.score > 0 and value.rules.score <= 100 and value.round_manager.wallet.balance == value.rules.score, "continuous finite processing, no recursive spawn/collect loop")
	await dispose(value)

func test_magnet_and_ghost_cannot_double_collect() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	grant(value, Manager.MAGNET, 3)
	grant(value, Manager.DOUBLE, 1)
	clear_enemies(value)
	value.rules.food = Vector2i(0, 0)
	value.rules.food_golden = false
	var serial: int = value.rules.food_generation
	value._try_claim_magnet_food()
	value._collect_ghost_food(Vector2i(0, 0), serial)
	expect(value.round_manager.wallet.balance == 0, "reserved food cannot be collected by ghost")
	for step in range(40):
		value._advance_magnet(0.01)
		if value.rules.score > 0: break
	value._collect_ghost_food(Vector2i(0, 0), serial)
	expect(value.round_manager.wallet.balance == 1 and value.rules.score == 1, "exactly one credit across all collection systems")
	await dispose(value)

func test_fake_apples_unchanged() -> void:
	var value = await app(16)
	grant(value, Manager.COSMIC)
	var actor = value.enemy_director.enemy
	actor.fake_apples.append({"cell": Vector2i(2, 2), "remaining": 6.0})
	collect_one(value)
	expect(actor.fake_apples.size() == 1 and actor.fake_apples[0].cell == Vector2i(2, 2), "illusionist decoys never enter real-food suction")
	await dispose(value)

func test_suction_works_underground() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	grant(value, Manager.BURROW, 4)
	clear_enemies(value)
	value._on_burrow()
	expect(value.burrow.active, "real burrow started")
	collect_one(value)
	expect(value.round_manager.wallet.balance == 1, "permanent suction has no artificial underground shutdown")
	await dispose(value)

func test_normal_enemy_body_contact() -> void:
	var value = await app(2)
	grant(value, Manager.UNSTOPPABLE)
	var actor = value.enemy_director.enemy
	actor.cell = value.rules.snake.cells.back()
	actor.next_cell = actor.cell
	actor._activate(value.rules)
	value.advance(0.01)
	expect(value.screen == "playing" and value.enemy_director.actors.is_empty(), "tail-segment contact destroys whole ordinary enemy and preserves player")
	await dispose(value)

func test_hazards_do_not_consume_defences() -> void:
	var value = await app()
	grant(value, Manager.UNSTOPPABLE)
	grant(value, Manager.SHIELD, 3)
	grant(value, Manager.PHOENIX, 3)
	var shield: int = value.power_up_manager._owned[Manager.SHIELD].charges
	var lives: int = value.power_up_manager._owned[Manager.PHOENIX].charges
	value.control_effects.web_remaining = 0.75
	value.control_effects.frost_remaining = 1.0
	value.advance(0.01)
	expect(value.web_remaining == 0 and value.frost_remaining == 0 and value.screen == "playing", "active hostile locks cleared and immune")
	expect(not value._fail_from_enemy() and value.power_up_manager._owned[Manager.SHIELD].charges == shield and value.power_up_manager._owned[Manager.PHOENIX].charges == lives, "hostile attack uses no shield or phoenix charge")
	await dispose(value)

func test_unlimited_walls_and_preserved_portal_charges() -> void:
	var value = await app()
	grant(value, Manager.UNSTOPPABLE)
	clear_enemies(value)
	for with_portal in [false, true]:
		if with_portal: grant(value, Manager.PORTAL, 1)
		var charges: int = int(value.power_up_manager._owned.get(Manager.PORTAL, {}).get("charges", 0))
		var last_column: int = value.rules.board.columns - 1
		var last_row: int = value.rules.board.rows - 1
		var middle_column: int = value.rules.board.columns / 2
		var middle_row: int = value.rules.board.rows / 2
		for entry in [[Vector2i(0, middle_row), Vector2i.LEFT, Vector2i(last_column, middle_row)],
			[Vector2i(last_column, middle_row), Vector2i.RIGHT, Vector2i(0, middle_row)],
			[Vector2i(middle_column, 0), Vector2i.UP, Vector2i(middle_column, last_row)],
			[Vector2i(middle_column, last_row), Vector2i.DOWN, Vector2i(middle_column, 0)]]:
			for repeat in range(3):
				var cells: Array[Vector2i] = [entry[0], entry[0] - entry[1], entry[0] - entry[1] * 2]
				pose(value, cells, entry[1])
				value.advance(value.step_seconds())
				expect(value.screen == "playing" and value.rules.snake.head == entry[2], "unlimited true wall wrapping in every direction")
			expect(int(value.power_up_manager._owned.get(Manager.PORTAL, {}).get("charges", 0)) == charges, "owned portal counter unchanged")
	await dispose(value)

func test_self_beats_all_defences_and_sandbox() -> void:
	for underground in [false, true]:
		var value = await app()
		grant(value, Manager.UNSTOPPABLE)
		grant(value, Manager.SHIELD, 3)
		grant(value, Manager.PHOENIX, 3)
		grant(value, Manager.BURROW, 4)
		clear_enemies(value)
		var cells: Array[Vector2i] = [Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4), Vector2i(6, 4)]
		pose(value, cells, Vector2i.RIGHT)
		value.burrow.reset(4, cells.size())
		if underground: value._on_burrow()
		value.power_up_manager._owned[Manager.PHOENIX].effect_remaining = 5.0
		var lives: int = value.power_up_manager._owned[Manager.PHOENIX].charges
		value.advance(value.step_seconds())
		expect(value.screen == "dying" and value.rules.phase == value.rules.Phase.GAME_OVER, "actual self-contact wins over shield, phoenix grace, digging and sandbox immortality")
		expect(value.power_up_manager._owned[Manager.PHOENIX].charges == lives and not value.power_up_manager.passive_owned(Manager.UNSTOPPABLE), "no resurrection, passive reset on actual death")
		await _tree.create_timer(0.07).timeout
		await settle()
		expect(value.screen == "sandbox_death", "existing death animation reaches existing sandbox Game Over")
		await dispose(value)

func test_released_tail_is_legal() -> void:
	var value = await app()
	grant(value, Manager.UNSTOPPABLE)
	clear_enemies(value)
	var cells: Array[Vector2i] = [Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4)]
	pose(value, cells, Vector2i.RIGHT)
	value.advance(value.step_seconds())
	expect(value.screen == "playing" and value.rules.snake.head == Vector2i(5, 4), "same-step released tail remains legal")
	await dispose(value)

func test_boss_destroy_respawn_and_pause() -> void:
	for number in [10, 20]:
		var value = await app(number)
		grant(value, Manager.UNSTOPPABLE)
		value.round_manager.advance_time(25)
		var boss = value.enemy_director.enemy
		boss.set_round_elapsed_seconds(25)
		var body: Array[Vector2i] = boss.body_cells_at(boss.cell)
		expect(not body.is_empty(), "fixture has an actual active boss")
		if body.is_empty():
			await dispose(value)
			continue
		var cells: Array[Vector2i] = [body[0], body[0] + Vector2i.RIGHT, body[0] + Vector2i.RIGHT * 2]
		pose(value, cells, Vector2i.LEFT)
		value.advance(0.01)
		expect(boss.phase == "galactic_respawn" and value.screen == "playing", "whole boss destroyed, no round completion")
		value.activate("sandbox:open")
		var remaining: float = boss.phase_left
		value.advance(10)
		expect(boss.phase_left == remaining, "F1 pauses boss resurrection")
		value.activate("sandbox:resume")
		value.advance(2.0)
		expect(boss.phase in ["active", "waiting", "spawn_warning"] and boss.boss_phase == 2 and value.screen == "playing", "actual clock, phase and unlimited normal boss fight resume")
		for cell in boss.body_cells_at(boss.cell): expect(cell not in value.rules.snake.cells, "actual respawn avoids complete player body")
		await dispose(value)

func test_boss_destruction_does_not_end_round() -> void:
	var value = await app(20)
	grant(value, Manager.UNSTOPPABLE)
	var boss = value.enemy_director.enemy
	value.enemy_director.set_unstoppable(true)
	value.enemy_director.resolve_unstoppable_contact(boss.body_cells_at(boss.cell))
	expect(value.round_manager.remaining_seconds == 60 and value.round_manager.state == value.round_manager.State.RUNNING, "destroying final boss never grants early win")
	await dispose(value)

func test_disable_restores_normal_collision() -> void:
	var value = await app()
	grant(value, Manager.UNSTOPPABLE)
	grant(value, Manager.UNSTOPPABLE, 0)
	expect(not value._unstoppable(), "passive actually disabled")
	value.activate("sandbox:open")
	value.activate("sandbox:immortal")
	value.activate("sandbox:resume")
	expect(value._fail_from_enemy(), "ordinary death response resumes without passive")
	await dispose(value)

func test_death_and_new_run_reset_passives() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	grant(value, Manager.UNSTOPPABLE)
	value._main_menu()
	expect(not value._cosmic() and not value._unstoppable() and value.power_up_manager.owned_snapshot().is_empty(), "new run/main clears both permanent passives")
	await dispose(value)

func test_both_together_and_unchanged_difficulties() -> void:
	var value = await app()
	grant(value, Manager.COSMIC)
	grant(value, Manager.UNSTOPPABLE)
	clear_enemies(value)
	for difficulty in ["easy", "normal", "hard", "extreme"]:
		value.difficulty = difficulty
		var interval: float = value.step_seconds()
		value.advance(0.01)
		expect(value._cosmic() and value._unstoppable() and interval == float({"easy": 0.18, "normal": 0.12, "hard": 0.075, "extreme": 0.075}[difficulty]), "both passives coexist without changing difficulty speed")
	await dispose(value)

func test_suction_during_both_bosses() -> void:
	for number in [10, 20]:
		var value = await app(number)
		grant(value, Manager.COSMIC)
		grant(value, Manager.UNSTOPPABLE)
		collect_one(value, true)
		expect(value.round_manager.wallet.balance == 5 and value.screen == "playing" and value.enemy_director.enemy != null, "golden global suction works during either real boss fight")
		await dispose(value)
