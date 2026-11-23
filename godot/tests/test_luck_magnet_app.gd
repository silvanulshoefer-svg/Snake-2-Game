extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real controller integration. Level fixtures are explicit; shop purchase and
## probability boundaries are covered by the separate domain suite.

const Main = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Thief = preload("res://scripts/enemies/thief_enemy.gd")
const Shadow = preload("res://scripts/enemies/shadow_snake_enemy.gd")
const Illusionist = preload("res://scripts/enemies/illusionist_enemy.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_production_registers_thirty_approved_products",
		"test_direct_normal_food_keeps_one_credit_and_segment",
		"test_direct_golden_food_credits_five_but_counts_once",
		"test_golden_balance_reaches_the_existing_shop",
		"test_normal_flight_reserves_before_reward_and_grows_once",
		"test_golden_flight_credits_five_exactly_once",
		"test_every_magnet_radius_is_a_grid_center_circle",
		"test_flight_tracks_moving_interpolated_head_and_turn_queue",
		"test_flight_finishes_at_both_original_snake_speeds",
		"test_pause_freezes_flight_position_age_and_wallet",
		"test_timed_round_end_cancels_flight_before_shop",
		"test_enemy_death_cancels_unrewarded_flight",
		"test_new_round_clears_flight_and_retains_owned_levels",
		"test_new_run_and_classic_remove_flight_and_bonuses",
		"test_claimed_food_cannot_autospawn_or_be_claimed_again",
		"test_thief_can_still_steal_unclaimed_golden_food",
		"test_shadow_can_still_steal_and_grow_from_unclaimed_food",
		"test_thief_cannot_take_player_reserved_food",
		"test_shadow_cannot_grow_from_player_reserved_food",
		"test_fake_food_is_never_attracted_and_keeps_single_penalty",
		"test_corner_flight_stays_finite_and_inside_the_board",
		"test_portal_turn_keeps_flight_continuous_and_rewards_once",
		"test_all_six_worlds_keep_golden_and_magnet_gameplay"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var filename: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(filename): DirAccess.remove_absolute(filename)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Luck/magnet app / %s: %s" % [_case, detail])


func _new_app():
	var app = Main.instantiate()
	var stem: String = "user://tests/luck_magnet_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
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
	RoundFixture.start(app, 1)
	app.enemy_director.clear()
	app._present_enemies()
	_expect(app.database_error.is_empty(), "isolated native SQLite opens")
	_pose(app)
	return app


func _dispose(app) -> void:
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame


func _level(app, id: String, level: int) -> void:
	# Explicit inventory fixture: do not depend on a random three-card offer.
	app.power_up_manager._owned[id] = {"level": level, "charges": -1, "active": false}
	app._present_power_ups()


func _pose(app, head: Vector2i = Vector2i(10, 10)) -> void:
	app.rules.start_round()
	app.rules.snake.cells.assign([head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i(21, 17)
	app.rules.food_golden = false
	app.rules.golden_chance = 0.0
	app.rules.clear_turns()
	app.elapsed = 0.0
	app.round_manager.wallet.reset()
	app.round_manager.round_apples = 0
	app.board_view.reset_visuals(app.rules)
	app._present_power_ups()


func _food(app, spot: Vector2i, golden: bool = false) -> void:
	app.rules.food = spot
	app.rules.food_golden = golden
	app.board_view.present(app.rules, app.elapsed / app.movement_step_seconds())


func _start_flight(app, golden: bool = false, offset: Vector2i = Vector2i(0, -1)) -> void:
	_food(app, app.rules.snake.head + offset, golden)
	app.advance(0.005)
	_expect(app.apple_flight.active and app.rules.food_in_flight, "the actual controller reserves an apple inside the radius")


func _finish_one_flight(app) -> float:
	var elapsed: float = 0.0
	while app.apple_flight.active and app.screen == "playing" and elapsed < 1.5:
		app.advance(0.005)
		elapsed += 0.005
		if not app.apple_flight.active and app.screen == "playing":
			var visual_head: Vector2 = app.board_view.visual_positions()[0]
			_expect(app.apple_flight.position.distance_to(visual_head) <= 3.5001, "reward occurs at the currently rendered interpolated head, within visible contact tolerance")
	_expect(not app.apple_flight.active and app.screen == "playing", "a reserved apple reaches the moving head promptly without ending the run")
	return elapsed


func _actor(app, actor) -> void:
	app.enemy_director.enemy = actor
	app.enemy_director.actors.assign([actor])


func _thief(app, spot: Vector2i):
	var actor = Thief.new(51)
	actor.start(app.rules)
	actor.cell = spot
	actor.next_cell = spot
	actor.phase = "active"
	actor.phase_left = 100.0
	_actor(app, actor)
	return actor


func _shadow(app, food_spot: Vector2i):
	var actor = Shadow.new(52)
	actor.start(app.rules)
	actor.heading = Vector2i.RIGHT
	actor.segments.assign([food_spot + Vector2i.LEFT, food_spot + Vector2i.LEFT * 2, food_spot + Vector2i.LEFT * 3])
	actor.cell = actor.segments[0]
	actor.next_cell = food_spot
	actor.next_segments.assign([food_spot, actor.cell, actor.segments[1]])
	actor.phase = "active"
	actor.phase_left = 0.001
	_actor(app, actor)
	return actor


func test_production_registers_thirty_approved_products() -> void:
	var app = await _new_app()
	_expect(app.power_up_manager.registered_ids() == PackedStringArray(["apple_breeder", "apple_duplicator", "apple_magnet", "black_hole", "bomb_tail", "burrow", "chain_lightning", "cosmic_suction", "discount_hunter", "doppelganger", "fate_dice", "fire_tail", "frost_wave", "golden_harvest", "luck", "phoenix", "predator", "rewind", "shedding", "shield", "shield_drone", "shock_wave", "snake_king", "sprint", "static_field", "time_slow", "time_thief", "unstoppable", "wall_portal", "wormhole"]), "exactly thirty approved products enter the production registry")
	await _dispose(app)


func test_direct_normal_food_keeps_one_credit_and_segment() -> void:
	var app = await _new_app()
	_food(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4, "ordinary food still grows one segment and one score")
	_expect(app.round_manager.wallet.balance == 1 and app.round_manager.wallet.total_collected == 1 and app.round_manager.round_apples == 1, "ordinary food still credits the original wallet once")
	await _dispose(app)


func test_direct_golden_food_credits_five_but_counts_once() -> void:
	var app = await _new_app()
	_food(app, app.rules.snake.head + Vector2i.RIGHT, true)
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4, "golden food grows and counts as one physical apple")
	_expect(app.round_manager.wallet.balance == 5 and app.round_manager.wallet.total_collected == 1 and app.round_manager.round_apples == 1, "gold credits five currency in the existing wallet without inflating collection counters")
	var label = app.menus.find_child("AppleBalanceValue", true, false)
	_expect(label != null and label.text == "5", "the existing balance HUD refreshes immediately")
	await _dispose(app)


func test_golden_balance_reaches_the_existing_shop() -> void:
	var app = await _new_app()
	_food(app, app.rules.snake.head + Vector2i.RIGHT, true)
	app.advance(app.step_seconds())
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.001)
	app.advance(0.001)
	_expect(app.screen == "shop" and app.context().shop.balance == 5 and app.context().balance == 5, "the existing shop uses the five credited currency units without a parallel wallet")
	_expect(app.context().total_apples == 1 and app.context().round_apples == 1, "entering shop retains one actual collection in both counters")
	await _dispose(app)


func test_normal_flight_reserves_before_reward_and_grows_once() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 1)
	_start_flight(app)
	_expect(app.rules.food == Vector2i(-1, -1) and app.rules.score == 0 and app.round_manager.wallet.balance == 0, "in-flight food is unavailable but cannot reward at takeoff")
	_expect(app.rules.snake.cells.size() == 3, "takeoff cannot grow the snake")
	app.advance(0.02)
	_expect(app.apple_flight.active and app.rules.score == 0 and app.round_manager.wallet.balance == 0, "a short initial flight remains visible and unpaid")
	_finish_one_flight(app)
	_expect(app.rules.score == 1 and app.round_manager.wallet.balance == 1 and app.round_manager.wallet.total_collected == 1, "arrival awards exactly one normal food")
	# Growth occupies the vacated tail on the next valid grid step, without an
	# overlapping duplicate segment or a second collection event.
	_food(app, Vector2i(0, 0))
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells.size() == 4 and app.rules.score == 1 and app.round_manager.wallet.balance == 1, "the next valid step commits exactly one pending segment without duplicate credit")
	await _dispose(app)


