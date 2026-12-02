class_name SnakePowerUpManager
extends RefCounted
## Run-local shop/inventory service. No Snake, enemy, rendering or storage access.
## Main explicitly registers approved Resources. Standalone managers
## may keep an empty/custom registry. Every visit includes one free reroll; Fate Dice unlocks paid rerolls.

const Checkpoint = preload("res://scripts/data/run_checkpoint_store.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
const Characters = preload("res://scripts/roguelike/character_catalog.gd")
const Pack = preload("res://scripts/roguelike/ability_pack_state.gd")
const DISCOUNTS := [0, 10, 20, 25]
var character: Dictionary = Characters.DEFINITIONS[Characters.DEFAULT]
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Abilities = preload("res://scripts/powerups/active_ability_catalog.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const OFFER_COUNT: int = 3
const SHIELD := "shield"
const PORTAL := "wall_portal"
const LUCK := "luck"
const FATE_DICE := "fate_dice"
const REROLL_COSTS := [5, 3, 1]
const MAGNET := "apple_magnet"
const BURROW := "burrow"
const MORE_IDS := ["sprint", "static_field", "apple_breeder", "fire_tail", "snake_king", "time_thief", "black_hole"]
const NEW_PASSIVES := ["apple_drive", "goldsucher", "schrumpfkur", "sparfuchs", "fruehwarnsystem", "kompakter_koerper", "snake_bounty", "zinseszins", "verlaengerung", "apfelcombo", "wachstumsschub", "segment_magnet"]
# Integer pick factor within one rarity: growing 1, neutral 2 (default), shrinking 3.
const SIZE_FACTORS := {"wachstumsschub": 1, "apple_duplicator": 1, "verlaengerung": 1,
	"kompakter_koerper": 3, "schrumpfkur": 3, "apple_drive": 3}
const NEUTRAL_SIZE_FACTOR: int = 2
const SEGMENT_MAGNET := "segment_magnet"
const PASSIVE_MORE := ["static_field", "apple_breeder", "fire_tail", "snake_king", "time_thief", "black_hole"]
const COSMIC := "cosmic_suction"
const COSMIC_MAX_LENGTH: int = 20 # Includes the head; only suction growth is capped.
const UNSTOPPABLE := "unstoppable"
const GALACTIC_IDS: Array[String] = [COSMIC, UNSTOPPABLE]
const FROST := Abilities.FROST
const SLOW := Abilities.SLOW
const SHOCK := Abilities.SHOCK
const REWIND := Abilities.REWIND
const PHOENIX := Abilities.PHOENIX
const PREDATOR := Abilities.PREDATOR
const DOUBLE := Abilities.DOUBLE
const SHIELD_RECHARGE_SECONDS: float = 20.0
const SHIELD_GRACE_SECONDS: float = 0.85
const TIME_EPSILON: float = 0.000000001

var _definitions: Dictionary = {}
var auto_rewind_used: bool = false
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
var event_voucher := false
var event_phoenix_grace := 0.0
var _shield_grace: float = 0.0
var _sandbox_enabled: bool = false
var _sandbox_shop: bool = false
var _sandbox_unlimited: bool = false
var _thrift_used := false
var _rerolls_used: int = 0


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
	var registered: Definition = definition.duplicate(true) as Definition
	var icon_path := Comic.ROOT + "icons/powerups/" + String(definition.id) + ".png"
	if ResourceLoader.exists(icon_path):
		registered.icon = Comic.powerup_icon(String(definition.id))
	_definitions[String(definition.id)] = registered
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
		"res://resources/powerups/goldsucher.tres",
		"res://resources/powerups/schrumpfkur.tres",
		"res://resources/powerups/sparfuchs.tres",
		"res://resources/powerups/fruehwarnsystem.tres",
		"res://resources/powerups/kompakter_koerper.tres",
		"res://resources/powerups/wachstumsschub.tres",
		"res://resources/powerups/segment_magnet.tres",
		"res://resources/powerups/zinseszins.tres",
		"res://resources/powerups/verlaengerung.tres",
		"res://resources/powerups/apfelcombo.tres",
		"res://resources/powerups/snake_bounty.tres",
		"res://resources/powerups/apple_drive.tres", "res://resources/powerups/burrow.tres", "res://resources/powerups/frost_wave.tres",
		"res://resources/powerups/time_slow.tres", "res://resources/powerups/shock_wave.tres",
		"res://resources/powerups/rewind.tres", "res://resources/powerups/phoenix.tres",
		"res://resources/powerups/predator.tres", "res://resources/powerups/doppelganger.tres",
		"res://resources/powerups/cosmic_suction.tres", "res://resources/powerups/unstoppable.tres", "res://resources/powerups/sprint.tres", "res://resources/powerups/static_field.tres", "res://resources/powerups/apple_breeder.tres", "res://resources/powerups/fire_tail.tres", "res://resources/powerups/snake_king.tres", "res://resources/powerups/time_thief.tres", "res://resources/powerups/black_hole.tres", "res://resources/powerups/fate_dice.tres"]:
		register_definition(load(path))
	for id in Pack.IDS:
		register_definition(load("res://resources/powerups/%s.tres" % id))


func open_shop(completed_round: int, wallet) -> Dictionary:
	if _sandbox_enabled or _busy or _checking_requirement or _active or completed_round < 1 or completed_round > 19:
		return shop_snapshot()
	if _visited_rounds.has(completed_round) or not wallet is Wallet:
		return shop_snapshot()
	_busy = true
	_wallet = wallet
	_completed_round = completed_round
	_session_id += 1
	_active = true
	_visited_rounds[completed_round] = true
	_rerolls_used = 0
	_thrift_used = false
	_generate_offers()
	_busy = false
	return shop_snapshot()


func _generate_offers() -> void:
	_offers.clear()
	var candidates: Array[String] = []
	for id in registered_ids():
		if _eligibility(String(id)).is_empty():
			candidates.append(String(id))
	for slot in range(OFFER_COUNT):
		var selected := _weighted_candidate(candidates, _random)
		if selected.is_empty():
			_offers.append({"slot": slot})
			continue
		var definition = _definitions[selected]
		var upgrade_level := mini(ability_level(selected) + 1, _level_limit(definition, character))
		var upcoming_round := _completed_round + 1
		var base_price := _base_price(definition, upgrade_level, upcoming_round)
		var free := event_voucher and not _sandbox_shop and slot == 0
		_offers.append({"slot": slot, "id": selected, "purchased": false,
			"base_price": base_price,
			"upgrade_level": upgrade_level, "upcoming_round": upcoming_round,
			"description": definition.description_for_level(upgrade_level)})
		if free: _offers[-1]["event_free"] = true
		_refresh_quote(_offers[-1])
		candidates.erase(selected)


func _refresh_quote(quote: Dictionary) -> void:
	var percent: int = DISCOUNTS[ability_level("discount_hunter")]
	quote.discount = percent
	quote.owned_at_quote = _owned.size()
	var price := _offer_price(_definitions[quote.id], quote.upgrade_level, quote.base_price, quote.upcoming_round, character, percent, quote.owned_at_quote)
	var saving := 0
	if not _thrift_used and not quote.get("event_free", false):
		saving = mini(price, 2 * ability_level("sparfuchs"))
	quote.thrift = saving
	quote.price = 0 if quote.get("event_free", false) else price - saving


func _weighted_candidate(candidates: Array[String], random: RandomNumberGenerator) -> String:
	var available: Array[String] = []
	for id in candidates:
		var rarity: String = _definitions[id].rarity
		if rarity not in available: available.append(rarity)
	var rolled := Rarities.roll(random, available, ability_level(LUCK))
	if rolled.is_empty(): return ""
	var tier: Array[String] = []
	var weights: Dictionary = character.get("weights", {})
	for id in candidates:
		if _definitions[id].rarity == rolled:
			for weight in range(pick_tickets(id, weights)): tier.append(id)
	return tier[random.randi_range(0, tier.size() - 1)]


## Central pick weight used by shop offers, rerolls and event rewards alike.
static func pick_tickets(id: String, character_weights: Dictionary = {}) -> int:
	return int(character_weights.get(id, 1)) * int(SIZE_FACTORS.get(id, NEUTRAL_SIZE_FACTOR))


func event_candidates(owned_only: bool = false) -> Array[String]:
	var candidates: Array[String] = []
	for id in registered_ids():
		var level := ability_level(id)
		if level < _level_limit(_definitions[id], character) and (not owned_only or level > 0) and _eligibility(id).is_empty():
			candidates.append(id)
	return candidates


func grant_event_upgrade(random: RandomNumberGenerator, owned_only: bool, round_number: int = 0) -> String:
	if _busy or _active or _checking_requirement: return ""
	var candidates := event_candidates(owned_only)
	if candidates.is_empty(): return ""
	var id := _weighted_candidate(candidates, random)
	if id.is_empty(): return ""
	_apply_upgrade(id, round_number if round_number > 0 else _completed_round + 1)
	return "%s · Stufe %d" % [_definitions[id].display_name, ability_level(id)]


func _apply_upgrade(id: String, round_number: int) -> void:
	var definition = _definitions[id]
	var state: Dictionary = _owned.get(id, {"level": 0, "charges": -1, "active": false})
	state.level = mini(int(state.level) + 1, _level_limit(definition, character))
	state.charges = _character_charges(definition, int(state.level), int(state.charges), character)
	if id == PREDATOR:
		var base := _base_price(definition, int(state.level), round_number)
		state.predator_price = _offer_price(definition, int(state.level), base, round_number, character)
		state.charges = 1
		state.spent = 0
	elif definition.charge_scope == "run":
		state.charges = maxi(0, int(state.charges) - int(state.get("spent", 0)))
	if id == SHIELD: state.recharge_remaining = 0.0
	_owned[id] = state


func open_sandbox_shop(completed_round: int, balance: int = -1) -> Dictionary:
	if not _sandbox_enabled or _busy or _checking_requirement or _active or completed_round < 1 or completed_round > 19:
		return shop_snapshot()
	_busy = true
	_wallet = Wallet.new()
	_wallet.balance = maxi(0, balance)
	_sandbox_shop = true
	_sandbox_unlimited = balance < 0
	_completed_round = completed_round
	_session_id += 1
	_active = true
	_rerolls_used = 0
	_thrift_used = false
	_generate_offers()
	_busy = false
	return shop_snapshot()


func _shop_balance() -> int:
	return 1000000000 if _sandbox_unlimited else (int(_wallet.balance) if _wallet != null else 0)


func _spend_shop(amount: int) -> bool:
	return _sandbox_unlimited or (_wallet != null and _wallet.try_spend(amount))


func reroll_state() -> Dictionary:
	var level: int = ability_level(FATE_DICE)
	var cost: int = 0 if _rerolls_used == 0 else REROLL_COSTS[clampi(level, 1, 3) - 1]
	cost += int(character.get("reroll_extra", 0))
	var available: bool = false
	if _active and not _busy and not _checking_requirement:
		for id in registered_ids():
			if _eligibility(String(id)).is_empty():
				available = true
				break
	return {"visible": true, "cost": cost, "used": _rerolls_used, "paid_unlocked": level > 0,
		"first_cost": int(character.get("reroll_extra", 0)),
		"can_reroll": _active and (_rerolls_used == 0 or level > 0) and available and _shop_balance() >= cost and not _busy and not _checking_requirement}


func reroll(session_id: int) -> Dictionary:
	if _busy or _checking_requirement or not _active or session_id != _session_id:
		return {"success": false, "reason": "stale_session"}
	var state: Dictionary = reroll_state()
	if not state.can_reroll:
		return {"success": false, "reason": "reroll_unavailable"}
	_busy = true
	if not _spend_shop(int(state.cost)):
		_busy = false
		return {"success": false, "reason": "insufficient_balance"}
	_rerolls_used += 1
	# Invalidate delayed purchase/double-click actions for the previous set.
	_session_id += 1
	_generate_offers()
	_busy = false
	return {"success": true, "cost": state.cost}



func close_shop(session_id: int) -> bool:
	if _busy or _checking_requirement or not _active or session_id != _session_id:
		return false
	_active = false
	# Keep the run wallet binding for later lifecycle hooks and snapshots. The
	# closed session already rejects purchases; reset_run releases the binding.
	return true


func purchase(session_id: int, slot: int) -> Dictionary:
	if _sandbox_enabled and not _sandbox_shop:
		return _purchase_result(false, "sandbox_session")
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
	var next_level: int = mini(int(_owned.get(id, {}).get("level", 0)) + 1, _level_limit(definition, character))
	if next_level != int(_offers[slot].upgrade_level):
		_busy = false
		return _purchase_result(false, "stale_upgrade")
	if not _spend_shop(int(_offers[slot].price)):
		_busy = false
		return _purchase_result(false, "insufficient_balance")
	_apply_upgrade(id, int(_offers[slot].upcoming_round))
	if _offers[slot].get("event_free", false): event_voucher = false
	_offers[slot].purchased = true
	if int(_offers[slot].get("thrift", 0)) > 0: _thrift_used = true
	for quote in _offers:
		if quote.has("id") and not quote.purchased: _refresh_quote(quote)
	var all_bought: bool = true
	for offer in _offers:
		if offer.has("id") and not bool(offer.get("purchased", false)): all_bought = false
	if all_bought:
		# One generation only: an exhausted pool yields empty slots, not a loop.
		_session_id += 1
		_generate_offers()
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
		if reason.is_empty() and (_wallet == null or _shop_balance() < int(data.price)):
			reason = "insufficient_balance"
		if not _active:
			reason = "closed"
		data.merge({"slot": slot, "purchased": bool(offer.purchased),
			"can_buy": reason.is_empty(), "reason": reason, "event_free": offer.get("event_free", false)})
		offers.append(data)
		count += 1
	return {"active": _active, "session_id": _session_id, "completed_round": _completed_round,
		"upcoming_round": _completed_round + 1,
		"balance": _shop_balance(), "offers": offers,
		"unlimited_balance": _sandbox_unlimited, "sandbox_shop": _sandbox_shop, "reroll": reroll_state(),
		"owned": owned_snapshot(), "empty": count == 0,
		"message": _empty_shop_message() if count == 0 else ""}


func _empty_shop_message() -> String:
	if _definitions.is_empty(): return "Noch keine Power-ups verfügbar"
	for id in _definitions:
		if ability_level(id) < _level_limit(_definitions[id], character): return "Keine kaufbaren Power-ups verfügbar"
	return "Alle Power-ups vollständig aufgewertet!"


func checkpoint_state() -> Dictionary:
	if not _active or _sandbox_enabled or _busy or _checking_requirement: return {}
	return {"shop_version": 3, "owned": _owned.duplicate(true), "offers": _offers.duplicate(true),
		"completed_round": _completed_round, "rerolls_used": _rerolls_used, "thrift_used": _thrift_used,
		"random_state": str(_random.state), "auto_rewind_used": auto_rewind_used, "event_voucher": event_voucher}


func restore_checkpoint(data: Dictionary, wallet, character_id: String = Characters.DEFAULT) -> bool:
	if _busy or _checking_requirement or _sandbox_enabled or not wallet is Wallet: return false
	var modifiers: Dictionary = Characters.get_character(character_id)
	data = _migrate_shop_checkpoint(data, modifiers)
	if data.is_empty(): return false
	if not Checkpoint.integer(data.get("completed_round"),1,19) or not Checkpoint.integer(data.get("rerolls_used"),0,1000000000) or not Checkpoint.rng_text(data.get("random_state")): return false
	if not data.get("owned") is Dictionary or not data.get("offers") is Array or data.offers.size() != OFFER_COUNT: return false
	if not data.get("event_voucher", false) is bool or not data.get("auto_rewind_used", false) is bool: return false
	if not data.get("thrift_used", false) is bool: return false
	var thrift_used: bool = data.get("thrift_used", false)
	var owned: Dictionary = {}
	for id in data.owned:
		if not _definitions.has(id) or not data.owned[id] is Dictionary: return false
		var source: Dictionary = data.owned[id]
		var definition = _definitions[id]
		if not Checkpoint.integer(source.get("level"),1,_level_limit(definition, modifiers)) or not Checkpoint.integer(source.get("charges"),-1,1000000): return false
		var state: Dictionary = {"level": int(source.level), "charges": int(source.charges), "active": false}
		for key in ["spent", "effect_remaining", "cooldown_remaining", "recharge_remaining"]:
			var value: Variant = source.get(key,0)
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0 or float(value) > 1000000: return false
			state[key] = int(value) if key == "spent" else float(value)
		if int(source.get("spent",0)) != float(source.get("spent",0)): return false
		var maximum: int = _sandbox_max_charges(definition,int(state.level))
		if id == PORTAL and maximum >= 0: maximum += int(modifiers.get("portal_extra", 0))
		if state.charges > maximum or state.charges < (-1 if maximum == -1 else 0): return false
		if id == PREDATOR:
			var fallback := _character_price(definition, definition.price_for_level(int(state.level)), int(data.completed_round) + 1, modifiers)
			var last_price: Variant = source.get("predator_price", fallback)
			if not Checkpoint.integer(last_price, 1, 9007199254740991): return false
			state.predator_price = int(last_price)
			if not source.has("predator_price"): state.spent = 1 - int(state.charges)
		if definition.charge_scope == "run" and (state.spent > maximum or state.charges != maximum-state.spent): return false
		# A shop is a round boundary: active effects cannot be resumed mid-cast.
		if state.effect_remaining != 0: return false
		owned[id] = state
	var offers: Array[Dictionary] = []
	var ids: Dictionary = {}
	for slot in range(OFFER_COUNT):
		var offer: Variant = data.offers[slot]
		if not offer is Dictionary or not Checkpoint.integer(offer.get("slot"),slot,slot): return false
		if not offer.has("id"):
			offers.append({"slot": slot}); continue
		var id: Variant = offer.id
		if not id is String or not _definitions.has(id) or ids.has(id) or not offer.get("purchased") is bool: return false
		if id in modifiers.get("blocked", []): return false
		ids[id] = true
		var definition = _definitions[id]
		if not Checkpoint.integer(offer.get("upgrade_level"),1,_level_limit(definition, modifiers)): return false
		var target: int = int(offer.upgrade_level)
		var expected_level: int = int(owned.get(id,{}).get("level",0)) + (0 if offer.purchased else 1)
		if target != expected_level: return false
		var base: int = definition.price_for_level(target)
		if id == PREDATOR and target > 3:
			var last_price: int = owned[id].predator_price
			base = last_price if offer.purchased else last_price + 30 + int(data.completed_round)
		var discount: Variant = offer.get("discount", 0)
		var owned_discount: int = DISCOUNTS[int(owned.get("discount_hunter", {}).get("level", 0))]
		if not Checkpoint.integer(discount, 0, owned_discount) or int(discount) not in DISCOUNTS: return false
		if not offer.purchased and int(discount) != owned_discount: return false
		var free: Variant = offer.get("event_free", false)
		if not free is bool or (free and (slot != 0 or (not offer.purchased and not data.get("event_voucher", false)))): return false
		var owned_at_quote: Variant = offer.get("owned_at_quote", -1)
		if not Checkpoint.integer(owned_at_quote, -1, owned.size()): return false
		if int(data.shop_version) == 3 and not offer.purchased and int(owned_at_quote) != owned.size(): return false
		var quote: int = 0 if free else _offer_price(definition, target, base, int(data.completed_round) + 1, modifiers, int(discount), int(owned_at_quote))
		var thrift_limit: int = 2 * int(owned.get("sparfuchs", {}).get("level", 0))
		var saving: Variant = offer.get("thrift", 0)
		if not Checkpoint.integer(saving, 0, mini(quote, thrift_limit)): return false
		if offer.purchased and int(saving) > 0 and not thrift_used: return false
		if not offer.purchased and int(saving) != (0 if thrift_used else mini(quote, thrift_limit)): return false
		quote -= int(saving)
		if not Checkpoint.integer(offer.get("base_price"), base, base) or not Checkpoint.integer(offer.get("price"), quote, quote): return false
		if not Checkpoint.integer(offer.get("upcoming_round"),int(data.completed_round)+1,int(data.completed_round)+1): return false
		var restored: Dictionary = offer.duplicate(true)
		restored.description = definition.description_for_level(target)
		for key in ["slot","base_price","price","upgrade_level","upcoming_round"]: restored[key] = int(restored[key])
		offers.append(restored)
	# Commit only after the entire candidate has validated.
	reset_run()
	character = modifiers
	auto_rewind_used = bool(data.get("auto_rewind_used", false))
	event_voucher = data.get("event_voucher", false)
	_owned = owned; _offers = offers
	_wallet = wallet
	_completed_round = int(data.completed_round)
	_started_round = _completed_round; _ended_round = _completed_round
	for number in range(1,_completed_round+1): _visited_rounds[number] = true
	_rerolls_used = int(data.rerolls_used)
	_thrift_used = thrift_used
	for offer in _offers:
		if offer.has("id") and not offer.purchased: _refresh_quote(offer)
	_random.state = data.random_state.to_int()
	_session_id += 1; _active = true
	return true


func _migrate_shop_checkpoint(source: Dictionary, modifiers: Dictionary) -> Dictionary:
	if source.get("owned") is Dictionary and source.get("offers") is Array:
		source = source.duplicate(true)
		var retired: bool = source.owned.erase("schutzinstinkt")
		source.owned.erase("energieschub")
		for slot in range(source.offers.size()):
			var offer: Variant = source.offers[slot]
			if not offer is Dictionary or not offer.has("id"): continue
			if not offer.id is String: return {}
			if offer.id in ["energieschub", "schutzinstinkt"]:
				source.offers[slot] = {"slot": slot}
				continue
			if not retired and offer.id != "chain_lightning": continue
			if not Checkpoint.integer(offer.get("upgrade_level"), 1, 1000000): return {}
			var level: int = int(offer.upgrade_level)
			var old_chain: bool = offer.id == "chain_lightning" and level in [1, 2, 3] and offer.get("base_price") == [8, 12, 16][level - 1]
			if not old_chain and not retired: continue
			if not _definitions.has(offer.id) or not offer.has("base_price"): return {}
			if old_chain: offer.base_price = _definitions[offer.id].price_for_level(level)
			var count: int = int(offer.get("owned_at_quote", -1))
			if retired and count >= 0:
				count = mini(count, source.owned.size()) if offer.get("purchased", false) else source.owned.size()
				offer.owned_at_quote = count
			if not source.has("shop_version"):
				offer.price = ceili(float(offer.base_price) * (1.0 + 0.04 * int(source.completed_round)))
				continue
			var quote := 0 if offer.get("event_free", false) else _offer_price(_definitions[offer.id], level, int(offer.base_price), int(source.completed_round) + 1, modifiers, int(offer.get("discount", 0)), count)
			var thrift := mini(quote, int(offer.get("thrift", 0)))
			if not offer.get("purchased", false) and not source.get("thrift_used", false):
				thrift = mini(quote, 2 * int(source.owned.get("sparfuchs", {}).get("level", 0)))
			offer.thrift = thrift
			offer.price = quote - thrift
	var version: Variant = source.get("shop_version", 1)
	if version == 2 or version == 3: return source
	if source.has("shop_version"): return {}
	if not source.get("owned") is Dictionary or not source.get("offers") is Array or not Checkpoint.integer(source.get("completed_round"), 1, 19): return {}
	var migrated: Dictionary = source.duplicate(true)
	var portal: Dictionary = migrated.owned.get(PORTAL, {})
	if not portal.is_empty():
		if not Checkpoint.integer(portal.get("level"), 1, 3): return {}
		if int(portal.level) == 3:
			if portal.get("charges") != -1: return {}
			portal.level = 4
	for offer in migrated.offers:
		if not offer is Dictionary: return {}
		if not offer.has("id"): continue
		if not _definitions.has(offer.id) or not Checkpoint.integer(offer.get("upgrade_level"), 1, 3 if offer.id == PORTAL else _level_limit(_definitions[offer.id], Characters.get_character(Characters.DEFAULT))): return {}
		var target: int = int(offer.upgrade_level)
		var base: int = [5, 6, 11][target-1] if offer.id == PORTAL else _definitions[offer.id].price_for_level(target)
		@warning_ignore("integer_division")
		var old_price: int = (base * (100 + 4 * int(migrated.completed_round)) + 99) / 100
		if offer.get("base_price") != base or offer.get("price") != old_price: return {}
		# An unbought old unlimited offer becomes the new third upgrade. Already
		# purchased unlimited ownership remains level four without charging again.
		if offer.id == PORTAL and target == 3 and offer.get("purchased", false): target = 4
		base = _definitions[offer.id].price_for_level(target)
		offer.upgrade_level = target
		offer.base_price = base
		offer.price = Prices.for_round(base, int(migrated.completed_round)+1)
	migrated.shop_version = 2
	return migrated


func owned_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Array = _owned.keys()
	ids.sort()
	for id in ids:
		var item := _definition_snapshot(String(id))
		var descriptions := PackedStringArray()
		for level in range(1, mini(int(item.max_level), int(_definitions[id].max_level) + 1) + 1):
			descriptions.append(_definitions[id].description_for_level(level))
		item["level_details"] = descriptions
		result.append(item)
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
	if definition.charge_scope == "run":
		state.spent = int(state.get("spent", 0)) + amount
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
	auto_rewind_used = false
	_shield_grace = 0.0
	for id in _owned:
		_owned[id].active = true
		if _definitions[id].charge_scope == "round":
			_owned[id].charges = _definitions[id].charges_after_purchase(int(_owned[id].level), 0)
		_definitions[id].round_started(_hook_context(String(id), round_number, context))
	_busy = false


func on_round_ended(round_number: int, context: Dictionary = {}) -> void:
	if _busy or _checking_requirement or round_number != _started_round or round_number <= _ended_round:
		return
	_busy = true
	_ended_round = round_number
	for id in _owned:
		_end_ability_effect(String(id))
		_definitions[id].round_ended(_hook_context(String(id), round_number, context))
		_owned[id].active = false
	# Temporary durations and removal are future definition decisions. Merely
	# marking an item temporary does not invent an automatic one-round lifetime.
	_busy = false


func reset_run() -> void:
	if _busy or _checking_requirement:
		return
	auto_rewind_used = false
	event_voucher = false
	event_phoenix_grace = 0.0
	character = Characters.DEFINITIONS[Characters.DEFAULT]
	_owned.clear()
	_offers.clear()
	_visited_rounds.clear()
	_wallet = null
	_active = false
	_completed_round = 0
	_started_round = 0
	_ended_round = 0
	_shield_grace = 0.0
	_sandbox_enabled = false
	_sandbox_shop = false
	_sandbox_unlimited = false
	_rerolls_used = 0
	_thrift_used = false
	# Keep the session sequence monotonic across runs to reject old UI actions.


func set_sandbox_enabled(enabled: bool) -> bool:
	if _busy or _checking_requirement or _sandbox_enabled == enabled: return false
	# Changing modes never carries inventory, wallet references or offers across
	# the boundary. Enabling again is explicit after the controller's run reset.
	reset_run()
	_sandbox_enabled = enabled
	return true


func sandbox_catalog(round_number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _sandbox_enabled or round_number < 1 or round_number > Schedule.ROUND_COUNT: return result
	for rarity in Rarities.ORDER:
		for id in registered_ids():
			var definition = _definitions[id]
			if definition.rarity != rarity: continue
			var data: Dictionary = _definition_snapshot(id)
			var state: Dictionary = _owned.get(id, {})
			var current: int = int(data.level)
			var next: int = mini(current + 1, _level_limit(definition, character))
			var base_price := _base_price(definition, next, round_number)
			var price := _offer_price(definition, next, base_price, round_number, character, 0, _owned.size())
			if id == PREDATOR: data.max_level = maxi(4, current)
			data.merge({"current_description": definition.description_for_level(current) if current > 0 else "Nicht gekauft.",
				"next_description": definition.description_for_level(next), "next_level": next,
				"next_price": price, "price": price,
				"base_price": base_price, "icon_glyph": definition.icon_glyph, "key": definition.activation_key,
				"activation_key": definition.activation_key, "max_charges": _sandbox_max_charges(definition, maxi(1, current)),
				"active_remaining": float(state.get("effect_remaining", 0.0)),
				"cooldown_remaining": float(state.get("cooldown_remaining", 0.0)),
				"recharge_remaining": float(state.get("recharge_remaining", 0.0)),
				"effect_active": ability_active(id), "can_buy": current < _level_limit(definition, character),
				"unlimited_balance": true, "charge_scope": definition.charge_scope}, true)
			result.append(data)
	return result


func sandbox_set_level(id: String, level: int) -> bool:
	if not _sandbox_enabled or _busy or _checking_requirement or not _definitions.has(id): return false
	var definition = _definitions[id]
	if level < 0 or level > _level_limit(definition, character) or level == ability_level(id): return false
	_busy = true
	_end_ability_effect(id)
	if level == 0:
		_owned.erase(id)
		if id == SHIELD: _shield_grace = 0.0
	else:
		var state: Dictionary = _owned.get(id, {"level": 0, "charges": -1, "active": false})
		state.level = level
		state.charges = definition.charges_after_purchase(level, int(state.get("charges", -1)))
		if id == PREDATOR:
			state.charges = 1
			state.spent = 0
			state.predator_price = _character_price(definition, definition.price_for_level(level), maxi(1, _started_round), character)
		elif definition.charge_scope == "run":
			state.charges = maxi(0, int(state.charges) - int(state.get("spent", 0)))
		state.active = _started_round > 0 and _started_round != _ended_round
		state.effect_remaining = 0.0
		if id == SHIELD:
			state.recharge_remaining = 0.0
			_shield_grace = 0.0
		_owned[id] = state
	_busy = false
	return true


func sandbox_refill(id: String = "") -> bool:
	if not _sandbox_enabled or _busy or _checking_requirement or (not id.is_empty() and not _owned.has(id)): return false
	_busy = true
	var ids: Array = _owned.keys() if id.is_empty() else [id]
	for owned_id in ids:
		var definition = _definitions[owned_id]
		_owned[owned_id].charges = _sandbox_max_charges(definition, int(_owned[owned_id].level))
		_owned[owned_id].spent = 0
		_owned[owned_id].recharge_remaining = 0.0
	_busy = false
	return true


func sandbox_reset_cooldown(id: String = "") -> bool:
	if not _sandbox_enabled or _busy or _checking_requirement or (not id.is_empty() and not _owned.has(id)): return false
	_busy = true
	var ids: Array = _owned.keys() if id.is_empty() else [id]
	for owned_id in ids:
		_owned[owned_id].cooldown_remaining = 0.0
		_owned[owned_id].recharge_remaining = 0.0
		# Resetting a shield regeneration clock restores the charge rather than
		# leaving an empty shield with a timer that can never finish.
		if owned_id == SHIELD and int(_owned[owned_id].level) == 3:
			_owned[owned_id].charges = _definitions[owned_id].charges_after_purchase(3, 0)
	_busy = false
	return true


func sandbox_end_effect(id: String = "") -> bool:
	if not _sandbox_enabled or _busy or _checking_requirement or (not id.is_empty() and not _owned.has(id)): return false
	_busy = true
	var ids: Array = _owned.keys() if id.is_empty() else [id]
	for owned_id in ids:
		_end_ability_effect(String(owned_id))
	if id.is_empty() or id == SHIELD: _shield_grace = 0.0
	_busy = false
	return true


func sandbox_begin_round(number: int) -> bool:
	if not _sandbox_enabled or _busy or _checking_requirement or number < 1 or number > Schedule.ROUND_COUNT: return false
	if _started_round > 0: on_round_ended(_started_round)
	# Repeat/backward round selection is an explicit test boundary. The regular
	# lifecycle keeps its monotonic markers and duplicate-call protection.
	_started_round = 0
	_ended_round = 0
	on_round_started(number)
	return true


func _sandbox_max_charges(definition, level: int) -> int:
	if not definition.level_charges.is_empty(): return definition.charges_after_purchase(level, 0)
	return int(definition.charges_per_purchase)


func _eligibility(id: String) -> String:
	if not _definitions.has(id):
		return "unknown_definition"
	if id in character.get("blocked", []):
		return "character_restriction"
	var definition = _definitions[id]
	var state: Dictionary = _owned.get(id, {})
	if int(state.get("level", 0)) >= _level_limit(definition, character) and not definition.allow_at_max_level:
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
	var next_level: int = mini(int(state.get("level", 0)) + 1, _level_limit(definition, character))
	return {"id": id, "name": definition.display_name, "description": definition.description_for_level(next_level),
		"icon": definition.icon, "rarity": definition.rarity, "price": definition.price_for_level(next_level),
		"level": int(state.get("level", 0)), "max_level": _level_limit(definition, character),
		"charges": int(state.get("charges", -1)), "permanent": definition.permanent,
		"consumable": definition.consumable, "active": passive_owned(id) if (id in GALACTIC_IDS or id in PASSIVE_MORE) else bool(state.get("active", false))}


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


func shield_protects(kind: String) -> bool:
	return _shield_grace > TIME_EPSILON and can_absorb(kind)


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
	return int(state.get("level", 0)) >= 4 or int(state.get("charges", 0)) > 0


func use_portal() -> bool:
	if _busy or _checking_requirement or not portal_available(): return false
	return true if int(_owned[PORTAL].level) == 4 else consume_charge(PORTAL)


func advance_gameplay(seconds: float) -> bool:
	# Controller calls this only for active gameplay, never menus/intros/shops.
	if _busy or _checking_requirement or not is_finite(seconds) or seconds <= 0.0 or _active: return false
	event_phoenix_grace = maxf(0.0, event_phoenix_grace - seconds)
	_shield_grace = maxf(0.0, _shield_grace - seconds)
	_advance_abilities(seconds)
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
	if event_phoenix_grace > TIME_EPSILON: result = minf(result, event_phoenix_grace)
	var left: float = float(_owned.get(SHIELD, {}).get("recharge_remaining", 0.0))
	if left > TIME_EPSILON: result = minf(result, left)
	for id in Abilities.ALL_IDS:
		if not _owned.has(id): continue
		var state: Dictionary = _owned[id]
		for field in ["effect_remaining", "cooldown_remaining"]:
			left = float(state.get(field, 0.0))
			if left > TIME_EPSILON: result = minf(result, left)
	return result


func ability_level(id: String) -> int:
	return int(_owned.get(id, {}).get("level", 0))


func ability_config(id: String) -> Dictionary:
	if not _definitions.has(id) or id not in Abilities.ALL_IDS:
		return {}
	var definition = _definitions[id]
	var level: int = ability_level(id)
	var result: Dictionary = definition.effect_for_level(maxi(1, level))
	if id == FROST: result["duration"] = float(result.get("duration", 0.0)) + float(character.get("frost_extra", 0.0))
	if id == PREDATOR: result["duration"] = float(result.get("duration", 0.0)) * float(character.get("predator_duration", 1.0))
	result.merge({"id": id, "name": definition.display_name, "rarity": definition.rarity,
		"icon": definition.icon, "icon_glyph": definition.icon_glyph,
		"key": definition.activation_key, "level": level, "max_level": _level_limit(definition, character),
		"max_charges": definition.charges_after_purchase(maxi(1, level), 0),
		"cooldown_duration": _cooldown_duration(id), "charge_scope": definition.charge_scope}, true)
	return result


func ability_effect_remaining(id: String) -> float:
	return float(_owned.get(id, {}).get("effect_remaining", 0.0))


func ability_active(id: String) -> bool:
	return passive_owned(id) if (id in GALACTIC_IDS or id in PASSIVE_MORE) else ability_effect_remaining(id) > TIME_EPSILON


func can_activate_ability(id: String) -> bool:
	if _busy or _checking_requirement or _active or id not in Abilities.ACTIVE_BINDINGS.values() or ability_level(id) == 0:
		return false
	var state: Dictionary = _owned[id]
	if (ability_active(id) and id not in [FROST, SHOCK]) or float(state.get("cooldown_remaining", 0.0)) > TIME_EPSILON:
		return false
	return _definitions[id].charge_scope == "cooldown" or int(state.get("charges", 0)) > 0


func activate_ability(id: String, automatic: bool = false) -> bool:
	# World-dependent guards (safe rewind destination / ghost spawn) run first
	# in the controller. This is the single atomic charge/cooldown commit point.
	if not can_activate_ability(id) or (automatic and id == REWIND and auto_rewind_used): return false
	if _definitions[id].charge_scope != "cooldown" and not consume_charge(id):
		return false
	_owned[id].effect_remaining = float(ability_config(id).get("duration", 0.0))
	if automatic and id == REWIND: auto_rewind_used = true
	return true


func end_ability(id: String) -> void:
	if _busy or _checking_requirement: return
	_end_ability_effect(id)


func _end_ability_effect(id: String) -> void:
	if not _owned.has(id): return
	var state: Dictionary = _owned[id]
	if id == SLOW and float(state.get("effect_remaining", 0.0)) > TIME_EPSILON:
		state.cooldown_remaining = _cooldown_duration(id)
	state.effect_remaining = 0.0


func _advance_abilities(seconds: float) -> bool:
	var changed: bool = false
	for id in Abilities.ALL_IDS:
		if not _owned.has(id): continue
		var state: Dictionary = _owned[id]
		var remaining: float = float(state.get("effect_remaining", 0.0))
		var cooldown_delta: float = seconds
		if remaining > TIME_EPSILON:
			state.effect_remaining = maxf(0.0, remaining - seconds)
			cooldown_delta = maxf(0.0, seconds - remaining)
			if float(state.effect_remaining) <= TIME_EPSILON:
				_end_ability_effect(String(id))
				# _end_ability_effect sees the pre-expiry value when ending early;
				# natural expiry starts the same cooldown explicitly here.
				if id == SLOW: state.cooldown_remaining = _cooldown_duration(id)
				changed = true
		var cooldown: float = float(state.get("cooldown_remaining", 0.0))
		if cooldown > TIME_EPSILON and cooldown_delta > 0.0:
			state.cooldown_remaining = maxf(0.0, cooldown - cooldown_delta)
			if float(state.cooldown_remaining) <= TIME_EPSILON:
				state.cooldown_remaining = 0.0
				changed = true
	return changed


func phoenix_available() -> bool:
	return not _active and not _busy and not _checking_requirement and ability_level(PHOENIX) > 0 and int(_owned[PHOENIX].get("charges", 0)) > 0 and not phoenix_protected()


func consume_phoenix() -> bool:
	if not phoenix_available() or not consume_charge(PHOENIX): return false
	_owned[PHOENIX].effect_remaining = float(ability_config(PHOENIX).get("duration", 0.15))
	return true


func phoenix_protected() -> bool:
	return event_phoenix_grace > TIME_EPSILON or ability_active(PHOENIX)


func _ability_state_snapshot(id: String) -> Dictionary:
	var result: Dictionary = ability_config(id)
	var state: Dictionary = _owned.get(id, {})
	result.merge({"id": id, "level": ability_level(id), "charges": int(state.get("charges", 0)),
		"remaining": float(state.get("effect_remaining", 0.0)),
		"cooldown": float(state.get("cooldown_remaining", 0.0)), "active": ability_active(id),
		"available": can_activate_ability(id)}, true)
	return result


func golden_apple_chance() -> float:
	var luck_level: int = int(_owned.get(LUCK, {}).get("level", 0))
	var chance: float = [0.0, 0.05, 0.10, 0.20][clampi(luck_level, 0, 3)]
	if int(_owned.get(MAGNET, {}).get("level", 0)) >= 3:
		chance += 0.02
	return minf(1.0, chance + float(character.get("gold", 0.0)) + 0.02 * ability_level("goldsucher"))


func magnet_radius() -> float:
	var level: int = clampi(int(_owned.get(MAGNET, {}).get("level", 0)), 0, 3)
	return level + float(character.get("magnet_extra", 0.0)) if level > 0 else 0.0


# Same radius rule as the apple magnet, measured to any body segment instead.
func segment_magnet_radius() -> float:
	return float(clampi(ability_level(SEGMENT_MAGNET), 0, 4))


func start_character(character_id: String) -> void:
	if _started_round != 0 or _active or not _owned.is_empty(): return
	character = Characters.get_character(character_id)
	var starting: Dictionary = character.get("start", {})
	for id in starting:
		if not _definitions.has(id): continue
		var level: int = starting[id]
		var definition = _definitions[id]
		_owned[id] = {"level": level, "charges": _character_charges(definition, level, -1, character),
			"active": false, "spent": 0}


func _cooldown_duration(id: String) -> float:
	var definition = _definitions[id]
	return float(definition.cooldown_seconds) * (float(character.get("cooldown", 1.0)) if Characters.active_ability(id, definition) else 1.0)


func _base_price(definition, level: int, round_number: int) -> int:
	if String(definition.id) == PREDATOR and level > 3:
		var fallback := _character_price(definition, definition.price_for_level(3), round_number, character)
		return int(_owned.get(PREDATOR, {}).get("predator_price", fallback)) + 30 + maxi(1, round_number - 1)
	return definition.price_for_level(level)


static func _offer_price(definition, level: int, base: int, round_number: int, modifiers: Dictionary, discount: int = 0, owned_count: int = -1) -> int:
	if level == 1 and owned_count >= 0:
		var markup: int = int(modifiers.get("active_price_percent", 100)) if Characters.active_ability(String(definition.id), definition) else 100
		@warning_ignore("integer_division")
		return maxi(1, ((base + owned_count) * markup * (100 - discount) + 9999) / 10000)
	if String(definition.id) == PREDATOR and level > 3:
		@warning_ignore("integer_division")
		return maxi(1, (base * (100 - discount) + 99) / 100)
	if String(definition.id) == "zinseszins" and level == 3:
		var regular := _character_price(definition, base, round_number, modifiers)
		@warning_ignore("integer_division")
		return maxi(1, ((regular + 5) * (100 - discount) + 99) / 100)
	return _character_price(definition, base, round_number, modifiers, discount)


static func _character_price(definition, base: int, round_number: int, modifiers: Dictionary, discount: int = 0) -> int:
	var markup: int = int(modifiers.get("active_price_percent", 100)) if Characters.active_ability(String(definition.id), definition) else 100
	return Prices.for_round(base, round_number, markup, discount)


static func _level_limit(definition, modifiers: Dictionary) -> int:
	if String(definition.id) == PREDATOR: return 2147483647
	return int(modifiers.get("sprint_max", 3)) if String(definition.id) == "sprint" else int(definition.max_level)


static func _character_charges(definition, level: int, previous: int, modifiers: Dictionary) -> int:
	var charges: int = definition.charges_after_purchase(level, previous)
	if String(definition.id) == PORTAL and charges >= 0:
		charges += int(modifiers.get("portal_extra", 0))
	return charges


func burrow_level() -> int:
	return clampi(int(_owned.get(BURROW, {}).get("level", 0)), 0, 4)


func shop_rarity_configuration() -> Array[Dictionary]:
	return Rarities.configuration(int(_owned.get(LUCK, {}).get("level", 0)))


## Only fields consumed by board artwork. Inventory descriptions, slot bindings
## and cooldown readouts belong to the HUD and are built by ability_snapshot.
func board_effects_snapshot() -> Dictionary:
	return {"shield_charges": maxi(0, int(_owned.get(SHIELD, {}).get("charges", 0))),
		"shield_grace": _shield_grace, "cosmic_suction": passive_owned(COSMIC),
		"unstoppable": passive_owned(UNSTOPPABLE),
		"abilities": {SLOW: {"active": ability_active(SLOW)}, PREDATOR: {"active": ability_active(PREDATOR)},
			PHOENIX: {"active": ability_active(PHOENIX)}}}


func ability_snapshot() -> Dictionary:
	var shield: Dictionary = _owned.get(SHIELD, {})
	var portal: Dictionary = _owned.get(PORTAL, {})
	var abilities: Dictionary = {}
	for id in Abilities.ALL_IDS: abilities[id] = _ability_state_snapshot(id)
	var slots: Array[Dictionary] = []
	for number in range(1, 8):
		var id: String = String(Abilities.ACTIVE_BINDINGS.get(number, ""))
		var slot: Dictionary = abilities.get(id, {"id": "", "name": "Reserviert", "level": 0,
			"charges": 0, "max_charges": 0, "remaining": 0.0, "cooldown": 0.0, "active": false,
			"available": false, "rarity": "common", "icon_glyph": "", "reserved": true}).duplicate(true)
		slot.key = number
		slots.append(slot)
	return {"slots": slots, "abilities": abilities, "phoenix": abilities[PHOENIX].duplicate(true),
		"slow_remaining": ability_effect_remaining(SLOW), "predator_remaining": ability_effect_remaining(PREDATOR),
		"shield_level": int(shield.get("level", 0)),
		"shield_charges": maxi(0, int(shield.get("charges", 0))),
		"shield_recharge": float(shield.get("recharge_remaining", 0.0)),
		"shield_recharge_duration": SHIELD_RECHARGE_SECONDS, "shield_grace": _shield_grace,
		"portal_level": int(portal.get("level", 0)),
		"portal_charges": maxi(0, int(portal.get("charges", 0))),
		"portal_unlimited": int(portal.get("level", 0)) >= 4,
		"luck_level": int(_owned.get(LUCK, {}).get("level", 0)),
		"burrow_level": burrow_level(),
		"magnet_level": int(_owned.get(MAGNET, {}).get("level", 0)),
		"magnet_radius": magnet_radius(), "golden_apple_chance": golden_apple_chance(),
		"cosmic_suction": passive_owned(COSMIC), "unstoppable": passive_owned(UNSTOPPABLE)}


func passive_owned(id: String) -> bool:
	return (id in GALACTIC_IDS or id in PASSIVE_MORE) and ability_level(id) > 0


func clear_galactic_on_death() -> void:
	for id in GALACTIC_IDS + MORE_IDS: _owned.erase(id)


func more_config(id: String) -> Dictionary:
	if id not in MORE_IDS or ability_level(id) <= 0: return {}
	return _definitions[id].effect_for_level(ability_level(id))
