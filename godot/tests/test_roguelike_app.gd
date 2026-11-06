extends RefCounted
## Controller integration with real scenes, rules, menus and disposable SQLite.
## Viewport events are synthetic; these checks do not imply human playtesting.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_passed = 0
	_failures.clear()
	var cases: Array[String] = [
		"test_main_menu_starts_roguelike_by_mouse",
		"test_main_menu_starts_roguelike_by_keyboard",
		"test_classic_selection_retains_original_rules",
		"test_context_exposes_round_timer_and_separate_wallet",
		"test_real_apple_grows_and_is_counted_exactly_once",
		"test_native_turn_queue_keeps_three_legal_turns",
		"test_long_frame_and_split_frames_agree",
		"test_exact_remaining_time_completes_twenty_second_round",
		"test_exact_remaining_time_completes_forty_second_round",
		"test_exact_remaining_time_completes_sixty_second_round",
		"test_pause_freezes_partial_step_timer_and_input",
		"test_window_focus_loss_pauses_roguelike",
		"test_deadline_wins_over_simultaneous_collision",
		"test_collision_before_deadline_ends_run",
		"test_elapsed_timer_completes_without_an_apple",
		"test_round_complete_waits_for_explicit_next_action",
		"test_next_round_resets_snake_food_queue_and_effects",
		"test_wallet_survives_round_but_round_apples_reset",
		"test_repeated_next_round_action_cannot_skip_rounds",
		"test_all_twenty_durations_and_victory_no_round_twenty_one",
		"test_paused_restart_resets_entire_run",
		"test_death_animation_stops_timer_and_locks_actions",
		"test_game_over_restart_resets_entire_run",
		"test_body_collision_still_ends_entire_run",
		"test_victory_restart_resets_entire_run",
		"test_main_menu_aborts_and_clears_run",
		"test_full_board_waits_for_timer_and_supports_pause",
		"test_roguelike_never_writes_classic_highscores",
		"test_classic_score_persists_after_roguelike",
		"test_appearance_and_board_geometry_survive_run_transitions",
		"test_difficulty_changes_movement_but_not_round_duration",
	]
	for case_name in cases:
		_case_name = case_name
		var previous_failures: int = _failures.size()
		await call(case_name)
		if _failures.size() == previous_failures:
			_passed += 1
	_cleanup_files()
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _new_path(extension: String = "sqlite3") -> String:
	_sequence += 1
	var path: String = "user://tests/roguelike_app_%d_%d_%d.%s" % [
		OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app(database_path: String = "", appearance_path: String = ""):
	var app = MainScene.instantiate()
	app.database_path = _new_path() if database_path.is_empty() else database_path
	app.preferences_path = _new_path("cfg") if appearance_path.is_empty() else appearance_path
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	await _settle()
	_expect(app.database_error.is_empty(), "An isolated real SQLite database must open.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _cleanup_files() -> void:
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	_paths.clear()


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _click(app, identifier: String) -> void:
	if not app.menus.action_buttons.has(identifier):
		_expect(false, "Missing native button: " + identifier)
		return
	var button: Button = app.menus.action_buttons[identifier]
	var center: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	app.get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
	await _settle()


func _set_remaining(app, seconds: float) -> void:
	# Short deadline fixture, not a production duration override. The manager's
	# authoritative elapsed accumulator and its display value must stay coherent.
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - seconds
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = seconds


func _complete_current_round(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	_set_remaining(app, 0.01)
	app.elapsed = 0.0
	app.advance(0.02)
	if app.screen == "boss_finish":
		app.advance(preload("res://scripts/enemies/boss_balance.gd").FINISH_SECONDS)
	if app.screen == "final_boss_finish":
		app.advance(preload("res://scripts/enemies/hydra_balance.gd").FINISH_SECONDS)


func _eat_next(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	app.rules.food = app.rules.snake.head + app.rules.snake.direction
	app.advance(app.step_seconds())


func _place_at_wall(app) -> void:
	app.rules.clear_turns()
	var last_column: int = app.rules.board.columns - 1
	var middle_row: int = app.rules.board.rows / 2
	app.rules.snake.cells.assign([Vector2i(last_column, middle_row), Vector2i(last_column - 1, middle_row), Vector2i(last_column - 2, middle_row)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app.elapsed = 0.0
	app.board_view.reset_visuals(app.rules)


func _wait_for_death(app) -> void:
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()


func _start_roguelike(app) -> void:
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")


func _expect_new_run(app) -> void:
	_expect(app.mode == "roguelike" and app.screen == "playing", "A new run must play in Roguelike mode.")
	_expect(app.round_manager.state == Manager.State.RUNNING and app.round_manager.round_number == 1,
		"Restart must create round one in RUNNING state.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 20.0), "Restart must restore the first 20 seconds.")
	_expect(app.round_manager.completed_rounds == 0 and app.round_manager.round_apples == 0,
		"Restart must clear completed rounds and current apples.")
	_expect(app.round_manager.wallet.total_collected == 0 and app.round_manager.wallet.balance == 0,
		"Restart must clear both run-local wallet values.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.snake.direction == Vector2i.RIGHT,
		"Restart must restore the original length and direction.")
	_expect(app.rules.queued_turns().is_empty() and app.rules.score == 0,
		"Restart must clear buffered input and the local Snake score.")
	_expect(app.rules.board.contains(app.rules.food) and not app.rules.snake.cells.has(app.rules.food),
		"A fresh round needs food at a valid free cell.")


func _expect_full_board_visual_centers(app, stage: String) -> void:
	var positions: PackedVector2Array = app.board_view.visual_positions()
	_expect(positions.size() == 480, "Full-board presentation must contain all segments: " + stage)
	for index in range(mini(positions.size(), app.rules.snake.cells.size())):
		if not positions[index].is_equal_approx(Layout.cell_center(app.rules.snake.cells[index])):
			_expect(false, "A full board must settle at its final cell centers, not an earlier interpolation frame: " + stage)
			break


func test_main_menu_starts_roguelike_by_mouse() -> void:
	var app = await _new_app()
	_expect(app.menus.action_buttons.has("play") and app.menus.action_buttons.has("modes")
		and not app.menus.action_buttons.has("roguelike"),
		"The main menu must expose one Play button and its separate mode selector.")
	await _click(app, "modes")
	await _click(app, "mode:roguelike")
	_expect(app.screen == "main" and app.selected_mode == "roguelike", "Selecting the Roguelike card must return to Main without starting.")
	await _click(app, "play")
	_expect_new_run(app)
	_expect(app.board_view.visible and app.router.playing, "The selected run must display its board and accept input.")
	await _dispose(app)


func test_main_menu_starts_roguelike_by_keyboard() -> void:
	var app = await _new_app()
	if app.menus.action_buttons.has("modes"):
		app.menus.action_buttons["modes"].grab_focus()
	await _key(app, KEY_ENTER)
	if app.menus.action_buttons.has("mode:roguelike"):
		app.menus.action_buttons["mode:roguelike"].grab_focus()
	await _key(app, KEY_ENTER)
	await _settle()
	await _key(app, KEY_ENTER)
	_expect_new_run(app)
	await _key(app, KEY_P)
	_expect(app.screen == "pause", "P must pause a keyboard-started Roguelike run.")
	await _key(app, KEY_ESCAPE)
	_expect(app.screen == "playing", "Escape must resume Roguelike.")
	await _dispose(app)


func test_classic_selection_retains_original_rules() -> void:
	var app = await _new_app()
	app.activate("play")
	_expect(app.mode == "classic" and app.rules.phase == Rules.Phase.RUNNING, "Play must still start classic Snake.")
	_expect(app.round_manager.state == Manager.State.IDLE, "Classic play must not create a Roguelike run.")
	app.rules.food = Vector2i.ZERO
	var head: Vector2i = app.rules.snake.head
	app.advance(5.0)
	_expect(app.rules.snake.head == head + Vector2i.RIGHT, "Classic must retain its existing one-step frame cap.")
	_expect(app.round_manager.remaining_seconds == 0.0 and app.round_manager.wallet.balance == 0,
		"Classic movement must not advance or populate Roguelike state.")
	await _dispose(app)


func test_context_exposes_round_timer_and_separate_wallet() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	var data: Dictionary = app.context()
	_expect(data.get("mode") == "roguelike" and int(data.get("round_number", -1)) == 1
		and int(data.get("round_count", -1)) == 20, "UI context must expose the current and total round count.")
	_expect(data.get("time_text") == "00:20" and float(data.get("remaining_seconds", -1)) == 20.0,
		"UI context must expose a formatted and numeric countdown.")
	_expect(int(data.get("round_apples", -1)) == 0 and int(data.get("total_apples", -1)) == 0
		and int(data.get("balance", -1)) == 0, "Round apples, lifetime collection and available balance must be distinct fields.")
	_expect(int(data.get("record", -1)) == 0, "The existing classic record must remain a separate field.")
	await _dispose(app)


func test_real_apple_grows_and_is_counted_exactly_once() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_eat_next(app)
	_expect(app.rules.snake.cells.size() == 4 and app.rules.score == 1, "A real food step must retain classic growth and local scoring.")
	_expect(app.round_manager.round_apples == 1 and app.round_manager.wallet.total_collected == 1
		and app.round_manager.wallet.balance == 1, "One food event must increment each apple statistic exactly once.")
	_expect(not app.rules.snake.cells.has(app.rules.food), "Replacement food cannot be inside the snake.")
	app.advance(0.0)
	app.board_view.present(app.rules, 1.0)
	app._refresh_ui()
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	_expect(app.round_manager.wallet.balance == 1 and app.round_manager.round_apples == 1,
		"UI refreshes, presentation and a non-eating step cannot count the same apple again.")
	await _dispose(app)


func test_native_turn_queue_keeps_three_legal_turns() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	app.rules.food = Vector2i.ZERO
	var head: Vector2i = app.rules.snake.head
	for keycode in [KEY_UP, KEY_S, KEY_A, KEY_DOWN, KEY_D]:
		await _key(app, keycode)
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN],
		"The existing native queue must reject reverse and fourth-slot turns.")
	for index in range(3):
		app.advance(app.step_seconds())
	_expect(app.rules.snake.head == head + Vector2i.LEFT and app.rules.snake.direction == Vector2i.DOWN,
		"Exactly one queued turn must execute per grid step in Roguelike.")
	_expect(app.rules.queued_turns().is_empty() and app.screen == "playing", "Legal queued input must leave the run alive.")
	await _dispose(app)


func test_long_frame_and_split_frames_agree() -> void:
	var whole = await _new_app()
	_start_roguelike(whole)
	whole.rules.food = Vector2i.ZERO
	whole.advance(0.9)
	var whole_head: Vector2i = whole.rules.snake.head
	var remaining: float = whole.round_manager.remaining_seconds
	await _dispose(whole)
	var split = await _new_app()
	_start_roguelike(split)
	split.rules.food = Vector2i.ZERO
	for index in range(9):
		split.advance(0.1)
	_expect(is_equal_approx(remaining, 19.1) and is_equal_approx(split.round_manager.remaining_seconds, remaining),
		"A large delta and equal smaller deltas must deduct the same full wall-clock duration.")
	_expect(whole_head == Vector2i(13, 10) and split.rules.snake.head.x > whole_head.x,
		"The existing one-step-per-frame movement cap must remain separate from the uncapped round clock.")
	await _dispose(split)


func test_pause_freezes_partial_step_timer_and_input() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	app.advance(app.step_seconds() * 0.5)
	var before_time: float = app.round_manager.remaining_seconds
	var before_elapsed: float = app.elapsed
	var cells: Array = app.rules.snake.cells.duplicate()
	await _key(app, KEY_UP)
	await _key(app, KEY_P)
	_expect(app.round_manager.state == Manager.State.PAUSED and app.rules.phase == Rules.Phase.PAUSED,
		"Pause must coordinate both independent state machines.")
	await _key(app, KEY_A)
	app.advance(1000.0)
	_expect(app.rules.snake.cells == cells and app.rules.queued_turns().is_empty(), "Pause freezes movement and clears/ignores turns.")
	_expect(app.round_manager.remaining_seconds == before_time and app.elapsed == before_elapsed,
		"Pause must retain both the real countdown and partial movement interval.")
	await _click(app, "resume")
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds() * 0.5)
	_expect(app.rules.snake.cells != cells and app.round_manager.state == Manager.State.RUNNING,
		"Resume must continue the retained partial movement interval.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, before_time - app.step_seconds() * 0.5),
		"Resume must deduct only newly elapsed playing time.")
	await _dispose(app)


func _check_exact_remaining_time(target_round: int) -> void:
	var app = await _new_app()
	_start_roguelike(app)
	# Reach the target through controller actions, without modifying manager
	# accumulators. Only the preceding rounds receive a harmless time overshoot.
	for number in range(1, target_round):
		app.rules.food = Vector2i.ZERO
		app.advance(app.round_manager.remaining_seconds + 1.0)
		if app.screen == "boss_finish":
			app.advance(preload("res://scripts/enemies/boss_balance.gd").FINISH_SECONDS)
		await _next_round(app)
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	_expect(app.round_manager.round_number == target_round and app.screen == "playing",
		"The target duration must be reached through actual round transitions.")
	_eat_next(app)
	app.rules.food = Vector2i.ZERO
	var exact_remaining: float = app.round_manager.remaining_seconds
	app.advance(exact_remaining)
	_expect(app.screen == ("boss_finish" if target_round == 10 else "shop") and app.round_manager.state == Manager.State.ROUND_COMPLETE,
		"Consuming exactly the reported remainder must complete round %d, not leave %s seconds." % [
			target_round, str(app.round_manager.remaining_seconds)])
	_expect(app.round_manager.remaining_seconds == 0.0 and app.context()["time_text"] == "00:00",
		"Round %d must clamp floating-point residue to zero at its actual deadline." % target_round)
	_expect(app.round_manager.round_apples == 1, "Deadline reconciliation cannot recount the earlier apple.")
	await _dispose(app)


func test_exact_remaining_time_completes_twenty_second_round() -> void:
	await _check_exact_remaining_time(1)


func test_exact_remaining_time_completes_forty_second_round() -> void:
	await _check_exact_remaining_time(6)


func test_exact_remaining_time_completes_sixty_second_round() -> void:
	await _check_exact_remaining_time(10)


func test_window_focus_loss_pauses_roguelike() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	app.advance(0.04)
	var remaining: float = app.round_manager.remaining_seconds
	app.get_window().focus_exited.emit()
	app.advance(99.0)
	_expect(app.screen == "pause" and app.round_manager.state == Manager.State.PAUSED
		and app.round_manager.remaining_seconds == remaining, "Losing native window focus must pause the Roguelike countdown.")
	app.activate("resume")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, remaining - 0.01), "Focus-pause resume must continue correctly.")
	await _dispose(app)


func test_deadline_wins_over_simultaneous_collision() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_place_at_wall(app)
	_set_remaining(app, app.step_seconds())
	app.advance(app.step_seconds())
	_expect(app.screen == "shop" and app.round_manager.completed_rounds == 1,
		"A timer deadline simultaneous with the next wall step must complete the round first.")
	_expect(not app.board_view.is_dying() and app.rules.snake.head == Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2),
		"No collision or movement may happen after the successful deadline.")
	await _dispose(app)


func test_collision_before_deadline_ends_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_place_at_wall(app)
	_set_remaining(app, app.step_seconds() + 0.01)
	app.advance(5.0)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"A collision strictly before the deadline must end the run even inside a long frame.")
	_expect(app.round_manager.completed_rounds == 0 and app.round_manager.remaining_seconds > 0.0,
		"The unused remainder of a fatal frame must not complete the round.")
	var remaining: float = app.round_manager.remaining_seconds
	app.advance(100.0)
	_expect(app.round_manager.remaining_seconds == remaining, "Game Over must stop further countdown updates.")
	await _wait_for_death(app)
	_expect(app.screen == "game_over", "The unchanged native death tween must finish at Game Over.")
	await _dispose(app)


