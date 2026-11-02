class_name SnakePoisonEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Bounded Manhattan rings, each with its own warning and finite active cloud.

var _ring_index: int = 1
var _attack_retries: int = 0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "poison"


func _activate(_rules) -> void:
	phase = "active"
	phase_left = attack_seconds(Balance.POISON_COOLDOWN_SECONDS)
	_ring_index = 1
	next_cell = cell


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta):
		return
	match phase:
		"active", "cooldown":
			_ring_index = 1
			_warn_ring(rules)
		"spreading":
			_warn_ring(rules)
		"attack_warning":
			if _safe_new_hazard(attack_cells, rules):
				for spot: Vector2i in attack_cells:
					_add_field(spot, "poison", 0.0, Balance.POISON_FIELD_SECONDS, Balance.POISON_MAX_FIELDS)
				_finish_ring()
			elif _attack_retries < Balance.ADVANCED_MAX_ATTACK_RETRIES:
				_attack_retries += 1
				phase_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS
			else:
				# Keep the safe already-active cloud; omit this blocked ring.
				_finish_ring()
		"attack_active":
			if effects.is_empty():
				phase = "cooldown"
				phase_left = attack_seconds(Balance.POISON_COOLDOWN_SECONDS)
			else:
				phase_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	if phase == "attack_warning":
		for spot: Vector2i in attack_cells:
			result["effect_cells"].append({"cell": spot, "kind": "poison", "phase": "warning",
				"remaining": phase_left, "duration": Balance.POISON_FIELD_SECONDS})
	result["poison_ring"] = _ring_index
	return result


func _warn_ring(rules) -> void:
	attack_cells.clear()
	for y in range(cell.y - _ring_index, cell.y + _ring_index + 1):
		for x in range(cell.x - _ring_index, cell.x + _ring_index + 1):
			var spot := Vector2i(x, y)
			if rules.board.contains(spot) and _manhattan(spot, cell) == _ring_index:
				attack_cells.append(spot)
	_attack_retries = 0
	phase = "attack_warning"
	phase_left = Balance.POISON_RING_WARNING_SECONDS


func _finish_ring() -> void:
	attack_cells.clear()
	_ring_index += 1
	if _ring_index <= Balance.POISON_RADIUS:
		phase = "spreading"
		phase_left = attack_seconds(Balance.POISON_RING_GAP_SECONDS)
	else:
		phase = "attack_active"
		phase_left = Balance.ADVANCED_ATTACK_RETRY_SECONDS
