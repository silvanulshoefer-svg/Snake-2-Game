class_name SnakeTeleportEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A relevant destination is always announced and rechecked before teleporting.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "teleport"
	body_size = Vector2i(3, 3)


func _activate(_rules) -> void:
	phase = "active"
	phase_left = movement_seconds(Balance.TELEPORT_IDLE_SECONDS)
	next_cell = cell
	teleport_target = NO_CELL


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	if phase == "teleport_warning":
		var safe := teleport_target != NO_CELL and _teleport_is_safe(teleport_target, rules)
		if safe:
			cell = teleport_target
		# If the player entered/approached the target, keep the old position.
		teleport_target = NO_CELL
		next_cell = cell
		phase = "active"
		phase_left = movement_seconds(Balance.TELEPORT_IDLE_SECONDS) if safe else Balance.ADVANCED_ATTACK_RETRY_SECONDS
		return
	teleport_target = _choose_destination(rules)
	if teleport_target == NO_CELL:
		phase_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS
		return
	next_cell = teleport_target
	phase = "teleport_warning"
	phase_left = (Balance.TELEPORT_WARNING_SECONDS + warning_bonus)


func _choose_destination(rules) -> Vector2i:
	var candidates: Array[Vector2i] = []
	var best_distance: int = 1000000
	var blocked := body_cells_at(cell)
	blocked.append_array(external_danger)
	for segment: Vector2i in rules.snake.cells:
		for direction in CARDINALS:
			blocked.append(segment + direction)
	for target in _placement_candidates(rules, body_cells_at(Vector2i.ZERO), cell, blocked, 1):
		var score := absi(_manhattan(target, rules.snake.head) - Balance.TELEPORT_PREFERRED_DISTANCE)
		if score < best_distance:
			best_distance = score
			candidates.clear()
		if score == best_distance:
			candidates.append(target)
	while not candidates.is_empty():
		var index: int = _random.randi_range(0, candidates.size() - 1)
		var target: Vector2i = candidates[index]
		candidates.remove_at(index)
		if _safe_new_hazard(body_cells_at(target), rules, false):
			return target
	return NO_CELL


func _teleport_is_safe(target: Vector2i, rules) -> bool:
	return _destination_clear(target, rules) and _safe_new_hazard(body_cells_at(target), rules, false)


func _destination_clear(target: Vector2i, rules) -> bool:
	if not _spawn_is_safe(target, rules) or _overlaps_current_body(target):
		return false
	for spot in body_cells_at(target):
		if spot.x < 1 or spot.y < 1 or spot.x >= rules.board.columns - 1 or spot.y >= rules.board.rows - 1:
			return false
		if external_danger.has(spot):
			return false
		for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if rules.snake.cells.has(spot + offset):
				return false
	return true


func _overlaps_current_body(target: Vector2i) -> bool:
	var current: Array[Vector2i] = body_cells_at(cell)
	for spot: Vector2i in body_cells_at(target):
		if current.has(spot):
			return true
	return false
