extends RefCounted
## Native scene integration tests. Uses only disposable user://tests files.
## No operating-system keyboard, human play test or screenshot is implied.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Router = preload("res://scripts/input/input_router.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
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
		"test_native_queue_works_immediately_before_fast_steps",
		"test_death_animation_locks_input_until_finished",
		"test_restart_cancels_old_death_callback_and_feedback",
		"test_native_appearance_selection_and_keyboard_focus",
		"test_appearance_survives_new_scene",
		"test_unknown_appearance_actions_are_ignored",
		"test_preferences_error_keeps_preview_and_game_playable",
		"test_all_appearance_combinations_preserve_rules",
		"test_score_feedback_pauses_and_resumes",
		"test_color_presets_and_custom_color_survive_reload",
		"test_color_picker_preview_keeps_popup_control_alive",
		"test_invalid_colors_and_stale_color_events_are_ignored",
		"test_pending_color_commits_on_leaving_settings",
		"test_environment_uses_unchanged_board_coordinates",
		"test_background_animation_toggle_persists_and_preserves_game",
		"test_background_animation_actions_are_ignored_outside_settings",
		"test_mouse_actions_follow_cell_aligned_resize",
		"test_floor_and_environment_share_interrupted_transition",
		"test_skin_gallery_all_cards_mouse_and_keyboard",
		"test_skin_gallery_navigation_and_resize",
		"test_skin_effects_persist_independently",
		"test_skin_effects_stale_actions_and_error_recovery",
		"test_themed_selection_retains_custom_color_and_scores",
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


func _new_path(extension: String = "sqlite3") -> String:
	_sequence += 1
	var path: String = "user://tests/app_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app(path: String = "", appearance_path: String = ""):
	var app = MainScene.instantiate()
	app.database_path = _new_path() if path.is_empty() else path
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.preferences_path = _new_path("cfg") if appearance_path.is_empty() else appearance_path
	app.death_duration = 0.05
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
	var center: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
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
	_trigger_collision(app, score)
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "game_over", "The native death tween must finish and open Game Over.")


func _trigger_collision(app, score: int = 3) -> void:
	if app.screen == "main":
		app.activate("play")
	app.rules.clear_turns()
	var last_column: int = app.rules.board.columns - 1
	app.rules.snake.cells.assign([Vector2i(last_column, 10), Vector2i(last_column - 1, 10), Vector2i(last_column - 2, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app.rules.score = score
	app.elapsed = 0.0
	app.advance(app.step_seconds())


func _set_name(app, value: String) -> void:
	var field: LineEdit = app.menus.name_input
	field.text = value
	field.text_changed.emit(field.text)


func _check_buttons(app, expected: Array) -> void:
	# ROUND_TEST_TOOLS: remove this allowance with the temporary helper.
	if app.screen == "main" and preload("res://scripts/dev/round_test_tools.gd").ENABLED:
		expected = expected + ["test_round_picker"]
	var canvas: Rect2 = app.menus.get_global_rect()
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


func _settings_actions() -> Array:
	var actions: Array = ["easy", "normal", "hard", "extreme", "main", "background_animations", "skin_effects", "skins", "graphics", "audio"]
	for identifier in Catalog.BACKGROUND_IDS:
		actions.append("background:" + identifier)
	for identifier in Catalog.COLOR_PRESET_IDS:
		actions.append("color:" + identifier)
	return actions


func test_scene_starts_with_main_menu() -> void:
	var app = await _new_app()
	_expect(app.screen == "main" and app.rules.phase == Rules.Phase.MENU,
		"A loaded scene must start in the main menu.")
	_expect(app.database_error.is_empty(), "The isolated SQLite fixture must open.")
	_expect(app.record == 0 and app.entries.is_empty(), "A new fixture must have no scores.")
	_expect(not app.board_view.visible, "The game board must be hidden on the main menu.")
	_expect(app.menus.action_buttons["play"].has_focus(), "Play must initially receive focus.")
	_check_buttons(app, ["play", "scores", "settings", "sandbox:open", "modes", "quit"])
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
	_check_buttons(app, ["play", "scores", "settings", "sandbox:open", "modes", "quit"])
	app.activate("settings")
	await _settle()
	_check_buttons(app, _settings_actions())
	_expect(app.menus.color_picker != null and app.menus.color_picker.focus_mode == Control.FOCUS_ALL,
		"The custom color picker must be keyboard focusable.")
	_expect(app.menus.get_global_rect().encloses(app.menus.color_picker.get_global_rect()),
		"The color picker must fit inside the settings screen.")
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
	_check_buttons(app, ["resume", "audio", "restart", "main"])
	app.activate("resume")
	await _finish_round(app)
	_check_buttons(app, ["save", "restart", "main"])
	_expect(app.menus.name_input != null, "Game Over must expose its native name field.")
	if app.menus.name_input != null:
		_expect(app.menus.get_global_rect().encloses(app.menus.name_input.get_global_rect()),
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
	await _key(app, KEY_S, 115)
	_expect(app.rules.queued_turns() == [Vector2i.UP], "A reversal of queued Up must be rejected.")
	await _key(app, KEY_A, 97)
	await _key(app, KEY_DOWN)
	await _key(app, KEY_D, 100)
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN],
		"Mixed WASD/arrows must fill three slots and ignore the fourth legal turn.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells[0] == head + Vector2i.UP,
		"Only the first native key turn may affect the current step.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells[0] == head + Vector2i.UP + Vector2i.LEFT,
		"The following movement interval must accept another direction.")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == head + Vector2i.LEFT and app.rules.snake.direction == Vector2i.DOWN,
		"The third previously buffered turn must run on the third step.")
	_expect(app.rules.queued_turns().is_empty() and app.screen == "playing",
		"A legal three-turn sequence must finish with an empty queue and a live snake.")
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
	_expect(app.screen == "dying", "Body collision must enter the death animation first.")
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "game_over", "A body collision must also open Game Over.")
	await _dispose(app)


