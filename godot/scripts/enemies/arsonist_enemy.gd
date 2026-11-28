class_name SnakeArsonistEnemy
extends "res://scripts/enemies/endgame_enemy_base.gd"
## Fast 2x2 actor; each connected fire patch has a complete, atomic warning.

var _steps: int = 0
var _attack_left: float = 0.0
var _next_group_id: int = 1


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "arsonist"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	_next_group_id = 1
	super.start(rules)


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	_attack_left = attack_seconds(Balance.ARSONIST_ATTACK_INTERVAL_SECONDS)
	phase_left = movement_seconds(Balance.ARSONIST_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func advance_time(delta: float, rules) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0:
		return {"lethal": false, "food_stolen": false}
	_tick_fire(delta, rules)
	# The advanced superclass ticks effects before the actor. They were already
	# processed with current rules above, so suppress only that generic tick.
	return super.advance_time(delta, rules)


func _tick_effects(_delta: float) -> void:
	pass


func _tick_fire(delta: float, rules) -> void:
	var due_groups: Dictionary = {}
	for index in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[index]
		var elapsed: float = _actor_delta(delta) if effect["phase"] == "warning" else _independent_delta(delta)
		effect["remaining"] = maxf(0.0, float(effect["remaining"]) - elapsed)
		if float(effect["remaining"]) <= TIME_EPSILON_SECONDS:
			if effect["phase"] == "active":
				effects.remove_at(index)
			else:
				due_groups[int(effect["group_id"])] = true
	for group_id in due_groups:
		var proposed: Array[Vector2i] = []
		for effect: Dictionary in effects:
			if int(effect["group_id"]) == int(group_id):
				proposed.append(effect["cell"])
		var safe: bool = _safe_new_hazard(proposed, rules)
		for index in range(effects.size() - 1, -1, -1):
			if int(effects[index]["group_id"]) != int(group_id):
				continue
			if safe:
				effects[index]["phase"] = "active"
				effects[index]["remaining"] = Balance.ARSONIST_FIELD_SECONDS
			else:
				# A changed body/queued route can invalidate the whole telegraph.
				# Cancel it instead of silently selecting new, unannounced cells.
				effects.remove_at(index)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	_attack_left = maxf(0.0, _attack_left - delta)
	if _attack_left <= TIME_EPSILON_SECONDS:
		for index in range(Balance.ARSONIST_PATCHES_PER_ATTACK * (2 if fast_profile else 1)):
			_warn_fire_patch(rules)
		_attack_left = attack_seconds(Balance.ARSONIST_ATTACK_INTERVAL_SECONDS)
	if _countdown(delta):
		if _move_mobile(rules):
			_steps += 1
		next_cell = _plan_mobile(rules, _steps % Balance.ARSONIST_TURN_STEPS == 0)
		phase_left = movement_seconds(Balance.ARSONIST_STEP_SECONDS)


func _warn_fire_patch(rules) -> void:
	if effects.size() >= Balance.ARSONIST_MAX_FIELDS * (2 if fast_profile else 1):
		return
	var occupied: Array[Vector2i] = reserved_cells()
	for attempt in range(Balance.ARSONIST_PATTERN_ATTEMPTS):
		var anchor: Vector2i = rules.snake.head + Vector2i(_random.randi_range(-Balance.ARSONIST_PATTERN_RADIUS, Balance.ARSONIST_PATTERN_RADIUS),
			_random.randi_range(-Balance.ARSONIST_PATTERN_RADIUS, Balance.ARSONIST_PATTERN_RADIUS))
		var proposed: Array[Vector2i] = []
		if _random.randi_range(0, 1) == 0:
			var direction: Vector2i = Vector2i.RIGHT if _random.randi_range(0, 1) == 0 else Vector2i.DOWN
			for distance in range(_random.randi_range(Balance.ARSONIST_LINE_MIN_LENGTH, Balance.ARSONIST_LINE_MAX_LENGTH)):
				proposed.append(anchor + direction * distance)
		else:
			proposed.assign([anchor, anchor + Vector2i.RIGHT, anchor + Vector2i.DOWN, anchor + Vector2i.ONE])
		if effects.size() + proposed.size() > Balance.ARSONIST_MAX_FIELDS * (2 if fast_profile else 1):
			continue
		var available: bool = true
		for spot: Vector2i in proposed:
			if not rules.board.contains(spot) or occupied.has(spot) or external_reserved.has(spot) or spot == rules.food:
				available = false
				break
		if not available or not _safe_new_hazard(proposed, rules):
			continue
		for spot: Vector2i in proposed:
			effects.append({"cell": spot, "kind": "fire", "phase": "warning",
				"remaining": (Balance.ARSONIST_WARNING_SECONDS + warning_bonus), "duration": Balance.ARSONIST_FIELD_SECONDS,
				"group_id": _next_group_id})
		_next_group_id += 1
		return


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.danger_cells()
	for effect: Dictionary in effects:
		if effect["phase"] == "active":
			_append_unique(result, effect["cell"])
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	if phase == "active":
		result["phase_left"] = _earliest_boundary(float(result["phase_left"]), _attack_left)
	return result
