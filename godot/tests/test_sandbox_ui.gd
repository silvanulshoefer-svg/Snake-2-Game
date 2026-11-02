extends RefCounted
## UI-only snapshots and input events. Never reads personal preferences/scores.

const Menus = preload("res://scripts/ui/snake_menus.gd")
const View = preload("res://scripts/ui/sandbox_menu_view.gd")
const Router = preload("res://scripts/input/input_router.gd")
const PowerUps = preload("res://scripts/powerups/power_up_manager.gd")
const Rounds = preload("res://scripts/roguelike/round_schedule.gd")
const Enemies = preload("res://scripts/enemies/enemy_balance.gd")
const Names = preload("res://scripts/data/enemy_appearance_catalog.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _actions: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_main_and_mode_menu_offer_sandbox", "test_all_regular_rounds_names_and_durations", "test_all_registered_products_grouped_with_maximums", "test_round_and_product_buttons_emit_intentions", "test_level_picker_and_charge_controls", "test_infinite_wallet_never_disables_catalog", "test_update_preserves_tab_scroll_focus_and_controls", "test_responsive_tabs_scroll_and_fixed_actions", "test_sandbox_specific_death_and_completion", "test_hud_infinity_is_explicit_and_normal_wallet_unchanged", "test_f1_gate_echo_release_and_paused_menu", "test_player_values_and_no_snapshot_mutation", "test_existing_enemy_picker_excludes_bosses_and_carries_count", "test_mode_error_warnings_leave_sandbox_and_back_accessible"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures.append("Sandbox UI / " + _case + ": " + detail)


func _snapshot() -> Dictionary:
	var manager := PowerUps.new(1)
	manager.register_run_power_ups()
	var rounds: Array[Dictionary] = []
	for number in range(1, Rounds.ROUND_COUNT + 1):
		var id: String = Enemies.enemy_id_for_round(number)
		rounds.append({"round_number": number, "enemy_id": id, "enemy_name": Names.ENEMY_LABELS[id], "duration": Rounds.duration_for(number)})
	var products: Array[Dictionary] = []
	for id in manager.registered_ids():
		var product: Dictionary = manager._definition_snapshot(id)
		product.merge({"icon_glyph": "◆", "activation_key": 1 if id == "frost_wave" else 0,
			"current_description": "Aktuelle Testbeschreibung", "next_description": product.description,
			"next_price": product.price, "max_charges": 2, "cooldown_remaining": 0.0, "active_remaining": 0.0}, true)
		products.append(product)
	return {"active": true, "immortal": false, "timer_paused": false, "enemies_paused": false,
		"game_speed": 1.0, "player_speed": 1.0, "round_number": 3, "snake_length": 3,
		"in_session": false, "can_resume": false, "rounds": rounds, "powerups": products}


func _menus(screen: String = "sandbox_menu", snapshot: Dictionary = {}):
	var menus = Menus.new()
	menus.size = Vector2(736, 720)
	_tree.root.add_child(menus)
	menus.show_screen(screen, {"mode": "sandbox", "round_number": 3, "balance": 0, "sandbox": _snapshot() if snapshot.is_empty() else snapshot})
	menus.action_requested.connect(func(action: String) -> void: _actions.append(action))
	await _settle()
	return menus


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(node: Node) -> void:
	node.queue_free()
	await _settle()


func test_main_and_mode_menu_offer_sandbox() -> void:
	var menus = await _menus("main")
	_expect(menus.action_buttons.has("sandbox:open") and menus.action_buttons.has("play"), "Main keeps Play and adds Sandbox")
	menus.show_screen("modes", {"selected_mode": "roguelike"})
	_expect(menus.action_buttons.has("sandbox:open") and menus.action_buttons.has("mode:classic") and menus.action_buttons.has("mode:roguelike"), "All three mode entries coexist")
	await _dispose(menus)


func test_all_regular_rounds_names_and_durations() -> void:
	var menus = await _menus()
	var view = menus.sandbox_view
	_expect(view.round_buttons.size() == 20, "Twenty actual rounds are individually available")
	for number in range(1, 21):
		var text: String = view.round_buttons[number].text
		_expect(text.contains(Names.ENEMY_LABELS[Enemies.enemy_id_for_round(number)]) and text.contains("%d Sekunden" % int(Rounds.duration_for(number))), "Round metadata comes from actual code: %d" % number)
	await _dispose(menus)


func test_all_registered_products_grouped_with_maximums() -> void:
	var menus = await _menus()
	var view = menus.sandbox_view
	_expect(view.product_controls.size() == 22 and view.rarity_groups.size() == 5, "Registry catalog includes twenty_two products and five rarity groups")
	for product in view.data.powerups:
		var controls: Dictionary = view.product_controls[product.id]
		_expect(controls.level.item_count == int(product.max_level) + 1, "Every real level plus disabled is selectable")
	_expect(view.product_controls.burrow.level.item_count == 5, "Graben exposes all four levels")
	await _dispose(menus)


func test_round_and_product_buttons_emit_intentions() -> void:
	_actions.clear()
	var menus = await _menus()
	menus.action_buttons["sandbox:round:20"].pressed.emit()
	menus.action_buttons["sandbox:buy:frost_wave"].pressed.emit()
	_expect(_actions == ["sandbox:round:20", "sandbox:buy:frost_wave"], "Actions preserve exact chosen round/product")
	_expect(menus.sandbox_view.data.round_number == 3 and menus.sandbox_view.product_controls.frost_wave.level.selected == 0, "The view cannot change gameplay itself")
	await _dispose(menus)


func test_level_picker_and_charge_controls() -> void:
	_actions.clear()
	var menus = await _menus()
	var controls: Dictionary = menus.sandbox_view.product_controls.burrow
	controls.level.item_selected.emit(4)
	menus.action_buttons["sandbox:refill:burrow"].pressed.emit()
	menus.action_buttons["sandbox:end:burrow"].pressed.emit()
	_expect(_actions == ["sandbox:level:burrow:4", "sandbox:refill:burrow", "sandbox:end:burrow"], "Targeted level/refill/end controls use shared IDs")
	var snapshot := _snapshot()
	for product in snapshot.powerups:
		if product.id == "burrow":
			product.level = 4
			product.charges = 3
			product.remaining_cells = 5
	menus.update_sandbox_context({"sandbox": snapshot})
	_expect(not controls.activate.disabled and menus.sandbox_view._length.max_value == 479, "Shift-bound Graben can be tested directly and length reserves a free board cell")
	_expect(controls.status.text.contains("Aktiv 5 Felder") and not controls.status.text.contains("5.0 s"), "Cell-limited Graben status keeps its own unit")
	await _dispose(menus)


func test_infinite_wallet_never_disables_catalog() -> void:
	var menus = await _menus()
	for controls in menus.sandbox_view.product_controls.values(): _expect(not controls.buy.disabled, "Zero real wallet cannot block sandbox purchases")
	var snapshot: Dictionary = _snapshot()
	for product in snapshot.powerups:
		product.level = product.max_level
	menus.update_sandbox_context({"sandbox": snapshot})
	for controls in menus.sandbox_view.product_controls.values(): _expect(controls.buy.disabled and controls.max.disabled, "Maximum level prevents redundant upgrades")
	await _dispose(menus)


func test_update_preserves_tab_scroll_focus_and_controls() -> void:
	var menus = await _menus()
	var view = menus.sandbox_view
	view.tabs.current_tab = 1
	await _settle()
	var scroll: ScrollContainer = view.tabs.get_child(1)
	scroll.scroll_vertical = 220
	var original = view.product_controls.frost_wave.level
	original.grab_focus()
	await _settle()
	var saved_scroll: int = scroll.scroll_vertical
	var snapshot: Dictionary = _snapshot()
	snapshot.immortal = true
	menus.show_screen("sandbox_menu", {"mode": "sandbox", "sandbox": snapshot})
	await _settle()
	_expect(menus.sandbox_view == view and view.product_controls.frost_wave.level == original, "Snapshot refresh preserves all catalog nodes")
	_expect(view.tabs.current_tab == 1 and scroll.scroll_vertical == saved_scroll and original.has_focus(), "Tab, focus and scrolling survive refresh")
	await _dispose(menus)


func test_responsive_tabs_scroll_and_fixed_actions() -> void:
	var menus = await _menus()
	for dimensions in [Vector2(640, 576), Vector2(1280, 720), Vector2(2560, 1080)]:
		menus.set_viewport_layout(Rect2(Vector2.ZERO, dimensions), Rect2(32, 100, 550, 350))
		await _settle()
		var view = menus.sandbox_view
		_expect(Rect2(Vector2.ZERO, dimensions).encloses(Rect2(view.position, view.size)), "Sandbox panel fits canvas at " + str(dimensions))
		_expect(view.tabs.size.y > 100 and view.tabs.get_child_count() == 4, "All four tab bodies retain scrollable space")
		for action in ["sandbox:resume", "sandbox:exit"]:
			var button: Control = view.action_buttons[action]
			var local_rect := Rect2(view.get_global_transform().affine_inverse() * button.global_position, button.size)
			_expect(Rect2(Vector2.ZERO, view.size).encloses(local_rect), "Fixed footer stays on screen")
	await _dispose(menus)


func test_sandbox_specific_death_and_completion() -> void:
	var menus = await _menus("sandbox_death")
	for action in ["sandbox:restart", "sandbox:open", "sandbox:select", "sandbox:exit"]: _expect(menus.action_buttons.has(action), "Death offers sandbox action " + action)
	_expect(not menus.action_buttons.has("save") and not menus.action_buttons.has("shop_buy"), "Sandbox death cannot save scores or force normal shop")
	menus.show_screen("sandbox_complete", {"mode": "sandbox", "round_number": 20, "sandbox": _snapshot()})
	_expect(menus.action_buttons["sandbox:next"].disabled, "Round twenty cannot advance beyond schedule")
	await _dispose(menus)


func test_hud_infinity_is_explicit_and_normal_wallet_unchanged() -> void:
	var menus = await _menus("playing")
	_expect(menus.find_child("AppleBalanceValue", true, false).text == "∞", "Sandbox HUD uses explicit infinity")
	menus.show_screen("playing", {"mode": "roguelike", "balance": 13})
	_expect(menus.find_child("AppleBalanceValue", true, false).text == "13", "Ordinary wallet remains numeric")
	await _dispose(menus)


func test_f1_gate_echo_release_and_paused_menu() -> void:
	var router := Router.new()
	_tree.root.add_child(router)
	var hits: Array[int] = []
	router.sandbox_requested.connect(func() -> void: hits.append(1))
	var event := InputEventKey.new()
	event.keycode = KEY_F1
	event.pressed = true
	router._unhandled_key_input(event)
	_expect(hits.is_empty(), "F1 is inert outside sandbox")
	router.sandbox_enabled = true
	for playing in [true, false]:
		router.playing = playing
		router.paused = not playing
		router._unhandled_key_input(event)
	event.echo = true
	router._unhandled_key_input(event)
	event.echo = false
	event.pressed = false
	router._unhandled_key_input(event)
	_expect(hits.size() == 2, "F1 works playing and paused; release and echo cannot toggle twice")
	await _dispose(router)


func test_player_values_and_no_snapshot_mutation() -> void:
	var snapshot := _snapshot()
	var before := snapshot.duplicate(true)
	var menus = await _menus("sandbox_menu", snapshot)
	_actions.clear()
	var view = menus.sandbox_view
	view._length.value = 42
	view.action_buttons["sandbox:length_apply"].pressed.emit()
	view._speed.item_selected.emit(0)
	view._player_speed.item_selected.emit(6)
	_expect(_actions == ["sandbox:length:42", "sandbox:speed:0.25", "sandbox:player_speed:3.0"], "Player and simulation controls carry independent values")
	_expect(snapshot == before, "UI never mutates caller snapshots")
	await _dispose(menus)


func test_existing_enemy_picker_excludes_bosses_and_carries_count() -> void:
	var menus = await _menus()
	var view = menus.sandbox_view
	_expect(view._spawn_type.item_count == 18, "Only eighteen existing normal enemy types can be manually spawned")
	var ids: Array[String] = []
	for index in range(view._spawn_type.item_count): ids.append(str(view._spawn_type.get_item_metadata(index)))
	_expect(not "machine_worm" in ids and not "chaos_hydra" in ids and "gravity_core" in ids, "Bosses remain in their actual rounds")
	view._spawn_type.select(ids.find("gravity_core"))
	view._spawn_count.value = 8
	_actions.clear()
	view.action_buttons["sandbox:spawn_apply"].pressed.emit()
	_expect(_actions == ["sandbox:spawn:gravity_core:8"], "Spawn button emits chosen real type and bounded count")
	await _dispose(menus)


func test_mode_error_warnings_leave_sandbox_and_back_accessible() -> void:
	var menus = await _menus("modes")
	for errors in [{"database_error": "Fixture-Datenbankfehler"}, {"preferences_error": "Fixture-Einstellungsfehler"}, {"database_error": "Fixture-Datenbankfehler", "preferences_error": "Fixture-Einstellungsfehler"}]:
		menus.show_screen("modes", errors)
		var warnings: Array[Label] = []
		for child in menus._content.get_children():
			if child is Label and child.text.contains("Fixture-"): warnings.append(child)
		_expect(warnings.size() == 1, "Errors remain visible as one combined warning")
		for warning in warnings:
			_expect(warning.position.y >= 171 and warning.get_rect().end.y <= 202, "Warning uses the existing introductory warning line")
			for action in ["main", "sandbox:open", "mode:classic", "mode:roguelike"]:
				_expect(not warning.get_rect().intersects(menus.action_buttons[action].get_rect()), "Error text cannot cover mode action " + action)
	await _dispose(menus)
