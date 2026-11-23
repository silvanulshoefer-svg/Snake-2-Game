extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main integration with synthetic input and disposable SQLite/configs.
## Product fixtures exist only inside these tests and have no gameplay effects.

const Main = preload("res://scenes/main.tscn")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const WormBalance = preload("res://scripts/enemies/boss_balance.gd")
const HydraBalance = preload("res://scripts/enemies/hydra_balance.gd")
const DisplayTests = preload("res://tests/test_display.gd")
const Worlds = preload("res://scripts/data/appearance_catalog.gd")
const PowerUps = preload("res://scripts/powerups/power_up_manager.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

class HookDefinition extends "res://scripts/powerups/power_up_definition.gd":
	var calls: Array[String] = []

	func round_started(data: Dictionary) -> void:
		calls.append("start:%d" % int(data.round_number))

	func round_ended(data: Dictionary) -> void:
		calls.append("end:%d" % int(data.round_number))

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for name in [
		"test_round_one_opens_the_empty_shop",
		"test_all_nineteen_successful_rounds_reach_exactly_one_shop",
		"test_worm_closing_pose_finishes_before_the_shop",
		"test_worm_finish_pause_freezes_and_resumes_its_remaining_time",
		"test_final_boss_retains_its_finale_and_victory_without_shop",
		"test_classic_keeps_its_original_rules_without_shop",
		"test_shop_retains_the_existing_wallet_and_collection_total",
		"test_empty_shop_can_be_left_by_native_next_button",
		"test_shop_waiting_freezes_snake_clock_queue_and_every_enemy",
		"test_shop_contains_no_reroll_action_and_keeps_fixed_slots",
		"test_repeated_completion_does_not_reopen_or_reroll",
		"test_next_round_closing_rejects_duplicate_actions",
		"test_next_round_clears_status_and_restarts_the_original_actor",
		"test_purchase_uses_the_real_wallet_and_updates_context_immediately",
		"test_native_purchase_updates_existing_button_without_double_charge",
		"test_multiple_affordable_offers_can_be_purchased_once_each",
		"test_unaffordable_offer_is_disabled_and_cannot_debit",
		"test_malformed_and_stale_purchase_actions_cannot_debit",
		"test_previous_visit_purchase_cannot_buy_from_the_new_visit",
		"test_closing_shop_rejects_late_purchase_callbacks",
		"test_maximum_level_fixture_does_not_return_in_next_shop",
		"test_inventory_and_charges_reset_on_restart",
		"test_main_then_new_run_discards_inventory_and_old_sessions",
		"test_development_round_start_resets_the_previous_run",
		"test_f11_and_graphics_resize_preserve_session_and_game_state",
		"test_shop_uses_every_existing_world_without_changing_appearance",
		"test_shop_does_not_write_classic_scores_or_display_preferences",
		"test_main_menu_settings_and_skins_remain_reachable",
		"test_lifecycle_hooks_fire_once_on_success_and_both_death_paths",
		"test_native_p_pauses_worm_finish_and_preserves_board_transform",
	]:
		_case = name
		var before: int = _failures.size()
		await call(name)
		if _failures.size() == before:
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Shop app / %s: %s" % [_case, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var result: String = "user://tests/shop_app_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(result)
	return result


func _new_app():
	var app = Main.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.display_preferences_path = _path("display.cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	_expect(app.database_error.is_empty(), "Only an isolated temporary SQLite store must open.")
	# Keep the original empty/custom-registry infrastructure fixtures explicit.
	# Real production registration and effects have their own integration suite.
	app.power_up_manager = PowerUps.new()
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _start(app, number: int = 1) -> void:
	RoundFixture.start(app, number)


func _deadline(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.elapsed = 0.0
	app.advance(0.002)


func _finish_to_shop(app) -> void:
	_deadline(app)
	if app.screen == "boss_finish":
		app.advance(WormBalance.FINISH_SECONDS)

	# Advance only the new entry gate in this pre-existing transition fixture.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())

func _empty_enemies(app, detail: String) -> void:
	var snapshot: Dictionary = app.enemy_director.snapshot()
	_expect(app.enemy_director.actors.is_empty() and snapshot.get("body_cells", []).is_empty()
		and snapshot.warning_cells.is_empty() and snapshot.danger_cells.is_empty()
		and snapshot.effect_cells.is_empty() and app.enemy_director.reserved_cells().is_empty()
		and app.enemy_view.geometry_snapshot().is_empty(), detail)


func _next(app) -> void:
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()


func _click(app, identifier: String) -> void:
	if not app.menus.action_buttons.has(identifier):
		_expect(false, "Missing native action button: " + identifier)
		return
	var button: Button = app.menus.action_buttons[identifier]
	var center: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	app.get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
	await _settle()


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _register(app, count: int = 1, price: int = 2, maximum: int = 2, charges: int = -1) -> void:
	for index in range(count):
		var definition = Definition.new()
		definition.id = StringName("isolated_fixture_%d" % index)
		definition.display_name = "Isolierter Testdatensatz %d" % index
		definition.description = "Technischer Test ohne Spieleffekt."
		definition.rarity = "common"
		definition.price = price
		definition.max_level = maximum
		definition.consumable = charges >= 0
		definition.charges_per_purchase = charges
		_expect(app.power_up_manager.register_definition(definition), "An explicit test-only Resource can be registered.")


func _credit(app, amount: int) -> void:
	for index in range(amount):
		app.round_manager.collect_apple()


func _buy_action(app, slot: int = 0) -> String:
	return "shop_buy:%d:%d" % [int(app.context().shop.session_id), slot]


func test_round_one_opens_the_empty_shop() -> void:
	var app = await _new_app()
	_start(app)
	_finish_to_shop(app)
	var data: Dictionary = app.context().shop
	_expect(app.screen == "shop" and app.round_manager.state == Manager.State.ROUND_COMPLETE
		and data.active and data.completed_round == 1 and data.balance == 0, "The first real deadline opens its own run-local shop session.")
	_expect(data.empty and data.offers.size() == 3 and data.owned.is_empty()
		and data.message.contains("Noch keine"), "The production registry exposes three empty slots and a readable empty state.")
	_expect(app.power_up_manager.registered_ids().is_empty(), "The shipped game contains no example product or real effect.")
	_empty_enemies(app, "The shop contains neither live opponents nor visible danger/closing poses.")
	await _dispose(app)


func test_all_nineteen_successful_rounds_reach_exactly_one_shop() -> void:
	var app = await _new_app()
	for number in range(1, 20):
		if app.screen != "main":
			app._main_menu()
		_start(app, number)
		_finish_to_shop(app)
		var data: Dictionary = app.context().shop
		_expect(app.screen == "shop" and data.active and data.completed_round == number
			and app.round_manager.completed_rounds == number, "Every actual round 1–19, including ten, owns one completed shop boundary.")
		_empty_enemies(app, "Each ordinary or boss shop clears every old model and visual.")
	await _dispose(app)


func test_worm_closing_pose_finishes_before_the_shop() -> void:
	var app = await _new_app()
	_start(app, 10)
	_deadline(app)
	_expect(app.screen == "boss_finish" and not app.context().shop.active
		and app.enemy_director.actors.is_empty() and not app.enemy_view.geometry_snapshot().is_empty(), "The repaired worm retains its bounded harmless closing pose before any shop.")
	app.advance(WormBalance.FINISH_SECONDS * 0.5)
	_expect(app.screen == "boss_finish" and app.round_manager.remaining_seconds == 0.0, "Finishing cannot consume next-round clock time.")
	app.advance(WormBalance.FINISH_SECONDS * 0.5)
	_expect(app.screen == "shop" and app.context().shop.completed_round == 10, "The complete existing finish duration leads to the tenth shop.")
	_empty_enemies(app, "The shop shows no remaining boss silhouette or attacks.")
	await _next(app)
	_expect(app.screen == "playing" and app.round_manager.round_number == 11
		and app.enemy_director.snapshot().enemy_id == "poison", "The first boss shop continues into the existing eleventh round.")
	await _dispose(app)


func test_worm_finish_pause_freezes_and_resumes_its_remaining_time() -> void:
	var app = await _new_app()
	_start(app, 10)
	_deadline(app)
	app.advance(0.2)
	var remaining: float = app._boss_finish_remaining
	app._on_pause()
	app.advance(500.0)
	_expect(app.screen == "pause" and app._boss_finish_remaining == remaining
		and not app.context().shop.active, "Pausing the new finish screen retains the original remaining pose and prevents a shop callback.")
	app.activate("resume")
	_expect(app.screen == "boss_finish", "Resume returns to the incomplete first-boss finish.")
	app.advance(remaining)
	_expect(app.screen == "shop", "The unconsumed finish time reaches the shop once after resume.")
	await _dispose(app)


func test_final_boss_retains_its_finale_and_victory_without_shop() -> void:
	var app = await _new_app()
	_start(app, 20)
	_deadline(app)
	_expect(app.screen == "final_boss_finish" and app.round_manager.state == Manager.State.VICTORY
		and not app.context().shop.active, "The final Hydra keeps its original harmless finale and manager victory.")
	app.advance(HydraBalance.FINISH_SECONDS)
	_expect(app.screen == "victory" and not app.context().shop.active
		and not app.menus.action_buttons.has("next_round"), "Round twenty reaches the existing victory screen without a shop or round twenty-one.")
	await _dispose(app)


func test_classic_keeps_its_original_rules_without_shop() -> void:
	var app = await _new_app()
	app.activate("play")
	var cells: Array = app.rules.snake.cells.duplicate()
	app.rules.food = app.rules.snake.head + app.rules.snake.direction
	app.advance(app.step_seconds())
	_expect(app.mode == "classic" and app.screen == "playing" and app.rules.score == 1
		and app.rules.snake.cells.size() == cells.size() + 1 and app.round_manager.state == Manager.State.IDLE
		and app.round_manager.wallet.balance == 0 and not app.power_up_manager.shop_snapshot().active, "Classic retains its own unchanged growth/score path and no run shop.")
	await _dispose(app)


func test_shop_retains_the_existing_wallet_and_collection_total() -> void:
	var app = await _new_app()
	_start(app)
	var wallet = app.round_manager.wallet
	_credit(app, 4)
	_finish_to_shop(app)
	_expect(app.round_manager.wallet == wallet and app.context().balance == 4
		and app.context().shop.balance == 4 and wallet.total_collected == 4, "Shop context reads the exact existing run wallet, including unspent apples and cumulative collection.")
	await _next(app)
	_expect(app.round_manager.wallet == wallet and wallet.balance == 4 and wallet.total_collected == 4
		and app.round_manager.round_apples == 0, "Leaving without buying retains actual currency while resetting only round-local apples.")
	await _dispose(app)


func test_empty_shop_can_be_left_by_native_next_button() -> void:
	var app = await _new_app()
	_start(app)
	_finish_to_shop(app)
	await _settle()
	_expect(app.menus.action_buttons.has("next_round") and not app.menus.action_buttons["next_round"].disabled, "The empty state retains an enabled native Next round button.")
	await _click(app, "next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
	_expect(app.screen == "playing" and app.round_manager.round_number == 2
		and app.round_manager.remaining_seconds == 20.0 and not app.context().shop.active, "A real native click finishes the close animation and starts the full next round without buying.")
	await _dispose(app)


func test_shop_waiting_freezes_snake_clock_queue_and_every_enemy() -> void:
	var app = await _new_app()
	_start(app, 9)
	app._on_direction(Vector2i.UP)
	_finish_to_shop(app)
	var cells: Array = app.rules.snake.cells.duplicate()
	var food: Vector2i = app.rules.food
	var manager: Dictionary = app.round_manager.snapshot()
	var session: Dictionary = app.context().shop
	var environment_time: float = app.world_environment.state_snapshot().time
	for seconds in [0.01, 3600.0, INF, -1.0]:
		app.advance(seconds)
	await _key(app, KEY_UP)
	await _key(app, KEY_P)
	app._on_pause()
	app._present_enemies()
	await _settle()
	_expect(app.screen == "shop" and app.rules.snake.cells == cells and app.rules.food == food
		and app.rules.queued_turns().is_empty() and app.round_manager.snapshot() == manager
		and app.context().shop == session, "Unlimited shop time, native directions and pause keys cannot step Snake, replay its FIFO, advance the round or mutate the fixed session.")
	_expect(app.world_environment.suspended and app.world_environment.state_snapshot().time == environment_time
		and not app.board_view.visible, "Gameplay and background simulation are suspended behind the dedicated shop.")
	_empty_enemies(app, "There are no hidden live actors or visible moving hazards in the shop.")
	await _dispose(app)


func test_shop_contains_no_reroll_action_and_keeps_fixed_slots() -> void:
	var app = await _new_app()
	_register(app, 5)
	_start(app)
	_finish_to_shop(app)
	var before: Dictionary = app.context().shop
	for identifier in app.menus.action_buttons:
		_expect(not String(identifier).to_lower().contains("reroll") or String(identifier).begins_with("shop_reroll:"), "Only the standard session-scoped reroll is present.")
	for action in ["reroll", "shop_reroll", "refresh_offers", "play", "resume", "test_round:7"]:
		app.activate(action)
	app._refresh_ui()
	_expect(app.screen == "shop" and app.context().shop == before, "Unknown, stale and refresh actions cannot change a shop's selected IDs, slots or session.")
	await _dispose(app)


func test_repeated_completion_does_not_reopen_or_reroll() -> void:
	var app = await _new_app()
	_register(app, 5)
	_start(app)
	_finish_to_shop(app)
	var before: Dictionary = app.context().shop
	for index in range(4):
		app._finish_timed_round()
	_expect(app.screen == "shop" and app.context().shop == before
		and app.round_manager.completed_rounds == 1, "Repeated boundary observation leaves one fixed session and one completed round.")
	await _dispose(app)


func test_next_round_closing_rejects_duplicate_actions() -> void:
	var app = await _new_app()
	_start(app)
	_finish_to_shop(app)
	for index in range(8):
		app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	app.advance(99.0)
	_expect(app.round_manager.round_number == 1 and app.round_manager.remaining_seconds == 0.0, "The close animation cannot secretly consume next-round time or skip rounds.")
	await _tree.create_timer(0.18).timeout
	await _settle()
	_expect(app.screen == "playing" and app.round_manager.round_number == 2
		and app.round_manager.remaining_seconds == 20.0, "A burst of native-style callbacks starts exactly one next round after closing.")
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	_expect(app.round_manager.round_number == 2, "A delayed Next event during play is rejected.")
	await _dispose(app)


func test_next_round_clears_status_and_restarts_the_original_actor() -> void:
	var app = await _new_app()
	_start(app, 9)
	app.frost_remaining = 2.0
	app.web_remaining = 0.75
	app.control_effects.web_immunity_remaining = 0.1
	_finish_to_shop(app)
	_expect(app.frost_remaining == 0.0 and app.web_remaining == 0.0
		and app.control_effects.web_immunity_remaining == 0.0, "Round completion removes all old frost/web status before shopping.")
	await _next(app)
	_expect(app.screen == "boss_intro" and app.round_manager.round_number == 10
		and app.enemy_director.snapshot().enemy_id == "machine_worm" and app.rules.snake.cells.size() == 3
		and app.rules.queued_turns().is_empty() and app.elapsed == 0.0, "The shop continues into the existing boss intro with its fresh Snake and empty FIFO.")
	await _dispose(app)


func test_purchase_uses_the_real_wallet_and_updates_context_immediately() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	var cells: Array = app.rules.snake.cells.duplicate()
	app.activate(_buy_action(app))
	var data: Dictionary = app.context()
	_expect(data.balance == 3 and data.shop.balance == 3 and app.round_manager.wallet.total_collected == 5
		and data.shop.offers[0].upgrade_level == 2 and not data.shop.offers[0].purchased and data.shop.owned.size() == 1 and data.shop.owned[0].level == 1,
		"One controller purchase debits the existing wallet once and immediately updates offer, owned level and context.")
	_expect(app.rules.snake.cells == cells and app.rules.phase == Rules.Phase.PAUSED
		and app.round_manager.remaining_seconds == 0.0, "The data-only purchase has no Snake or clock effect.")
	await _dispose(app)


func test_native_purchase_updates_existing_button_without_double_charge() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 3)
	_finish_to_shop(app)
	await _settle()
	var action: String = _buy_action(app)
	_expect(app.menus.action_buttons.has(action), "A registered test offer exposes its session-scoped native Buy action.")
	if app.menus.action_buttons.has(action):
		var button: Button = app.menus.action_buttons[action]
		var instance: int = button.get_instance_id()
		await _click(app, action)
		_expect(app.round_manager.wallet.balance == 1 and button.disabled and app.context().shop.offers[0].upgrade_level == 2, "A native click replaces the last card with the unaffordable next upgrade.")
		_expect(app.menus.shop_view.cards[0].buy_button.get_instance_id() == instance and not app.menus.action_buttons.has(action), "Buying updates controls in place instead of replacing focused input targets.")
		button.pressed.emit()
		app.activate(action)
		_expect(app.round_manager.wallet.balance == 1 and app.context().shop.owned[0].level == 1, "Repeated native signals and stale purchase callbacks cannot debit twice.")
	await _dispose(app)


func test_multiple_affordable_offers_can_be_purchased_once_each() -> void:
	var app = await _new_app()
	_register(app, 3, 1)
	_start(app)
	_credit(app, 6)
	_finish_to_shop(app)
	var ids: Array[String] = []
	for slot in range(3):
		ids.append(app.context().shop.offers[slot].id)
		app.activate(_buy_action(app, slot))
	_expect(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "All three fixed slots are distinct eligible definitions.")
	_expect(app.round_manager.wallet.balance == 3 and app.round_manager.wallet.total_collected == 6
		and app.context().shop.owned.size() == 3, "Three different affordable offers may be bought within one visit without losing cumulative collection.")
	await _next(app)
	_expect(app.round_manager.wallet.balance == 3 and app.power_up_manager.owned_snapshot().size() == 3, "Inventory and remaining currency survive the actual next-round start.")
	await _dispose(app)


func test_unaffordable_offer_is_disabled_and_cannot_debit() -> void:
	var app = await _new_app()
	_register(app, 1, 7)
	_start(app)
	_credit(app, 2)
	_finish_to_shop(app)
	var action: String = _buy_action(app)
	_expect(not app.context().shop.offers[0].can_buy and app.menus.action_buttons[action].disabled, "Insufficient balance is reflected by both data and the real native Buy control.")
	app.activate(action)
	_expect(app.round_manager.wallet.balance == 2 and app.context().shop.owned.is_empty(), "A forged callback cannot bypass affordability or create negative currency.")
	await _dispose(app)


func test_malformed_and_stale_purchase_actions_cannot_debit() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	app.activate("shop_buy:1:0")
	_finish_to_shop(app)
	var session: int = app.context().shop.session_id
	for action in ["shop_buy", "shop_buy:", "shop_buy:a:0", "shop_buy:1:a", "shop_buy:%d:-1" % session,
		"shop_buy:%d:3" % session, "shop_buy:%d:0:extra" % session, "shop_buy:%d:0" % (session + 1)]:
		app.activate(action)
	_expect(app.round_manager.wallet.balance == 5 and app.context().shop.owned.is_empty()
		and not app.context().shop.offers[0].purchased, "Malformed IDs, out-of-range slots, wrong sessions and playing-screen callbacks cannot debit.")
	await _dispose(app)


func test_previous_visit_purchase_cannot_buy_from_the_new_visit() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	var old_action: String = _buy_action(app)
	await _next(app)
	_finish_to_shop(app)
	var current_action: String = _buy_action(app)
	app.activate(old_action)
	_expect(current_action != old_action and app.round_manager.wallet.balance == 5
		and app.context().shop.owned.is_empty(), "A callback from the previous visit cannot buy the same slot in a later session.")
	app.activate(current_action)
	_expect(app.round_manager.wallet.balance == 3, "The current session remains independently purchasable at its round-adjusted price.")
	await _dispose(app)


func test_closing_shop_rejects_late_purchase_callbacks() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	var action: String = _buy_action(app)
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	app.activate(action)
	await _tree.create_timer(0.18).timeout
	await _settle()
	app.activate(action)
	_expect(app.screen == "playing" and app.round_manager.wallet.balance == 5
		and app.power_up_manager.owned_snapshot().is_empty(), "Buy callbacks arriving during or after closing cannot modify the departing session.")
	await _dispose(app)


func test_maximum_level_fixture_does_not_return_in_next_shop() -> void:
	var app = await _new_app()
	_register(app, 1, 1, 1)
	_start(app)
	_credit(app, 2)
	_finish_to_shop(app)
	app.activate(_buy_action(app))
	await _next(app)
	_finish_to_shop(app)
	_expect(app.context().shop.empty and app.context().shop.offers.size() == 3
		and app.context().shop.owned.size() == 1 and app.context().shop.owned[0].level == 1,
		"The actual next shop excludes a definition already at its declared maximum while retaining owned state.")
	await _dispose(app)


func test_inventory_and_charges_reset_on_restart() -> void:
	var app = await _new_app()
	_register(app, 1, 1, 3, 2)
	_start(app)
	_credit(app, 2)
	_finish_to_shop(app)
	app.activate(_buy_action(app))
	_expect(app.context().shop.owned[0].charges == 2, "A data-only consumable fixture exposes its declared charge counter.")
	await _next(app)
	app._on_pause()
	app.activate("restart")
	_expect(app.screen == "playing" and app.round_manager.round_number == 1 and app.round_manager.wallet.balance == 0
		and app.power_up_manager.owned_snapshot().is_empty() and not app.context().shop.active, "Restart discards inventory, levels, charges, wallet and old shop activity together.")
	await _dispose(app)


func test_main_then_new_run_discards_inventory_and_old_sessions() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	var old_action: String = _buy_action(app)
	app.activate(old_action)
	app._main_menu()
	_expect(app.power_up_manager.owned_snapshot().is_empty() and not app.power_up_manager.shop_snapshot().active, "Abandoning a run clears all run-local power-up and shop state.")
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	app.activate(old_action)
	_expect(app.round_manager.wallet.balance == 5 and app.context().shop.owned.is_empty()
		and _buy_action(app) != old_action, "Session IDs remain stale across run reset, even when the next first-round shop exists.")
	await _dispose(app)


func test_development_round_start_resets_the_previous_run() -> void:
	var app = await _new_app()
	_register(app)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	app.activate(_buy_action(app))
	app._main_menu()
	_start(app, 12)
	_expect(app.round_manager.round_number == 12 and app.power_up_manager.owned_snapshot().is_empty()
		and app.round_manager.wallet.balance == 0 and not app.context().shop.active, "The removable test-round helper starts a fresh run without inherited inventory or currency.")
	_finish_to_shop(app)
	_expect(app.screen == "shop" and app.context().shop.completed_round == 12, "A test-start round integrates through the same production shop boundary.")
	await _dispose(app)


func test_f11_and_graphics_resize_preserve_session_and_game_state() -> void:
	var app = await _new_app()
	var backend = DisplayTests.FakeBackend.new()
	app.display_manager.initialize(null, app.display_preferences_path, backend)
	_register(app, 3)
	_start(app)
	_credit(app, 5)
	_finish_to_shop(app)
	var snapshot: Dictionary = app.context().shop
	var cells: Array = app.rules.snake.cells.duplicate()
	var event := InputEventKey.new()
	event.keycode = KEY_F11
	event.pressed = true
	app._input(event)
	app.display_manager.set_resolution(Vector2i(1440, 900))
	app._apply_display_layout()
	_expect(backend.mode == "borderless" and app.screen == "shop" and app.context().shop == snapshot
		and app.rules.snake.cells == cells, "The unchanged F11/display backend changes graphics without resetting offers, wallet or game state.")
	await _next(app)
	_expect(app.screen == "playing" and app.round_manager.round_number == 2, "Next remains usable after a shop display transition.")
	await _dispose(app)


func test_shop_uses_every_existing_world_without_changing_appearance() -> void:
	var app = await _new_app()
	_start(app)
	_finish_to_shop(app)
	var skin: String = app.skin_id
	var color: Color = app.snake_color
	var before: Dictionary = app.context().shop
	for background in Worlds.BACKGROUNDS:
		app.background_id = String(background)
		app._refresh_ui()
		_expect(app.screen == "shop" and app.context().shop == before and app.skin_id == skin
			and app.snake_color == color, "Each existing world can render the same fixed shop without modifying its session or Snake appearance.")
	await _dispose(app)


func test_shop_does_not_write_classic_scores_or_display_preferences() -> void:
	var app = await _new_app()
	var scores: Array[Dictionary] = app.store.top_scores()
	var had_display_file: bool = FileAccess.file_exists(app.display_preferences_path)
	_start(app)
	_credit(app, 3)
	_finish_to_shop(app)
	app.activate("save")
	await _next(app)
	app._main_menu()
	_expect(app.store.top_scores() == scores and FileAccess.file_exists(app.display_preferences_path) == had_display_file,
		"Opening, leaving and abandoning a shop writes neither classic scores nor unrelated display preferences.")
	await _dispose(app)


func test_main_menu_settings_and_skins_remain_reachable() -> void:
	var app = await _new_app()
	_start(app)
	_finish_to_shop(app)
	app._main_menu()
	app.activate("settings")
	_expect(app.screen == "settings" and app.menus.action_buttons.has("graphics"), "Existing Settings and Graphics navigation remains intact after a shop visit.")
	app.activate("main")
	app.activate("skins")
	_expect(app.screen == "skins", "The skin gallery remains reachable from Main.")
	app.activate("main")
	app.activate("settings")
	app.activate("graphics")
	_expect(app.screen == "graphics" and app.menus.action_buttons.has("settings"), "The existing graphics screen retains its return action.")
	await _dispose(app)


func test_lifecycle_hooks_fire_once_on_success_and_both_death_paths() -> void:
	for boundary in ["success", "wall", "enemy"]:
		var app = await _new_app()
		var definition = HookDefinition.new()
		definition.id = &"isolated_hook_fixture"
		definition.display_name = "Isolierter Lebenszyklustest"
		definition.price = 0
		definition.max_level = 2
		_expect(app.power_up_manager.register_definition(definition), "A test-only hook Resource can observe actual controller lifecycle boundaries.")
		_start(app)
		_credit(app, 1)
		_finish_to_shop(app)
		app.activate(_buy_action(app))
		await _next(app)
		var registered = app.power_up_manager._definitions["isolated_hook_fixture"]
		_expect(registered.calls == ["start:2"], "Owned future definitions receive exactly one round-start hook.")
		if boundary == "success":
			_deadline(app)
			_expect(app.screen == "shop", "Successful lifecycle completion reaches the shop.")
		elif boundary == "wall":
			var wall_column: int = Layout.COLUMNS - 1
			app.rules.snake.cells.assign([
				Vector2i(wall_column, 10), Vector2i(wall_column - 1, 10), Vector2i(wall_column - 2, 10),
			])
			app.rules.snake.direction = Vector2i.RIGHT
			app.rules.clear_turns()
			app.elapsed = 0.0
			app.advance(app.step_seconds())
		else:
			app.enemy_director.enemy.phase = "active"
			app.enemy_director.enemy.cell = app.rules.snake.cells[1]
			app.enemy_director.enemy.next_cell = app.enemy_director.enemy.cell
			app.enemy_director.enemy.phase_left = 100.0
			app.advance(0.001)
		if boundary != "success":
			_expect(app.screen == "dying" and not app.context().shop.active,
				"Fatal boundary %s must retain death animation, got screen=%s shop_active=%s."
				% [boundary, app.screen, app.context().shop.active])
		app._finish_timed_round()
		app.advance(0.001)
		_expect(registered.calls == ["start:2", "end:2"],
			"Boundary %s dispatched hooks %s instead of one start/end pair."
			% [boundary, str(registered.calls)])
		await _dispose(app)


func test_native_p_pauses_worm_finish_and_preserves_board_transform() -> void:
	var app = await _new_app()
	var viewport: Viewport = app.get_viewport()
	var original: Vector2i = viewport.get_visible_rect().size
	for size in [Vector2i(640, 576), Vector2i(2560, 1080)]:
		if app.screen != "main":
			app._main_menu()
		_tree.root.size = size
		await _settle()
		_start(app, 10)
		app.activate("skip_boss_intro")
		var transform_before: Transform2D = app.board_view.transform
		_deadline(app)
		_expect(app.screen == "boss_finish" and app.board_view.transform == transform_before
			and app.board_view.transform == app.responsive_geometry.board_transform, "The finish keeps exactly the same gameplay board transform at minimum and ultrawide sizes.")
		var remaining: float = app._boss_finish_remaining
		await _key(app, KEY_P)
		app.advance(500.0)
		_expect(app.screen == "pause" and app._boss_finish_remaining == remaining, "A real P key reaches the special first-boss finish pause path and freezes the pose clock.")
		app.activate("resume")
		_expect(app.screen == "boss_finish" and app.board_view.transform == transform_before, "Resume restores the same finish geometry at both sizes.")
		app.advance(remaining)
		_expect(app.screen == "shop", "The resumed native-input finish still reaches its shop once.")
	_tree.root.size = original
	await _settle()
	await _dispose(app)
