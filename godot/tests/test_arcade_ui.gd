extends RefCounted
## Native controls, bounded UI tweens and synthetic layout fixtures; no user data.

const Menus = preload("res://scripts/ui/snake_menus.gd")
const Design = preload("res://scripts/ui/arcade_theme.gd")
var _tree: SceneTree
var _failures: Array[String] = []
var _case: String = ""


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_failures.clear()
	var passed: int = 0
	for name in ["test_graphics_native_actions_and_layout", "test_unsupported_mode_skips_keyboard_focus",
		"test_compact_and_sidebar_hud_stay_outside_board", "test_resize_preserves_hud_controls_and_values",
		"test_overlay_actions_center_in_wide_canvas", "test_button_tweens_are_bounded_and_ui_runs_in_pause",
		"test_storage_warning_uses_responsive_footer"]:
		_case = name
		var count: int = _failures.size()
		await call(name)
		if _failures.size() == count:
			passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value:
		_failures.append(_case + ": " + detail)


func _context() -> Dictionary:
	return {"mode": "roguelike", "round_number": 17, "round_count": 20,
		"time_text": "00:32", "remaining_seconds": 32.0, "round_apples": 12, "balance": 83,
		"display_mode": "borderless", "display_resolution": "1280x720", "vsync": true,
		"display_resolutions": ["640x576", "880x792", "1280x720", "1440x900", "1920x1080", "2560x1080"],
		"exclusive_supported": true}


func _menu(screen: String = "main", data: Dictionary = {}):
	var menus = Menus.new()
	menus.size = Vector2(736, 720)
	_tree.root.add_child(menus)
	menus.show_screen(screen, _context() if data.is_empty() else data)
	await _tree.process_frame
	await _tree.process_frame
	return menus


func _dispose(menus) -> void:
	menus.queue_free()
	await _tree.process_frame


func test_graphics_native_actions_and_layout() -> void:
	var menus = await _menu("graphics")
	_expect(menus.theme.default_font is SystemFont, "Shared theme must use local system fonts.")
	for identifier in ["display_mode:windowed", "display_mode:borderless", "display_mode:exclusive",
		"resolution:640x576", "resolution:2560x1080", "vsync:on", "vsync:off", "settings"]:
		_expect(menus.action_buttons.has(identifier), "Missing action " + identifier)
	var bounds := Rect2(Vector2.ZERO, Vector2(736, 720))
	var rectangles: Array[Rect2] = []
	for button in menus.action_buttons.values():
		var rect: Rect2 = button.get_global_rect()
		_expect(bounds.encloses(rect), "Graphics option must fit the logical canvas: " + button.name)
		for previous in rectangles:
			_expect(not previous.intersects(rect), "Graphics buttons must not overlap.")
		rectangles.append(rect)
	var actions: Array[String] = []
	menus.action_requested.connect(func(action: String) -> void: actions.append(action))
	menus.action_buttons["vsync:off"].pressed.emit()
	_expect(actions == ["vsync:off"], "One button emits exactly one unchanged action ID.")
	await _dispose(menus)


func test_unsupported_mode_skips_keyboard_focus() -> void:
	var data: Dictionary = _context()
	data["exclusive_supported"] = false
	var menus = await _menu("graphics", data)
	var exclusive: Button = menus.action_buttons["display_mode:exclusive"]
	_expect(exclusive.disabled, "Unsupported exclusive mode is visibly disabled.")
	_expect(not menus._focus_controls.has(exclusive), "Keyboard loop skips unsupported choices.")
	_expect(menus.action_buttons["display_mode:borderless"].has_focus(), "Current supported display choice receives focus.")
	await _dispose(menus)


