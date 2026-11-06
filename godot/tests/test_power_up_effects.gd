extends RefCounted
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
var _passed := 0
var _failures: Array[String] = []
var _case: String

func run() -> Dictionary:
	for method in ["test_only_two_registered_products", "test_next_level_prices_and_descriptions",
		"test_invalid_level_data_is_rejected", "test_exact_prices_wallet_and_duplicate_purchase",
		"test_maximum_levels_leave_empty_slots", "test_fixed_fallback_offers_without_reroll",
		"test_shield_one_blocks_enemy_once", "test_shield_one_never_blocks_self_or_walls",
		"test_shield_two_blocks_self", "test_grace_does_not_consume_twice_or_last_forever",
		"test_level_three_recharges_at_twenty_seconds", "test_regeneration_repeats_and_never_stacks",
		"test_shop_freezes_cooldown", "test_round_lifecycle_keeps_spent_charge_and_cooldown",
		"test_portal_upgrade_sets_exact_remaining_counts", "test_portal_levels_one_two_and_unlimited",
		"test_four_wall_directions_preserve_other_axis", "test_portal_destination_self_collision_is_real",
		"test_portal_collects_real_food_and_keeps_tail_rules", "test_self_shield_rejects_invalid_step_and_recovers",
		"test_classic_wall_and_self_collisions_are_unchanged", "test_abilities_use_independent_charges",
		"test_invalid_times_and_new_run_reset", "test_snapshots_cannot_mutate_live_state"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Power-up effects / %s: %s" % [_case, message])

func _manager():
	var manager = Manager.new(391)
	# These legacy effect cases deliberately exercise the original two-item pool.
	for id in ["shield", "wall_portal"]:
		manager.register_definition(load("res://resources/powerups/%s.tres" % id))
	return manager

func _wallet():
	var wallet = Wallet.new()
	for i in range(200): wallet.collect_apple()
	return wallet

func buy(manager, wallet, id: String) -> Dictionary:
	var shop: Dictionary = manager.open_shop(manager._completed_round + 1, wallet)
	var result := {}
	for offer in shop.offers:
		if offer.get("id", "") == id:
			result = manager.purchase(shop.session_id, offer.slot)
	manager.close_shop(manager.shop_snapshot().session_id)
	return result

func _level(id: String, level: int):
	var manager = _manager()
	var wallet = _wallet()
	for i in range(level): _expect(bool(buy(manager, wallet, id).get("ok", false)), "real shop upgrade succeeds")
	return manager

func test_only_two_registered_products() -> void:
	_expect(_manager().registered_ids() == PackedStringArray(["shield", "wall_portal"]), "exactly two products")
	_expect(Manager.new().registered_ids().is_empty(), "generic manager still supports an explicitly empty registry")

func test_next_level_prices_and_descriptions() -> void:
	for id in ["shield", "wall_portal"]:
		var manager = _manager()
		var wallet = _wallet()
		var prices: Array = [6, 8, 12] if id == "shield" else [5, 6, 9, 16]
		var texts: Array[String] = []
		for level in range(prices.size()):
			var data: Dictionary = manager._definition_snapshot(id)
			_expect(data.price == prices[level] and data.level == level and data.max_level == prices.size(), "next upgrade has its own price and current level")
			_expect(data.rarity == ("rare" if id == "shield" else "common"), "correct existing rarity ID")
			texts.append(data.description)
			buy(manager, wallet, id)
		_expect(texts[0] != texts[1] and texts[1] != texts[2], "each next level explains its actual abilities")

func test_invalid_level_data_is_rejected() -> void:
	var definition = Definition.new()
	definition.id = &"fixture"
	definition.display_name = "Fixture"
	definition.max_level = 3
	definition.level_prices.assign([2, 3])
	_expect(not definition.validation_error().is_empty(), "truncated upgrade data is rejected")
	definition.level_prices.assign([2, -1, 4])
	_expect(not definition.validation_error().is_empty(), "negative prices rejected")

func test_exact_prices_wallet_and_duplicate_purchase() -> void:
	var manager = _manager()
	var wallet = _wallet()
	for id in ["shield", "wall_portal"]:
		for i in range(3 if id == "shield" else 4): buy(manager, wallet, id)
	_expect(wallet.balance == 200 - 6 - 8 - 12 - 5 - 7 - 10 - 18 and wallet.total_collected == 200, "one existing wallet, exact rounded upcoming-round debit, collection total intact")
	manager = _manager()
	var shop: Dictionary = manager.open_shop(1, wallet)
	var slot: int = shop.offers[0].slot
	manager.purchase(shop.session_id, slot)
	var balance: int = wallet.balance
	_expect(not manager.purchase(shop.session_id, slot).ok and wallet.balance == balance, "no duplicate debit")

func test_maximum_levels_leave_empty_slots() -> void:
	var manager = _manager()
	var wallet = _wallet()
	for id in ["shield", "wall_portal"]:
		for i in range(3 if id == "shield" else 4): buy(manager, wallet, id)
	var shop: Dictionary = manager.open_shop(7, wallet)
	_expect(shop.empty and shop.offers.size() == 3 and shop.owned.size() == 2, "both maximum-level products disappear without inventing replacements")

func test_fixed_fallback_offers_without_reroll() -> void:
	for seed_value in range(30):
		var manager = _manager()
		manager._random.seed = seed_value
		var first: Dictionary = manager.open_shop(1, _wallet())
		var second: Dictionary = manager.open_shop(1, _wallet())
		_expect(first == second and not first.empty, "shop cannot reroll")
		var ids: Array[String] = []
		for offer in first.offers:
			if offer.has("id"): ids.append(offer.id)
		ids.sort()
		_expect(ids == ["shield", "wall_portal"], "existing fallback fills two unique available slots")

func test_shield_one_blocks_enemy_once() -> void:
	var manager = _level("shield", 1)
	_expect(manager.absorb_collision("enemy") == {"blocked": true, "consumed": true}, "first lethal enemy/attack contact is absorbed")
	_expect(manager.ability_snapshot().shield_charges == 0, "one charge consumed")
	manager.advance_gameplay(1.0)
	_expect(not manager.absorb_collision("enemy").blocked, "next contact is lethal")

func test_shield_one_never_blocks_self_or_walls() -> void:
	var manager = _level("shield", 1)
	for kind in ["self", "wall"]: _expect(not manager.absorb_collision(kind).blocked, "level one has no body or wall protection")
	_expect(manager.ability_snapshot().shield_charges == 1, "unhandled collisions do not waste a charge")

func test_shield_two_blocks_self() -> void:
	var manager = _level("shield", 2)
	_expect(manager.absorb_collision("self").consumed and manager.ability_snapshot().shield_charges == 0, "level two uses its single charge on self contact")
	_expect(not manager.absorb_collision("wall").blocked, "even grace never protects a wall")

func test_grace_does_not_consume_twice_or_last_forever() -> void:
	var manager = _level("shield", 2)
	manager.absorb_collision("enemy")
	for i in range(10): _expect(manager.absorb_collision("self") == {"blocked": true, "consumed": false}, "same lingering hazard cannot trigger duplicate use")
	manager.advance_gameplay(Manager.SHIELD_GRACE_SECONDS)
	_expect(not manager.can_absorb("enemy"), "bounded protection expires exactly")

func test_level_three_recharges_at_twenty_seconds() -> void:
	var manager = _level("shield", 3)
	manager.absorb_collision("enemy")
	_expect(not manager.advance_gameplay(19.999) and manager.ability_snapshot().shield_charges == 0, "no early refill")
	_expect(manager.advance_gameplay(0.001) and manager.ability_snapshot().shield_charges == 1, "exact 20-second refill")

func test_regeneration_repeats_and_never_stacks() -> void:
	var manager = _level("shield", 3)
	for i in range(4):
		_expect(manager.absorb_collision("enemy").consumed, "each renewed shield can be used")
		manager.advance_gameplay(25.0)
		_expect(manager.ability_snapshot().shield_charges == 1, "at most one charge even after a long frame")

func test_shop_freezes_cooldown() -> void:
	var manager = _level("shield", 3)
	manager.absorb_collision("enemy")
	manager.advance_gameplay(4.0)
	var shop: Dictionary = manager.open_shop(4, _wallet())
	manager.advance_gameplay(100.0)
	_expect(manager.ability_snapshot().shield_recharge == 16.0, "shop does not advance cooldown")
	manager.close_shop(manager.shop_snapshot().session_id)
	manager.advance_gameplay(16.0)
	_expect(manager.ability_snapshot().shield_charges == 1, "resumes afterwards")

func test_round_lifecycle_keeps_spent_charge_and_cooldown() -> void:
	for level in [1, 2, 3]:
		var manager = _level("shield", level)
		manager.on_round_started(1)
		manager.absorb_collision("enemy")
		manager.on_round_ended(1)
		manager.on_round_started(2)
		_expect(manager.ability_snapshot().shield_charges == 0, "new round never refills spent shields")
		_expect(manager.ability_snapshot().shield_recharge == (20.0 if level == 3 else 0.0), "only level three has a persistent cooldown")

func test_portal_upgrade_sets_exact_remaining_counts() -> void:
	var manager = _manager()
	var wallet = _wallet()
	buy(manager, wallet, "wall_portal")
	manager.use_portal()
	buy(manager, wallet, "wall_portal")
	_expect(manager.ability_snapshot().portal_charges == 2, "upgrade resets remaining charges to exactly two")
	manager.use_portal()
	buy(manager, wallet, "wall_portal")
	_expect(manager.ability_snapshot().portal_charges == 3 and not manager.ability_snapshot().portal_unlimited, "level three has three uses")
	buy(manager, wallet, "wall_portal")
	_expect(manager.ability_snapshot().portal_unlimited, "level four becomes unlimited")

func test_portal_levels_one_two_and_unlimited() -> void:
	for level in [1, 2, 3, 4]:
		var manager = _level("wall_portal", level)
		for i in range(20): _expect(manager.use_portal() == (level == 4 or i < level), "exact finite/unlimited portal uses")
		_expect(manager.ability_snapshot().portal_charges >= 0, "HUD never exposes negative finite charges")

func _edge(direction: Vector2i):
	var rules = Rules.new(28, 14, 99)
	rules.start_round()
	var head := Vector2i(rules.board.columns - 1 if direction.x > 0 else 0, 7) if direction.x != 0 else Vector2i(14, rules.board.rows - 1 if direction.y > 0 else 0)
	rules.snake.cells.assign([head, head - direction, head - direction * 2])
	rules.snake.direction = direction
	rules.food = Vector2i(12, 12)
	return rules

func test_four_wall_directions_preserve_other_axis() -> void:
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var rules = _edge(direction)
		var old: Array[Vector2i] = rules.snake.cells.duplicate()
		var result: Dictionary = rules.step(true, {"wall_portal": true})
		var target := Vector2i(posmod(old[0].x + direction.x, rules.board.columns),
			posmod(old[0].y + direction.y, rules.board.rows))
		_expect(rules.snake.cells == [target, old[0], old[1]] and rules.snake.direction == direction and rules.phase == Rules.Phase.RUNNING and result.portal_used, "only head wraps, body follows without a global teleport")

func test_portal_destination_self_collision_is_real() -> void:
	var rules = _edge(Vector2i.RIGHT)
	rules.snake.cells.assign([Vector2i(rules.board.columns - 1, 7), Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7)])
	rules.step(true, {"wall_portal": true})
	_expect(rules.phase == Rules.Phase.GAME_OVER, "portal destination does not ignore real body collision")