func test_elapsed_timer_completes_without_an_apple() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	app.rules.food = Vector2i.ZERO
	_complete_current_round(app)
	_expect(app.screen == "shop" and app.round_manager.remaining_seconds == 0.0,
		"Time alone must complete a living round and clamp the timer at zero.")
	_expect(app.round_manager.round_apples == 0 and app.round_manager.wallet.balance == 0,
		"A zero-apple round is valid and cannot create currency.")
	await _dispose(app)


func test_round_complete_waits_for_explicit_next_action() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_complete_current_round(app)
	var cells: Array = app.rules.snake.cells.duplicate()
	var food: Vector2i = app.rules.food
	app.advance(3600.0)
	await _key(app, KEY_P)
	await _key(app, KEY_UP)
	_expect(app.screen == "shop" and app.round_manager.round_number == 1,
		"Waiting, pause keys and directions cannot start the next round automatically.")
	_expect(app.rules.snake.cells == cells and app.rules.food == food and app.round_manager.remaining_seconds == 0.0,
		"Completion must freeze the actual board and timer indefinitely.")
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	await _click(app, "next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
	_expect(app.screen == "playing" and app.round_manager.round_number == 2,
		"The native Next round button must explicitly begin round two.")
	await _dispose(app)


func test_next_round_resets_snake_food_queue_and_effects() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_eat_next(app)
	app._on_direction(Vector2i.UP)
	_expect(app.rules.snake.cells.size() == 4 and not app.board_view.particles.is_empty(), "The fixture needs growth and active eating feedback.")
	_complete_current_round(app)
	await _next_round(app)
	_expect(app.round_manager.round_number == 2 and app.round_manager.remaining_seconds == 20.0,
		"Accepted Next must reset the new round's countdown.")
	_expect(app.rules.snake.cells == [Vector2i(12, 10), Vector2i(11, 10), Vector2i(10, 10)]
		and app.rules.snake.direction == Vector2i.RIGHT, "New rounds must restore the exact original start cells and heading.")
	_expect(app.rules.queued_turns().is_empty() and app.elapsed == 0.0 and app.rules.score == 0,
		"A round transition must discard old turns, movement remainder and local score.")
	_expect(app.rules.board.contains(app.rules.food) and not app.rules.snake.cells.has(app.rules.food),
		"A new valid free food cell must replace the prior food state.")
	_expect(app.board_view.particles.is_empty() and app.board_view.food_ghosts.is_empty()
		and app.board_view.growth_effects.is_empty() and app.board_view.digestion_effects.is_empty(),
		"A new round must clear all transient eating feedback.")
	_expect(not app.board_view.is_dying() and app.board_view.self_modulate == Color.WHITE,
		"Round reset must restore visual opacity and cancel obsolete death feedback.")
	await _dispose(app)


func test_wallet_survives_round_but_round_apples_reset() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	for index in range(3):
		_eat_next(app)
	_complete_current_round(app)
	_expect(app.context()["round_apples"] == 3 and app.context()["balance"] == 3,
		"Completion statistics must report actual collected apples.")
	await _next_round(app)
	_expect(app.round_manager.round_apples == 0 and app.round_manager.wallet.balance == 3
		and app.round_manager.wallet.total_collected == 3, "Snake and round reset must preserve the accumulated wallet.")
	_eat_next(app)
	_expect(app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 4,
		"The next round must count new collection independently and add it to the retained balance.")
	await _dispose(app)


func test_repeated_next_round_action_cannot_skip_rounds() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	await _next_round(app)
	_expect(app.round_manager.round_number == 1, "A stale Next action during play must be ignored.")
	_complete_current_round(app)
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
	_expect(app.round_manager.round_number == 2 and app.round_manager.completed_rounds == 1,
		"Duplicate activation events must not skip rounds or repeat completion.")
	await _dispose(app)


func test_all_twenty_durations_and_victory_no_round_twenty_one() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	for number in range(1, 21):
		_expect(app.round_manager.round_number == number and app.round_manager.remaining_seconds == Schedule.duration_for(number),
			"A real transition must load the configured duration for round %d." % number)
		if number == 10:
			_expect(app.screen == "boss_intro" and app.enemy_director.snapshot().enemy_id == "machine_worm", "Round ten first announces its real boss.")
			app.activate("skip_boss_intro")
			_expect(app.screen == "playing" and app.round_manager.remaining_seconds == 60.0, "An explicit skip starts the entire sixty-second fight.")
		elif number == 20:
			_expect(app.screen == "boss_intro" and app.enemy_director.snapshot().enemy_id == "chaos_hydra", "Round twenty announces its separate final boss.")
			app.activate("skip_boss_intro")
			_expect(app.screen == "playing" and app.round_manager.remaining_seconds == 60.0, "The final intro also leaves a complete sixty-second fight.")
		_expect(bool(app.context()["boss_round"]) == (number in [10, 20]), "Only rounds ten and twenty carry boss metadata.")
		_eat_next(app)
		_complete_current_round(app)
		_expect(app.round_manager.completed_rounds == number, "Each deadline must increase completed rounds once.")
		if number < 20:
			_expect(app.screen == "shop", "Rounds one through nineteen must end at the intermission.")
			await _next_round(app)
	_expect(app.screen == "victory" and app.round_manager.state == Manager.State.VICTORY,
		"The twentieth successful timer must open the distinct victory screen.")
	_expect(app.context()["total_apples"] == 20 and app.context()["completed_rounds"] == 20,
		"Victory must expose all completed rounds and collected apples.")
	for action in ["next_round", "next_round", "resume", "play", "roguelike"]:
		app.activate(action)
	app.advance(9999.0)
	_expect(app.round_manager.round_number == 20 and app.screen == "victory", "No stale action or frame may create round twenty-one.")
	_expect(not app.menus.action_buttons.has("next_round"), "Victory cannot offer a twenty-first round button.")
	await _dispose(app)


func test_paused_restart_resets_entire_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_eat_next(app)
	_complete_current_round(app)
	await _next_round(app)
	_eat_next(app)
	app._on_pause()
	await _settle()
	await _click(app, "restart")
	if app._new_run_confirmation_pending: app.activate("confirm_new_run")
	_expect_new_run(app)
	await _dispose(app)


func test_death_animation_stops_timer_and_locks_actions() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_place_at_wall(app)
	app.advance(app.step_seconds())
	var remaining: float = app.round_manager.remaining_seconds
	_expect(app.screen == "dying" and app.board_view.is_dying(), "Roguelike must retain the existing death animation.")
	for action in ["next_round", "restart", "main", "save", "roguelike"]:
		app.activate(action)
	app._on_direction(Vector2i.UP)
	app._on_pause()
	app.advance(100.0)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"Dying state must reject stale menu, direction and pause actions.")
	_expect(app.round_manager.remaining_seconds == remaining and app.rules.queued_turns().is_empty(),
		"The death animation must not keep timer or input alive.")
	await _wait_for_death(app)
	_expect(app.screen == "game_over", "The tween must produce exactly the normal Game Over transition.")
	await _dispose(app)


