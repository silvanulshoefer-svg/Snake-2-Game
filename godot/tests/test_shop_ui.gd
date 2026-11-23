extends RefCounted
## Synthetic UI-only offers never enter the production power-up registry.

const Menus = preload("res://scripts/ui/snake_menus.gd")
const Card = preload("res://scripts/ui/power_up_shop_card.gd")
const Design = preload("res://scripts/ui/arcade_theme.gd")
var _tree: SceneTree
var _failures: Array[String] = []
var _case: String = ""


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_failures.clear()
	var passed: int = 0
	for name in ["test_empty_pool_has_three_honest_slots", "test_shop_has_only_fixed_actions",
		"test_native_purchase_action_carries_session_and_slot", "test_unaffordable_and_purchased_cards_disable_input",
		"test_modern_shop_description_scroll", "test_refresh_preserves_controls_and_reveal", "test_snapshot_is_detached", "test_owned_levels_and_charges",
		"test_five_rarities_have_distinct_visual_styles", "test_responsive_shop_controls_fit_canvas",
		"test_cards_do_not_overlap_and_descriptions_stay_clear", "test_hover_animation_is_bounded",
		"test_comic_card_feedback_does_not_spawn_nodes", "test_close_is_single_and_disables_controls",
		"test_close_before_deferred_default_focus",
		"test_leaving_shop_removes_overlay", "test_boss_finish_has_hud_without_round_actions"]:
		_case = name
		var failures_before: int = _failures.size()
		await call(name)
		if _failures.size() == failures_before:
			passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value:
		_failures.append(_case + ": " + detail)


func _offer(slot: int, rarity: String = "rare") -> Dictionary:
	return {"slot": slot, "id": "ui_test_%d" % slot, "name": "UI-Prüfkarte %d" % slot,
		"description": "Isolierte Darstellung ohne registrierte Definition und ohne Spieleffekt.",
		"rarity": rarity, "price": 12 + slot, "level": 1, "max_level": 3, "charges": -1,
		"purchased": false, "can_buy": true, "reason": "", "icon": null}


func _context(populated: bool = false) -> Dictionary:
	return {"mode": "roguelike", "round_number": 10, "balance": 83, "background_id": "classic",
		"shop": {"session_id": 41, "completed_round": 10, "balance": 83, "active": true,
			"offers": [_offer(0, "common"), _offer(1, "legendary"), _offer(2, "galactic")] if populated else [{"slot": 0}, {"slot": 1}, {"slot": 2}],
			"owned": [], "empty": not populated, "message": ""}}


func _menu(populated: bool = false):
	var menus = Menus.new()
	menus.size = Vector2(736, 720)
	_tree.root.add_child(menus)
	menus.show_screen("shop", _context(populated))
	await _tree.process_frame
	await _tree.process_frame
	return menus


func _dispose(menus) -> void:
	menus.queue_free()
	await _tree.process_frame


func test_empty_pool_has_three_honest_slots() -> void:
	var menus = await _menu()
	_expect(menus.shop_view.cards.size() == 3, "The empty production pool still has exactly three clear offer slots.")
	_expect(menus.shop_view._offers_caption.text == "Noch keine Power-ups verfügbar", "The empty state explicitly explains the missing pool.")
	_expect(menus.shop_view._wallet_value.text == "83", "Existing run wallet is shown without a second balance.")
	for card in menus.shop_view.cards:
		_expect(str(card.offer.get("id", "")).is_empty() and card.buy_button.disabled,
			"No invented definition or enabled placeholder purchase.")
	_expect(menus.action_buttons["next_round"].has_focus(), "A shop with no offers can immediately continue by keyboard.")
	await _dispose(menus)


func test_shop_has_only_fixed_actions() -> void:
	var menus = await _menu(true)
	_expect(menus.action_buttons.size() == 4, "Exactly three purchase slots and one next-round action.")
	_expect(menus.shop_view.next_button.get_theme_color("font_color").is_equal_approx(Design.TEXT),
		"Next-round action retains readable text contrast on its comic selected frame.")
	for key in menus.action_buttons:
		_expect(key == "next_round" or key.begins_with("shop_buy:41:"), "No reroll or unrelated game action: " + key)
	await _dispose(menus)


