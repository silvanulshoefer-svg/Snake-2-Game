extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real controller integration with isolated temporary SQLite/config files.
## Key events are synthetic; this suite does not claim human balancing review.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const IDS := {12: "electric_beetle", 13: "projectile_hunter", 14: "rammer", 15: "shadow_snake", 16: "illusionist"}

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var cases: Array[String] = [
		"test_late_round_test_starts_keep_fresh_snake_wallet_and_deadline",
		"test_pause_freezes_each_late_actor_and_all_its_effect_timers",
		"test_late_round_completion_cleans_every_effect_and_next_round",
		"test_each_late_enemy_uses_the_existing_death_and_game_over_path",
		"test_fake_apple_debits_one_preserving_score_length_and_fifo",
		"test_fake_apple_preserves_every_original_length",
		"test_body_only_fake_contact_and_expired_fakes_never_debit",
		"test_fake_contact_at_head_is_resolved_before_a_later_move",
		"test_real_apple_still_grows_and_credits_once_in_every_late_round",
		"test_shadow_apple_is_replaced_without_player_credit_or_double_theft",
		"test_projectile_contact_with_player_body_uses_shared_death_path",
		"test_rammer_charge_body_contact_uses_shared_death_path",
		"test_restart_main_and_classic_cannot_retain_late_effects",
		"test_all_late_world_variants_preserve_exact_grid_mechanics",
		"test_tail_shrink_is_bounded_and_preserves_core_queue_and_score",
	]
	for case_name in cases:
		_case_name = case_name
		var before: int = _failures.size()
		await call(case_name)
		if _failures.size() == before:
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Late enemy app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/late_enemy_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app():
	var app = MainScene.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.display_preferences_path = _path("display.cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	_expect(app.database_error.is_empty(), "A dedicated temporary SQLite database must open.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _start(app, number: int) -> void:
	RoundFixture.start(app, number)
	app.rules.food = Vector2i(21, 17)


func _safe_fixture(app) -> void:
	var actor = app.enemy_director.enemy
	actor.cell = Vector2i(2, 2)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	if actor.enemy_id == "shadow_snake":
		actor.segments.assign([Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3), Vector2i(3, 3), Vector2i(2, 3)])
		actor.cell = actor.segments[0]
	actor._activate(app.rules)
	actor.next_cell = actor.cell
	actor.phase_left = 100.0
	app._present_enemies()


func _snake_length(app, size: int) -> void:
	app.rules.snake.cells.clear()
	for index in range(size):
		app.rules.snake.cells.append(Vector2i(14 - index, 10))
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.clear_turns()
	app.board_view.reset_visuals(app.rules)


func _fake(app, spot: Vector2i, lifetime: float = 1.0) -> void:
	app.enemy_director.enemy.fake_apples.append({"cell": spot, "remaining": lifetime, "duration": lifetime})


func _complete(app) -> void:
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.elapsed = 0.0
	app.advance(0.002)


func _empty(app, detail: String) -> void:
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.snapshot().effect_cells.is_empty() and app.enemy_director.reserved_cells().is_empty() and app.enemy_view.geometry_snapshot().is_empty(), detail)


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func test_late_round_test_starts_keep_fresh_snake_wallet_and_deadline() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_expect(app.screen == "playing" and app.mode == "roguelike" and app.round_manager.round_number == number, "The existing removable test helper must start the requested late round.")
		_expect(app.enemy_director.snapshot().enemy_id == IDS[number] and app.enemy_director.actors.size() == 1, "The controller creates exactly the configured late actor.")
		_expect(app.rules.snake.cells.size() == 3 and app.rules.score == 0 and app.round_manager.wallet.balance == 0 and app.round_manager.round_apples == 0, "Skipped rounds grant no apples, length or wallet rewards.")
		_expect(app.round_manager.remaining_seconds == 40.0, "New regular rounds retain the forty-second central deadline.")
		_safe_fixture(app)
		app.advance(0.01)
		_expect(is_equal_approx(app.round_manager.remaining_seconds, 39.99), "Late enemies cannot alter real survival time.")
		await _dispose(app)


