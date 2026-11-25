class_name PowerUpShopView
extends Control
## Persistent native shop controls. All purchase decisions belong to the domain.

signal action_requested(action: String)

const Design = preload("res://scripts/ui/arcade_theme.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const EffectLayer = preload("res://scripts/ui/comic_ui_effect_layer.gd")
const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const Card = preload("res://scripts/ui/power_up_shop_card.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const AppleIcon = preload("res://scripts/ui/apple_counter_icon.gd")

var cards: Array[Control] = []
var next_button: Button
var reroll_button: Button
var _offer_generation: int = -1
var action_buttons: Dictionary = {}
var focus_controls: Array[Control] = []
var data: Dictionary = {}
var closing: bool = false
var _title: Label
var _round_label: Label
var _wallet_caption: Label
var _wallet_count: Tween
var _wallet_visual := 0.0
var _wallet_value: Label
var _wallet_icon: Control
var _offers_caption: Label
var _offers_hint: Label
var _owned_caption: Label
var _owned_empty: Label
var _owned_scroll: ScrollContainer
var _owned_items: HBoxContainer
var _owned_details: AcceptDialog
var _owned_details_text: Label
var _owned_details_scroll: ScrollContainer
var _owned_signature: Array = []
var _retained_hint: Label
var _footer: Label
var _accent := Design.CYAN
var _content_rect := Rect2(32, 24, 672, 672)
var _wallet_rect := Rect2()
var _owned_rect := Rect2()
var _close_tween: Tween
var _rhythm_pulse: float = 0.0
var _rhythm_downbeat: float = 0.0
var _feedback: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	theme = Design.create()
	_title = _label("POWER-UP-SHOP", 31, Design.TEXT, true)
	_title.name = "ShopTitle"
	_round_label = _label("", 11, Design.MINT, true)
	_round_label.name = "ShopCompletedRound"
	_wallet_caption = _label("APFELGUTHABEN", 10, Design.MUTED, true)
	_wallet_value = _label("0", 29, Color("ffdb91"), true)
	_wallet_value.name = "ShopAppleBalance"
	_wallet_icon = AppleIcon.new()
	_wallet_icon.kind = "currency"
	_wallet_icon.name = "ShopAppleBalanceIcon"
	add_child(_wallet_icon)
	_offers_caption = _label("", 16, Design.TEXT, true)
	_offers_caption.name = "ShopOfferStatus"
	_offers_hint = _label("", 11, Design.MUTED)
	_offers_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for index in range(3):
		var card = Card.new()
		card.name = "ShopOffer%d" % index
		card.slot = index
		card.purchase_requested.connect(_request_purchase)
		add_child(card)
		cards.append(card)
	_owned_caption = _label("DEINE POWER-UPS", 10, Design.MUTED, true)
	_owned_empty = _label("Noch keine Power-ups gekauft.", 14, Design.MUTED)
	_owned_empty.name = "ShopOwnedEmpty"
	_owned_scroll = ScrollContainer.new()
	_owned_scroll.name = "ShopOwnedScroll"
	_owned_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_owned_scroll.follow_focus = true
	_owned_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_owned_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_owned_scroll)
	_owned_items = HBoxContainer.new()
	_owned_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_owned_items.add_theme_constant_override("separation", 8)
	_owned_items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_owned_scroll.add_child(_owned_items)
	next_button = AnimatedButton.new()
	next_button.name = "NextShopRound"
	next_button.text = "Nächste Runde  →"
	next_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next_button.custom_minimum_size = Vector2(0, 47)
	next_button.icon = Comic.navigation_icon("next")
	next_button.add_theme_constant_override("icon_max_width", 28)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		next_button.add_theme_color_override(key, Design.TEXT)
	next_button.add_theme_stylebox_override("normal", Comic.button_style("selected", true))
	next_button.pressed.connect(func() -> void:
		if not closing and not next_button.disabled:
			action_requested.emit("next_round"))
	add_child(next_button)
	reroll_button = AnimatedButton.new()
	reroll_button.name = "ShopReroll"
	reroll_button.add_theme_font_size_override("font_size", 13)
	reroll_button.custom_minimum_size = Vector2(0, 47)
	reroll_button.icon = Comic.navigation_icon("reroll")
	reroll_button.add_theme_constant_override("icon_max_width", 24)
	reroll_button.tooltip_text = "Einmal pro Shop gratis; Schicksalswürfel ermöglicht weitere Rerolls"
	reroll_button.pressed.connect(func() -> void:
		if not closing and not reroll_button.disabled:
			action_requested.emit("shop_reroll:%d" % int(data.get("shop", {}).get("session_id", 0))))
	add_child(reroll_button)
	_retained_hint = _label("Dein Guthaben bleibt erhalten.", 13, Design.MUTED)
	_retained_hint.name = "ShopSavedApplesPreview"
	_retained_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer = _label("Tab / Pfeiltasten  Auswählen   ·   Enter  Bestätigen   ·   ESC  Hauptmenü", 11, Design.MUTED)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback = EffectLayer.new()
	_feedback.name = "ShopComicFeedback"
	_feedback.z_index = 20
	add_child(_feedback)
	resized.connect(_layout)
	update_shop(data)
	_layout()


func _label(text: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var result := Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.clip_text = true
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	if bold:
		result.add_theme_font_override("font", Design.font(true))
	add_child(result)
	return result


func update_shop(context: Dictionary) -> void:
	var previous_snapshot: Dictionary = data.get("shop", {})
	data = context.duplicate(true)
	if not is_node_ready():
		return
	var snapshot: Dictionary = data.get("shop", {})
	_feedback.animations_enabled = bool(data.get("background_animations", true))
	var world: Dictionary = Catalog.background(str(data.get("background_id", "classic")))
	_accent = world.get("accent", Design.CYAN)
	var notice := str(data.get("event_reward_notice", ""))
	_round_label.text = notice if not notice.is_empty() else "RUNDE %02d ABGESCHLOSSEN" % int(snapshot.get("completed_round", data.get("round_number", 1)))
	_round_label.tooltip_text = _round_label.text
	_round_label.add_theme_font_size_override("font_size", 15 if not notice.is_empty() else 11)
	_wallet_value.text = "∞" if bool(snapshot.get("unlimited_balance", false)) else str(int(snapshot.get("balance", data.get("balance", 0))))
	_wallet_value.tooltip_text = _wallet_value.text + " Äpfel"
	var balance := int(snapshot.get("balance", 0))
	var previous_balance := int(previous_snapshot.get("balance", balance))
	if _feedback.animations_enabled and _wallet_value.text != "∞" and balance < previous_balance:
		var start := _wallet_visual if _wallet_count != null and _wallet_count.is_running() else float(previous_balance)
		if _wallet_count != null: _wallet_count.kill()
		_wallet_value.self_modulate.a = 0.0
		_wallet_visual = start
		_wallet_count = create_tween()
		_wallet_count.tween_method(_show_wallet_count, start, float(balance), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_wallet_count.tween_callback(func(): _wallet_value.self_modulate.a = 1.0; queue_redraw())
	elif balance != previous_balance or _wallet_value.text == "∞":
		if _wallet_count != null: _wallet_count.kill()
		_wallet_value.self_modulate.a = 1.0
	_retained_hint.text = "Dein Guthaben bleibt erhalten."
	if str(data.get("difficulty", "normal")) == "extreme":
		var saved_apples: int = int(data.get("extreme_saved_apples", data.get("balance", 0)))
		var extra: int = int(data.get("extreme_extra_segments", saved_apples))
		_retained_hint.text = "Gesparte Äpfel: %d → +%d Körpersegmente" % [saved_apples, extra]
		if extra < saved_apples: _retained_hint.text += " (Spielfeldlimit)"
	_retained_hint.tooltip_text = _retained_hint.text
	if not str(data.get("checkpoint_error", "")).is_empty():
		_retained_hint.text = str(data.checkpoint_error)
		_retained_hint.tooltip_text = _retained_hint.text
	_retained_hint.add_theme_color_override("font_color", Color("ff9b8d") if not str(data.get("checkpoint_error", "")).is_empty() else Design.MUTED)
	_retained_hint.add_theme_font_size_override("font_size", 12 if str(data.get("difficulty", "normal")) == "extreme" else 13)
	var empty: bool = bool(snapshot.get("empty", true))
	_offers_caption.text = (str(snapshot.get("message", "")) if not str(snapshot.get("message", "")).is_empty() else "Noch keine Power-ups verfügbar") if empty else "DEINE ANGEBOTE"
	_offers_hint.text = "" if empty else "FÜR DIESEN SHOPBESUCH FESTGELEGT"
	var message: String = str(snapshot.get("message", ""))
	if not message.is_empty() and not empty:
		_offers_hint.text = message
	_offers_hint.tooltip_text = message
	var offers: Array = snapshot.get("offers", [])
	action_buttons.clear()
	focus_controls.clear()
	for index in range(3):
		var offer: Dictionary = offers[index] if index < offers.size() and offers[index] is Dictionary else {}
		cards[index].update_offer(offer, index)
		cards[index].set_animations_enabled(_feedback.animations_enabled)
		cards[index].visible = offer.has("id")
		var identifier: String = "shop_buy:%d:%d" % [int(snapshot.get("session_id", 0)), index]
		cards[index].buy_button.name = "ShopBuy%d" % index
		action_buttons[identifier] = cards[index].buy_button
		if not cards[index].buy_button.disabled:
			focus_controls.append(cards[index].buy_button)
		if offer.has("id") and not closing: focus_controls.append(cards[index]._description_scroll)
	var owned: Array = snapshot.get("owned", [])
	_update_owned(owned)
	if not closing:
		for child in _owned_items.get_children(): focus_controls.append(child)
	_owned_caption.text = "DEINE POWER-UPS  ·  %d" % owned.size()
	_owned_empty.visible = owned.is_empty()
	_owned_scroll.visible = not owned.is_empty()
	var reroll: Dictionary = snapshot.get("reroll", {})
	var previous_reroll: Dictionary = previous_snapshot.get("reroll", {})
	if previous_snapshot.has("session_id") and previous_snapshot.session_id != snapshot.get("session_id"):
		if int(reroll.get("used", 0)) > int(previous_reroll.get("used", 0)):
			_feedback.play("reroll", Vector2(size.x * 0.5, 116), Vector2(220, 220))
		else:
			# Buying the final card immediately replaces the entire hand.
			for old_offer: Dictionary in previous_snapshot.get("offers", []):
				if old_offer.has("id") and not bool(old_offer.get("purchased", false)):
					var card = cards[int(old_offer.slot)]
					_feedback.play("purchase", card.position + Vector2(card.size.x * 0.5, 80), Vector2(112, 112))
					break
	reroll_button.visible = bool(reroll.get("visible", false))
	reroll_button.disabled = closing or not bool(reroll.get("can_reroll", false))
	var cost: int = int(reroll.get("cost", 0))
	var first_cost: int = int(reroll.get("first_cost", 0))
	reroll_button.tooltip_text = "Einmal pro Shop gratis; Schicksalswürfel ermöglicht weitere Rerolls" if first_cost == 0 else "Erste Neuladung für 2 Äpfel. Schicksalswürfel ermöglicht weitere Neuladungen."
	reroll_button.text = "Gratis neu laden" if cost == 0 else "Neu laden – %d %s" % [cost, "Apfel" if cost == 1 else "Äpfel"]
	if reroll_button.visible:
		action_buttons["shop_reroll:%d" % int(snapshot.get("session_id", 0))] = reroll_button
		if not reroll_button.disabled: focus_controls.append(reroll_button)
		_offers_hint.text = "SCHICKSALSWÜRFEL · ANGEBOTE NEU LADEN" if bool(reroll.get("paid_unlocked", false)) else ("EIN GRATIS-REROLL PRO SHOP" if first_cost == 0 else "EINE NEULADUNG PRO SHOP")
		if int(reroll.get("used", 0)) > 0 and not bool(reroll.get("paid_unlocked", false)):
			reroll_button.text = "Gratis-Reroll verbraucht" if first_cost == 0 else "Neuladung verbraucht"
	var next_round := int(snapshot.get("upcoming_round", int(data.get("round_number", 1)) + 1))
	next_button.text = "Zurück zur Sandbox" if bool(snapshot.get("sandbox_shop", false)) else "Runde %d starten" % next_round
	var generation: int = int(snapshot.get("session_id", 0))
	if _offer_generation >= 0 and generation != _offer_generation: play_entry()
	_offer_generation = generation
	action_buttons["next_round"] = next_button
	next_button.disabled = closing or bool(data.get("shop_entry_locked", false))
	if not next_button.disabled:
		focus_controls.append(next_button)
	_layout()
	queue_redraw()


func _update_owned(owned: Array) -> void:
	if _owned_signature == owned:
		return
	_owned_signature = owned.duplicate(true)
	for child in _owned_items.get_children():
		_owned_items.remove_child(child)
		child.queue_free()
	for item in owned:
		var name_text: String = str(item.get("name", item.get("id", "")))
		var detail: String = "Stufe %d" % int(item.get("level", 1))
		if int(item.get("charges", -1)) >= 0:
			detail += "  ·  %d Ladungen" % int(item.get("charges", 0))
		var tint: Color = Card.STYLES.get(str(item.get("rarity", "common")), Card.STYLES.common).color
		var button := AnimatedButton.new()
		button.text = name_text + "  ·  " + detail
		button.add_theme_color_override("font_color", tint)
		button.add_theme_font_size_override("font_size", 12)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = "Stufenwirkungen ansehen"
		button.custom_minimum_size.y = 32
		button.pressed.connect(_show_owned_details.bind(item))
		_owned_items.add_child(button)


func _show_owned_details(item: Dictionary) -> void:
	if closing: return
	if _owned_details == null:
		_owned_details = AcceptDialog.new()
		_owned_details.name = "OwnedAbilityDetails"
		_owned_details.ok_button_text = "Schliessen"
		_owned_details.exclusive = true
		_owned_details.min_size = Vector2i(440, 260)
		add_child(_owned_details)
		_owned_details_scroll = ScrollContainer.new()
		_owned_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_owned_details_scroll.focus_mode = Control.FOCUS_ALL
		_owned_details.add_child(_owned_details_scroll)
		_owned_details_text = Label.new()
		_owned_details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_owned_details_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_owned_details_scroll.add_child(_owned_details_text)
	var lines := PackedStringArray()
	var details: PackedStringArray = item.get("level_details", PackedStringArray([str(item.get("description", ""))]))
	for i in range(details.size()):
		lines.append("Stufe %d%s\n%s" % [i + 1, " · gekauft" if i + 1 == int(item.level) else "", details[i]])
	_owned_details.title = str(item.name)
	_owned_details_text.text = "\n\n".join(lines)
	_owned_details_scroll.scroll_vertical = 0
	_owned_details.popup_centered(Vector2i(520, 340))
	_owned_details_scroll.grab_focus()


func _request_purchase(slot: int) -> void:
	if closing:
		return
	var snapshot: Dictionary = data.get("shop", {})
	action_requested.emit("shop_buy:%d:%d" % [int(snapshot.get("session_id", 0)), slot])


func play_reward_notice() -> void:
	if not str(data.get("event_reward_notice", "")).is_empty() and _feedback.animations_enabled:
		_round_label.pivot_offset = _round_label.size * 0.5
		_round_label.scale = Vector2.ONE * 0.90
		_round_label.create_tween().tween_property(_round_label, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_entry() -> void:
	for index in range(cards.size()):
		cards[index].play_reveal(float(index) * 0.045)


func play_close(callback: Callable) -> bool:
	if closing or not is_inside_tree():
		return false
	closing = true
	for card in cards:
		card.set_closing(true)
	next_button.disabled = true
	reroll_button.disabled = true
	next_button.focus_mode = Control.FOCUS_NONE
	focus_controls.clear()
	_close_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_close_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_close_tween.tween_callback(callback)
	return true


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _layout() -> void:
	if next_button == null:
		return
	var width: float = minf(1120.0, maxf(600.0, size.x - 64.0))
	_content_rect = Rect2((size.x - width) * 0.5, 24, width, size.y - 48.0)
	var x: float = _content_rect.position.x
	var y: float = _content_rect.position.y
	var card_height: float = clampf(size.y - 360.0, 328.0, 380.0)
	var card_width: float = (width - 32.0) / 3.0
	_wallet_rect = Rect2(x + width - 190.0, y + 2, 190, 80)
	_place(_round_label, Rect2(x, y, width - 220, 22))
	_place(_title, Rect2(x, y + 25, width - 214, 48))
	_place(_wallet_caption, Rect2(_wallet_rect.position + Vector2(16, 9), Vector2(160, 18)))
	_place(_wallet_icon, Rect2(_wallet_rect.position + Vector2(15, 37), Vector2(29, 29)))
	_place(_wallet_value, Rect2(_wallet_rect.position + Vector2(54, 29), Vector2(120, 43)))
	_place(_offers_caption, Rect2(x, y + 94, width - 260, 26))
	_place(_offers_hint, Rect2(x + width - 350, y + 96, 350, 24))
	for index in range(cards.size()):
		_place(cards[index], Rect2(x + index * (card_width + 16.0), y + 130, card_width, card_height))
	var owned_y: float = y + 130.0 + card_height + 16.0
	_owned_rect = Rect2(x, owned_y, width, 83)
	_place(_owned_caption, Rect2(x + 16, owned_y + 6, width - 32, 21))
	_place(_owned_empty, Rect2(x + 16, owned_y + 32, width - 32, 30))
	_place(_owned_scroll, Rect2(x + 14, owned_y + 31, width - 28, 46))
	var actions_y: float = size.y - 80.0
	_place(next_button, Rect2(x + width - 246, actions_y, 246, 47))
	_place(reroll_button, Rect2(x, actions_y, minf(230, width - 260), 47))
	if reroll_button.visible:
		_place(_retained_hint, Rect2(x + 242, actions_y, maxf(0, width - 510), 47))
	else:
		_place(_retained_hint, Rect2(x, actions_y, width - 270, 47))
	_place(_footer, Rect2(x, size.y - 28, width, 22))
	queue_redraw()


func _show_wallet_count(value: float) -> void:
	_wallet_visual = value
	queue_redraw()


func _draw() -> void:
	# Preserve the selected world art behind the shop while keeping text readable.
	draw_rect(Rect2(Vector2.ZERO, size), Color(Design.INK, 0.38))
	var center: Vector2 = Vector2(size.x * 0.82, 115)
	for index in range(4):
		draw_arc(center, 90.0 + index * 38.0, 0.2, 4.3, 44, Color(_accent, 0.04 + _rhythm_pulse * 0.016 + _rhythm_downbeat * 0.01), 1.0, true)
	var x: float = _content_rect.position.x
	var y: float = _content_rect.position.y
	draw_line(Vector2(x, y + 84), Vector2(x + _content_rect.size.x, y + 84), Color("293b51"), 1.0, true)
	draw_line(Vector2(x, y + 84), Vector2(x + 112, y + 84), _accent.lerp(Color.WHITE, _rhythm_pulse * 0.08), 2.0, true)
	draw_style_box(Comic.stylebox("ui/panels/glass.png"), _wallet_rect)
	draw_style_box(Comic.stylebox("ui/shop/owned_strip.png"), _owned_rect)
	if is_instance_valid(_wallet_value) and _wallet_value.self_modulate.a == 0.0:
		draw_string(_wallet_value.get_theme_font("font"), _wallet_value.position + Vector2(0, 32),
			str(roundi(_wallet_visual)), HORIZONTAL_ALIGNMENT_LEFT, -1, _wallet_value.get_theme_font_size("font_size"), Design.MINT)


func set_rhythm_state(state: Dictionary, enabled: bool = true) -> void:
	var active: bool = enabled and bool(state.get("active", false))
	_rhythm_pulse = clampf(float(state.get("pulse", 0.0)), 0.0, 1.0) if active else 0.0
	_rhythm_downbeat = clampf(float(state.get("downbeat", 0.0)), 0.0, 1.0) if active else 0.0
	queue_redraw()
