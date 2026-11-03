extends RefCounted
## Real controller/scene integration with temporary SQLite and preferences.
## Native viewport key events are synthetic, not a human balancing review.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var cases: Array[String] = [
		"test_frost_entry_preserves_every_difficulty_movement_interval",
		"test_frost_expires_to_normal_during_real_controller_time",
		"test_frost_never_refreshes_while_staying_or_crossing_adjacent_fields",
		"test_frost_can_apply_again_after_expiry_and_a_new_entry",
		"test_frost_expiration_inside_frame_preserves_step_progress",
		"test_frost_hitch_does_not_bank_second_due_step",
		"test_web_clears_pending_turns_and_ignores_native_input",
		"test_web_expiry_restores_turns_without_replaying_blocked_keys",
		"test_short_web_expiry_inside_frame_preserves_later_turns",
		"test_web_always_stops_on_active_head_contact_including_near_danger",
		"test_body_only_and_warning_contacts_apply_no_status",
		"test_pause_freezes_all_new_actor_effect_status_and_round_timers",
		"test_round_completion_and_next_round_remove_every_status",
		"test_death_clears_status_and_keeps_classic_scores_unchanged",
		"test_restart_and_main_clear_old_fields_status_and_wallet",
		"test_new_round_apple_still_grows_and_credits_exactly_once",
		"test_new_actor_deaths_use_existing_death_path",
		"test_classic_after_status_round_keeps_original_speed_input_and_scores",
		"test_every_background_keeps_new_actor_mechanics_and_collisions",
		"test_frost_delays_native_fifo_without_losing_or_repeating_turns",
		"test_frost_delays_turns_already_buffered_before_entry",
		"test_connected_webs_allow_escape_during_immunity_without_replaying_input",
		"test_web_stop_consumes_real_time_without_moving_or_banking_steps",
		"test_spider_moves_during_stop_and_kills_any_frozen_body_segment",
		"test_spider_stop_pause_and_immunity_preserve_every_clock",
		"test_stopped_snake_keeps_still_visual_interpolation",
		"test_web_stop_round_deadline_wins_and_cleans_immunity",
		"test_web_stop_does_not_freeze_unrelated_actor_clocks",
		"test_both_reinforcement_rounds_use_active_real_time_and_clear_all",
		"test_long_frame_spawns_reinforcement_at_twenty_real_seconds",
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
		_failures.append("Advanced enemy app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/advanced_enemy_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app():
	var app = MainScene.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	await _settle()
	_expect(app.database_error.is_empty(), "A dedicated temporary SQLite fixture must open.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _start(app, target_round: int) -> void:
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	for number in range(1, target_round):
		_complete(app)
		await _next_round(app)
	app.rules.food = Vector2i.ZERO


func _complete(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.elapsed = 0.0
	app.advance(0.002)
	if app.screen == "boss_finish":
		app.advance(preload("res://scripts/enemies/boss_balance.gd").FINISH_SECONDS)


func _stationary_fixture(app) -> void:
	app.enemy_director.enemy.cell = Vector2i(2, 2)
	app.enemy_director.enemy.next_cell = Vector2i(2, 2)
	app.enemy_director.enemy.phase = "active"
	app.enemy_director.enemy.phase_left = 30.0
	app.enemy_director.enemy.effects.clear()


func _field(app, cell: Vector2i, kind: String, phase: String = "active", remaining: float = 5.0) -> void:
	app.enemy_director.enemy.effects.append({"cell": cell, "kind": kind, "phase": phase,
		"remaining": remaining, "duration": 5.0})


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _expect_status_clear(app, detail: String) -> void:
	_expect(app.frost_remaining == 0.0 and app.web_remaining == 0.0 and app.control_effects.web_immunity_remaining == 0.0, detail)
	_expect(is_equal_approx(app.step_seconds(), float(app.STEP_SECONDS[app.difficulty])), "A cleared status must restore the base interval.")


func test_frost_entry_preserves_every_difficulty_movement_interval() -> void:
	for difficulty in ["easy", "normal", "hard"]:
		var app = await _new_app()
		app.difficulty = difficulty
		await _start(app, 6)
		_stationary_fixture(app)
		var base: float = app.step_seconds()
		var target: Vector2i = app.rules.snake.head + Vector2i.RIGHT
		_field(app, target, "frost")
		app.advance(base)
		_expect(app.rules.snake.head == target and app.frost_remaining > 0.0, "A real head step into frost must trigger its status.")
		_expect(is_equal_approx(app.step_seconds(), base), "Frost must preserve normal movement speed for %s." % difficulty)
		_expect(app.rules.score == 0 and app.round_manager.wallet.balance == 0, "A frost tile must not count as an apple.")
		await _dispose(app)


func test_frost_expires_to_normal_during_real_controller_time() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	app.rules.snake.cells.assign([Vector2i(2, 10), Vector2i(1, 10), Vector2i(0, 10)])
	var base: float = app.step_seconds()
	_field(app, app.rules.snake.head, "frost")
	app._apply_enemy_status()
	var duration: float = app.frost_remaining
	for frame in range(ceili((duration + 0.03) / 0.01)):
		app.advance(0.01)
	_expect(app.screen == "playing" and app.frost_remaining == 0.0, "Status must expire while the actual Snake continues along a clear route.")
	_expect(is_equal_approx(app.step_seconds(), base), "Frost expiry must restore the exact difficulty interval.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 40.0 - ceili((duration + 0.03) / 0.01) * 0.01), "The independent round timer must consume the same elapsed real seconds.")
	await _dispose(app)


func test_frost_never_refreshes_while_staying_or_crossing_adjacent_fields() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "frost")
	_field(app, app.rules.snake.head + Vector2i.RIGHT, "frost")
	app._apply_enemy_status()
	var initial: float = app.frost_remaining
	app.advance(app.step_seconds())
	_expect(app.frost_remaining < initial, "Crossing directly from one frost tile to the next must not reset its timer.")
	app._advance_enemy_status(initial)
	app._apply_enemy_status()
	_expect(app.frost_remaining == 0.0, "Remaining continuously inside frost cannot reactivate an expired status indefinitely.")
	await _dispose(app)


func test_frost_can_apply_again_after_expiry_and_a_new_entry() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	var cell: Vector2i = app.rules.snake.head
	_field(app, cell, "frost")
	app._apply_enemy_status()
	app._advance_enemy_status(Balance.FROST_STATUS_SECONDS)
	app.enemy_director.enemy.effects.clear()
	app._apply_enemy_status()
	_field(app, cell, "frost")
	app._apply_enemy_status()
	_expect(is_equal_approx(app.frost_remaining, Balance.FROST_STATUS_SECONDS), "An expired status can activate again on a separate, later entry.")
	await _dispose(app)


func test_frost_expiration_inside_frame_preserves_step_progress() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	var base: float = app.step_seconds()
	app.frost_remaining = 0.01
	var fast: float = app.step_seconds()
	app.elapsed = fast * 0.5
	var head: Vector2i = app.rules.snake.head
	app.advance(0.015)
	var expected: float = (fast * 0.5 + 0.01) * base / fast + 0.005
	_expect(app.frost_remaining == 0.0 and app.rules.snake.head == head, "Frost expiry before the next step cannot produce an extra movement.")
	_expect(is_equal_approx(app.elapsed, expected) and is_equal_approx(app.step_seconds(), base), "Changing interval mid-frame must preserve proportional progress and consume the rest at normal speed.")
	app.advance(base - expected)
	_expect(app.rules.snake.head == head + Vector2i.RIGHT, "The next cell must occur exactly at the restored normal interval.")
	await _dispose(app)


func test_frost_hitch_does_not_bank_second_due_step() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	var head: Vector2i = app.rules.snake.head
	_field(app, head + Vector2i.RIGHT, "frost")
	app.elapsed = app.step_seconds() - 0.001
	app.advance(10.0)
	_expect(app.rules.snake.head == head + Vector2i.RIGHT and app.frost_remaining > 0.0, "A stalled frame entering frost must execute only its single permitted movement.")
	_expect(app.elapsed >= 0.0 and app.elapsed < app.step_seconds(), "Frost input delay cannot leave a suppressed movement banked after a hitch.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 30.0), "The independent round clock must still consume all ten stalled seconds.")
	var after_hitch: Vector2i = app.rules.snake.head
	var genuine_remainder: float = app.step_seconds() - app.elapsed
	app.advance(genuine_remainder - 0.0001)
	_expect(app.rules.snake.head == after_hitch, "A frame before the genuine remaining normal interval cannot replay a suppressed step.")
	app.advance(0.0001)
	_expect(app.rules.snake.head == after_hitch + Vector2i.RIGHT, "The next movement must occur exactly after the genuine remainder of the normal interval.")
	await _dispose(app)


func test_web_clears_pending_turns_and_ignores_native_input() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	_expect(app.rules.queued_turns().size() == 2, "Fixture must contain two genuine queued keyboard turns before the web.")
	_field(app, app.rules.snake.head, "web")
	app._apply_enemy_status()
	_expect(app.web_remaining > 0.0 and app.rules.queued_turns().is_empty(), "Web entry must clear already buffered turns.")
	await _key(app, KEY_W)
	await _key(app, KEY_DOWN)
	_expect(app.rules.queued_turns().is_empty(), "Neither WASD nor arrow keys may buffer a turn during the stop.")
	var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells == before and app.rules.snake.direction == Vector2i.RIGHT, "Every segment and the current direction must stay still throughout the web stop.")
	await _dispose(app)


func test_web_expiry_restores_turns_without_replaying_blocked_keys() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "web")
	app._apply_enemy_status()
	await _key(app, KEY_UP)
	for frame in range(ceili((Balance.WEB_STOP_SECONDS + 0.02) / 0.01)):
		app.advance(0.01)
	_expect(app.web_remaining == 0.0 and app.rules.queued_turns().is_empty() and app.rules.snake.direction == Vector2i.RIGHT, "Stop expiry cannot replay keys pressed during the restriction.")
	await _key(app, KEY_W)
	_expect(app.rules.queued_turns() == [Vector2i.UP], "Fresh input must be accepted immediately after expiry.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP, "The first fresh post-web turn must execute normally.")
	await _dispose(app)


func test_short_web_expiry_inside_frame_preserves_later_turns() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	app.web_remaining = 0.01
	app.elapsed = app.step_seconds() - 0.02
	var head: Vector2i = app.rules.snake.head
	app.advance(0.015)
	_expect(app.web_remaining == 0.0 and app.rules.snake.head == head, "A frame crossing stop expiry must resume only its later movement time.")
	await _key(app, KEY_UP)
	app.advance(0.016)
	_expect(app.rules.snake.direction == Vector2i.UP and app.rules.snake.head == head + Vector2i.UP, "A key after mid-frame expiry must affect the next actual grid step.")
	await _dispose(app)


func test_web_always_stops_on_active_head_contact_including_near_danger() -> void:
	for obstruction in ["wall", "body", "warning"]:
		var app = await _new_app()
		await _start(app, 9)
		_stationary_fixture(app)
		if obstruction == "wall":
			app.rules.snake.cells.assign([Vector2i(22, 10), Vector2i(21, 10), Vector2i(20, 10)])
		elif obstruction == "body":
			app.rules.snake.cells.assign([Vector2i(12, 10), Vector2i(11, 10), Vector2i(11, 11), Vector2i(12, 11), Vector2i(13, 11), Vector2i(13, 10), Vector2i(14, 10)])
		else:
			_field(app, app.rules.snake.head + Vector2i.RIGHT, "poison", "warning")
		_field(app, app.rules.snake.head, "web")
		app._apply_enemy_status()
		_expect(is_equal_approx(app.web_remaining, Balance.WEB_STOP_SECONDS), "Every active web entry must trigger reliably, including near %s danger." % obstruction)
		await _dispose(app)


func test_body_only_and_warning_contacts_apply_no_status() -> void:
	for number in [6, 9]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		var kind: String = "frost" if number == 6 else "web"
		_field(app, app.rules.snake.cells[1], kind)
		_field(app, app.rules.snake.head, kind, "warning")
		app._apply_enemy_status()
		_expect_status_clear(app, "A field under the body or a head warning cannot apply a status.")
		await _dispose(app)


func test_pause_freezes_all_new_actor_effect_status_and_round_timers() -> void:
	for number in [6, 7, 8, 9, 11]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		if number == 7:
			app.enemy_director.enemy.phase = "attack_active"
			app.enemy_director.enemy.attack_cells.assign([Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)])
		elif number == 8:
			app.enemy_director.enemy.phase = "teleport_warning"
			app.enemy_director.enemy.teleport_target = Vector2i(4, 4)
		_field(app, Vector2i(3, 3), "poison", "warning")
		app.frost_remaining = 0.7
		app.web_remaining = 0.1
		app._present_enemies()
		app._on_pause()
		var actor: Dictionary = app.enemy_director.snapshot()
		var remaining: float = app.round_manager.remaining_seconds
		var geometry: Array = app.enemy_view.geometry_snapshot()
		app.advance(50.0)
		await _settle()
		_expect(app.enemy_director.snapshot() == actor and app.round_manager.remaining_seconds == remaining, "Paused new actors, effect warnings and round clock cannot advance.")
		_expect(app.frost_remaining == 0.7 and app.web_remaining == 0.1, "Both status timers must freeze during pause.")
		_expect(app.enemy_view.geometry_snapshot() == geometry, "Paused phase animation geometry must remain unchanged.")
		app.activate("resume")
		app.advance(0.01)
		_expect(app.frost_remaining < 0.7 and app.web_remaining < 0.1, "Resuming must continue the same remaining statuses.")
		await _dispose(app)


func test_round_completion_and_next_round_remove_every_status() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "web")
	app._apply_enemy_status()
	app.frost_remaining = 0.8
	_complete(app)
	_expect(app.screen == "shop", "The actual deadline must open intermission.")
	_expect_status_clear(app, "Round completion must clear all status durations.")
	_expect(app.enemy_director.snapshot().effect_cells.is_empty() and app.enemy_view.geometry_snapshot().is_empty(), "Intermission must remove old trails and their render state.")
	await _next_round(app)
	_expect(app.round_manager.round_number == 10 and app.screen == "boss_intro"
		and app.enemy_director.snapshot().enemy_id == "machine_worm" and app.enemy_director.snapshot().danger_cells.is_empty(),
		"The next round begins the first boss's nonlethal intro without old spider effects.")
	_expect_status_clear(app, "The boss intro cannot inherit speed or input restrictions.")
	await _dispose(app)


func test_death_clears_status_and_keeps_classic_scores_unchanged() -> void:
	var app = await _new_app()
	_expect(app.store.save_score("Advanced fixture", 27), "The temporary classic highscore fixture must save.")
	var before: Array[Dictionary] = app.store.top_scores()
	await _start(app, 6)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "frost")
	app._apply_enemy_status()
	app.enemy_director.enemy.cell = app.rules.snake.head
	app.advance(0.01)
	_expect(app.screen == "dying" and app.board_view.is_dying(), "New enemy contact must use the established death animation.")
	_expect_status_clear(app, "Game Over must immediately release speed and input statuses.")
	_expect(app.enemy_director.snapshot().effect_cells.is_empty(), "Death must remove old cloud and trail sources.")
	await _tree.create_timer(0.15).timeout
	await _settle()
	app.activate("save")
	app._save_score()
	_expect(app.store.top_scores() == before and not app.saved, "A roguelike death and stale Save action cannot modify classic highscores.")
	await _dispose(app)