func test_focus_pause_and_resume_preserve_position() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	app.advance(app.step_seconds() * 0.5)
	app.board_view.present(app.rules, 0.5)
	var before_positions: PackedVector2Array = app.board_view.visual_positions()
	var before_elapsed: float = app.elapsed
	app._on_direction(Vector2i.UP)
	app.get_window().focus_exited.emit()
	_expect(app.screen == "pause" and app.rules.phase == Rules.Phase.PAUSED,
		"The native window focus signal must pause a running round.")
	var cells: Array = app.rules.snake.cells.duplicate()
	app.advance(10.0)
	await _tree.create_timer(0.08).timeout
	_expect(app.rules.snake.cells == cells, "Focus pause must freeze movement.")
	_expect(is_equal_approx(app.elapsed, before_elapsed), "Pause must preserve the partial movement interval.")
	_expect(app.board_view.visual_positions() == before_positions, "Visual interpolation must not drift while paused.")
	_expect(app.rules.queued_turns().is_empty(), "Focus pause must discard buffered turns.")
	app.activate("resume")
	await _settle()
	_expect(app.screen == "playing", "Resume must return to the playing screen.")
	_expect(app.board_view.visual_positions() == before_positions,
		"Resume must continue from the exact frozen interpolation position.")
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
	_expect(app.rules.queued_turns().is_empty(), "Returning to the main menu must discard queued turns.")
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
	_expect(app.rules.snake.cells[0] == head + Vector2i.RIGHT * 2,
		"Resume must preserve the old partial interval and complete the next step normally.")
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
	_expect(is_equal_approx(zero[0].distance_to(full[0]), app.board_view.CELL_SIZE),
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


func test_native_queue_works_immediately_before_fast_steps() -> void:
	var app = await _new_app()
	for interval in [["easy", 0.18], ["normal", 0.12], ["hard", 0.075]]:
		app.difficulty = interval[0]
		app._start_round()
		app.rules.food = Vector2i.ZERO
		var head: Vector2i = app.rules.snake.head
		app.advance(float(interval[1]) - 0.0001)
		await _key(app, KEY_W, 119)
		await _key(app, KEY_LEFT)
		await _key(app, KEY_S, 115)
		_expect(app.rules.snake.head == head, "Collecting near-boundary inputs must not move early.")
		app.advance(0.0002)
		_expect(app.rules.snake.head == head + Vector2i.UP, "The next regular step must use queued Up.")
		app.advance(float(interval[1]))
		_expect(app.rules.snake.head == head + Vector2i.UP + Vector2i.LEFT,
			"The following regular step must use queued Left at every speed.")
		app.advance(float(interval[1]))
		_expect(app.rules.snake.head == head + Vector2i.LEFT,
			"The third regular step must use queued Down at every speed.")
		_expect(app.rules.queued_turns().is_empty() and app.screen == "playing",
			"Animation phase and speed must not lose valid future inputs.")
	await _dispose(app)


func test_death_animation_locks_input_until_finished() -> void:
	var app = await _new_app()
	app.death_duration = 0.12
	var completion_count: Array[int] = [0]
	app.board_view.death_finished.connect(func() -> void: completion_count[0] += 1)
	_trigger_collision(app, 8)
	var cells: Array = app.rules.snake.cells.duplicate()
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER,
		"A collision must stop the logical round before showing the score form.")
	_expect(not app.router.playing and not app.router.paused, "Death must disable gameplay inputs.")
	_expect(app.menus.action_buttons.is_empty() and app.menus.name_input == null,
		"Death must not expose clickable menu actions or a score form yet.")
	for action in ["save", "restart", "main", "play", "resume"]:
		app.activate(action)
	app._on_direction(Vector2i.UP)
	app._on_pause()
	app._on_back()
	app.advance(100.0)
	_expect(app.screen == "dying" and app.rules.snake.cells == cells,
		"Stale actions, input and elapsed time must not interrupt death or move the body.")
	_expect(app.rules.queued_turns().is_empty() and app.store.top_scores().is_empty(),
		"Death must not accept turns or automatically save a score.")
	await _tree.create_timer(0.03).timeout
	_expect(app.screen == "dying", "The adjustable death duration must delay Game Over.")
	await _tree.create_timer(0.15).timeout
	await _settle()
	_expect(app.screen == "game_over" and completion_count[0] == 1,
		"Exactly one native completion must open Game Over after the animation.")
	_expect(app.rules.snake.cells == cells and app.rules.score == 8,
		"Death presentation must not mutate the stopped body or score.")
	_set_name(app, "Animation Test")
	app.activate("save")
	app.board_view.death_finished.emit()
	app.activate("save")
	_expect(app.store.top_scores().size() == 1, "Duplicate finish/save events must not duplicate highscores.")
	await _dispose(app)


