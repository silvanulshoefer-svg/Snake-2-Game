extends RefCounted
## Real ConfigFile/SQLite fixtures and synthetic native menu events only.
## No personal settings, highscore database or human testing is used.

const MainScene = preload("res://scenes/main.tscn")
const Store = preload("res://scripts/data/preferences_store.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Icon = preload("res://scripts/ui/apple_counter_icon.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _current: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var cases: Array[String] = [
		"test_default_mode_does_not_create_preferences",
		"test_legacy_preferences_remain_byte_identical",
		"test_mode_validation_rejects_unknown_and_wrong_types",
		"test_both_mode_values_round_trip_in_fresh_stores",
		"test_unknown_persisted_modes_fall_back_without_rewriting",
		"test_invalid_save_preserves_file_and_selection",
		"test_corrupt_config_cannot_be_overwritten",
		"test_changing_mode_preserves_appearance_and_unrelated_keys",
		"test_changing_appearance_retains_saved_mode",
		"test_reload_resets_previous_mode_to_default",
		"test_main_exposes_single_play_and_mode_banner",
		"test_native_banner_opens_mode_selection",
		"test_native_roguelike_card_selects_without_starting",
		"test_native_classic_card_controls_play",
		"test_keyboard_can_select_and_start_roguelike",
		"test_back_and_escape_preserve_selection",
		"test_settings_and_aborted_run_keep_selected_mode",
		"test_new_scene_restores_mode_without_starting_run",
		"test_stale_mode_actions_are_ignored_outside_selection",
		"test_unknown_mode_actions_leave_selection_unchanged",
		"test_failed_write_keeps_playable_session_selection",
		"test_corrupt_app_preferences_remain_unchanged",
		"test_mode_selection_preserves_sqlite_highscores",
		"test_icons_distinguish_round_apples_and_currency",
	]
	for case_name in cases:
		_current = case_name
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
		_failures.append("Mode selection / %s: %s" % [_current, detail])


func _path(extension: String = "cfg") -> String:
	_sequence += 1
	var path: String = "user://tests/mode_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _write(path: String, value: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "The isolated fixture must be writable.")
	if file != null:
		file.store_string(value)
		file.close()


func _new_app(preferences_path: String = "", database_path: String = ""):
	var app = MainScene.instantiate()
	app.preferences_path = _path() if preferences_path.is_empty() else preferences_path
	app.database_path = _path("sqlite3") if database_path.is_empty() else database_path
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	await _settle()
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _click(app, action: String) -> void:
	if not app.menus.action_buttons.has(action):
		_expect(false, "The expected native action is missing: " + action)
		return
	var button: Button = app.menus.action_buttons[action]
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


func _select(app, value: String) -> void:
	app.activate("modes")
	app.activate("mode:" + value)


func _expect_no_run(app) -> void:
	_expect(app.screen == "main" and app.rules.phase == Rules.Phase.MENU and not app.board_view.visible,
		"Choosing a mode must return to Main without starting Snake.")
	_expect(app.round_manager.state == Manager.State.IDLE and app.round_manager.round_number == 0
		and app.round_manager.remaining_seconds == 0.0 and app.round_manager.wallet.balance == 0,
		"Selection alone must not start a timer, round or wallet.")


func test_default_mode_does_not_create_preferences() -> void:
	var path: String = _path()
	var store := Store.new()
	_expect(store.load_preferences(path) and store.game_mode == "classic", "An absent config defaults to classic.")
	_expect(not FileAccess.file_exists(path), "Loading defaults must not create a config file.")


func test_legacy_preferences_remain_byte_identical() -> void:
	var path: String = _path()
	_write(path, "[appearance]\nskin_id=\"arctic\"\nbackground_id=\"dusk\"\n")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var store := Store.new()
	_expect(store.load_preferences(path) and store.game_mode == "classic", "Legacy configs without [game] use classic.")
	_expect(store.skin_id == "arctic" and store.background_id == "dusk", "Legacy appearance values must survive.")
	_expect(FileAccess.get_file_as_bytes(path) == before, "Merely loading an old config must preserve every byte.")


func test_mode_validation_rejects_unknown_and_wrong_types() -> void:
	for value in ["classic", "roguelike"]:
		_expect(Store.valid_game_mode(value), "Both existing modes must validate.")
	for value in ["", "Classic", "rogue", "daily", " roguelike", "classic ", null, 0, 1.0, true, [], {}, Color.WHITE]:
		_expect(not Store.valid_game_mode(value), "Unknown or non-string mode values must be rejected.")