func test_native_purchase_action_carries_session_and_slot() -> void:
	var menus = await _menu(true)
	var actions: Array[String] = []
	menus.action_requested.connect(func(action: String): actions.append(action))
	menus.action_buttons["shop_buy:41:1"].pressed.emit()
	_expect(actions == ["shop_buy:41:1"], "One native buy emits one session-qualified slot intention.")
	menus.action_buttons["next_round"].pressed.emit()
	_expect(actions == ["shop_buy:41:1", "next_round"], "The existing next-round action is preserved.")
	await _dispose(menus)


func test_unaffordable_and_purchased_cards_disable_input() -> void:
	var menus = await _menu(true)
	var data: Dictionary = _context(true)
	data.shop.offers[0].can_buy = false
	data.shop.offers[0].reason = "insufficient_balance"
	data.shop.offers[1].can_buy = false
	data.shop.offers[1].purchased = true
	menus.update_shop_context(data)
	var actions: Array[String] = []
	menus.action_requested.connect(func(action: String): actions.append(action))
	for index in [0, 1]:
		var button: Button = menus.shop_view.cards[index].buy_button
		_expect(button.disabled and button.focus_mode == Control.FOCUS_NONE, "Unavailable buy is disabled for mouse and keyboard.")
		_expect(not menus._focus_controls.has(button), "Disabled offers leave the focus loop.")
		button.pressed.emit()
	_expect(actions.is_empty(), "Even deliberately emitted stale disabled button signals cannot request a purchase.")
	_expect(menus.shop_view.cards[1].buy_button.text == "Gekauft", "Bought offer is clearly marked.")
	_expect(menus.shop_view.cards[0].buy_button.tooltip_text == "Nicht genug Äpfel.", "User-facing reason is readable rather than a domain code.")
	await _dispose(menus)


func test_refresh_preserves_controls_and_reveal() -> void:
	var menus = await _menu(true)
	await _tree.create_timer(0.8).timeout
	var card_ids: Array[int] = []
	for card in menus.shop_view.cards:
		card_ids.append(card.get_instance_id())
	var button_id: int = menus.action_buttons["next_round"].get_instance_id()
	var data: Dictionary = _context(true)
	data.shop.balance = 70
	data.balance = 70
	data.shop.offers[0].purchased = true
	data.shop.offers[0].can_buy = false
	menus.shop_view.cards[0].buy_button.grab_focus()
	menus.update_shop_context(data)
	_expect(menus.shop_view._wallet_value.text == "70", "Purchase refresh updates the visible shared wallet immediately.")
	_expect(menus.action_buttons["next_round"].get_instance_id() == button_id, "Wallet refresh reuses the next button.")
	for index in range(3):
		_expect(menus.shop_view.cards[index].get_instance_id() == card_ids[index], "Wallet refresh keeps every offer card instance.")
		if index == 0:
			_expect(menus.shop_view.cards[index]._effect == "purchase",
				"A purchase uses its comic feedback without replaying the rarity glint.")
		else:
			_expect(menus.shop_view.cards[index]._effect != "rarity_glint",
				"A wallet refresh does not replay the comic rarity glint.")
	_expect(menus.action_buttons["next_round"].has_focus(), "Buying a focused offer moves focus to the available next action.")
	await _dispose(menus)


func test_snapshot_is_detached() -> void:
	var menus = await _menu(true)
	var data: Dictionary = _context(true)
	menus.update_shop_context(data)
	data.shop.offers[0].name = "MUTATED"
	data.shop.balance = 1
	_expect(menus.shop_view.cards[0]._name_label.text == "UI-Prüfkarte 0", "External snapshot mutation does not alter displayed offers.")
	_expect(menus.shop_view._wallet_value.text == "83", "External mutation cannot alter displayed currency.")
	await _dispose(menus)


