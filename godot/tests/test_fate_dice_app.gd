extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
const Main = preload("res://scenes/main.tscn")
var passed: int = 0
var failures: Array[String] = []
var tree: SceneTree
var viewport: SubViewport
var app
func check(value: bool, message: String) -> void:
	if value: passed += 1
	else: failures.append("fate_dice_app: " + message)
func settle() -> void:
	await tree.process_frame
	await tree.process_frame
func click(button: Button) -> void:
	await tree.create_timer(0.35).timeout
	var at: Vector2 = (button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,button.size)).get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at; event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		viewport.push_input(event,true)
		await tree.process_frame
	await settle()
func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../.artifacts/dice_native")
	DirAccess.make_dir_recursive_absolute(path)
	check(viewport.get_texture().get_image().save_png(path.path_join(name+".png")) == OK, "native screenshot " + name)
func snapshot() -> Dictionary: return app.power_up_manager.shop_snapshot()
func run(scene_tree: SceneTree) -> Dictionary:
	tree = scene_tree
	viewport = SubViewport.new(); viewport.size = Vector2i(1280,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_embed_subwindows = true
	tree.root.add_child(viewport)
	app = Main.instantiate(); app.automatic_ticks = false; app.import_legacy_scores = false
	var fixture: String = "user://tests/dice_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	app.database_path = fixture+".sqlite3"; app.preferences_path = fixture+".cfg"; app.display_preferences_path = fixture+".display.cfg"
	viewport.add_child(app); await settle(); app.set_process(false)
	app.activate("profile:unlocked")
	check(app.screen == "main" and app.database_error.is_empty(), "actual Main initializes")
	app.power_up_manager._definitions.clear()
	app.power_up_manager.register_definition(load("res://resources/powerups/fate_dice.tres"))
	RoundFixture.start(app, 1); app.round_manager.wallet.balance = 300
	app.advance(20); await settle()
	check(app.screen == "shop" and app.menus.shop_view.reroll_button.visible, "initial shop standard free button")
	await capture("dice_offer")
	await click(app.menus.shop_view.cards[0].buy_button)
	check(app.power_up_manager.ability_level("fate_dice") == 1 and app.menus.shop_view.reroll_button.visible, "actual purchase reveals button")
	check(app.menus.shop_view.reroll_button.text == "Gratis neu laden", "free caption")
	var before: int = app.round_manager.wallet.balance
	var old_session: int = int(snapshot().session_id)
	await click(app.menus.shop_view.reroll_button)
	check(snapshot().session_id != old_session and app.round_manager.wallet.balance == before and app.screen == "shop", "real free mouse reroll stays in shop")
	check(app.menus.shop_view.reroll_button.text == "Neu laden – 5 Äpfel", "paid caption level1")
	check(app.menus.shop_view.cards[0].offer.upgrade_level == 2, "reroll replaces purchased card with upgrade")
	await click(app.menus.shop_view.cards[0].buy_button)
	check(app.power_up_manager.ability_level("fate_dice") == 2 and snapshot().reroll.used == 1, "upgrade keeps free consumed")
	check(app.menus.shop_view.reroll_button.text == "Neu laden – 3 Äpfel", "immediate cheaper caption")
	before = app.round_manager.wallet.balance
	await click(app.menus.shop_view.reroll_button)
	check(app.round_manager.wallet.balance == before-3, "real paid mouse reroll")
	await click(app.menus.shop_view.cards[0].buy_button)
	check(app.power_up_manager.ability_level("fate_dice") == 3 and app.menus.shop_view.reroll_button.disabled, "max-only exhausted pool disables")
	check(app.menus.shop_view.reroll_button.text == "Neu laden – 1 Apfel", "level3 price visible even exhausted")
	await click(app.menus.shop_view.next_button); await tree.create_timer(0.25).timeout; await settle()
	check(app.screen == "playing" and app.round_manager.round_number == 2, "normal next round intact")
	app.power_up_manager.register_run_power_ups()
	app.advance(20); await settle()
	check(app.screen == "shop" and snapshot().reroll.cost == 0 and snapshot().reroll.used == 0, "new visit resets")
	await click(app.menus.shop_view.reroll_button)
	await tree.create_timer(0.35).timeout; await settle()
	await capture("dice_three_offers")
	for card in app.menus.shop_view.cards:
		check(card._reveal > 0.99 and not card.offer.is_empty(), "reveal animation completes")
	app.round_manager.wallet.balance = 0; app.menus.update_shop_context(app.context())
	old_session = snapshot().session_id
	check(app.menus.shop_view.reroll_button.disabled, "insufficient funds disables")
	app.activate("shop_reroll:%d" % old_session)
	check(snapshot().session_id == old_session and snapshot().balance == 0, "forged unaffordable action rejected")
	app.activate("main"); app.activate("sandbox:open"); await settle()
	check(app.screen == "sandbox_menu", "sandbox opens")
	for level in range(1,4):
		app.activate("sandbox:level:fate_dice:%d" % level)
		check(app.power_up_manager.ability_level("fate_dice") == level, "sandbox level selection")
		app.menus.sandbox_view.tabs.current_tab = 1
		app.menus.sandbox_view.action_buttons["sandbox:shop_test"].grab_focus()
		await tree.create_timer(0.3).timeout
		await settle()
		await capture("dice_sandbox_menu")
		await click(app.menus.sandbox_view.action_buttons["sandbox:shop_test"])
		check(app.screen == "shop" and snapshot().balance == 30, "sandbox finite testshop")
		if app.screen != "shop":
			app.queue_free(); await settle(); viewport.queue_free(); await settle()
			return {"passed": passed, "failures": failures}
		before = app.round_manager.round_number
		await click(app.menus.shop_view.reroll_button)
		await click(app.menus.shop_view.reroll_button)
		check(snapshot().balance == 30-[5,3,1][level-1] and snapshot().reroll.used == 2, "sandbox paid level%d" % level)
		check(app.round_manager.round_number == before, "sandbox reroll never starts round")
		await click(app.menus.shop_view.next_button)
		check(app.screen == "sandbox_menu", "sandbox returns to panel")
	app.menus.sandbox_view.tabs.current_tab = 1
	app.menus.sandbox_view.action_buttons["sandbox:shop_unlimited"].grab_focus()
	await tree.create_timer(0.3).timeout
	await click(app.menus.sandbox_view.action_buttons["sandbox:shop_unlimited"])
	check(app.menus.shop_view._wallet_value.text == "∞", "unlimited wallet display")
	for repeat in range(4): await click(app.menus.shop_view.reroll_button)
	check(snapshot().reroll.used == 4 and snapshot().reroll.cost == 1 and app.round_manager.wallet.balance == 0, "unlimited sandbox preserves count and run wallet")
	await capture("dice_sandbox")
	await click(app.menus.shop_view.next_button)
	app.activate("sandbox:round:3"); await settle()
	check(app.screen == "playing" and app.power_up_manager.ability_level("fate_dice") == 3, "sandbox gameplay still starts with inventory")
	app.queue_free(); await settle(); viewport.queue_free(); await settle()
	return {"passed": passed, "failures": failures}