func test_pause_freezes_each_late_actor_and_all_its_effect_timers() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		if number == 13:
			app.enemy_director.enemy.projectiles.append({"cell": Vector2i(4, 6), "direction": Vector2i.RIGHT, "remaining": 0.03})
		elif number == 16:
			_fake(app, Vector2i(6, 6), 0.3)
		app._on_pause()
		var before: Dictionary = app.enemy_director.snapshot()
		var remaining: float = app.round_manager.remaining_seconds
		var cells: Array = app.rules.snake.cells.duplicate()
		app.advance(15.0)
		_expect(app.enemy_director.snapshot() == before and app.round_manager.remaining_seconds == remaining and app.rules.snake.cells == cells, "Pause freezes body movement, attacks, projectiles, fake apples, Snake and round clock.")
		app.activate("resume")
		app.advance(0.01)
		_expect(app.enemy_director.snapshot() != before and is_equal_approx(app.round_manager.remaining_seconds, remaining - 0.01), "Resume advances each actor from its retained state.")
		await _dispose(app)


func test_late_round_completion_cleans_every_effect_and_next_round() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		if number == 13:
			app.enemy_director.enemy.projectiles.append({"cell": Vector2i(6, 6), "direction": Vector2i.DOWN, "remaining": 1.0})
		elif number == 16:
			_fake(app, Vector2i(6, 6))
		_complete(app)
		_expect(app.screen == "shop", "The ordinary round deadline still completes each late round.")
		_empty(app, "Round completion clears every late body, shot, corridor and fake apple.")
		await _next_round(app)
		_expect(app.round_manager.round_number == number + 1 and app.rules.snake.cells.size() == 3, "Normal progression starts the next round with a fresh Snake.")
		_expect(app.enemy_director.snapshot().enemy_id == Balance.enemy_id_for_round(number + 1), "The next round cannot inherit an old late actor or effect.")
		await _dispose(app)


func test_each_late_enemy_uses_the_existing_death_and_game_over_path() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		var spot: Vector2i = app.enemy_director.enemy.snapshot().body_cells.back()
		app.rules.snake.cells[1] = spot
		app.advance(0.001)
		_expect(app.screen == "dying" and app.board_view.is_dying() and app.rules.phase == Rules.Phase.GAME_OVER and app.round_manager.state == Manager.State.GAME_OVER, "Every late actor cell must use the shared existing body-contact death path.")
		_empty(app, "Death cleanup removes every late enemy and effect.")
		await _tree.create_timer(0.08).timeout
		await _settle()
		_expect(app.screen == "game_over", "The retained death animation must complete into the existing Game Over screen.")
		await _dispose(app)


func test_fake_apple_debits_one_preserving_score_length_and_fifo() -> void:
	var app = await _new_app()
	_start(app, 16)
	_safe_fixture(app)
	_snake_length(app, 8)
	app.rules.score = 5
	app.round_manager.round_apples = 2
	app.round_manager.wallet.balance = 2
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	var destination: Vector2i = app.rules.snake.head + Vector2i.UP
	_fake(app, destination)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == destination and app.rules.snake.cells.size() == 8 and app.rules.snake.direction == Vector2i.UP, "Head pickup keeps all eight segments after the normal turn and grid step.")
	_expect(app.rules.queued_turns() == [Vector2i.LEFT], "A wallet penalty preserves remaining native FIFO turns in their original order.")
	_expect(app.rules.score == 5 and app.round_manager.round_apples == 2 and app.round_manager.wallet.balance == 1, "A fake debits one available apple without changing score or round apple counter.")
	_expect(app.enemy_director.enemy.fake_apples.is_empty() and app.board_view.visual_positions().size() == 8, "The consumed fake disappears while the visual Snake retains its full body.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.LEFT and app.rules.snake.cells.size() == 8 and app.round_manager.wallet.balance == 1, "The following queued turn executes once without a repeated fake penalty.")
	await _dispose(app)


func test_fake_apple_preserves_every_original_length() -> void:
	for length in [3, 4, 5, 6, 9]:
		var app = await _new_app()
		_start(app, 16)
		_safe_fixture(app)
		_snake_length(app, length)
		_fake(app, app.rules.snake.head + Vector2i.RIGHT)
		app.advance(app.step_seconds())
		_expect(app.rules.snake.cells.size() == length and app.screen == "playing" and app.round_manager.wallet.balance == 0, "A fake at zero balance leaves every original Snake length intact and cannot create debt.")
		await _dispose(app)


func test_body_only_fake_contact_and_expired_fakes_never_debit() -> void:
	var app = await _new_app()
	_start(app, 16)
	_safe_fixture(app)
	_snake_length(app, 8)
	app.round_manager.wallet.balance = 3
	_fake(app, app.rules.snake.cells[3])
	app.advance(0.01)
	_expect(app.rules.snake.cells.size() == 8 and app.enemy_director.enemy.fake_apples.size() == 1 and app.round_manager.wallet.balance == 3, "Only head contact consumes a fake; middle-body overlap cannot debit the wallet.")
	app.enemy_director.enemy.fake_apples.clear()
	_fake(app, app.rules.snake.head + Vector2i.RIGHT, 0.02)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells.size() == 8 and app.enemy_director.enemy.fake_apples.is_empty() and app.round_manager.wallet.balance == 3, "A fake that expires before the incoming movement tick cannot debit the wallet or change length.")
	await _dispose(app)


