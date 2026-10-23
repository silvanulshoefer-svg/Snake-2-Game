extends RefCounted
## Native scene integration tests. Uses only disposable user://tests databases.
## No operating-system keyboard, human play test or screenshot is implied.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Router = preload("res://scripts/input/input_router.gd")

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
		"test_scene_starts_with_main_menu",
		"test_native_keyboard_menu_navigation",
		"test_native_mouse_menu_navigation",
		"test_all_screens_have_visible_in_bounds_buttons",
		"test_all_eight_direction_key_mappings",
		"test_native_keyboard_changes_all_four_directions",
		"test_difficulty_changes_step_thresholds",
		"test_rapid_native_turns_cannot_reverse",
		"test_collisions_open_game_over",
		"test_focus_pause_and_resume_preserve_position",
		"test_pause_resume_restart_and_main_menu",
		"test_invalid_names_show_error_without_saving",
		"test_native_name_typing_consumes_game_keys",
		"test_enter_saves_unicode_name_only_once",
		"test_leaving_without_saving_discards_score",
		"test_score_and_record_survive_new_scene",
		"test_database_error_keeps_game_playable",
		"test_inactive_events_and_stale_actions_are_ignored",
		"test_elapsed_time_is_bounded_and_reset",
		"test_interpolation_and_particles_do_not_change_rules",
	]
	for case_name in cases:
		_case_name = case_name
		var previous_failures: int = _failures.size()
		await call(case_name)
		if _failures.size() == previous_failures:
			_passed += 1
	_cleanup_databases()
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _new_path() -> String:
	_sequence += 1
	var path: String = "user://tests/app_%d_%d_%d.sqlite3" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence]
	_paths.append(path)
	return path


func _new_app(path: String = ""):
	var app = MainScene.instantiate()
	app.database_path = _new_path() if path.is_empty() else path
	app.import_legacy_scores = false
	app.automatic_ticks = false
	_tree.root.add_child(app)
	await _settle()
	return app


func _settle() -> void:
	# Layout containers and deferred default focus settle on separate frames.
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _cleanup_databases() -> void:
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	_paths.clear()


