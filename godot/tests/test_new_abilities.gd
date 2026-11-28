extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Manager := preload("res://scripts/powerups/power_up_manager.gd")
const Wallet := preload("res://scripts/roguelike/apple_wallet.gd")
const Roles := preload("res://scripts/roguelike/character_catalog.gd")
const Worm := preload("res://scripts/enemies/machine_worm_boss.gd")
const Risk := preload("res://scripts/roguelike/risk_events.gd")

var failures: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	if not condition: failures.append(label)


func run() -> void:
	var app = Main.instantiate()
	var base := "user://new_abilities_%d" % OS.get_process_id()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame
	var manager: SnakePowerUpManager = app.power_up_manager
	check(not manager._definitions.has("energieschub"), "removed sprint passive is not offered")
	for id in Manager.NEW_PASSIVES:
		check(manager._definitions.has(id), id + " registered")
		if not manager._definitions.has(id): continue
		var definition = manager._definitions[id]
		var expected: String = {"apple_drive": "apfelantrieb", "zinseszins": "sparfuchs",
			"verlaengerung": "kompakter_koerper", "apfelcombo": "apfelantrieb"}.get(id, id)
		check(definition.rarity == ("epic" if id == "apple_drive" else "rare" if id in ["zinseszins", "snake_bounty"] else "common"), id + " rarity")
		var icon_suffix := "/snake_king.png" if id == "snake_bounty" else "/" + expected + "_icon.png"
		check(definition.icon != null and definition.icon.resource_path.ends_with(icon_suffix), id + " icon")
		if definition.icon != null:
			var image: Image = definition.icon.get_image()
			check(image != null and (image.get_size() == Vector2i(256, 256) or (id == "snake_bounty" and image.get_width() > 0)) and image.detect_alpha() != Image.ALPHA_NONE, id + " alpha")
	check(not Roles.available(Roles.EVENT_MAGNET, app.achievements), "event character initially locked")
	app.difficulty = "normal"
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	if app.screen == "event_selection": app.activate("event:0")
	for id in Manager.NEW_PASSIVES:
		for level in range(1 if id == "apple_drive" else 3):
			manager._apply_upgrade(id, 2)
	app._sync_ability_pack()
	check(is_equal_approx(manager.golden_apple_chance(), 0.06), "gold prospector")
	check(app.extended.hud_snapshot(manager).products.size() == Manager.NEW_PASSIVES.size() and manager.owned_snapshot().size() == Manager.NEW_PASSIVES.size(), "HUD and pause entries")
	app.rules.start_round(4)
	var head: Vector2i = app.rules.snake.head
	for index in 3: app._credit_real_apple(5)
	check(app.rules.snake.head == head and app.rules.snake.cells.size() == 6, "third gold pickup shrinks by one tail segment")
	app.rules.start_round()
	for index in 3: app._credit_real_apple(1)
	check(app.rules.snake.cells.size() == 3, "shrink minimum")
	var denied := 0
	app.rules.apple_drive_enabled = false
	for index in 1000:
		app.rules.own_apple_sequence = index
		if not app.rules._next_apple_grows(): denied += 1
	check(denied > 240 and denied < 360, "compact growth weighting")
	app.rules.apple_drive_enabled = true
	app.rules.apple_drive_count = 0
	check(not app.rules._next_apple_grows(), "apple drive still denies first growth")
	manager._apply_upgrade("shield", 2)
	check(manager.absorb_collision("enemy").blocked and is_equal_approx(manager._shield_grace, Manager.SHIELD_GRACE_SECONDS), "shield aftercare")
	manager._apply_upgrade("sprint", 2)
	app.extended.configure(manager)
	var capacity: float = app.extended.sprint_capacity
	app.extended.stamina = 0.0
	app.extended.advance(1.0, manager, app.rules, app.enemy_director)
	check(is_equal_approx(app.extended.stamina, capacity / 8.0) and app.extended.sprint_capacity == capacity, "sprint regeneration uses its regular rate")
	var worm := Worm.new()
	worm.warning_bonus = 0.4
	var cells: Array[Vector2i] = [Vector2i(1, 1)]
	worm._add_attack("boss_laser", cells, cells[0], Vector2i.RIGHT, 0.5, 0.6)
	check(is_equal_approx(worm.attacks[0].remaining, 0.9) and is_equal_approx(worm.attacks[0].duration, 0.6), "boss warning only")
	check(is_equal_approx(app.enemy_director.warning_bonus, 0.4), "director warning bonus")
	app.rules.food = Vector2i(5, 5)
	app.risk_events.start("holes", 0, app.rules)
	app.risk_events.departed(Vector2i(3, 3), app.rules, false)
	check(is_equal_approx(float(app.risk_events.cracking.get(Vector2i(3, 3), 0.0)), 0.64), "event warning bonus")
	for index in 4:
		app.risk_events.event_id = "speed"
		app.risk_events.selected_reward = 0
		app._complete_risk_event()
		app._complete_risk_event()
	check(int(app.achievements.run.get("events_completed", 0)) == 4 and not Roles.available(Roles.EVENT_MAGNET, app.achievements), "completed events once each")
	app.round_manager.advance_time(300.0)
	app._finish_timed_round()
	var saved: Dictionary = app.run_checkpoint.load_checkpoint()
	check(saved.get("achievement_run", {}).get("events_completed", 0) == 4, "event count written to actual checkpoint")
	app._main_menu()
	app.activate("continue_run")
	check(app.screen == "shop" and app.achievements.run.get("events_completed", 0) == 4, "event count restored by continuation")
	app.risk_events.event_id = "speed"
	app.risk_events.selected_reward = 0
	app._complete_risk_event()
	check(Roles.available(Roles.EVENT_MAGNET, app.achievements), "fifth event unlocks character after resume")
	check(app.store.load_achievement_profile().get("earned", {}).has("event_marathon"), "earned achievement persisted")
	app.run_character_id = Roles.EVENT_MAGNET
	check(is_equal_approx(app._voluntary_event_chance(), 0.3456), "event character chance")
	var risk := Risk.new()
	for index in range(1, 21):
		risk.prepare(index, 0.0)
		check(risk.offers.is_empty(), "zero probability never offers an event")
	test_shop(manager)
	app._main_menu()
	await app.audio_manager.finish_playback()
	root.remove_child(app)
	app.free()
	await process_frame
	for suffix in [".sqlite3", ".cfg", ".json", ".json.bak", ".json.tmp"]:
		var path: String = base + suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("NEW ABILITIES ", failures)
	quit(int(not failures.is_empty()))


