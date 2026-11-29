class_name PowerUpShopCard
extends Control
## Presentation only: an offer is a detached, read-only shop snapshot.

signal purchase_requested(slot: int)

const Design = preload("res://scripts/ui/arcade_theme.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const AppleIcon = preload("res://scripts/ui/apple_counter_icon.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
# The painted frame extends beyond the generic stylebox's content margins.
const FRAME_INSET := 26.0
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
var _description_scroll: ScrollContainer
var _description_label: Label
var _price_label: Label
var _price_icon: Control
var _icon: TextureRect
var animations_enabled: bool = true
var _effect: String = ""
var _effect_delay: float = 0.0
var _effect_age: float = 0.0
var _hover_tween: Tween
var _closing: bool = false


func _ready() -> void:
	set_process(false)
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
	_description_scroll = ScrollContainer.new()
	_description_scroll.name = "OfferDescriptionScroll"
	_description_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_description_scroll.focus_mode = Control.FOCUS_ALL
	add_child(_description_scroll)
	_description_label = _label("", 14, Design.TEXT)
	remove_child(_description_label)
	_description_scroll.add_child(_description_label)
	_description_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_description_label.clip_text = false
	_description_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_description_label.custom_minimum_size.x = 1.0
	_description_label.name = "OfferDescription"
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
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
	var was_purchased: bool = bool(offer.get("purchased", false))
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
	var description := "Hier ist derzeit nichts verfügbar." if empty else str(offer.get("description", ""))
	if _description_label.text != description:
		_description_label.text = description
		_description_scroll.scroll_vertical = 0
	_description_scroll.focus_mode = Control.FOCUS_NONE if empty else Control.FOCUS_ALL
	_description_label.tooltip_text = _description_label.text
	_description_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_icon.texture = offer.get("icon") as Texture2D
	_icon.visible = not empty and _icon.texture != null
	_price_icon.visible = not empty and not offer.get("event_free", false)
	_price_label.visible = not empty
	_price_label.text = "Gratis" if offer.get("event_free", false) else "%d" % int(offer.get("price", 0))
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
	buy_button.add_theme_stylebox_override("normal", Comic.button_style("normal", true))
	buy_button.add_theme_stylebox_override("hover", Comic.button_style("hover", true))
	buy_button.add_theme_stylebox_override("pressed", Comic.button_style("pressed", true))
	buy_button.add_theme_stylebox_override("disabled", Comic.button_style("disabled", true))
	buy_button.add_theme_color_override("font_disabled_color", Design.MINT if purchased else Color("8495ab"))
	if purchased and not was_purchased:
		_play_effect("purchase")
	_layout()
	queue_redraw()


func rarity_style() -> Dictionary:
	return STYLES.get(str(offer.get("rarity", "common")), STYLES.common)


func play_reveal(delay: float = 0.0) -> void:
	if not str(offer.get("id", "")).is_empty():
		_play_effect("rarity_glint", delay)


func set_animations_enabled(value: bool) -> void:
	animations_enabled = value
	if not value:
		set_process(false)
		_icon.scale = Vector2.ONE
		_effect = ""
		_effect_delay = 0.0
		_effect_age = 0.0
		queue_redraw()


func _play_effect(name: String, delay: float = 0.0) -> void:
	if not animations_enabled:
		return
	set_process(true)
	_effect = name
	_effect_delay = maxf(delay, 0.0)
	_effect_age = 0.0
	queue_redraw()


func set_closing(value: bool) -> void:
	_closing = value
	update_offer(offer, slot)


func _animate_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(self, "self_modulate", Color(1.0, 1.0, 1.0) if target == 0.0 else Color(1.05, 1.05, 1.05), 0.16)


func _layout() -> void:
	if buy_button == null:
		return
	var compact: bool = size.x < 236.0
	var content_width: float = size.x - 2.0 * FRAME_INSET
	_slot_label.position = Vector2(FRAME_INSET, FRAME_INSET)
	_slot_label.size = Vector2(content_width, 20)
	_rarity_label.position = Vector2(FRAME_INSET, 114)
	_rarity_label.size = Vector2(content_width, 20)
	_name_label.position = Vector2(FRAME_INSET, 138)
	_name_label.size = Vector2(content_width, 52)
	_name_label.add_theme_font_size_override("font_size", 20 if compact else 23)
	_description_scroll.position = Vector2(FRAME_INSET, 194)
	_description_scroll.size = Vector2(content_width, maxf(26.0, size.y - 296.0))
	_description_label.add_theme_font_size_override("font_size", 13 if compact else 14)
	_price_icon.position = Vector2(size.x * 0.5 - 40.0, size.y - 94.0)
	_price_icon.size = Vector2(22, 22)
	_price_label.position = Vector2(size.x * 0.5 - 13.0, size.y - 98.0)
	_price_label.size = Vector2(62, 30)
	_icon.position = Vector2(size.x * 0.5 - 19, 61)
	_icon.size = Vector2(38, 38)
	buy_button.position = Vector2(FRAME_INSET, size.y - 40.0 - FRAME_INSET)
	buy_button.size = Vector2(content_width, 40)
	queue_redraw()


func _process(delta: float) -> void:
	if animations_enabled and not _effect.is_empty():
		if _effect_delay > 0.0:
			_effect_delay = maxf(0.0, _effect_delay - delta)
		else:
			_effect_age = minf(_effect_age + minf(maxf(delta, 0.0), 0.1), 0.5)
			if _effect_age >= 0.5:
				_effect = ""
		set_process(not _effect.is_empty())
		_icon.pivot_offset = _icon.size * 0.5
		var kick := sin(PI * clampf(_effect_age / 0.24, 0, 1))
		_icon.scale = Vector2.ONE * (1.0 + kick * (0.15 if _effect == "purchase" else 0.07))
		queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 200.0:
		return
	var empty: bool = str(offer.get("id", "")).is_empty()
	draw_style_box(Comic.stylebox("ui/panels/base.png"),
		Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0))
	var rarity := str(offer.get("rarity", "common"))
	if rarity not in ["common", "rare", "epic", "legendary", "galactic"]:
		rarity = "common"
	var frame := Comic.stylebox("ui/shop/card_" + rarity + ".png")
	if frame != null:
		draw_style_box(frame, Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0))
	if not _effect.is_empty() and _effect_delay <= 0.0:
		var style := rarity_style()
		var rank: int = style.rank
		if rank >= 4:
			var ink = preload("res://scripts/presentation/arcade_ink.gd")
			var age := clampf(_effect_age / 0.5, 0.0, 1.0)
			var at := Vector2(size.x * 0.5, 80)
			ink.spiral(self, at, 44.0, age, 7 if rank == 5 else 4, style.color, rank == 5)
			if rank == 5: ink.stamp(self, at, 86.0, ink.VORTEX, -age, Color(style.color, 1.0 - age))
		if _effect == "purchase" or rank >= 4:
			preload("res://scripts/presentation/impact_art.gd").burst(self, Vector2(size.x * 0.5, 80), _effect_age / 0.5, 31.0 + rank * 4.0, style.color, 3 + rank, -PI / 2)
		var texture := Comic.effect_frame(_effect, mini(floori(_effect_age * 12.0), 5))
		if texture != null:
			var effect_size := Vector2(112, 112)
			var effect_rect := Rect2(Vector2(size.x * 0.5, 80) - effect_size * 0.5, effect_size)
			var alpha := 1.0 - clampf(_effect_age / 0.5, 0.0, 1.0)
			draw_texture_rect(texture, effect_rect, false, Color(1.0, 1.0, 1.0, alpha))
	if empty:
		return
