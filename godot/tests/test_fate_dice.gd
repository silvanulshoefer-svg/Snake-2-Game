extends RefCounted
## Deterministic domain checks; fixture ownership never changes production rules.
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
var passed: int = 0
var failures: Array[String] = []
func check(value: bool, message: String) -> void:
	if value: passed += 1
	else: failures.append("fate_dice: " + message)
func fixture(level: int = 0):
	var m = Manager.new(46)
	m.register_definition(load("res://resources/powerups/fate_dice.tres"))
	if level > 0: m._owned[Manager.FATE_DICE] = {"level": level, "charges": -1, "active": false}
	return m
func wallet(amount: int):
	var w = Wallet.new()
	w.balance = amount
	return w
func session(m) -> int: return int(m.shop_snapshot().session_id)
func run() -> Dictionary:
	var definition = load("res://resources/powerups/fate_dice.tres")
	check(definition.validation_error().is_empty() and definition.rarity == "epic" and definition.max_level == 3 and definition.permanent and not definition.consumable and definition.activation_key == 0, "epic passive resource")
	check(definition.level_prices == [10,14,19] and definition.icon != null, "prices and original icon")
	var m = fixture()
	var w = wallet(200)
	m.open_shop(8,w)
	check(m.shop_snapshot().reroll.visible and m.shop_snapshot().reroll.can_reroll, "standard free reroll visible without ownership")
	check(m.shop_snapshot().offers[0].price == Prices.for_round(10,9), "round-scaled initial price")
	check(m.purchase(session(m),0).ok and m.ability_level(Manager.FATE_DICE) == 1, "purchase level1")
	check(m.shop_snapshot().reroll.can_reroll and m.shop_snapshot().reroll.cost == 0, "immediately unlock free reroll after purchase")
	var before: int = w.balance
	var stale: int = session(m)
	check(m.reroll(stale).success and w.balance == before, "first free")
	check(not m.reroll(stale).success and not m.purchase(stale,0).ok, "stale actions cannot charge or buy replacement")
	check(m.shop_snapshot().offers[0].upgrade_level == 2 and m.shop_snapshot().offers[0].price == Prices.for_round(14,9), "upgrade quote scaled after reroll")
	check(m.purchase(session(m),0).ok and m.ability_level(Manager.FATE_DICE) == 2, "upgrade2")
	check(m.shop_snapshot().reroll.used == 1 and m.shop_snapshot().reroll.cost == 3, "upgrade does not refund free, cost changes immediately")
	before = w.balance
	check(m.reroll(session(m)).success and w.balance == before-3, "paid reroll after upgrade")
	check(m.purchase(session(m),0).ok and m.ability_level(Manager.FATE_DICE) == 3, "upgrade3")
	before = w.balance
	check(not m.reroll(session(m)).success and w.balance == before and not m.shop_snapshot().reroll.can_reroll, "no candidates means no charge")
	m.close_shop(session(m)); m.open_shop(9,w)
	check(m.shop_snapshot().reroll.used == 0, "new visit resets free allowance even with exhausted pool")
	for level in range(1,4):
		m = fixture(level)
		var other = Definition.new(); other.id = &"other"; other.display_name = "Other"; other.max_level = 3
		m.register_definition(other)
		w = wallet(100); w.total_collected = 71
		m.open_shop(1,w)
		m.reroll(session(m))
		for repeat in range(4):
			before = w.balance
			check(m.reroll(session(m)).success and w.balance == before - [5,3,1][level-1], "constant cost at level%d repeat%d" % [level,repeat])
		check(w.total_collected == 71 and m.ability_level(Manager.FATE_DICE) == level, "wallet statistics and ownership preserved")
		w.balance = [4,2,0][level-1]
		var old: Dictionary = m.shop_snapshot()
		var rng: int = m._random.state
		check(not m.reroll(session(m)).success and m._random.state == rng and m.shop_snapshot() == old, "unaffordable is atomic")
		m.close_shop(session(m)); m.open_shop(2,w)
		check(m.shop_snapshot().reroll.cost == 0 and m.reroll(session(m)).success, "free resets each actual visit")
		m.close_shop(session(m))
		check(not m.reroll(session(m)).success, "closed shop rejected")
	# An upgrade before using the first reroll must leave that free use intact.
	m = fixture(1); w = wallet(100); m.open_shop(1,w); m.purchase(session(m),0)
	check(m.ability_level(Manager.FATE_DICE) == 2 and m.shop_snapshot().reroll.cost == 0, "unused free survives upgrade")
	# Exercise all slots through the existing weighted draw, preserving exact RNG.
	for luck in range(4):
		m = fixture(3)
		m.register_definition(load("res://resources/powerups/luck.tres"))
		for rarity in Rarities.ORDER:
			for number in range(3):
				var d = Definition.new(); d.id = StringName(rarity + str(number)); d.display_name = String(d.id); d.rarity = rarity
				m.register_definition(d)
		m._owned[Manager.LUCK] = {"level": luck, "charges": -1}
		m.open_shop(5,wallet(1000))
		for repeat in range(20):
			var reference := RandomNumberGenerator.new(); reference.state = m._random.state
			var candidates: Array[String] = []
			for id in m.registered_ids():
				if m._eligibility(String(id)).is_empty(): candidates.append(String(id))
			var expected: Array[String] = []
			for slot in range(3):
				var tiers: Array[String] = []
				for id in candidates:
					if m._definitions[id].rarity not in tiers: tiers.append(m._definitions[id].rarity)
				var rarity: String = Rarities.roll(reference,tiers,luck)
				var pool: Array[String] = []
				for id in candidates:
					if m._definitions[id].rarity == rarity:
						for ticket in range(Manager.pick_tickets(id)): pool.append(id)
				var id: String = pool[reference.randi_range(0,pool.size()-1)]
				expected.append(id); candidates.erase(id)
			m.reroll(session(m))
			var ids: Array[String] = []
			for offer in m.shop_snapshot().offers: ids.append(offer.id)
			check(ids == expected and m._random.state == reference.state, "all slots use current luck and existing draw")
			check(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2] and Manager.FATE_DICE not in ids, "unique and max excluded")
	# Sandbox has the same reroll state machine, but a separate finite/unlimited wallet.
	for unlimited in [false,true]:
		m = fixture(); m.set_sandbox_enabled(true); m.sandbox_set_level(Manager.FATE_DICE,1)
		m.open_sandbox_shop(4,-1 if unlimited else 5)
		check(m.shop_snapshot().sandbox_shop and m.shop_snapshot().unlimited_balance == unlimited, "explicit sandbox testshop")
		check(m.reroll(session(m)).success and m.reroll(session(m)).success, "sandbox free then paid")
		check(m.shop_snapshot().reroll.used == 2 and m.shop_snapshot().reroll.cost == 5, "sandbox unlimited does not reset free counter")
		check(m.reroll(session(m)).success == unlimited, "finite sandbox enforces insufficient balance")
		m.close_shop(session(m)); m.open_sandbox_shop(4,30)
		check(m.shop_snapshot().reroll.cost == 0, "sandbox visit resets free")
		m.reset_run()
		check(not m.shop_snapshot().reroll.can_reroll and not m.shop_snapshot().active, "reset clears dice session")
	return {"passed": passed, "failures": failures}