func test_restart_cancels_old_death_callback_and_feedback() -> void:
	var app = await _new_app()
	app.death_duration = 0.14
	_trigger_collision(app)
	# An explicit programmatic restart tests cleanup even if a future navigation
	# path abandons a still-running tween. Normal death-menu input stays locked.
	app._start_round()
	var initial_cells: Array = app.rules.snake.cells.duplicate()
	await _tree.create_timer(0.20).timeout
	app.board_view.death_finished.emit()
	_expect(app.screen == "playing" and app.rules.phase == Rules.Phase.RUNNING,
		"A cancelled or stale death callback must not end a restarted round.")
	_expect(app.rules.snake.cells == initial_cells and app.rules.score == 0 and not app.saved,
		"Restart must retain a clean initial body, score and save state.")
	_expect(app.rules.queued_turns().is_empty() and app.board_view.particles.is_empty(),
		"Restart must remove queued turns and particles from the old round.")
	_expect(not app.board_view.is_dying() and app.board_view.food_ghosts.is_empty()
		and app.board_view.growth_effects.is_empty(),
		"Restart must also remove death, disappearing-food and growth presentation states.")
	_expect(is_zero_approx(app.menus.score_feedback), "Restart must reset the old score pulse.")
	await _finish_round(app)
	app.activate("restart")
	_expect(app.screen == "playing" and app.rules.score == 0,
		"The actual Game Over Restart action must also create a clean new round.")
	await _dispose(app)


func test_native_appearance_selection_and_keyboard_focus() -> void:
	var app = await _new_app()
	await _click(app, "skins")
	await _click(app, "skin:arctic")
	_expect(app.skin_id == "arctic", "Native mouse selection must change the skin immediately.")
	_expect(app.menus.action_buttons["skin:arctic"].has_focus(),
		"Rebuilding the gallery must preserve the selected button's keyboard focus.")
	app.menus.action_buttons["skin:ember"].grab_focus()
	await _key(app, KEY_ENTER)
	_expect(app.skin_id == "ember", "Native Enter must select the focused skin.")
	await _click(app, "skins:worlds")
	await _click(app, "background:starlight")
	_expect(app.background_id == "starlight", "Native mouse selection must change the background.")
	app.menus.action_buttons["background:dusk"].grab_focus()
	await _key(app, KEY_SPACE, 32)
	_expect(app.background_id == "dusk", "Native Space must select the focused background.")
	_expect(app.context()["skin_id"] == "ember" and app.context()["background_id"] == "dusk",
		"Preview context must reflect both current selections.")
	_expect(app.preferences_error.is_empty(), "Valid isolated selections must save without an error.")
	await _dispose(app)


