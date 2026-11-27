class_name SnakeBombEnemy
extends "res://scripts/enemies/enemy_base.gd"
## A two-cell-square body surrounded by one announced ring; edges clip the blast.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "bomb"
	body_size = Vector2i(2, 2)


func _try_spawn(rules) -> void:
	var blocked: Dictionary = {}
	for spot in rules.snake.cells: blocked[spot] = true
	for spot in external_reserved: blocked[spot] = true
	blocked[rules.food] = true
	var head: Vector2i = rules.snake.head
	var clearance := Balance.SAFE_HEAD_DISTANCE - 1
	for dy in range(-clearance, clearance + 1):
		for dx in range(-clearance + absi(dy), clearance - absi(dy) + 1):
			blocked[head + Vector2i(dx, dy)] = true
	for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
		blocked[head + rules.snake.direction * distance] = true
	var candidates: Array[Vector2i] = []
	var margin := Balance.BOMB_BLAST_MARGIN
	for y in range(_board_size.y - body_size.y + 1):
		for x in range(_board_size.x - body_size.x + 1):
			var anchor := Vector2i(x, y)
			if anchor == _last_spawn: continue
			var blast := Rect2i(anchor - Vector2i.ONE * margin, body_size + Vector2i.ONE * margin * 2)
			if not _blast_intersects(blast, blocked): candidates.append(anchor)
	if candidates.is_empty():
		_hide("waiting", Balance.SPAWN_RETRY_SECONDS)
		return
	cell = candidates[_random.randi_range(0, candidates.size() - 1)]
	_last_spawn = cell
	next_cell = cell
	phase = "warning"
	phase_left = Balance.SPAWN_WARNING_SECONDS + warning_bonus
	_after_spawn(rules)


func _blast_intersects(blast: Rect2i, blocked: Dictionary) -> bool:
	for y in range(maxi(0, blast.position.y), mini(_board_size.y, blast.end.y)):
		for x in range(maxi(0, blast.position.x), mini(_board_size.x, blast.end.x)):
			if blocked.has(Vector2i(x, y)): return true
	return false


func _spawn_area(candidate: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if candidate == NO_CELL:
		return result
	for y in range(-Balance.BOMB_BLAST_MARGIN, body_size.y + Balance.BOMB_BLAST_MARGIN):
		for x in range(-Balance.BOMB_BLAST_MARGIN, body_size.x + Balance.BOMB_BLAST_MARGIN):
			var spot: Vector2i = candidate + Vector2i(x, y)
			if _board_size != Vector2i.ZERO and (spot.x < 0 or spot.y < 0 or spot.x >= _board_size.x or spot.y >= _board_size.y):
				continue
			result.append(spot)
	return result


func _activate(_rules) -> void:
	phase = "countdown"
	phase_left = (Balance.BOMB_COUNTDOWN_SECONDS + warning_bonus)
	next_cell = cell


func _active_tick(delta: float, _rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	if phase == "countdown":
		phase = "explosion"
		phase_left = Balance.BOMB_EXPLOSION_SECONDS
	elif phase == "explosion":
		_hide("cooldown", attack_seconds(Balance.BOMB_COOLDOWN_SECONDS))


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["urgent"] = phase == "countdown" and phase_left <= Balance.BOMB_URGENT_SECONDS
	return result


func warning_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if (phase == "warning" or phase == "countdown") and cell != NO_CELL:
		result.assign(_spawn_area(cell))
	return result


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase == "explosion" and cell != NO_CELL:
		result.assign(_spawn_area(cell))
	return result
