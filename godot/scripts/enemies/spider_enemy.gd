class_name SnakeSpiderEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A two-cell-wide hunter with connected, temporary web patches.

var _steps: int = 0
var _snake_stopped: bool = false
var _was_hunting := false


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "spider"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	_snake_stopped = false
	_was_hunting = false
	super.start(rules)


func snapshot() -> Dictionary:
	var result := super.snapshot()
	result["move_seconds"] = movement_seconds(Balance.SPIDER_STEP_SECONDS)
	result["hunting"] = _snake_stopped
	return result


func movement_seconds(seconds: float) -> float:
	return super(seconds) / (Difficulty.NORMAL_SPIDER_MOVEMENT if difficulty_id == "normal" else 1.0)


func web_flight_seconds() -> float:
	var speed: float = Difficulty.NORMAL_SPIDER_WEB_SPEED if difficulty_id == "normal" else 1.0
	return Balance.WEB_FIELD_WARNING_SECONDS / speed + warning_bonus


func set_snake_stopped(value: bool) -> void:
	# Only the controller's active-play status enables attacks on a stuck body.
	# No separate clock can keep this alive through pause or a round change.
	_snake_stopped = value


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	phase_left = movement_seconds(Balance.SPIDER_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if _snake_stopped != _was_hunting:
		_was_hunting = _snake_stopped
		next_cell = _pursuit_step(rules, false) if _snake_stopped else _plan_mobile(rules, true)
	if not _countdown(delta):
		return
	_move_mobile(rules)
	_steps += 1
	if _steps % Balance.WEB_SHOT_STEPS == 0:
		_shoot_web(rules)
	next_cell = _pursuit_step(rules, false) if _snake_stopped else _plan_mobile(rules, _steps % Balance.SPIDER_TURN_STEPS == 0)
	phase_left = movement_seconds(Balance.SPIDER_STEP_SECONDS)


func _mobile_target_is_safe(target: Vector2i, rules) -> bool:
	if not _snake_stopped:
		return super._mobile_target_is_safe(target, rules)
	# Every destination is still announced for the preceding step interval.
	# A trapped Snake cannot move away: the full spider footprint may now hit
	# its head OR any body segment instead of silently cancelling that attack.
	for spot: Vector2i in body_cells_at(target, _heading_for_target(target)):
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
	return target != NO_CELL


func _pursuit_destination_clear(target: Vector2i, rules, _direction: Vector2i) -> bool:
	return _mobile_target_is_safe(target, rules)


func _shoot_web(rules) -> void:
	var head: Vector2i = rules.snake.head
	var own := body_cells_at(cell)
	var web_cells := {}
	for effect: Dictionary in effects:
		web_cells[effect.cell] = true
	var best: Array[Vector2i] = []
	var best_score := INF
	# Test small connected squares near the head. The warning owns the selected
	# cells from this point on, including if the player steps into the patch.
	for y in range(-3, 3):
		for x in range(-3, 3):
			var anchor := head + Vector2i(x, y)
			var patch: Array[Vector2i] = [anchor, anchor + Vector2i.RIGHT, anchor + Vector2i.DOWN, anchor + Vector2i.ONE]
			var free := true
			for spot in patch:
				if not rules.board.contains(spot) or rules.snake.cells.has(spot) or own.has(spot) or external_reserved.has(spot) or spot == rules.food:
					free = false
					break
				if web_cells.has(spot):
					free = false
					break
			if not free: continue
			var offset := Vector2(anchor - head) + Vector2(0.5, 0.5)
			var score := offset.length_squared() - 0.65 * offset.dot(Vector2(rules.snake.direction)) + _random.randf() * 0.4
			if score < best_score:
				best = patch
				best_score = score
	var flight_seconds := web_flight_seconds()
	for spot in best:
		_add_field(spot, "web", flight_seconds, Balance.WEB_FIELD_SECONDS, Balance.WEB_MAX_FIELDS)
		# The projectile is decorative. Its landing uses the real patch timer.
		effects.back()["cast_cell"] = cell
		effects.back()["cast_seconds"] = flight_seconds
