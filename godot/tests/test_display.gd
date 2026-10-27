extends RefCounted
## Disk tests use unique fixtures; backend tests cannot touch native windows.

const Preferences = preload("res://scripts/data/display_preferences.gd")
const Manager = preload("res://scripts/presentation/display_manager.gd")
var _paths: Array[String] = []
var _managers: Array[Node] = []
var _failures: Array[String] = []
var _current: String = ""


func run() -> Dictionary:
	var passed: int = 0
	var cases: Array[Callable] = [test_missing_file_is_read_only, test_preferences_round_trip,
		test_missing_keys_default, test_invalid_values_fall_back_read_only,
		test_corrupt_file_is_preserved, test_save_failure_keeps_session,
		test_unknown_sections_survive, test_atomic_replacement_failure,
		test_invalid_selections_do_not_change_state, test_reload_resets_defaults,
		test_manager_defaults_and_available_sizes, test_saved_unavailable_resolution,
		test_resolution_filter_follows_screen, test_tiny_screen_fallback,
		test_fullscreen_restores_last_window_size, test_exclusive_toggle_restores_mode,
		test_unsupported_exclusive_is_rejected, test_saved_unsupported_exclusive_fallback,
		test_change_resolution_while_fullscreen, test_vsync_round_trip,
		test_runtime_mode_failure_is_visible, test_runtime_size_failure_is_visible,
		test_runtime_vsync_failure_is_visible, test_corrupt_config_keeps_live_changes,
		test_resize_is_debounced, test_shutdown_flushes_resize,
		test_fullscreen_resize_is_not_saved_as_window_size, test_invalid_resolution_is_rejected,
		test_headless_does_not_read_or_write, test_initialization_does_not_write,
		test_display_preferences_restore_in_new_session]
	for method in cases:
		_current = method.get_method()
		var before: int = _failures.size()
		method.call()
		if before == _failures.size():
			passed += 1
	for manager in _managers:
		manager.free()
	for path in _paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return {"passed": passed, "failures": _failures}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Display / %s: %s" % [_current, message])


func _path() -> String:
	var path: String = "user://test_display_%s_%s.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	_paths.append(path)
	return path


func _write(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "Fixture must be writable.")
	if file != null:
		file.store_string(content)
		file.close()


func _manager(path: String, backend: Variant) -> Node:
	var manager = Manager.new()
	_managers.append(manager)
	manager.initialize(null, path, backend)
	return manager


func test_missing_file_is_read_only() -> void:
	var path := _path()
	var store := Preferences.new()
	_expect(store.load_preferences(path), "Missing optional file is valid.")
	_expect(store.mode == "windowed" and store.window_size == Vector2i(1280, 720) and store.vsync, "New installs need sensible defaults.")
	_expect(not FileAccess.file_exists(path), "Load must not write a new file.")


func test_preferences_round_trip() -> void:
	var path := _path()
	var store := Preferences.new()
	store.load_preferences(path)
	for mode in Preferences.MODES:
		for enabled in [false, true]:
			_expect(store.save_selection(mode, Vector2i(1440, 900), enabled), "Every supported setting combination must save.")
			var other := Preferences.new()
			_expect(other.load_preferences(path) and other.mode == mode and other.window_size == Vector2i(1440, 900) and other.vsync == enabled, "Settings must round-trip independently.")


func test_missing_keys_default() -> void:
	var path := _path()
	_write(path, "[future]\nvalue=42\n")
	var store := Preferences.new()
	_expect(store.load_preferences(path) and store.mode == "windowed" and store.vsync, "Absent optional section keeps defaults.")


func test_invalid_values_fall_back_read_only() -> void:
	var path := _path()
	for contents in ["mode=42\nwindow_size=Vector2i(1440, 900)\nvsync=true", "mode=\"borderless\"\nwindow_size=\"1280x720\"\nvsync=false", "mode=\"windowed\"\nwindow_size=Vector2i(-1, 720)\nvsync=\"true\""]:
		_write(path, "[display]\n" + contents + "\n")
		var before: String = FileAccess.get_file_as_string(path)
		var store := Preferences.new()
		_expect(not store.load_preferences(path) and not store.error_message.is_empty(), "Invalid saved types need a visible fallback warning.")
		_expect(FileAccess.get_file_as_string(path) == before, "Load must preserve unknown/invalid saved bytes.")


func test_corrupt_file_is_preserved() -> void:
	var path := _path()
	var original: String = "[display\nbroken syntax"
	_write(path, original)
	var store := Preferences.new()
	_expect(not store.load_preferences(path), "Corruption must be reported.")
	_expect(not store.save_selection("borderless", Vector2i(880, 792), false), "Unreadable file must not be overwritten.")
	_expect(store.mode == "borderless" and not store.vsync, "Session choices stay available.")
	_expect(FileAccess.get_file_as_string(path) == original, "Corrupt original bytes must survive.")


