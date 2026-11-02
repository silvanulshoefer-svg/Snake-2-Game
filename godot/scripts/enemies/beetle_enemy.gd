class_name SnakeBeetleEnemy
extends "res://scripts/enemies/enemy_base.gd"
## Cardinal patrol with announced turns after a short straight run.

var _steps_since_turn: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "beetle"
	body_size = Vector2i(2, 2)


func _after_spawn(rules) -> void:
	heading = CARDINALS[_random.randi_range(0, CARDINALS.size() - 1)]
	if extreme and not _spawn_is_safe(cell, rules):
		# A former square now rotates as 3x2/2x3. Its random facing must fit
		# the same complete footprint that was validated during placement.
		for direction: Vector2i in CARDINALS:
			heading = direction
			if _spawn_is_safe(cell, rules): break
	_steps_since_turn = 0


func _activate(rules) -> void:
	phase = "active"
	phase_left = movement_seconds(Balance.BEETLE_STEP_SECONDS)
	_plan(rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	var previous: Vector2i = cell
	_move_planned(rules)
	if cell != previous:
		_steps_since_turn += 1
	_plan(rules)
	phase_left = movement_seconds(Balance.BEETLE_STEP_SECONDS)


func _plan(rules) -> void:
	var directions: Array[Vector2i] = []
	var perpendicular := Vector2i(-heading.y, heading.x)
	if _steps_since_turn >= Balance.BEETLE_TURN_STEPS:
		if _random.randi_range(0, 1) == 1:
			perpendicular = -perpendicular
		directions.assign([perpendicular, -perpendicular, heading, -heading])
		_steps_since_turn = 0
	else:
		directions.assign([heading, -heading, perpendicular, -perpendicular])
	# Keep the visible body orientation until the announced step is committed.
	# Every candidate checks all four destination cells, including edge turns.
	for direction: Vector2i in directions:
		if _can_move(cell + direction, rules, true, direction):
			next_cell = cell + direction
			return
	next_cell = cell
