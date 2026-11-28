class_name SnakeElectricBeetleEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A mobile 2x2 body centered in a fully announced, clipped 6x6 pulse.

var partner_charging := false
var first_pulse_delay := 0.0
var _step_seconds := 0.0
var _attack_left: float = 0.0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "electric_beetle"
	body_size = Vector2i(2, 2)


func _activate(rules) -> void:
	phase = "active"
	_attack_left = attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS)
	_attack_left += first_pulse_delay
	first_pulse_delay = 0.0
	_plan_pursuit(rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if phase == "active":
		_attack_left = maxf(0.0, _attack_left - delta)
		if _attack_left <= TIME_EPSILON_SECONDS and partner_charging: _attack_left = 0.15
		if _attack_left <= TIME_EPSILON_SECONDS:
			attack_cells = _charge_ring(rules)
			next_cell = cell
			phase = "attack_warning"
			phase_left = (Balance.ELECTRIC_BEETLE_WARNING_SECONDS + warning_bonus)
			return
		if _countdown(delta):
			if next_cell != cell and _pursuit_edge_clear(next_cell, rules):
				heading = next_cell - cell
				cell = next_cell
			_plan_pursuit(rules)
	elif _countdown(delta):
		if phase == "attack_warning":
			# Every affected cell has been visible for the complete warning.
			phase = "attack_active"
			phase_left = Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS
		else:
			attack_cells.clear()
			phase = "active"
			_attack_left = attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS)
			_plan_pursuit(rules)


func _plan_pursuit(rules) -> void:
	next_cell = _pursuit_step(rules, true)
	_step_seconds = movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS) * maxf(1.0, Vector2(next_cell - cell).length())
	phase_left = _step_seconds


func _heading_for_target(target: Vector2i) -> Vector2i:
	var offset: Vector2i = target - cell
	return offset if offset.length_squared() in [1, 2] else heading


func _charge_ring(rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	# Include the body so the full warned area is exactly the later discharge.
	for y in range(cell.y - 2, cell.y + 4):
		for x in range(cell.x - 2, cell.x + 4):
			var spot := Vector2i(x, y)
			if rules.board.contains(spot):
				result.append(spot)
	return result


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.danger_cells()
	if phase == "attack_active":
		for spot: Vector2i in attack_cells:
			_append_unique(result, spot)
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["attack_cells"] = attack_cells.duplicate()
	if phase == "active":
		result["move_seconds"] = _step_seconds
		result["move_progress"] = clampf(1.0 - phase_left / maxf(_step_seconds, 0.000001), 0.0, 1.0)
		result["phase_left"] = minf(float(result["phase_left"]), _attack_left)
	return result
