extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main integration: depth history, active clocks, input and existing actors.
## Inventory fixtures are explicit; only dedicated shop cases purchase offers.

const Main = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Laser = preload("res://scripts/enemies/laser_enemy.gd")
const Hunter = preload("res://scripts/enemies/projectile_hunter_enemy.gd")
const Illusionist = preload("res://scripts/enemies/illusionist_enemy.gd")
const Frost = preload("res://scripts/enemies/frost_enemy.gd")
const Spider = preload("res://scripts/enemies/spider_enemy.gd")
const Gravity = preload("res://scripts/enemies/gravity_core_enemy.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in [
		"test_native_left_and_right_shift_activate_once",
		"test_shift_is_ignored_without_ownership_and_during_echo",
		"test_each_distance_level_surfaces_at_exact_destination",
		"test_head_first_depth_history_preserves_length",
		"test_level_four_uses_five_active_seconds_including_hitches",
		"test_pause_freezes_depth_countdown_and_does_not_activate",
		"test_underground_preserves_four_directions_fifo_and_speed",
		"test_surface_tail_remains_lethal_during_head_protection",
		"test_surface_tail_still_accepts_ordinary_shield_protection",
		"test_underground_head_and_following_segments_ignore_body",
		"test_underground_ignores_laser_and_projectile_contacts",
		"test_projectile_crossing_surface_segment_is_still_fatal",
		"test_self_collision_is_fatal_even_with_charges_and_grace",
		"test_wall_is_fatal_underground_without_portal",
		"test_portal_preserves_depth_history_and_charge_use",
		"test_emerging_in_enemy_bypasses_shield",
		"test_emerging_in_active_laser_bypasses_shield",
		"test_timed_emergence_checks_same_position_before_next_step",
		"test_safe_emergence_resumes_normal_collecting",
		"test_true_and_fake_apples_cannot_be_collected_underground",
		"test_no_new_magnet_flight_until_head_surfaces",
		"test_existing_magnet_flight_waits_and_rewards_once_after_surface",
		"test_surface_status_is_cleared_without_destroying_fifo",
		"test_surface_fields_cannot_reapply_status_underground",
		"test_all_round_charges_exhaust_and_refill_on_next_round",
		"test_second_tunnel_keeps_prior_tail_and_lethal_self_contact",
		"test_shop_and_boss_intro_reject_shift_and_freeze_state",
		"test_new_run_and_classic_discard_burrow",
		"test_actual_shop_freezes_dynamic_price_and_debits_it_once",
		"test_both_real_bosses_only_hit_surface_segments",
		"test_hydra_projectiles_and_summons_respect_segment_depth",
		"test_all_six_worlds_share_identical_depth_rules_and_hud",
	]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if _failures.size() == before: _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures.append("Burrow app / %s: %s" % [_case, detail])


func _new_app(round_number: int = 1):
	var app = Main.instantiate()
	var stem: String = "user://tests/burrow_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([app.database_path, app.preferences_path, app.display_preferences_path])
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.02
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _tree.process_frame
	app.set_process(false)
	RoundFixture.start(app, round_number)
	if app.screen == "boss_intro": app.activate("skip_boss_intro")
	app.enemy_director.clear()
	app._present_enemies()
	_expect(app.database_error.is_empty(), "an isolated temporary SQLite store opens")
	_pose(app)
	return app


func _dispose(app) -> void:
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame


