class_name PowerUpShopCard
extends Control
## Presentation only: an offer is a detached, read-only shop snapshot.

signal purchase_requested(slot: int)

const Design = preload("res://scripts/ui/arcade_theme.gd")
const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const AppleIcon = preload("res://scripts/ui/apple_counter_icon.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const STYLES := {
	"common": {"label": "GEWÖHNLICH", "color": Rarities.COLORS.common, "secondary": Color("758498"), "rank": 1},
	"rare": {"label": "SELTEN", "color": Rarities.COLORS.rare, "secondary": Color("3d6fd6"), "rank": 2},
	"epic": {"label": "EPISCH", "color": Rarities.COLORS.epic, "secondary": Color("7950d2"), "rank": 3},
	"legendary": {"label": "LEGENDÄR", "color": Rarities.COLORS.legendary, "secondary": Color("d88b31"), "rank": 4},
	"galactic": {"label": "GALAKTISCH", "color": Rarities.COLORS.galactic, "secondary": Color("a394ff"), "rank": 5},
}

var offer: Dictionary = {}
var slot: int = 0
var buy_button: Button
var _slot_label: Label
var _rarity_label: Label
var _name_label: Label
var _description_label: Label
var _price_label: Label
var _price_icon: Control
var _icon: TextureRect
var _hover: float = 0.0
var _reveal: float = 0.0
var _clock: float = 0.0
var _hover_tween: Tween
var _reveal_tween: Tween
var _closing: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	_slot_label = _label("", 10, Design.MUTED, true)
	_slot_label.name = "OfferSlot"
	_rarity_label = _label("", 11, Design.MUTED, true)
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label = _label("", 22, Design.TEXT, true)
	_name_label.name = "OfferName"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.max_lines_visible = 2
	_description_label = _label("", 14, Design.MUTED)
	_description_label.name = "OfferDescription"
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_description_label.max_lines_visible = 4
	_price_label = _label("", 19, Color("ffdb91"), true)
	_price_label.name = "OfferPrice"
	_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_icon = AppleIcon.new()
	_price_icon.kind = "currency"
	add_child(_price_icon)
	_icon = TextureRect.new()
	_icon.name = "OfferIcon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	buy_button = AnimatedButton.new()
	buy_button.name = "BuyOffer"
	buy_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	buy_button.add_theme_font_size_override("font_size", 15)
	buy_button.pressed.connect(func() -> void:
		if not buy_button.disabled and not _closing:
			purchase_requested.emit(slot))
	add_child(buy_button)
	resized.connect(_layout)
	mouse_entered.connect(func() -> void: _animate_hover(1.0))
	mouse_exited.connect(func() -> void: _animate_hover(0.0))
	buy_button.focus_entered.connect(func() -> void: _animate_hover(1.0))
	buy_button.focus_exited.connect(func() -> void: _animate_hover(0.0))
	update_offer(offer, slot)
	_layout()


