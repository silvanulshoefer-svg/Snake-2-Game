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
			heading = charge_direction
			phase = "charging"
			phase_left = movement_seconds(Balance.RAMMER_CHARGE_STEP_SECONDS)
			next_cell = cell + charge_direction
		"cooldown":
			phase = "active"
			phase_left = attack_seconds(Balance.RAMMER_IDLE_SECONDS)


func _prepare_charge(rules) -> void:
	var difference: Vector2i = rules.snake.head - cell
	var preferred: Array[Vector2i] = []
	if absi(difference.x) >= absi(difference.y):
		if difference.x != 0:
			preferred.append(Vector2i(signi(difference.x), 0))
		if difference.y != 0:
			preferred.append(Vector2i(0, signi(difference.y)))
	else:
		if difference.y != 0:
			preferred.append(Vector2i(0, signi(difference.y)))
		if difference.x != 0:
			preferred.append(Vector2i(signi(difference.x), 0))
	for direction: Vector2i in CARDINALS:
		if not preferred.has(direction):
			preferred.append(direction)
	for direction: Vector2i in preferred:
		if not _charge_fits(cell, direction, rules):
			continue
		var proposed: Array[Vector2i] = body_cells_at(cell, direction)
		var steps: int = 0
		for distance in range(1, Balance.RAMMER_CHARGE_CELLS * (2 if fast_profile else 1) + 1):
			var target: Vector2i = cell + direction * distance
			if not _charge_fits(target, direction, rules):
				break
			steps = distance
			for spot: Vector2i in body_cells_at(target, direction):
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


func _charge_fits(anchor: Vector2i, direction: Vector2i, rules) -> bool:
	for spot: Vector2i in body_cells_at(anchor, direction):
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
	return true


func _advance_charge(delta: float, rules, result: Dictionary) -> void:
	if not _countdown(delta):
		return
	var target: Vector2i = cell + charge_direction
	if charge_steps_left <= 0 or not _charge_fits(target, charge_direction, rules):
		_finish_charge()
		return
	cell = target
	heading = charge_direction
	charge_steps_left -= 1
	if hits_snake(rules.enemy_contact_cells()):
		# Preserve the hit even when callers inspect an event after a phase change.
		result["lethal"] = true
	if charge_steps_left <= 0:
		_finish_charge()
	else:
		phase_left = movement_seconds(Balance.RAMMER_CHARGE_STEP_SECONDS)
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
			for spot: Vector2i in body_cells_at(cell + charge_direction * distance, charge_direction):
				_append_unique(result, spot)
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["attack_cells"] = attack_cells.duplicate()
	result["move_seconds"] = movement_seconds(Balance.RAMMER_CHARGE_STEP_SECONDS)
	result["charge_direction"] = charge_direction
	result["charge_steps_left"] = charge_steps_left
	return result
