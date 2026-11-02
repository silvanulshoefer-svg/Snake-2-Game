extends RefCounted
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Flight = preload("res://scripts/roguelike/apple_flight.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
var failures: Array[String] = []

func run() -> Dictionary:
	var passed: int = 0
	for method in ["test_definitions", "test_both_purchase_and_exclusion", "test_rarity_and_luck", "test_passives_never_expire", "test_sandbox_level_toggle", "test_flight_speed_and_moving_target", "test_normal_flight_is_unchanged", "test_self_overrides_every_protection", "test_tail_exception", "test_normal_self_protection_unchanged", "test_every_normal_enemy_dies", "test_ordinary_enemy_cannot_respawn", "test_projectiles_and_status", "test_both_bosses_repeated_respawn", "test_boss_respawn_waits_for_safe_space", "test_disable_restores_hazards", "test_reset_discards_respawn", "test_incoming_projectile_and_enemy", "test_active_area_immunity"]:
		var before: int = failures.size()
		call(method)
		if before == failures.size(): passed += 1
	return {"passed": passed, "failures": failures}

func expect(ok: bool, message: String) -> void:
	if not ok: failures.append("Galactic domain: " + message)

func manager():
	var value = Manager.new(993)
	value.register_run_power_ups()
	return value

func rules():
	var value = Rules.new(24, 20, 876)
	value.start_round()
	value.food = Vector2i(22, 17)
	return value

func active(number: int, model, difficulty: String = "normal"):
	var director = Director.new(993 + number)
	director.set_difficulty(difficulty)
	director.start_round(number, model)
	if number in [10, 20]: director.begin_boss_fight(model)
	else: director.enemy._activate(model)
	return director

func test_definitions() -> void:
	var value = manager()
	expect(value.registered_ids().size() == 22, "two additional definitions registered")
	for id in Manager.GALACTIC_IDS:
		var definition = value._definitions[id]
		expect(definition.rarity == "galactic" and definition.price == 25 and definition.max_level == 1, "exact rarity, chosen final base price and one level")
		expect(definition.permanent and not definition.consumable and definition.charges_per_purchase == -1 and definition.activation_key == 0 and definition.cooldown_seconds == 0, "permanent passive without charges, cooldown or key")
		expect(definition.icon != null, "own matching icon is loadable")

func test_both_purchase_and_exclusion() -> void:
	var value = Manager.new(883)
	for id in Manager.GALACTIC_IDS: value.register_definition(load("res://resources/powerups/" + id + ".tres"))
	var wallet = Wallet.new()
	wallet.collect_apple(100)
	var shop: Dictionary = value.open_shop(1, wallet)
	for offer in shop.offers:
		if not offer.has("id"): continue
		expect(int(offer.price) == 26, "4 percent existing upcoming-round scaling")
		expect(value.purchase(shop.session_id, offer.slot).ok, "both can be purchased in the same run")
	expect(wallet.balance == 48 and value.passive_owned(Manager.COSMIC) and value.passive_owned(Manager.UNSTOPPABLE), "only actual quoted purchases debit wallet")
	value.close_shop(value.shop_snapshot().session_id)
	var next: Dictionary = value.open_shop(2, wallet)
	expect(next.empty, "owned max-level passives never offered again")

func test_rarity_and_luck() -> void:
	expect(Rarities.WEIGHTS.galactic == 5 and Rarities.TOTAL_WEIGHT == 10000, "existing galactic tier remains exactly 0.05 percent")
	expect(Rarities.weights_for_luck(2).galactic == 10 and Rarities.weights_for_luck(3).galactic == 20, "existing luck profiles apply without new probability system")

func test_passives_never_expire() -> void:
	var value = manager()
	value.set_sandbox_enabled(true)
	for id in Manager.GALACTIC_IDS: value.sandbox_set_level(id, 1)
	value.advance_gameplay(1000000)
	for id in Manager.GALACTIC_IDS:
		expect(value.ability_active(id) and value._owned[id].charges == -1, "time cannot expire or spend a passive")
	value.clear_galactic_on_death()
	expect(not value.passive_owned(Manager.COSMIC) and not value.passive_owned(Manager.UNSTOPPABLE), "actual death resets both")

func test_sandbox_level_toggle() -> void:
	var value = manager()
	value.set_sandbox_enabled(true)
	for id in Manager.GALACTIC_IDS:
		expect(value.sandbox_set_level(id, 1), "enable individually")
		expect(not value.sandbox_set_level(id, 2), "no invented second level")
		expect(value.sandbox_set_level(id, 0) and not value.passive_owned(id), "disable individually")

func test_flight_speed_and_moving_target() -> void:
	for golden in [false, true]:
		var flight = Flight.new()
		flight.start(Vector2(20, 20), golden, true)
		var seconds: float = 0.0
		while flight.active and seconds < 0.5:
			seconds += 0.01
			flight.advance(0.01, Vector2(650 + seconds * 25, 590), 28, 0.12)
		expect(not flight.active and seconds <= 0.2 and seconds >= 0.025, "far apple visibly flies to moving head within a short moment")
		expect(flight.snapshot().cosmic and flight.golden == golden, "actual food kind is preserved")

func test_normal_flight_is_unchanged() -> void:
	var flight = Flight.new()
	flight.start(Vector2(20, 20), false)
	flight.advance(0.05, Vector2(600, 500), 28, 0.12)
	expect(flight.active and not flight.cosmic and is_equal_approx(flight.age, 0.05), "ordinary magnet retains old flight contract")

func self_pose(model) -> void:
	model.snake.cells.assign([Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4), Vector2i(6, 4)])
	model.snake.direction = Vector2i.RIGHT

