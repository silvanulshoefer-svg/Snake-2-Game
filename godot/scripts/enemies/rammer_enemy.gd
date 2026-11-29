class_name SnakeRammerEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Locks one 3x2/2x3 sweep before warning. Every charged cell is simulated.

var charge_direction: Vector2i = Vector2i.RIGHT
var charge_steps_left: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "rammer"
	body_size = Vector2i(3, 2)


func _activate(_rules) -> void:
	phase = "active"
	phase_left = attack_seconds(Balance.RAMMER_IDLE_SECONDS)
	next_cell = cell
	charge_steps_left = 0


func _active_tick(delta: float, rules, result: Dictionary) -> void:
	if phase == "charging":
		_advance_charge(delta, rules, result)
		return
	if not _countdown(delta):
		return
	match phase:
		"active":
			_prepare_charge(rules)
		"attack_warning":
			# Rotation is part of the same announced footprint as the sweep.
			if not _charge_fits(body_cells_at(cell, charge_direction), rules):
				_finish_charge()
				return
			heading = charge_direction
			phase = "charging"
			phase_left = _charge_step_seconds()
			next_cell = cell + charge_direction
		"cooldown":
			phase = "active"
			phase_left = attack_seconds(Balance.RAMMER_IDLE_SECONDS)


func _prepare_charge(rules) -> void:
	var center := Vector2(cell) + (Vector2(footprint_size_for_heading()) - Vector2.ONE) * 0.5
	var aim := (Vector2(rules.snake.head) - center).normalized()
	var directions: Array[Vector2i] = [
		Vector2i.RIGHT, Vector2i(1, 1), Vector2i.DOWN, Vector2i(-1, 1),
		Vector2i.LEFT, Vector2i(-1, -1), Vector2i.UP, Vector2i(1, -1),
	]
	directions.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a).normalized().dot(aim) > Vector2(b).normalized().dot(aim))
	for direction: Vector2i in directions:
		if not _charge_fits(body_cells_at(cell, direction), rules):
			continue
		var proposed: Array[Vector2i] = body_cells_at(cell, direction)
		var steps: int = 0
		var max_steps := floori(Balance.RAMMER_CHARGE_CELLS / Vector2(direction).length())
		if fast_profile: max_steps *= 2
		for distance in range(1, max_steps + 1):
			var sweep := _step_sweep(cell + direction * (distance - 1), direction)
			if not _charge_fits(sweep, rules):
				break
			steps = distance
			for spot: Vector2i in sweep:
				_append_unique(proposed, spot)
		if steps == 0 or not _has_escape_with(proposed, rules):
			continue
		charge_direction = direction
		charge_steps_left = steps
		attack_axis = direction
		attack_cells = proposed
		phase = "attack_warning"
		phase_left = (Balance.RAMMER_WARNING_SECONDS + warning_bonus)
		next_cell = cell
		return
	# A board without a fair corridor is retried, never used to force a hop.
	phase = "active"
	phase_left = attack_seconds(Balance.RAMMER_IDLE_SECONDS)
	next_cell = cell


func _charge_step_seconds() -> float:
	return movement_seconds(Balance.RAMMER_CHARGE_STEP_SECONDS) * Vector2(charge_direction).length()


func _step_sweep(anchor: Vector2i, direction: Vector2i) -> Array[Vector2i]:
	var cells := body_cells_at(anchor + direction, direction)
	if direction.x != 0 and direction.y != 0:
		# A diagonal corner crosses both side tiles during the interval.
		for offset in [Vector2i(direction.x, 0), Vector2i(0, direction.y)]:
			for spot in body_cells_at(anchor + offset, direction):
				_append_unique(cells, spot)
	return cells


func _heading_for_target(target: Vector2i) -> Vector2i:
	return charge_direction if phase == "charging" and target != cell else super._heading_for_target(target)


func _charge_fits(cells: Array[Vector2i], rules) -> bool:
	for spot: Vector2i in cells:
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
	return true


func _advance_charge(delta: float, rules, result: Dictionary) -> void:
	if not _countdown(delta):
		return
	var target: Vector2i = cell + charge_direction
	var sweep := _step_sweep(cell, charge_direction)
	if charge_steps_left <= 0 or not _charge_fits(sweep, rules):
		_finish_charge()
		return
	cell = target
	heading = charge_direction
	charge_steps_left -= 1
	for spot in rules.enemy_contact_cells():
		if sweep.has(spot):
			result["lethal"] = true
			break
	if charge_steps_left <= 0:
		_finish_charge()
	else:
		phase_left = _charge_step_seconds()
		next_cell = cell + charge_direction


func _finish_charge() -> void:
	phase = "cooldown"
	phase_left = attack_seconds(Balance.RAMMER_RECOVERY_SECONDS)
	charge_steps_left = 0
	attack_cells.clear()
	next_cell = cell


func warning_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.warning_cells()
	if phase == "charging":
		for distance in range(1, charge_steps_left + 1):
			for spot: Vector2i in _step_sweep(cell + charge_direction * (distance - 1), charge_direction):
				_append_unique(result, spot)
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["attack_cells"] = attack_cells.duplicate()
	result["move_seconds"] = _charge_step_seconds()
	result["charge_direction"] = charge_direction
	result["charge_steps_left"] = charge_steps_left
	return result
