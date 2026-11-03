extends RefCounted

const Prices = preload("res://scripts/powerups/power_up_prices.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String


func run() -> Dictionary:
	for method in ["test_requested_price_examples", "test_exact_ceiling_for_all_production_prices_and_rounds",
		"test_zero_and_round_one_have_no_extra_cost", "test_upcoming_round_is_completed_plus_one",
		"test_displayed_quote_is_the_exact_debit", "test_base_affordable_but_final_unaffordable_is_rejected",
		"test_quote_does_not_change_during_open_shop", "test_purchased_card_keeps_original_quote",
		"test_snapshot_changes_cannot_edit_the_quote", "test_later_visit_recalculates_new_upgrade",
		"test_prices_never_change_previous_wallet_transactions", "test_luck_does_not_discount_prices",
		"test_price_calculation_does_not_consume_rarity_randomness", "test_existing_base_prices_are_preserved",
		"test_burrow_epic_resource_and_four_upgrade_quotes", "test_burrow_max_level_is_excluded",
		"test_burrow_level_survives_rounds_and_resets_with_run"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if _failures.size() == before: _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Dynamic prices / %s: %s" % [_case, message])


func _wallet(balance: int = 500):
	var wallet = Wallet.new()
	for index in range(balance): wallet.collect_apple()
	return wallet


func _fixture(base_price: int = 10, max_level: int = 4):
	var definition = Definition.new()
	definition.id = &"price_fixture"
	definition.display_name = "Pricing fixture"
	definition.price = base_price
	definition.max_level = max_level
	return definition


func _manager(base_price: int = 10):
	var manager = Manager.new(173)
	manager.register_definition(_fixture(base_price))
	return manager


func test_requested_price_examples() -> void:
	var examples := {1: 9, 5: 10, 10: 12, 15: 14, 20: 15}
	for round_number in examples:
		_expect(Prices.for_round(10, round_number) == examples[round_number], "base ten matches the requested round %d example" % round_number)
	_expect(Prices.for_round(25, 5) == 25 and Prices.for_round(25, 20) == 38, "exact integer boundaries never round up an extra apple")
	_expect(Prices.for_round(1, 2) == 1 and Prices.for_round(14, 2) == 13, "fractional apple costs always round upwards")


func test_exact_ceiling_for_all_production_prices_and_rounds() -> void:
	for id in ["shield", "wall_portal", "luck", "apple_magnet", "burrow"]:
		var definition = load("res://resources/powerups/%s.tres" % id)
		for level in range(1, int(definition.max_level) + 1):
			var base_price: int = definition.price_for_level(level)
			var previous: int = 0
			for round_number in range(1, 21):
				var price: int = Prices.for_round(base_price, round_number)
				var exact_numerator: int = base_price * (100 + 4 * (round_number - 1)) * 85
				_expect(price * 10000 >= exact_numerator and (price - 1) * 10000 < exact_numerator,
					"price is the unique least whole apple amount covering the exact rational cost")
				_expect(price >= previous, "advancing rounds cannot lower a quote")
				previous = price


func test_zero_and_round_one_have_no_extra_cost() -> void:
	for round_number in range(1, 21):
		_expect(Prices.for_round(0, round_number) == 1, "free definitions stay free")
	for base_price in [1, 4, 7, 10, 24, 1000000]:
		_expect(Prices.for_round(base_price, 1) == maxi(1,ceili(base_price*0.85)), "first-round multiplier is exactly one")
	_expect(Prices.for_round(-1, 2) == 1 and Prices.for_round(10, 0) == 9, "invalid direct helper inputs cannot create negative costs or discounts")


func test_upcoming_round_is_completed_plus_one() -> void:
	for completed_round in [1, 4, 9, 14, 19]:
		var shop: Dictionary = _manager().open_shop(completed_round, _wallet())
		var offer: Dictionary = shop.offers[0]
		_expect(shop.upcoming_round == completed_round + 1 and offer.upcoming_round == completed_round + 1, "shop and quote use the next playable round")
		_expect(offer.base_price == 10 and offer.price == Prices.for_round(10, completed_round + 1) and offer.upgrade_level == 1, "complete quote has the round-adjusted first upgrade")


func test_displayed_quote_is_the_exact_debit() -> void:
	for completed_round in [1, 9, 19]:
		var manager = _manager()
		var wallet = _wallet(100)
		var shop: Dictionary = manager.open_shop(completed_round, wallet)
		var shown: int = shop.offers[0].price
		_expect(manager.purchase(shop.session_id, 0).ok and wallet.balance == 100 - shown and wallet.total_collected == 100, "wallet spends the visible quote once without rewriting collection statistics")
		_expect(not manager.purchase(shop.session_id, 0).ok and wallet.balance == 100 - shown, "duplicate click cannot debit again")


func test_base_affordable_but_final_unaffordable_is_rejected() -> void:
	var manager = _manager()
	var wallet = _wallet(10)
	var shop: Dictionary = manager.open_shop(19, wallet)
	_expect(shop.offers[0].base_price == 10 and shop.offers[0].price == 15 and not shop.offers[0].can_buy, "buy guard uses final cost rather than affordable base price")
	_expect(not manager.purchase(shop.session_id, 0).ok and wallet.balance == 10 and manager.owned_snapshot().is_empty(), "rejected final quote has no side effects")
	for index in range(5): wallet.collect_apple()
	_expect(manager.shop_snapshot().offers[0].can_buy and manager.purchase(shop.session_id, 0).ok and wallet.balance == 0, "exactly affordable final cost succeeds")


func test_quote_does_not_change_during_open_shop() -> void:
	var manager = _manager()
	var wallet = _wallet()
	var first: Dictionary = manager.open_shop(4, wallet)
	var state: int = manager._random.state
	for index in range(5):
		manager.advance_gameplay(99.0)
		var repeated: Dictionary = manager.open_shop(19, _wallet(1))
		_expect(repeated.offers == first.offers and repeated.upcoming_round == 5 and repeated.balance == 500, "later round opens and gameplay time cannot reprice or replace the active visit")
	_expect(manager._random.state == state, "repeated snapshots do not reroll")


func test_purchased_card_keeps_original_quote() -> void:
	var manager = Manager.new(59)
	manager.register_definition(load("res://resources/powerups/burrow.tres"))
	var shop: Dictionary = manager.open_shop(1, _wallet())
	var before: Dictionary = shop.offers[0].duplicate(true)
	manager.purchase(shop.session_id, 0)
	var after: Dictionary = manager.shop_snapshot().offers[0]
	_expect(after.level == 1 and not after.purchased and after.upgrade_level == 2, "last card triggers a new upgrade offer")
	_expect(after.base_price == 14 and after.price == Prices.for_round(14,2) and after.upcoming_round == 2, "automatic replacement keeps the same shop round and scales the new level's base price")
	_expect(before.base_price == 10 and before.price == 9 and before.upgrade_level == 1, "detached original purchase quote is preserved")


func test_snapshot_changes_cannot_edit_the_quote() -> void:
	var manager = _manager()
	var wallet = _wallet()
	var shop: Dictionary = manager.open_shop(9, wallet)
	shop.offers[0].price = 0
	shop.offers[0].base_price = 0
	shop.offers[0].upgrade_level = 99
	shop.offers[0].upcoming_round = 1
	_expect(manager.shop_snapshot().offers[0].price == 12 and manager.purchase(shop.session_id, 0).ok and wallet.balance == 488, "detached UI data cannot change authoritative quote or target level")


func test_later_visit_recalculates_new_upgrade() -> void:
	var manager = Manager.new(59)
	manager.register_definition(load("res://resources/powerups/burrow.tres"))
	var wallet = _wallet()
	var early: Dictionary = manager.open_shop(1, wallet)
	manager.purchase(early.session_id, 0)
	manager.close_shop(manager.shop_snapshot().session_id)
	var later: Dictionary = manager.open_shop(14, wallet)
	_expect(later.offers[0].upgrade_level == 2 and later.offers[0].base_price == 14 and later.offers[0].price == 19 and later.offers[0].upcoming_round == 15, "next visit computes its own upcoming-round quote for the next level")
	_expect(not manager.purchase(early.session_id, 0).ok, "old quote cannot buy in the new visit")


func test_prices_never_change_previous_wallet_transactions() -> void:
	var manager = _manager()
	var wallet = _wallet()
	var first: Dictionary = manager.open_shop(1, wallet)
	manager.purchase(first.session_id, 0)
	manager.close_shop(manager.shop_snapshot().session_id)
	var balance: int = wallet.balance
	manager.open_shop(19, wallet)
	_expect(wallet.balance == balance and manager.owned_snapshot()[0].level == 1, "opening a more expensive shop does not reprice previous purchases")


func test_luck_does_not_discount_prices() -> void:
	var luck_manager = Manager.new(59)
	luck_manager.register_definition(load("res://resources/powerups/luck.tres"))
	var wallet = _wallet()
	for completed_round in range(1, 4):
		var shop: Dictionary = luck_manager.open_shop(completed_round, wallet)
		_expect(luck_manager.purchase(shop.session_id, 0).ok, "real Luck upgrade succeeds")
		luck_manager.close_shop(luck_manager.shop_snapshot().session_id)
	luck_manager.register_definition(_fixture())
	var lucky_shop: Dictionary = luck_manager.open_shop(4, wallet)
	var plain_shop: Dictionary = _manager().open_shop(4, _wallet())
	_expect(lucky_shop.offers[0].price == plain_shop.offers[0].price and lucky_shop.offers[0].price == 10, "Luck level three changes probabilities but leaves the shared price formula intact")


func test_price_calculation_does_not_consume_rarity_randomness() -> void:
	for seed_value in range(30):
		var early = Manager.new(seed_value)
		var late = Manager.new(seed_value)
		early.register_run_power_ups()
		late.register_run_power_ups()
		var early_shop: Dictionary = early.open_shop(1, _wallet())
		var late_shop: Dictionary = late.open_shop(19, _wallet())
		for slot in range(3):
			_expect(early_shop.offers[slot].id == late_shop.offers[slot].id and early_shop.offers[slot].rarity == late_shop.offers[slot].rarity, "price round cannot change the seeded product or rarity selection")
		_expect(early._random.state == late._random.state, "central pricing performs no random draws")


func test_existing_base_prices_are_preserved() -> void:
	var expected := {"shield": [6, 8, 12], "wall_portal": [5, 6, 9, 16], "luck": [7, 9, 16], "apple_magnet": [4, 6, 10]}
	for id in expected:
		var definition = load("res://resources/powerups/%s.tres" % id)
		_expect(definition.max_level == expected[id].size(), "existing product maximum stays three")
		for level in range(1, expected[id].size()+1):
			_expect(definition.price_for_level(level) == expected[id][level - 1], "existing Resource base price is unchanged")


func test_burrow_epic_resource_and_four_upgrade_quotes() -> void:
	var manager = Manager.new(59)
	manager.register_definition(load("res://resources/powerups/burrow.tres"))
	var wallet = _wallet()
	var bases := [10, 14, 18, 24]
	var final_prices := [9, 13, 18, 24]
	for level in range(1, 5):
		var shop: Dictionary = manager.open_shop(level, wallet)
		var offer: Dictionary = shop.offers[0]
		_expect(offer.id == "burrow" and offer.name == "Graben" and offer.rarity == "epic" and offer.max_level == 4, "Graben is the approved four-level epic product")
		_expect(offer.base_price == bases[level - 1] and offer.price == final_prices[level - 1] and offer.upgrade_level == level, "each of four upgrades has its own unchanged base and rounded final quote")
		var effect: String = str([3, 5, 8][level - 1]) + " Rasterfeldern" if level < 4 else "5 Sekunden"
		_expect(offer.description.contains("Shift") and offer.description.contains(effect), "next-level description states activation and exact distance or duration")
		_expect(offer.description.contains("2 Verwendungen" if level < 3 else "3 Verwendungen"), "next-level description states the round's full use budget")
		_expect(manager.purchase(shop.session_id, 0).ok and manager.burrow_level() == level and manager.ability_snapshot().burrow_level == level, "one purchase advances exactly one level")
		manager.close_shop(manager.shop_snapshot().session_id)
	_expect(wallet.balance == 500 - 9 - 13 - 18 - 24, "all four exact final costs use the same existing wallet")


func test_burrow_max_level_is_excluded() -> void:
	var manager = Manager.new(59)
	manager.register_definition(load("res://resources/powerups/burrow.tres"))
	var wallet = _wallet()
	for round_number in range(1, 5):
		var shop: Dictionary = manager.open_shop(round_number, wallet)
		manager.purchase(shop.session_id, 0)
		manager.close_shop(manager.shop_snapshot().session_id)
	var final_shop: Dictionary = manager.open_shop(5, wallet)
	_expect(final_shop.empty and final_shop.offers.size() == 3 and final_shop.owned[0].level == 4, "maximal Graben disappears without duplicate or replacement offers")


func test_burrow_level_survives_rounds_and_resets_with_run() -> void:
	var manager = Manager.new(59)
	manager.register_definition(load("res://resources/powerups/burrow.tres"))
	_expect(manager.burrow_level() == 0, "not owned before purchase")
	var shop: Dictionary = manager.open_shop(1, _wallet())
	manager.purchase(shop.session_id, 0)
	manager.close_shop(manager.shop_snapshot().session_id)
	manager.on_round_started(2)
	manager.on_round_ended(2)
	manager.on_round_started(3)
	_expect(manager.burrow_level() == 1 and manager.ability_snapshot().burrow_level == 1, "run ownership survives normal round boundaries")
	manager.reset_run()
	_expect(manager.burrow_level() == 0 and manager.ability_snapshot().burrow_level == 0 and manager.registered_ids() == PackedStringArray(["burrow"]), "new run resets ownership but keeps the registered definition")
