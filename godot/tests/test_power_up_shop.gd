extends RefCounted
## Isolated artificial definitions exist only in this test suite, never in the
## production registry. Exact ticket boundaries avoid statistical flaky tests.

const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")

class HookDefinition extends "res://scripts/powerups/power_up_definition.gd":
	static var events: Array[String] = []
	static var check_callback: Callable
	static var last_context: Dictionary = {}
	static var allowed: bool = true

	func purchase_requirement(context: Dictionary) -> bool:
		if check_callback.is_valid():
			check_callback.call(context)
		return allowed

	func round_started(context: Dictionary) -> void:
		events.append("start:%d" % int(context.round_number))
		last_context = context

	func round_ended(context: Dictionary) -> void:
		events.append("end:%d" % int(context.round_number))
		last_context = context

	func charge_consumed(context: Dictionary) -> void:
		events.append("consume")
		last_context = context

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	var cases: Array[Callable] = [
		test_production_registry_is_empty,
		test_exact_rarity_configuration,
		test_every_integer_ticket_has_the_exact_requested_distribution,
		test_rarity_configuration_is_a_detached_copy,
		test_missing_rarity_falls_back_without_mutating_weights,
		test_empty_and_invalid_tier_lists_are_safe,
		test_wallet_spending_is_atomic_and_preserves_collection,
		test_invalid_definitions_and_duplicates_are_rejected,
		test_registration_freezes_definition_data,
		test_empty_shop_keeps_three_safe_slots,
		test_only_rounds_one_to_nineteen_can_open,
		test_three_offers_are_unique_and_seeded,
		test_small_pool_fills_only_available_slots,
		test_existing_session_cannot_be_rerolled_or_replaced,
		test_closed_round_cannot_be_reopened,
		test_visits_preserve_unspent_real_wallet,
		test_independent_slots_really_draw_different_rarities,
		test_purchase_uses_price_and_never_debits_twice,
		test_multiple_affordable_slots_can_be_bought,
		test_insufficient_balance_and_invalid_slots_do_not_change_state,
		test_stale_session_cannot_spend_from_later_shop,
		test_free_purchase_is_still_once_per_slot,
		test_ui_snapshots_cannot_mutate_offers_or_ownership,
		test_purchase_does_not_change_offer_identity,
		test_maximum_level_excludes_future_offers,
		test_explicit_at_max_override_replenishes_charges_without_level_overflow,
		test_prerequisite_levels_are_checked_before_selection,
		test_dynamic_requirements_are_rechecked_on_purchase,
		test_requirement_reentrancy_cannot_spend_or_close,
		test_consumable_charges_are_validated_and_decremented,
		test_round_hooks_are_once_and_preserve_temporary_ownership,
		test_closed_shop_keeps_live_wallet_for_round_and_charge_hooks,
		test_reset_clears_run_state_and_rejects_old_actions,
		test_reset_does_not_reset_wallet_or_registration,
	]
	for method in cases:
		_case_name = method.get_method()
		HookDefinition.events.clear()
		HookDefinition.check_callback = Callable()
		HookDefinition.last_context = {}
		HookDefinition.allowed = true
		var before: int = _failures.size()
		method.call()
		if _failures.size() == before:
			_passed += 1
	HookDefinition.check_callback = Callable()
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Power-up shop / %s: %s" % [_case_name, detail])


func _definition(id: String = "test_a", rarity: String = "common", price: int = 2):
	var definition = Definition.new()
	definition.id = StringName(id)
	definition.display_name = "Isolated test " + id
	definition.description = "Test fixture without gameplay effects."
	definition.rarity = rarity
	definition.price = price
	return definition


func _wallet(apples: int = 20):
	var wallet = Wallet.new()
	for _index in range(apples):
		wallet.collect_apple()
	return wallet


func _manager(count: int = 3, seed_value: int = 1729):
	var manager = Manager.new(seed_value)
	for index in range(count):
		manager.register_definition(_definition("test_%d" % index))
	return manager