func _label(text: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", Design.font(true))
	add_child(label)
	return label


func update_offer(data: Dictionary, index: int) -> void:
	offer = data.duplicate(true)
	slot = index
	if not is_node_ready():
		return
	var empty: bool = str(offer.get("id", "")).is_empty()
	var style: Dictionary = rarity_style()
	_slot_label.text = "ANGEBOT %02d" % (slot + 1)
	if not empty:
		_slot_label.text += " · STUFE %d → %d" % [int(offer.get("level", 0)), mini(int(offer.get("level", 0)) + 1, int(offer.get("max_level", 1)))]
	_rarity_label.text = "" if empty else str(style.label)
	_rarity_label.add_theme_color_override("font_color", style.color)
	_name_label.text = "Kein Angebot" if empty else str(offer.get("name", ""))
	_name_label.tooltip_text = _name_label.text
	_name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_description_label.text = "Hier ist derzeit nichts verfügbar." if empty else str(offer.get("description", ""))
	_description_label.tooltip_text = _description_label.text
	_description_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_icon.texture = offer.get("icon") as Texture2D
	_icon.visible = not empty and _icon.texture != null
	_price_icon.visible = not empty
	_price_label.visible = not empty
	_price_label.text = "%d" % int(offer.get("price", 0))
	var purchased: bool = bool(offer.get("purchased", false))
	buy_button.text = "Nicht verfügbar" if empty else ("Gekauft" if purchased else "Kaufen")
	buy_button.disabled = _closing or empty or purchased or not bool(offer.get("can_buy", false))
	buy_button.focus_mode = Control.FOCUS_NONE if buy_button.disabled else Control.FOCUS_ALL
	var reason: String = str(offer.get("reason", ""))
	buy_button.tooltip_text = {
		"purchased": "In diesem Shop bereits gekauft.",
		"insufficient_balance": "Nicht genug Äpfel.",
		"maximum_level": "Maximale Stufe bereits erreicht.",
		"prerequisites": "Kaufvoraussetzungen noch nicht erfüllt.",
		"requirements": "Kaufvoraussetzungen noch nicht erfüllt.",
		"closed": "Dieser Shopbesuch ist beendet.",
		"busy": "Kauf wird verarbeitet.",
	}.get(reason, reason)
	var edge: Color = style.color
	buy_button.add_theme_stylebox_override("normal", Design.box(Color("182c3e"), 9, edge.darkened(0.42)))
	buy_button.add_theme_stylebox_override("hover", Design.box(Color("244252"), 9, edge))
	buy_button.add_theme_stylebox_override("pressed", Design.box(Color("2e525b"), 9, edge.lightened(0.15)))
	buy_button.add_theme_stylebox_override("disabled", Design.box(Color("172334"), 9, Color("304052")))
	buy_button.add_theme_color_override("font_disabled_color", Design.MINT if purchased else Color("8495ab"))
	_layout()
	queue_redraw()


func rarity_style() -> Dictionary:
	return STYLES.get(str(offer.get("rarity", "common")), STYLES.common)


func play_reveal(delay: float = 0.0) -> void:
	if _reveal_tween != null and _reveal_tween.is_valid():
		_reveal_tween.kill()
	_reveal = 0.0
	_reveal_tween = create_tween()
	if delay > 0.0:
		_reveal_tween.tween_interval(delay)
	_reveal_tween.tween_method(_set_reveal, 0.0, 1.0,
		0.6 if str(offer.get("rarity", "")) == "galactic" else 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_reveal(value: float) -> void:
	_reveal = value
	queue_redraw()


func set_closing(value: bool) -> void:
	_closing = value
	update_offer(offer, slot)


func _animate_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_method(_set_hover, _hover, target, 0.16)


func _set_hover(value: float) -> void:
	_hover = value
	queue_redraw()


func _layout() -> void:
	if buy_button == null:
		return
	var compact: bool = size.x < 236.0
	_slot_label.position = Vector2(16, 13)
	_slot_label.size = Vector2(size.x - 32, 20)
	_rarity_label.position = Vector2(12, 118)
	_rarity_label.size = Vector2(size.x - 24, 20)
	_name_label.position = Vector2(16, 144)
	_name_label.size = Vector2(size.x - 32, 52)
	_name_label.add_theme_font_size_override("font_size", 20 if compact else 23)
	_description_label.position = Vector2(18, 205)
	_description_label.size = Vector2(size.x - 36, maxf(26.0, size.y - 297.0))
	_description_label.add_theme_font_size_override("font_size", 13 if compact else 14)
	_price_icon.position = Vector2(size.x * 0.5 - 40.0, size.y - 88.0)
	_price_icon.size = Vector2(22, 22)
	_price_label.position = Vector2(size.x * 0.5 - 13.0, size.y - 92.0)
	_price_label.size = Vector2(62, 30)
	_icon.position = Vector2(size.x * 0.5 - 27, 52)
	_icon.size = Vector2(54, 54)
	buy_button.position = Vector2(14, size.y - 54)
	buy_button.size = Vector2(size.x - 28, 40)
	queue_redraw()


func _process(delta: float) -> void:
	_clock = fmod(_clock + minf(maxf(delta, 0.0), 0.1), 120.0)
	if str(offer.get("rarity", "")) in ["legendary", "galactic"]:
		queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 200.0:
		return
	var empty: bool = str(offer.get("id", "")).is_empty()
	var style: Dictionary = rarity_style()
	var accent: Color = Color("45566e") if empty else style.color
	var secondary: Color = style.secondary
	var rank: int = 0 if empty else int(style.rank)
	var frame: StyleBoxFlat = Design.box(Color("111c30"), 15, accent.darkened(0.27 if not empty else 0.0), 1)
	frame.shadow_size = 8
	frame.shadow_color = Color(0, 0, 0, 0.19)
	draw_style_box(frame, Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0))
	# Fixed draw-call budget. No particle nodes, spawned timers or looping tweens.
	for index in range(8):
		var factor: float = float(index) / 7.0
		var tint: Color = accent
		tint.a = (0.043 if empty else 0.075 + _hover * 0.035) * (1.0 - factor)
		draw_rect(Rect2(8, 8 + index * 24, size.x - 16, 25), tint)
	draw_line(Vector2(16, 39), Vector2(size.x - 16, 39), Color(accent, 0.28), 1.0, true)
	var center := Vector2(size.x * 0.5, 80)
	for index in range(3):
		draw_circle(center, 42.0 - index * 5.0, Color(accent, (0.015 if empty else 0.022) * (index + 1)), true, -1.0, true)
	draw_arc(center, 34.0, 0.0, TAU, 48, Color(accent, 0.2 if empty else 0.42), 1.0, true)
	if _icon == null or not _icon.visible:
		var radius: float = 12.0 if empty else 17.0
		var diamond := PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0),
			center + Vector2(0, radius), center + Vector2(-radius, 0), center + Vector2(0, -radius)])
		draw_polyline(diamond, Color(accent, 0.6 if empty else 0.95), 1.5, true)
		draw_circle(center, 3.0, Color(accent, 0.4 if empty else 0.8), true, -1.0, true)
	if rank > 0:
		for index in range(rank):
			var x: float = size.x * 0.5 + (float(index) - float(rank - 1) * 0.5) * 7.0
			draw_circle(Vector2(x, 110), 1.25, accent, true, -1.0, true)
	if rank >= 4:
		var pulse: float = 0.5 + sin(_clock * 2.2) * 0.5
		var border: StyleBoxFlat = Design.box(Color.TRANSPARENT, 15, Color(accent, 0.18 + pulse * 0.22 + _hover * 0.2), 2)
		border.draw_center = false
		draw_style_box(border, Rect2(Vector2.ONE * 4, size - Vector2.ONE * 8))
		var shine_y: float = 46.0 + fmod(_clock * 20.0, maxf(1.0, size.y - 130.0))
		draw_line(Vector2(6, shine_y), Vector2(6, shine_y + 32), Color(accent, 0.72), 2.0, true)
		draw_line(Vector2(size.x - 6, size.y - shine_y), Vector2(size.x - 6, size.y - shine_y - 32), Color(secondary, 0.65), 2.0, true)
	if rank == 5:
		for index in range(12):
			var phase: float = fmod(_clock * 0.08 + float(index) * 0.08333, 1.0)
			var x: float = 18.0 + fmod(float(index * 67), maxf(1.0, size.x - 36.0))
			var y: float = 48.0 + phase * 66.0
			var alpha: float = sin(phase * PI) * 0.6
			draw_circle(Vector2(x, y), 1.0 + float(index % 2) * 0.45, Color(accent.lerp(secondary, float(index % 3) * 0.5), alpha), true, -1.0, true)
		var opening: float = sin(_reveal * PI)
		if opening > 0.001:
			draw_arc(center, 35.0 + _reveal * 19.0, -PI + _reveal, PI + _reveal, 48,
				Color(accent, opening * 0.65), 2.0, true)
	if bool(offer.get("purchased", false)):
		var check_center := Vector2(size.x - 25, 24)
		draw_circle(check_center, 9.0, Color("254a42"), true, -1.0, true)
		draw_polyline(PackedVector2Array([check_center + Vector2(-4, 0), check_center + Vector2(-1, 3),
			check_center + Vector2(5, -4)]), Design.MINT, 1.6, true)