func _pose(app, head: Vector2i = Vector2i(10, 10)) -> void:
	app.rules.start_round()
	app.rules.snake.cells.assign([head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.clear_turns()
	app.rules.food = Vector2i(21, 17)
	app.rules.food_golden = false
	app.elapsed = 0.0
	app.board_view.reset_visuals(app.rules)
	app.round_manager.wallet.reset()
	app.round_manager.round_apples = 0


func _level(app, id: String, level: int, charges: int = -1) -> void:
	app.power_up_manager._owned[id] = {"level": level, "charges": charges, "active": false}
	app._present_power_ups()
	app._update_round_hud()


func _activate(app, level: int = 1) -> void:
	_level(app, "burrow", level)
	app._on_burrow()
	var maximum: int = 2 if level < 3 else 3
	_expect(app.burrow.active and not app.burrow.available and app.burrow.remaining_uses == maximum - 1, "a valid first activation consumes exactly one of the round's uses")


func _key(app, location: int, echo: bool = false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_SHIFT
		event.physical_keycode = KEY_SHIFT
		event.location = location
		event.pressed = pressed
		event.echo = echo and pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _step(app) -> void:
	app.advance(app.movement_step_seconds())


func _actor(app, actor) -> void:
	app.enemy_director.enemy = actor
	app.enemy_director.actors.assign([actor])


func _mine(app, spot: Vector2i):
	var actor = Mine.new(606)
	actor.body_size = Vector2i.ONE
	actor.cell = spot
	actor.next_cell = spot
	actor.phase = "active"
	actor.phase_left = 100.0
	_actor(app, actor)
	return actor


func _laser(app, spot: Vector2i):
	var actor = Laser.new(607)
	actor.cell = Vector2i(2, 2)
	actor.next_cell = actor.cell
	actor.phase = "attack_active"
	actor.phase_left = 100.0
	actor.attack_cells.assign([spot])
	_actor(app, actor)
	return actor


func _hunter(app, target: Vector2i):
	var actor = Hunter.new(608)
	actor.cell = Vector2i(2, 2)
	actor.next_cell = actor.cell
	actor.phase = "active"
	actor.phase_left = 100.0
	actor._attack_left = 100.0
	actor.projectiles.append({"cell": target + Vector2i.UP, "direction": Vector2i.DOWN, "remaining": 0.001})
	_actor(app, actor)
	return actor


func _deadline(app) -> void:
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.001)
	app.advance(0.001)


func test_native_left_and_right_shift_activate_once() -> void:
	for location in [KEY_LOCATION_LEFT, KEY_LOCATION_RIGHT]:
		var app = await _new_app()
		_level(app, "burrow", 2)
		await _key(app, location)
		_expect(app.burrow.active and app.burrow.remaining_cells == 5 and app.burrow.remaining_uses == 1, "both physical Shift keys activate without being held and spend exactly one use")
		_step(app)
		var remaining: int = app.burrow.remaining_cells
		await _key(app, location)
		_expect(app.burrow.remaining_cells == remaining and app.burrow.remaining_uses == 1 and not app.burrow.available, "a repeated press cannot restart, extend or spend another tunnel")
		await _dispose(app)


func test_shift_is_ignored_without_ownership_and_during_echo() -> void:
	var app = await _new_app()
	await _key(app, KEY_LOCATION_LEFT)
	_expect(not app.burrow.active and app.burrow.remaining_uses == 0, "Shift cannot create an unowned ability or charge")
	_level(app, "burrow", 1)
	app.burrow.configure(1, app.rules.snake.cells.size())
	await _key(app, KEY_LOCATION_RIGHT, true)
	_expect(not app.burrow.active and app.burrow.remaining_uses == 2, "keyboard autorepeat cannot activate or spend the ability")
	app._main_menu()
	await _key(app, KEY_LOCATION_LEFT)
	_expect(not app.burrow.active, "main menu does not activate the ability")
	await _dispose(app)


func test_each_distance_level_surfaces_at_exact_destination() -> void:
	for level in range(1, 4):
		var app = await _new_app()
		_activate(app, level)
		var distance: int = [3, 5, 8][level - 1]
		var original: Vector2i = app.rules.snake.head
		for index in range(distance):
			_step(app)
			_expect(app.rules.snake.head == original + Vector2i.RIGHT * (index + 1), "each accepted move advances exactly one ordinary raster cell")
			_expect(app.burrow.active == (index + 1 < distance), "level %d surfaces exactly at move %d" % [level, distance])
			_expect(app.burrow.remaining_cells == maxi(0, distance - index - 1), "distance counter follows committed moves rather than frames")
		_expect(app.screen == "playing" and app.rules.snake.cells.size() == 3, "safe exact-distance emergence retains the original body")
		await _dispose(app)


func test_head_first_depth_history_preserves_length() -> void:
	var app = await _new_app()
	_activate(app)
	_expect(app.burrow.depths == [true, false, false], "only the head enters at activation")
	_step(app)
	_expect(app.burrow.depths == [true, true, false], "the first following segment enters at the recorded entry cell")
	_step(app)
	_expect(app.burrow.depths == [true, true, true], "the second cell remains inside the three-cell tunnel")
	_step(app)
	_expect(app.burrow.depths == [false, true, true], "the head resurfaces while the two following segments remain underground")
	_step(app)
	_expect(app.burrow.depths == [false, false, true], "the following segment resurfaces one grid step later")
	_step(app)
	_expect(app.burrow.depths == [false, false, false] and app.rules.snake.cells.size() == 3, "the tail follows without a whole-body switch or length change")
	await _dispose(app)


func test_level_four_uses_five_active_seconds_including_hitches() -> void:
	var app = await _new_app()
	_activate(app, 4)
	var clock: float = app.round_manager.remaining_seconds
	app.advance(4.999)
	_expect(app.burrow.active and is_equal_approx(app.burrow.remaining_seconds, 0.001), "a stalled frame still consumes the promised active countdown")
	_expect(app.rules.snake.head == Vector2i(11, 10), "timed digging retains the existing one-step hitch cap")
	app.advance(0.001)
	_expect(not app.burrow.active and app.burrow.remaining_seconds == 0.0, "the head surfaces at exactly five active seconds")
	_expect(is_equal_approx(clock - app.round_manager.remaining_seconds, 5.0), "digging does not pause or accelerate the existing round clock")
	await _dispose(app)


func test_pause_freezes_depth_countdown_and_does_not_activate() -> void:
	var app = await _new_app()
	_level(app, "burrow", 4)
	app._on_pause()
	await _key(app, KEY_LOCATION_LEFT)
	_expect(not app.burrow.active, "Shift cannot activate in pause")
	app.activate("resume")
	app._on_burrow()
	app.advance(0.1)
	var remaining: float = app.burrow.remaining_seconds
	var depths: Array = app.burrow.depths.duplicate()
	var cells: Array = app.rules.snake.cells.duplicate()
	var uses: int = app.burrow.remaining_uses
	app._on_pause()
	app.advance(100.0)
	await _key(app, KEY_LOCATION_RIGHT)
	_expect(app.burrow.remaining_seconds == remaining and app.burrow.depths == depths and app.rules.snake.cells == cells and app.burrow.remaining_uses == uses, "pause freezes every underground timer, segment and charge")
	app.activate("resume")
	app.advance(0.1)
	_expect(is_equal_approx(app.burrow.remaining_seconds, remaining - 0.1), "resume consumes only resumed gameplay time")
	await _dispose(app)


func test_underground_preserves_four_directions_fifo_and_speed() -> void:
	for difficulty in ["easy", "hard"]:
		var app = await _new_app()
		app.difficulty = difficulty
		var speed: float = app.movement_step_seconds()
		_activate(app, 4)
		_step(app)
		for direction in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]: app._on_direction(direction)
		_expect(app.rules.queued_turns() == [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP], "digging retains the original three-entry input FIFO")
		for direction in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			_step(app)
			_expect(app.rules.snake.direction == direction and app.screen == "playing", "all four directions remain available underground")
		_expect(app.rules.queued_turns().is_empty() and app.movement_step_seconds() == speed, "neither the queue nor original speed changes during digging")
		await _dispose(app)


func test_surface_tail_remains_lethal_during_head_protection() -> void:
	var app = await _new_app()
	_activate(app, 3)
	_mine(app, app.rules.snake.cells[1])
	app.advance(0.001)
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER, "a surface body segment remains vulnerable while the head is underground")
	await _dispose(app)