func test_appearance_survives_new_scene() -> void:
	var database_path: String = _new_path()
	var appearance_path: String = _new_path("cfg")
	var first = await _new_app(database_path, appearance_path)
	first.activate("skins")
	first.activate("skin:ember")
	first.activate("background:starlight")
	_expect(FileAccess.file_exists(appearance_path), "Selections must create an actual ConfigFile.")
	await _dispose(first)
	var second = await _new_app(database_path, appearance_path)
	_expect(second.skin_id == "ember" and second.background_id == "starlight",
		"A new scene must load the last chosen skin and background.")
	_expect(second.rules.score == 0 and second.difficulty == "normal",
		"Cosmetic persistence must not import scores or change difficulty.")
	await _dispose(second)


func test_unknown_appearance_actions_are_ignored() -> void:
	var app = await _new_app()
	app.activate("skins")
	app.activate("skin:arctic")
	app.activate("background:dusk")
	for action in ["skin:missing", "background:missing", "skin:", "background:"]:
		app.activate(action)
		_expect(app.skin_id == "arctic" and app.background_id == "dusk",
			"Unknown IDs must not replace valid current selections.")
	app.activate("main")
	app.activate("skin:ember")
	app.activate("background:classic")
	_expect(app.skin_id == "arctic" and app.background_id == "dusk",
		"Stale Settings actions must be rejected outside Skins.")
	await _dispose(app)


func test_preferences_error_keeps_preview_and_game_playable() -> void:
	var appearance_path: String = _new_path("cfg")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(appearance_path).get_base_dir())
	var file := FileAccess.open(appearance_path, FileAccess.WRITE)
	if file == null:
		_expect(false, "Could not create the deliberately malformed preference fixture.")
		return
	file.store_string("[appearance\nDeliberately invalid ConfigFile fixture.")
	file.close()
	var original_hash: String = FileAccess.get_sha256(appearance_path)
	var app = await _new_app("", appearance_path)
	_expect(not app.preferences_error.is_empty(), "A malformed selection file must report a readable error.")
	_expect(app.skin_id == "classic" and app.background_id == "classic", "Malformed preferences must fall back safely.")
	app.activate("skins")
	app.activate("skin:ember")
	app.activate("background:dusk")
	_expect(app.skin_id == "ember" and app.background_id == "dusk",
		"A save error must still permit an immediate session-only preview.")
	_expect(not app.preferences_error.is_empty() and FileAccess.get_sha256(appearance_path) == original_hash,
		"A malformed existing file must remain unchanged and its warning must remain visible.")
	app.activate("main")
	app.activate("play")
	var head: Vector2i = app.rules.snake.head
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	_expect(app.screen == "playing" and app.rules.snake.head == head + Vector2i.RIGHT,
		"A cosmetic persistence error must not block normal gameplay.")
	await _dispose(app)


func test_all_appearance_combinations_preserve_rules() -> void:
	var app = await _new_app()
	for skin in Catalog.SKIN_IDS:
		for background in Catalog.BACKGROUND_IDS:
			app._main_menu()
			app.activate("skins")
			app.activate("skin:" + skin)
			app.activate("background:" + background)
			app.activate("main")
			app.activate("play")
			var initial: Array = app.rules.snake.cells.duplicate()
			app.rules.food = app.rules.snake.head + Vector2i.RIGHT
			app.advance(app.step_seconds())
			_expect(app.rules.snake.cells.size() == 4 and app.rules.score == 1,
				"Every skin/background pair must preserve immediate growth and exactly one point.")
			_expect(app.rules.snake.head == initial[0] + Vector2i.RIGHT and app.screen == "playing",
				"Cosmetic selection must not change grid movement or collision outcomes.")
			_expect(is_equal_approx(app.step_seconds(), 0.12), "Cosmetics must not change speed.")
	await _dispose(app)