func test_fake_contact_at_head_is_resolved_before_a_later_move() -> void:
	var app = await _new_app()
	_start(app, 16)
	_safe_fixture(app)
	_snake_length(app, 8)
	app.round_manager.wallet.balance = 3
	_fake(app, app.rules.snake.head)
	var head: Vector2i = app.rules.snake.head
	app.advance(0.001)
	_expect(app.rules.snake.head == head and app.rules.snake.cells.size() == 8 and app.enemy_director.enemy.fake_apples.is_empty() and app.round_manager.wallet.balance == 2, "An already contacting fake debits once before the next grid movement without changing length.")
	await _dispose(app)


func test_real_apple_still_grows_and_credits_once_in_every_late_round() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		app.rules.food = app.rules.snake.head + Vector2i.RIGHT
		app.advance(app.step_seconds())
		_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 1, "A genuine apple still grows the player and credits exactly once in each late round.")
		app.advance(0.001)
		_expect(app.round_manager.wallet.balance == 1 and not app.enemy_director.reserved_cells().has(app.rules.food), "Replacement food avoids all late actor and effect reservations without duplicate credit.")
		await _dispose(app)


func test_shadow_apple_is_replaced_without_player_credit_or_double_theft() -> void:
	var app = await _new_app()
	_start(app, 15)
	var actor = app.enemy_director.enemy
	actor.segments.assign([Vector2i(6, 4), Vector2i(5, 4), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4)])
	actor.cell = actor.segments[0]
	actor.heading = Vector2i.RIGHT
	actor.set_player_step_seconds(app.step_seconds())
	app.rules.food = Vector2i(7, 4)
	actor._activate(app.rules)
	# Replacement food uses the real shared RNG. Seed this theft-only fixture
	# so the new apple cannot coincidentally appear in the player's same-step
	# destination and legitimately award a separate normal pickup.
	app.rules._random.seed = 0
	# Respect Main's hitch cap: advance real controller-sized slices until the
	# newly slower enemy deadline, rather than assuming one player step suffices.
	var wait_left: float = actor._step_seconds + 0.005
	while wait_left > 0.0 and actor.segments[0] != Vector2i(7, 4):
		var slice: float = minf(0.005, wait_left)
		app.advance(slice)
		wait_left -= slice
	_expect(actor.segments.size() == 6 and actor.segments[0] == Vector2i(7, 4), "The real controller must let the enemy Snake eat and grow one segment.")
	_expect(app.rules.food != Vector2i(7, 4) and not actor.segments.has(app.rules.food), "The stolen apple is replaced on a free cell outside the enemy's complete body.")
	_expect(app.rules.score == 0 and app.rules.snake.cells.size() == 3 and app.round_manager.round_apples == 0 and app.round_manager.wallet.balance == 0, "Enemy apples cannot award player score, growth, apple count or wallet balance.")
	app.advance(0.001)
	_expect(actor.segments.size() == 6 and app.round_manager.wallet.balance == 0, "A later controller slice cannot repeat the same theft or credit.")
	await _dispose(app)