func test_golden_flight_credits_five_exactly_once() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 1)
	_start_flight(app, true)
	_expect(app.round_manager.wallet.balance == 0, "golden takeoff gives no early reward")
	_finish_one_flight(app)
	_food(app, Vector2i(0, 0))
	for index in range(5): app.advance(0.01)
	_expect(app.rules.score == 1 and app.round_manager.wallet.balance == 5 and app.round_manager.wallet.total_collected == 1 and app.round_manager.round_apples == 1, "golden arrival gives exactly five currency and one collection, including repeated later frames")
	await _dispose(app)


func test_every_magnet_radius_is_a_grid_center_circle() -> void:
	var app = await _new_app()
	var checks: Array[Dictionary] = [
		{"level": 1, "offset": Vector2i(1, 0), "inside": true},
		{"level": 1, "offset": Vector2i(1, 1), "inside": false},
		{"level": 1, "offset": Vector2i(2, 0), "inside": false},
		{"level": 2, "offset": Vector2i(2, 0), "inside": true},
		{"level": 2, "offset": Vector2i(1, 1), "inside": true},
		{"level": 2, "offset": Vector2i(2, 1), "inside": false},
		{"level": 3, "offset": Vector2i(3, 0), "inside": true},
		{"level": 3, "offset": Vector2i(2, 2), "inside": true},
		{"level": 3, "offset": Vector2i(3, 1), "inside": false}]
	for check in checks:
		_pose(app)
		_level(app, "apple_magnet", int(check.level))
		_food(app, app.rules.snake.head + Vector2i(check.offset))
		app.advance(0.001)
		_expect(app.apple_flight.active == bool(check.inside), "level %d uses Euclidean radius at offset %s" % [check.level, check.offset])
		# A fresh round owns cancellation; no stale flight may leak into the next case.
		app.round_manager._begin_round(1)
		app._start_roguelike_round()
		app.enemy_director.clear()
	await _dispose(app)