func test_save_failure_keeps_session() -> void:
	var store := Preferences.new()
	store.load_preferences("user://missing_display_parent_%s/display.cfg" % Time.get_ticks_usec())
	_expect(not store.save_selection("exclusive", Vector2i(1440, 900), false), "Missing parent must report write failure.")
	_expect(store.mode == "exclusive" and not store.vsync and not store.error_message.is_empty(), "Failed saves must explain session-only settings.")


func test_unknown_sections_survive() -> void:
	var path := _path()
	_write(path, "[future]\nvalue=42\n[display]\nmode=\"windowed\"\n")
	var store := Preferences.new()
	store.load_preferences(path)
	store.save_selection("borderless", Vector2i(1280, 720), true)
	var config := ConfigFile.new()
	config.load(path)
	_expect(config.get_value("future", "value", -1) == 42, "Saving must retain future configuration sections.")


func test_atomic_replacement_failure() -> void:
	var path := _path()
	var store := Preferences.new()
	store.load_preferences(path)
	store.save_selection("windowed", Vector2i(880, 792), true)
	var before: String = FileAccess.get_file_as_string(path)
	if OS.has_feature("windows"):
		var held := FileAccess.open(path, FileAccess.READ)
		_expect(held != null, "Fixture must be readable for locked-target test.")
		if held == null:
			return
		_expect(not store.save_selection("borderless", Vector2i(1440, 900), false), "Locked destination must report replacement failure.")
		held.close()
		_expect(FileAccess.get_file_as_string(path) == before, "Atomic failed replacement must preserve previous bytes.")
		_expect(store.save_selection("borderless", Vector2i(1440, 900), false), "Unlocked retry must succeed.")


func test_invalid_selections_do_not_change_state() -> void:
	var store := Preferences.new()
	store.load_preferences(_path())
	_expect(not store.save_selection("future", Vector2i(880, 792), false), "Unknown mode must be rejected.")
	_expect(not store.save_selection("windowed", Vector2i(0, 720), false), "Nonpositive size must be rejected.")
	_expect(not store.save_selection("windowed", Vector2i(999999, 720), false), "Unreasonable dimensions must be rejected.")
	_expect(store.mode == "windowed" and store.window_size == Vector2i(1280, 720) and store.vsync, "Rejected settings must not partially mutate state.")


func test_reload_resets_defaults() -> void:
	var store := Preferences.new()
	store.load_preferences(_path())
	store.save_selection("exclusive", Vector2i(1440, 900), false)
	_expect(store.load_preferences(_path()) and store.mode == "windowed" and store.vsync, "Reload must clear old session values.")


func test_manager_defaults_and_available_sizes() -> void:
	var manager = _manager(_path(), FakeBackend.new())
	var data: Dictionary = manager.snapshot()
	_expect(data.display_mode == "windowed" and data.display_resolution == "1280x720" and data.exclusive_supported, "Manager must expose UI-ready current settings.")
	for required in ["640x576", "880x792", "1280x720", "1440x900", "1920x1080", "2560x1080"]:
		_expect(data.display_resolutions.has(required), "Large screen must offer commissioned resolution: " + required)


func test_saved_unavailable_resolution() -> void:
	var path := _path()
	var store := Preferences.new()
	store.load_preferences(path)
	store.save_selection("windowed", Vector2i(2560, 1080), true)
	var backend := FakeBackend.new()
	backend.available_size = Vector2i(1360, 850)
	var manager = _manager(path, backend)
	_expect(manager.snapshot().display_resolution == "1280x720" and backend.size == Vector2i(1280, 720), "Unavailable saved size must use fitting default.")
	_expect(not manager.snapshot().display_error.is_empty(), "Fallback must be visible.")
	var other := Preferences.new()
	other.load_preferences(path)
	_expect(other.window_size == Vector2i(2560, 1080), "Loading fallback must not silently rewrite the saved preference.")


func test_resolution_filter_follows_screen() -> void:
	var backend := FakeBackend.new()
	backend.available_size = Vector2i(1000, 850)
	var manager = _manager(_path(), backend)
	var resolutions: Array = manager.snapshot().display_resolutions
	_expect(resolutions.has("880x792") and not resolutions.has("1280x720") and not resolutions.has("2560x1080"), "Only dimensions that fit usable screen area should be offered.")


