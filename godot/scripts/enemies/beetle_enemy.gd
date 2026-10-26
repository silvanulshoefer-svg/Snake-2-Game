class_name SnakeBeetleEnemy
extends "res://scripts/enemies/enemy_base.gd"
## Cardinal patrol with announced turns after a short straight run.

var _steps_since_turn: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "beetle"


func _after_spawn(_rules) -> void:
	heading = CARDINALS[_random.randi_range(0, CARDINALS.size() - 1)]
	_steps_since_turn = 0


func _activate(rules) -> void:
	phase = "active"
	phase_left = Balance.BEETLE_STEP_SECONDS
	_plan(rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	var previous: Vector2i = cell
	_move_planned(rules)
	if cell != previous:
		_steps_since_turn += 1
	_plan(rules)
	phase_left = Balance.BEETLE_STEP_SECONDS


func _plan(rules) -> void:
	if _steps_since_turn >= Balance.BEETLE_TURN_STEPS:
		var perpendicular := Vector2i(-heading.y, heading.x)
		if _random.randi_range(0, 1) == 1:
			perpendicular = -perpendicular
		for direction: Vector2i in [perpendicular, -perpendicular]:
			if _can_move(cell + direction, rules):
				heading = direction
				break
		_steps_since_turn = 0
	if not rules.board.contains(cell + heading):
		heading = -heading
	next_cell = cell + heading
