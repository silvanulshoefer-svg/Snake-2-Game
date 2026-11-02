class_name SnakeElectricBeetleEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A mobile 2x2 body centered in a fully announced, clipped 6x6 pulse.

var _steps: int = 0
var _attack_left: float = 0.0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "electric_beetle"
	body_size = Vector2i(2, 2)


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	_attack_left = attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS)
	phase_left = movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if phase == "active":
		_attack_left = maxf(0.0, _attack_left - delta)
		if _attack_left <= TIME_EPSILON_SECONDS:
			attack_cells = _charge_ring(rules)
			next_cell = cell
			phase = "attack_warning"
			phase_left = Balance.ELECTRIC_BEETLE_WARNING_SECONDS
			return
		if _countdown(delta):
			if _move_mobile(rules):
				_steps += 1
			next_cell = _plan_mobile(rules, _steps % Balance.ELECTRIC_BEETLE_TURN_STEPS == 0)
			phase_left = movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS)
	elif _countdown(delta):
		if phase == "attack_warning":
			# Every affected cell has been visible for the complete warning.
			phase = "attack_active"
			phase_left = Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS
		else:
			attack_cells.clear()
			phase = "active"
			_attack_left = attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS)
			phase_left = movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS)
			next_cell = _plan_mobile(rules, true)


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
		result["phase_left"] = minf(float(result["phase_left"]), _attack_left)
	return result