func test_restart_and_main_clear_old_fields_status_and_wallet() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	app.round_manager.collect_apple()
	_field(app, app.rules.snake.head, "web")
	app._apply_enemy_status()
	app.frost_remaining = 0.7
	app._on_pause()
	app.activate("restart")
	if app._new_run_confirmation_pending: app.activate("confirm_new_run")
	_expect(app.round_manager.round_number == 1 and app.round_manager.wallet.balance == 0, "Restart must begin round one with a fresh run wallet.")
	_expect_status_clear(app, "Restart must clear both previous status timers.")
	_expect(app.enemy_director.snapshot().enemy_id == "mine" and app.enemy_director.snapshot().get("effect_cells", []).is_empty(), "Restart cannot carry the spider's fields into the original mine round.")
	app.control_effects.web_immunity_remaining = 0.3
	app._on_pause()
	app.activate("main")
	_expect_status_clear(app, "Main menu must be clear of statuses.")
	_expect(app.enemy_director.snapshot().enemy_id.is_empty(), "Main menu must release the old actor.")
	await _dispose(app)


func test_new_round_apple_still_grows_and_credits_exactly_once() -> void:
	for number in [6, 7, 8, 9, 11]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		app.rules.food = app.rules.snake.head + Vector2i.RIGHT
		app.advance(app.step_seconds())
		_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 1, "A real apple in new round %d must grow and credit exactly once." % number)
		app.advance(0.01)
		_expect(app.round_manager.wallet.balance == 1, "A later frame cannot recount the same apple.")
		_expect(not app.enemy_director.reserved_cells().has(app.rules.food) and not app.rules.snake.cells.has(app.rules.food), "Replacement food must avoid both the actor's hazards and the full Snake body.")
		await _dispose(app)


