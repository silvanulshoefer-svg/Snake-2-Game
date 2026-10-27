class_name SnakeChaserEnemy
extends "res://scripts/enemies/enemy_base.gd"
## One announced cardinal move toward a short prediction of the Snake's path.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "chaser"
	body_size = Vector2i(4, 2)


func _activate(rules) -> void:
	phase = "active"
	phase_left = Balance.CHASER_STEP_SECONDS
	next_cell = _plan_towards(_target_for(rules), rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	_move_planned(rules)
	next_cell = _plan_towards(_target_for(rules), rules)
	phase_left = Balance.CHASER_STEP_SECONDS


func _target_for(rules) -> Vector2i:
	# Prediction changes the next plan, never the already announced move. A
	# bounded look-ahead keeps interception simple, cardinal and avoidable.
	var target: Vector2i = rules.snake.head
	for distance in range(1, Balance.CHASER_LOOKAHEAD_CELLS + 1):
		var candidate: Vector2i = rules.snake.head + rules.snake.direction * distance
		if not rules.board.contains(candidate):
			break
		target = candidate
	return target