func test_score_feedback_pauses_and_resumes() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	app.advance(app.step_seconds())
	await _tree.process_frame
	app._on_pause()
	var pulse: float = app.menus.score_feedback
	var particles: Array = app.board_view.particles.duplicate(true)
	await _tree.create_timer(0.08).timeout
	_expect(is_equal_approx(app.menus.score_feedback, pulse), "Score feedback must remain frozen while paused.")
	_expect(app.board_view.particles == particles, "Eating particles must remain frozen while paused.")
	app.activate("resume")
	await _tree.create_timer(0.60).timeout
	_expect(is_zero_approx(app.menus.score_feedback), "Resumed score feedback must finish normally.")
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4,
		"Paused/resumed feedback must not award duplicate points or growth.")
	await _dispose(app)


func test_color_presets_and_custom_color_survive_reload() -> void:
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app("", appearance_path)
	app.activate("skins")
	app.activate("skins:color")
	for identifier in Catalog.COLOR_PRESET_IDS:
		app.activate("color:" + identifier)
		var expected: Color = Catalog.COLOR_PRESETS[identifier]["color"]
		_expect(app.snake_color.is_equal_approx(expected), "Preset must reach the controller: " + identifier)
		_expect(app.board_view.snake_color.is_equal_approx(expected), "Preset must reach the live snake renderer.")
	app.activate("skin:floral")
	app.activate("background:paper")
	var chosen := Color("de214c")
	app.menus.snake_color_changed.emit(chosen)
	app.menus.snake_color_committed.emit()
	await _dispose(app)
	var second = await _new_app("", appearance_path)
	_expect(second.snake_color.is_equal_approx(chosen), "Custom color must survive a fresh main-scene instance.")
	_expect(second.skin_id == "floral" and second.background_id == "paper", "Pattern and background must survive alongside the custom color.")
	await _dispose(second)


func test_color_picker_preview_keeps_popup_control_alive() -> void:
	var app = await _new_app()
	app.activate("skins")
	app.activate("skins:color")
	await _settle()
	var picker: ColorPickerButton = app.menus.color_picker
	var identity: int = picker.get_instance_id()
	var original_score: int = app.rules.score
	var original_cells: Array = app.rules.snake.cells.duplicate()
	# Open the actual native popup, then emit the native ColorPickerButton signal.
	picker.get_popup().popup_centered()
	await _settle()
	_expect(picker.get_popup().visible, "The real native color popup must open.")
	for chosen in [Color("ce3651"), Color("4269b0"), Color("bd8841")]:
		picker.color = chosen
		picker.color_changed.emit(chosen)
		await _tree.process_frame
		_expect(is_instance_valid(picker) and app.menus.color_picker.get_instance_id() == identity,
			"Dragging color must not rebuild/free its active native picker.")
		_expect(app.snake_color.is_equal_approx(chosen), "Color changes must update the live preview.")
	_expect(not picker.edit_alpha, "The snake color picker must hide transparency controls.")
	_expect(app.rules.score == original_score and app.rules.snake.cells == original_cells,
		"Preview colors cannot alter rules, position or score.")
	picker.get_popup().hide()
	await _settle()
	_expect(not app._color_preview_dirty and app.preferences_error.is_empty(), "Closing the picker must commit the latest color.")
	await _dispose(app)


func test_invalid_colors_and_stale_color_events_are_ignored() -> void:
	var app = await _new_app()
	var original: Color = app.snake_color
	app.menus.snake_color_changed.emit(Color("ff0000"))
	app.activate("color:red")
	_expect(app.snake_color == original, "Color events outside Skins must be ignored.")
	app.activate("skins")
	app.activate("skins:color")
	app.activate("color:missing")
	app.menus.snake_color_changed.emit(Color(INF, 0, 0))
	_expect(app.snake_color == original, "Invalid values and unknown preset IDs cannot change appearance.")
	await _dispose(app)


func test_pending_color_commits_on_leaving_settings() -> void:
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app("", appearance_path)
	app.activate("skins")
	app.activate("skins:color")
	var chosen := Color("5a2b8e")
	app.menus.snake_color_changed.emit(chosen)
	app.activate("main")
	_expect(not app._color_preview_dirty and app.screen == "main", "Leaving Skins must flush pending selection.")
	await _dispose(app)
	var restored = await _new_app("", appearance_path)
	_expect(restored.snake_color.is_equal_approx(chosen), "Unclosed picker selection must survive leaving Skins.")
	await _dispose(restored)