func _key(app, keycode: int, unicode_value: int = 0, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.unicode = unicode_value
	event.shift_pressed = shift
	event.pressed = true
	app.get_viewport().push_input(event, true)
	await _tree.process_frame
	var release := InputEventKey.new()
	release.keycode = keycode
	release.physical_keycode = keycode
	release.shift_pressed = shift
	release.pressed = false
	app.get_viewport().push_input(release, true)
	await _tree.process_frame


func _click(app, identifier: String) -> void:
	if not app.menus.action_buttons.has(identifier):
		_expect(false, "Missing button for native mouse click: " + identifier)
		return
	var button: Button = app.menus.action_buttons[identifier]
	var center: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	app.get_viewport().push_input(motion, true)
	var press := InputEventMouseButton.new()
	press.position = center
	press.global_position = center
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	app.get_viewport().push_input(press, true)
	var release := InputEventMouseButton.new()
	release.position = center
	release.global_position = center
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	app.get_viewport().push_input(release, true)
	await _settle()


func _finish_round(app, score: int = 3) -> void:
	if app.screen == "main":
		app.activate("play")
	app.rules.snake.cells.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app.rules.score = score
	app.elapsed = 0.0
	app.advance(app.step_seconds())
	await _settle()


func _set_name(app, value: String) -> void:
	var field: LineEdit = app.menus.name_input
	field.text = value
	field.text_changed.emit(field.text)


func _check_buttons(app, expected: Array) -> void:
	var canvas := Rect2(0, 0, 736, 720)
	_expect(app.menus.action_buttons.size() == expected.size(),
		"Unexpected number of action buttons on " + app.screen)
	for identifier in expected:
		if not app.menus.action_buttons.has(identifier):
			_expect(false, "Missing %s button on %s." % [identifier, app.screen])
			continue
		var button: Button = app.menus.action_buttons[identifier]
		var rect: Rect2 = button.get_global_rect()
		_expect(button.is_visible_in_tree(), "Button must be visible: " + identifier)
		_expect(rect.size.x > 0 and rect.size.y > 0, "Button must have a nonempty rectangle.")
		_expect(canvas.encloses(rect), "Button must fit inside the canvas: " + identifier)
		_expect(button.focus_mode == Control.FOCUS_ALL, "Button must support keyboard focus.")


func test_scene_starts_with_main_menu() -> void:
	var app = await _new_app()
	_expect(app.screen == "main" and app.rules.phase == Rules.Phase.MENU,
		"A loaded scene must start in the main menu.")
	_expect(app.database_error.is_empty(), "The isolated SQLite fixture must open.")
	_expect(app.record == 0 and app.entries.is_empty(), "A new fixture must have no scores.")
	_expect(not app.board_view.visible, "The game board must be hidden on the main menu.")
	_expect(app.menus.action_buttons["play"].has_focus(), "Play must initially receive focus.")
	_check_buttons(app, ["play", "scores", "settings", "quit"])
	await _dispose(app)


func test_native_keyboard_menu_navigation() -> void:
	var app = await _new_app()
	await _key(app, KEY_DOWN)
	_expect(app.menus.action_buttons["scores"].has_focus(), "Down must focus Highscores.")
	await _key(app, KEY_ENTER)
	_expect(app.screen == "highscores", "Enter must open the focused Highscores button.")
	await _key(app, KEY_ESCAPE)
	_expect(app.screen == "main", "Escape must leave Highscores.")
	await _key(app, KEY_TAB)
	await _key(app, KEY_TAB)
	_expect(app.menus.action_buttons["settings"].has_focus(), "Tab must reach Settings.")
	await _key(app, KEY_SPACE, 32)
	_expect(app.screen == "settings", "Space must activate the focused Settings button.")
	await _key(app, KEY_ESCAPE)
	_expect(app.screen == "main", "Escape must leave Settings.")
	await _key(app, KEY_TAB, 0, true)
	_expect(app.menus.action_buttons["quit"].has_focus(), "Shift+Tab must wrap focus backward.")
	await _dispose(app)


func test_native_mouse_menu_navigation() -> void:
	var app = await _new_app()
	await _click(app, "scores")
	_expect(app.screen == "highscores", "A native mouse click must open Highscores.")
	await _click(app, "main")
	_expect(app.screen == "main", "A mouse click must return to the main menu.")
	await _click(app, "settings")
	_expect(app.screen == "settings", "A mouse click must open Settings.")
	await _click(app, "hard")
	_expect(app.difficulty == "hard", "A mouse click must select Hard.")
	await _click(app, "main")
	await _click(app, "play")
	_expect(app.screen == "playing", "A mouse click must start a round.")
	await _dispose(app)


func test_all_screens_have_visible_in_bounds_buttons() -> void:
	var app = await _new_app()
	_check_buttons(app, ["play", "scores", "settings", "quit"])
	app.activate("settings")
	await _settle()
	_check_buttons(app, ["easy", "normal", "hard", "main"])
	app.activate("main")
	app.activate("scores")
	await _settle()
	_check_buttons(app, ["main"])
	app.activate("main")
	app.activate("play")
	await _settle()
	_check_buttons(app, [])
	_expect(app.board_view.visible, "The playing screen must show the board.")
	app._on_pause()
	await _settle()
	_check_buttons(app, ["resume", "restart", "main"])
	app.activate("resume")
	await _finish_round(app)
	_check_buttons(app, ["save", "restart", "main"])
	_expect(app.menus.name_input != null, "Game Over must expose its native name field.")
	if app.menus.name_input != null:
		_expect(Rect2(0, 0, 736, 720).encloses(app.menus.name_input.get_global_rect()),
			"The name field must fit inside the canvas.")
	await _dispose(app)


func test_all_eight_direction_key_mappings() -> void:
	for pair in [[KEY_UP, Vector2i.UP], [KEY_W, Vector2i.UP],
		[KEY_RIGHT, Vector2i.RIGHT], [KEY_D, Vector2i.RIGHT],
		[KEY_DOWN, Vector2i.DOWN], [KEY_S, Vector2i.DOWN],
		[KEY_LEFT, Vector2i.LEFT], [KEY_A, Vector2i.LEFT]]:
		_expect(Router.direction_for_key(pair[0]) == pair[1], "Wrong mapping for key %d." % pair[0])
	_expect(Router.direction_for_key(KEY_SPACE) == Vector2i.ZERO, "Unmapped keys must have no direction.")


func test_native_keyboard_changes_all_four_directions() -> void:
	var app = await _new_app()
	for pair in [[KEY_UP, Vector2i.UP], [KEY_W, Vector2i.UP],
		[KEY_RIGHT, Vector2i.RIGHT], [KEY_D, Vector2i.RIGHT],
		[KEY_DOWN, Vector2i.DOWN], [KEY_S, Vector2i.DOWN],
		[KEY_LEFT, Vector2i.LEFT], [KEY_A, Vector2i.LEFT]]:
		app._start_round()
		var requested: Vector2i = pair[1]
		var initial: Vector2i = Vector2i.UP if requested.x != 0 else Vector2i.RIGHT
		var head := Vector2i(12, 10)
		app.rules.snake.cells.assign([head, head - initial, head - initial * 2])
		app.rules.snake.direction = initial
		app.rules.food = Vector2i.ZERO
		await _settle()
		await _key(app, pair[0])
		app.advance(app.step_seconds())
		_expect(app.rules.snake.cells[0] == head + requested,
			"Viewport key %d must reach the rules through the input router." % pair[0])
	await _dispose(app)


func test_difficulty_changes_step_thresholds() -> void:
	var app = await _new_app()
	for choice in [["easy", 0.18], ["normal", 0.12], ["hard", 0.075]]:
		app.activate("settings")
		app.activate(choice[0])
		_expect(is_equal_approx(app.step_seconds(), choice[1]), "Wrong step interval for " + choice[0])
		app.activate("main")
		app.activate("play")
		app.rules.food = Vector2i.ZERO
		var head: Vector2i = app.rules.snake.cells[0]
		app.advance(app.step_seconds() - 0.001)
		_expect(app.rules.snake.cells[0] == head, "A partial interval must not move the snake.")
		app.advance(0.0011)
		_expect(app.rules.snake.cells[0] == head + Vector2i.RIGHT,
			"Crossing the selected interval must cause one step.")
		app._on_pause()
		app.activate("main")
	await _dispose(app)


func test_rapid_native_turns_cannot_reverse() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	var head: Vector2i = app.rules.snake.cells[0]
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	await _key(app, KEY_DOWN)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells[0] == head + Vector2i.UP,
		"Only the first native key turn may affect the current step.")
	await _key(app, KEY_LEFT)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells[0] == head + Vector2i.UP + Vector2i.LEFT,
		"The following movement interval must accept another direction.")
	await _dispose(app)