func test_surface_tail_still_accepts_ordinary_shield_protection() -> void:
	var app = await _new_app()
	_level(app, "shield", 2, 1)
	_activate(app, 3)
	var actor = _mine(app, app.rules.snake.cells[1])
	app.advance(0.01)
	_expect(app.screen == "playing" and app.context().abilities.shield_charges == 0 and actor.time > 0.0, "ordinary exposed-tail contact retains shield protection and enemy clocks")
	await _dispose(app)


func test_underground_head_and_following_segments_ignore_body() -> void:
	var app = await _new_app()
	_activate(app, 3)
	var actor = _mine(app, app.rules.snake.head)
	app.advance(0.001)
	_expect(app.screen == "playing" and actor.time > 0.0, "a protected head does not stop an overlapping enemy's simulation")
	app.enemy_director.clear()
	_step(app)
	_mine(app, app.rules.snake.cells[1])
	app.advance(0.001)
	_expect(app.screen == "playing", "an underground following body segment is also excluded from contact")
	await _dispose(app)


func test_underground_ignores_laser_and_projectile_contacts() -> void:
	for hazard in ["laser", "projectile"]:
		var app = await _new_app()
		_activate(app, 3)
		var actor = _laser(app, app.rules.snake.head) if hazard == "laser" else _hunter(app, app.rules.snake.head)
		app.advance(0.002)
		_expect(app.screen == "playing" and actor.time > 0.0, "%s keeps advancing without hitting an underground head" % hazard)
		await _dispose(app)