func test_both_mode_values_round_trip_in_fresh_stores() -> void:
	var path: String = _path()
	var store := Store.new()
	store.load_preferences(path)
	for choice in ["roguelike", "classic"]:
		_expect(store.save_game_mode(choice), "Each valid mode must save.")
		var config := ConfigFile.new()
		_expect(config.load(path) == OK and config.get_value("game", "mode", "") == choice,
			"The actual ConfigFile must store [game] mode.")
		var second := Store.new()
		_expect(second.load_preferences(path) and second.game_mode == choice, "A fresh store must restore the saved mode.")


func test_unknown_persisted_modes_fall_back_without_rewriting() -> void:
	for value in ["daily", "", 7, false, ["classic"]]:
		var path: String = _path()
		var config := ConfigFile.new()
		config.set_value("game", "mode", value)
		config.set_value("appearance", "skin_id", "coral")
		config.save(path)
		var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var store := Store.new()
		_expect(not store.load_preferences(path) and not store.error_message.is_empty(), "Invalid stored modes must report a warning.")
		_expect(store.game_mode == "classic" and store.skin_id == "coral", "Only the invalid mode may fall back.")
		_expect(FileAccess.get_file_as_bytes(path) == before, "A fallback load must not rewrite unknown values.")


func test_invalid_save_preserves_file_and_selection() -> void:
	var path: String = _path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_game_mode("roguelike")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_expect(not store.save_game_mode("future") and store.game_mode == "roguelike", "Invalid writes cannot alter the selected mode.")
	_expect(FileAccess.get_file_as_bytes(path) == before, "Invalid writes must retain the last saved bytes.")


func test_corrupt_config_cannot_be_overwritten() -> void:
	var path: String = _path()
	_write(path, "[appearance\nBroken isolated fixture.")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var store := Store.new()
	_expect(not store.load_preferences(path), "A corrupt config must fail clearly.")
	_expect(not store.save_game_mode("roguelike") and store.game_mode == "roguelike", "A blocked save may still select the session mode.")
	_expect(FileAccess.get_file_as_bytes(path) == before and not store.error_message.is_empty(), "Corrupt data must remain untouched with an error message.")


func test_changing_mode_preserves_appearance_and_unrelated_keys() -> void:
	var path: String = _path()
	var config := ConfigFile.new()
	config.set_value("appearance", "skin_id", "coral")
	config.set_value("appearance", "background_id", "lagoon")
	config.set_value("appearance", "snake_color", Color("cd3165"))
	config.set_value("appearance", "background_animations", false)
	config.set_value("appearance", "skin_effects", false)
	config.set_value("future", "custom", 42)
	config.set_value("game", "future_key", "retained")
	config.save(path)
	var store := Store.new()
	store.load_preferences(path)
	_expect(store.save_game_mode("roguelike"), "Mode selection must save on a valid existing config.")
	var restored := Store.new()
	restored.load_preferences(path)
	_expect(restored.skin_id == "coral" and restored.background_id == "lagoon"
		and restored.snake_color.is_equal_approx(Color("cd3165")) and not restored.background_animations and not restored.skin_effects,
		"Changing only mode must retain all appearance selections.")
	config.load(path)
	_expect(config.get_value("future", "custom", 0) == 42 and config.get_value("game", "future_key", "") == "retained",
		"Mode saves must preserve unrelated and future configuration keys.")


func test_changing_appearance_retains_saved_mode() -> void:
	var path: String = _path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_game_mode("roguelike")
	_expect(store.save_selection("lava", "dusk", Color("aa7733"), false, false), "Appearance must still save after mode selection.")
	var other := Store.new()
	_expect(other.load_preferences(path) and other.game_mode == "roguelike" and other.skin_id == "lava",
		"Appearance updates cannot erase the independently stored game mode.")


func test_reload_resets_previous_mode_to_default() -> void:
	var store := Store.new()
	store.load_preferences(_path())
	store.save_game_mode("roguelike")
	_expect(store.load_preferences(_path()) and store.game_mode == "classic", "Loading a fresh path must not reuse a prior in-memory mode.")


func test_main_exposes_single_play_and_mode_banner() -> void:
	var app = await _new_app()
	var actions: Array = app.menus.action_buttons.keys()
	# ROUND_TEST_TOOLS: remove with the temporary helper.
	actions.erase("test_round_picker")
	_expect(actions == ["play", "scores", "settings", "sandbox:open", "modes", "quit"],
		"Main keeps one Play button and the existing relative focus order with the added Sandbox entry.")
	_expect(app.context()["selected_mode"] == "classic" and app.menus.action_buttons["play"].has_focus(),
		"The initial chosen mode must be classic while Play retains default focus.")
	var label = app.menus.find_child("SelectedModeLabel", true, false)
	_expect(label is Label and "klassisch" in str(label.text).to_lower(), "The banner must visibly identify its current classic mode.")
	_expect_no_run(app)
	await _dispose(app)