func test_self_overrides_every_protection() -> void:
	for underground in [false, true]:
		var model = rules()
		self_pose(model)
		var result: Dictionary = model.step(true, {"lethal_self": true, "self_protection": true, "revival_protection": true, "safe_collision_movement": true, "underground": underground})
		expect(model.phase == Rules.Phase.GAME_OVER and result.get("self_collision", false), "self-contact wins before all defensive paths, including debug immortality")

func test_tail_exception() -> void:
	var model = rules()
	model.snake.cells.assign([Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4)])
	model.snake.direction = Vector2i.RIGHT
	model.step(true, {"lethal_self": true})
	expect(model.phase == Rules.Phase.RUNNING, "tail released on same step is legal")

func test_normal_self_protection_unchanged() -> void:
	var model = rules()
	self_pose(model)
	var result: Dictionary = model.step(true, {"self_protection": true})
	expect(model.phase == Rules.Phase.RUNNING and result.get("self_blocked", false), "without passive shield self-block is unchanged")

func test_every_normal_enemy_dies() -> void:
	for difficulty in ["normal", "extreme"]:
		for number in range(1, 20):
			if number == 10: continue
			var model = rules()
			var director = active(number, model, difficulty)
			director.set_unstoppable(true)
			var body: Array[Vector2i] = director.enemy.body_cells_at(director.enemy.cell)
			expect(not body.is_empty(), "real body exists for normal round %d" % number)
			if body.is_empty(): continue
			var probe: Array[Vector2i] = [body.back()]
			var events: Array = director.resolve_unstoppable_contact(probe)
			expect(not events.is_empty() and director.actors.is_empty(), "complete far-edge body of every normal opponent is destroyed including harmless thief/countdown bomb")

func test_ordinary_enemy_cannot_respawn() -> void:
	var model = rules()
	var director = active(7, model)
	director.set_unstoppable(true)
	var cells: Array[Vector2i] = director.enemy.body_cells_at(director.enemy.cell)
	director.resolve_unstoppable_contact(cells)
	director.advance_time(60, model, 60)
	expect(director.actors.is_empty(), "destroyed ordinary opponent stays dead for rest of round")

func test_projectiles_and_status() -> void:
	var model = rules()
	var director = active(13, model)
	director.enemy.projectiles.append({"id": 999, "cell": model.snake.head, "next_cell": model.snake.head + Vector2i.RIGHT, "remaining": 0.1})
	director.set_unstoppable(true)
	director.resolve_unstoppable_contact(model.snake.cells)
	expect(director.enemy.projectiles.is_empty() and not director.hits_snake(model.snake.cells), "contact projectile removed without damage")
	expect(director.status_at(model.snake.head) == {"frost": false, "web": false, "gravity": false}, "all hostile statuses ignored")