func test_projectile_contact_with_player_body_uses_shared_death_path() -> void:
	var app = await _new_app()
	_start(app, 13)
	_safe_fixture(app)
	var target: Vector2i = app.rules.snake.cells[1]
	app.enemy_director.enemy.projectiles.append({"cell": target - Vector2i.UP, "direction": Vector2i.UP, "remaining": 0.01})
	app.advance(0.01)
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER, "An independent projectile hitting a middle segment enters the common death path.")
	_empty(app, "Projectile death removes its owner and every other projectile.")
	await _dispose(app)


func test_rammer_charge_body_contact_uses_shared_death_path() -> void:
	var app = await _new_app()
	_start(app, 14)
	_safe_fixture(app)
	var actor = app.enemy_director.enemy
	actor.cell = Vector2i(6, 9)
	actor.heading = Vector2i.RIGHT
	actor.phase = "charging"
	actor.phase_left = 0.01
	actor.charge_direction = Vector2i.RIGHT
	actor.charge_steps_left = 5
	app.rules.snake.cells[1] = Vector2i(9, 10)
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER, "The rammer's incoming non-anchor corner must kill on player body contact.")
	_empty(app, "Rammer death removes the whole charge corridor.")
	await _dispose(app)


func test_restart_main_and_classic_cannot_retain_late_effects() -> void:
	var app = await _new_app()
	_start(app, 16)
	_safe_fixture(app)
	_fake(app, Vector2i(6, 6))
	app._on_pause()
	app.activate("restart")
	_expect(app.round_manager.round_number == 1 and app.enemy_director.snapshot().enemy_id == "mine" and app.enemy_director.snapshot().effect_cells.is_empty(), "Restart begins a fresh first round with no previous fake apples.")
	app._on_pause()
	app.activate("main")
	_empty(app, "The main menu clears every old body and effect.")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_empty(app, "Classic mode must never instantiate a late actor or effect.")
	await _key(app, KEY_UP)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP and app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.wallet.balance == 0 and app.round_manager.state == Manager.State.IDLE, "Classic input, eating, growth and isolated wallet remain unchanged after a late round.")
	await _dispose(app)


func test_all_late_world_variants_preserve_exact_grid_mechanics() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		var before: Dictionary = app.enemy_director.snapshot()
		for world in Catalog.BACKGROUND_IDS:
			app.background_id = world
			app._present_enemies()
			_expect(app.enemy_director.snapshot() == before, "World design changes cannot alter body, projectile, fake-apple or phase state.")
			_expect(not app.enemy_view.geometry_snapshot().is_empty(), "Each actor is rendered on all six worlds.")
			for spot: Vector2i in before.body_cells:
				var probe: Array[Vector2i] = [spot]
				_expect(app.enemy_director.hits_snake(probe), "Every world's design preserves exact occupied-cell lethality.")
		await _dispose(app)


func test_tail_shrink_is_bounded_and_preserves_core_queue_and_score() -> void:
	var rules = Rules.new(24, 20, 91)
	rules.start_round()
	rules.snake.cells.assign([Vector2i(14, 10), Vector2i(13, 10), Vector2i(12, 10), Vector2i(11, 10), Vector2i(10, 10), Vector2i(9, 10)])
	rules.score = 9
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.LEFT)
	var head: Vector2i = rules.snake.head
	_expect(rules.shrink_tail(0) == 0 and rules.shrink_tail(-3) == 0 and rules.snake.cells.size() == 6, "Zero and negative shrink requests do nothing.")
	_expect(rules.shrink_tail(100) == 3 and rules.snake.cells.size() == 3 and rules.snake.head == head, "Oversized shrink requests remove only available tail cells down to original minimum.")
	_expect(rules.score == 9 and rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT] and rules.snake.direction == Vector2i.RIGHT, "Tail shrinking preserves score, position, direction and buffered FIFO turns.")
	_expect(rules.shrink_tail(3) == 0, "Repeated penalties cannot shorten the original three-cell body.")


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
