class_name SnakeBombEnemy
extends "res://scripts/enemies/enemy_base.gd"
## A two-cell-square body surrounded by one announced ring; edges clip the blast.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "bomb"
	body_size = Vector2i(2, 2)


func _spawn_candidates(rules) -> Array[Vector2i]:
	var body := Difficulty.cells(Vector2i.ZERO, body_size)
	return _placement_candidates(rules, body, _last_spawn, [], 0, Balance.BOMB_BLAST_MARGIN)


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
