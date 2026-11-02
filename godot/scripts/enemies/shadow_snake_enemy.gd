class_name SnakeShadowSnakeEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A separate Snake model: consumes through events and never edits player rules.

var segments: Array[Vector2i] = []
var next_segments: Array[Vector2i] = []
var _step_seconds: float = Balance.SHADOW_DEFAULT_STEP_SECONDS * Balance.SHADOW_STEP_FACTOR
var _claimed_food: Vector2i = NO_CELL
var _player_step_seconds: float = Balance.SHADOW_DEFAULT_STEP_SECONDS


func configure_difficulty(id: String) -> void:
	var was_extreme: bool = extreme
	super.configure_difficulty(id)
	# This creature is already an articulated one-cell Snake. Extra initial
	# segments enlarge its real body without overlapping thickened turns.
	body_size = Vector2i.ONE
	if was_extreme != extreme: set_player_step_seconds(_player_step_seconds)


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "shadow_snake"


func start(rules) -> void:
	segments.clear()
	next_segments.clear()
	_claimed_food = NO_CELL
	super.start(rules)


func set_player_step_seconds(value: float) -> void:
	if not is_finite(value) or value <= 0.0:
		return
	_player_step_seconds = value
	var duration: float = movement_seconds(maxf(0.02, value * Balance.SHADOW_STEP_FACTOR))
	if phase == "active" and _step_seconds > 0.0:
		phase_left *= duration / _step_seconds
	_step_seconds = duration


func _initial_segments(anchor: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var length: int = roundi(Balance.SHADOW_START_LENGTH * 1.25) if extreme else Balance.SHADOW_START_LENGTH
	for index in range(length):
		result.append(anchor - heading * index)
	return result


func body_cells_at(anchor: Vector2i, _heading_override: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if anchor == NO_CELL:
		return result
	if segments.is_empty():
		return _initial_segments(anchor)
	if anchor == next_cell and next_cell != cell and not next_segments.is_empty():
		return next_segments.duplicate()
	for spot: Vector2i in segments:
		result.append(spot + anchor - cell)
	return result


func _after_spawn(_rules) -> void:
	segments = _initial_segments(cell)
	next_segments = segments.duplicate()


func _hide(next_phase: String, delay: float) -> void:
	segments.clear()
	next_segments.clear()
	super._hide(next_phase, delay)


func _activate(rules) -> void:
	phase = "active"
	phase_left = _step_seconds
	_plan_step(rules)


func _active_tick(delta: float, rules, result: Dictionary) -> void:
	if _claimed_food != NO_CELL and rules.food != _claimed_food:
		_claimed_food = NO_CELL
	if not _countdown(delta):
		return
	if next_cell != cell and next_cell != NO_CELL:
		var direction: Vector2i = next_cell - cell
		# Recheck the announced move against a newly occupied body or apple.
		var proposed: Array[Vector2i] = _candidate_segments(direction, rules)
		if not proposed.is_empty():
			var ate: bool = next_cell == rules.food and rules.food != NO_CELL and rules.food != _claimed_food
			segments = proposed
			heading = direction
			cell = segments[0]
			if ate:
				_claimed_food = rules.food
				result["food_stolen"] = true
	_plan_step(rules)
	phase_left = _step_seconds


func _candidate_segments(direction: Vector2i, rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if direction == -heading or not CARDINALS.has(direction) or segments.is_empty():
		return result
	var target: Vector2i = segments[0] + direction
	if not rules.board.contains(target) or rules.snake.cells.has(target) or external_reserved.has(target):
		return result
	result = segments.duplicate()
	var growing: bool = target == rules.food and rules.food != NO_CELL and rules.food != _claimed_food
	if not growing:
		result.pop_back()
	if result.has(target):
		result.clear()
		return result
	result.push_front(target)
	return result


func _plan_step(rules) -> void:
	var choices: Array[Vector2i] = [heading, Vector2i(-heading.y, heading.x), Vector2i(heading.y, -heading.x)]
	var selected: Array[Vector2i] = []
	var best_score: int = 2147483647
	var best_area: int = -1
	for direction: Vector2i in choices:
		var proposed: Array[Vector2i] = _candidate_segments(direction, rules)
		if proposed.is_empty():
			continue
		var route: Dictionary = _measure_route(proposed, rules)
		var distance: int = int(route["distance"])
		var area: int = int(route["area"])
		var score: int = distance if distance >= 0 else rules.board.columns * rules.board.rows + _manhattan(proposed[0], rules.food)
		# Prefer a route with room for the complete body over a short dead end.
		if area < proposed.size():
			score += rules.board.columns * rules.board.rows * 2
		if score < best_score or (score == best_score and area > best_area):
			selected = proposed
			best_score = score
			best_area = area
	if selected.is_empty():
		next_cell = cell
		next_segments = segments.duplicate()
	else:
		next_cell = selected[0]
		next_segments = selected


func _measure_route(proposed: Array[Vector2i], rules) -> Dictionary:
	var blocked: Dictionary = {}
	for index in range(1, proposed.size()):
		blocked[proposed[index]] = true
	for spot: Vector2i in rules.snake.cells:
		blocked[spot] = true
	for spot: Vector2i in external_reserved:
		blocked[spot] = true
	var frontier: Array[Vector2i] = [proposed[0]]
	var distances: Dictionary = {proposed[0]: 0}
	var index: int = 0
	while index < frontier.size():
		var current: Vector2i = frontier[index]
		index += 1
		for direction: Vector2i in CARDINALS:
			var target: Vector2i = current + direction
			if rules.board.contains(target) and not blocked.has(target) and not distances.has(target):
				distances[target] = int(distances[current]) + 1
				frontier.append(target)
	return {"distance": int(distances.get(rules.food, -1)), "area": frontier.size()}


func reserved_cells() -> Array[Vector2i]:
	# A food-seeking head must be allowed to reach its announced target. If
	# that future head were reserved, the controller would relocate the real
	# apple before it could be eaten. The complete current body stays reserved.
	return body_cells_at(cell)


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["segments"] = segments.duplicate()
	result["next_segments"] = next_segments.duplicate()
	result["step_seconds"] = _step_seconds
	return result