func test_owned_levels_and_charges() -> void:
	var menus = await _menu()
	var data: Dictionary = _context()
	data.shop.owned = [{"id": "test_inventory", "name": "Inventarprüfung", "rarity": "epic", "level": 3, "charges": 2, "level_details": PackedStringArray(["Erste Wirkung", "Zweite Wirkung", "Aktuelle Wirkung"])}]
	menus.update_shop_context(data)
	await _tree.process_frame
	await _tree.process_frame
	_expect(not menus.shop_view._owned_empty.visible and menus.shop_view._owned_scroll.visible, "Owned rows replace the empty inventory text.")
	var label: Button = menus.shop_view._owned_items.get_child(0)
	_expect(label.text.contains("Stufe 3") and label.text.contains("2 Ladungen"), "Owned entries show both levels and optional charges.")
	_expect(label.size.x > 120.0, "Inventory text has actual readable width inside its scrolling badge.")
	var id: int = label.get_instance_id()
	menus.update_shop_context(data)
	_expect(menus.shop_view._owned_items.get_child(0).get_instance_id() == id, "Unchanged inventory is not rebuilt.")
	label.pressed.emit()
	await _tree.process_frame
	_expect(menus.shop_view._owned_details.visible and menus.shop_view._owned_details_text.text.contains("Aktuelle Wirkung"),
		"Owned button opens the current and previous stage descriptions.")
	menus.shop_view._owned_details.hide()
	await _dispose(menus)


func test_modern_shop_description_scroll() -> void:
	var menus = await _menu(true)
	var data := _context(true)
	var description := "Vollständige Beschreibung mit einem langen Text. ".repeat(24)
	data.shop.offers[0].description = description
	menus.update_shop_context(data)
	await _tree.process_frame
	await _tree.process_frame
	var card = menus.shop_view.cards[0]
	var scroll: ScrollContainer = card._description_scroll
	_expect(card._description_label.text == description and card._description_label.max_lines_visible == -1,
		"Description keeps every line.")
	var bar := scroll.get_v_scroll_bar()
	_expect(bar.max_value > bar.page, "Long offer can scroll vertically.")
	scroll.scroll_vertical = 48
	_expect(scroll.scroll_vertical > 0, "The visible description can move.")
	await _dispose(menus)


func test_five_rarities_have_distinct_visual_styles() -> void:
	_expect(Card.STYLES.size() == 5, "Exactly the five approved rarity styles exist.")
	var colors: Array[Color] = []
	for rarity in ["common", "rare", "epic", "legendary", "galactic"]:
		var style: Dictionary = Card.STYLES[rarity]
		_expect(not colors.has(style.color), "Every rarity has a distinct readable accent.")
		colors.append(style.color)
	_expect(Card.STYLES.galactic.rank > Card.STYLES.legendary.rank, "Galactic has the strongest cosmetic tier.")


func test_responsive_shop_controls_fit_canvas() -> void:
	var menus = await _menu(true)
	for canvas in [Rect2(0, 0, 736, 720), Rect2(-55, -20, 846, 762),
		Rect2(-240, -11, 1216, 742), Rect2(-180, -11, 1096, 742), Rect2(-512, -11, 1760, 742)]:
		menus.set_viewport_layout(canvas, Rect2(32, 106, 672, 560))
		for button in menus.action_buttons.values():
			_expect(canvas.encloses(button.get_global_rect()), "Every action stays clickable inside the resized shop.")
		for card in menus.shop_view.cards:
			_expect(canvas.encloses(card.get_global_rect()), "All three cards stay fully visible at every aspect ratio.")
		_expect(menus.shop_view.cards[0].position.y == menus.shop_view.cards[2].position.y, "Cards remain side by side.")
	await _dispose(menus)