func test_tiny_screen_fallback() -> void:
	var backend := FakeBackend.new()
	backend.available_size = Vector2i(600, 500)
	var manager = _manager(_path(), backend)
	_expect(manager.snapshot().display_resolution == "600x500", "Even below normal presets, fallback must remain wholly available.")


func test_fullscreen_restores_last_window_size() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	manager.set_resolution(Vector2i(1440, 900))
	_expect(manager.toggle_fullscreen() and backend.mode == "borderless", "F11 from a window should enter borderless fullscreen.")
	_expect(manager.toggle_fullscreen() and backend.mode == "windowed" and backend.size == Vector2i(1440, 900), "F11 back must restore the last window size.")


func test_exclusive_toggle_restores_mode() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	_expect(manager.set_mode("exclusive"), "Capable desktop backend should allow exclusive mode.")
	manager.toggle_fullscreen()
	manager.toggle_fullscreen()
	_expect(backend.mode == "exclusive", "F11 should remember the user's selected fullscreen mode.")


func test_unsupported_exclusive_is_rejected() -> void:
	var backend := FakeBackend.new()
	backend.exclusive = false
	var manager = _manager(_path(), backend)
	_expect(not manager.set_mode("exclusive") and backend.mode == "windowed", "Unavailable exclusive mode must not fake success.")
	_expect(not manager.snapshot().exclusive_supported and not manager.snapshot().display_error.is_empty(), "UI must show platform capability and feedback.")


func test_saved_unsupported_exclusive_fallback() -> void:
	var path := _path()
	var store := Preferences.new()
	store.load_preferences(path)
	store.save_selection("exclusive", Vector2i(1440, 900), true)
	var backend := FakeBackend.new()
	backend.exclusive = false
	var manager = _manager(path, backend)
	_expect(backend.mode == "borderless" and manager.snapshot().display_mode == "borderless", "Saved exclusive mode needs a real supported fallback.")
	_expect(not manager.snapshot().display_error.is_empty(), "Supported-mode fallback must be explained.")


func test_change_resolution_while_fullscreen() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	manager.set_mode("borderless")
	_expect(manager.set_resolution(Vector2i(1440, 900)) and backend.mode == "borderless" and backend.size == backend.fullscreen_size, "Resolution selection in fullscreen only changes remembered window size.")
	manager.toggle_fullscreen()
	_expect(backend.size == Vector2i(1440, 900), "Remembered fullscreen selection applies when returning to window mode.")


func test_vsync_round_trip() -> void:
	var path := _path()
	var backend := FakeBackend.new()
	var manager = _manager(path, backend)
	_expect(manager.set_vsync(false) and not backend.vsync and not manager.snapshot().vsync, "VSync off must reach backend and UI.")
	var store := Preferences.new()
	_expect(store.load_preferences(path) and not store.vsync, "VSync choice must persist.")
	_expect(manager.set_vsync(true) and backend.vsync, "VSync on must also work.")


func test_runtime_mode_failure_is_visible() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	backend.accept_mode = false
	_expect(not manager.set_mode("borderless") and manager.snapshot().display_mode == "windowed", "Rejected runtime mode cannot be reported as active.")
	_expect(not manager.snapshot().display_error.is_empty(), "Runtime rejection needs visible feedback.")


func test_runtime_size_failure_is_visible() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	backend.accept_size = false
	_expect(not manager.set_resolution(Vector2i(1440, 900)) and manager.snapshot().display_resolution == "1280x720", "Rejected size must leave current selection intact.")
	_expect(not manager.snapshot().display_error.is_empty(), "Size rejection needs feedback.")


func test_runtime_vsync_failure_is_visible() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	backend.accept_vsync = false
	_expect(not manager.set_vsync(false) and manager.snapshot().vsync, "Rejected VSync mode must show actual state.")
	_expect(not manager.snapshot().display_error.is_empty(), "VSync rejection needs feedback.")


func test_corrupt_config_keeps_live_changes() -> void:
	var path := _path()
	_write(path, "[display\nbroken syntax")
	var before: String = FileAccess.get_file_as_string(path)
	var backend := FakeBackend.new()
	var manager = _manager(path, backend)
	_expect(not manager.set_mode("borderless") and backend.mode == "borderless", "Native change remains usable when disk cannot be saved.")
	_expect(manager.snapshot().display_mode == "borderless" and not manager.snapshot().display_error.is_empty(), "Session mode and save warning must be visible together.")
	_expect(FileAccess.get_file_as_string(path) == before, "Manager must preserve unreadable original bytes.")