func test_projectile_crossing_surface_segment_is_still_fatal() -> void:
	var app = await _new_app()
	_activate(app, 3)
	_hunter(app, app.rules.snake.cells[1])
	app.advance(0.002)
	_expect(app.screen == "dying", "projectile swept contact still detects exposed trailing segments")
	await _dispose(app)


func test_self_collision_is_fatal_even_with_charges_and_grace() -> void:
	var app = await _new_app()
	app.rules.snake.cells.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	app.rules.snake.direction = Vector2i.UP
	_level(app, "shield", 3, 1)
	_activate(app, 3)
	# Existing grace must not turn an underground self hit into a blocked step.
	app.power_up_manager.absorb_collision("enemy")
	app.power_up_manager._owned["shield"]["charges"] = 1
	app._on_direction(Vector2i.RIGHT)
	_step(app)
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER, "underground self contact bypasses both shield charges and grace")
	_expect(app.context().abilities.shield_charges == 1, "a fatal underground self collision cannot consume or activate shield")
	await _dispose(app)


func test_wall_is_fatal_underground_without_portal() -> void:
	var app = await _new_app()
	_pose(app, Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2))
	_level(app, "shield", 3, 1)
	_activate(app, 3)
	_step(app)
	_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "ordinary board limits remain fatal underground without a portal")
	await _dispose(app)


func test_portal_preserves_depth_history_and_charge_use() -> void:
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var app = await _new_app()
		var middle_column: int = app.rules.board.columns / 2
		var middle_row: int = app.rules.board.rows / 2
		var head := Vector2i(app.rules.board.columns - 1, middle_row)
		if direction == Vector2i.LEFT: head = Vector2i(0, middle_row)
		elif direction == Vector2i.DOWN: head = Vector2i(middle_column, app.rules.board.rows - 1)
		elif direction == Vector2i.UP: head = Vector2i(middle_column, 0)
		app.rules.snake.cells.assign([head, head - direction, head - direction * 2])
		app.rules.snake.direction = direction
		app.board_view.reset_visuals(app.rules)
		_level(app, "wall_portal", 1, 1)
		_activate(app, 3)
		_step(app)
		var expected: Vector2i = Vector2i(posmod(head.x + direction.x, app.rules.board.columns),
			posmod(head.y + direction.y, app.rules.board.rows))
		_expect(app.rules.snake.head == expected and app.screen == "playing", "portal still crosses the correct opposite border while underground")
		_expect(app.burrow.active and app.burrow.depths == [true, true, false] and app.burrow.remaining_cells == 7, "portal preserves individually following underground history and counts one cell")
		_expect(app.context().abilities.portal_charges == 0 and app.rules.snake.cells.size() == 3, "crossing consumes one existing portal charge without altering body length")
		await _dispose(app)


func test_emerging_in_enemy_bypasses_shield() -> void:
	var app = await _new_app()
	_level(app, "shield", 3, 1)
	_activate(app)
	_mine(app, app.rules.snake.head + Vector2i.RIGHT * 3)
	_step(app)
	_expect(app.screen == "playing", "the first subterranean cell may pass beside a surface enemy")
	_step(app)
	_expect(app.screen == "playing", "the second subterranean cell is still protected")
	_step(app)
	_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "enemy contact on the exact emergence cell is fatal without consuming shield")
	await _dispose(app)


