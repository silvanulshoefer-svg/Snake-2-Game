class_name SnakeDisplayManager
extends Node
## Native display changes live outside gameplay, and are injectable for isolated tests.

signal changed

const Preferences = preload("res://scripts/data/display_preferences.gd")
const PRESET_SIZES: Array[Vector2i] = [Vector2i(640, 576), Vector2i(880, 792),
	Vector2i(1280, 720), Vector2i(1440, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1080)]
const RESIZE_SAVE_DELAY: float = 0.4
const MODE_RESIZE_GRACE: float = 0.15
const MIN_WINDOW_SIZE := Vector2i(640, 576)

var _store = Preferences.new()
var _backend: Variant
var _window: Window
var _active: bool = false
var _mode: String = "windowed"
var _fullscreen_mode: String = "borderless"
var _window_size: Vector2i = Preferences.DEFAULT_SIZE
var _vsync: bool = true
var _error: String = ""
var _pending_seconds: float = -1.0
var _resize_grace: float = 0.0
var _applying: bool = false


func initialize(window: Window, path: String = Preferences.DEFAULT_PATH, backend: Variant = null) -> void:
	shutdown()
	_fullscreen_mode = "borderless"
	_pending_seconds = -1.0
	_resize_grace = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	_window = window
	_backend = backend
	if _backend == null:
		# Existing scene tests use embedded subwindows. Never read the real player's
		# file, change their native root window or write settings from those fixtures.
		var native_allowed: bool = window != null and window.is_inside_tree() and window == window.get_tree().root and DisplayServer.get_name() != "headless"
		_backend = NativeBackend.new(window, native_allowed)
	if not _backend.is_available():
		_error = "Anzeigeänderungen sind in dieser Test-/Headless-Ansicht nicht verfügbar."
		changed.emit()
		return
	_active = true
	_store.load_preferences(path)
	_error = _store.error_message
	_window_size = _store.window_size
	if not _fits_screen(_window_size):
		_window_size = _default_size()
		_append_error("Gespeicherte Auflösung passt nicht auf den aktuellen Bildschirm. Eine passende Fenstergrösse wird verwendet.")
	_mode = _store.mode
	if _mode == "exclusive" and not _backend.exclusive_supported():
		_mode = "borderless"
		_append_error("Exklusives Vollbild ist hier nicht verfügbar; randloses Vollbild wird verwendet.")
	_applying = true
	if not _backend.set_mode(_mode):
		_mode = _backend.get_mode()
		_append_error("Der gewünschte Anzeigemodus wurde vom Fenstersystem nicht übernommen.")
	if _mode == "windowed" and not _backend.set_size(_window_size):
		_window_size = _backend.get_size()
		_append_error("Die gewünschte Fenstergrösse wurde vom Fenstersystem nicht übernommen.")
	if _mode != "windowed":
		_fullscreen_mode = _mode
	_vsync = _store.vsync
	if not _backend.set_vsync(_vsync):
		_vsync = _backend.get_vsync()
		_append_error("Der VSync-Wunsch wird von diesem Grafiktreiber nicht unterstützt.")
	_applying = false
	_resize_grace = MODE_RESIZE_GRACE
	if _window != null and not _window.size_changed.is_connected(_on_window_size_changed):
		_window.size_changed.connect(_on_window_size_changed)
	set_process(true)
	changed.emit()


func snapshot() -> Dictionary:
	var resolutions: Array[String] = []
	if _active:
		for size in PRESET_SIZES:
			if _fits_screen(size):
				resolutions.append(_size_label(size))
		# A manually dragged size is shown as the current resolution, not as a
		# seventh preset button. Tiny displays still have one fitting option.
		if resolutions.is_empty():
			resolutions.append(_size_label(_window_size))
	return {"display_mode": _mode, "display_resolution": _size_label(_window_size),
		"display_resolutions": resolutions, "vsync": _vsync, "display_error": _error,
		"exclusive_supported": _active and _backend.exclusive_supported(), "display_available": _active}


func set_mode(mode: String) -> bool:
	if not _available():
		return false
	if not Preferences.valid_mode(mode):
		return _reject("Dieser Anzeigemodus ist nicht verfügbar.")
	if mode == "exclusive" and not _backend.exclusive_supported():
		return _reject("Exklusives Vollbild ist auf dieser Plattform nicht verfügbar.")
	if _mode == "windowed":
		_capture_window_size(false)
	_applying = true
	var accepted: bool = _backend.set_mode(mode)
	if accepted:
		_mode = mode
		if mode == "windowed":
			if not _fits_screen(_window_size):
				_window_size = _default_size()
			accepted = _backend.set_size(_window_size)
		else:
			_fullscreen_mode = mode
	_applying = false
	_resize_grace = MODE_RESIZE_GRACE
	if not accepted:
		_mode = _backend.get_mode()
		return _reject("Der Fenstermanager konnte die Anzeigeänderung nicht übernehmen.")
	return _save()


func set_resolution(size: Vector2i) -> bool:
	if not _available():
		return false
	if not Preferences.valid_size(size) or not _fits_screen(size):
		return _reject("Diese Fensterauflösung passt nicht in den verfügbaren Bildschirmbereich.")
	_applying = true
	var accepted: bool = _mode != "windowed" or _backend.set_size(size)
	_applying = false
	if not accepted:
		return _reject("Diese Fensterauflösung wurde vom Fenstermanager nicht übernommen.")
	_window_size = size
	_resize_grace = MODE_RESIZE_GRACE
	return _save()