func test_flight_tracks_moving_interpolated_head_and_turn_queue() -> void:
	var app = await _new_app()
	app.difficulty = "hard"
	# The shorter radius reaches the head sooner. Start just before a grid
	# boundary so two genuine turns still occur during the visible flight.
	app.elapsed = app.step_seconds() - 0.01
	_level(app, "apple_magnet", 3)
	_start_flight(app, false, Vector2i(0, -3))
	var start: Vector2 = app.apple_flight.position
	app._on_direction(Vector2i.UP)
	app._on_direction(Vector2i.LEFT)
	app.advance(0.01)
	_expect(app.rules.snake.direction == Vector2i.UP, "the existing first queued turn still executes")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.LEFT, "the second queued turn remains ordered during attraction")
	_expect(app.apple_flight.active and app.apple_flight.position != start and app.apple_flight.position.is_finite(), "the visible apple follows both turns rather than waiting on its original grid cell")
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 1, "turning flight reaches the current moving head exactly once")
	await _dispose(app)


func test_flight_finishes_at_both_original_snake_speeds() -> void:
	for difficulty in ["easy", "hard"]:
		var app = await _new_app()
		app.difficulty = difficulty
		_level(app, "apple_magnet", 3)
		_start_flight(app, false, Vector2i(0, -3))
		var time_used: float = _finish_one_flight(app)
		_expect(time_used >= 0.09 and time_used < 1.5 and app.round_manager.wallet.balance == 1, "flight remains visible but promptly catches the head at %s speed" % difficulty)
		await _dispose(app)


func test_pause_freezes_flight_position_age_and_wallet() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_start_flight(app, true, Vector2i(0, -3))
	var position: Vector2 = app.apple_flight.position
	var age: float = app.apple_flight.age
	var time_left: float = app.round_manager.remaining_seconds
	app._on_pause()
	app.advance(3.0)
	_expect(app.screen == "pause" and app.apple_flight.active and app.apple_flight.position == position and app.apple_flight.age == age, "pause freezes every flight state")
	_expect(app.round_manager.wallet.balance == 0 and app.round_manager.remaining_seconds == time_left, "pause cannot grant food or run down the round")
	app.activate("resume")
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 5, "resumed golden flight completes normally")
	await _dispose(app)


func test_timed_round_end_cancels_flight_before_shop() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_start_flight(app, true, Vector2i(0, -3))
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.005)
	app.advance(0.01)
	_expect(app.screen == "shop" and not app.apple_flight.active and not app.rules.food_in_flight, "round completion retires the unreached apple before shop")
	app.advance(3.0)
	_expect(app.round_manager.wallet.balance == 0 and app.context().shop.balance == 0, "the real shop cannot receive a late flight reward")
	await _dispose(app)


