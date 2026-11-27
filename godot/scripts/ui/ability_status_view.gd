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
var _slot_keys: Array[Label] = []
var _slot_names: Array[Label] = []
var _slot_status: Array[Label] = []
var _slot_rects: Array[Rect2] = []
var _presented: bool = false
var animate_feedback := true
var _layout_signature: Array = []
var _card_styles: Dictionary = {}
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
	_progress.add_theme_stylebox_override("background", _thin_bar(Color("21334b")))
	_progress.add_theme_stylebox_override("fill", _thin_bar(Color("65fff4")))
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
		var key := Label.new()
		key.name = "Ability%dKey" % (index + 1)
		for label in [key, title, status_label]:
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_font_override("font", Design.font(true))
			label.add_theme_font_size_override("font_size", 10)
			label.clip_text = true
			add_child(label)
		_slot_keys.append(key)
		_slot_names.append(title)
		_slot_status.append(status_label)
	resized.connect(_layout)
	present(state)

func present(value: Dictionary) -> void:
	if _presented and state == value: return
	# Keep the comparison detached from caller-owned mutable slot dictionaries.
	var previous_slots: Array = state.get("slots", [])
	state = value.duplicate(true)
	visible = state.has("slots") or int(state.get("shield_level", 0)) > 0 or int(state.get("portal_level", 0)) > 0 or int(state.get("burrow_level", 0)) > 0
	if not is_node_ready(): return
	_presented = true
	var extra: Dictionary = state.get("extended", {})
	var unlimited: bool = bool(extra.get("sprint_unlimited", false))
	_sprint.visible = unlimited or float(extra.get("sprint_capacity",0)) > 0
	_sprint.text = "%s · %.1f/%.0f s" % [AbilityCatalog.key_label(AbilityCatalog.SPRINT), float(extra.get("stamina",0)),float(extra.get("sprint_capacity",0))]
	_sprint.tooltip_text = "Sprint: %s halten · 1,5× Tempo · volle Regeneration in 8 s" % AbilityCatalog.key_label(AbilityCatalog.SPRINT)
	if unlimited:
		_sprint.text = "Sprint IV · %s · ∞" % AbilityCatalog.key_label(AbilityCatalog.SPRINT)
		_sprint.tooltip_text = "Unbegrenzte Sprint-Ausdauer"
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
		_slot_keys[index].visible = state.has("slots")
		_slot_names[index].visible = state.has("slots")
		_slot_status[index].visible = state.has("slots")
		if not state.has("slots"): continue
		var slot: Dictionary = _slot(index)
		var level: int = int(slot.get("level", 0))
		var reserved: bool = bool(slot.get("reserved", false)) or index == 6
		var ability_id: String = String(slot.get("id", ""))
		var auto: bool = bool(state.get("auto_abilities", {}).get(ability_id, true))
		_slot_keys[index].text = "—" if reserved else AbilityCatalog.key_label(ability_id) + (" · AUTO" if level > 0 and auto else "")
		_slot_keys[index].add_theme_color_override("font_color", Color("c5ecff") if level > 0 else Color("8392a7"))
		_slot_names[index].text = "Freier Slot" if reserved else String(slot.get("name", AbilityCatalog.LABELS.get(ability_id, "Fähigkeit")))
		status = "Gesperrt" if level == 0 else "St.%d · %d/%d" % [level, int(slot.get("charges", 0)), int(slot.get("max_charges", 0))]
		if reserved: status = "Reserviert"
		elif bool(slot.get("active", false)): status = "S%d · Aktiv %.1f s" % [level, float(slot.get("remaining", 0.0))]
		elif float(slot.get("cooldown", 0.0)) > 0.0: status = "S%d · Lädt %.1f s" % [level, float(slot.cooldown)]
		elif String(slot.get("id", "")) == "time_slow" and level > 0: status = "St.%d · Bereit" % level
		if String(slot.get("id", "")) == "predator" and level > 0:
			var charges: int = int(slot.get("charges", 0))
			status = "Raubtier: %d/1" % charges
			if bool(slot.get("active", false)): status += " · %.1f s" % float(slot.get("remaining", 0.0))
			elif charges == 0: status += " · Upgrade nötig"
		_slot_status[index].text = status
		if animate_feedback and level > 0 and index < previous_slots.size():
			var prior: Dictionary = previous_slots[index]
			var activated := bool(slot.get("active", false)) and not bool(prior.get("active", false))
			var ready_again := float(prior.get("cooldown", 0.0)) > 0 and float(slot.get("cooldown", 0.0)) <= 0
			if activated or ready_again or int(prior.get("level", 0)) < level:
				var label := _slot_status[index]
				var last: Tween = label.get_meta("pulse") if label.has_meta("pulse") else null
				if last != null: last.kill()
				label.scale = Vector2.ONE * 1.08
				var pulse := label.create_tween()
				label.set_meta("pulse", pulse)
				pulse.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
		var products: Array = state.get("extended", {}).get("products", [])
		return (148.0 if compact else 326.0) + _product_extra_height(products) if not products.is_empty() else (112.0 if compact else 290.0)
	return 75.0 if int(state.get("burrow_level", 0)) > 0 else 52.0


