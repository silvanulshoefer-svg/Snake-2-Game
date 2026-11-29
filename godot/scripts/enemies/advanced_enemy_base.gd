class_name SnakeAdvancedEnemyBase
extends "res://scripts/enemies/enemy_base.gd"
## Shared finite fields, announced phases and bounded, moving-tail escape checks.
## This extends the old actors without changing their timing or collision rules.

var effects: Array[Dictionary] = []
var attack_cells: Array[Vector2i] = []
var attack_axis: Vector2i = Vector2i.RIGHT
var teleport_target: Vector2i = NO_CELL


func start(rules) -> void:
	effects.clear()
	attack_cells.clear()
	attack_axis = Vector2i.RIGHT
	teleport_target = NO_CELL
	super.start(rules)


func advance_time(delta: float, rules) -> Dictionary:
	var result: Dictionary = {"lethal": false, "food_stolen": false}
	if not is_finite(delta) or delta <= 0.0:
		return result
	var actor_delta: float = _actor_delta(delta)
	time += actor_delta
	_tick_effects(delta)
	if actor_delta <= 0.0 and phase != "attack_active":
		result["lethal"] = hits_snake(rules.enemy_contact_cells())
		return result
	if phase == "attack_active": actor_delta = _independent_delta(delta)
	if phase == "waiting" or (phase == "cooldown" and cell == NO_CELL):
		if _countdown(actor_delta):
			_try_spawn(rules)
	elif phase == "warning":
		if _countdown(actor_delta):
			if _spawn_is_safe(cell, rules) and _safe_new_hazard(body_cells_at(cell), rules, false):
				_activate(rules)
			else:
				_hide("waiting", Balance.SPAWN_RETRY_SECONDS)
	else:
		_active_tick(actor_delta, rules, result)
	result["lethal"] = bool(result["lethal"]) or hits_snake(rules.enemy_contact_cells())
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["effect_cells"] = effects.duplicate(true)
	result["body_lethal"] = body_is_lethal()
	result["teleport_target"] = teleport_target
	result["attack_axis"] = attack_axis
	# Let the controller resolve a field expiry before a later Snake step, too.
	var next_boundary: float = phase_left
	for effect: Dictionary in effects:
		var remaining: float = float(effect.get("remaining", 0.0))
		if remaining > 0.0 and (next_boundary <= 0.0 or remaining < next_boundary):
			next_boundary = remaining
	result["phase_left"] = next_boundary
	return result


func body_is_lethal() -> bool:
	return cell != NO_CELL and phase not in ["waiting", "warning"]


func warning_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase == "warning" and cell != NO_CELL:
		result.assign(body_cells_at(cell))
	elif phase == "active" and next_cell != NO_CELL and next_cell != cell:
		result.assign(body_cells_at(next_cell, _heading_for_target(next_cell)))
	if phase == "teleport_warning" and teleport_target != NO_CELL:
		for spot: Vector2i in body_cells_at(teleport_target):
			_append_unique(result, spot)
	if phase == "attack_warning":
		for spot: Vector2i in attack_cells:
			_append_unique(result, spot)
	for effect: Dictionary in effects:
		if effect.get("phase", "") == "warning":
			_append_unique(result, effect["cell"])
	return result


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if body_is_lethal():
		result.assign(body_cells_at(cell))
	if enemy_id == "laser" and phase == "attack_active":
		for spot: Vector2i in attack_cells:
			_append_unique(result, spot)
	for effect: Dictionary in effects:
		if effect.get("kind", "") == "poison" and effect.get("phase", "") == "active":
			_append_unique(result, effect["cell"])
	return result


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.reserved_cells()
	for spot: Vector2i in warning_cells():
		_append_unique(result, spot)
	for spot: Vector2i in danger_cells():
		_append_unique(result, spot)
	for effect: Dictionary in effects:
		_append_unique(result, effect["cell"])
	return result


func status_at(head: Vector2i) -> Dictionary:
	var result: Dictionary = {"frost": false, "web": false}
	for effect: Dictionary in effects:
		if effect.get("phase", "") == "active" and effect.get("cell", NO_CELL) == head:
			var kind: String = str(effect.get("kind", ""))
			if kind == "frost" or kind == "web":
				result[kind] = true
	return result


func _tick_effects(delta: float) -> void:
	for index in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[index]
		var elapsed: float = _actor_delta(delta) if effect.get("phase", "") == "warning" else _independent_delta(delta)
		effect["remaining"] = maxf(0.0, float(effect.get("remaining", 0.0)) - elapsed)
		if float(effect["remaining"]) <= TIME_EPSILON_SECONDS:
			if effect.get("phase", "") == "warning":
				# Never consume the new active lifetime in the warning's same tick.
				effect["phase"] = "active"
				effect["remaining"] = float(effect["duration"])
			else:
				effects.remove_at(index)


func _add_field(spot: Vector2i, kind: String, warning: float, lifetime: float, limit: int) -> void:
	for effect: Dictionary in effects:
		if effect.get("cell", NO_CELL) == spot:
			# Passing the same trail again must not keep a field alive forever.
			return
	while effects.size() >= limit:
		effects.pop_front()
	effects.append({"cell": spot, "kind": kind,
		"phase": "warning" if warning > 0.0 else "active",
		"remaining": warning if warning > 0.0 else lifetime, "duration": lifetime})


