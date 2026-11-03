extends RefCounted
## Gameplay-second statuses. The factor is calculated once for each independent
## body, so slow motion never compounds itself or scales player/ability clocks.

const EPSILON: float = 0.000000001
var movement: Dictionary = {}
var time_slow: bool = false
var records: Dictionary = {}

func clear() -> void:
	time_slow = false
	records.clear()
	movement.clear()


func end_kind(kind: String) -> bool:
	if kind not in ["frost", "stun", "heat"]: return false
	for key in records.keys():
		var state: Dictionary = records[key]
		state[kind] = 0.0
		if float(state.get("frost", 0.0)) <= EPSILON and float(state.get("stun", 0.0)) <= EPSILON and float(state.get("heat", 0.0)) <= EPSILON:
			records.erase(key)
	return true

func key_for(actor, unit_id: int = -1) -> String:
	return "%d/%d" % [actor.get_instance_id(), unit_id]

func apply(actor, kind: String, seconds: float, unit_id: int = -1) -> void:
	if not is_finite(seconds) or seconds <= 0.0: return
	var key: String = key_for(actor, unit_id)
	var state: Dictionary = records.get(key, {"frost": 0.0, "stun": 0.0})
	state[kind] = maxf(float(state.get(kind, 0.0)), seconds)
	records[key] = state

func flags(actor, boss: bool = false, unit_id: int = -1) -> Dictionary:
	var key: String = key_for(actor, unit_id)
	var state: Dictionary = records.get(key, {})
	var frost: bool = float(state.get("frost", 0.0)) > EPSILON
	var stun: bool = not boss and float(state.get("stun", 0.0)) > EPSILON
	var speed: float = 0.5 if time_slow else 1.0
	if not boss and (frost or stun): speed = 0.0
	elif frost: speed *= 0.75
	if boss and float(state.get("heat", 0.0)) > EPSILON: speed *= 0.7
	var movement_factor: float = float(movement.get(key, 1.0))
	return {"ability_frozen": frost and not boss, "ability_frosted": frost,
		"ability_stunned": stun, "ability_speed": speed * movement_factor, "clock_speed": speed, "static_slow": movement_factor < 1.0}

func factor(actor, boss: bool = false, unit_id: int = -1) -> float:
	# Scheduling needs only the clock multiplier, not a display Dictionary.
	var state: Dictionary = records.get(key_for(actor, unit_id), {})
	var frost: bool = float(state.get("frost",0.0)) > EPSILON
	var speed: float = 0.5 if time_slow else 1.0
	if not boss and (frost or float(state.get("stun",0.0)) > EPSILON): return 0.0
	if frost: speed *= 0.75
	if boss and float(state.get("heat",0.0)) > EPSILON: speed *= 0.7
	return speed

func advance(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0: return
	for key in records.keys():
		var state: Dictionary = records[key]
		for kind in ["frost", "stun", "heat"]:
			state[kind] = maxf(0.0, float(state.get(kind, 0.0)) - seconds)
		if float(state["frost"]) <= EPSILON and float(state["stun"]) <= EPSILON and float(state.get("heat", 0.0)) <= EPSILON:
			records.erase(key)

func next_boundary() -> float:
	var result: float = INF
	for state: Dictionary in records.values():
		for kind in ["frost", "stun", "heat"]:
			var remaining: float = float(state.get(kind, 0.0))
			if remaining > EPSILON: result = minf(result, remaining)
	return result

func forget(actor) -> void:
	var prefix: String = "%d/" % actor.get_instance_id()
	for key: String in records.keys():
		if key.begins_with(prefix): records.erase(key)

static func in_radius(cells: Array[Vector2i], center: Vector2i, radius: float) -> bool:
	if not is_finite(radius) or radius < 0.0: return false
	var squared: float = radius * radius
	for cell: Vector2i in cells:
		if Vector2(cell - center).length_squared() <= squared + EPSILON: return true
	return false
