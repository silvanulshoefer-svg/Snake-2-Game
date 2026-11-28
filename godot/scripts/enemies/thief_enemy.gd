class_name SnakeThiefEnemy
extends "res://scripts/enemies/enemy_base.gd"
## Harmless competitor. Reports theft; never edits food, scores or wallets.

var _last_food: Vector2i = NO_CELL
var _claimed_food: Vector2i = NO_CELL


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "thief"


func start(rules) -> void:
	_last_food = NO_CELL
	_claimed_food = NO_CELL
	super.start(rules)


func _activate(rules) -> void:
	phase = "active"
	phase_left = movement_seconds(Balance.THIEF_STEP_SECONDS)
	next_cell = _plan_towards(rules.food, rules, false) if rules.food != NO_CELL else cell


func _active_tick(delta: float, rules, result: Dictionary) -> void:
	if rules.food != _last_food:
		_last_food = rules.food
		_claimed_food = NO_CELL
	if _countdown(delta):
		_move_planned(rules, false)
		next_cell = _plan_towards(rules.food, rules, false) if rules.food != NO_CELL else cell
		phase_left = movement_seconds(Balance.THIEF_STEP_SECONDS)
	if cell == rules.food and cell != NO_CELL and _claimed_food != rules.food:
		_claimed_food = rules.food
		result["food_stolen"] = true


func danger_cells() -> Array[Vector2i]:
	return []


func reserved_cells() -> Array[Vector2i]:
	# Reserving a planned destination would move a food target away before the
	# thief could reach it. Only its current/announced body occupies a cell.
	var result: Array[Vector2i] = []
	if cell != NO_CELL:
		result.assign(body_cells_at(cell))
	return result


func snapshot() -> Dictionary:
	var state := super.snapshot()
	state["move_seconds"] = movement_seconds(Balance.THIEF_STEP_SECONDS)
	return state