func test_new_actor_deaths_use_existing_death_path() -> void:
	for number in [6, 8, 9]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		app.enemy_director.enemy.cell = app.rules.snake.head + Vector2i.RIGHT
		app.advance(app.step_seconds())
		_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER and app.rules.phase == Rules.Phase.GAME_OVER, "Round %d direct actor collision must enter the common terminal state." % number)
		_expect_status_clear(app, "An actor death cannot leave an input or speed status running.")
		await _dispose(app)


func test_classic_after_status_round_keeps_original_speed_input_and_scores() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "frost")
	app._apply_enemy_status()
	app._on_pause()
	app.activate("main")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_expect_status_clear(app, "Classic must start at its original difficulty interval.")
	_expect(app.enemy_director.snapshot().enemy_id.is_empty() and app.round_manager.state == Manager.State.IDLE, "Classic must have neither an enemy nor a survival clock.")
	await _key(app, KEY_W)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP and app.rules.score == 1 and app.rules.snake.cells.size() == 4, "Classic keyboard turns, eating and growth must work after leaving a frost round.")
	_expect(app.round_manager.wallet.balance == 0, "Classic apples cannot leak into the run wallet.")
	await _dispose(app)


func test_every_background_keeps_new_actor_mechanics_and_collisions() -> void:
	for number in [6, 7, 8, 9, 11]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		_field(app, Vector2i(4, 4), "poison", "active")
		_field(app, Vector2i(5, 4), "frost", "warning")
		var before: Dictionary = app.enemy_director.snapshot()
		var collision_cells: Array[Vector2i] = [Vector2i(2, 2), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)]
		var collisions: Array[bool] = []
		for cell: Vector2i in collision_cells:
			var probe: Array[Vector2i] = [cell]
			collisions.append(app.enemy_director.hits_snake(probe))
		for theme_id in Catalog.BACKGROUND_IDS:
			app.background_id = theme_id
			app._present_enemies()
			_expect(app.enemy_director.snapshot() == before, "Changing the world must not change a new actor's phase, trail lifetime or hazard cells.")
			_expect(not app.enemy_view.geometry_snapshot().is_empty(), "Every new actor and effect must still provide render geometry on every world.")
			for index in range(collision_cells.size()):
				var probe: Array[Vector2i] = [collision_cells[index]]
				_expect(app.enemy_director.hits_snake(probe) == collisions[index], "World-specific artwork must preserve exact grid collision.")
		await _dispose(app)


