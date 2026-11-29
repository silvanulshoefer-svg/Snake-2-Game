extends Control
## Cards are reused while time, charges and status change.
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const Keys = preload("res://scripts/powerups/active_ability_catalog.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const ROW := 49.0
const CARD_WIDTH := 190.0
const COLORS := {"ready": Color("76f6c6"), "active": Color("ffde81"),
	"cooldown": Color("87c7ff"), "spent": Color("a0a8b4"), "passive": Color("c39bff")}

var state: Dictionary = {}
var compact := false
var animate_feedback := true
var _cards: Dictionary = {}
var _rows: Array[Dictionary] = []
var _last_layout: Array = []
var _layout_width := -1.0
var _rects: Array[Rect2] = []
var _scroll := 0.0
var _panel := Comic.stylebox("ui/panels/glass.png")


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	present(state)


func present(value: Dictionary) -> void:
	if state == value and not _cards.is_empty(): return
	state = value
	_layout_width = -1.0
	_rows.clear()
	var owned: Dictionary = value.get("hud_owned", {})
	var mapped: Dictionary = {}
	for slot: Dictionary in value.get("slots", []):
		if int(slot.get("level", 0)) <= 0: continue
		var id: String = slot.id
		mapped[id] = true
		var status := "ready" if bool(slot.get("available", false)) else "spent"
		var info := "Bereit" if status == "ready" else "Verbraucht"
		if bool(slot.get("active", false)):
			status = "active"
			info = "Aktiv %.1fs" % float(slot.get("remaining", 0.0))
		elif float(slot.get("cooldown", 0.0)) > 0.0:
			status = "cooldown"
			info = "Cooldown %.1fs" % float(slot.cooldown)
		var count := " · %d/%d" % [slot.charges, slot.max_charges] if int(slot.get("max_charges", 0)) > 0 else ""
		var auto := " · AUTO" if bool(value.get("auto_abilities", {}).get(id, true)) else ""
		_add(id, owned.get(id, slot), Keys.key_label(id) + auto + count + " · " + info, status)
	var extended: Dictionary = value.get("extended", {})
	var products: Dictionary = {}
	for product: Dictionary in extended.get("products", []): products[product.id] = product
	for id: String in owned:
		if mapped.has(id): continue
		var item: Dictionary = owned[id]
		match id:
			"shield":
				var n := int(value.get("shield_charges", 0))
				var cd := float(value.get("shield_recharge", 0.0))
				var protected := float(value.get("shield_grace", 0.0)) > 0.0
				var info := "Schutz aktiv" if protected else "%d Ladungen" % n
				if cd > 0.0: info += " · %.1fs" % cd
				elif n == 0 and not protected: info = "Verbraucht"
				_add(id, item, info, "active" if protected else "ready" if n > 0 else "cooldown" if cd > 0 else "spent")
			"phoenix":
				var phoenix: Dictionary = value.get("phoenix", {})
				_add(id, item, "%d/%d Wiederbelebungen" % [phoenix.get("charges", 0), phoenix.get("max_charges", 0)],
					"ready" if int(phoenix.get("charges", 0)) > 0 else "spent")
			"wall_portal":
				var unlimited := bool(value.get("portal_unlimited", false))
				var n := int(value.get("portal_charges", 0))
				_add(id, item, "∞ · Automatisch" if unlimited else "%d Nutzungen" % n, "ready" if unlimited or n > 0 else "spent")
			"burrow":
				var active := bool(value.get("burrow_active", false))
				var status := "active" if active else "ready" if bool(value.get("burrow_available", false)) else "spent"
				var info := "%d/%d · %s" % [value.get("burrow_remaining_uses", 0), value.get("burrow_max_uses", 0), Keys.key_label(id)]
				if active:
					info += " · %.1fs" % float(value.burrow_remaining_seconds) if item.level == 4 else " · %d Felder" % int(value.burrow_remaining_cells)
				_add(id, item, info, status)
			"sprint":
				var sprinting := bool(extended.get("sprinting", false))
				var stamina := float(extended.get("stamina", 0))
				var unlimited := bool(extended.get("sprint_unlimited", false))
				var info := "∞" if unlimited else "%.1f/%.0fs" % [stamina, extended.get("sprint_capacity", 0)]
				_add(id, item, Keys.key_label(id) + " · " + info, "active" if sprinting else "ready" if unlimited or stamina > 0 else "cooldown")
			"wormhole", "shield_drone", "golden_harvest":
				var charges := str(products.get(id, {}).get("status", ""))
				var spent := charges.begins_with("0/") if id != "golden_harvest" else false
				var cooldown := float(value.get("wormhole_cooldown", 0.0)) if id == "wormhole" else 0.0
				if cooldown > 0.0 and not spent: charges += " · %.1fs" % cooldown
				_add(id, item, charges, "spent" if spent else "cooldown" if cooldown > 0.0 else "ready")
			_:
				_rows.append({"id": id, "item": item, "info": "Passiv aktiv", "status": "passive", "small": true})
	var event_rounds := int(value.get("event_phoenix_rounds", 0))
	if event_rounds > 0:
		_add("event_phoenix", {"name": "Event-Phönix", "level": 0}, "1 Nutzung · %d R." % event_rounds, "ready")
	visible = not _rows.is_empty()
	_layout()


func _add(id: String, item: Dictionary, info: String, status: String) -> void:
	# Insert before passive icons, keeping the live abilities at the front.
	var index := _rows.size()
	while index > 0 and _rows[index - 1].small: index -= 1
	_rows.insert(index, {"id": id, "item": item, "info": info, "status": status, "small": false})


func _layout_rows(width: float) -> Array[Rect2]:
	if _layout_width == width: return _rects
	_layout_width = width
	_rects.clear()
	var x := 4.0
	var y := 3.0
	for row in _rows:
		var cell := 41.0 if row.small else minf(CARD_WIDTH, maxf(80.0, width - 8.0))
		if x > 4.0 and x + cell + 4.0 > width:
			x = 4.0
			y += ROW
		_rects.append(Rect2(x, y, cell, ROW - 4.0))
		x += cell + 4.0
	return _rects


func preferred_height(width: float = -1.0) -> float:
	var rects := _layout_rows(size.x if width < 0 else width)
	return 0.0 if rects.is_empty() else rects[-1].end.y + 4.0


func _layout() -> void:
	if not is_node_ready(): return
	var max_scroll := maxf(0.0, preferred_height() - size.y)
	_scroll = clampf(_scroll, 0.0, max_scroll)
	mouse_filter = Control.MOUSE_FILTER_PASS if max_scroll > 0.0 else Control.MOUSE_FILTER_IGNORE
	var signature := [size, _scroll, _rows.duplicate()]
	if signature == _last_layout: return
	_last_layout = signature
	var rects := _layout_rows(size.x)
	var used := {}
	for index in range(_rows.size()):
		var row := _rows[index]
		var id: String = row.id
		used[id] = true
		var card: Panel = _cards.get(id)
		if card == null:
			card = _create_card()
			_cards[id] = card
		var rect := rects[index]
		card.position = rect.position - Vector2(0, _scroll)
		card.size = rect.size
		var icon := card.get_node("Icon") as TextureRect
		var title := card.get_node("Title") as Label
		var body := card.get_node("Status") as Label
		var item: Dictionary = row.item
		var level := int(item.get("level", 0))
		var tint: Color = COLORS[row.status]
		icon.texture = item.get("icon") as Texture2D
		if icon.texture == null: icon.texture = Comic.powerup_icon("phoenix" if id == "event_phoenix" else id)
		if icon.texture == null: icon.texture = Comic.texture("ui/hud/" + ("shield" if id == "shield" else "cooldown") + ".png")
		card.tooltip_text = "%s%s\n%s\n%s" % [item.name, " · Stufe %d" % level if level > 0 else "", row.info, item.get("description", "")]
		title.text = "%s%s" % [item.name, " · %d" % level if level > 0 else ""]
		title.size.x = maxf(0.0, rect.size.x - 39.0)
		title.visible = not row.small
		title.add_theme_color_override("font_color", Rarities.COLORS.get(str(item.get("rarity", "")), Color.WHITE))
		body.text = row.info
		body.size.x = title.size.x
		body.visible = not row.small
		body.add_theme_color_override("font_color", tint)
		card.modulate = Color(0.68, 0.70, 0.76) if row.status == "spent" else Color.WHITE
		var previous: String = card.get_meta("status", "")
		var ready_again: bool = row.status == "ready" and previous in ["cooldown", "spent", "active"]
		if animate_feedback and ((row.status == "active" and previous != "active") or ready_again):
			icon.pivot_offset = icon.size * 0.5
			var old: Tween = card.get_meta("pulse_tween") if card.has_meta("pulse_tween") else null
			if old != null and old.is_valid(): old.kill()
			icon.scale = Vector2(0.82, 1.16) if ready_again else Vector2.ONE * 1.16
			icon.modulate = COLORS.ready if ready_again else Color.WHITE
			var pulse := card.create_tween().set_parallel(true)
			card.set_meta("pulse_tween", pulse)
			pulse.tween_property(icon, "scale", Vector2.ONE, 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pulse.tween_property(icon, "modulate", Color.WHITE, 0.28)
		card.set_meta("status", row.status)
	for id in _cards.keys():
		if used.has(id): continue
		_cards[id].queue_free()
		_cards.erase(id)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll += -ROW if event.button_index == MOUSE_BUTTON_WHEEL_UP else ROW
		_layout()
		accept_event()


func _create_card() -> Panel:
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", _panel)
	add_child(card)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.position = Vector2(6, 7)
	icon.size = Vector2(29, 29)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	for index in range(2):
		var label := Label.new()
		label.name = "Title" if index == 0 else "Status"
		label.position = Vector2(38, 4 + index * 17)
		label.add_theme_font_size_override("font_size", 11 if index == 0 else 10)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(label)
	return card