func test_environment_uses_unchanged_board_coordinates() -> void:
	var app = await _new_app()
	_expect(app.board_view.BOARD_RECT == Rect2(120, 120, 1680, 840),
		"Environment layout must use the exact source-image raster bounds.")
	_expect(app.board_view.CELL_SIZE == 42.0 and app.rules.board.columns == 40
		and app.rules.board.rows == 20, "The board must use 40 by 20 square cells of 42 source pixels.")
	_expect(app.board_view.get_global_transform_with_canvas().is_equal_approx(app.menus.get_global_transform_with_canvas())
		and app.menus.size.x >= 736.0 and app.menus.size.y >= 720.0,
		"Board and interface must share one physical transform and the menu root must contain centered overlays.")
	_expect(app.world_environment.get_parent() == app and app.world_environment.z_index < app.board_view.z_index,
		"Decorative environment must be an independent background layer, unaffected by snake death fading.")
	var before: Array = app.rules.snake.cells.duplicate()
	app.activate("skins")
	for identifier in Catalog.BACKGROUND_IDS:
		app.activate("background:" + identifier)
		_expect(app.board_view.BOARD_RECT == Rect2(120, 120, 1680, 840) and app.rules.snake.cells == before,
			"Selecting a world must never move or resize gameplay coordinates.")
	await _dispose(app)


func test_background_animation_toggle_persists_and_preserves_game() -> void:
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app("", appearance_path)
	app.activate("settings")
	await _settle()
	_expect(app.background_animations and app.context()["background_animations"],
		"New settings default to background animation enabled.")
	await _click(app, "background_animations")
	_expect(not app.background_animations and not app.preferences.background_animations,
		"A real native button click must disable and save decorative animations.")
	app.activate("main")
	app.activate("skins")
	app.activate("background:lagoon")
	app.activate("skin:floral")
	app.activate("skins:color")
	app.menus.snake_color_changed.emit(Color("dc284c"))
	app.menus.snake_color_committed.emit()
	await _settle()
	_expect(not app.preferences.background_animations,
		"Changing color, skin or world must preserve an explicitly disabled background setting.")
	app.activate("main")
	app.activate("play")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4,
		"Disabling background animation must preserve food, growth and scoring.")
	await _dispose(app)
	var second = await _new_app("", appearance_path)
	_expect(not second.background_animations and second.background_id == "lagoon"
		and second.skin_id == "floral" and second.snake_color.is_equal_approx(Color("dc284c")),
		"A fresh scene must load world, skin, color and animation state together.")
	second.activate("settings")
	await _settle()
	second.menus.action_buttons["background_animations"].grab_focus()
	await _key(second, KEY_ENTER)
	_expect(second.background_animations and second.preferences.background_animations,
		"Native keyboard activation must re-enable and persist animations.")
	await _dispose(second)


func test_background_animation_actions_are_ignored_outside_settings() -> void:
	var app = await _new_app()
	for current in ["main", "playing", "pause", "game_over", "highscores"]:
		app._open_screen(current)
		app.activate("background_animations")
		_expect(app.background_animations, "Stale animation-setting actions must be ignored on " + current)
	await _dispose(app)


func test_mouse_actions_follow_cell_aligned_resize() -> void:
	var app = await _new_app()
	var window: Window = app.get_window()
	var previous: Vector2i = window.size
	for dimensions in [Vector2i(640, 576), Vector2i(880, 792), Vector2i(1280, 720), Vector2i(768, 1024)]:
		window.size = dimensions
		await _settle()
		app._apply_display_layout()
		app._main_menu()
		await _settle()
		await _click(app, "settings")
		_expect(app.screen == "settings", "Physical mouse coordinates must open Settings after resize.")
		await _click(app, "background:lagoon")
		_expect(app.background_id == "lagoon", "Native theme selection must follow the shared CanvasLayer transform.")
		await _click(app, "main")
		await _click(app, "play")
		_expect(app.screen == "playing", "Native Play must still work at each resized physical size.")
		var board_transform: Transform2D = app.board_view.get_global_transform_with_canvas()
		var head: Vector2 = board_transform * app.board_view._center(app.rules.snake.head)
		var geometry: Dictionary = Layout.responsive_geometry(Vector2i(window.get_visible_rect().size))
		var physical_board: Rect2 = geometry["physical_board"]
		var expected: Vector2 = physical_board.position + (Vector2(app.rules.snake.head) + Vector2(0.5, 0.5)) * float(geometry["cell_pixels"])
		_expect(head.is_equal_approx(expected), "The head centre must use the same responsive physical grid as enemies and food.")
	window.size = previous
	await _settle()
	await _dispose(app)