func test_collisions_open_game_over() -> void:
	var app = await _new_app()
	await _finish_round(app, 4)
	_expect(app.screen == "game_over" and app.rules.phase == Rules.Phase.GAME_OVER,
		"A wall collision must open Game Over.")
	_expect(int(app.context()["score"]) == 4, "Game Over must expose the reached score.")
	app.activate("restart")
	app.rules.snake.cells.assign([Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4),
		Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 3)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app._on_direction(Vector2i.DOWN)
	app.advance(app.step_seconds())
	_expect(app.screen == "game_over", "A body collision must also open Game Over.")
	await _dispose(app)


func test_focus_pause_and_resume_preserve_position() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	app.advance(app.step_seconds() * 0.5)
	app.board_view.present(app.rules, 0.5)
	app.get_window().focus_exited.emit()
	_expect(app.screen == "pause" and app.rules.phase == Rules.Phase.PAUSED,
		"The native window focus signal must pause a running round.")
	var cells: Array = app.rules.snake.cells.duplicate()
	app.advance(10.0)
	_expect(app.rules.snake.cells == cells, "Focus pause must freeze movement.")
	app.activate("resume")
	app.board_view.present(app.rules, 0.0)
	_expect(app.screen == "playing", "Resume must return to the playing screen.")
	_expect(app.board_view.visual_positions(0.0) == app.board_view.visual_positions(1.0),
		"Resume must reset interpolation history and avoid jumping backward.")
	_expect(app.rules.snake.cells == cells, "Resuming alone must not move the logical snake.")
	await _dispose(app)


