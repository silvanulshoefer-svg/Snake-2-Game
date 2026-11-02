class_name SnakeFrostEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Fast announced cardinal movement; a finite, fading speed-up trail.

var _steps: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "frost"


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	phase_left = movement_seconds(Balance.FROST_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	var previous: Vector2i = cell
	if _move_mobile(rules):
		_steps += 1
		_add_field(previous, "frost", Balance.FROST_FIELD_WARNING_SECONDS,
			Balance.FROST_FIELD_SECONDS, Balance.FROST_MAX_FIELDS)
	next_cell = _plan_mobile(rules, _steps % Balance.FROST_TURN_STEPS == 0)
	phase_left = movement_seconds(Balance.FROST_STEP_SECONDS)