func test_frost_delays_native_fifo_without_losing_or_repeating_turns() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "frost")
	app._apply_enemy_status()
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	await _key(app, KEY_DOWN)
	await _key(app, KEY_RIGHT)
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN], "Frost must preserve the existing three-turn FIFO and ignore overflow.")
	var head: Vector2i = app.rules.snake.head
	for index in range(2):
		app.advance(app.step_seconds())
		_expect(app.rules.snake.direction == Vector2i.RIGHT, "No frozen turn may execute before 0.3 real seconds despite normal movement ticks.")
	_expect(app.rules.snake.head == head + Vector2i.RIGHT * 2, "The frozen Snake must continue straight at its usual grid speed.")
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
		app.advance(app.step_seconds())
		_expect(app.rules.snake.direction == direction, "Matured frozen inputs must execute exactly once in FIFO order.")
	_expect(app.rules.queued_turns().is_empty(), "No frozen turn may duplicate or remain after three executions.")
	await _dispose(app)


func test_frost_delays_turns_already_buffered_before_entry() -> void:
	var app = await _new_app()
	await _start(app, 6)
	_stationary_fixture(app)
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	_field(app, app.rules.snake.head, "frost")
	app._apply_enemy_status()
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.RIGHT and app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT], "Prebuffering a turn must not bypass frost applied before its movement tick.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.RIGHT, "Buffered inputs also require the complete configured delay.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP and app.rules.queued_turns() == [Vector2i.LEFT], "The buffered FIFO resumes intact after its real delay.")
	await _dispose(app)