func test_emerging_in_active_laser_bypasses_shield() -> void:
	var app = await _new_app()
	_level(app, "shield", 3, 1)
	_activate(app)
	_laser(app, app.rules.snake.head + Vector2i.RIGHT * 3)
	_step(app)
	_step(app)
	_step(app)
	_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "an active surface hazard is fatal at emergence despite shield ownership")
	await _dispose(app)


func test_timed_emergence_checks_same_position_before_next_step() -> void:
	var app = await _new_app()
	_level(app, "shield", 3, 1)
	_activate(app, 4)
	app.advance(4.99)
	_mine(app, app.rules.snake.head)
	app.advance(0.01)
	_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "time expiry checks the current cell before a later escape move and bypasses shield")
	await _dispose(app)


func test_safe_emergence_resumes_normal_collecting() -> void:
	var app = await _new_app()
	_activate(app)
	_step(app)
	_step(app)
	_step(app)
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	_step(app)
	_expect(app.screen == "playing" and app.rules.score == 1 and app.rules.snake.cells.size() == 4, "safe emergence restores ordinary food collection and one growth")
	_expect(app.round_manager.wallet.balance == 1 and app.round_manager.wallet.total_collected == 1, "the original wallet receives the ordinary apple once")
	await _dispose(app)


func test_true_and_fake_apples_cannot_be_collected_underground() -> void:
	for golden in [false, true]:
		var app = await _new_app()
		app.rules.food = app.rules.snake.head + Vector2i.RIGHT
		app.rules.food_golden = golden
		var food: Vector2i = app.rules.food
		var illusionist = Illusionist.new(610)
		illusionist.cell = Vector2i(2, 2)
		illusionist.next_cell = illusionist.cell
		illusionist.phase = "active"
		illusionist.phase_left = 100.0
		illusionist._create_left = 100.0
		# A fake and a genuine apple cannot share one surface reservation. Put
		# the fake under the initial head and real food on the next tunnel cell.
		illusionist.fake_apples.append({"cell": app.rules.snake.head, "remaining": 5.0, "duration": 5.0})
		_actor(app, illusionist)
		app.round_manager.wallet.collect_apple()
		_activate(app, 3)
		_step(app)
		_expect(app.rules.food == food and app.rules.score == 0 and app.rules.snake.cells.size() == 3, "neither normal nor golden real food is consumed underground")
		_expect(app.round_manager.wallet.balance == 1 and illusionist.fake_apples.size() == 1, "a surface fake cannot debit currency from the underground head")
		await _dispose(app)


func test_no_new_magnet_flight_until_head_surfaces() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	app.rules.food = app.rules.snake.head + Vector2i(2, -1)
	_activate(app)
	app.advance(0.01)
	_expect(not app.apple_flight.active and not app.rules.food_in_flight, "an underground head cannot start attracting an in-range apple")
	_step(app)
	_step(app)
	_step(app)
	_expect(not app.burrow.active and app.apple_flight.active and app.rules.food_in_flight, "a surfaced head immediately permits the original visible magnet flight again")
	await _dispose(app)


func test_existing_magnet_flight_waits_and_rewards_once_after_surface() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	app.rules.food = app.rules.snake.head + Vector2i(0, -3)
	app.rules.food_golden = true
	app.advance(0.005)
	_expect(app.apple_flight.active, "the existing visible flight starts above ground")
	_activate(app)
	var position: Vector2 = app.apple_flight.position
	var age: float = app.apple_flight.age
	_step(app)
	_expect(app.apple_flight.active and app.apple_flight.position == position and app.apple_flight.age == age, "an already reserved apple freezes its flight while the head is underground")
	_expect(app.round_manager.wallet.balance == 0 and app.rules.score == 0, "underground flight cannot deliver currency or score early")
	_step(app)
	_step(app)
	for index in range(200):
		if not app.apple_flight.active: break
		app.advance(0.005)
	_expect(not app.apple_flight.active and app.round_manager.wallet.balance == 5 and app.rules.score == 1, "resumed gold flight rewards exactly once at the surfaced head")
	app.rules.food = Vector2i(0, 0)
	app.advance(0.01)
	_expect(app.round_manager.wallet.balance == 5 and app.round_manager.wallet.total_collected == 1, "resumption does not duplicate the reserved apple")
	await _dispose(app)


