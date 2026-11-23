extends RefCounted

const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String


func run() -> Dictionary:
	for method in ["test_exact_thirty_approved_definitions", "test_prices_rarities_and_next_descriptions",
		"test_exact_wallet_costs_and_no_second_purchase", "test_all_gold_chance_combinations",
		"test_magnet_levels_replace_instead_of_accumulate", "test_exact_full_ticket_profiles",
		"test_each_luck_level_improves_shop_profile",
		"test_profile_boundaries_and_invalid_tickets", "test_profile_data_is_detached",
		"test_base_seeded_roll_is_unchanged", "test_missing_tier_fallback_uses_luck_weights",
		"test_shop_generation_uses_owned_luck", "test_purchase_does_not_reroll_current_shop",
		"test_levels_persist_across_rounds", "test_new_run_resets_luck_magnet_and_sessions",
		"test_max_levels_are_excluded_from_offers", "test_three_unique_slots_from_thirty_products",
		"test_invalid_purchase_cannot_change_effects", "test_all_available_tier_subsets", "test_galactic_reachable_in_each_slot", "test_sandbox_profiles_and_descriptions"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Luck/magnet / %s: %s" % [_case, message])


func _manager(ids: Array[String] = ["luck", "apple_magnet"]):
	var manager = Manager.new(391)
	for id in ids:
		_expect(manager.register_definition(load("res://resources/powerups/%s.tres" % id)), "valid definition registered")
	return manager


func _wallet():
	var wallet = Wallet.new()
	for i in range(500): wallet.collect_apple()
	return wallet


func _buy(manager, wallet, id: String) -> Dictionary:
	var shop: Dictionary = manager.open_shop(manager._completed_round + 1, wallet)
	var result: Dictionary = {"ok": false}
	for offer in shop.offers:
		if offer.get("id", "") == id:
			result = manager.purchase(shop.session_id, offer.slot)
	manager.close_shop(manager.shop_snapshot().session_id)
	_expect(bool(result.ok), "real shop purchase succeeds for " + id)
	return result


func test_exact_thirty_approved_definitions() -> void:
	var manager = Manager.new(43)
	manager.register_run_power_ups()
	_expect(manager.registered_ids() == PackedStringArray(["apple_breeder", "apple_duplicator", "apple_magnet", "black_hole", "bomb_tail", "burrow", "chain_lightning", "cosmic_suction", "discount_hunter", "doppelganger", "fate_dice", "fire_tail", "frost_wave", "golden_harvest", "luck", "phoenix", "predator", "rewind", "shedding", "shield", "shield_drone", "shock_wave", "snake_king", "sprint", "static_field", "time_slow", "time_thief", "unstoppable", "wall_portal", "wormhole"]), "exactly thirty explicitly approved products, no additional product")
	_expect(Manager.new().registered_ids().is_empty(), "generic fixture managers still start empty")
	for id in manager.registered_ids():
		_expect(manager._definitions[id].validation_error().is_empty(), "resource is valid")


func test_prices_rarities_and_next_descriptions() -> void:
	for id in ["luck", "apple_magnet"]:
		var manager = _manager()
		var wallet = _wallet()
		var prices: Array = [7, 9, 16] if id == "luck" else [4, 6, 10]
		var texts: Array[String] = []
		for level in range(3):
			var data: Dictionary = manager._definition_snapshot(id)
			_expect(data.level == level and data.max_level == 3 and data.price == prices[level], "current level and exact next price")
			_expect(data.rarity == ("rare" if id == "luck" else "common"), "approved rarity")
			_expect(data.permanent and not data.consumable, "passive run power-up without charges")
			texts.append(data.description)
			_buy(manager, wallet, id)
		_expect(not texts[0].is_empty() and texts[0] != texts[1] and texts[1] != texts[2], "all upgrade descriptions explain different levels")


func test_exact_wallet_costs_and_no_second_purchase() -> void:
	var manager = _manager()
	var wallet = _wallet()
	for id in ["luck", "apple_magnet"]:
		for level in range(3): _buy(manager, wallet, id)
	_expect(wallet.balance == 500 - 7 - 9 - 16 - 4 - 7 - 11 and wallet.total_collected == 500, "existing wallet debited exact rounded upcoming-round costs, collection count retained")
	manager = _manager()
	var shop: Dictionary = manager.open_shop(1, wallet)
	var slot: int = shop.offers[0].slot
	_expect(manager.purchase(shop.session_id, slot).ok, "first purchase succeeds")
	var balance: int = wallet.balance
	_expect(not manager.purchase(shop.session_id, slot).ok and wallet.balance == balance, "purchased slot cannot debit again")


func test_all_gold_chance_combinations() -> void:
	for luck in range(4):
		for magnet in range(4):
			var manager = _manager()
			var wallet = _wallet()
			for i in range(luck): _buy(manager, wallet, "luck")
			for i in range(magnet): _buy(manager, wallet, "apple_magnet")
			var expected: float = (0.20 if luck == 3 else (0.10 if luck > 0 else 0.0)) + (0.02 if magnet == 3 else 0.0)
			_expect(is_equal_approx(manager.golden_apple_chance(), expected), "one central chance for all sixteen combinations")
			_expect(is_equal_approx(float(manager.ability_snapshot().golden_apple_chance), expected), "HUD snapshot uses same chance")


func test_magnet_levels_replace_instead_of_accumulate() -> void:
	var manager = _manager()
	var wallet = _wallet()
	_expect(manager.magnet_radius() == 0.0, "no ability means no attraction")
	for level in range(1, 4):
		_buy(manager, wallet, "apple_magnet")
		_expect(manager.magnet_radius() == float(level), "radii are exactly 1/2/3, never cumulative")
		_expect(manager.ability_snapshot().magnet_level == level, "detached snapshot reports level")


func test_exact_full_ticket_profiles() -> void:
	var expected: Array[Dictionary] = [
		{"common": 5495, "rare": 3000, "epic": 1200, "legendary": 300, "galactic": 5},
		{"common": 4795, "rare": 3250, "epic": 1500, "legendary": 450, "galactic": 5},
		{"common": 4090, "rare": 3500, "epic": 1800, "legendary": 600, "galactic": 10},
		{"common": 3080, "rare": 3800, "epic": 2300, "legendary": 800, "galactic": 20}]
	for level in range(4):
		var counts: Dictionary = {"common": 0, "rare": 0, "epic": 0, "legendary": 0, "galactic": 0}
		for ticket in range(10000):
			var rarity: String = Rarities.rarity_for_ticket(ticket, level)
			if counts.has(rarity): counts[rarity] += 1
			else: _expect(false, "every ticket maps to exactly one valid rarity")
		_expect(counts == expected[level], "all 10000 tickets match exact normalized profile at level " + str(level))


func test_each_luck_level_improves_shop_profile() -> void:
	for level in range(1, 4):
		var previous: Dictionary = Rarities.weights_for_luck(level - 1)
		var current: Dictionary = Rarities.weights_for_luck(level)
		_expect(current.common < previous.common, "each level reduces common offers")
		for id in ["rare", "epic", "legendary"]:
			_expect(current[id] > previous[id], "each level improves rare/epic/legendary")
		_expect(current.galactic >= previous.galactic and current.galactic > 0, "galactic remains possible, level one deliberately stays at 0.05 percent")
	for level in range(4):
		var total: int = 0
		for item in Rarities.configuration(level): total += int(item.weight)
		_expect(total == 10000, "each profile sums to 100 percent")


func test_profile_boundaries_and_invalid_tickets() -> void:
	for level in range(4):
		var boundary: int = 0
		for item in Rarities.configuration(level):
			_expect(Rarities.rarity_for_ticket(boundary, level) == item.id, "first ticket included")
			boundary += int(item.weight)
			_expect(Rarities.rarity_for_ticket(boundary - 1, level) == item.id, "last ticket included")
		for invalid in [-1, 10000, 10001]:
			_expect(Rarities.rarity_for_ticket(invalid, level).is_empty(), "invalid ticket rejected")


func test_profile_data_is_detached() -> void:
	var weights: Dictionary = Rarities.weights_for_luck(2)
	weights.rare = 0
	var configuration: Array[Dictionary] = Rarities.configuration(3)
	configuration[0].weight = 0
	_expect(Rarities.weights_for_luck(2).rare == 3500 and Rarities.configuration(3)[0].weight == 3080, "callers cannot mutate constants through snapshots")


func test_base_seeded_roll_is_unchanged() -> void:
	for level in [0]:
		var actual := RandomNumberGenerator.new()
		var expected := RandomNumberGenerator.new()
		actual.seed = 85
		expected.seed = 85
		for i in range(1000):
			var ticket: int = expected.randi_range(0, 9999)
			var rarity: String = "common" if ticket < 5495 else ("rare" if ticket < 8495 else ("epic" if ticket < 9695 else ("legendary" if ticket < 9995 else "galactic")))
			_expect(Rarities.roll(actual, Rarities.ORDER, level) == rarity, "base seed sequence and weights preserved")


func test_missing_tier_fallback_uses_luck_weights() -> void:
	for level in range(4):
		var actual := RandomNumberGenerator.new()
		var expected := RandomNumberGenerator.new()
		actual.seed = 832
		expected.seed = 832
		var weights: Dictionary = Rarities.weights_for_luck(level)
		var available: Array[String] = ["epic", "galactic"]
		for i in range(500):
			var rarity: String = Rarities.rarity_for_ticket(expected.randi_range(0, 9999), level)
			if rarity not in available:
				var ticket: int = expected.randi_range(0, int(weights.epic) + int(weights.galactic) - 1)
				rarity = "epic" if ticket < int(weights.epic) else "galactic"
			_expect(Rarities.roll(actual, available, level) == rarity, "missing tiers fall back with current profile")
	_expect(Rarities.roll(RandomNumberGenerator.new(), []).is_empty(), "empty registry has no offer")


func test_shop_generation_uses_owned_luck() -> void:
	var expected_profiles: Array[Array] = [[5495,3000,1200,300,5], [4795,3250,1500,450,5], [4090,3500,1800,600,10], [3080,3800,2300,800,20]]
	for level in range(4):
		for seed_value in range(40):
			var manager = _manager(["luck"])
			var wallet = _wallet()
			for i in range(level): _buy(manager, wallet, "luck")
			var counts: Dictionary = {}
			for rarity in Rarities.ORDER:
				counts[rarity] = 3 + (1 if rarity == "rare" and level < 3 else 0)
				for index in range(3):
					var definition = Definition.new()
					definition.id = StringName(rarity + "_fixture_" + str(index))
					definition.display_name = rarity
					definition.rarity = rarity
					manager.register_definition(definition)
			manager._random.seed = seed_value
			var reference := RandomNumberGenerator.new()
			reference.seed = seed_value
			var shop: Dictionary = manager.open_shop(level + 1, wallet)
			for slot in range(3):
				var ticket: int = reference.randi_range(0, 9999)
				var expected: String = ""
				for index in range(5):
					ticket -= int(expected_profiles[level][index])
					if ticket < 0:
						expected = Rarities.ORDER[index]
						break
				_expect(shop.offers[slot].rarity == expected, "every actual slot uses the exact owned profile")
				reference.randi_range(0, int(counts[expected]) - 1)
				counts[expected] -= 1
			_expect(manager.shop_rarity_configuration() == Rarities.configuration(level), "manager exposes centralized profile")


func test_purchase_does_not_reroll_current_shop() -> void:
	var manager = _manager()
	var wallet = _wallet()
	_buy(manager, wallet, "luck")
	for level in [2, 3]:
		var shop: Dictionary = manager.open_shop(level, wallet)
		var original_ids: Array[String] = []
		var luck_slot: int = -1
		for offer in shop.offers:
			original_ids.append(String(offer.get("id", "")))
			if offer.get("id", "") == "luck": luck_slot = int(offer.slot)
		var random_state: int = manager._random.state
		_expect(manager.purchase(shop.session_id, luck_slot).ok, "Luck upgraded in current shop")
		var repeated: Dictionary = manager.open_shop(level, wallet)
		_expect(repeated.session_id == shop.session_id and manager._random.state == random_state, "same session, no new random draws on purchase/open")
		for slot in range(3):
			_expect(String(repeated.offers[slot].get("id", "")) == original_ids[slot], "every current slot keeps its identity")
		manager.close_shop(manager.shop_snapshot().session_id)


func test_levels_persist_across_rounds() -> void:
	var manager = _manager()
	var wallet = _wallet()
	for id in ["luck", "apple_magnet"]:
		for i in range(3): _buy(manager, wallet, id)
	for round_number in range(1, 5):
		manager.on_round_started(round_number)
		_expect(is_equal_approx(manager.golden_apple_chance(), 0.22) and manager.magnet_radius() == 3.0, "effects survive round start")
		manager.on_round_ended(round_number)
		_expect(manager.ability_snapshot().luck_level == 3 and manager.ability_snapshot().magnet_level == 3, "owned levels survive round end")


func test_new_run_resets_luck_magnet_and_sessions() -> void:
	var manager = _manager()
	var wallet = _wallet()
	_buy(manager, wallet, "luck")
	_buy(manager, wallet, "apple_magnet")
	var old_shop: Dictionary = manager.open_shop(3, wallet)
	manager.reset_run()
	_expect(manager.golden_apple_chance() == 0.0 and manager.magnet_radius() == 0.0 and manager.owned_snapshot().is_empty(), "new run resets both passive effects")
	var new_shop: Dictionary = manager.open_shop(1, wallet)
	_expect(new_shop.session_id > old_shop.session_id and not manager.purchase(old_shop.session_id, 0).ok, "old session stays invalid after reset")
	_expect(manager.shop_rarity_configuration() == Rarities.configuration(0), "new run restores base rarity distribution")


func test_max_levels_are_excluded_from_offers() -> void:
	# This exhaustive nine-shop/500-apple fixture covers the original five
	# products. Every new product's maximum is independently tested through
	# actual purchases; separate inventory cases exercise the full registry.
	var manager = Manager.new(399)
	for id in ["apple_magnet", "burrow", "luck", "shield", "wall_portal"]:
		manager.register_definition(load("res://resources/powerups/%s.tres" % id))
	var wallet = _wallet()
	for round_number in range(1, 10):
		var shop: Dictionary = manager.open_shop(round_number, wallet)
		for offer in shop.offers:
			if offer.has("id"):
				_expect(manager.purchase(shop.session_id, offer.slot).ok, "every nonmax production offer can be bought")
		manager.close_shop(manager.shop_snapshot().session_id)
	var final_shop: Dictionary = manager.open_shop(10, wallet)
	_expect(final_shop.empty and final_shop.owned.size() == 5 and final_shop.offers.size() == 3, "all five maximum-level products leave empty slots")
	for data in final_shop.owned:
		_expect(data.level == data.max_level and data.level == (4 if data.id in ["burrow", "wall_portal"] else 3), "each product reaches its own maximum level")


func test_three_unique_slots_from_thirty_products() -> void:
	for seed_value in range(80):
		var manager = Manager.new(seed_value)
		manager.register_run_power_ups()
		var shop: Dictionary = manager.open_shop(1, _wallet())
		var ids: Array[String] = []
		for offer in shop.offers:
			_expect(offer.has("id") and offer.id not in ids, "three unique offers from thirty eligible definitions")
			ids.append(offer.id)
		_expect(ids.size() == 3 and manager.open_shop(1, manager._wallet) == shop, "fixed three slots without reroll")


func test_invalid_purchase_cannot_change_effects() -> void:
	var manager = _manager()
	var wallet = Wallet.new()
	var shop: Dictionary = manager.open_shop(1, wallet)
	_expect(not manager.purchase(shop.session_id, 0).ok, "no credit means no purchase")
	_expect(manager.golden_apple_chance() == 0.0 and manager.magnet_radius() == 0.0 and wallet.balance == 0, "failed buy cannot activate passive effects")


func test_all_available_tier_subsets() -> void:
	for level in range(4):
		var weights: Dictionary = Rarities.weights_for_luck(level)
		for mask in range(1, 32):
			var available: Array[String] = []
			var weight: int = 0
			for index in range(5):
				if mask & (1 << index):
					available.append(Rarities.ORDER[index])
					weight += int(weights[Rarities.ORDER[index]])
			var total: float = 0
			for id in available: total += 100.0 * float(weights[id]) / weight
			_expect(is_equal_approx(total, 100.0), "each of 31 nonempty availability subsets sums to 100 percent")
			var actual := RandomNumberGenerator.new()
			var reference := RandomNumberGenerator.new()
			actual.seed = 891 + mask
			reference.seed = actual.seed
			for sample in range(100):
				var ticket: int = reference.randi_range(0,9999)
				var expected: String = ""
				for id in Rarities.ORDER:
					ticket -= int(weights[id])
					if ticket < 0:
						expected = id
						break
				if expected not in available:
					ticket = reference.randi_range(0,weight-1)
					for id in available:
						ticket -= int(weights[id])
						if ticket < 0:
							expected = id
							break
				_expect(Rarities.roll(actual,available,level)==expected, "unavailable mass redistributed proportionally at every level")


func test_galactic_reachable_in_each_slot() -> void:
	for level in range(4):
		var found: Array[int] = [-1,-1,-1]
		var reference := RandomNumberGenerator.new()
		for seed_value in range(30000):
			reference.seed = seed_value
			var counts := {"common":3,"rare":4 if level<3 else 3,"epic":3,"legendary":3,"galactic":3}
			for slot in range(3):
				var rarity: String = Rarities.rarity_for_ticket(reference.randi_range(0,9999),level)
				if rarity=="galactic" and found[slot]<0: found[slot]=seed_value
				reference.randi_range(0,int(counts[rarity])-1)
				counts[rarity]-=1
			if -1 not in found: break
		_expect(-1 not in found, "deterministic galactic seeds found for all three slots and every level")
		for slot in range(3):
			if found[slot]<0: continue
			var manager = _manager(["luck"])
			manager._owned[Manager.LUCK] = {"level":level}
			for rarity in Rarities.ORDER:
				for index in range(3):
					var definition = Definition.new()
					definition.id = StringName(rarity+"_reach_"+str(index))
					definition.display_name = rarity
					definition.rarity = rarity
					manager.register_definition(definition)
			manager._random.seed = found[slot]
			var wallet = _wallet()
			var shop: Dictionary = manager.open_shop(1,wallet)
			_expect(shop.offers.size()==3 and shop.offers[slot].rarity=="galactic", "no hidden slot or level cap on galactic offers")
			var id: String = shop.offers[slot].id
			_expect(manager.purchase(shop.session_id,slot).ok, "real galactic purchase succeeds")
			manager.close_shop(manager.shop_snapshot().session_id)
			for offer in manager.open_shop(2,wallet).offers:
				_expect(offer.get("id","")!=id,"maxed galactic definition excluded in subsequent shops")


func test_sandbox_profiles_and_descriptions() -> void:
	var manager = _manager(["luck"])
	manager.set_sandbox_enabled(true)
	for level in range(4):
		manager.sandbox_set_level("luck",level)
		_expect(manager.ability_level("luck")==level,"sandbox selects each actual Luck level including already-empty zero")
		_expect(manager.shop_rarity_configuration()==Rarities.configuration(level),"sandbox ownership uses same central profile")
		_expect(is_equal_approx(manager.golden_apple_chance(),[0.0,0.1,0.1,0.2][level]),"gold chance unchanged")
		if level>0:
			var rows: Array[Dictionary] = manager.sandbox_catalog(1)
			_expect(rows[0].current_description.contains("Jede Stufe"),"every level explains shop improvement")
	_expect(not manager.open_shop(1,_wallet()).active,"existing direct Sandbox catalog does not invent a random shop")
