class_name SnakeSummonerEnemy
extends "res://scripts/enemies/endgame_enemy_base.gd"
## Each summoned 1x1 creature owns a full spawn warning, move and expiry clock.

var creatures: Array[Dictionary] = []
var _steps: int = 0
var _summon_left: float = 0.0
var _round_elapsed_seconds: float = 0.0
var _next_creature_id: int = 1


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "summoner"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	creatures.clear()
	_round_elapsed_seconds = 0.0
	_next_creature_id = 1
	super.start(rules)


func set_round_elapsed_seconds(seconds: float) -> void:
	if is_finite(seconds) and seconds >= 0.0:
		_round_elapsed_seconds = maxf(_round_elapsed_seconds, seconds)


func summon_interval_seconds() -> float:
	return lerpf(attack_seconds(Balance.SUMMONER_INITIAL_INTERVAL_SECONDS), attack_seconds(Balance.SUMMONER_FINAL_INTERVAL_SECONDS),
		clampf(_round_elapsed_seconds / Balance.SUMMONER_RAMP_SECONDS, 0.0, 1.0))


func creature_limit() -> int:
	var progress: float = clampf(_round_elapsed_seconds / Balance.SUMMONER_RAMP_SECONDS, 0.0, 1.0)
	return mini(Balance.SUMMONER_MAX_CREATURES, Balance.SUMMONER_INITIAL_MAX_CREATURES +
		floori(progress * (Balance.SUMMONER_MAX_CREATURES - Balance.SUMMONER_INITIAL_MAX_CREATURES)))


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	_summon_left = summon_interval_seconds()
	phase_left = movement_seconds(Balance.SUMMONER_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func advance_time(delta: float, rules) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0:
		return {"lethal": false, "food_stolen": false}
	_tick_creatures(_independent_delta(delta), rules)
	return super.advance_time(delta, rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	_summon_left = maxf(0.0, minf(_summon_left, summon_interval_seconds()) - delta)
	if _summon_left <= TIME_EPSILON_SECONDS:
		_warn_creature(rules)
		_summon_left = summon_interval_seconds()
	if _countdown(delta):
		if _move_mobile(rules):
			_steps += 1
		next_cell = _plan_mobile(rules, _steps % Balance.SUMMONER_TURN_STEPS == 0)
		phase_left = movement_seconds(Balance.SUMMONER_STEP_SECONDS)


func _warn_creature(rules) -> void:
	if creatures.size() >= creature_limit() or creatures.size() >= Balance.SUMMONER_MAX_CREATURES:
		return
	var occupied := body_cells_at(cell)
	occupied.append_array(body_cells_at(next_cell))
	for creature in creatures:
		occupied.append_array(unit_cells(creature))
		occupied.append_array(unit_cells(creature, true))
	var candidates := _placement_candidates(rules, Difficulty.cells(Vector2i.ZERO, unit_size()), NO_CELL, occupied)
	for attempt in range(Balance.ENDGAME_PLACEMENT_ATTEMPTS):
		if candidates.is_empty():
			return
		var index: int = _random.randi_range(0, candidates.size() - 1)
		var selected: Vector2i = candidates[index]
		candidates.remove_at(index)
		if not _creature_spawn_is_safe(selected, rules):
			continue
		creatures.append({"id": _next_creature_id, "cell": selected, "next_cell": selected,
			"heading": Vector2i.RIGHT, "phase": "warning", "size": unit_size(),
			"move_seconds": movement_seconds(Balance.SUMMONER_CREATURE_STEP_SECONDS), "remaining": (Balance.SUMMONER_WARNING_SECONDS + warning_bonus),
			"duration": Balance.SUMMONER_CREATURE_LIFETIME_SECONDS, "move_left": movement_seconds(Balance.SUMMONER_CREATURE_STEP_SECONDS)})
		_next_creature_id += 1
		return


func _creature_spawn_is_safe(spot: Vector2i, rules, own_id: int = -1, check_escape: bool = true) -> bool:
	var proposed: Array[Vector2i] = Difficulty.cells(spot, unit_size())
	for at: Vector2i in proposed:
		if not rules.board.contains(at) or rules.snake.cells.has(at) or at == rules.food or external_reserved.has(at): return false
		if _manhattan(at, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE: return false
		for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
			if at == rules.snake.head + rules.snake.direction * distance: return false
		if _creature_occupied(at, own_id): return false
	return not check_escape or _safe_new_hazard(proposed, rules)


func _tick_creatures(delta: float, rules) -> void:
	for index in range(creatures.size() - 1, -1, -1):
		var creature: Dictionary = creatures[index]
		var elapsed: float = _actor_delta(delta) if creature["phase"] == "warning" else _unit_delta(creature, delta)
		if elapsed <= 0.0: continue
		creature["remaining"] = maxf(0.0, float(creature["remaining"]) - elapsed)
		if creature["phase"] == "warning":
			if float(creature["remaining"]) <= TIME_EPSILON_SECONDS:
				if not _creature_spawn_is_safe(creature["cell"], rules, int(creature["id"])):
					creatures.remove_at(index)
					continue
				creature["phase"] = "active"
				creature["remaining"] = Balance.SUMMONER_CREATURE_LIFETIME_SECONDS
				creature["move_left"] = movement_seconds(Balance.SUMMONER_CREATURE_STEP_SECONDS)
				creature["next_cell"] = _plan_creature(creature, rules)
			continue
		if float(creature["remaining"]) <= TIME_EPSILON_SECONDS:
			creatures.remove_at(index)
			continue
		creature["move_left"] = maxf(0.0, float(creature["move_left"]) - elapsed)
		if float(creature["move_left"]) <= TIME_EPSILON_SECONDS:
			var target: Vector2i = creature["next_cell"]
			var current: Vector2i = creature["cell"]
			if _manhattan(current, target) == 1 and _creature_move_is_safe(target, int(creature["id"]), rules):
				creature["heading"] = target - current
				creature["cell"] = target
			creature["next_cell"] = _plan_creature(creature, rules)
			creature["move_left"] = movement_seconds(Balance.SUMMONER_CREATURE_STEP_SECONDS)


func _plan_creature(creature: Dictionary, rules) -> Vector2i:
	var current: Vector2i = creature["cell"]
	var selected: Vector2i = current
	var best_distance: int = 1000000
	# Stable heading-first tie breaking is deterministic under a supplied seed.
	var directions: Array[Vector2i] = [creature["heading"]]
	for direction: Vector2i in CARDINALS:
		if not directions.has(direction):
			directions.append(direction)
	for direction: Vector2i in directions:
		var target: Vector2i = current + direction
		if not _creature_move_is_safe(target, int(creature["id"]), rules):
			continue
		var distance: int = _manhattan(target, rules.snake.head)
		if distance < best_distance:
			best_distance = distance
			selected = target
	return selected


func _creature_move_is_safe(target: Vector2i, own_id: int, rules) -> bool:
	for at: Vector2i in Difficulty.cells(target, unit_size()):
		if not rules.board.contains(at) or external_reserved.has(at) or _creature_occupied(at, own_id): return false
		for index in range(1, rules.snake.cells.size()):
			if rules.snake.cells[index] == at: return false
	return true


func _creature_occupied(spot: Vector2i, own_id: int) -> bool:
	if body_cells_at(cell).has(spot) or body_cells_at(next_cell).has(spot): return true
	for other: Dictionary in creatures:
		if int(other["id"]) != own_id and (spot in unit_cells(other) or spot in unit_cells(other, true)): return true
	return false


func _extra_safety_hazards() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for creature: Dictionary in creatures:
		for at in unit_cells(creature): _append_unique(result, at)
		if creature["phase"] == "active":
			for at in unit_cells(creature, true): _append_unique(result, at)
	return result


func _mobile_target_is_safe(target: Vector2i, rules) -> bool:
	for spot: Vector2i in body_cells_at(target, _heading_for_target(target)):
		for creature: Dictionary in creatures:
			if spot in unit_cells(creature) or spot in unit_cells(creature, true): return false
	return super._mobile_target_is_safe(target, rules)


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.danger_cells()
	for creature: Dictionary in creatures:
		if creature["phase"] == "active":
			for at in unit_cells(creature): _append_unique(result, at)
	return result


func warning_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.warning_cells()
	for creature: Dictionary in creatures:
		for at in unit_cells(creature, creature["phase"] != "warning"): _append_unique(result, at)
	return result


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.reserved_cells()
	for creature: Dictionary in creatures:
		for at in unit_cells(creature) + unit_cells(creature, true): _append_unique(result, at)
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["creatures"] = creatures.duplicate(true)
	for creature: Dictionary in result["creatures"]:
		creature["size"] = unit_size()
		creature["move_seconds"] = movement_seconds(Balance.SUMMONER_CREATURE_STEP_SECONDS)
		creature["body_cells"] = unit_cells(creature)
		creature["next_body_cells"] = unit_cells(creature, true)
	result["round_elapsed_seconds"] = _round_elapsed_seconds
	result["summon_interval_seconds"] = summon_interval_seconds()
	result["creature_limit"] = creature_limit()
	var boundary: float = float(result["phase_left"])
	if phase == "active":
		boundary = _earliest_boundary(boundary, minf(_summon_left, summon_interval_seconds()))
	for creature: Dictionary in creatures:
		boundary = _earliest_boundary(boundary, float(creature["remaining"]))
		if creature["phase"] == "active":
			boundary = _earliest_boundary(boundary, float(creature["move_left"]))
	result["phase_left"] = boundary
	return result