func test_game_over_restart_resets_entire_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_eat_next(app)
	_complete_current_round(app)
	await _next_round(app)
	_eat_next(app)
	_place_at_wall(app)
	app.advance(app.step_seconds())
	await _wait_for_death(app)
	_expect(app.context()["round_number"] == 2 and app.context()["completed_rounds"] == 1
		and app.context()["total_apples"] == 2, "Roguelike Game Over must report the reached round, total apples and survived rounds.")
	_expect(app.menus.name_input == null and not app.menus.action_buttons.has("save"),
		"Run apples must not offer the classic highscore name/save controls.")
	await _click(app, "restart")
	if app._new_run_confirmation_pending: app.activate("confirm_new_run")
	_expect_new_run(app)
	await _tree.create_timer(0.08).timeout
	_expect(app.screen == "playing", "No old death callback may terminate the fresh run.")
	await _dispose(app)


func test_body_collision_still_ends_entire_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	app.rules.snake.cells.assign([Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4),
		Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 3)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app._on_direction(Vector2i.DOWN)
	app.advance(app.step_seconds())
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"The unchanged self-collision rule must terminate the whole Roguelike run.")
	await _wait_for_death(app)
	_expect(app.screen == "game_over" and app.round_manager.completed_rounds == 0, "A self-collision cannot count as a survived round.")
	await _dispose(app)


