extends Control
## Compact non-interactive HUD. Gameplay owns every charge and timer.
const Design = preload("res://scripts/ui/arcade_theme.gd")
const Icons = preload("res://scripts/presentation/active_ability_art.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
var state: Dictionary = {}
var compact: bool = false
var _shield: Label
var _portal: Label
var _burrow: Label
var _progress: ProgressBar
var _sprint: Label
var _phoenix: Label
var _slot_names: Array[Label] = []
var _slot_status: Array[Label] = []
var _slot_rects: Array[Rect2] = []
var _presented: bool = false
var _layout_signature: Array = []
var _slot_styles: Array[StyleBoxFlat] = []
var _slot_style_keys: Array[Vector3i] = []
var _panel_style: StyleBoxFlat = Design.box(Color("101e31"),8,Color("345272"))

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
	_sprint = Label.new()
	_sprint.name = "SprintStamina"
	_sprint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprint.add_theme_font_override("font", Design.font(true))
	_sprint.add_theme_font_size_override("font_size", 10)
	_sprint.add_theme_color_override("font_color", Color("65fff4"))
	add_child(_sprint)
	_phoenix = Label.new()
	_phoenix.name = "PhoenixStatus"
	_phoenix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phoenix.add_theme_font_override("font", Design.font(true))
	_phoenix.add_theme_font_size_override("font_size", 11)
	_phoenix.add_theme_color_override("font_color", Color("ffd36a"))
	add_child(_phoenix)
	for index in range(7):
		_slot_styles.append(null)
		_slot_style_keys.append(Vector3i(-1,-1,-1))
		var title := Label.new()
		title.name = "Ability%dName" % (index + 1)
		var status_label := Label.new()
		status_label.name = "Ability%dStatus" % (index + 1)
		for label in [title, status_label]:
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_font_override("font", Design.font(true))
			label.add_theme_font_size_override("font_size", 10)
			label.clip_text = true
			add_child(label)
		_slot_names.append(title)
		_slot_status.append(status_label)
	resized.connect(_layout)
	present(state)

func present(value: Dictionary) -> void:
	if _presented and state == value: return
	# Keep the comparison detached from caller-owned mutable slot dictionaries.
	state = value.duplicate(true)
	visible = state.has("slots") or int(state.get("shield_level", 0)) > 0 or int(state.get("portal_level", 0)) > 0 or int(state.get("burrow_level", 0)) > 0
	if not is_node_ready(): return
	_presented = true
	var extra: Dictionary = state.get("extended", {})
	_sprint.visible = float(extra.get("sprint_capacity",0)) > 0
	_sprint.text = "SPACE · %.1f/%.0f s" % [float(extra.get("stamina",0)),float(extra.get("sprint_capacity",0))]
	_sprint.tooltip_text = "Sprint: Leertaste halten · 1,5× Tempo · volle Regeneration in 8 s"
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
	var phoenix: Dictionary = state.get("phoenix", {})
	_phoenix.visible = state.has("slots") and int(phoenix.get("level", 0)) > 0
	_phoenix.text = "PHÖNIX %d · %d/%d" % [int(phoenix.get("level", 0)), int(phoenix.get("charges", 0)), int(phoenix.get("max_charges", 0))]
	for index in range(7):
		_slot_names[index].visible = state.has("slots")
		_slot_status[index].visible = state.has("slots")
		if not state.has("slots"): continue
		var slot: Dictionary = _slot(index)
		var level: int = int(slot.get("level", 0))
		var reserved: bool = bool(slot.get("reserved", false)) or index == 6
		_slot_names[index].text = "%d  %s" % [index + 1, _short_name(String(slot.get("id", "")))]
		if reserved: _slot_names[index].text = "7  FREI"
		status = "Gesperrt" if level == 0 else "St.%d · %d/%d" % [level, int(slot.get("charges", 0)), int(slot.get("max_charges", 0))]
		if reserved: status = "Reserviert"
		elif bool(slot.get("active", false)): status = "St.%d · %.1f s" % [level, float(slot.get("remaining", 0.0))]
		elif float(slot.get("cooldown", 0.0)) > 0.0: status = "St.%d · %.1f s" % [level, float(slot.cooldown)]
		elif String(slot.get("id", "")) == "time_slow" and level > 0: status = "St.%d · Bereit" % level
		_slot_status[index].text = status
		var tint: Color = Rarities.COLORS.get(String(slot.get("rarity", "")), Color("788596"))
		_slot_names[index].add_theme_color_override("font_color", tint if level > 0 else Color("8392a7"))
		_slot_status[index].add_theme_color_override("font_color", Color("e1edf7") if bool(slot.get("active", false)) else Color("a4b4c9"))
		_slot_names[index].tooltip_text = "%s · %s" % [String(slot.get("name", "Reserviert")), status]
	_layout()
	queue_redraw()

func _layout() -> void:
	if _shield == null: return
	var signature: Array = [size,compact,state.has("slots"),int(state.get("burrow_level",0))>0]
	if signature == _layout_signature: return
	_layout_signature = signature
	queue_redraw()
	if state.has("slots"):
		_layout_slots()
		return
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
	draw_style_box(_panel_style, Rect2(Vector2.ZERO, size))
	if state.has("slots"):
		_draw_slots()
		return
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


func _slot(index: int) -> Dictionary:
	var slots: Array = state.get("slots", [])
	return slots[index] if index < slots.size() and slots[index] is Dictionary else {"reserved": index == 6}


func preferred_height() -> float:
	if state.has("slots"):
		var extra: bool = not state.get("extended", {}).get("products", []).is_empty()
		return (148.0 if compact else 326.0) if extra else (112.0 if compact else 290.0)
	return 75.0 if int(state.get("burrow_level", 0)) > 0 else 52.0


func _layout_slots() -> void:
	_sprint.position = Vector2(7, 128 if compact else 306)
	_sprint.size = Vector2(size.x-60,20)
	_slot_rects.clear()
	var gap: float = 4.0
	var columns: int = 7 if compact else 2
	var width: float = (size.x - 12.0 - gap * (columns - 1)) / columns
	var row_height: float = 55.0 if compact else 46.0
	for index in range(7):
		var at := Vector2(6 + (index % columns) * (width + gap), 5 + (index / columns) * (row_height + gap))
		var rect := Rect2(at, Vector2(width, row_height))
		_slot_rects.append(rect)
		_slot_names[index].position = at + Vector2(5, 2)
		_slot_names[index].size = Vector2(width - 8, 15)
		_slot_status[index].position = at + Vector2(5, row_height - 17)
		_slot_status[index].size = Vector2(width - 8, 15)
	var top: float = 65.0 if compact else 207.0
	if compact:
		_shield.position = Vector2(9, top)
		_portal.position = Vector2(size.x * 0.5, top)
		_burrow.position = Vector2(9, top + 22)
		_phoenix.position = Vector2(size.x * 0.5, top + 22)
		for label in [_shield, _portal, _burrow, _phoenix]: label.size = Vector2(size.x * 0.5 - 16, 20)
		_progress.position = Vector2(10, top + 19)
		_progress.size = Vector2(size.x * 0.5 - 22, 2)
	else:
		for index in range(4):
			var label: Label = [_shield, _portal, _burrow, _phoenix][index]
			label.position = Vector2(9, top + index * 20)
			label.size = Vector2(size.x - 18, 20)
			label.add_theme_font_size_override("font_size", 10 if label == _burrow else 11)
		_progress.position = Vector2(10, top + 18)
		_progress.size = Vector2(size.x - 22, 2)
	_burrow.visible = int(state.get("burrow_level", 0)) > 0


func _draw_slots() -> void:
	var extra: Dictionary = state.get("extended", {})
	var products: Array = extra.get("products", [])
	if not products.is_empty():
		var top: float = 112.0 if compact else 290.0
		for index in range(products.size()):
			var product: Dictionary = products[index]
			var at := Vector2(7 + index * 23, top)
			if product.icon != null: draw_texture_rect(product.icon, Rect2(at, Vector2(18,18)), false)
		if float(extra.get("sprint_capacity", 0)) > 0:
			# Native Label owns the persistent font and accessible stamina text.
			var fraction: float = clampf(float(extra.stamina)/float(extra.sprint_capacity),0,1)
			draw_rect(Rect2(Vector2(size.x-49,top+24),Vector2(40,4)),Color("21334b"))
			draw_rect(Rect2(Vector2(size.x-49,top+24),Vector2(40*fraction,4)),Color("65fff4"))
	for index in range(_slot_rects.size()):
		var slot: Dictionary = _slot(index)
		var rect: Rect2 = _slot_rects[index]
		var owned: bool = int(slot.get("level", 0)) > 0
		var active: bool = bool(slot.get("active", false))
		var tint: Color = Rarities.COLORS.get(String(slot.get("rarity", "")), Color("647389"))
		var style_key := Vector3i(1 if active else 0,1 if owned else 0,int(tint.to_rgba32()))
		if style_key != _slot_style_keys[index]:
			_slot_style_keys[index] = style_key
			_slot_styles[index] = Design.box(Color("202846") if active else Color("142337"),5,tint if owned else Color("364355"))
		draw_style_box(_slot_styles[index], rect)
		if active: draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(3, rect.size.y - 4)), Color(tint, 0.8))
		var center: Vector2 = rect.position + Vector2(rect.size.x - 14, 23 if compact else 21)
		Icons.draw_icon(self, String(slot.get("id", "")), center, 7.0, tint if owned else Color("58697e"))
		if not owned and index != 6:
			draw_arc(center + Vector2(0, -1), 2.6, PI, TAU, 8, Color("b0bbcd"), 1.0, true)
			draw_rect(Rect2(center + Vector2(-3.5, -1), Vector2(7, 5)), Color("9ca9bd"))


func _short_name(id: String) -> String:
	return {"frost_wave": "FROST", "time_slow": "ZEIT", "shock_wave": "SCHOCK", "rewind": "RÜCKSPUL", "predator": "RAUBTIER", "doppelganger": "GEIST"}.get(id, "FREI")