func _move_mobile(rules) -> bool:
	if next_cell == NO_CELL or _manhattan(cell, next_cell) != 1:
		return false
	# The destination was announced. Occupation during that interval cancels
	# the step rather than crushing a newly arrived head or body segment.
	if not _mobile_target_is_safe(next_cell, rules):
		return false
	heading = next_cell - cell
	cell = next_cell
	return true


func _plan_mobile(rules, turn: bool) -> Vector2i:
	var directions: Array[Vector2i] = []
	var clockwise := Vector2i(-heading.y, heading.x)
	var counterclockwise := -clockwise
	if turn:
		if _random.randi_range(0, 1) == 0:
			directions.assign([clockwise, counterclockwise, heading, -heading])
		else:
			directions.assign([counterclockwise, clockwise, heading, -heading])
	else:
		directions.assign([heading, clockwise, counterclockwise, -heading])
	for direction: Vector2i in directions:
		var target: Vector2i = cell + direction
		if _mobile_target_is_safe(target, rules):
			return target
	return cell


func _mobile_target_is_safe(target: Vector2i, rules) -> bool:
	if not _can_move(target, rules, false):
		return false
	# A web lock can outlive contact with its field. Never newly block the
	# forced forward segment, even when the escape search could find a turn.
	var proposed: Array[Vector2i] = body_cells_at(target, _heading_for_target(target))
	for spot: Vector2i in proposed:
		for distance in range(1, Balance.ADVANCED_MOBILE_SAFE_FORWARD_CELLS + 1):
			if spot == rules.snake.head + rules.snake.direction * distance:
				return false
	return _safe_new_hazard(proposed, rules, false)


func _safe_new_hazard(proposed: Array[Vector2i], rules, keep_body: bool = true) -> bool:
	var hazards: Array[Vector2i] = []
	if keep_body and body_is_lethal():
		hazards.assign(body_cells_at(cell))
	for effect: Dictionary in effects:
		if effect.get("kind", "") == "poison" and effect.get("phase", "") == "active":
			_append_unique(hazards, effect["cell"])
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or rules.snake.cells.has(spot):
			return false
		_append_unique(hazards, spot)
	return _has_escape_with(hazards, rules)


func _has_escape_with(hazards: Array[Vector2i], rules) -> bool:
	if rules.snake.cells.is_empty():
		return false
	var blocked: Dictionary = {}
	for spot: Vector2i in hazards:
		blocked[spot] = true
	# Independent attacks may overlap, but escape checks include every actor's
	# active hazard rather than only the cloud/laser owned by this instance.
	for spot: Vector2i in external_danger:
		blocked[spot] = true
	var budget: Array[int] = [Balance.ADVANCED_ESCAPE_SEARCH_LIMIT]
	var planned: Array[Vector2i] = rules.queued_turns()
	return _search_escape(rules.snake.cells, rules.snake.direction, Balance.ADVANCED_ESCAPE_STEPS,
		blocked, rules.food, false, rules, budget, planned, 0)


func _search_escape(body: Array[Vector2i], direction: Vector2i, steps: int,
		hazards: Dictionary, food: Vector2i, ate: bool, rules, budget: Array[int],
		planned: Array[Vector2i], step_index: int) -> bool:
	if steps <= 0:
		return true
	budget[0] -= 1
	if budget[0] <= 0:
		return false
	# Try the existing direction first, then each legal turn. Simulate tail
	# release and one growth so long Snakes can follow their own moving tail.
	var choices: Array[Vector2i] = [direction, Vector2i(-direction.y, direction.x), Vector2i(direction.y, -direction.x)]
	if step_index < planned.size():
		# Already queued inputs cannot be replaced by a hypothetical escape turn.
		choices.assign([planned[step_index]])
	for next_direction: Vector2i in choices:
		var target: Vector2i = body[0] + next_direction
		if not rules.board.contains(target) or hazards.has(target):
			continue
		var growing: bool = not ate and target == food
		var occupied: Array[Vector2i] = body.duplicate()
		if not growing:
			occupied.pop_back()
		if occupied.has(target):
			continue
		occupied.push_front(target)
		if _search_escape(occupied, next_direction, steps - 1, hazards, food,
			ate or growing, rules, budget, planned, step_index + 1):
			return true
	return false


func _append_unique(cells: Array[Vector2i], spot: Vector2i) -> void:
	if not cells.has(spot):
		cells.append(spot)


func _pursuit_step(rules, diagonal: bool) -> Vector2i:
	var target: Vector2i = rules.snake.head
	var best := cell
	var best_distance: int = _footprint_distance(cell, target)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var offset := Vector2i(x, y)
			if offset == Vector2i.ZERO or (not diagonal and x != 0 and y != 0):
				continue
			var candidate: Vector2i = cell + offset
			var distance: int = _footprint_distance(candidate, target)
			if distance < best_distance and _pursuit_edge_clear(candidate, rules):
				best_distance = distance
				best = candidate
	return best


func _footprint_distance(anchor: Vector2i, target: Vector2i) -> int:
	var closest := target.clamp(anchor, anchor + body_size - Vector2i.ONE)
	return target.distance_squared_to(closest)


func _pursuit_edge_clear(target: Vector2i, rules) -> bool:
	var offset: Vector2i = target - cell
	if not _pursuit_destination_clear(target, rules, offset):
		return false
	return offset.x == 0 or offset.y == 0 or (
		_pursuit_destination_clear(cell + Vector2i(offset.x, 0), rules, offset)
		and _pursuit_destination_clear(cell + Vector2i(0, offset.y), rules, offset))


func _pursuit_destination_clear(target: Vector2i, rules, direction: Vector2i) -> bool:
	return _can_move(target, rules, true, direction)