func test_victory_restart_resets_entire_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	for number in range(1, 21):
		_complete_current_round(app)
		if number < 20:
			await _next_round(app)
	await _settle()
	await _click(app, "restart")
	if app._new_run_confirmation_pending: app.activate("confirm_new_run")
	_expect_new_run(app)
	await _dispose(app)


func test_main_menu_aborts_and_clears_run() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	_eat_next(app)
	app._on_pause()
	await _settle()
	await _click(app, "main")
	_expect(app.screen == "main" and app.mode == "classic" and app.round_manager.state == Manager.State.IDLE,
		"Main menu must abort the run and clear active mode/state.")
	_expect(app.round_manager.round_number == 0 and app.round_manager.wallet.balance == 0
		and app.round_manager.wallet.total_collected == 0, "Aborted run currency cannot leak into later runs.")
	await _next_round(app)
	app.advance(1000.0)
	_expect(app.screen == "main" and app.round_manager.round_number == 0, "Old intermission events must be ignored on Main.")
	_start_roguelike(app)
	_expect_new_run(app)
	await _dispose(app)


func test_full_board_waits_for_timer_and_supports_pause() -> void:
	var app = await _new_app()
	_start_roguelike(app)
	var capacity: int = app.rules.board.columns * app.rules.board.rows
	# A contiguous serpentine fills every cell except its final leftward step.
	var path: Array[Vector2i] = []
	for y in range(app.rules.board.rows):
		for offset in range(app.rules.board.columns):
			path.append(Vector2i(offset if y % 2 == 0 else app.rules.board.columns - 1 - offset, y))
	var final_food: Vector2i = path.pop_back()
	path.reverse()
	app.rules.snake.cells.assign(path)
	app.rules.snake.direction = Vector2i.LEFT
	app.rules.food = final_food
	app.advance(app.step_seconds())
	await _settle()
	_expect(app.rules.phase == Rules.Phase.WON and app.rules.snake.cells.size() == capacity,
		"The unchanged rules must still recognize a genuinely full board.")
	_expect(app.screen == "playing" and app.round_manager.state == Manager.State.RUNNING,
		"A full board cannot bypass the survival timer or end a twenty-round run early.")
	_expect(app.round_manager.wallet.balance == 1, "The last real apple must be counted once before waiting.")
	_expect_full_board_visual_centers(app, "after the last apple and real process frames")
	var cells: Array = app.rules.snake.cells.duplicate()
	var before: float = app.round_manager.remaining_seconds
	app.advance(1.0)
	_expect(app.rules.snake.cells == cells and is_equal_approx(app.round_manager.remaining_seconds, before - 1.0),
		"A full board must freeze Snake steps while its round timer continues.")
	app._on_pause()
	await _settle()
	app.advance(100.0)
	_expect(app.screen == "pause" and app.rules.phase == Rules.Phase.WON
		and app.round_manager.state == Manager.State.PAUSED, "Even a full-board waiting state must pause correctly.")
	_expect_full_board_visual_centers(app, "paused")
	app.activate("resume")
	await _settle()
	_expect(app.rules.phase == Rules.Phase.WON and app.round_manager.state == Manager.State.RUNNING,
		"Resume must retain full-board immobility and restore only its timer.")
	_expect_full_board_visual_centers(app, "resumed")
	_complete_current_round(app)
	_expect(app.screen == "shop", "Only the actual deadline completes a full-board round.")
	await _next_round(app)
	_expect(app.rules.phase == Rules.Phase.RUNNING and app.rules.snake.cells.size() == 3
		and app.round_manager.wallet.balance == 1, "The next round must reset a full board without losing its apple.")
	await _dispose(app)


