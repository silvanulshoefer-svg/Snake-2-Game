class_name SnakeBombEnemy
extends "res://scripts/enemies/enemy_base.gd"
## Its telegraph and lethal blast share the exact same bounded cross of cells.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "bomb"


func _spawn_area(candidate: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [candidate]
	for distance in range(1, Balance.BOMB_BLAST_RADIUS + 1):
		for direction: Vector2i in CARDINALS:
			result.append(candidate + direction * distance)
	return result


func _activate(_rules) -> void:
	phase = "countdown"
	phase_left = Balance.BOMB_COUNTDOWN_SECONDS
	next_cell = cell


func _active_tick(delta: float, _rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	if phase == "countdown":
		phase = "explosion"
		phase_left = Balance.BOMB_EXPLOSION_SECONDS
	elif phase == "explosion":
		_hide("cooldown", Balance.BOMB_COOLDOWN_SECONDS)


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
