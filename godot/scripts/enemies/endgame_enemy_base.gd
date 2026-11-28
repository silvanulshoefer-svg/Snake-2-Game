class_name SnakeEndgameEnemyBase
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Only the new final normal rounds use this stronger, bounded escape search.

var _player_step_seconds: float = 0.12


func set_player_step_seconds(seconds: float) -> void:
	if is_finite(seconds) and seconds > TIME_EPSILON_SECONDS:
		_player_step_seconds = seconds


func field_actor_reserves(at: Vector2i) -> bool:
	# Arsonist and gravity core have only a body, planned body and field cells.
	if cell != NO_CELL and Rect2i(cell, footprint_size_for_heading()).has_point(at): return true
	if next_cell != NO_CELL and Rect2i(next_cell, footprint_size_for_heading(_heading_for_target(next_cell))).has_point(at): return true
	for field in effects:
		if field.cell == at: return true
	return false


func _spawn_is_safe(candidate: Vector2i, rules) -> bool:
	return _spawn_area_is_available(candidate, rules) and _safe_new_hazard(body_cells_at(candidate), rules, false)


func _spawn_area_is_available(candidate: Vector2i, rules) -> bool:
	return super._spawn_is_safe(candidate, rules)


func _try_spawn(rules) -> void:
	# Cheap full-board filtering comes before a bounded number of complete
	# escape searches, rather than copying long bodies for every grid anchor.
	var candidates := _spawn_candidates(rules)
	for attempt in range(Balance.ENDGAME_PLACEMENT_ATTEMPTS):
		if candidates.is_empty():
			break
		var index: int = _random.randi_range(0, candidates.size() - 1)
		var candidate: Vector2i = candidates[index]
		candidates.remove_at(index)
		if not _safe_new_hazard(body_cells_at(candidate), rules, false):
			continue
		cell = candidate
		_last_spawn = cell
		next_cell = cell
		phase = "warning"
		phase_left = Balance.SPAWN_WARNING_SECONDS
		_after_spawn(rules)
		return
	_hide("waiting", Balance.SPAWN_RETRY_SECONDS)


func _safe_new_hazard(proposed: Array[Vector2i], rules, keep_body: bool = true) -> bool:
	var hazards: Array[Vector2i] = []
	if keep_body and body_is_lethal():
		hazards.assign(body_cells_at(cell))
	# Include pending fire as well as active fire, so independent warned patches
	# cannot each pass a local check and then collectively close the last route.
	for effect: Dictionary in effects:
		if effect.get("kind", "") == "fire":
			_append_unique(hazards, effect["cell"])
	for spot: Vector2i in _extra_safety_hazards():
		_append_unique(hazards, spot)
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or rules.snake.cells.has(spot):
			return false
		_append_unique(hazards, spot)
	return _has_escape_with(hazards, rules)


func _extra_safety_hazards() -> Array[Vector2i]:
	return []


func _has_escape_with(hazards: Array[Vector2i], rules) -> bool:
	if rules.snake.cells.is_empty():
		return false
	var blocked: Dictionary = {}
	for spot: Vector2i in hazards:
		blocked[spot] = true
	for spot: Vector2i in external_danger:
		blocked[spot] = true
	var budget: Array[int] = [Balance.ENDGAME_ESCAPE_SEARCH_LIMIT]
	var horizon: int = Balance.ENDGAME_ESCAPE_STEPS
	if enemy_id == "arsonist":
		# The player must be able to keep travelling for the complete duration,
		# not merely survive the first turn in a slowly closing fire enclosure.
		var lifetime: float = Balance.ARSONIST_WARNING_SECONDS + Balance.ARSONIST_FIELD_SECONDS
		for effect: Dictionary in effects:
			var remaining: float = float(effect.get("remaining", 0.0))
			if effect.get("phase", "") == "warning":
				remaining += float(effect.get("duration", Balance.ARSONIST_FIELD_SECONDS))
			lifetime = maxf(lifetime, remaining)
		horizon = maxi(horizon, ceili(lifetime / _player_step_seconds))
	return _search_escape(rules.snake.cells, rules.snake.direction, horizon,
		blocked, rules.food, false, rules, budget, rules.queued_turns(), 0)


func _earliest_boundary(current: float, candidate: float) -> float:
	if candidate <= 0.0:
		return current
	return candidate if current <= 0.0 else minf(current, candidate)