func test_floor_and_environment_share_interrupted_transition() -> void:
	var app = await _new_app()
	app.activate("skins")
	app.activate("skins:color")
	for identifier in ["garden", "dusk", "lagoon"]:
		app.activate("background:" + identifier)
		await _tree.create_timer(0.08).timeout
		var expected: Dictionary = app.world_environment.state_snapshot()["weights"]
		_expect(app.board_view._backdrop.theme_weights_snapshot() == expected,
			"The themed floor must receive every intermediate exterior transition weight.")
		app.menus.snake_color_changed.emit(Color("cf3456"))
		_expect(app.board_view._backdrop.theme_weights_snapshot() == expected,
			"A live color change during a fade must not jump the floor to the final theme.")
		app.activate("skin:floral")
		_expect(app.board_view._backdrop.theme_weights_snapshot() == expected,
			"Changing a skin during a fade must preserve the same floor mixture.")
	await _tree.create_timer(0.55).timeout
	_expect(app.board_view._backdrop.theme_weights_snapshot() == {"lagoon": 1.0},
		"The final selected floor must fully settle along with its exterior.")
	await _dispose(app)


func test_skin_gallery_all_cards_mouse_and_keyboard() -> void:
	var app = await _new_app()
	await _click(app, "skins")
	_expect(app.screen == "skins", "Main must open the dedicated gallery.")
	var actions: Array = ["main", "skins:gallery", "skins:worlds", "skins:color"]
	for identifier in Catalog.SKIN_IDS:
		actions.append("skin:" + identifier)
	_check_buttons(app, actions)
	for identifier in Catalog.SKIN_IDS:
		await _click(app, "skin:" + identifier)
		_expect(app.skin_id == identifier and app.screen == "skins", "Every gallery card must select immediately without leaving the gallery.")
		_expect(app.menus.action_buttons["skin:" + identifier].has_focus(), "A selected card must keep keyboard focus after rebuilding.")
	app.menus.action_buttons["skin:cyber"].grab_focus()
	await _key(app, KEY_ENTER)
	_expect(app.skin_id == "cyber", "Enter must activate a themed card.")
	await _key(app, KEY_RIGHT)
	_expect(app.menus.action_buttons["skin:jungle"].has_focus(), "Right must navigate the visible gallery grid.")
	await _key(app, KEY_SPACE, 32)
	_expect(app.skin_id == "jungle", "Space must select the focused themed card.")
	app.menus.action_buttons["skin:retro"].grab_focus()
	await _key(app, KEY_DOWN)
	_expect(app.menus.action_buttons["skin:jungle_comic"].has_focus(), "Down must follow the fourth gallery column into the second themed row.")
	await _key(app, KEY_DOWN)
	_expect(app.menus.action_buttons["skin:retro_comic"].has_focus(), "Down must reach the third row without skipping comic variants.")
	await _key(app, KEY_UP)
	_expect(app.menus.action_buttons["skin:jungle_comic"].has_focus(), "Up must return through the same four-column skin grid.")
	await _dispose(app)


func test_skin_gallery_navigation_and_resize() -> void:
	var app = await _new_app()
	var window: Window = app.get_window()
	var previous: Vector2i = window.size
	for physical in [Vector2i(640, 576), Vector2i(880, 792), Vector2i(1280, 720), Vector2i(768, 1024)]:
		window.size = physical
		await _settle()
		app._open_screen("main")
		await _click(app, "skins")
		await _click(app, "skin:coral")
		_expect(app.screen == "skins" and app.skin_id == "coral", "Gallery mouse coordinates must follow every display transform.")
		for button in app.menus.action_buttons.values():
			var physical_transform: Transform2D = window.get_final_transform() * button.get_global_transform_with_canvas()
			var rect := Rect2(physical_transform * Vector2.ZERO,
				button.size * Vector2(physical_transform.x.length(), physical_transform.y.length()))
			_expect(Rect2(Vector2.ZERO, Vector2(physical)).encloses(rect), "Every card must remain inside the physical window.")
		await _key(app, KEY_ESCAPE)
		_expect(app.screen == "main", "Escape returns to Main.")
	window.size = previous
	await _settle()
	await _dispose(app)


