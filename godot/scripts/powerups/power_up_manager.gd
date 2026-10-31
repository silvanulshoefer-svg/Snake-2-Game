class_name SnakePowerUpManager
extends RefCounted
## Run-local shop/inventory service. No Snake, enemy, rendering or storage access.
## Main explicitly registers approved Resources. Standalone managers
## may keep an empty/custom registry. Shop slots never reroll or get replaced.

const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const OFFER_COUNT: int = 3
const SHIELD := "shield"
const PORTAL := "wall_portal"
const LUCK := "luck"
const MAGNET := "apple_magnet"
const BURROW := "burrow"
const SHIELD_RECHARGE_SECONDS: float = 20.0
const SHIELD_GRACE_SECONDS: float = 0.85
const TIME_EPSILON: float = 0.000000001

var _definitions: Dictionary = {}
var _owned: Dictionary = {}
var _offers: Array[Dictionary] = []
var _visited_rounds: Dictionary = {}
var _random := RandomNumberGenerator.new()
var _wallet
var _active: bool = false
var _session_id: int = 0
var _completed_round: int = 0
var _busy: bool = false
var _checking_requirement: bool = false
var _started_round: int = 0
var _ended_round: int = 0
var _shield_grace: float = 0.0


func _init(seed_value: int = -1) -> void:
	if seed_value < 0:
		_random.randomize()
	else:
		_random.seed = seed_value


func register_definition(definition: Resource) -> bool:
	if _busy or _checking_requirement or not definition is Definition:
		return false
	if not definition.validation_error().is_empty() or _definitions.has(String(definition.id)):
		return false
	# Callers cannot edit prices/requirements after registration through aliases.
	_definitions[String(definition.id)] = definition.duplicate(true)
	return true


func registered_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for id in _definitions:
		result.append(String(id))
	result.sort()
	return result


func register_run_power_ups() -> void:
	for path in ["res://resources/powerups/shield.tres", "res://resources/powerups/wall_portal.tres",
		"res://resources/powerups/luck.tres", "res://resources/powerups/apple_magnet.tres",
		"res://resources/powerups/burrow.tres"]:
		register_definition(load(path))


func open_shop(completed_round: int, wallet) -> Dictionary:
	if _busy or _checking_requirement or _active or completed_round < 1 or completed_round > 19:
		return shop_snapshot()
	if _visited_rounds.has(completed_round) or not wallet is Wallet:
		return shop_snapshot()
	_busy = true
	_wallet = wallet
	_completed_round = completed_round
	_session_id += 1
	_active = true
	_visited_rounds[completed_round] = true
	_offers.clear()
	var candidates: Array[String] = []
	for id in registered_ids():
		if _eligibility(String(id)).is_empty():
			candidates.append(String(id))
	var luck_level: int = int(_owned.get(LUCK, {}).get("level", 0))
	for slot in range(OFFER_COUNT):
		var available: Array[String] = []
		for id in candidates:
			var rarity: String = _definitions[id].rarity
			if rarity not in available:
				available.append(rarity)
		var rolled: String = Rarities.roll(_random, available, luck_level)
		if rolled.is_empty():
			_offers.append({"slot": slot})
			continue
		var tier: Array[String] = []
		for id in candidates:
			if _definitions[id].rarity == rolled:
				tier.append(id)
		var selected: String = tier[_random.randi_range(0, tier.size() - 1)]
		var definition = _definitions[selected]
		var upgrade_level: int = mini(int(_owned.get(selected, {}).get("level", 0)) + 1, int(definition.max_level))
		var base_price: int = definition.price_for_level(upgrade_level)
		var upcoming_round: int = completed_round + 1
		# Freeze the quoted upgrade and its charge for the complete shop visit,
		# including the purchased card. Ownership may advance, the quote may not.
		_offers.append({"slot": slot, "id": selected, "purchased": false,
			"base_price": base_price, "price": Prices.for_round(base_price, upcoming_round),
			"upgrade_level": upgrade_level, "upcoming_round": upcoming_round,
			"description": definition.description_for_level(upgrade_level)})
		candidates.erase(selected)
	_busy = false
	return shop_snapshot()


func close_shop(session_id: int) -> bool:
	if _busy or _checking_requirement or not _active or session_id != _session_id:
		return false
	_active = false
	# Keep the run wallet binding for later lifecycle hooks and snapshots. The
	# closed session already rejects purchases; reset_run releases the binding.
	return true


