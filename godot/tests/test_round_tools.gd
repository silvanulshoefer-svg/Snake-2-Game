extends RefCounted
## Temporary round-picker integration with isolated SQLite/settings fixtures.
const Main = preload("res://scenes/main.tscn")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Tools = preload("res://scripts/dev/round_test_tools.gd")
var _tree: SceneTree
var _failures: Array[String] = []
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	if not Tools.ENABLED:
		print("Round test tools suite skipped: helper disabled.")
		return {"passed": 0, "failures": []}
	_tree = tree
	var passed: int = 0
	for test in ["test_picker_cancel_and_confirm", "test_every_round_starts_clean",
		"test_invalid_and_stale_actions", "test_normal_start_restart_and_progression",
		"test_helper_does_not_save_settings_or_scores"]:
		var before: int = _failures.size()
		await call(test)
		if _failures.size() == before:
			passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	return {"passed": passed, "failures": _failures}

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Round test tools: " + message)

func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func _app():
	var app = Main.instantiate()
	var path: String = "user://tests/round_tools_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	app.database_path = path + ".sqlite3"
	app.preferences_path = path + ".cfg"
	_paths.append_array([app.database_path, app.preferences_path])
	app.import_legacy_scores = false
	app.automatic_ticks = false
	_tree.root.add_child(app)
	await _settle()
	_check(app.database_error.is_empty(), "isolated database opens")
	return app

func _dispose(app) -> void:
	app.queue_free()
	await _settle()

func test_picker_cancel_and_confirm() -> void:
	var app = await _app()
	app.menus.action_buttons["test_round_picker"].pressed.emit()
	await _settle()
	var dialog: ConfirmationDialog = app.menus.get_node("RoundTestPicker")
	var picker: OptionButton = dialog.find_child("RoundChoice", true, false)
	_check(dialog.visible and picker.item_count == 20, "visible picker offers twenty rounds")
	dialog.get_cancel_button().pressed.emit()
	await _settle()
	_check(app.screen == "main" and not app.menus.has_node("RoundTestPicker"), "cancel closes without starting")
	app.menus.action_buttons["test_round_picker"].pressed.emit()
	await _settle()
	dialog = app.menus.get_node("RoundTestPicker")
	picker = dialog.find_child("RoundChoice", true, false)
	picker.select(10)
	dialog.get_ok_button().pressed.emit()
	await _settle()
	_check(app.screen == "playing" and app.round_manager.round_number == 11, "native confirmation starts selected round")
	_check(not app.menus.has_node("RoundTestPicker"), "confirmed dialog is removed")
	await _dispose(app)

func test_every_round_starts_clean() -> void:
	var app = await _app()
	for number in range(1, 21):
		app._main_menu()
		app.round_manager.wallet.collect_apple()
		app.frost_remaining = 0.5
		app.web_remaining = 0.1
		app.control_effects.web_immunity_remaining = 0.25
		app.activate("test_round:%d" % number)
		_check(app.screen == ("boss_intro" if number in [10, 20] else "playing") and app.mode == "roguelike", "test action starts both boss rounds with their own intros")
		_check(app.round_manager.round_number == number and app.round_manager.remaining_seconds == Schedule.duration_for(number), "correct round and full timer")
		_check(app.round_manager.wallet.balance == 0 and app.round_manager.wallet.total_collected == 0 and app.round_manager.completed_rounds == 0, "no skipped-round rewards")
		_check(app.rules.snake.cells.size() == 3 and app.rules.queued_turns().is_empty() and app.frost_remaining == 0.0 and app.web_remaining == 0.0 and app.control_effects.web_immunity_remaining == 0.0, "fresh Snake, input and statuses including web immunity")
		_check(app.enemy_director.snapshot().enemy_id == Balance.enemy_id_for_round(number), "correct actor including reserved bosses")
	await _dispose(app)

func test_invalid_and_stale_actions() -> void:
	var app = await _app()
	for value in ["0", "21", "-1", "oops", "6.5", ""]:
		app.activate("test_round:" + value)
		_check(app.screen == "main" and app.round_manager.round_number == 0, "invalid round ignored")
	app.activate("test_round:9")
	var before: Dictionary = app.round_manager.snapshot()
	app.activate("test_round:6")
	_check(app.round_manager.snapshot() == before, "stale playing action ignored")
	app._on_pause()
	app.activate("test_round:6")
	_check(app.screen == "pause" and app.round_manager.round_number == 9, "stale pause action ignored")
	await _dispose(app)

func test_normal_start_restart_and_progression() -> void:
	var app = await _app()
	app.activate("play")
	_check(app.mode == "classic", "ordinary Play keeps selected mode")
	app._main_menu()
	app.activate("test_round:11")
	app.round_manager.advance_time(Schedule.duration_for(11))
	app._finish_timed_round()
	await _next_round(app)
	_check(app.round_manager.round_number == 12, "normal progression after test start")
	app._on_pause()
	app.activate("restart")
	_check(app.round_manager.round_number == 1, "normal restart still begins at one")
	app._main_menu()
	app.activate("test_round:20")
	_check(app.screen == "boss_intro", "twenty begins with its real final intro")
	app.activate("skip_boss_intro")
	app.round_manager.advance_time(Schedule.duration_for(20))
	app._finish_timed_round()
	_check(app.screen == "final_boss_finish", "twenty first presents its harmless closing sequence")
	app.advance(preload("res://scripts/enemies/hydra_balance.gd").FINISH_SECONDS)
	_check(app.screen == "victory", "twenty ends with final victory")
	await _dispose(app)

func test_helper_does_not_save_settings_or_scores() -> void:
	var app = await _app()
	app.preferences.save_game_mode("classic")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(app.preferences_path)
	var scores: Array[Dictionary] = app.store.top_scores()
	app.activate("test_round:8")
	_check(app.selected_mode == "classic" and FileAccess.get_file_as_bytes(app.preferences_path) == before, "selection and preference bytes unchanged")
	app._save_score()
	_check(app.store.top_scores() == scores, "classic highscores unchanged")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