func test_both_bosses_repeated_respawn() -> void:
	for number in [10, 20]:
		for difficulty in ["normal", "extreme"]:
			var model = rules()
			var director = active(number, model, difficulty)
			director.set_unstoppable(true)
			for repeat in range(3):
				var boss = director.enemy
				boss.set_round_elapsed_seconds(25.0)
				var body: Array[Vector2i] = boss.body_cells_at(boss.cell)
				expect(not body.is_empty(), "boss has complete real body")
				if body.is_empty(): break
				var at: Vector2i = body[0]
				model.snake.cells.assign([at, at + Vector2i.RIGHT, at + Vector2i.RIGHT * 2])
				var events: Array = director.resolve_unstoppable_contact(model.snake.cells)
				expect(not events.is_empty() and boss.phase == "galactic_respawn", "whole boss destroyed on any real body contact")
				for property in ["attacks", "projectiles", "summons"]:
					if property in boss: expect(boss.get(property).is_empty(), "all boss-owned hazards cleared")
				director.advance_effect_time(1.99)
				expect(boss.phase == "galactic_respawn", "full approximate two-second delay")
				director.advance_effect_time(0.01)
				expect(boss.phase in ["active", "waiting", "spawn_warning"] and boss.boss_phase == 2, "normal boss lifecycle restored with current phase")
				for cell in boss.body_cells_at(boss.cell): expect(cell not in model.snake.cells and model.board.contains(cell), "respawn fully outside player and inside board")

func test_boss_respawn_waits_for_safe_space() -> void:
	var model = rules()
	var director = active(10, model)
	director.set_unstoppable(true)
	director.resolve_unstoppable_contact(director.enemy.body_cells_at(director.enemy.cell))
	model.start_round(1000000)
	director.advance_effect_time(2.0)
	expect(director.enemy.phase == "waiting" and director.enemy.body_cells_at(director.enemy.cell).is_empty(), "no forced overlap when full board prevents safe placement")

func test_disable_restores_hazards() -> void:
	var model = rules()
	var director = active(1, model)
	var probe: Array[Vector2i] = director.enemy.body_cells_at(director.enemy.cell)
	director.set_unstoppable(true)
	expect(not director.hits_snake(probe), "immunity on")
	director.set_unstoppable(false)
	expect(director.hits_snake(probe), "ordinary hazard resumes when disabled")

func test_reset_discards_respawn() -> void:
	var model = rules()
	var director = active(20, model)
	director.set_unstoppable(true)
	director.resolve_unstoppable_contact(director.enemy.body_cells_at(director.enemy.cell))
	director.clear()
	director.advance_effect_time(10)
	expect(director.actors.is_empty() and director._galactic_respawns.is_empty() and not director.unstoppable_active, "round/run cleanup cannot revive old bosses")

func test_incoming_projectile_and_enemy() -> void:
	var model = rules()
	var director = active(13, model)
	director.enemy.cell = Vector2i(1, 1)
	director.enemy.next_cell = director.enemy.cell
	director.enemy.projectiles.append({"cell": model.snake.head + Vector2i.UP, "direction": Vector2i.DOWN, "remaining": 0.01})
	director.set_unstoppable(true)
	var event: Dictionary = director.advance_time(0.01, model, 0.01)
	expect(not event.lethal and director.enemy.projectiles.is_empty() and not event.get("galactic_destroyed", []).is_empty(), "real projectile entering player is removed after its own grid tick")
	director = active(2, model)
	var actor = director.enemy
	actor.cell = model.snake.head + Vector2i.RIGHT
	actor.heading = Vector2i.LEFT
	actor.next_cell = model.snake.head
	actor.phase_left = 0.01
	director.set_unstoppable(true)
	event = director.advance_time(0.01, model, 0.01)
	expect(not event.lethal and director.actors.is_empty(), "real enemy movement into head destroys enemy in same tick; body contact covered separately")

func test_active_area_immunity() -> void:
	for number in [4, 7, 12]:
		var model = rules()
		var director = active(number, model)
		var actor = director.enemy
		actor.cell = Vector2i(1, 1)
		actor.next_cell = actor.cell
		if number == 4:
			actor.phase = "explosion"
			actor.phase_left = 0.5
			model.snake.cells.assign([Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4)])
		else:
			actor.phase = "attack_active"
			actor.phase_left = 0.5
			actor.attack_cells.assign(model.snake.cells)
		expect(director.hits_snake(model.snake.cells), "fixture active attack is genuinely lethal without passive")
		director.set_unstoppable(true)
		expect(not director.hits_snake(model.snake.cells), "active explosion/laser/electrical attack cannot damage unstoppable player")