func test_surface_status_is_cleared_without_destroying_fifo() -> void:
	var app = await _new_app()
	app._on_direction(Vector2i.UP)
	app._on_direction(Vector2i.LEFT)
	app.frost_remaining = 2.0
	app.web_remaining = 0.5
	app._set_gravity_active(true)
	_activate(app, 3)
	_expect(app.frost_remaining == 0.0 and app.web_remaining == 0.0 and not app.gravity_active, "entering underground removes surface-only slow, web and gravity status")
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT], "clearing surface status preserves accepted input turns")
	_step(app)
	_expect(app.rules.snake.direction == Vector2i.UP, "the preserved first turn executes at original speed")
	await _dispose(app)


func test_surface_fields_cannot_reapply_status_underground() -> void:
	for kind in ["frost", "web", "gravity"]:
		var app = await _new_app()
		var actor = Frost.new(613)
		if kind == "web": actor = Spider.new(613)
		elif kind == "gravity": actor = Gravity.new(613)
		actor.cell = Vector2i(2, 2)
		actor.next_cell = actor.cell
		actor.phase = "active"
		actor.phase_left = 100.0
		if kind == "gravity":
			actor._field_left = 100.0
			actor._relocate_left = 100.0
		actor.effects.append({"cell": app.rules.snake.head, "kind": kind, "phase": "active", "remaining": 5.0, "duration": 5.0})
		_actor(app, actor)
		_activate(app, 3)
		app.advance(0.01)
		_expect(app.screen == "playing" and app.frost_remaining == 0.0 and app.web_remaining == 0.0 and not app.gravity_active, "surface %s cannot affect an underground head" % kind)
		_expect(actor.time > 0.0 and float(actor.effects[0].remaining) < 5.0, "surface field life and actor time continue normally")
		await _dispose(app)


func test_all_round_charges_exhaust_and_refill_on_next_round() -> void:
	for level in range(1, 5):
		var app = await _new_app()
		_level(app, "wall_portal", 4)
		_level(app, "burrow", level)
		var uses: int = 2 if level < 3 else 3
		for use in range(uses):
			app._on_burrow()
			_expect(app.burrow.active and app.burrow.remaining_uses == uses - use - 1, "level %d activation %d spends exactly one use" % [level, use + 1])
			app._update_round_hud()
			_expect(app.context().abilities.burrow_remaining_uses == uses - use - 1 and app.context().abilities.burrow_max_uses == uses, "live HUD context reports every spent use")
			if level == 4:
				app.advance(5.0)
			else:
				for step in range([3, 5, 8][level - 1]): _step(app)
			_expect(app.screen == "playing" and not app.burrow.active and app.burrow.available == (use + 1 < uses), "safe emergence makes only the remaining allocated uses available")
		app._on_burrow()
		_expect(not app.burrow.active and not app.burrow.available and app.burrow.remaining_uses == 0, "a fully spent round rejects further activation")
		_deadline(app)
		_expect(app.screen == "shop" and not app.burrow.available and app.burrow.remaining_uses == 0, "shop opening cannot refill the completed round")
		var session: int = app.context().shop.session_id
		app._shop_closing = true
		app._shop_exit_session = session
		app._finish_shop_exit(session)
		app.enemy_director.clear()
		_expect(app.round_manager.round_number == 2 and app.burrow.available and not app.burrow.active and app.burrow.remaining_uses == uses and app.burrow.max_uses == uses, "the actual next-round lifecycle restores all level-dependent charges")
		app._on_burrow()
		_expect(app.burrow.active and app.burrow.remaining_uses == uses - 1, "owned level persists and consumes one newly refilled charge")
		_expect(app.burrow.remaining_seconds == 5.0 if level == 4 else app.burrow.remaining_cells == [3, 5, 8][level - 1], "new round retains the correct distance or five-second duration")
		await _dispose(app)