func _product_columns() -> int:
	return maxi(1, floori((maxf(208.0, size.x) - 14.0) / 27.0))


func _product_extra_height(products: Array) -> float:
	if _products_inline(): return 0.0
	var rows := maxi(0, ceili(float(products.size()) / _product_columns()) - 1)
	for product in products:
		if not str(product.get("status", "")).is_empty(): return rows * 29.0 + 12.0
	return rows * 29.0


func _products_inline() -> bool:
	return compact and size.x >= 1250.0


func _layout_slots() -> void:
	var products: Array = state.get("extended", {}).get("products", [])
	_sprint.position = Vector2(size.x * 0.75, 65) if _products_inline() else Vector2(7, (128 if compact else 306) + _product_extra_height(products))
	_sprint.size = Vector2(size.x * 0.25 - 55.0 if _products_inline() else size.x - 60.0, 20)
	_slot_rects.clear()
	var gap: float = 4.0
	var columns: int = 7 if compact else 2
	var width: float = (size.x - 12.0 - gap * (columns - 1)) / columns
	var row_height: float = 55.0 if compact else 46.0
	for index in range(7):
		var at := Vector2(6 + (index % columns) * (width + gap), 5 + (index / columns) * (row_height + gap))
		var rect := Rect2(at, Vector2(width, row_height))
		_slot_rects.append(rect)
		_slot_keys[index].position = at + Vector2(7, 0)
		_slot_keys[index].size = Vector2(maxf(1.0, width - 27.0), 14)
		_slot_names[index].position = at + Vector2(7, 14)
		_slot_names[index].size = Vector2(maxf(1.0, width - 11.0), 16)
		_slot_names[index].add_theme_font_size_override("font_size", 12 if compact else 10)
		_slot_keys[index].add_theme_font_size_override("font_size", 12 if compact else 10)
		_slot_status[index].add_theme_font_size_override("font_size", 12 if compact else 10)
		_slot_status[index].position = at + Vector2(7, row_height - 16)
		_slot_status[index].size = Vector2(maxf(1.0, width - 11.0), 15)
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
		var inline := _products_inline()
		var top: float = 61.0 if inline else (112.0 if compact else 290.0)
		var columns: int = products.size() if inline else _product_columns()
		var left: float = 190.0 if inline else 7.0
		for index in range(products.size()):
			var product: Dictionary = products[index]
			var at := Vector2(left + (index % columns) * 27, top + floori(float(index) / columns) * 29)
			if product.icon != null: draw_texture_rect(product.icon, Rect2(at, Vector2(23,23) if inline else Vector2(18,18)), false)
			var status := str(product.get("status", ""))
			if not status.is_empty():
				draw_string(Design.font(true), at + Vector2(0, 32 if inline else 25), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Design.TEXT)
		var unlimited: bool = bool(extra.get("sprint_unlimited", false))
		if unlimited or float(extra.get("sprint_capacity", 0)) > 0:
			# Native Label owns the persistent font and accessible stamina text.
			var fraction: float = 1.0 if unlimited else clampf(float(extra.stamina)/float(extra.sprint_capacity),0,1)
			var bar := Vector2(size.x - 49, top + 24 + _product_extra_height(products))
			draw_rect(Rect2(bar, Vector2(40,4)),Color("21334b"))
			draw_rect(Rect2(bar, Vector2(40*fraction,4)),Color("65fff4"))
	for index in range(_slot_rects.size()):
		var slot: Dictionary = _slot(index)
		var rect: Rect2 = _slot_rects[index]
		var owned: bool = int(slot.get("level", 0)) > 0
		var active: bool = bool(slot.get("active", false))
		var cooling_down: bool = float(slot.get("cooldown", 0.0)) > 0.0
		var tint: Color = Rarities.COLORS.get(String(slot.get("rarity", "")), Color("788596"))
		var fill := Color("1a2d40") if owned else Color("111c29")
		if active: fill = fill.lerp(tint, 0.30)
		elif cooling_down: fill = fill.darkened(0.2)
		draw_style_box(_card_style(fill, tint if owned else Color("39495c"), active), rect)
		var icon := Comic.powerup_icon(String(slot.get("id", ""))) if owned else null
		if icon != null:
			draw_texture_rect(icon, Rect2(rect.end.x - 21, rect.position.y + 3, 15, 15), false)


func _thin_bar(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(2)
	return style


func _card_style(fill: Color, tint: Color, active: bool) -> StyleBoxFlat:
	var key := [fill, tint, active]
	if not _card_styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = tint
		style.set_border_width_all(1)
		style.border_width_left = 3
		style.border_width_bottom = 3 if active else 1
		style.set_corner_radius_all(6)
		_card_styles[key] = style
	return _card_styles[key]