func test_resize_is_debounced() -> void:
	var path := _path()
	var backend := FakeBackend.new()
	var manager = _manager(path, backend)
	manager._process(0.2)
	backend.size = Vector2i(1200, 800)
	manager._on_window_size_changed()
	_expect(not FileAccess.file_exists(path), "Window drag must not write on every resize event.")
	manager._process(0.2)
	backend.size = Vector2i(1300, 850)
	manager._on_window_size_changed()
	manager._process(0.25)
	_expect(not FileAccess.file_exists(path), "Further dragging must restart debounce.")
	manager._process(0.2)
	var store := Preferences.new()
	_expect(store.load_preferences(path) and store.window_size == Vector2i(1300, 850), "Only final settled size should persist.")


func test_shutdown_flushes_resize() -> void:
	var path := _path()
	var backend := FakeBackend.new()
	var manager = _manager(path, backend)
	manager._process(0.2)
	backend.size = Vector2i(1200, 800)
	manager._on_window_size_changed()
	manager.shutdown()
	var store := Preferences.new()
	_expect(store.load_preferences(path) and store.window_size == Vector2i(1200, 800), "Closing before debounce expires must still save the final size.")


func test_fullscreen_resize_is_not_saved_as_window_size() -> void:
	var backend := FakeBackend.new()
	var manager = _manager(_path(), backend)
	manager.set_mode("borderless")
	manager._process(1.0)
	manager._on_window_size_changed()
	_expect(manager.snapshot().display_resolution == "1280x720", "Fullscreen monitor dimensions must not overwrite remembered window size.")


func test_invalid_resolution_is_rejected() -> void:
	var backend := FakeBackend.new()
	backend.available_size = Vector2i(1920, 1080)
	var manager = _manager(_path(), backend)
	_expect(not manager.set_resolution(Vector2i(2560, 1080)), "A preset too wide for usable screen must be rejected.")
	_expect(not manager.set_resolution(Vector2i(100, 100)), "Sizes below the application's normal minimum must be rejected.")
	_expect(not manager.set_resolution(Vector2i(-1, 720)) and manager.snapshot().display_resolution == "1280x720", "Invalid dimensions must leave current state unchanged.")


func test_headless_does_not_read_or_write() -> void:
	var path := _path()
	_write(path, "[display\nintentionally corrupt, must not even be parsed")
	var before: String = FileAccess.get_file_as_string(path)
	var manager = Manager.new()
	_managers.append(manager)
	manager.initialize(null, path)
	_expect(not manager.snapshot().display_available and not manager.toggle_fullscreen(), "No native root means display changes are unavailable.")
	_expect(manager.snapshot().display_error.contains("Headless"), "Unavailable test view needs clear feedback.")
	manager.shutdown()
	_expect(FileAccess.get_file_as_string(path) == before, "Unavailable backend must leave config untouched.")


func test_initialization_does_not_write() -> void:
	var path := _path()
	var manager = _manager(path, FakeBackend.new())
	manager._process(1.0)
	_expect(not FileAccess.file_exists(path), "Applying identical defaults at startup must not create settings.")


func test_display_preferences_restore_in_new_session() -> void:
	var path := _path()
	var first = _manager(path, FakeBackend.new())
	first.set_resolution(Vector2i(1440, 900))
	first.set_vsync(false)
	first.set_mode("exclusive")
	first.shutdown()
	var backend := FakeBackend.new()
	var second = _manager(path, backend)
	_expect(second.snapshot().display_mode == "exclusive" and not backend.vsync, "Next session must restore fullscreen and VSync.")
	second.toggle_fullscreen()
	_expect(backend.size == Vector2i(1440, 900), "Next session must retain the last actual window resolution.")


class FakeBackend extends RefCounted:
	var available_size := Vector2i(3440, 1400)
	var fullscreen_size := Vector2i(3440, 1440)
	var size := Vector2i(880, 792)
	var mode: String = "windowed"
	var vsync: bool = true
	var exclusive: bool = true
	var accept_mode: bool = true
	var accept_size: bool = true
	var accept_vsync: bool = true


	func is_available() -> bool:
		return true


	func exclusive_supported() -> bool:
		return exclusive


	func usable_size() -> Vector2i:
		return available_size


	func get_mode() -> String:
		return mode


	func set_mode(value: String) -> bool:
		if not accept_mode:
			return false
		mode = value
		if mode != "windowed":
			size = fullscreen_size
		return true


	func get_size() -> Vector2i:
		return size


	func set_size(value: Vector2i) -> bool:
		if not accept_size:
			return false
		size = value
		return true


	func set_vsync(value: bool) -> bool:
		if not accept_vsync:
			return false
		vsync = value
		return true


	func get_vsync() -> bool:
		return vsync
