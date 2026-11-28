class_name SnakePoisonEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"

var mushrooms: Array[Dictionary] = []
var round_elapsed_seconds := 0.0
var colony_slots := Balance.POISON_COLONY_LIMIT


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "poison"


func start(rules) -> void:
	mushrooms.clear()
	round_elapsed_seconds = 0.0
	super.start(rules)


func set_round_elapsed_seconds(seconds: float) -> void:
	round_elapsed_seconds = seconds


func _activate(_rules) -> void:
	phase = "active"
	phase_left = 1.2
	next_cell = cell


func advance_time(delta: float, rules) -> Dictionary:
	var existing := mushrooms.size()
	var result := super.advance_time(delta, rules)
	if existing > 0 and is_finite(delta) and delta > 0.0:
		_tick_colony(_independent_delta(delta), rules, existing)
		result.lethal = hits_snake(rules.enemy_contact_cells())
	return result


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta): return
	var pressure := clampf(round_elapsed_seconds / 30.0, 0.0, 1.0)
	var limit := Balance.POISON_COLONY_LIMIT * (2 if fast_profile else 1)
	if not ability_defeated and colony_slots > 0 and mushrooms.size() < limit:
		_seed_mushroom(rules)
	phase_left = attack_seconds(lerpf(1.1, 0.34, pressure) / (2.0 if fast_profile else 1.0))


func _seed_mushroom(rules) -> void:
	for attempt in range(24):
		var offset := Vector2i(_random.randi_range(-6, 6), _random.randi_range(-6, 6))
		if offset.length_squared() < 9: continue
		var spot: Vector2i = rules.snake.head + offset
		if not _mushroom_cell_clear(spot, rules): continue
		if mushrooms.any(func(mushroom: Dictionary) -> bool: return mushroom.cell == spot): continue
		mushrooms.append({"cell": spot, "phase": "warning", "remaining": (Balance.POISON_SPAWN_WARNING + warning_bonus), "cloud": []})
		return


func _mushroom_cell_clear(spot: Vector2i, rules) -> bool:
	return rules.board.contains(spot) and not rules.snake.cells.has(spot) and not external_reserved.has(spot) and spot != cell and spot != rules.food


func _tick_colony(delta: float, rules, existing: int) -> void:
	for index in range(existing - 1, -1, -1):
		var mushroom := mushrooms[index]
		mushroom.remaining -= delta
		if mushroom.remaining > TIME_EPSILON_SECONDS: continue
		match mushroom.phase:
			"warning":
				if not _mushroom_cell_clear(mushroom.cell, rules):
					mushrooms.remove_at(index)
					continue
				mushroom.phase = "growing"
				mushroom.remaining = Balance.POISON_GROWTH_SECONDS
			"growing":
				var cloud: Array[Vector2i] = [mushroom.cell]
				for direction in CARDINALS:
					var spot: Vector2i = mushroom.cell + direction
					if rules.board.contains(spot) and not external_reserved.has(spot) and spot != cell and spot != rules.food:
						cloud.append(spot)
				if not _safe_new_hazard(cloud, rules):
					mushrooms.remove_at(index)
					continue
				mushroom.cloud = cloud
				mushroom.phase = "cloud_warning"
				mushroom.remaining = (Balance.POISON_CLOUD_WARNING + warning_bonus)
			"cloud_warning":
				for spot: Vector2i in mushroom.cloud:
					_add_field(spot, "poison", 0.0, Balance.POISON_FIELD_SECONDS, Balance.POISON_MAX_FIELDS * (4 if fast_profile else 2))
				mushrooms.remove_at(index)


func colony_boundary() -> float:
	var remaining := INF
	for mushroom in mushrooms:
		remaining = minf(remaining, mushroom.remaining)
	return remaining


func warning_cells() -> Array[Vector2i]:
	var result := super.warning_cells()
	for mushroom in mushrooms:
		if mushroom.phase == "warning": _append_unique(result, mushroom.cell)
		if mushroom.phase == "cloud_warning":
			for spot: Vector2i in mushroom.cloud: _append_unique(result, spot)
	return result


func reserved_cells() -> Array[Vector2i]:
	var result := super.reserved_cells()
	for mushroom in mushrooms:
		_append_unique(result, mushroom.cell)
		for spot: Vector2i in mushroom.cloud: _append_unique(result, spot)
	return result


func snapshot() -> Dictionary:
	var result := super.snapshot()
	for mushroom in mushrooms:
		var warning: bool = mushroom.phase == "warning"
		result.effect_cells.append({"cell": mushroom.cell, "kind": "mushroom",
			"phase": "warning" if warning else "active", "remaining": mushroom.remaining,
			"duration": Balance.POISON_SPAWN_WARNING + warning_bonus if warning else (
				Balance.POISON_CLOUD_WARNING + warning_bonus if mushroom.phase == "cloud_warning" else Balance.POISON_GROWTH_SECONDS)})
		if mushroom.phase == "cloud_warning":
			for spot: Vector2i in mushroom.cloud:
				result.effect_cells.append({"cell": spot, "kind": "poison", "phase": "warning",
					"remaining": mushroom.remaining, "duration": (Balance.POISON_CLOUD_WARNING + warning_bonus)})
	return result
