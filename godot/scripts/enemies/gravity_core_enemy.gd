class_name SnakeGravityCoreEnemy
extends "res://scripts/enemies/endgame_enemy_base.gd"
## A lethal 3x3 core; nonlethal, finite fields only affect the current head cell.

var _field_left: float = 0.0
var _relocate_left: float = 0.0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "gravity_core"
	body_size = Vector2i(3, 3)


func _activate(_rules) -> void:
	phase = "active"
	next_cell = cell
	teleport_target = NO_CELL
	_field_left = attack_seconds(Balance.GRAVITY_FIELD_INTERVAL_SECONDS)
	_relocate_left = movement_seconds(Balance.GRAVITY_RELOCATE_SECONDS)
	phase_left = minf(_field_left, _relocate_left)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if phase == "teleport_warning":
		if not _countdown(delta):
			return
		if teleport_target != NO_CELL and _relocation_is_safe(teleport_target, rules):
			cell = teleport_target
		# Fields belong to their original location. A relocation never carries
		# unannounced active gravity to its destination or leaves permanent zones.
		effects.clear()
		teleport_target = NO_CELL
		next_cell = cell
		phase = "active"
		_field_left = attack_seconds(Balance.GRAVITY_FIELD_INTERVAL_SECONDS)
		_relocate_left = movement_seconds(Balance.GRAVITY_RELOCATE_SECONDS)
		phase_left = minf(_field_left, _relocate_left)
		return
	_field_left = maxf(0.0, _field_left - delta)
	var movement_factor: float = float(ability_status.movement.get(ability_status.key_for(self), 1.0)) if ability_status != null else 1.0
	_relocate_left = maxf(0.0, _relocate_left - delta * movement_factor)
	if _relocate_left <= TIME_EPSILON_SECONDS:
		teleport_target = _choose_destination(rules)
		if teleport_target != NO_CELL:
			next_cell = teleport_target
			phase = "teleport_warning"
			phase_left = (Balance.GRAVITY_RELOCATE_WARNING_SECONDS + warning_bonus)
			return
		_relocate_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS
	if _field_left <= TIME_EPSILON_SECONDS:
		_warn_field(rules)
		_field_left = attack_seconds(Balance.GRAVITY_FIELD_INTERVAL_SECONDS)
	phase_left = minf(_field_left, _relocate_left)


func _warn_field(rules) -> void:
	# The interval exceeds warning+lifetime; no refreshing or stacking fields.
	if not effects.is_empty():
		return
	var center: Vector2i = cell + Vector2i.ONE
	var body: Array[Vector2i] = body_cells_at(cell)
	for y in range(center.y - Balance.GRAVITY_FIELD_RADIUS, center.y + Balance.GRAVITY_FIELD_RADIUS + 1):
		for x in range(center.x - Balance.GRAVITY_FIELD_RADIUS, center.x + Balance.GRAVITY_FIELD_RADIUS + 1):
			var spot := Vector2i(x, y)
			if rules.board.contains(spot) and not body.has(spot):
				effects.append({"cell": spot, "kind": "gravity", "phase": "warning",
					"remaining": (Balance.GRAVITY_WARNING_SECONDS + warning_bonus), "duration": Balance.GRAVITY_FIELD_SECONDS})


func _choose_destination(rules) -> Vector2i:
	var candidates: Array[Vector2i] = _relocation_candidates(rules)
	for attempt in range(Balance.ENDGAME_PLACEMENT_ATTEMPTS):
		if candidates.is_empty():
			break
		var index: int = _random.randi_range(0, candidates.size() - 1)
		var target: Vector2i = candidates[index]
		candidates.remove_at(index)
		if _safe_new_hazard(body_cells_at(target), rules, false):
			return target
	return NO_CELL


func _relocation_candidates(rules) -> Array[Vector2i]:
	# Mark unavailable 3x3 anchors once instead of allocating/checking two body
	# arrays for every board cell. This is the same placement filter as before;
	# the random candidate order and bounded escape searches remain unchanged.
	var columns: int = rules.board.columns
	var rows: int = rules.board.rows
	var anchor_columns: int = maxi(0, columns - body_size.x + 1)
	var anchor_rows: int = maxi(0, rows - body_size.y + 1)
	var unavailable := PackedByteArray()
	unavailable.resize(anchor_columns * anchor_rows)
	unavailable.fill(0)
	var blocked: Array[Vector2i] = rules.snake.cells.duplicate()
	blocked.append(rules.food)
	blocked.append_array(external_reserved)
	blocked.append_array(body_cells_at(cell))
	var head: Vector2i = rules.snake.head
	for dy in range(-Balance.SAFE_HEAD_DISTANCE + 1, Balance.SAFE_HEAD_DISTANCE):
		for dx in range(-Balance.SAFE_HEAD_DISTANCE + 1, Balance.SAFE_HEAD_DISTANCE):
			if absi(dx) + absi(dy) < Balance.SAFE_HEAD_DISTANCE:
				blocked.append(head + Vector2i(dx, dy))
	for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
		blocked.append(head + rules.snake.direction * distance)
	for spot: Vector2i in blocked:
		for y in range(maxi(0, spot.y - body_size.y + 1), mini(anchor_rows - 1, spot.y) + 1):
			for x in range(maxi(0, spot.x - body_size.x + 1), mini(anchor_columns - 1, spot.x) + 1):
				unavailable[y * anchor_columns + x] = 1
	var candidates: Array[Vector2i] = []
	for y in range(anchor_rows):
		for x in range(anchor_columns):
			if unavailable[y * anchor_columns + x] == 0:
				candidates.append(Vector2i(x, y))
	return candidates


func _relocation_is_safe(target: Vector2i, rules) -> bool:
	if target == cell or not _spawn_is_safe(target, rules):
		return false
	return not _overlaps_current_body(target)


func _overlaps_current_body(target: Vector2i) -> bool:
	var current: Array[Vector2i] = body_cells_at(cell)
	for spot: Vector2i in body_cells_at(target):
		if current.has(spot):
			return true
	return false


func status_at(head: Vector2i) -> Dictionary:
	for effect: Dictionary in effects:
		if effect.get("kind", "") == "gravity" and effect.get("phase", "") == "active" and effect.get("cell", NO_CELL) == head and float(effect.get("remaining", 0.0)) > 0.0:
			return {"gravity": true}
	return {"gravity": false}


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["gravity_field_radius"] = Balance.GRAVITY_FIELD_RADIUS
	if phase == "active":
		result["phase_left"] = _earliest_boundary(float(result["phase_left"]), minf(_field_left, _relocate_left))
	return result