func test_portal_collects_real_food_and_keeps_tail_rules() -> void:
	var rules = _edge(Vector2i.RIGHT)
	rules.food = Vector2i(0, 7)
	rules.step(true, {"wall_portal": true})
	_expect(rules.score == 1 and rules.snake.cells.size() == 4, "normal food at destination grows and scores exactly once")
	rules = _edge(Vector2i.RIGHT)
	rules.snake.cells.assign([Vector2i(rules.board.columns - 1, 7), Vector2i(rules.board.columns - 2, 7), Vector2i(0, 7)])
	rules.step(true, {"wall_portal": true})
	_expect(rules.phase == Rules.Phase.RUNNING, "vacating tail remains a legal destination")

func test_self_shield_rejects_invalid_step_and_recovers() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.snake.cells.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	rules.snake.direction = Vector2i.UP
	rules.request_turn(Vector2i.RIGHT)
	rules.request_turn(Vector2i.DOWN)
	var before: Array[Vector2i] = rules.snake.cells.duplicate()
	var result: Dictionary = rules.step(true, {"self_protection": true})
	_expect(result.self_blocked and rules.snake.cells == before and rules.queued_turns().is_empty() and rules.phase == Rules.Phase.RUNNING, "reject step without overlapping, shrinking or replaying queued turns")
	rules.request_turn(Vector2i.LEFT)
	rules.step()
	_expect(rules.snake.head == Vector2i(4, 5) and rules.snake.cells.size() == before.size(), "safe input leaves the original valid pose")

