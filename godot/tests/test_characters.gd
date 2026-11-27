extends SceneTree

const Main = preload("res://scenes/main.tscn")
const Catalog = preload("res://scripts/roguelike/character_catalog.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Extended = preload("res://scripts/roguelike/extended_run_effects.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
var failures: Array[String] = []
var app
var base := "user://characters_%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)

func instance() -> void:
	app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame

func power(id: String) -> SnakePowerUpManager:
	var manager := Manager.new(11)
	manager.register_run_power_ups()
	manager.start_character(id)
	return manager

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or "--capture" not in OS.get_cmdline_user_args(): return
	await create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/" + name)) == OK, name)

func run() -> void:
	await instance()
	check(Catalog.DEFINITIONS.size() == 15 and app.selected_character_id == "classic", "all characters and default selection")
	app.menus.action_buttons["characters"].pressed.emit()
	await process_frame
	check(app.screen == "characters" and app.menus._character_cards.size() == 15, "character menu")
	app.menus.action_buttons["character_card:legend"].pressed.emit()
	check(app.menus.action_buttons["select_character"].disabled, "locked cannot be selected")
	app.activate("character:legend")
	check(app.selected_character_id == "classic", "controller rejects locked selection")
	await capture("characters-locked.png")
	app.activate("main")
	for id in Catalog.DEFINITIONS:
		var spec := Catalog.get_character(id)
		var manager := power(id)
		for ability_id in spec.get("start", {}):
			check(manager.ability_level(ability_id) == int(spec.start[ability_id]), id + " starting loadout")
		for blocked_id in spec.get("blocked", []):
			check(manager._eligibility(blocked_id) == "character_restriction", id + " restriction")
		if id != "classic":
			check(not Catalog.available(id, app.achievements), id + " starts locked")
			app.achievements.earned[spec.achievement] = "2026-11-23"
			check(Catalog.available(id, app.achievements), id + " achievement link")
	check(app.store.save_achievement_profile({"progress": {}, "earned": app.achievements.earned, "watermark": {}}), "isolated achievements fixture persisted")

	var normal := power("classic")
	var berserker := power("berserker")
	check(is_equal_approx(berserker.ability_config("predator").duration, normal.ability_config("predator").duration * 1.5), "predator duration")
	check(berserker.shop_rarity_configuration() == normal.shop_rarity_configuration() and berserker.character.weights.predator == 2, "weight stays within rarity")
	var technician := power("technician")
	check(technician.ability_config("time_slow").cooldown_duration == 16.0, "technician cooldown")
	var wallet := Wallet.new()
	wallet.balance = 50
	technician._definitions = {"time_slow": technician._definitions["time_slow"]}
	technician.open_shop(1, wallet)
	for offer in technician._offers:
		if not offer.has("id"): continue
		var expected_price := Prices.for_round(offer.base_price, 2, 120 if Catalog.active_ability(offer.id, technician._definitions[offer.id]) else 100)
		check(offer.price == expected_price, "technician quoted price")
	check(technician.purchase(technician._session_id, 0).ok, "technician purchases active ability")
	technician.close_shop(technician._session_id)
	technician.on_round_started(2)
	check(technician.activate_ability("time_slow"), "technician casts time slow")
	technician.advance_gameplay(3.0)
	check(technician._owned["time_slow"].cooldown_remaining == 16.0, "actual cooldown after effect")
	var lucky := power("lucky")
	lucky.open_shop(1, wallet)
	var balance := wallet.balance
	check(lucky.reroll(lucky._session_id).success and wallet.balance == balance - 2
		and is_equal_approx(lucky.golden_apple_chance(), 0.05), "lucky pays two apples for first reroll")
	var phantom := power("phantom")
	phantom._definitions = {"wall_portal": phantom._definitions["wall_portal"], "rewind": phantom._definitions["rewind"]}
	phantom.open_shop(1, wallet)
	for offer in phantom._offers:
		if offer.get("id") == "wall_portal":
			check(phantom.purchase(phantom._session_id, offer.slot).ok, "phantom portal purchased")
			break
	check(phantom._owned.get("wall_portal", {}).get("charges") == 2 and phantom.use_portal(), "extra limited portal charge")
	phantom.close_shop(phantom._session_id)
	phantom.on_round_started(2)
	check(phantom._owned["wall_portal"].charges == 1, "phantom portal does not refill")
	check(is_equal_approx(power("cosmic").magnet_radius(), 3.0), "cosmic magnet")
	var frost := power("frost")
	check(is_equal_approx(frost.ability_config("frost_wave").duration, normal.ability_config("frost_wave").duration + 1.0), "frost duration")
	var lava := power("lava")
	var extended := Extended.new()
	extended.leave_cell(Vector2i(3, 4), lava)
	check(extended.flames[0].remaining == 3.0 and lava.more_config("fire_tail").stun == normal._definitions["fire_tail"].effect_for_level(1).stun, "flame lifetime without changing stun")
	var king := power("king")
	for n in range(int(king.more_config("snake_king").every)):
		extended.collected(king, app.rules, app.enemy_director)
	check(not extended.decoys.is_empty() and extended.decoys[0].remaining == 7.5, "king decoy lifetime")

	app._select_appearance("underwater_comic", "lagoon")
	app.activate("characters")
	app.menus.action_buttons["character_card:legend"].pressed.emit()
	app.menus.action_buttons["select_character"].pressed.emit()
	check(app.selected_character_id == "legend" and app.background_id == "lagoon", "selection independent of world")
	await capture("characters-selected.png")
	app.activate("main")
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	check(app.run_character_id == "legend" and app.run_statistics.data.character_id == "legend", "run identity recorded")
	check(is_equal_approx(app.step_seconds(), 0.12 / 1.15), "legend speed")
	var manager = app.power_up_manager
	check(manager.ability_snapshot().shield_charges == 1 and manager.phoenix_available(), "legend shield and phoenix")
	check(manager.can_activate_ability("rewind") and manager.ability_snapshot().portal_charges == 1, "legend rewind and portal")
	check(manager.ability_config("time_slow").cooldown_duration == 18.0 and is_equal_approx(manager.golden_apple_chance(), 0.03), "legend passive mods")
	check(manager.absorb_collision("enemy").consumed and manager.advance_gameplay(manager.SHIELD_RECHARGE_SECONDS), "legend shield recharge")
	check(manager.consume_phoenix() and manager.use_portal(), "spend persistent legend charges")
	app.round_manager.advance_time(app.round_manager.remaining_seconds)
	app._finish_timed_round()
	check(app.run_checkpoint.load_checkpoint().get("character_id") == "legend", "checkpoint keeps character")
	app._main_menu()
	app.activate("characters")
	app.activate("character:tiny")
	app._main_menu()
	app.queue_free()
	await process_frame
	await instance()
	check(app.selected_character_id == "tiny", "selection loaded from preferences")
	app._continue_saved_run()
	check(app.screen == "shop" and app.run_character_id == "legend" and app.selected_character_id == "tiny", "resume original character")
	manager = app.power_up_manager
	check(manager.ability_snapshot().portal_charges == 0 and manager.ability_snapshot().phoenix.charges == 1, "spent charges not regranted")
	app._main_menu()
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	app._select_appearance("underwater_comic", "lagoon")
	check(app.rules.snake.cells.size() == 1 and app.rules.apple_growth == 2 and app.background_id == "lagoon", "one segment plus independent skin")
	await capture("characters-tiny.png")
	app.rules.food = app.rules.snake.head + app.rules.snake.direction
	app.rules.food_golden = true
	app.advance(0.12)
	check(app.rules.snake.cells.size() == 2 and app.rules.pending_growth_count() == 1 and app.round_manager.wallet.balance == 5, "gold growth and wallet")
	app.advance(0.12)
	check(app.rules.snake.cells.size() == 3, "second segment grows on next legal step")
	app._main_menu()
	app._start_round()
	check(app.rules.snake.cells.size() == 3 and app.rules.apple_growth == 1 and app.step_seconds() == 0.12, "classic stays unchanged")
	app._main_menu()
	app.activate("characters")
	app.activate("character:shadow")
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	if app.screen == "event_selection": app.activate("event:-1")
	app._on_burrow()
	check(app.burrow.remaining_cells == 4 and app.burrow.max_uses == 3, "shadow range and uses")
	app._main_menu()
	app.activate("profile:unlocked")
	app.activate("sandbox:open")
	app._start_sandbox_round(1)
	check(app.sandbox.active and app.rules.apple_growth == 1 and app.burrow.bonus_uses == 0, "sandbox independent")
	app.queue_free()
	await process_frame
	print("CHARACTER_TEST ", failures)
	quit(0 if failures.is_empty() else 1)