func test_enemy_death_cancels_unrewarded_flight() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_start_flight(app, true, Vector2i(0, -3))
	var mine = Mine.new(71)
	mine.cell = app.rules.snake.head
	mine.next_cell = mine.cell
	mine.phase = "active"
	mine.phase_left = 100.0
	_actor(app, mine)
	app.advance(0.01)
	_expect(app.screen == "dying" and not app.apple_flight.active and not app.rules.food_in_flight, "the existing death path cancels the reserved food")
	app.advance(2.0)
	_expect(app.round_manager.wallet.balance == 0 and app.rules.score == 0, "death animation cannot award an unreached apple")
	await _dispose(app)


func test_new_round_clears_flight_and_retains_owned_levels() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_level(app, "luck", 3)
	_start_flight(app, true, Vector2i(0, -3))
	app.round_manager._begin_round(2)
	app._start_roguelike_round()
	app.enemy_director.clear()
	_expect(not app.apple_flight.active and not app.rules.food_in_flight and app.rules.food != Vector2i(-1, -1), "fresh round begins with exactly one new loose apple")
	_expect(is_equal_approx(app.rules.golden_chance, 0.22), "retained owned levels configure the new round's first regular spawn")
	await _dispose(app)


func test_new_run_and_classic_remove_flight_and_bonuses() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_level(app, "luck", 3)
	_start_flight(app, true)
	app._start_roguelike_run()
	app.enemy_director.clear()
	_expect(not app.apple_flight.active and not app.rules.food_in_flight and app.power_up_manager.owned_snapshot().is_empty(), "new run removes prior flight and owned upgrades")
	_expect(app.rules.golden_chance == 0.0 and app.round_manager.wallet.balance == 0, "new run has no inherited chance or wallet")
	_level(app, "apple_magnet", 3)
	_level(app, "luck", 3)
	_start_flight(app, true)
	app._start_round()
	_expect(app.mode == "classic" and not app.apple_flight.active and not app.rules.food_in_flight and app.rules.golden_chance == 0.0, "classic resets every roguelike apple effect")
	_food(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.wallet.balance == 0, "classic keeps normal growth/score without a roguelike wallet")
	await _dispose(app)


func test_claimed_food_cannot_autospawn_or_be_claimed_again() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 1)
	_start_flight(app)
	for index in range(20):
		app._ensure_enemy_safe_food()
		app._relocate_enemy_food()
		_expect(app.rules.food == Vector2i(-1, -1) and app.rules.food_in_flight, "neither relocation entry point spawns a second apple while one is reserved")
	_expect(app.rules.claim_food().is_empty(), "a repeated claim cannot create a second collection token")
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 1 and app.rules.collect_claimed_food() == 0, "the consumed reservation cannot reward again")
	await _dispose(app)


func test_thief_can_still_steal_unclaimed_golden_food() -> void:
	var app = await _new_app()
	var food_spot := Vector2i(4, 4)
	_food(app, food_spot, true)
	_thief(app, food_spot)
	app.advance(0.01)
	_expect(app.rules.food != food_spot and not app.rules.food_golden, "thief consumes loose gold and replaces it through the ordinary zero-chance spawn")
	_expect(app.rules.score == 0 and app.round_manager.wallet.balance == 0 and app.round_manager.wallet.total_collected == 0, "enemy food theft cannot credit the player")
	await _dispose(app)


func test_shadow_can_still_steal_and_grow_from_unclaimed_food() -> void:
	var app = await _new_app()
	var food_spot := Vector2i(4, 4)
	_food(app, food_spot, true)
	var shadow = _shadow(app, food_spot)
	app.advance(0.01)
	_expect(shadow.segments.size() == 4 and app.rules.food != food_spot, "shadow still consumes one unclaimed food and grows once")
	_expect(app.rules.score == 0 and app.round_manager.wallet.balance == 0, "shadow cannot create player food credit")
	await _dispose(app)


func test_thief_cannot_take_player_reserved_food() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 1)
	var food_spot: Vector2i = app.rules.snake.head + Vector2i(0, -1)
	_food(app, food_spot, true)
	var thief = _thief(app, food_spot)
	app.advance(0.005)
	_expect(app.apple_flight.active and app.rules.food_in_flight and app.rules.food == Vector2i(-1, -1), "claim happens before same-tick competitor contact")
	_expect(thief._claimed_food == Vector2i(-1, -1) and app.rules.score == 0, "thief sees no claimable food during flight")
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 5 and app.rules.score == 1, "the sole reserved golden apple awards once to the player")
	await _dispose(app)


