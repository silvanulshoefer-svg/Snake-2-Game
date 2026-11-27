extends SceneTree

const Events := preload("res://scripts/roguelike/risk_events.gd")
const Main := preload("res://scenes/main.tscn")
const Manager := preload("res://scripts/powerups/power_up_manager.gd")
const Wallet := preload("res://scripts/roguelike/apple_wallet.gd")
const Rarities := preload("res://scripts/powerups/power_up_rarities.gd")
const Worm := preload("res://scripts/enemies/machine_worm_boss.gd")
const Navigation := preload("res://scripts/enemies/worm_navigation.gd")
const Hydra := preload("res://scripts/enemies/chaos_hydra_boss.gd")
const Balance := preload("res://scripts/enemies/enemy_balance.gd")

var failures: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	if not condition: failures.append(label)


func run() -> void:
	var app = Main.instantiate()
	var base := "user://balance_%d" % OS.get_process_id()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame
	check(app.screen == "main", "main initializes")
	if DisplayServer.get_name() != "headless":
		check(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "visible cursor in main menu")
	app.difficulty = "extreme"
	app._start_roguelike_run()
	check(app.screen == "playing" and app.risk_events.offers.is_empty(), "Extreme starts round one directly")
	check(is_equal_approx(app.step_seconds(), app.STEP_SECONDS.hard - 0.005), "Extreme reduces interval by 5 ms")
	app.risk_events.start("inverted", 0, app.rules)
	app.rules.snake.direction = Vector2i.RIGHT
	app._on_direction(Vector2i.RIGHT)
	check(app.rules._turn_queue.is_empty(), "inverted 180 degree turn rejected")
	app._on_direction(Vector2i.UP)
	app._on_direction(Vector2i.RIGHT)
	app._on_direction(Vector2i.DOWN)
	app._on_direction(Vector2i.LEFT)
	check(app.rules._turn_queue == [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP], "inverts before validating three queued turns")
	app._clear_active_event()
	app.rules.clear_turns()
	app._on_direction(Vector2i.UP)
	check(app.rules._turn_queue == [Vector2i.UP], "normal controls return")
	app.rules.clear_turns()
	app.risk_events.start("speed", 0, app.rules, 0.1, true)
	check(app.risk_events.speed in Events.EXTREME_SPEEDS, "Extreme speed factors")
	app._clear_active_event()
	var previous_character: Dictionary = app.power_up_manager.character
	app.power_up_manager.character = app.Characters.get_character("lightning")
	check(is_equal_approx(app.step_seconds(), app.STEP_SECONDS.hard / 1.10 - 0.005), "lightning combines with absolute Extreme bonus")
	app.power_up_manager._owned.sprint = {"level": 1, "charges": -1, "active": true}
	app._hold_sprint(true)
	app.risk_events.start("speed", 0, app.rules, 0.1, true)
	app.risk_events.speed = 1.55
	check(is_equal_approx(app.movement_step_seconds(), 0.05), "sprint and speed event respect the interval floor")
	app._hold_sprint(false)
	app.power_up_manager._owned.erase("sprint")
	app.power_up_manager.character = previous_character
	app._clear_active_event()
	app._open_screen("event_selection")
	app.activate("event:-1")
	check(app.screen == "event_selection", "Extreme cannot skip an offered event")
	app._open_screen("playing")
	if DisplayServer.get_name() != "headless":
		check(Input.get_mouse_mode() == Input.MOUSE_MODE_HIDDEN, "hidden cursor during gameplay")
		app._open_screen("pause")
		check(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "visible cursor in pause menu")
		app._open_screen("playing")
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		app.get_window().focus_entered.emit()
		check(Input.get_mouse_mode() == Input.MOUSE_MODE_HIDDEN, "focus restores hidden cursor")
	for round_number in range(2, 21):
		app.risk_events.prepare(round_number, 1.0)
		var offers: Array[Dictionary] = app.risk_events.offers
		check(offers.size() == 2 and offers[0].id != offers[1].id, "distinct event choices")
		if round_number in [10, 20]:
			check(offers.all(func(offer: Dictionary) -> bool: return offer.id in Events.BOSS_EVENTS), "boss-compatible events")
	# The first source apple is golden, but its wallet value is separate from its count.
	app.power_up_manager._apply_upgrade("apple_drive", 1)
	app._sync_ability_pack()
	var initial_step: float = app.step_seconds()
	var pending: int = app.rules.pending_growth_count()
	for index in range(1, 5):
		app.rules.food = Vector2i(5, 5)
		app.rules.food_golden = index == 1
		app.rules.claim_food()
		check(app.rules.collect_claimed_food() == (5 if index == 1 else 1), "apple value")
		check(app.rules.apple_drive_count == index and app.rules.pending_growth_count() == pending + floori(index * 0.5), "apple parity")
		check(is_equal_approx(app.step_seconds(), initial_step - index * 0.002), "2 ms per apple")
	app.rules.start_round()
	check(app.rules.apple_drive_count == 4, "round transition preserves apple count")
	app.enemy_director.clear()
	for level in range(1, 4):
		app.power_up_manager._apply_upgrade("wormhole", 1)
		app._sync_ability_pack()
		app.ability_pack.gate_retry = 0.0
		app.ability_pack.prepare_gates(app.rules, app.enemy_director)
		app.ability_pack.gate_cooldown = 0.1
		app._advance_power_up_time(0.1)
		check(is_zero_approx(app.ability_pack.gate_cooldown), "running ability timers after portal placement")
		var gates: Array[Vector2i] = app.ability_pack.gates
		check(gates.size() == 2, "two portals")
		if gates.size() != 2: continue
		check(app.ability_pack.gate_size() == [Vector2i.ONE, Vector2i(2, 1), Vector2i(2, 2)][level - 1], "portal size")
		for index in gates.size():
			for cell: Vector2i in app.ability_pack.gate_cells(gates[index]):
				check(Rect2i(3, 3, 34, 14).has_point(cell) and int(cell.x >= 20) == index, "full portal margin and half")
		var offset: Vector2i = app.ability_pack.gate_size() - Vector2i.ONE
		var entry: Vector2i = gates[0] + offset
		check(app.ability_pack.exit_for(entry, Vector2i.RIGHT, app.rules, app.enemy_director) == gates[1] + offset, "offset portal exit")
		for index in range(1 if level == 1 else 3): app.ability_pack.use_gate()
		check(app.ability_pack.gate_available() == (level == 3), "portal usage limit")
		var saved: Dictionary = app.ability_pack.checkpoint()
		app.ability_pack.gate_used = 0
		app.ability_pack.restore(saved)
		check(app.ability_pack.gate_used == saved.gate_used, "portal counter restored")
		app.ability_pack.gate_used = 0
		app.ability_pack.gate_cooldown = 0.0
	for level in range(4):
		var galactic := 0
		for ticket in range(Rarities.TOTAL_WEIGHT):
			if Rarities.rarity_for_ticket(ticket, level) == "galactic": galactic += 1
		check(galactic == 1, "exactly one galactic ticket per luck level")
	var chaser = preload("res://scripts/enemies/chaser_enemy.gd").new()
	for id in ["normal", "hard", "extreme"]:
		chaser.configure_difficulty(id)
		var factor: float = 1.50 if id == "extreme" else 1.33
		check(is_equal_approx(chaser.movement_seconds(Balance.CHASER_STEP_SECONDS), 0.85 / Balance.MOBILE_SPEED_FACTOR / factor), "chaser interval " + id)
	var worm := Worm.new()
	worm.configure_difficulty("extreme")
	var path: Array[Vector2i] = []
	for index in range((worm.segment_count - 1) * Navigation.Balance.SEGMENT_PATH_SPACING + 1):
		path.append(Vector2i(index + 1, 0))
	check(not Navigation.candidate_path(path, Vector2i.LEFT, 40, 20, {}, false, worm.segment_count).is_empty(), "extreme worm can move to corner")
	check(Navigation.candidate_path(path, Vector2i.UP, 40, 20, {}, false, worm.segment_count).is_empty(), "extreme worm cannot leave board")
	var hydra := Hydra.new()
	hydra.configure_difficulty("extreme")
	var anchor := Vector2i(3, 5)
	check(hydra._geometry_is_valid(hydra._part(anchor, hydra.core_size), hydra._initial_heads(anchor), app.rules), "extreme hydra can touch top and left")
	anchor.x -= 1
	check(not hydra._geometry_is_valid(hydra._part(anchor, hydra.core_size), hydra._initial_heads(anchor), app.rules), "extreme hydra cannot leave board")
	test_predator(app)
	await app.audio_manager.finish_playback()
	root.remove_child(app)
	app.free()
	await process_frame
	for suffix in [".sqlite3", ".cfg", ".json", ".json.bak", ".json.tmp"]:
		var temporary_file: String = base + suffix
		if FileAccess.file_exists(temporary_file): DirAccess.remove_absolute(temporary_file)
	print("BALANCE FOCUS ", failures)
	quit(0 if failures.is_empty() else 1)


