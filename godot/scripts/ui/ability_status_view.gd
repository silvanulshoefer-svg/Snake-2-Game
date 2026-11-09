extends Control
## Compact non-interactive HUD. Gameplay owns every charge and timer.
const Design = preload("res://scripts/ui/arcade_theme.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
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
var _panel_style: StyleBoxTexture = Comic.stylebox("ui/panels/glass.png")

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
	_progress.add_theme_stylebox_override("background", Comic.stylebox("ui/controls/progress_track.png"))
	_progress.add_theme_stylebox_override("fill", Comic.stylebox("ui/controls/progress_fill.png"))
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
	_sprint.text = "%s · %.1f/%.0f s" % [AbilityCatalog.key_label(AbilityCatalog.SPRINT), float(extra.get("stamina",0)),float(extra.get("sprint_capacity",0))]
	_sprint.tooltip_text = "Sprint: %s halten · 1,5× Tempo · volle Regeneration in 8 s" % AbilityCatalog.key_label(AbilityCatalog.SPRINT)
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
	_burrow.text = "GRABEN %d · %s · %d/%d · %s" % [burrow_level, AbilityCatalog.key_label(AbilityCatalog.BURROW), remaining_uses, max_uses, status] if burrow_level > 0 else "GRABEN · –"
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
		var ability_id: String = String(slot.get("id", ""))
		_slot_names[index].text = "%s  %s" % [AbilityCatalog.key_label(ability_id), _short_name(ability_id)]
		if reserved: _slot_names[index].text = "FREI"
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
	_draw_status_icon("shield", at, 16.0)
	var fraction: float = 1.0 / 3.0 if int(state.get("burrow_level", 0)) > 0 else 0.5
	var portal := Vector2(size.x * fraction + 14, 14) if compact else Vector2(15, 37)
	_draw_status_icon("cooldown", portal, 16.0)
	if int(state.get("burrow_level", 0)) > 0:
		var burrow := Vector2(size.x * 2.0 / 3.0 + 14, 14) if compact else Vector2(15, 60)
		_draw_status_icon("cooldown", burrow, 16.0)


func _draw_status_icon(identifier: String, center: Vector2, dimension: float) -> void:
	var texture := Comic.texture("ui/hud/" + identifier + ".png")
	if texture != null:
		draw_texture_rect(texture, Rect2(center - Vector2.ONE * dimension * 0.5,
			Vector2.ONE * dimension), false)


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
		var text_left: float = 5.0 if width < 52.0 else minf(row_height - 2.0, 42.0)
		_slot_names[index].position = at + Vector2(text_left, 2)
		_slot_names[index].size = Vector2(maxf(0.0, width - text_left - (30.0 if width >= 52.0 else 28.0)), 15)
		_slot_status[index].position = at + Vector2(text_left, row_height - 17)
		_slot_status[index].size = Vector2(maxf(0.0, width - text_left - (30.0 if width >= 52.0 else 28.0)), 15)
	var top: float = 65.0 if compact else 207.0
	if compact:
		_shield.position = Vector2(9, top)
		_portal.position = Vector2(size.x * 0.5, top)
		_burrow.position = Vector2(9, top + 22)
		_phoenix.position = Vector2(size.x * 0.5, top + 22)
		for label in [_shield, _portal, _burrow, _phoenix]: label.size = Vector2(size.x * 0.5 - 16, 20)
		_progress.position = Vector2(10, top + 20)
		_progress.size = Vector2(size.x * 0.5 - 22, 2)
	else:
		for index in range(4):
			var label: Label = [_shield, _portal, _burrow, _phoenix][index]
			label.position = Vector2(9, top + index * 20)
			label.size = Vector2(size.x - 18, 20)
			label.add_theme_font_size_override("font_size", 10 if label == _burrow else 11)
		_progress.position = Vector2(10, top + 80)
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
		var cooling_down: bool = float(slot.get("cooldown", 0.0)) > 0.0
		draw_style_box(Comic.stylebox("ui/panels/base.png"), rect)
		var state_image := "slot_active" if active else ("slot_cooldown" if cooling_down else ("slot_selected" if owned else "slot_inactive"))
		var slot_texture := Comic.texture("ui/hud/" + state_image + ".png")
		var tile_size := minf(36.0 if not compact else 22.0, rect.size.y - 6.0)
		if rect.size.x < 52.0:
			tile_size = minf(tile_size, rect.size.x - 4.0)
		if slot_texture != null and tile_size > 0.0:
			var tile := Rect2(rect.position + Vector2(2.0, (rect.size.y - tile_size) * 0.5),
				Vector2.ONE * tile_size)
			draw_texture_rect(slot_texture, tile, false)
		var icon_dimension := minf(18.0, rect.size.y - 8.0)
		if rect.size.x < 52.0:
			icon_dimension = minf(icon_dimension, rect.size.x - 5.0)
		var icon_texture := Comic.powerup_icon(String(slot.get("id", ""))) if owned else null
		if icon_texture != null and icon_dimension > 0.0:
			var icon_center := rect.position + Vector2(rect.size.x - icon_dimension * 0.5 - 3.0,
				rect.size.y * 0.5)
			draw_texture_rect(icon_texture, Rect2(icon_center - Vector2.ONE * icon_dimension * 0.5,
				Vector2.ONE * icon_dimension), false)


func _short_name(id: String) -> String:
	return {"frost_wave": "FROST", "time_slow": "ZEIT", "shock_wave": "SCHOCK", "rewind": "RÜCKSPUL", "predator": "RAUBTIER", "doppelganger": "GEIST"}.get(id, "FREI")