func test_skin_effects_persist_independently() -> void:
	var database_path: String = _new_path()
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app(database_path, appearance_path)
	app.activate("settings")
	app.activate("skin:galaxy")
	_expect(app.skin_effects and app.background_animations, "Both independent flags default to enabled.")
	await _click(app, "skin_effects")
	_expect(not app.skin_effects and not app.board_view.skin_effects_enabled and app.background_animations,
		"Skin toggle must affect only skin effects, not environment animations.")
	app.activate("background_animations")
	app.activate("skin:lava")
	app.activate("main")
	app.activate("skins")
	app.activate("background:dusk")
	app.activate("skins:color")
	app.activate("color:violet")
	await _settle()
	_expect(not app.skin_effects and not app.preferences.skin_effects, "Other cosmetic changes cannot reset disabled skin effects.")
	await _dispose(app)
	var second = await _new_app(database_path, appearance_path)
	_expect(second.skin_id == "lava" and second.background_id == "dusk" and not second.skin_effects and not second.background_animations,
		"A new scene must load the themed ID and both independent flags.")
	_expect(not second.board_view.skin_effects_enabled, "The renderer must receive the restored effects-off flag.")
	second.activate("settings")
	await _click(second, "skin_effects")
	_expect(second.skin_effects and not second.background_animations, "Skin effects may be reenabled without reenabling world animation.")
	await _dispose(second)


func test_skin_effects_stale_actions_and_error_recovery() -> void:
	var appearance_path: String = _new_path("cfg")
	_write_bad_preferences(appearance_path)
	var original: String = FileAccess.get_sha256(appearance_path)
	var app = await _new_app("", appearance_path)
	app.activate("skin_effects")
	_expect(app.skin_effects, "Stale skin toggle cannot run outside Settings.")
	app.activate("settings")
	await _click(app, "skin_effects")
	app.activate("main")
	app.activate("skins")
	await _click(app, "skin:cyber")
	app.activate("skin_effects")
	_expect(not app.skin_effects, "Gallery cannot process a stale Settings-only toggle.")
	_expect(app.skin_id == "cyber" and not app.preferences_error.is_empty() and FileAccess.get_sha256(appearance_path) == original,
		"An unreadable preference file must remain intact while session-only gallery selection works.")
	app.activate("main")
	app.activate("play")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4, "Preference errors and effects-off cannot prevent eating or growth.")
	await _dispose(app)


func _write_bad_preferences(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "Malformed preference fixture must be writable.")
	if file != null:
		file.store_string("[appearance\nInvalid isolated fixture.")
		file.close()


func test_themed_selection_retains_custom_color_and_scores() -> void:
	var database_path: String = _new_path()
	var appearance_path: String = _new_path("cfg")
	var app = await _new_app(database_path, appearance_path)
	_expect(app.store.save_score("Skin QA", 17), "An isolated highscore must save normally.")
	app.activate("skins")
	app.activate("skins:color")
	var chosen := Color("cd3165")
	app.menus.snake_color_changed.emit(chosen)
	app.activate("skins:gallery")
	for identifier in Catalog.THEMED_SKIN_IDS:
		app.activate("skin:" + identifier)
		_expect(app.snake_color.is_equal_approx(chosen), "Intrinsic skin palettes must not erase the user's custom color.")
	app.activate("skin:classic")
	_expect(app.board_view.skin["body"].is_equal_approx(chosen), "Returning to the solid skin restores the chosen color.")
	await _dispose(app)
	var second = await _new_app(database_path, appearance_path)
	_expect(second.snake_color.is_equal_approx(chosen) and second.skin_id == "classic", "The preserved custom color survives a new scene.")
	_expect(second.record == 17 and second.entries[0]["name"] == "Skin QA", "Skin selection cannot change persistent highscore content.")
	await _dispose(second)