func purchase(session_id: int, slot: int) -> Dictionary:
	if _busy or _checking_requirement:
		return _purchase_result(false, "busy")
	if not _active or session_id != _session_id:
		return _purchase_result(false, "stale_session")
	if slot < 0 or slot >= _offers.size() or not _offers[slot].has("id"):
		return _purchase_result(false, "empty_slot")
	if bool(_offers[slot].get("purchased", false)):
		return _purchase_result(false, "purchased")
	_busy = true
	var id: String = _offers[slot].id
	var reason: String = _eligibility(id)
	if not reason.is_empty():
		_busy = false
		return _purchase_result(false, reason)
	var definition = _definitions[id]
	var next_level: int = mini(int(_owned.get(id, {}).get("level", 0)) + 1, int(definition.max_level))
	if next_level != int(_offers[slot].upgrade_level):
		_busy = false
		return _purchase_result(false, "stale_upgrade")
	if not _wallet.try_spend(int(_offers[slot].price)):
		_busy = false
		return _purchase_result(false, "insufficient_balance")
	var state: Dictionary = _owned.get(id, {"level": 0, "charges": -1, "active": false})
	state.level = mini(int(state.level) + 1, int(definition.max_level))
	state.charges = definition.charges_after_purchase(int(state.level), int(state.charges))
	if id == SHIELD:
		state.recharge_remaining = 0.0
	_owned[id] = state
	_offers[slot].purchased = true
	_busy = false
	return _purchase_result(true, "purchased")


func shop_snapshot() -> Dictionary:
	var offers: Array[Dictionary] = []
	var count: int = 0
	for slot in range(OFFER_COUNT):
		if slot >= _offers.size() or not _offers[slot].has("id"):
			offers.append({"slot": slot})
			continue
		var offer: Dictionary = _offers[slot]
		var id: String = offer.id
		var data: Dictionary = _definition_snapshot(id)
		for field in ["base_price", "price", "upgrade_level", "upcoming_round", "description"]:
			data[field] = offer[field]
		var reason: String = "purchased" if bool(offer.purchased) else _eligibility(id)
		if reason.is_empty() and (_wallet == null or _wallet.balance < int(data.price)):
			reason = "insufficient_balance"
		if not _active:
			reason = "closed"
		data.merge({"slot": slot, "purchased": bool(offer.purchased),
			"can_buy": reason.is_empty(), "reason": reason})
		offers.append(data)
		count += 1
	return {"active": _active, "session_id": _session_id, "completed_round": _completed_round,
		"upcoming_round": _completed_round + 1,
		"balance": int(_wallet.balance) if _wallet != null else 0, "offers": offers,
		"owned": owned_snapshot(), "empty": count == 0,
		"message": "Noch keine Power-ups verfügbar" if count == 0 else ""}


func owned_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Array = _owned.keys()
	ids.sort()
	for id in ids:
		result.append(_definition_snapshot(String(id)))
	return result


func consume_charge(id: String, amount: int = 1, context: Dictionary = {}) -> bool:
	if _busy or _checking_requirement or amount <= 0 or not _owned.has(id):
		return false
	var definition = _definitions[id]
	var state: Dictionary = _owned[id]
	if not definition.consumable or int(state.charges) < amount:
		return false
	_busy = true
	state.charges -= amount
	if id == SHIELD and int(state.level) == 3 and int(state.charges) == 0:
		state.recharge_remaining = SHIELD_RECHARGE_SECONDS
	definition.charge_consumed(_hook_context(id, _started_round, context))
	_busy = false
	return true


func on_round_started(round_number: int, context: Dictionary = {}) -> void:
	if _busy or _checking_requirement or _active or round_number < 1 or round_number <= _started_round:
		return
	_busy = true
	_started_round = round_number
	_shield_grace = 0.0
	for id in _owned:
		_owned[id].active = true
		_definitions[id].round_started(_hook_context(String(id), round_number, context))
	_busy = false


func on_round_ended(round_number: int, context: Dictionary = {}) -> void:
	if _busy or _checking_requirement or round_number != _started_round or round_number <= _ended_round:
		return
	_busy = true
	_ended_round = round_number
	for id in _owned:
		_definitions[id].round_ended(_hook_context(String(id), round_number, context))
		_owned[id].active = false
	# Temporary durations and removal are future definition decisions. Merely
	# marking an item temporary does not invent an automatic one-round lifetime.
	_busy = false


func reset_run() -> void:
	if _busy or _checking_requirement:
		return
	_owned.clear()
	_offers.clear()
	_visited_rounds.clear()
	_wallet = null
	_active = false
	_completed_round = 0
	_started_round = 0
	_ended_round = 0
	_shield_grace = 0.0
	# Keep the session sequence monotonic across runs to reject old UI actions.


func _eligibility(id: String) -> String:
	if not _definitions.has(id):
		return "unknown_definition"
	var definition = _definitions[id]
	var state: Dictionary = _owned.get(id, {})
	if int(state.get("level", 0)) >= int(definition.max_level) and not definition.allow_at_max_level:
		return "maximum_level"
	for required_id in definition.prerequisites:
		if int(_owned.get(String(required_id), {}).get("level", 0)) < int(definition.prerequisites[required_id]):
			return "prerequisites"
	if _checking_requirement:
		return "busy"
	_checking_requirement = true
	var allowed: bool = definition.purchase_requirement(_hook_context(id, _completed_round, {}))
	_checking_requirement = false
	return "" if allowed else "requirements"