func test_predator(app) -> void:
	var manager := Manager.new(42)
	manager._definitions[Manager.PREDATOR] = app.power_up_manager._definitions[Manager.PREDATOR]
	var wallet := Wallet.new()
	wallet.balance = 2000
	manager.open_shop(10, wallet)
	for level in range(1, 5):
		check(manager.purchase(manager._session_id, 0).ok and manager.ability_level(Manager.PREDATOR) == level, "purchase predator level %d" % level)
		check(manager._owned.predator.charges == 1, "non-stacking purchase charge")
	var last_price: int = manager._owned.predator.predator_price
	check(int(manager._offers[0].price) == last_price + 30 + 10, "price accumulates with round")
	var clone := Manager.new(72)
	clone._definitions[Manager.PREDATOR] = manager._definitions[Manager.PREDATOR]
	check(clone.restore_checkpoint(manager.checkpoint_state(), wallet), "predator checkpoint validates")
	check(int(clone._offers[0].price) == int(manager._offers[0].price), "predator next price restored")
	check(clone.close_shop(clone._session_id), "close restored shop")
	clone.on_round_started(11)
	check(clone.activate_ability(Manager.PREDATOR) and is_equal_approx(clone.ability_effect_remaining(Manager.PREDATOR), 8.0), "level 4 retains effect")
	clone.on_round_ended(11)
	clone.on_round_started(12)
	check(not clone.can_activate_ability(Manager.PREDATOR), "no round refill")
	clone.on_round_ended(12)
	check(not clone.grant_event_upgrade(RandomNumberGenerator.new(), true, 13).is_empty() and clone._owned.predator.charges == 1, "free upgrade refills")
