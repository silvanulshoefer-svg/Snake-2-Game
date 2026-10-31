extends Control
## Compact non-interactive HUD. Gameplay owns every charge and timer.
const Design = preload("res://scripts/ui/arcade_theme.gd")
var state: Dictionary = {}
var compact: bool = false
var _shield: Label
var _portal: Label
var _burrow: Label
var _progress: ProgressBar

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield = Label.new()
	_shield.name = "ShieldStatus"
	_portal = Label.new()
	_portal.name = "PortalStatus"
	_burrow = Label.new()
	_burrow.name = "BurrowStatus"
	for label in [_shield, _portal, _burrow]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", Design.font(true))
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color("a6ccff"))
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(label)
	_progress = ProgressBar.new()
	_progress.name = "ShieldRechargeProgress"
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.max_value = 1.0
	_progress.show_percentage = false
	for entry in [["background", Color("14253b")], ["fill", Color("579eff")]]:
		var style: StyleBoxFlat = Design.box(entry[1], 2)
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		_progress.add_theme_stylebox_override(entry[0], style)
	add_child(_progress)
	resized.connect(_layout)
	present(state)

func present(value: Dictionary) -> void:
	state = value.duplicate()
	visible = int(state.get("shield_level", 0)) > 0 or int(state.get("portal_level", 0)) > 0 or int(state.get("burrow_level", 0)) > 0
	if not is_node_ready(): return
	var recharge: float = float(state.get("shield_recharge", 0.0))
	var status: String = "bereit" if int(state.get("shield_charges", 0)) > 0 else ("%.1f s" % recharge if recharge > 0 else "verbraucht")
	_shield.text = "SCHILD %d · %s" % [int(state.get("shield_level", 0)), status] if int(state.get("shield_level", 0)) > 0 else "SCHILD · –"
	status = "∞" if bool(state.get("portal_unlimited", false)) else str(int(state.get("portal_charges", 0)))
	_portal.text = "PORTAL %d · %s" % [int(state.get("portal_level", 0)), status] if int(state.get("portal_level", 0)) > 0 else "PORTAL · –"
	var burrow_level: int = int(state.get("burrow_level", 0))
	var burrow_active: bool = bool(state.get("burrow_active", false))
	var burrow_ready: bool = bool(state.get("burrow_available", false))
	status = "bereit" if burrow_ready else "verbraucht"
	if burrow_active:
		status = "%.1f s" % float(state.get("burrow_remaining_seconds", 0.0)) if burrow_level == 4 else "%d Felder" % int(state.get("burrow_remaining_cells", 0))
	var remaining_uses: int = int(state.get("burrow_remaining_uses", 0))
	var max_uses: int = int(state.get("burrow_max_uses", 0))
	_burrow.text = "GRABEN %d · Shift · %d/%d · %s" % [burrow_level, remaining_uses, max_uses, status] if burrow_level > 0 else "GRABEN · –"
	_burrow.add_theme_color_override("font_color", Color("c9a5ff") if burrow_active or burrow_ready else Color("788596"))
	_shield.tooltip_text = _shield.text
	_portal.tooltip_text = _portal.text
	_burrow.tooltip_text = _burrow.text
	_progress.visible = int(state.get("shield_level", 0)) == 3
	_progress.value = 1.0 - recharge / maxf(0.001, float(state.get("shield_recharge_duration", 20.0)))
	_layout()
	queue_redraw()

func _layout() -> void:
	if _shield == null: return
	_shield.position = Vector2(27, 4)
	var fraction: float = 1.0 / 3.0 if int(state.get("burrow_level", 0)) > 0 else 0.5
	var width: float = size.x * fraction - 32 if compact else size.x - 34
	_shield.size = Vector2(width, 20)
	_portal.position = Vector2(size.x * fraction + 26, 4) if compact else Vector2(27, 27)
	_portal.size = Vector2(width, 20)
	_burrow.visible = int(state.get("burrow_level", 0)) > 0
	_burrow.position = Vector2(size.x * 2.0 / 3.0 + 26, 4) if compact else Vector2(27, 50)
	_burrow.size = Vector2(width, 20)
	_progress.position = Vector2(28, 25 if compact else 23)
	_progress.size = Vector2(size.x * fraction - 36 if compact else size.x - 39, 3)

func _draw() -> void:
	draw_style_box(Design.box(Color("101e31"), 8, Color("345272")), Rect2(Vector2.ZERO, size))
	var at := Vector2(15, 14)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -5), at + Vector2(5, -5), at + Vector2(4, 2), at + Vector2(0, 6), at + Vector2(-4, 2)]), Color("579eff"))
	var fraction: float = 1.0 / 3.0 if int(state.get("burrow_level", 0)) > 0 else 0.5
	var portal := Vector2(size.x * fraction + 14, 14) if compact else Vector2(15, 37)
	draw_arc(portal, 5.3, 0.3, TAU, 20, Color("aeb8c7"), 1.3, true)
	draw_arc(portal, 2.8, 1.0, TAU + 0.5, 16, Color("579eff"), 1.0, true)
	if int(state.get("burrow_level", 0)) > 0:
		var burrow := Vector2(size.x * 2.0 / 3.0 + 14, 14) if compact else Vector2(15, 60)
		var tint := Color("bd8aff") if bool(state.get("burrow_active", false)) or bool(state.get("burrow_available", false)) else Color("647083")
		draw_arc(burrow + Vector2(0, 4), 5.5, 0, PI, 14, Color(tint, 0.65), 1.5, true)
		draw_line(burrow + Vector2(3, -6), burrow + Vector2(-1, 1), tint, 1.8, true)
		draw_colored_polygon(PackedVector2Array([burrow + Vector2(-4, -1), burrow + Vector2(2, 2), burrow + Vector2(-3, 6), burrow + Vector2(-6, 3)]), tint)