func test_connected_webs_allow_escape_during_immunity_without_replaying_input() -> void:
	var app = await _new_app()
	await _start(app, 9)
	_stationary_fixture(app)
	_field(app, app.rules.snake.head, "web")
	_field(app, app.rules.snake.head + Vector2i.RIGHT, "web")
	app._apply_enemy_status()
	await _key(app, KEY_UP)
	var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
	for frame in range(74):
		app.advance(0.01)
		_expect(app.rules.snake.cells == before, "Remaining inside an active net must not extend or interrupt the complete movement stop.")
	_expect(is_equal_approx(app.web_remaining,0.01), "Repeated head contact cannot refresh a .75 second stop.")
	app.advance(0.01)
	_expect(app.web_remaining == 0.0 and is_equal_approx(app.control_effects.web_immunity_remaining,Balance.WEB_IMMUNITY_SECONDS), "Expiry grants a full short immunity before any next net contact.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == before[0] + Vector2i.RIGHT and app.web_remaining == 0.0, "The adjacent connected net must permit the automatically resumed Snake to leave.")
	_expect(app.rules.queued_turns().is_empty() and app.rules.snake.direction == Vector2i.RIGHT, "Native direction pressed during stop cannot replay on automatic restart.")
	await _dispose(app)


func test_web_stop_consumes_real_time_without_moving_or_banking_steps() -> void:
	for difficulty in ["easy", "normal", "hard"]:
		var app = await _new_app()
		app.difficulty = difficulty
		await _start(app,9)
		_stationary_fixture(app)
		app.elapsed = app.step_seconds() * 0.4
		var progress: float = app.elapsed
		var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
		_field(app,app.rules.snake.head,"web")
		app._apply_enemy_status()
		for frame in range(75):
			app.advance(0.01)
			_expect(app.rules.snake.cells == before, "All %s grid segments must stay fixed for the entire .75 second effect." % difficulty)
		_expect(app.web_remaining == 0.0 and is_equal_approx(app.elapsed,progress), "Stop expiry must retain original movement progress without banking stopped time.")
		_expect(is_equal_approx(app.round_manager.remaining_seconds,39.25), "The survival deadline must consume all stopped time at every difficulty.")
		app.advance(app.step_seconds()-progress-0.00001)
		_expect(app.rules.snake.cells == before, "No catch-up step is permitted before the genuine remaining interval.")
		app.advance(0.00001)
		_expect(app.rules.snake.head == before[0]+Vector2i.RIGHT and app.rules.queued_turns().is_empty(), "Automatic forward movement resumes at precisely the remaining grid interval.")
		await _dispose(app)
	var hitch = await _new_app()
	await _start(hitch,9)
	_stationary_fixture(hitch)
	_field(hitch,hitch.rules.snake.head,"web")
	hitch._apply_enemy_status()
	var head: Vector2i = hitch.rules.snake.head
	hitch.advance(1.0)
	_expect(hitch.web_remaining == 0.0 and hitch.control_effects.web_immunity_remaining > 0.0, "A one-second stalled frame still expires .75 seconds of stop using active real time.")
	_expect(hitch.rules.snake.head == head and hitch.elapsed < hitch.step_seconds(), "A stalled stop must not create hidden catch-up movement or bank a full step.")
	_expect(is_equal_approx(hitch.round_manager.remaining_seconds,39.0), "A stalled frame still consumes the full independent survival second.")
	await _dispose(hitch)


func test_spider_moves_during_stop_and_kills_any_frozen_body_segment() -> void:
	for segment_index in range(3):
		var app = await _new_app()
		await _start(app,9)
		_stationary_fixture(app)
		# Deliberately separated segments isolate head, middle, and tail contact.
		app.rules.snake.cells.assign([Vector2i(12,10),Vector2i(8,10),Vector2i(4,10)])
		var segment: Vector2i = app.rules.snake.cells[segment_index]
		var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
		var actor = app.enemy_director.enemy
		actor.cell = segment-Vector2i(1,2)
		actor.next_cell = segment-Vector2i.ONE
		actor.heading = Vector2i.DOWN
		actor.phase_left = 0.04
		_field(app,app.rules.snake.head,"web")
		app._apply_enemy_status()
		_expect(not app.enemy_director.hits_snake(before), "The incoming spider must begin apart from every isolated segment.")
		app.advance(0.039)
		_expect(app.screen == "playing" and app.rules.snake.cells == before, "The frozen Snake must remain alive until the announced spider movement occurs.")
		app.advance(0.001)
		_expect(app.screen == "dying" and app.board_view.is_dying() and app.rules.snake.cells == before, "Moving spider non-anchor corner contact with frozen segment %d must use the existing death animation without moving Snake." % segment_index)
		_expect(app.rules.phase == Rules.Phase.GAME_OVER and app.round_manager.state == Manager.State.GAME_OVER, "Spider crush must use the established shared terminal state.")
		_expect_status_clear(app,"Death from a moving spider must clear stop and immunity.")
		await _tree.create_timer(0.12).timeout
		await _settle()
		_expect(app.screen == "game_over", "Existing death animation completion must reach Game Over.")
		await _dispose(app)


func test_spider_stop_pause_and_immunity_preserve_every_clock() -> void:
	var app = await _new_app()
	await _start(app,9)
	_stationary_fixture(app)
	_field(app,app.rules.snake.head,"web")
	app._apply_enemy_status()
	app.advance(0.05)
	app._on_pause()
	var snapshot: Dictionary = app.enemy_director.snapshot()
	var stopped: float = app.web_remaining
	var remaining: float = app.round_manager.remaining_seconds
	var progress: float = app.elapsed
	app.advance(12.0)
	_expect(app.enemy_director.snapshot() == snapshot and app.web_remaining == stopped and app.round_manager.remaining_seconds == remaining and app.elapsed == progress, "Pause freezes actor, field, stop, survival and movement clocks together.")
	app.activate("resume")
	for frame in range(70):
		app.advance(0.01)
	_expect(app.web_remaining == 0.0 and app.control_effects.web_immunity_remaining > 0.0, "Resume consumes exactly the remaining stop and begins immunity.")
	app._on_pause()
	var immunity: float = app.control_effects.web_immunity_remaining
	app.advance(12.0)
	_expect(app.control_effects.web_immunity_remaining == immunity, "Post-stop immunity also freezes in the pause menu.")
	app.activate("resume")
	app.advance(0.01)
	_expect(app.control_effects.web_immunity_remaining < immunity, "Post-stop immunity resumes from its saved remainder.")
	await _dispose(app)


func test_stopped_snake_keeps_still_visual_interpolation() -> void:
	var app = await _new_app()
	await _start(app,9)
	_stationary_fixture(app)
	_field(app,app.rules.snake.head+Vector2i.RIGHT,"web")
	app.advance(app.step_seconds())
	app._process(0.0)
	var positions: PackedVector2Array = app.board_view.visual_positions()
	var head: Vector2i = app.rules.snake.head
	_expect(app.web_remaining > 0.0, "The visual fixture must enter a real active field via grid movement.")
	for frame in range(5):
		app.advance(0.05)
		app._process(0.05)
		_expect(app.rules.snake.head == head and app.board_view.visual_positions() == positions, "The stopped rendered body cannot drift or jump backward through interpolation.")
	await _dispose(app)


func test_web_stop_round_deadline_wins_and_cleans_immunity() -> void:
	var app = await _new_app()
	await _start(app,9)
	_stationary_fixture(app)
	_field(app,app.rules.snake.head,"web")
	app._apply_enemy_status()
	var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
	app.round_manager._elapsed_seconds = 39.95
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.05
	app.advance(0.1)
	_expect(app.screen == "shop" and app.rules.snake.cells == before, "The normal survival deadline can complete during a movement stop.")
	_expect_status_clear(app,"Round completion clears stopped time and immunity.")
	_expect(app.enemy_director.actors.is_empty() and app.enemy_view.geometry_snapshot().is_empty(), "Round completion during stop clears spider and every connected net.")
	await _dispose(app)


func test_web_stop_does_not_freeze_unrelated_actor_clocks() -> void:
	for number in [2,3,6,7,8,11]:
		var app = await _new_app()
		await _start(app,number)
		var actor = app.enemy_director.enemy
		actor.cell = Vector2i(2,2)
		actor.next_cell = actor.cell
		actor.phase = "warning"
		actor.phase_left = 0.05
		app.web_remaining = Balance.WEB_STOP_SECONDS
		var before: Array[Vector2i] = app.rules.snake.cells.duplicate()
		var actor_time: float = actor.time
		app.advance(0.01)
		_expect(is_equal_approx(actor.time,actor_time+0.01) and is_equal_approx(actor.phase_left,0.04), "Actor %d must consume its normal warning clock while Snake is stopped." % number)
		_expect(app.rules.snake.cells == before and is_equal_approx(app.round_manager.remaining_seconds,Schedule.duration_for(number)-0.01), "Only Snake movement stops; unrelated actors and survival time continue.")
		await _dispose(app)


func test_both_reinforcement_rounds_use_active_real_time_and_clear_all() -> void:
	for number in [7, 11]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		app.round_manager._elapsed_seconds = 19.99
		app.round_manager._elapsed_compensation = 0.0
		app.round_manager.remaining_seconds = 20.01
		app.enemy_director.synchronize_round_time(19.99, app.rules)
		_expect(app.enemy_director.actors.size() == 1, "Round %d must have only one actor before twenty active seconds." % number)
		app._on_pause()
		app.advance(100.0)
		_expect(app.enemy_director.actors.size() == 1 and app.round_manager.remaining_seconds == 20.01, "Paused wall time cannot spawn the second actor or consume the round.")
		app.activate("resume")
		app.advance(0.01)
		_expect(app.enemy_director.actors.size() == 2, "The second actor must appear exactly at twenty active seconds in round %d." % number)
		var second: Dictionary = app.enemy_director.snapshot().actors[1]
		_expect(second.phase == "warning" and is_equal_approx(second.phase_left, Balance.SPAWN_WARNING_SECONDS), "Reinforcement must receive its entire visible spawn warning.")
		for spot: Vector2i in second.body_cells:
			_expect(not app.rules.snake.cells.has(spot) and not app.enemy_director.snapshot().actors[0].body_cells.has(spot), "Reinforcement must avoid Snake and the first actor.")
		app._on_pause()
		var frozen: Dictionary = app.enemy_director.snapshot()
		app.advance(20.0)
		_expect(app.enemy_director.snapshot() == frozen, "Pause must freeze both actors and all their independent timers.")
		app.activate("resume")
		_complete(app)
		_expect(app.screen == "shop" and app.enemy_director.actors.is_empty(), "Round completion must remove both actors.")
		_expect(app.enemy_director.snapshot().effect_cells.is_empty() and app.enemy_view.geometry_snapshot().is_empty(), "Round completion must also remove every cloud, warning, beam and rendered body.")
		await _dispose(app)


func test_long_frame_spawns_reinforcement_at_twenty_real_seconds() -> void:
	for number in [7, 11]:
		var app = await _new_app()
		await _start(app, number)
		_stationary_fixture(app)
		app.advance(20.0)
		_expect(app.screen == "playing" and app.enemy_director.actors.size() == 2, "A capped movement frame must still spawn reinforcement after twenty actual round seconds.")
		_expect(is_equal_approx(app.round_manager.remaining_seconds, 20.0), "Reinforcement timing must use the independent real-time survival clock.")
		_expect(app.enemy_director.snapshot().actors[1].phase == "warning", "A hitch must never consume the newly spawned actor's warning unseen.")
		await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