func test_pause_resume_restart_and_main_menu() -> void:
	var app = await _new_app()
	app.activate("play")
	await _key(app, KEY_P, 112)
	_expect(app.screen == "pause", "P must pause a running round.")
	await _key(app, KEY_ESCAPE)
	_expect(app.screen == "playing", "Escape must resume a paused round.")
	app.rules.score = 9
	app._on_pause()
	await _settle()
	app.menus.action_buttons["restart"].pressed.emit()
	_expect(app.screen == "playing" and app.rules.score == 0 and app.rules.snake.cells.size() == 3,
		"The native pause Restart button must reset the round.")
	app._on_pause()
	await _settle()
	app.menus.action_buttons["main"].pressed.emit()
	_expect(app.screen == "main" and app.rules.phase == Rules.Phase.MENU,
		"The native pause Main Menu button must end the active round.")
	await _dispose(app)


func test_invalid_names_show_error_without_saving() -> void:
	var app = await _new_app()
	await _finish_round(app)
	for invalid in ["", "   ", "Bad!Name", "bad\tname"]:
		_set_name(app, invalid)
		app.menus.action_buttons["save"].pressed.emit()
		_expect(not app.saved and app.message_error and not app.message.is_empty(),
			"Invalid name must report an error without marking the round saved.")
		_expect(app.store.top_scores().is_empty(), "Invalid name must not create a database row.")
		await _settle()
	await _dispose(app)


func test_native_name_typing_consumes_game_keys() -> void:
	var app = await _new_app()
	await _finish_round(app)
	_expect(app.menus.name_input.has_focus(), "The name field must initially have focus.")
	for character in "pwasd ":
		await _key(app, character.to_upper().unicode_at(0), character.unicode_at(0))
	_expect(app.player_name == "pwasd ", "Native text events must enter P/WASD/space into the name.")
	_expect(app.screen == "game_over" and app.rules.phase == Rules.Phase.GAME_OVER,
		"Name typing must neither pause nor move the finished game.")
	_expect(not app.saved, "Typing a space must not activate a save button.")
	for _index in range(20):
		await _key(app, KEY_X, 120)
	_expect(app.menus.name_input.text.length() == 16, "The native field must enforce its 16-character limit.")
	await _dispose(app)


func test_enter_saves_unicode_name_only_once() -> void:
	var app = await _new_app()
	await _finish_round(app, 7)
	_set_name(app, "  Sílvan-2  ")
	await _key(app, KEY_ENTER)
	_expect(app.saved and not app.message_error, "Enter in the name field must save a valid Unicode name.")
	var scores: Array = app.store.top_scores()
	_expect(scores.size() == 1, "Submitting a round must insert exactly one row.")
	if scores.size() == 1:
		_expect(scores[0]["name"] == "Sílvan-2" and int(scores[0]["score"]) == 7,
			"Storage must retain the trimmed Unicode name and actual score.")
	_expect(app.record == 7 and int(app.context()["record"]) == 7, "Saving must refresh the record.")
	_expect(app.menus.action_buttons["save"].disabled and not app.menus.name_input.editable,
		"A saved round must lock its save button and name field.")
	app.activate("save")
	app.activate("save")
	_expect(app.store.top_scores().size() == 1, "Repeated save events must not duplicate a round.")
	await _dispose(app)


func test_leaving_without_saving_discards_score() -> void:
	var app = await _new_app()
	await _finish_round(app, 5)
	_set_name(app, "Unsaved")
	app.activate("restart")
	_expect(app.rules.score == 0 and not app.saved, "Restart must start an unsaved fresh round.")
	await _finish_round(app, 6)
	app.activate("main")
	app.activate("scores")
	_expect(app.entries.is_empty() and app.record == 0,
		"Leaving or restarting without Save must not persist either score.")
	await _dispose(app)


func test_score_and_record_survive_new_scene() -> void:
	var path: String = _new_path()
	var first = await _new_app(path)
	await _finish_round(first, 11)
	_set_name(first, "Fixture Player")
	first.activate("save")
	_expect(first.saved, "The first scene must save its real SQLite fixture.")
	await _dispose(first)
	var second = await _new_app(path)
	_expect(second.record == 11, "A new scene must load the previous record from SQLite.")
	second.activate("scores")
	_expect(second.entries.size() == 1, "A new scene must load its saved leaderboard row.")
	if second.entries.size() == 1:
		_expect(second.entries[0]["name"] == "Fixture Player", "The saved player name must survive.")
	second.activate("main")
	second.activate("play")
	_expect(int(second.context()["record"]) == 11, "The playing HUD context must expose the saved record.")
	await _dispose(second)