func test_roguelike_never_writes_classic_highscores() -> void:
	var app = await _new_app()
	_expect(app.store.save_score("Classic fixture", 17), "The isolated classic fixture must save.")
	var before: Array[Dictionary] = app.store.top_scores()
	_start_roguelike(app)
	_eat_next(app)
	app.player_name = "Rogue cannot save"
	app._save_score()
	_place_at_wall(app)
	app.advance(app.step_seconds())
	await _wait_for_death(app)
	app.activate("save")
	app._save_score()
	_expect(app.store.top_scores() == before and not app.saved, "Neither a stale Save action nor direct saving may mix run currency into classic SQLite.")
	app.activate("main")
	app.activate("scores")
	_expect(app.entries == before and app.record == 17, "The original leaderboard must remain readable after Roguelike.")
	await _dispose(app)


func test_classic_score_persists_after_roguelike() -> void:
	var database_path: String = _new_path()
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app(database_path, appearance_path)
	_start_roguelike(app)
	_eat_next(app)
	app._on_pause()
	app.activate("main")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_place_at_wall(app)
	app.rules.score = 7
	app.advance(app.step_seconds())
	await _wait_for_death(app)
	_expect(app.menus.name_input != null and app.menus.action_buttons.has("save"),
		"Classic Game Over must retain its original real highscore controls.")
	app.player_name = "After Rogue"
	app.activate("save")
	_expect(app.saved and app.record == 7, "The ordinary classic score must still save after switching modes.")
	await _dispose(app)
	var second = await _new_app(database_path, appearance_path)
	_expect(second.record == 7 and second.entries.size() == 1 and second.entries[0]["name"] == "After Rogue",
		"The classic score must survive a real store close and new scene.")
	_expect(second.round_manager.state == Manager.State.IDLE and second.round_manager.wallet.balance == 0,
		"Run-local currency must not be restored as persistent highscore state.")
	await _dispose(second)


