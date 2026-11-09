extends RefCounted
## Pure inventory, quote, binding and active-gameplay clock contracts.
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Catalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String


func run() -> Dictionary:
	for method in ["test_seven_valid_resources_and_existing_five", "test_all_requested_base_prices",
		"test_frost_three_radii_durations_and_charges", "test_slow_three_durations_and_half_speed",
		"test_shock_three_radii_durations", "test_rewind_distances_and_bounded_clock",
		"test_predator_durations", "test_double_durations_and_speed", "test_exact_fixed_keyboard_mapping",
		"test_reserved_seventh_slot_and_locked_unbought_slots", "test_only_owned_active_abilities_activate",
		"test_round_charges_are_independent", "test_wave_recast_uses_distinct_charges_but_slow_cannot_recast",
		"test_all_round_abilities_refill_exactly_once", "test_effects_end_at_round_transition",
		"test_slow_cooldown_starts_after_effect", "test_slow_long_frame_accounts_only_elapsed_cooldown",
		"test_slow_early_round_end_starts_persistent_cooldown", "test_shop_freezes_every_timer",
		"test_invalid_time_deltas_are_ignored", "test_next_boundary_covers_effect_and_cooldown",
		"test_ability_boundaries_do_not_signal_shield_recharge",
		"test_phoenix_one_and_two_lifetime_revives", "test_phoenix_upgrade_retains_spent_lives",
		"test_phoenix_level_three_five_second_grace", "test_phoenix_short_grace_prevents_duplicate_debits",
		"test_phoenix_never_refills_each_round", "test_shield_can_precede_phoenix_without_consuming_it",
		"test_new_run_clears_all_bought_levels_timers_charges", "test_new_resource_next_level_quotes_and_maximum",
		"test_full_pool_three_unique_frozen_offers", "test_all_new_abilities_use_existing_wallet_and_dynamic_prices",
		"test_insufficient_balance_and_duplicate_purchase", "test_detached_effect_and_hud_snapshots",
		"test_invalid_ability_data_is_rejected"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Active inventory / %s: %s" % [_case, message])


func _wallet(balance: int = 1000):
	var wallet = Wallet.new()
	wallet.collect_apple(balance)
	return wallet


func _manager(ids: Array = []):
	var manager = Manager.new(113)
	for id in ids:
		_expect(manager.register_definition(load("res://resources/powerups/%s.tres" % id)), "approved Resource registers once")
	return manager


func _buy(manager, wallet, id: String) -> Dictionary:
	var shop: Dictionary = manager.open_shop(manager._completed_round + 1, wallet)
	var result: Dictionary = {}
	for offer in shop.offers:
		if offer.get("id", "") == id:
			result = manager.purchase(shop.session_id, offer.slot)
	manager.close_shop(manager.shop_snapshot().session_id)
	return result


func _level(id: String, level: int = 1):
	var manager = _manager([id])
	var wallet = _wallet()
	for index in range(level): _expect(_buy(manager, wallet, id).get("ok", false), "real shop upgrade succeeds")
	manager.on_round_started(1)
	return manager


func test_seven_valid_resources_and_existing_five() -> void:
	var manager = Manager.new()
	manager.register_run_power_ups()
	_expect(manager.registered_ids().size() == 22, "exactly twenty_two approved products")
	for id in Catalog.ALL_IDS:
		var definition = load("res://resources/powerups/%s.tres" % id)
		_expect(definition.validation_error().is_empty() and definition.max_level == 3, "valid three-level Resource")
		_expect(not definition.icon_glyph.is_empty(), "central icon glyph is present")
		_expect(definition.rarity == ("rare" if id in [Catalog.FROST, Catalog.SLOW] else "epic" if id in [Catalog.SHOCK, Catalog.REWIND] else "legendary"), "requested rarity")
	for id in ["shield", "wall_portal", "luck", "apple_magnet", "burrow"]:
		_expect(id in manager.registered_ids(), "existing product retained")


func test_all_requested_base_prices() -> void:
	var expected := {Catalog.FROST: [7, 10, 14], Catalog.SLOW: [8, 11, 15], Catalog.SHOCK: [12, 16, 22],
		Catalog.REWIND: [12, 17, 23], Catalog.PHOENIX: [20, 28, 38], Catalog.PREDATOR: [19, 27, 36], Catalog.DOUBLE: [18, 25, 35]}
	for id in expected:
		var resource = load("res://resources/powerups/%s.tres" % id)
		for level in range(1, 4): _expect(resource.price_for_level(level) == expected[id][level - 1], "base price matches specification")


func test_frost_three_radii_durations_and_charges() -> void:
	for level in range(1, 4):
		var manager = _level(Catalog.FROST, level)
		var config: Dictionary = manager.ability_config(Catalog.FROST)
		_expect(config.radius == [4, 6, 8][level - 1] and config.duration == [2.0, 3.0, 4.0][level - 1], "all frost radii and seconds")
		_expect(config.boss_speed_multiplier == 0.75 and config.max_charges == 2, "boss quarter slow and two uses")


func test_slow_three_durations_and_half_speed() -> void:
	for level in range(1, 4):
		var config: Dictionary = _level(Catalog.SLOW, level).ability_config(Catalog.SLOW)
		_expect(config.duration == [3.0, 5.0, 7.0][level - 1] and config.speed_multiplier == 0.5 and config.cooldown_duration == 20.0, "slow duration, multiplier and cooldown")


func test_shock_three_radii_durations() -> void:
	for level in range(1, 4):
		var config: Dictionary = _level(Catalog.SHOCK, level).ability_config(Catalog.SHOCK)
		_expect(config.radius == [3, 5, 7][level - 1] and config.duration == [2.0, 3.0, 4.0][level - 1] and config.max_charges == 2, "shock radius, duration, two uses")


func test_rewind_distances_and_bounded_clock() -> void:
	for level in range(1, 4):
		var config: Dictionary = _level(Catalog.REWIND, level).ability_config(Catalog.REWIND)
		_expect(config.distance == [3, 5, 8][level - 1] and is_equal_approx(config.duration, config.distance * config.step_seconds), "bounded reverse duration matches distance")


func test_predator_durations() -> void:
	for level in range(1, 4): _expect(_level(Catalog.PREDATOR, level).ability_config(Catalog.PREDATOR).duration == [3.0, 5.0, 8.0][level - 1], "predator three durations")


func test_double_durations_and_speed() -> void:
	for level in range(1, 4):
		var config: Dictionary = _level(Catalog.DOUBLE, level).ability_config(Catalog.DOUBLE)
		_expect(config.duration == [8.0, 12.0, 18.0][level - 1] and config.speed_multiplier == (1.25 if level == 3 else 1.0), "ghost durations and final twenty-five-percent boost")


func test_exact_fixed_keyboard_mapping() -> void:
	for number in range(1, 7):
		_expect(Catalog.for_key(KEY_0 + number) == Catalog.ACTIVE_BINDINGS[number], "normal number binding")
		_expect(Catalog.ability_for_key(KEY_KP_0 + number) == Catalog.ACTIVE_BINDINGS[number], "numpad optional binding")
	for keycode in [KEY_0, KEY_7, KEY_KP_7, KEY_UP, KEY_W]:
		_expect(Catalog.for_key(keycode).is_empty(), "reserved and movement keys are not active abilities")
	_expect(Catalog.for_key(KEY_SHIFT) == Catalog.BURROW, "burrow remains an actively triggered ability")
	_expect(Catalog.for_key(KEY_SPACE) == Catalog.SPRINT, "sprint remains an actively triggered ability")


func test_reserved_seventh_slot_and_locked_unbought_slots() -> void:
	var manager = Manager.new()
	manager.register_run_power_ups()
	var data: Dictionary = manager.ability_snapshot()
	_expect(data.slots.size() == 7 and data.slots[6].reserved and data.slots[6].key == 7 and data.slots[6].id == "", "seventh slot is reserved")
	for slot in data.slots:
		_expect(slot.level == 0 and not slot.available and not slot.active, "unowned ability stays locked")
	_expect(data.phoenix.key == 0 and data.phoenix.level == 0, "phoenix is passive and has no active slot")


func test_only_owned_active_abilities_activate() -> void:
	var manager = _level(Catalog.FROST)
	for id in [Catalog.SLOW, Catalog.SHOCK, Catalog.REWIND, Catalog.PHOENIX, "unknown", "shield"]:
		_expect(not manager.activate_ability(id), "unowned, passive and unknown products do nothing")
	_expect(manager.activate_ability(Catalog.FROST), "owned ability activates directly")


func test_round_charges_are_independent() -> void:
	var manager = _manager([Catalog.FROST, Catalog.SHOCK, Catalog.PREDATOR])
	var wallet = _wallet()
	for id in [Catalog.FROST, Catalog.SHOCK, Catalog.PREDATOR]: _expect(_buy(manager, wallet, id).get("ok", false), "small pool guarantees target purchase")
	manager.on_round_started(1)
	manager.activate_ability(Catalog.FROST)
	var data: Dictionary = manager.ability_snapshot().abilities
	_expect(data[Catalog.FROST].charges == 1 and data[Catalog.SHOCK].charges == 2 and data[Catalog.PREDATOR].charges == 1, "one charge only on selected product")


func test_wave_recast_uses_distinct_charges_but_slow_cannot_recast() -> void:
	for id in [Catalog.FROST, Catalog.SHOCK]:
		var manager = _level(id)
		_expect(manager.activate_ability(id), "first deliberate wave key consumes one use")
		manager.advance_gameplay(0.5)
		_expect(manager.activate_ability(id), "a second deliberate key may use the second wave charge during its status")
		_expect(manager.ability_snapshot().abilities[id].charges == 0 and manager.ability_effect_remaining(id) == manager.ability_config(id).duration, "recast consumes only its own use and renews the wave duration")
		for index in range(10): _expect(not manager.activate_ability(id), "missing third charge never spends or changes active effect")
		manager.advance_gameplay(manager.ability_config(id).duration)
		_expect(not manager.activate_ability(id), "status expiry cannot refund exhausted round uses")
	var slow = _level(Catalog.SLOW)
	_expect(slow.activate_ability(Catalog.SLOW), "slow begins without a round charge")
	slow.advance_gameplay(0.5)
	var before: float = slow.ability_effect_remaining(Catalog.SLOW)
	for index in range(10): _expect(not slow.activate_ability(Catalog.SLOW), "slow cannot be recast during its active duration")
	_expect(slow.ability_effect_remaining(Catalog.SLOW) == before, "rejected slow activation cannot reset its clock")


func test_all_round_abilities_refill_exactly_once() -> void:
	for id in [Catalog.FROST, Catalog.SHOCK, Catalog.REWIND, Catalog.PREDATOR, Catalog.DOUBLE]:
		var manager = _level(id)
		manager.activate_ability(id)
		manager.on_round_ended(1)
		manager.on_round_started(2)
		var maximum: int = 2 if id in [Catalog.FROST, Catalog.SHOCK] else 1
		_expect(manager.ability_snapshot().abilities[id].charges == maximum, "each new round fully refills")
		manager.activate_ability(id)
		manager.on_round_started(2)
		_expect(manager.ability_snapshot().abilities[id].charges == maximum - 1, "duplicate lifecycle call cannot refill")


func test_effects_end_at_round_transition() -> void:
	for id in Catalog.ACTIVE_BINDINGS.values():
		var manager = _level(id)
		manager.activate_ability(id)
		manager.on_round_ended(1)
		_expect(not manager.ability_active(id), "no temporary effect leaks into new round")


func test_slow_cooldown_starts_after_effect() -> void:
	for level in range(1, 4):
		var manager = _level(Catalog.SLOW, level)
		manager.activate_ability(Catalog.SLOW)
		var duration: float = manager.ability_config(Catalog.SLOW).duration
		manager.advance_gameplay(duration - 0.001)
		_expect(manager.ability_snapshot().abilities[Catalog.SLOW].cooldown == 0.0, "no cooldown during effect")
		manager.advance_gameplay(0.001)
		_expect(not manager.ability_active(Catalog.SLOW) and is_equal_approx(manager.ability_snapshot().abilities[Catalog.SLOW].cooldown, 20.0), "twenty seconds starts at exact effect end")
		manager.advance_gameplay(19.999)
		_expect(not manager.can_activate_ability(Catalog.SLOW), "no early ready")
		manager.advance_gameplay(0.001)
		_expect(manager.can_activate_ability(Catalog.SLOW), "ready after full cooldown")


func test_slow_long_frame_accounts_only_elapsed_cooldown() -> void:
	var manager = _level(Catalog.SLOW)
	manager.activate_ability(Catalog.SLOW)
	manager.advance_gameplay(5.0)
	_expect(manager.ability_snapshot().abilities[Catalog.SLOW].cooldown == 18.0, "three effect seconds, only two cooldown seconds")
	manager.advance_gameplay(100.0)
	_expect(manager.can_activate_ability(Catalog.SLOW), "long frame saturates at zero")


func test_slow_early_round_end_starts_persistent_cooldown() -> void:
	var manager = _level(Catalog.SLOW)
	manager.activate_ability(Catalog.SLOW)
	manager.advance_gameplay(1.0)
	manager.on_round_ended(1)
	_expect(manager.ability_snapshot().abilities[Catalog.SLOW].cooldown == 20.0, "early end begins cooldown")
	manager.on_round_started(2)
	manager.advance_gameplay(4.0)
	manager.on_round_ended(2)
	manager.on_round_started(3)
	_expect(manager.ability_snapshot().abilities[Catalog.SLOW].cooldown == 16.0, "round refill never clears or restarts cooldown")


func test_shop_freezes_every_timer() -> void:
	for id in Catalog.ALL_IDS:
		var manager = _level(id)
		if id == Catalog.PHOENIX: manager.consume_phoenix()
		else: manager.activate_ability(id)
		var shop: Dictionary = manager.open_shop(10, _wallet())
		var before: Dictionary = manager.ability_snapshot()
		manager.advance_gameplay(100.0)
		_expect(manager.ability_snapshot() == before and not manager.activate_ability(id), "shop freezes active and cooldown clocks and activation")
		manager.close_shop(manager.shop_snapshot().session_id)
		manager.advance_gameplay(0.1)
		_expect(manager.ability_snapshot() != before, "active gameplay resumes own timer")


func test_invalid_time_deltas_are_ignored() -> void:
	var manager = _level(Catalog.SLOW)
	manager.activate_ability(Catalog.SLOW)
	var before: Dictionary = manager.ability_snapshot()
	for delta in [NAN, INF, -1.0, 0.0]:
		_expect(not manager.advance_gameplay(delta), "invalid delta rejected")
		_expect(manager.ability_snapshot() == before, "invalid time cannot edit state")


func test_next_boundary_covers_effect_and_cooldown() -> void:
	var manager = _level(Catalog.SLOW)
	_expect(is_inf(manager.next_effect_boundary()), "no timer when ready")
	manager.activate_ability(Catalog.SLOW)
	_expect(manager.next_effect_boundary() == 3.0, "effect duration is next boundary")
	manager.advance_gameplay(3.0)
	_expect(manager.next_effect_boundary() == 20.0, "cooldown is subsequent boundary")


func test_ability_boundaries_do_not_signal_shield_recharge() -> void:
	var manager = _level(Catalog.SLOW)
	manager.activate_ability(Catalog.SLOW)
	_expect(not manager.advance_gameplay(3.0), "ability expiry must not play the unrelated shield-recharge effect")
	_expect(not manager.advance_gameplay(20.0), "cooldown readiness must not signal shield recharge")


func test_phoenix_one_and_two_lifetime_revives() -> void:
	for level in range(1, 4):
		var manager = _level(Catalog.PHOENIX, level)
		var maximum: int = 1 if level == 1 else 2
		for index in range(maximum):
			_expect(manager.consume_phoenix(), "available lifetime charge consumes")
			manager.advance_gameplay(5.0)
		_expect(not manager.consume_phoenix() and manager.ability_snapshot().phoenix.charges == 0, "no extra or negative revive")


func test_phoenix_upgrade_retains_spent_lives() -> void:
	var manager = _level(Catalog.PHOENIX)
	manager.consume_phoenix()
	manager.advance_gameplay(0.15)
	_expect(_buy(manager, _wallet(), Catalog.PHOENIX).get("ok", false), "upgrade after first revive")
	_expect(manager.ability_snapshot().phoenix.charges == 1, "upgrade gives one extra, not two new")
	manager.consume_phoenix()
	manager.advance_gameplay(0.15)
	_expect(_buy(manager, _wallet(), Catalog.PHOENIX).get("ok", false), "final level can be bought")
	_expect(manager.ability_snapshot().phoenix.charges == 0 and not manager.phoenix_available(), "same max at final level never refunds spent lives")


func test_phoenix_level_three_five_second_grace() -> void:
	var manager = _level(Catalog.PHOENIX, 3)
	manager.consume_phoenix()
	manager.advance_gameplay(4.999)
	_expect(manager.phoenix_protected(), "five second protection is still active")
	manager.advance_gameplay(0.001)
	_expect(not manager.phoenix_protected(), "protection ends at five seconds")


func test_phoenix_short_grace_prevents_duplicate_debits() -> void:
	for level in [1, 2]:
		var manager = _level(Catalog.PHOENIX, level)
		manager.consume_phoenix()
		var remaining: int = manager.ability_snapshot().phoenix.charges
		for index in range(10): _expect(not manager.consume_phoenix(), "same-frame repeat cannot revive twice")
		_expect(manager.ability_snapshot().phoenix.charges == remaining, "no duplicate charge")
		manager.advance_gameplay(0.15)
		_expect(not manager.phoenix_protected(), "technical grace is short, not multiple seconds")


func test_phoenix_never_refills_each_round() -> void:
	var manager = _level(Catalog.PHOENIX, 2)
	manager.consume_phoenix()
	for round_number in range(1, 8):
		manager.on_round_ended(round_number)
		manager.on_round_started(round_number + 1)
		_expect(manager.ability_snapshot().phoenix.charges == 1 and not manager.phoenix_protected(), "passive ownership survives but spent lives and ended grace persist")


func test_shield_can_precede_phoenix_without_consuming_it() -> void:
	var manager = _manager(["shield", Catalog.PHOENIX])
	var wallet = _wallet()
	_buy(manager, wallet, "shield")
	_buy(manager, wallet, Catalog.PHOENIX)
	manager.on_round_started(1)
	_expect(manager.absorb_collision("enemy").blocked and manager.ability_snapshot().phoenix.charges == 1, "shield absorbs without touching phoenix inventory")
	manager.advance_gameplay(1.0)
	_expect(not manager.can_absorb("enemy") and manager.consume_phoenix(), "only actual subsequent lethal contact can consume phoenix")


func test_new_run_clears_all_bought_levels_timers_charges() -> void:
	for id in Catalog.ALL_IDS:
		var manager = _level(id, 3)
		if id == Catalog.PHOENIX: manager.consume_phoenix()
		else: manager.activate_ability(id)
		manager.reset_run()
		_expect(manager.owned_snapshot().is_empty() and not manager.ability_active(id) and manager.ability_level(id) == 0, "run reset clears ownership and all effect state")
		_expect(not manager.activate_ability(id) and not manager.phoenix_available(), "reset ability cannot be used")


func test_new_resource_next_level_quotes_and_maximum() -> void:
	for id in Catalog.ALL_IDS:
		var manager = _manager([id])
		var wallet = _wallet()
		for level in range(1, 4):
			var shop: Dictionary = manager.open_shop(level, wallet)
			var offer: Dictionary = shop.offers[0]
			_expect(offer.upgrade_level == level and offer.price == Prices.for_round(offer.base_price, level + 1), "shop shows and charges next upgrade for upcoming round")
			_expect(manager.purchase(shop.session_id, 0).ok, "actual upgrade purchase")
			manager.close_shop(manager.shop_snapshot().session_id)
		var maximum_shop: Dictionary = manager.open_shop(4, wallet)
		_expect(maximum_shop.empty, "maximum-level product no longer offered")


func test_full_pool_three_unique_frozen_offers() -> void:
	for seed_value in range(40):
		var manager = Manager.new(seed_value)
		manager.register_run_power_ups()
		var shop: Dictionary = manager.open_shop(1, _wallet())
		var ids: Array = []
		for offer in shop.offers:
			_expect(offer.has("id") and offer.id not in ids, "full production pool gives three distinct offers")
			ids.append(offer.id)
		_expect(ids.size() == 3 and manager.open_shop(1, _wallet()) == shop, "exactly three offers and no reroll")


func test_all_new_abilities_use_existing_wallet_and_dynamic_prices() -> void:
	for id in Catalog.ALL_IDS:
		var manager = _manager([id])
		var wallet = _wallet(100)
		var shop: Dictionary = manager.open_shop(14, wallet)
		var offer: Dictionary = shop.offers[0]
		_expect(manager.purchase(shop.session_id, 0).ok and wallet.balance == 100 - int(offer.price), "one existing wallet with exact cached dynamic debit")
		_expect(offer.price == Prices.for_round(offer.base_price, 15), "four percent increment still applies")


func test_insufficient_balance_and_duplicate_purchase() -> void:
	var manager = _manager([Catalog.SLOW])
	var wallet = _wallet(0)
	var shop: Dictionary = manager.open_shop(1, wallet)
	_expect(not manager.purchase(shop.session_id, 0).ok and wallet.balance == 0, "no unaffordable purchase or negative balance")
	wallet.collect_apple(100)
	_expect(manager.purchase(shop.session_id, 0).ok, "balance update permits original quote")
	var balance: int = wallet.balance
	_expect(not manager.purchase(shop.session_id, 0).ok and wallet.balance == balance, "one transaction per offer")


func test_detached_effect_and_hud_snapshots() -> void:
	var manager = _level(Catalog.FROST)
	var config: Dictionary = manager.ability_config(Catalog.FROST)
	config.radius = 999
	var data: Dictionary = manager.ability_snapshot()
	data.slots[0].charges = 999
	data.abilities[Catalog.FROST].remaining = 999
	_expect(manager.ability_config(Catalog.FROST).radius == 4 and manager.ability_snapshot().slots[0].charges == 2 and not manager.ability_active(Catalog.FROST), "callers cannot mutate config, charges, or timers through snapshots")


func test_invalid_ability_data_is_rejected() -> void:
	var resource = Definition.new()
	resource.id = &"fixture"
	resource.display_name = "Fixture"
	resource.cooldown_seconds = NAN
	_expect(not resource.validation_error().is_empty(), "nonfinite cooldown rejected")
	resource.cooldown_seconds = 0.0
	resource.level_effects.assign([{"duration": -1.0}])
	_expect(not resource.validation_error().is_empty(), "negative duration rejected")
	resource.level_effects.assign([{"duration": INF}])
	_expect(not resource.validation_error().is_empty(), "nonfinite effect rejected")