func _ids(snapshot: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for offer in snapshot.offers:
		if offer.has("id"):
			result.append(offer.id)
	return result


func test_production_registry_is_empty() -> void:
	_expect(Manager.new().registered_ids().is_empty(), "No invented product may enter production.")


func test_exact_rarity_configuration() -> void:
	var config: Array[Dictionary] = Rarities.configuration()
	_expect(config.size() == 5 and Rarities.TOTAL_WEIGHT == 10000, "Exactly five tiers and 10,000 tickets are required.")
	var sum: int = 0
	var weights: Array[int] = []
	for entry in config:
		sum += int(entry.weight)
		weights.append(entry.weight)
	_expect(weights == [5495, 3000, 1200, 300, 5] and sum == 10000, "Base weights must match the user's exact percentages.")
	_expect(config[4].id == "galactic" and config[4].weight == 5, "Galactic is exactly 5/10000 = 0.05%.")
	_expect(config[4].color != config[3].color, "Galactic and Legendary need different visual tokens.")


func test_every_integer_ticket_has_the_exact_requested_distribution() -> void:
	var counts: Dictionary = {}
	for ticket in range(10000):
		var id: String = Rarities.rarity_for_ticket(ticket)
		counts[id] = int(counts.get(id, 0)) + 1
	_expect(counts == Rarities.WEIGHTS, "Exhaustive ticket counts must exactly equal every configured weight.")
	_expect(Rarities.rarity_for_ticket(-1).is_empty() and Rarities.rarity_for_ticket(10000).is_empty(), "Out-of-range tickets must be rejected.")
	_expect(Rarities.rarity_for_ticket(9994) == "legendary" and Rarities.rarity_for_ticket(9995) == "galactic", "The five Galactic boundary tickets must be reachable.")


func test_rarity_configuration_is_a_detached_copy() -> void:
	var config: Array[Dictionary] = Rarities.configuration()
	config[0].weight = 1
	config.clear()
	_expect(Rarities.configuration()[0].weight == 5495 and Rarities.configuration().size() == 5, "Presentation must not edit the central probability table.")


func test_missing_rarity_falls_back_without_mutating_weights() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var available: Array[String] = ["galactic"]
	for _index in range(50):
		_expect(Rarities.roll(random, available) == "galactic", "A populated tier must be used even if all other tiers are absent.")
	_expect(Rarities.WEIGHTS.galactic == 5 and Rarities.WEIGHTS.common == 5495, "Fallback must not rewrite original weights.")


func test_empty_and_invalid_tier_lists_are_safe() -> void:
	var random := RandomNumberGenerator.new()
	var empty: Array[String] = []
	var unknown: Array[String] = ["unknown"]
	_expect(Rarities.roll(random, empty).is_empty() and Rarities.roll(random, unknown).is_empty(), "Missing eligible rarity pools must return no selection.")


func test_wallet_spending_is_atomic_and_preserves_collection() -> void:
	var wallet = _wallet(5)
	_expect(not wallet.try_spend(-1) and not wallet.try_spend(6), "Invalid debits must fail.")
	_expect(wallet.balance == 5 and wallet.total_collected == 5, "Failed spending must preserve both values.")
	_expect(wallet.try_spend(0) and wallet.try_spend(5), "Zero and exactly affordable amounts are valid.")
	_expect(wallet.balance == 0 and wallet.total_collected == 5, "Spending must not rewrite lifetime statistics.")
	_expect(not wallet.try_spend(1), "No debt is permitted.")


func test_invalid_definitions_and_duplicates_are_rejected() -> void:
	var manager = Manager.new()
	_expect(not manager.register_definition(null) and not manager.register_definition(Resource.new()), "Only valid definition Resources may register.")
	for field in ["id", "display_name", "rarity", "price", "max_level", "charges_per_purchase", "prerequisites"]:
		var definition = _definition()
		var invalid := {"id": &"", "display_name": "", "rarity": "unknown", "price": -1,
			"max_level": 0, "charges_per_purchase": -2, "prerequisites": {"other": 0}}
		definition.set(field, invalid[field])
		_expect(not manager.register_definition(definition), "Invalid %s must be rejected." % field)
	_expect(manager.register_definition(_definition()) and not manager.register_definition(_definition()), "IDs must be unique.")


func test_registration_freezes_definition_data() -> void:
	var manager = Manager.new()
	var definition = _definition()
	manager.register_definition(definition)
	definition.price = 999
	definition.prerequisites["missing"] = 1
	definition.display_name = "Changed"
	var snapshot: Dictionary = manager.open_shop(1, _wallet())
	_expect(snapshot.offers[0].base_price == 2 and snapshot.offers[0].price == 2 and snapshot.offers[0].name != "Changed", "Definition aliases cannot change frozen base/final prices or requirements.")


func test_empty_shop_keeps_three_safe_slots() -> void:
	var manager = Manager.new()
	var snapshot: Dictionary = manager.open_shop(1, _wallet(7))
	_expect(snapshot.active and snapshot.empty and snapshot.offers.size() == 3, "The production empty pool still opens a valid three-slot shop.")
	_expect(snapshot.balance == 7 and not snapshot.message.is_empty(), "Empty state must show the actual wallet and a useful message.")
	_expect(not manager.purchase(snapshot.session_id, 0).ok, "An empty slot cannot be bought.")
	_expect(manager.close_shop(snapshot.session_id), "The shop must close without a purchase.")


func test_only_rounds_one_to_nineteen_can_open() -> void:
	for number in [-1, 0, 20, 21]:
		_expect(not Manager.new().open_shop(number, _wallet()).active, "Invalid/final rounds must not open shops.")
	for number in [1, 10, 19]:
		_expect(Manager.new().open_shop(number, _wallet()).active, "Every intermediate round, including boss ten, is supported.")
	_expect(not Manager.new().open_shop(1, RefCounted.new()).active, "Only the existing run wallet is accepted.")


func test_three_offers_are_unique_and_seeded() -> void:
	var first: Dictionary = _manager(12).open_shop(1, _wallet())
	var second: Dictionary = _manager(12).open_shop(1, _wallet())
	var ids: Array[String] = _ids(first)
	_expect(ids == _ids(second) and ids.size() == 3, "Seeded selection must be reproducible and fill three slots.")
	_expect(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "Each visit must contain unique products.")


func test_small_pool_fills_only_available_slots() -> void:
	for size in [1, 2]:
		var snapshot: Dictionary = _manager(size).open_shop(1, _wallet())
		_expect(snapshot.offers.size() == 3 and _ids(snapshot).size() == size, "A small pool must use empty slots rather than duplicate products.")


func test_existing_session_cannot_be_rerolled_or_replaced() -> void:
	var manager = _manager(10)
	var wallet = _wallet()
	var original: Dictionary = manager.open_shop(1, wallet)
	_expect(manager.open_shop(1, wallet) == original and manager.open_shop(2, _wallet(99)) == original, "Repeated opens must preserve exactly one existing session and wallet.")


func test_closed_round_cannot_be_reopened() -> void:
	var manager = _manager()
	var snapshot: Dictionary = manager.open_shop(1, _wallet())
	manager.close_shop(manager.shop_snapshot().session_id)
	_expect(not manager.open_shop(1, _wallet()).active, "Closing must not permit a new roll of the same round.")
	_expect(manager.open_shop(2, _wallet()).active, "A later completed round can open a new shop.")


func test_visits_preserve_unspent_real_wallet() -> void:
	var manager = _manager()
	var wallet = _wallet(8)
	var first: Dictionary = manager.open_shop(1, wallet)
	manager.close_shop(manager.shop_snapshot().session_id)
	var second: Dictionary = manager.open_shop(2, wallet)
	_expect(second.balance == 8 and wallet.total_collected == 8, "Leaving without buying preserves the single run wallet.")
	manager.purchase(second.session_id, 0)
	_expect(wallet.balance == 6 and manager.shop_snapshot().balance == 6, "Purchases must debit the rounded upcoming-round price from the supplied wallet immediately.")


func test_independent_slots_really_draw_different_rarities() -> void:
	var found_mixed: bool = false
	for seed_value in range(12):
		var manager = Manager.new(seed_value)
		for rarity in Rarities.ORDER:
			for index in range(3):
				manager.register_definition(_definition("%s_%d" % [rarity, index], rarity))
		var snapshot: Dictionary = manager.open_shop(1, _wallet())
		found_mixed = found_mixed or snapshot.offers[0].rarity != snapshot.offers[1].rarity
	_expect(found_mixed, "One rarity roll must not be reused for all three slots.")


func test_purchase_uses_price_and_never_debits_twice() -> void:
	var manager = _manager()
	var wallet = _wallet(8)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	var result: Dictionary = manager.purchase(snapshot.session_id, 0)
	_expect(result.ok and wallet.balance == 6 and wallet.total_collected == 8, "A successful transaction must debit exactly the displayed rounded price.")
	_expect(result.session.offers[0].purchased and not result.session.offers[0].can_buy, "Purchased cards must be disabled and marked immediately.")
	for _index in range(5):
		_expect(not manager.purchase(snapshot.session_id, 0).ok, "Repeated clicks cannot buy a slot again.")
	_expect(wallet.balance == 6 and manager.owned_snapshot()[0].level == 1, "Repeated clicks must not alter wallet or level.")


func test_multiple_affordable_slots_can_be_bought() -> void:
	var manager = _manager()
	var wallet = _wallet(9)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	for slot in range(3):
		_expect(manager.purchase(snapshot.session_id, slot).ok, "Different affordable cards can each be bought.")
	_expect(wallet.balance == 3 and manager.owned_snapshot().size() == 3, "All three purchases must be independent.")


func test_insufficient_balance_and_invalid_slots_do_not_change_state() -> void:
	var manager = _manager()
	var wallet = _wallet(1)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	_expect(not snapshot.offers[0].can_buy and snapshot.offers[0].reason == "insufficient_balance", "Unaffordable cards must expose a disabled state.")
	for slot in [-1, 0, 3, 999]:
		_expect(not manager.purchase(snapshot.session_id, slot).ok, "Invalid or unaffordable purchases must fail.")
	_expect(wallet.balance == 1 and manager.owned_snapshot().is_empty(), "Failed transactions must have no partial side effects.")


func test_stale_session_cannot_spend_from_later_shop() -> void:
	var manager = _manager()
	var wallet = _wallet()
	var first: Dictionary = manager.open_shop(1, wallet)
	_expect(not manager.close_shop(first.session_id + 1), "An incorrect close ID must leave the current shop open.")
	manager.close_shop(manager.shop_snapshot().session_id)
	var second: Dictionary = manager.open_shop(2, wallet)
	_expect(first.session_id != second.session_id and not manager.purchase(first.session_id, 0).ok, "Old button actions cannot buy from a new shop.")
	_expect(wallet.balance == 20 and manager.shop_snapshot().active, "A stale action cannot debit or close the new shop.")


func test_free_purchase_is_still_once_per_slot() -> void:
	var manager = Manager.new()
	manager.register_definition(_definition("free", "common", 0))
	var wallet = _wallet(1)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	_expect(manager.purchase(snapshot.session_id, 0).ok and not manager.purchase(snapshot.session_id, 0).ok, "Minimum-price definitions still use the transaction/once guard.")
	_expect(wallet.balance == 0, "Free purchases cannot create currency.")


func test_ui_snapshots_cannot_mutate_offers_or_ownership() -> void:
	var manager = _manager()
	var snapshot: Dictionary = manager.open_shop(1, _wallet())
	var original_ids: Array[String] = _ids(snapshot)
	snapshot.offers[0].price = -100
	snapshot.offers[0].purchased = true
	manager.purchase(snapshot.session_id, 0)
	var owned: Array[Dictionary] = manager.owned_snapshot()
	owned[0].level = 999
	_expect(_ids(manager.shop_snapshot()) == original_ids and manager.shop_snapshot().offers[0].price == 2, "Offer snapshots must be detached from live transactions.")
	_expect(manager.owned_snapshot()[0].level == 1, "Inventory snapshots cannot modify levels.")


func test_purchase_does_not_change_offer_identity() -> void:
	var manager = _manager(10)
	var original: Dictionary = manager.open_shop(1, _wallet())
	manager.purchase(original.session_id, 0)
	manager.register_definition(_definition("late_registration", "galactic"))
	_expect(_ids(original) == _ids(manager.shop_snapshot()), "Purchasing or adding definitions must not refill or reroll slots.")


func test_maximum_level_excludes_future_offers() -> void:
	var manager = _manager(1)
	var wallet = _wallet()
	var first: Dictionary = manager.open_shop(1, wallet)
	manager.purchase(first.session_id, 0)
	manager.close_shop(manager.shop_snapshot().session_id)
	_expect(manager.open_shop(2, wallet).empty, "A definition at maximum level must no longer be offered by default.")


func test_explicit_at_max_override_replenishes_charges_without_level_overflow() -> void:
	var manager = Manager.new()
	var definition = _definition()
	definition.allow_at_max_level = true
	definition.consumable = true
	definition.charges_per_purchase = 2
	manager.register_definition(definition)
	var wallet = _wallet()
	for number in [1, 2]:
		var snapshot: Dictionary = manager.open_shop(number, wallet)
		_expect(manager.purchase(snapshot.session_id, 0).ok, "An explicit maximum-level override permits later purchases.")
		manager.close_shop(manager.shop_snapshot().session_id)
	_expect(manager.owned_snapshot()[0].level == 1 and manager.owned_snapshot()[0].charges == 4, "Override replenishes charges while clamping the configured maximum level.")


func test_prerequisite_levels_are_checked_before_selection() -> void:
	var manager = Manager.new()
	var base = _definition("base")
	base.max_level = 2
	manager.register_definition(base)
	var gated = _definition("gated")
	gated.prerequisites = {"base": 2}
	manager.register_definition(gated)
	var wallet = _wallet()
	for number in [1, 2]:
		var snapshot: Dictionary = manager.open_shop(number, wallet)
		_expect(_ids(snapshot) == ["base"], "A prerequisite must require the exact configured owned level.")
		manager.purchase(snapshot.session_id, 0)
		manager.close_shop(manager.shop_snapshot().session_id)
	_expect(_ids(manager.open_shop(3, wallet)) == ["gated"], "The newly eligible product becomes available only in the next fixed visit.")


func test_dynamic_requirements_are_rechecked_on_purchase() -> void:
	var manager = Manager.new()
	var definition := HookDefinition.new()
	definition.id = &"hook"
	definition.display_name = "Isolated hook"
	manager.register_definition(definition)
	var wallet = _wallet()
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	# A subclass can inspect existing context without a giant product switch.
	HookDefinition.allowed = false
	var result: Dictionary = manager.purchase(snapshot.session_id, 0)
	_expect(not result.ok and result.reason == "requirements" and manager.owned_snapshot().is_empty(), "Live custom requirements must be checked again before any debit.")
	_expect(wallet.balance == 20, "Rejected custom requirements must preserve the wallet.")


func test_requirement_reentrancy_cannot_spend_or_close() -> void:
	var manager = Manager.new()
	var definition := HookDefinition.new()
	definition.id = &"hook"
	definition.display_name = "Isolated hook"
	definition.price = 2
	manager.register_definition(definition)
	var wallet = _wallet(9)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	var results: Array[bool] = []
	HookDefinition.check_callback = func(_context: Dictionary) -> void:
		results.append(bool(manager.purchase(snapshot.session_id, 0).ok))
		results.append(manager.close_shop(snapshot.session_id))
	manager.shop_snapshot()
	_expect(not results.is_empty() and true not in results, "Custom requirement callbacks cannot reenter purchases or close the current session.")
	_expect(wallet.balance == 9 and manager.owned_snapshot().is_empty(), "Snapshot evaluation must never spend currency.")
	HookDefinition.check_callback = Callable()
	_expect(manager.purchase(snapshot.session_id, 0).ok and wallet.balance == 7, "A normal rounded-price purchase must still work after a blocked reentrant attempt.")


func test_consumable_charges_are_validated_and_decremented() -> void:
	var manager = Manager.new()
	var definition := HookDefinition.new()
	definition.id = &"charges"
	definition.display_name = "Isolated charges"
	definition.consumable = true
	definition.charges_per_purchase = 3
	manager.register_definition(definition)
	var snapshot: Dictionary = manager.open_shop(1, _wallet())
	manager.purchase(snapshot.session_id, 0)
	_expect(not manager.consume_charge("missing") and not manager.consume_charge("charges", 0) and not manager.consume_charge("charges", 4), "Invalid charge consumption must fail without mutation.")
	_expect(manager.consume_charge("charges", 2) and manager.owned_snapshot()[0].charges == 1, "Charge consumption must decrement exactly the requested amount.")
	_expect(HookDefinition.events == ["consume"] and HookDefinition.last_context.state.charges == 1, "Future consumption hooks receive the resulting detached state.")
	_expect(manager.consume_charge("charges") and not manager.consume_charge("charges"), "Charges cannot become negative.")


func test_round_hooks_are_once_and_preserve_temporary_ownership() -> void:
	var manager = Manager.new()
	var definition := HookDefinition.new()
	definition.id = &"temporary"
	definition.display_name = "Isolated temporary metadata"
	definition.permanent = false
	manager.register_definition(definition)
	var snapshot: Dictionary = manager.open_shop(1, _wallet())
	manager.purchase(snapshot.session_id, 0)
	manager.on_round_started(2)
	_expect(HookDefinition.events.is_empty(), "An open shop cannot activate a round.")
	manager.close_shop(manager.shop_snapshot().session_id)
	manager.on_round_started(2, {"test_context": 42})
	manager.on_round_started(2)
	_expect(manager.owned_snapshot()[0].active and HookDefinition.events == ["start:2"], "Each round start must activate and dispatch once.")
	_expect(HookDefinition.last_context.test_context == 42, "Future effects may receive an explicit controller context.")
	manager.on_round_ended(1)
	manager.on_round_ended(2)
	manager.on_round_ended(2)
	_expect(HookDefinition.events == ["start:2", "end:2"] and not manager.owned_snapshot()[0].active, "Round-end hooks must dispatch only once for the correct started round.")
	_expect(manager.owned_snapshot().size() == 1 and not manager.owned_snapshot()[0].permanent, "Temporary metadata must not invent a duration or delete ownership.")
	HookDefinition.last_context.state.level = 999
	_expect(manager.owned_snapshot()[0].level == 1, "Hook context state is a detached copy.")


func test_closed_shop_keeps_live_wallet_for_round_and_charge_hooks() -> void:
	var manager = Manager.new()
	var definition := HookDefinition.new()
	definition.id = &"wallet_hook"
	definition.display_name = "Isolated wallet hook"
	definition.price = 2
	definition.consumable = true
	definition.charges_per_purchase = 1
	manager.register_definition(definition)
	var wallet = _wallet(9)
	var snapshot: Dictionary = manager.open_shop(1, wallet)
	manager.purchase(snapshot.session_id, 0)
	manager.close_shop(manager.shop_snapshot().session_id)
	_expect(manager.shop_snapshot().balance == 7, "A closed shop must retain the actual unspent run balance.")
	manager.on_round_started(2)
	_expect(HookDefinition.last_context.balance == 7, "Round-start hooks must see the existing wallet after leaving the shop.")
	wallet.collect_apple()
	manager.consume_charge("wallet_hook")
	_expect(HookDefinition.last_context.balance == 8 and manager.shop_snapshot().balance == 8, "Later hooks and snapshots must use the same live wallet, not a cached or independent balance.")
	_expect(not manager.purchase(snapshot.session_id, 0).ok and wallet.balance == 8, "Retaining the wallet must not reopen a closed purchase session.")


func test_reset_clears_run_state_and_rejects_old_actions() -> void:
	var manager = _manager()
	var wallet = _wallet()
	var first: Dictionary = manager.open_shop(1, wallet)
	manager.purchase(first.session_id, 0)
	manager.reset_run()
	_expect(manager.owned_snapshot().is_empty() and not manager.shop_snapshot().active, "New runs must clear all ownership and active shop state.")
	var next: Dictionary = manager.open_shop(1, wallet)
	_expect(next.session_id > first.session_id and not manager.purchase(first.session_id, 0).ok, "Session IDs remain monotonic across run resets.")
	_expect(not next.offers[0].purchased and next.owned.is_empty(), "Bought-slot flags cannot leak into a fresh run.")


func test_reset_does_not_reset_wallet_or_registration() -> void:
	var manager = _manager()
	var wallet = _wallet(5)
	manager.open_shop(1, wallet)
	manager.reset_run()
	_expect(wallet.balance == 5 and wallet.total_collected == 5 and manager.registered_ids().size() == 3, "The power-up manager cannot reset the separate run wallet or erase product definitions.")