func test_cards_do_not_overlap_and_descriptions_stay_clear() -> void:
	var menus = await _menu(true)
	var cards: Array = menus.shop_view.cards
	for index in range(3):
		var card = cards[index]
		for other in range(index + 1, 3):
			_expect(not card.get_rect().intersects(cards[other].get_rect()), "Cards never overlap.")
		var content_rect := Rect2(Vector2.ZERO, card.size).grow(-24.0)
		for control in [card._slot_label, card._description_scroll, card.buy_button]:
			_expect(content_rect.encloses(control.get_rect()), "Offer content stays clear of the painted frame.")
		_expect(not card._description_scroll.get_rect().intersects(card._price_label.get_rect()), "Descriptions cannot cover the price.")
		_expect(not card._description_scroll.get_rect().intersects(card.buy_button.get_rect()), "Descriptions cannot cover purchase targets.")
		_expect(card._icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Decorative icon does not swallow clicks.")
		_expect(card._description_label.tooltip_text == card._description_label.text, "Long description remains available through its native tooltip.")
	_expect(not menus.shop_view._owned_rect.intersects(menus.shop_view.next_button.get_rect()), "Inventory and next-round action remain separate.")
	await _dispose(menus)


func test_hover_animation_is_bounded() -> void:
	var menus = await _menu(true)
	var card = menus.shop_view.cards[1]
	var rect: Rect2 = card.get_rect()
	for index in range(60):
		card.mouse_entered.emit()
		card.mouse_exited.emit()
	await _tree.create_timer(0.22).timeout
	_expect(card.get_rect() == rect, "Card hover never shifts the native click geometry.")
	_expect(card.self_modulate.is_equal_approx(Color.WHITE),
		"Rapid hover ends at the latest state without accumulated lag.")
	_expect(card._hover_tween == null or not card._hover_tween.is_running(), "Only a bounded hover tween remains.")
	await _dispose(menus)


func test_comic_card_feedback_does_not_spawn_nodes() -> void:
	var menus = await _menu(true)
	var card = menus.shop_view.cards[2]
	var count: int = card.get_child_count()
	for index in range(2400):
		card._process(1.0 / 144.0)
	_expect(card.get_child_count() == count, "Comic feedback uses a bounded draw layer without spawned nodes.")
	_expect(card._effect_age >= 0.0 and card._effect_age <= 0.5,
		"One-shot comic effect time stays within its six-frame lifetime.")
	_expect(card._effect.is_empty(), "Comic card feedback retires after one pass.")
	await _dispose(menus)


func test_close_is_single_and_disables_controls() -> void:
	var menus = await _menu(true)
	var completed: Array[int] = []
	_expect(menus.close_shop(func(): completed.append(1)), "First close starts the short transition.")
	_expect(not menus.close_shop(func(): completed.append(2)), "Reentrant next action cannot queue another transition.")
	for button in menus.action_buttons.values():
		_expect(button.disabled, "Closing disables every purchase and continuation target immediately.")
	await _tree.create_timer(0.22).timeout
	_expect(completed == [1], "Close completion runs once.")
	await _dispose(menus)


func test_leaving_shop_removes_overlay() -> void:
	var menus = await _menu()
	var old = menus.shop_view
	menus.show_screen("main", {})
	await _tree.process_frame
	_expect(menus.shop_view == null and not is_instance_valid(old), "No hidden shop control survives on other menus.")
	_expect(menus.action_buttons.has("play") and not menus.action_buttons.has("next_round"), "Main menu has only its existing controls.")
	await _dispose(menus)


func test_close_before_deferred_default_focus() -> void:
	var menus = Menus.new()
	menus.size = Vector2(736, 720)
	_tree.root.add_child(menus)
	menus.show_screen("shop", _context())
	var completed: Array[int] = []
	_expect(menus.close_shop(func(): completed.append(1)), "A fast next action may precede the deferred focus callback.")
	await _tree.process_frame
	await _tree.process_frame
	_expect(not menus.action_buttons["next_round"].has_focus(), "A closing disabled next button never receives default focus.")
	_expect(menus.action_buttons["next_round"].focus_mode == Control.FOCUS_NONE, "Closing still releases keyboard focus.")
	await _tree.create_timer(0.22).timeout
	_expect(completed == [1], "Skipping stale focus does not interrupt the close callback.")
	await _dispose(menus)


func test_boss_finish_has_hud_without_round_actions() -> void:
	var menus = await _menu()
	menus.show_screen("boss_finish", {"mode": "roguelike", "round_number": 10, "boss_name": "MASCHINENWURM"})
	_expect(menus._hud_root != null and menus.action_buttons.is_empty(), "Worm dissolves in a HUD-only state before the shop.")
	_expect(menus._footer_label.text.contains("MASCHINENWURM"), "Boss finish retains its existing pausable presentation hint.")
	await _dispose(menus)
