class_name SnakeChaserEnemy
extends "res://scripts/enemies/enemy_base.gd"
## One cardinal move toward a short prediction of the Snake's path.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "chaser"
	body_size = Vector2i(4, 2)


func _spawn_is_safe(candidate: Vector2i, rules) -> bool:
	if not super._spawn_is_safe(candidate, rules):
		return false
	# A 4x2 body on the bottommost anchor row can fit horizontally but can
	# never turn: even UP would put its rotated 2x4 body beyond the board.
	# Start only where one vertical turn fits. All later ordinary moves keep
	# this reachable area without changing the shared one-cell collision rules.
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		var fits: bool = true
		for spot: Vector2i in body_cells_at(candidate + direction, direction):
			if not rules.board.contains(spot):
				fits = false
				break
		if fits:
			return true
	return false


func _activate(rules) -> void:
	phase = "active"
	phase_left = movement_seconds(Balance.CHASER_STEP_SECONDS)
	next_cell = _plan_towards(_target_for(rules), rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	_move_planned(rules)
	next_cell = _plan_towards(_target_for(rules), rules)
	phase_left = movement_seconds(Balance.CHASER_STEP_SECONDS)


func _target_for(rules) -> Vector2i:
	if rules.enemy_lure != Vector2i(-1, -1): return rules.enemy_lure
	# Prediction changes the next plan, never the already announced move. A
	# bounded look-ahead keeps interception simple, cardinal and avoidable.
	var target: Vector2i = rules.snake.head
	for distance in range(1, Balance.CHASER_LOOKAHEAD_CELLS + 1):
		var candidate: Vector2i = rules.snake.head + rules.snake.direction * distance
		if not rules.board.contains(candidate):
			break
		target = candidate
	return target