func test_compact_and_sidebar_hud_stay_outside_board() -> void:
	var menus = await _menu("playing")
	for fixture in [
		[Rect2(0, 0, 736, 720), Rect2(44, 116, 648, 540)],
		[Rect2(-350, 0, 1436, 720), Rect2(-326, 24, 744, 620)],
		[Rect2(-20, -180, 776, 1080), Rect2(32, -64, 672, 560)],
	]:
		var canvas: Rect2 = fixture[0]
		var board: Rect2 = fixture[1]
		menus.set_viewport_layout(canvas, board)
		for rect in menus._hud_backings:
			_expect(canvas.encloses(rect), "HUD and hint backing must remain inside the available canvas.")
			_expect(not board.intersects(rect), "HUD and hint cannot cover any gameplay cells.")
		for metric in menus._hud_metrics:
			_expect(canvas.encloses(metric.get_global_rect()), "Every metric remains fully visible.")
	_expect(menus._round_hud_labels.size() == 4, "Round, timer, apples and wallet remain present.")
	await _dispose(menus)


func test_resize_preserves_hud_controls_and_values() -> void:
	var menus = await _menu("playing")
	var timer: Label = menus._round_hud_labels["time"]
	var identifier: int = timer.get_instance_id()
	menus.pulse_score()
	menus.set_viewport_layout(Rect2(-350, 0, 1436, 720), Rect2(-326, 24, 744, 620))
	menus.update_round_hud({"time_text": "00:09", "remaining_seconds": 9.0, "round_apples": 13})
	_expect(menus._round_hud_labels["time"].get_instance_id() == identifier,
		"Resize and timer updates reuse the existing native controls.")
	_expect(timer.text == "00:09" and menus._round_hud_labels["apples"].text == "13",
		"Timer and apple count remain live after a layout change.")
	_expect(timer.get_theme_color("font_color").is_equal_approx(menus.CORAL), "Last ten seconds retain the urgent timer colour.")
	await _dispose(menus)


func test_overlay_actions_center_in_wide_canvas() -> void:
	var menus = await _menu("pause")
	var canvas := Rect2(-350, 0, 1436, 720)
	menus.set_viewport_layout(canvas, Rect2(-326, 24, 744, 620))
	for screen in ["pause", "round_complete", "game_over", "victory"]:
		menus.show_screen(screen, _context())
		await _tree.process_frame
		for button in menus.action_buttons.values():
			_expect(canvas.encloses(button.get_global_rect()), "Overlay action remains inside the wide canvas: " + screen)
		_expect(menus._overlay_nodes.size() > 0, "Overlay window participates in centring.")
	await _dispose(menus)


func test_button_tweens_are_bounded_and_ui_runs_in_pause() -> void:
	var menus = await _menu("main")
	var button: Button = menus.action_buttons["play"]
	_expect(button.get_theme_color("font_color").is_equal_approx(Design.TEXT),
		"Primary button labels keep readable contrast on comic selected frames.")
	var geometry: Rect2 = button.get_rect()
	for index in range(20):
		button.mouse_entered.emit()
		button.mouse_exited.emit()
		button.button_down.emit()
		button.button_up.emit()
	menus.set_animations_paused(true)
	menus.show_screen("settings", _context())
	await _tree.create_timer(0.22).timeout
	_expect(is_equal_approx(menus._content.modulate.a, 1.0), "Menu transition completes while gameplay animations are paused.")
	_expect(menus._content.position == Vector2.ZERO, "Transitions never shift native click targets.")
	_expect(geometry.size.x > 0.0, "Original action geometry was nonempty.")
	_expect(menus.action_buttons.has("graphics"), "Settings exposes the new graphics area.")
	await _dispose(menus)


func test_storage_warning_uses_responsive_footer() -> void:
	var data: Dictionary = _context()
	data["mode"] = "classic"
	data["database_error"] = "The deliberate storage fixture is unavailable."
	var menus = await _menu("playing", data)
	var board := Rect2(44, 116, 648, 540)
	menus.set_viewport_layout(Rect2(0, 0, 736, 720), board)
	_expect(menus._footer_label.text.contains("Speicherfehler"), "Storage errors remain visible during play.")
	_expect(not board.intersects(menus._footer_label.get_global_rect()), "Storage warning remains outside the board.")
	for metric in menus._hud_metrics:
		_expect(not metric.get_global_rect().intersects(menus._footer_label.get_global_rect()), "Storage errors cannot cover a score card.")
	await _dispose(menus)