func set_vsync(enabled: bool) -> bool:
	if not _available():
		return false
	if not _backend.set_vsync(enabled):
		_vsync = _backend.get_vsync()
		return _reject("Dieser VSync-Modus ist mit dem aktuellen Grafiktreiber nicht verfügbar.")
	_vsync = enabled
	return _save()


func toggle_fullscreen() -> bool:
	return set_mode(_fullscreen_mode if _mode == "windowed" else "windowed")


func flush_pending() -> void:
	if _active and _pending_seconds >= 0.0:
		_pending_seconds = -1.0
		_save()


func shutdown() -> void:
	flush_pending()
	if is_instance_valid(_window) and _window.size_changed.is_connected(_on_window_size_changed):
		_window.size_changed.disconnect(_on_window_size_changed)
	_window = null
	_active = false
	set_process(false)


func _exit_tree() -> void:
	shutdown()


func _process(delta: float) -> void:
	if not _active:
		return
	if _resize_grace > 0.0:
		_resize_grace = maxf(0.0, _resize_grace - delta)
		if _resize_grace == 0.0:
			_capture_window_size(true)
	if _pending_seconds >= 0.0:
		_pending_seconds -= delta
		if _pending_seconds <= 0.0:
			_pending_seconds = -1.0
			_save()


func _on_window_size_changed() -> void:
	if _active and not _applying and _resize_grace <= 0.0:
		_capture_window_size(true)


func _capture_window_size(debounce: bool) -> void:
	if _backend.get_mode() != "windowed":
		return
	var size: Vector2i = _backend.get_size()
	if not Preferences.valid_size(size) or not _fits_screen(size) or size == _window_size:
		return
	_window_size = size
	if debounce:
		_pending_seconds = RESIZE_SAVE_DELAY
		changed.emit()


func _save() -> bool:
	_pending_seconds = -1.0
	var saved: bool = _store.save_selection(_mode, _window_size, _vsync)
	_error = _store.error_message
	changed.emit()
	return saved


func _available() -> bool:
	if not _active:
		changed.emit()
	return _active


func _reject(message: String) -> bool:
	_error = message
	changed.emit()
	return false


func _append_error(message: String) -> void:
	_error += (" " if not _error.is_empty() else "") + message


func _fits_screen(size: Vector2i) -> bool:
	var available: Vector2i = _backend.usable_size()
	return size.x <= available.x and size.y <= available.y and size.x >= mini(MIN_WINDOW_SIZE.x, available.x) and size.y >= mini(MIN_WINDOW_SIZE.y, available.y)


func _default_size() -> Vector2i:
	for candidate in [Preferences.DEFAULT_SIZE, Vector2i(880, 792), Vector2i(640, 576)]:
		if _fits_screen(candidate):
			return candidate
	var available: Vector2i = _backend.usable_size()
	return Vector2i(maxi(1, mini(640, available.x)), maxi(1, mini(576, available.y)))


static func _size_label(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


class NativeBackend extends RefCounted:
	var _target: Window
	var _enabled: bool
	var _decorations: Vector2i = Vector2i(16, 40)


	func _init(target: Window, enabled: bool) -> void:
		_target = target
		_enabled = enabled
		if enabled and target.mode == Window.MODE_WINDOWED:
			var measured: Vector2i = target.get_size_with_decorations() - target.size
			_decorations = Vector2i(maxi(0, measured.x), maxi(0, measured.y))


	func is_available() -> bool:
		return _enabled and is_instance_valid(_target)


	func exclusive_supported() -> bool:
		# Wayland aliases exclusive to ordinary fullscreen; mobile/web use immersive
		# presentation instead. Advertise only distinct native desktop implementations.
		return is_available() and DisplayServer.get_name().to_lower() in ["windows", "x11", "macos"]


	func usable_size() -> Vector2i:
		var usable: Rect2i = DisplayServer.screen_get_usable_rect(_target.current_screen)
		return Vector2i(maxi(1, usable.size.x - _decorations.x), maxi(1, usable.size.y - _decorations.y))


	func get_mode() -> String:
		match _target.mode:
			Window.MODE_FULLSCREEN:
				return "borderless"
			Window.MODE_EXCLUSIVE_FULLSCREEN:
				return "exclusive"
		return "windowed"


	func set_mode(mode: String) -> bool:
		match mode:
			"windowed":
				_target.mode = Window.MODE_WINDOWED
			"borderless":
				_target.mode = Window.MODE_FULLSCREEN
			"exclusive":
				if not exclusive_supported():
					return false
				_target.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		return get_mode() == mode


	func get_size() -> Vector2i:
		return _target.size


	func set_size(size: Vector2i) -> bool:
		_target.size = size
		var usable: Rect2i = DisplayServer.screen_get_usable_rect(_target.current_screen)
		_target.position = usable.position + (usable.size - size) / 2
		return _target.size == size


	func set_vsync(enabled: bool) -> bool:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED, _target.get_window_id())
		return get_vsync() == enabled


	func get_vsync() -> bool:
		return DisplayServer.window_get_vsync_mode(_target.get_window_id()) != DisplayServer.VSYNC_DISABLED