func test_native_banner_opens_mode_selection() -> void:
	var app = await _new_app()
	await _click(app, "modes")
	_expect(app.screen == "modes" and app.menus.action_buttons.keys() == ["mode:classic", "mode:roguelike", "sandbox:open", "main"],
		"A native banner click exposes the two existing mode cards, Sandbox and Back.")
	_expect(app.menus.action_buttons["mode:classic"].has_focus(), "The selected card must initially have keyboard focus.")
	_expect(app.round_manager.state == Manager.State.IDLE and app.rules.phase == Rules.Phase.MENU,
		"Opening the mode screen must not create a game.")
	await _dispose(app)


func test_native_roguelike_card_selects_without_starting() -> void:
	var app = await _new_app()
	await _click(app, "modes")
	await _click(app, "mode:roguelike")
	_expect(app.selected_mode == "roguelike" and app.context()["selected_mode"] == "roguelike", "The card must update selected mode and context.")
	_expect_no_run(app)
	var label = app.menus.find_child("SelectedModeLabel", true, false)
	_expect(label is Label and "roguelike" in str(label.text).to_lower(), "The main banner must show the newly selected mode.")
	await _click(app, "play")
	_expect(app.mode == "roguelike" and app.screen == "playing" and app.round_manager.round_number == 1,
		"Only Play must start the selected twenty-round run.")
	await _dispose(app)


func test_native_classic_card_controls_play() -> void:
	var app = await _new_app()
	_select(app, "roguelike")
	await _click(app, "modes")
	await _click(app, "mode:classic")
	_expect(app.selected_mode == "classic", "The classic card must replace the previous selection.")
	_expect_no_run(app)
	await _click(app, "play")
	_expect(app.mode == "classic" and app.rules.phase == Rules.Phase.RUNNING
		and app.round_manager.state == Manager.State.IDLE, "Play must start original classic Snake for a classic selection.")
	await _dispose(app)


func test_keyboard_can_select_and_start_roguelike() -> void:
	var app = await _new_app()
	for action in ["scores", "settings", "sandbox:open", "modes"]:
		await _key(app, KEY_TAB)
		_expect(app.menus.action_buttons[action].has_focus(), "Main's native Tab order reaches " + action)
	_expect(app.menus.action_buttons["modes"].has_focus(), "Main's native Tab order must reach its mode banner.")
	await _key(app, KEY_ENTER)
	await _key(app, KEY_TAB)
	_expect(app.menus.action_buttons["mode:roguelike"].has_focus(), "Tab must move from Classic to the Roguelike card.")
	await _key(app, KEY_SPACE)
	_expect(app.screen == "main" and app.selected_mode == "roguelike", "Keyboard activation must choose without starting.")
	await _key(app, KEY_ENTER)
	_expect(app.screen == "playing" and app.mode == "roguelike", "Enter on Main's focused Play must start the selected mode.")
	await _dispose(app)


func test_back_and_escape_preserve_selection() -> void:
	var app = await _new_app()
	_select(app, "roguelike")
	await _click(app, "modes")
	_expect(app.menus.action_buttons["mode:roguelike"].has_focus(), "Reopening the chooser must focus its saved selection.")
	await _click(app, "main")
	_expect(app.selected_mode == "roguelike", "Back must retain the chosen mode.")
	await _click(app, "modes")
	await _key(app, KEY_ESCAPE)
	_expect(app.screen == "main" and app.selected_mode == "roguelike", "Escape must return without altering selection.")
	await _dispose(app)


func test_settings_and_aborted_run_keep_selected_mode() -> void:
	var app = await _new_app()
	_select(app, "roguelike")
	app.activate("settings")
	app.activate("background:dusk")
	app.activate("main")
	_expect(app.selected_mode == "roguelike", "Visiting and changing Settings must not reset mode selection.")
	app.activate("play")
	app._on_pause()
	app.activate("main")
	_expect(app.selected_mode == "roguelike" and app.mode == "classic", "Aborting clears active mode while retaining the next Play selection.")
	app.activate("play")
	_expect(app.mode == "roguelike" and app.round_manager.round_number == 1, "Play after abort must still honor the selected mode.")
	await _dispose(app)


func test_new_scene_restores_mode_without_starting_run() -> void:
	var path: String = _path()
	var app = await _new_app(path)
	_select(app, "roguelike")
	await _dispose(app)
	var second = await _new_app(path)
	_expect(second.selected_mode == "roguelike", "A new real scene must load the saved mode.")
	_expect_no_run(second)
	second.activate("play")
	_expect(second.mode == "roguelike" and second.round_manager.remaining_seconds == 20.0,
		"A restored selection must start a fresh run, without restoring old timers or currency.")
	await _dispose(second)