func test_second_tunnel_keeps_prior_tail_and_lethal_self_contact() -> void:
	var app = await _new_app()
	app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10), Vector2i(7, 10), Vector2i(6, 10)])
	_activate(app)
	for step in range(3): _step(app)
	_expect(app.burrow.depths == [false, true, true, true, false] and app.burrow.available, "earlier tunnel still spans the following body when the head can dig again")
	_level(app, "shield", 3, 1)
	app._on_burrow()
	_expect(app.burrow.depths == [true, true, true, true, false] and app.burrow.remaining_uses == 0 and app.burrow.holes.size() == 3, "second use retains earlier segment history and unfinished entry/exit holes")
	for direction in [Vector2i.UP, Vector2i.LEFT]:
		app._on_direction(direction)
		_step(app)
		_expect(app.screen == "playing", "a safe turn in the second tunnel keeps ordinary movement and collision rules")
	app._on_direction(Vector2i.DOWN)
	_step(app)
	_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "second-use contact with the underground body remains fatal and bypasses shield")
	await _dispose(app)


func test_shop_and_boss_intro_reject_shift_and_freeze_state() -> void:
	var app = await _new_app()
	_level(app, "burrow", 4)
	app.burrow.configure(4, app.rules.snake.cells.size())
	var uses: int = app.burrow.remaining_uses
	_deadline(app)
	await _key(app, KEY_LOCATION_LEFT)
	app.advance(100.0)
	_expect(app.screen == "shop" and not app.burrow.active and app.burrow.remaining_uses == uses, "a real shop rejects Shift without spending charges or starting an underground clock")
	app.round_manager._begin_round(10)
	app._start_roguelike_round()
	await _key(app, KEY_LOCATION_RIGHT)
	app.advance(0.01)
	_expect(app.screen == "boss_intro" and not app.burrow.active and app.burrow.available and app.burrow.remaining_uses == 3, "the boss introduction cannot activate or consume the new round's refilled ability")
	await _dispose(app)


func test_new_run_and_classic_discard_burrow() -> void:
	var app = await _new_app()
	_activate(app, 4)
	app._start_roguelike_run()
	app.enemy_director.clear()
	_expect(not app.burrow.active and app.burrow.level == 0 and app.power_up_manager.owned_snapshot().is_empty(), "a fresh run clears digging ownership, timers and segment history")
	_activate(app, 4)
	app._start_round()
	await _key(app, KEY_LOCATION_LEFT)
	_expect(app.mode == "classic" and not app.burrow.active and app.burrow.level == 0 and not app.context().has("abilities"), "classic has no digging state or ability input")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	_step(app)
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4, "classic ordinary food and movement remain intact")
	await _dispose(app)


func test_actual_shop_freezes_dynamic_price_and_debits_it_once() -> void:
	var app = await _new_app(14)
	# Explicit single-product registry makes this a deterministic native card
	# boundary while still using the production Resource, pricing and purchase.
	var manager_script = load("res://scripts/powerups/power_up_manager.gd")
	app.power_up_manager = manager_script.new(612)
	app.power_up_manager.register_definition(load("res://resources/powerups/burrow.tres"))
	for index in range(14): app.round_manager.wallet.collect_apple()
	_deadline(app)
	var shop: Dictionary = app.context().shop
	var offer: Dictionary = shop.offers[0]
	_expect(offer.id == "burrow" and offer.price == 14 and offer.can_buy, "the real shop for round 15 rounds base ten times 1.56 with85-percent pricing up to fourteen")
	var card = app.menus.shop_view.cards[0]
	_expect(card.offer.price == offer.price and card._slot_label.text.contains("STUFE"), "the native card shows the exact frozen next-level offer")
	app.advance(100.0)
	app._refresh_ui()
	_expect(app.context().shop.offers[0].price == 14, "waiting and refreshing cannot increase a price inside an open shop")
	app.activate("shop_buy:%d:0" % shop.session_id)
	app.activate("shop_buy:%d:0" % shop.session_id)
	_expect(app.round_manager.wallet.balance == 0 and app.round_manager.wallet.total_collected == 14, "displayed fourteen is debited once through the existing wallet")
	_expect(app.power_up_manager.owned_snapshot()[0].level == 1 and app.context().shop.offers[0].upgrade_level == 2 and not app.context().shop.offers[0].purchased, "the four-level epic resource uses the existing successful-purchase path")
	await _dispose(app)