func test_database_error_keeps_game_playable() -> void:
	var path: String = _new_path()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_expect(false, "Could not create the deliberate corrupt-database fixture.")
		return
	file.store_string("Deliberately invalid SQLite test fixture.")
	file.close()
	var app = await _new_app(path)
	_expect(not app.database_error.is_empty() and int(app.context()["record"]) == -1,
		"Database failure must show an unavailable record and a readable warning.")
	app.activate("scores")
	_expect(app.screen == "highscores" and app.entries.is_empty(), "A failed leaderboard must still open safely.")
	app.activate("main")
	app.activate("play")
	_expect(app.screen == "playing", "A corrupt database must not block starting a round.")
	await _finish_round(app)
	_set_name(app, "Valid Name")
	app.activate("save")
	_expect(not app.saved and app.message_error, "A failed save must stay retryable and report the error.")
	await _dispose(app)


func test_inactive_events_and_stale_actions_are_ignored() -> void:
	var app = await _new_app()
	var before: Array = app.rules.snake.cells.duplicate()
	app._on_direction(Vector2i.UP)
	app._on_pause()
	app.activate("save")
	app.advance(5.0)
	_expect(app.screen == "main" and app.rules.snake.cells == before,
		"Gameplay and stale save actions must not change the main menu.")
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	var release := InputEventKey.new()
	release.keycode = KEY_UP
	release.pressed = false
	app.get_viewport().push_input(release, true)
	var repeated := InputEventKey.new()
	repeated.keycode = KEY_DOWN
	repeated.pressed = true
	repeated.echo = true
	app.get_viewport().push_input(repeated, true)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.RIGHT,
		"Release and auto-repeat key events must not change direction.")
	app.activate("restart")
	_expect(app.screen == "playing" and app.rules.snake.cells[0] == before[0] + Vector2i.RIGHT,
		"A stale menu Restart event must be rejected while playing.")
	await _dispose(app)


func test_elapsed_time_is_bounded_and_reset() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	var head: Vector2i = app.rules.snake.cells[0]
	app.advance(-10.0)
	_expect(app.rules.snake.cells[0] == head and is_zero_approx(app.elapsed),
		"Negative elapsed time must not reverse or accumulate movement.")
	app.advance(100.0)
	_expect(app.rules.snake.cells[0] == head + Vector2i.RIGHT,
		"A huge frame delta must be capped to one grid step.")
	app.advance(app.step_seconds() * 0.8)
	app._on_pause()
	app.advance(100.0)
	app.activate("resume")
	app.advance(app.step_seconds() * 0.3)
	_expect(app.rules.snake.cells[0] == head + Vector2i.RIGHT,
		"Pause must discard the old partial movement interval.")
	await _dispose(app)


func test_interpolation_and_particles_do_not_change_rules() -> void:
	var app = await _new_app()
	app.activate("play")
	var before: Array = app.rules.snake.cells.duplicate()
	app.rules.food = before[0] + Vector2i.RIGHT
	app.board_view.reset_visuals(app.rules)
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4, "Eating must still follow grid rules.")
	_expect(not app.board_view.particles.is_empty(), "Eating must create presentation particles.")
	var zero: PackedVector2Array = app.board_view.visual_positions(0.0)
	var full: PackedVector2Array = app.board_view.visual_positions(1.0)
	_expect(is_equal_approx(zero[0].distance_to(full[0]), 28.0),
		"A movement interpolation must span exactly one cell.")
	_expect(zero[-1] == zero[-2], "A growing tail must start from the old tail, not the head.")
	var cells: Array = app.rules.snake.cells.duplicate()
	for _index in range(20):
		app.board_view._emit_sparks(Vector2(200, 200))
	_expect(app.board_view.particles.size() <= 80, "Particle allocation must stay bounded.")
	app.board_view.present(app.rules, 2.0)
	app.board_view._process(2.0)
	_expect(app.board_view.particles.is_empty(), "Expired particles must be removed.")
	_expect(app.rules.snake.cells == cells and app.rules.score == 1,
		"Interpolation and particle updates must not mutate game rules.")
	await _dispose(app)
