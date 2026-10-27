class_name SnakeDisplayPreferences
extends RefCounted
## Display settings have their own file; appearance and SQLite data stay untouched.

const DEFAULT_PATH := "user://display.cfg"
const DEFAULT_SIZE := Vector2i(1280, 720)
const MODES := ["windowed", "borderless", "exclusive"]

var mode: String = "windowed"
var window_size: Vector2i = DEFAULT_SIZE
var vsync: bool = true
var error_message: String = ""
var _path: String = DEFAULT_PATH
var _config := ConfigFile.new()
var _may_save: bool = true


func load_preferences(path: String = DEFAULT_PATH) -> bool:
	_path = path
	mode = "windowed"
	window_size = DEFAULT_SIZE
	vsync = true
	error_message = ""
	_config = ConfigFile.new()
	_may_save = true
	if not FileAccess.file_exists(path):
		return true
	var result: Error = _config.load(path)
	if result != OK:
		_may_save = false
		error_message = "Grafikdatei nicht lesbar (%s). Sie bleibt unverändert; Änderungen gelten nur für diese Sitzung." % error_string(result)
		return false
	var saved_mode: Variant = _config.get_value("display", "mode", "windowed")
	var saved_size: Variant = _config.get_value("display", "window_size", DEFAULT_SIZE)
	var saved_vsync: Variant = _config.get_value("display", "vsync", true)
	var valid: bool = valid_mode(saved_mode) and valid_size(saved_size) and saved_vsync is bool
	if valid_mode(saved_mode):
		mode = saved_mode
	if valid_size(saved_size):
		window_size = saved_size
	if saved_vsync is bool:
		vsync = saved_vsync
	if not valid:
		error_message = "Ungültige Grafikeinstellung: Standardwert wird verwendet. Die Datei wird erst bei einer Änderung gespeichert."
	return valid


func save_selection(new_mode: String, new_size: Vector2i, new_vsync: bool) -> bool:
	if not valid_mode(new_mode) or not valid_size(new_size):
		error_message = "Ungültiger Anzeigemodus oder ungültige Fenstergrösse."
		return false
	# The active session remains usable after a failed write.
	mode = new_mode
	window_size = new_size
	vsync = new_vsync
	if not _may_save:
		error_message = "Die fehlerhafte Grafikdatei wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	_config.set_value("display", "mode", mode)
	_config.set_value("display", "window_size", window_size)
	_config.set_value("display", "vsync", vsync)
	var temporary_path: String = _path + ".tmp_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var result: Error = _config.save(temporary_path)
	if result == OK:
		result = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(_path))
	if result != OK and FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
	if result != OK:
		error_message = "Grafikeinstellungen nicht gespeichert (%s). Auswahl gilt nur für diese Sitzung." % error_string(result)
		return false
	error_message = ""
	return true


static func valid_mode(value: Variant) -> bool:
	return value is String and value in MODES


static func valid_size(value: Variant) -> bool:
	# Actual screen availability is checked by DisplayManager, not by the disk store.
	return value is Vector2i and value.x > 0 and value.y > 0 and value.x <= 16384 and value.y <= 16384