func test_both_real_bosses_only_hit_surface_segments() -> void:
	for round_number in [10, 20]:
		var app = await _new_app(round_number)
		app.enemy_director.start_round(round_number, app.rules)
		app.enemy_director.begin_boss_fight(app.rules)
		var boss = app.enemy_director.enemy
		var danger: Array[Vector2i] = boss.danger_cells()
		_expect(not danger.is_empty(), "the actual boss retains its original active body")
		if danger.is_empty():
			await _dispose(app)
			continue
		var spot: Vector2i = danger[0]
		# Keep the two surface segments outside every boss field; only the head
		# overlaps. The depth filter must not alter the true AI/navigation body.
		var safe: Array[Vector2i] = []
		var last_column: int = app.rules.board.columns - 1
		var last_row: int = app.rules.board.rows - 1
		for candidate in [Vector2i(0, 0), Vector2i(last_column, 0), Vector2i(0, last_row), Vector2i(last_column, last_row)]:
			if not danger.has(candidate): safe.append(candidate)
		_expect(safe.size() >= 2, "fixture has safe exposed tail cells")
		if safe.size() < 2:
			await _dispose(app)
			continue
		app.rules.snake.cells.assign([spot, safe[0], safe[1]])
		_activate(app, 3)
		var before: float = boss.time
		app.advance(0.001)
		_expect(app.screen == "playing" and boss.time > before, "boss body ignores only underground head while its original clock advances")
		# Move a still-surface segment onto the same lethal body, without changing
		# the head's protection, to verify this is not whole-snake invulnerability.
		app.rules.snake.cells[1] = spot
		app.advance(0.001)
		_expect(app.screen == "dying", "both bosses retain lethal contact with an exposed body segment")
		await _dispose(app)


func test_hydra_projectiles_and_summons_respect_segment_depth() -> void:
	for kind in ["projectile", "summon"]:
		for exposed in [false, true]:
			var app = await _new_app(20)
			app.enemy_director.start_round(20, app.rules)
			app.enemy_director.begin_boss_fight(app.rules)
			var boss = app.enemy_director.enemy
			_activate(app, 3)
			var target: Vector2i = app.rules.snake.cells[1] if exposed else app.rules.snake.head
			var origin: Vector2i = target + Vector2i.UP
			if kind == "projectile":
				boss.projectiles.append({"id": 991, "group_id": 991, "cell": origin, "previous_cell": origin,
					"next_cell": target, "heading": Vector2i.DOWN, "axis": Vector2.DOWN,
					"path": [origin, target, target + Vector2i.DOWN], "path_index": 0, "phase": "active",
					"remaining": 0.001, "duration": 1.0, "move_seconds": 1.0, "move_left": 0.001})
			else:
				boss.summons.append({"id": 992, "group_id": 992, "cell": origin, "previous_cell": origin,
					"next_cell": target, "heading": Vector2i.DOWN, "phase": "active", "remaining": 5.0,
					"duration": 5.0, "move_seconds": 1.0, "move_left": 0.001})
			app.advance(0.002)
			_expect((app.screen == "dying") == exposed, "Hydra %s swept contact hits only the exposed body, never an underground head" % kind)
			# The ordinary death path clears the actor and resets its clocks.
			if not exposed: _expect(boss.time > 0.0, "Hydra attack processing continues during underground protection")
			await _dispose(app)


func test_all_six_worlds_share_identical_depth_rules_and_hud() -> void:
	for index in range(Catalog.BACKGROUND_IDS.size()):
		var app = await _new_app()
		app.background_id = Catalog.BACKGROUND_IDS[index]
		app.skin_id = Catalog.THEMED_SKIN_IDS[index]
		app.board_view.set_appearance(app.skin_id, app.background_id)
		_activate(app, 2)
		_step(app)
		_expect(app.burrow.remaining_cells == 4 and app.burrow.depths == [true, true, false], "world %s preserves exact gameplay history" % app.background_id)
		app._update_round_hud()
		_expect(app.context().abilities.burrow_level == 2 and app.context().abilities.burrow_active and app.context().abilities.burrow_remaining_cells == 4 and app.context().abilities.burrow_remaining_uses == 1 and app.context().abilities.burrow_max_uses == 2, "the ordinary gameplay HUD receives live digging level, state, distance and remaining uses")
		for point in app.board_view.visual_positions():
			_expect(point.is_finite(), "all themed skins retain finite ordinary movement interpolation")
		await _dispose(app)