func test_stale_mode_actions_are_ignored_outside_selection() -> void:
	var app = await _new_app()
	for screen_action in ["", "settings", "scores", "play"]:
		if screen_action != "":
			app.activate(screen_action)
		var before: String = app.screen
		for stale in ["mode:roguelike", "mode:classic", "roguelike"]:
			app.activate(stale)
		_expect(app.screen == before and app.selected_mode == "classic", "Stale selection events cannot change Main, Settings, Highscores or play.")
		if app.screen == "playing":
			app._on_pause()
		app.activate("main")
	await _dispose(app)


func test_unknown_mode_actions_leave_selection_unchanged() -> void:
	var app = await _new_app()
	app.activate("modes")
	for action in ["mode:", "mode:daily", "mode:Classic", "mode:roguelike:extra", "play", "roguelike"]:
		app.activate(action)
	_expect(app.screen == "modes" and app.selected_mode == "classic", "Invalid and stale choices must not leave the chooser or start gameplay.")
	_expect(not FileAccess.file_exists(app.preferences_path), "Rejected choices must not write a preference file.")
	await _dispose(app)


func test_failed_write_keeps_playable_session_selection() -> void:
	var unavailable: String = _path().get_basename() + "/missing/config.cfg"
	var app = await _new_app(unavailable)
	_select(app, "roguelike")
	_expect(app.selected_mode == "roguelike" and not app.preferences_error.is_empty(), "Failed saving must retain the session selection and expose its error.")
	_expect(not FileAccess.file_exists(unavailable), "A missing parent must not be silently replaced by unrelated writes.")
	app.activate("play")
	_expect(app.mode == "roguelike" and app.round_manager.round_number == 1, "A storage error cannot prevent playing the chosen mode.")
	await _dispose(app)


func test_corrupt_app_preferences_remain_unchanged() -> void:
	var path: String = _path()
	_write(path, "[game\nBroken isolated fixture.")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var app = await _new_app(path)
	_expect(app.selected_mode == "classic" and not app.preferences_error.is_empty(), "A corrupt config must use visible safe defaults.")
	_select(app, "roguelike")
	_expect(app.selected_mode == "roguelike" and not app.preferences_error.is_empty(), "A corrupt file allows an explicit session-only selection.")
	await _dispose(app)
	_expect(FileAccess.get_file_as_bytes(path) == before, "Loading, selecting and closing cannot overwrite corrupt existing preferences.")


func test_mode_selection_preserves_sqlite_highscores() -> void:
	var app = await _new_app()
	_expect(app.store.save_score("Mode fixture", 23), "The isolated leaderboard fixture must save.")
	var before: Array[Dictionary] = app.store.top_scores()
	for value in ["roguelike", "classic", "roguelike"]:
		_select(app, value)
	_expect(app.store.top_scores() == before, "Mode preference updates cannot rewrite SQLite entries.")
	app.activate("scores")
	_expect(app.entries == before and app.record == 23, "The ordinary leaderboard must remain accessible after mode selection.")
	await _dispose(app)


func _expect_icon(app, node_name: String, kind: String, expected_size: Vector2 = Vector2(22, 22)) -> void:
	var node = app.menus.find_child(node_name, true, false)
	_expect(node != null, "A semantic counter icon must exist: " + node_name)
	if node == null:
		return
	_expect(node.get_script() == Icon and node.kind == kind, "Round fruit and available currency must use the appropriate distinct icon.")
	_expect(node.size == expected_size and node.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Small decorative icons must not intercept menu or gameplay inputs.")


func test_icons_distinguish_round_apples_and_currency() -> void:
	var app = await _new_app()
	_select(app, "roguelike")
	app.activate("play")
	_expect_icon(app, "RoundApplesIcon", "apple")
	_expect_icon(app, "AppleBalanceIcon", "currency")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	app.advance(app.step_seconds())
	app.rules.food = Vector2i.ZERO
	app.advance(app.round_manager.remaining_seconds)
	_expect(app.screen == "shop", "The completed round now opens the actual shop before the next round.")
	_expect_icon(app, "ShopAppleBalanceIcon", "currency", Vector2(29, 29))
	# Retain the old overlay's direct component coverage. It is no longer the
	# controller destination; the dedicated shop above owns the real flow.
	app.menus.show_screen("round_complete", app.context())
	_expect_icon(app, "RoundCompleteApplesValueIcon", "apple")
	_expect_icon(app, "RoundCompleteBalanceValueIcon", "currency")
	_expect(app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 1,
		"Adding decorative counter icons cannot change the existing apple or currency arithmetic.")
	await _dispose(app)
