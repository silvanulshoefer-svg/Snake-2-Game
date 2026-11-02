class_name SnakeSpiderEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## A two-cell-wide hunter with connected, temporary web patches.

var _steps: int = 0
var _snake_stopped: bool = false


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "spider"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	_snake_stopped = false
	super.start(rules)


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
	if not _countdown(delta):
		return
	var previous: Vector2i = cell
	if _move_mobile(rules):
		_steps += 1
		if _steps % Balance.WEB_DROP_STEPS == 0:
			_drop_web_patch(previous, rules)
	next_cell = _plan_mobile(rules, _steps % Balance.SPIDER_TURN_STEPS == 0)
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


func _drop_web_patch(previous: Vector2i, rules) -> void:
	# Two just-vacated rows/columns make a connected 2x2 patch behind the
	# moving body. Nothing is laid outside the board or directly under Snake.
	var candidates: Array[Vector2i] = []
	for spot: Vector2i in body_cells_at(previous - heading):
		if rules.board.contains(spot) and not rules.snake.cells.has(spot) and spot != rules.food and not external_reserved.has(spot):
			candidates.append(spot)
	# A Snake or reservation can cut the square. Keep its largest connected
	# component rather than leaving two detached diagonal single-cell webs.
	var largest: Array[Vector2i] = []
	while not candidates.is_empty():
		var connected: Array[Vector2i] = [candidates.pop_front()]
		var index: int = 0
		while index < connected.size():
			for direction: Vector2i in CARDINALS:
				var neighbor: Vector2i = connected[index] + direction
				if candidates.has(neighbor):
					candidates.erase(neighbor)
					connected.append(neighbor)
			index += 1
		if connected.size() > largest.size():
			largest = connected
	for spot: Vector2i in largest:
		_add_field(spot, "web", Balance.WEB_FIELD_WARNING_SECONDS,
			Balance.WEB_FIELD_SECONDS, Balance.WEB_MAX_FIELDS)
