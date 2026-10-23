extends SceneTree
## Separate-process native Quit-button test; it intentionally ends SceneTree.
## Run: Godot --headless --path godot --script res://tests/test_quit.gd

const MainScene = preload("res://scenes/main.tscn")

var _app
var _database_path: String = ""
var _preferences_path: String = ""
var _quit_pressed: bool = false
var _keyboard_focused_quit: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_database_path = "user://tests/quit_%d_%d.sqlite3" % [OS.get_process_id(), Time.get_ticks_usec()]
	_preferences_path = _database_path + ".cfg"
	_app = MainScene.instantiate()
	_app.database_path = _database_path
	_app.import_legacy_scores = false
	_app.automatic_ticks = false
	_app.preferences_path = _preferences_path
	root.add_child(_app)
	_app.tree_exiting.connect(_on_scene_exiting)
	await process_frame
	await process_frame
	if _app.screen != "main" or not _app.database_error.is_empty():
		printerr("QUIT_FAIL: isolated scene did not start correctly.")
		quit(1)
		return
	if not _app.menus.action_buttons.has("quit"):
		printerr("QUIT_FAIL: main menu has no Quit button.")
		quit(1)
		return
	var button: Button = _app.menus.action_buttons["quit"]
	button.pressed.connect(func() -> void: _quit_pressed = true)
	# Native focus traversal from Play wraps backward to Quit.
	_push_key(KEY_TAB, true)
	await process_frame
	_keyboard_focused_quit = button.has_focus()
	if not _keyboard_focused_quit:
		printerr("QUIT_FAIL: Shift+Tab did not focus Quit.")
		quit(1)
		return
	_push_key(KEY_ENTER)
	# A functioning Quit action ends the process before this timeout.
	await create_timer(0.5).timeout
	printerr("QUIT_FAIL: native Quit activation did not stop the process.")
	quit(1)


func _push_key(keycode: int, shift: bool = false) -> void:
	var press := InputEventKey.new()
	press.keycode = keycode
	press.physical_keycode = keycode
	press.shift_pressed = shift
	press.pressed = true
	root.push_input(press, true)
	var release := InputEventKey.new()
	release.keycode = keycode
	release.physical_keycode = keycode
	release.shift_pressed = shift
	release.pressed = false
	root.push_input(release, true)


func _on_scene_exiting() -> void:
	# Close SQLite before removing only this process's disposable test files.
	_app.store.close()
	for suffix in ["", "-wal", "-shm", "-journal"]:
		var path: String = ProjectSettings.globalize_path(_database_path + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	var preference_file: String = ProjectSettings.globalize_path(_preferences_path)
	if FileAccess.file_exists(preference_file):
		DirAccess.remove_absolute(preference_file)
	if _keyboard_focused_quit and _quit_pressed:
		print("QUIT_PASS: native Shift+Tab/Enter activated Quit and the scene exited.")
	else:
		printerr("QUIT_FAIL: scene exited without the expected keyboard Quit action.")