func _definition_snapshot(id: String) -> Dictionary:
	var definition = _definitions[id]
	var state: Dictionary = _owned.get(id, {})
	var next_level: int = mini(int(state.get("level", 0)) + 1, int(definition.max_level))
	return {"id": id, "name": definition.display_name, "description": definition.description_for_level(next_level),
		"icon": definition.icon, "rarity": definition.rarity, "price": definition.price_for_level(next_level),
		"level": int(state.get("level", 0)), "max_level": definition.max_level,
		"charges": int(state.get("charges", -1)), "permanent": definition.permanent,
		"consumable": definition.consumable, "active": bool(state.get("active", false))}


func _hook_context(id: String, round_number: int, context: Dictionary) -> Dictionary:
	var result: Dictionary = context.duplicate()
	result.merge({"id": id, "round_number": round_number, "state": _owned.get(id, {}).duplicate(true),
		"owned": owned_snapshot(), "balance": int(_wallet.balance) if _wallet != null else 0}, true)
	return result


func _purchase_result(ok: bool, reason: String) -> Dictionary:
	return {"ok": ok, "reason": reason, "session": shop_snapshot()}


func can_absorb(kind: String) -> bool:
	var state: Dictionary = _owned.get(SHIELD, {})
	var level: int = int(state.get("level", 0))
	if kind not in ["enemy", "self"] or level < (2 if kind == "self" else 1):
		return false
	return _shield_grace > TIME_EPSILON or int(state.get("charges", 0)) > 0


func absorb_collision(kind: String) -> Dictionary:
	if _busy or _checking_requirement or not can_absorb(kind):
		return {"blocked": false, "consumed": false}
	if _shield_grace > TIME_EPSILON:
		return {"blocked": true, "consumed": false}
	if not consume_charge(SHIELD):
		return {"blocked": false, "consumed": false}
	_shield_grace = SHIELD_GRACE_SECONDS
	if int(_owned[SHIELD].level) == 3:
		_owned[SHIELD].recharge_remaining = SHIELD_RECHARGE_SECONDS
	return {"blocked": true, "consumed": true}


func portal_available() -> bool:
	var state: Dictionary = _owned.get(PORTAL, {})
	return int(state.get("level", 0)) >= 3 or int(state.get("charges", 0)) > 0


func use_portal() -> bool:
	if _busy or _checking_requirement or not portal_available(): return false
	return true if int(_owned[PORTAL].level) == 3 else consume_charge(PORTAL)


func advance_gameplay(seconds: float) -> bool:
	# Controller calls this only for active gameplay, never menus/intros/shops.
	if _busy or _checking_requirement or not is_finite(seconds) or seconds <= 0.0 or _active: return false
	_shield_grace = maxf(0.0, _shield_grace - seconds)
	var state: Dictionary = _owned.get(SHIELD, {})
	if int(state.get("level", 0)) != 3 or int(state.get("charges", 0)) > 0:
		return false
	var left: float = float(state.get("recharge_remaining", 0.0))
	if left <= 0.0: return false
	left = maxf(0.0, left - seconds)
	state.recharge_remaining = left
	if left <= TIME_EPSILON:
		state.recharge_remaining = 0.0
		state.charges = 1
		return true
	return false


func next_effect_boundary() -> float:
	var result: float = INF
	if _shield_grace > TIME_EPSILON: result = _shield_grace
	var left: float = float(_owned.get(SHIELD, {}).get("recharge_remaining", 0.0))
	if left > TIME_EPSILON: result = minf(result, left)
	return result


func golden_apple_chance() -> float:
	var luck_level: int = int(_owned.get(LUCK, {}).get("level", 0))
	var chance: float = 0.20 if luck_level >= 3 else (0.10 if luck_level >= 1 else 0.0)
	if int(_owned.get(MAGNET, {}).get("level", 0)) >= 3:
		chance += 0.02
	return chance


func magnet_radius() -> float:
	return float(clampi(int(_owned.get(MAGNET, {}).get("level", 0)), 0, 3))


func burrow_level() -> int:
	return clampi(int(_owned.get(BURROW, {}).get("level", 0)), 0, 4)


func shop_rarity_configuration() -> Array[Dictionary]:
	return Rarities.configuration(int(_owned.get(LUCK, {}).get("level", 0)))


func ability_snapshot() -> Dictionary:
	var shield: Dictionary = _owned.get(SHIELD, {})
	var portal: Dictionary = _owned.get(PORTAL, {})
	return {"shield_level": int(shield.get("level", 0)),
		"shield_charges": maxi(0, int(shield.get("charges", 0))),
		"shield_recharge": float(shield.get("recharge_remaining", 0.0)),
		"shield_recharge_duration": SHIELD_RECHARGE_SECONDS, "shield_grace": _shield_grace,
		"portal_level": int(portal.get("level", 0)),
		"portal_charges": maxi(0, int(portal.get("charges", 0))),
		"portal_unlimited": int(portal.get("level", 0)) >= 3,
		"luck_level": int(_owned.get(LUCK, {}).get("level", 0)),
		"burrow_level": burrow_level(),
		"magnet_level": int(_owned.get(MAGNET, {}).get("level", 0)),
		"magnet_radius": magnet_radius(), "golden_apple_chance": golden_apple_chance()}