func test_appearance_and_board_geometry_survive_run_transitions() -> void:
	var app = await _new_app()
	app.activate("settings")
	app.activate("skin:coral")
	app.activate("background:lagoon")
	app.activate("main")
	var bounds: Rect2 = app.board_view.BOARD_RECT
	var skin: Dictionary = app.board_view.skin.duplicate(true)
	_start_roguelike(app)
	var transform: Transform2D = app.board_view.transform
	_eat_next(app)
	_expect(not app.board_view.food_ghosts.is_empty() and not app.board_view.growth_effects.is_empty(),
		"Roguelike collection must retain the established eating and growth animation events.")
	_complete_current_round(app)
	await _next_round(app)
	_expect(app.board_view.skin == skin and app.background_id == "lagoon"
		and app.board_view.background_id == "lagoon", "Run transitions cannot replace skin or background selection.")
	_expect(app.board_view.transform == transform and app.board_view.BOARD_RECT == bounds
		and bounds == Layout.BOARD_RECT and app.rules.board.columns == 24 and app.rules.board.rows == 20,
		"Roguelike round transitions must preserve the responsive board transform and unchanged local grid.")
	await _dispose(app)


func test_difficulty_changes_movement_but_not_round_duration() -> void:
	var app = await _new_app()
	for choice in [["easy", 0.18], ["normal", 0.12], ["hard", 0.075]]:
		app.activate("settings")
		app.activate(choice[0])
		app.activate("main")
		_start_roguelike(app)
		app.rules.food = Vector2i.ZERO
		var head: Vector2i = app.rules.snake.head
		app.advance(float(choice[1]))
		_expect(app.rules.snake.head == head + Vector2i.RIGHT, "Selected difficulty must retain its Snake step speed.")
		_expect(is_equal_approx(app.round_manager.remaining_seconds, 20.0 - float(choice[1])),
			"Difficulty may change movement but cannot change the configured wall-clock round duration.")
		app._on_pause()
		app.activate("main")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