func test_shadow_cannot_grow_from_player_reserved_food() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 1)
	var food_spot: Vector2i = app.rules.snake.head + Vector2i(0, -1)
	_food(app, food_spot)
	var shadow = _shadow(app, food_spot)
	app.advance(0.005)
	_expect(app.apple_flight.active and app.rules.food_in_flight and shadow.segments.size() == 3, "reserved food cannot grow the shadow on the same movement boundary")
	# Keep this nonlethal competitor away from the subsequent player path.
	app.enemy_director.clear()
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 1 and app.rules.score == 1, "reservation survives competitor movement and credits once")
	await _dispose(app)


func test_fake_food_is_never_attracted_and_keeps_single_penalty() -> void:
	var app = await _new_app()
	_level(app, "apple_magnet", 3)
	_level(app, "luck", 3)
	var illusionist = Illusionist.new(73)
	illusionist.start(app.rules)
	illusionist.cell = Vector2i(2, 2)
	illusionist.next_cell = illusionist.cell
	illusionist.phase = "active"
	illusionist.phase_left = 100.0
	illusionist._create_left = 100.0
	illusionist.fake_apples.append({"cell": app.rules.snake.head + Vector2i.UP, "remaining": 5.0, "duration": 5.0})
	_actor(app, illusionist)
	app.advance(0.01)
	_expect(not app.apple_flight.active and illusionist.fake_apples.size() == 1, "nearby fake apples never start magnetic flight or golden replacement")
	for index in range(3): app.round_manager.wallet.collect_apple()
	illusionist.fake_apples[0].cell = app.rules.snake.head
	app._apply_enemy_pickups()
	app._apply_enemy_pickups()
	_expect(app.round_manager.wallet.balance == 2 and illusionist.fake_apples.is_empty(), "fake keeps its single one-apple debit")
	_expect(app.rules.score == 0 and app.rules.snake.cells.size() == 3 and app.round_manager.wallet.total_collected == 3, "fake neither grows nor counts or grants real food")
	await _dispose(app)


func test_corner_flight_stays_finite_and_inside_the_board() -> void:
	var app = await _new_app()
	_pose(app, Vector2i(2, 1))
	_level(app, "apple_magnet", 2)
	_food(app, Vector2i(1, 0), true)
	app.advance(0.005)
	var time_used: float = 0.0
	while app.apple_flight.active and time_used < 1.5:
		_expect(app.apple_flight.position.is_finite() and Layout.BOARD_RECT.has_point(app.apple_flight.position), "corner attraction remains a finite visible position inside the board")
		app.advance(0.005)
		time_used += 0.005
	_expect(not app.apple_flight.active and app.round_manager.wallet.balance == 5, "corner food reaches the head normally")
	await _dispose(app)


func test_portal_turn_keeps_flight_continuous_and_rewards_once() -> void:
	var app = await _new_app()
	_pose(app, Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2))
	_level(app, "apple_magnet", 3)
	_level(app, "wall_portal", 4)
	app.elapsed = app.step_seconds() - 0.02
	_start_flight(app, true, Vector2i(0, -3))
	app.advance(0.02)
	_expect(app.rules.snake.head.x == 0 and app.screen == "playing" and app.apple_flight.active, "the original portal still wraps the head while an apple is visibly in flight")
	var previous: Vector2 = app.apple_flight.position
	for index in range(20):
		if not app.apple_flight.active: break
		app.advance(0.005)
		if app.apple_flight.active:
			_expect(app.apple_flight.position.is_finite() and app.apple_flight.position.distance_to(previous) < Layout.CELL_SIZE * 3.0, "a sudden portal target change cannot teleport the apple across the board")
		previous = app.apple_flight.position
	_finish_one_flight(app)
	_expect(app.round_manager.wallet.balance == 5 and app.rules.score == 1, "portal pursuit finishes with one golden reward")
	await _dispose(app)


func test_all_six_worlds_keep_golden_and_magnet_gameplay() -> void:
	var app = await _new_app()
	for index in range(Catalog.BACKGROUND_IDS.size()):
		app.round_manager._begin_round(1)
		app._start_roguelike_round()
		app.enemy_director.clear()
		_pose(app)
		app.background_id = Catalog.BACKGROUND_IDS[index]
		app.skin_id = Catalog.THEMED_SKIN_IDS[index]
		app.board_view.set_appearance(app.skin_id, app.background_id)
		_level(app, "apple_magnet", 1)
		_start_flight(app, true)
		_finish_one_flight(app)
		_expect(app.round_manager.wallet.balance == 5 and app.rules.score == 1 and app.board_view.background_id == app.background_id, "gold and attraction share the same rules in world %s" % app.background_id)
	await _dispose(app)