func test_classic_wall_and_self_collisions_are_unchanged() -> void:
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var rules = _edge(direction)
		rules.step()
		_expect(rules.phase == Rules.Phase.GAME_OVER, "no ability policy means unchanged classic walls")

func test_abilities_use_independent_charges() -> void:
	var manager = _manager()
	var wallet = _wallet()
	buy(manager, wallet, "shield")
	buy(manager, wallet, "wall_portal")
	manager.use_portal()
	_expect(manager.ability_snapshot().shield_charges == 1, "portal does not spend shield")
	manager.absorb_collision("enemy")
	_expect(manager.ability_snapshot().portal_charges == 0, "shield cannot refill or spend portal")

func test_invalid_times_and_new_run_reset() -> void:
	var manager = _level("shield", 3)
	manager.absorb_collision("enemy")
	for delta in [-1.0, NAN, INF, 0.0]: manager.advance_gameplay(delta)
	_expect(manager.ability_snapshot().shield_recharge == 20.0, "invalid deltas do not mutate timers")
	manager.reset_run()
	_expect(manager.owned_snapshot().is_empty() and manager.ability_snapshot().shield_grace == 0.0 and not manager.portal_available(), "full run reset including grace")

func test_snapshots_cannot_mutate_live_state() -> void:
	var manager = _level("shield", 3)
	var data: Dictionary = manager.ability_snapshot()
	data.shield_charges = 99
	manager.owned_snapshot()[0].charges = 99
	_expect(manager.ability_snapshot().shield_charges == 1, "detached HUD/shop snapshots")
