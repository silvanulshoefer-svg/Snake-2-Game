class_name SnakeLaserEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Alternating full-row/full-column telegraphs. Unsafe shots wait or cancel.

var _attack_retries: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "laser"


func _activate(_rules) -> void:
	phase = "active"
	phase_left = attack_seconds(Balance.LASER_COOLDOWN_SECONDS)
	attack_axis = Vector2i.RIGHT
	next_cell = cell


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	match phase:
		"active", "cooldown":
			attack_cells = _line(rules)
			_attack_retries = 0
			phase = "attack_warning"
			phase_left = (Balance.LASER_WARNING_SECONDS + warning_bonus)
		"attack_warning":
			if _safe_new_hazard(attack_cells, rules):
				phase = "attack_active"
				phase_left = Balance.LASER_ACTIVE_SECONDS
			elif _attack_retries < Balance.ADVANCED_MAX_ATTACK_RETRIES:
				_attack_retries += 1
				phase_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS
			else:
				_finish_attack()
		"attack_active":
			_finish_attack()


func _line(rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if attack_axis == Vector2i.RIGHT:
		for x in range(rules.board.columns):
			result.append(Vector2i(x, cell.y))
	else:
		for y in range(rules.board.rows):
			result.append(Vector2i(cell.x, y))
	return result


func _finish_attack() -> void:
	attack_cells.clear()
	attack_axis = Vector2i.DOWN if attack_axis == Vector2i.RIGHT else Vector2i.RIGHT
	phase = "cooldown"
	phase_left = attack_seconds(Balance.LASER_COOLDOWN_SECONDS)