func test_shop(source: SnakePowerUpManager) -> void:
	var manager := Manager.new(5)
	for id in ["sparfuchs", "goldsucher", "schrumpfkur", "snake_bounty"]:
		manager._definitions[id] = source._definitions[id]
	manager.start_character(Roles.EVENT_MAGNET)
	manager._apply_upgrade("sparfuchs", 2)
	var wallet := Wallet.new()
	wallet.balance = 100
	manager.open_shop(1, wallet)
	var first: Dictionary = manager._offers[0]
	check(first.thrift == 2, "first discount displayed")
	var price: int = first.price
	check(manager.purchase(manager._session_id, 0).ok and wallet.balance == 100 - price, "quoted first purchase")
	check(manager._thrift_used and manager._offers[1].thrift == 0, "next offer loses discount")
	var restored := Manager.new(6)
	restored._definitions = manager._definitions.duplicate()
	check(restored.restore_checkpoint(manager.checkpoint_state(), wallet, Roles.EVENT_MAGNET), "discount and ability ownership restore")
	check(restored._thrift_used and restored.character.name == Roles.EVENT_MAGNET, "used discount and character preserved")
	check(restored.close_shop(restored._session_id), "close shop")
	restored.open_shop(2, wallet)
	check(restored._offers[0].thrift >= 2, "discount restores in next shop")
