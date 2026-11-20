extends RefCounted
## Bounded time forecast. Both sides are compared at the same future instant.
const Abilities = preload("res://scripts/powerups/active_ability_catalog.gd")
const HORIZON := 1.2
const CONTROL_HORIZON := 0.85
const MIN_LEAD := 0.04


static func player_path(rules, step: float, first_step: float, turn_delays: Array,
		underground: bool, portal: bool) -> Array[Dictionary]:
	var body: Array[Vector2i] = rules.snake.cells.duplicate()
	var depths: Array[bool] = []
	for i in range(body.size()):
		depths.append(i < rules.segment_underground.size() and rules.segment_underground[i])
	var pending: int = rules.pending_growth_count()
	var eaten: Dictionary = {}
	var queued: Array[Vector2i] = rules.queued_turns()
	var direction: Vector2i = rules.snake.direction
	var turn := 0
	var frames: Array[Dictionary] = []
	var at := 0.0
	while at <= HORIZON:
		var surface: Dictionary = {}
		for i in range(body.size()):
			if not depths[i]: surface[body[i]] = true
		frames.append({"at": at, "cells": surface})
		at = first_step if frames.size() == 1 else at + step
		if at > HORIZON: break
		if turn < queued.size() and at >= float(turn_delays[turn] if turn < turn_delays.size() else 0.0):
			direction = queued[turn]
			turn += 1
		var next: Vector2i = body[0] + direction
		if not rules.board.contains(next):
			if not portal:
				frames.append({"at": at, "cells": {}})
				break
			next = Vector2i(posmod(next.x, rules.board.columns), posmod(next.y, rules.board.rows))
		var food: bool = not underground and not eaten.has(next) and (
			(next == rules.food and not rules.food_in_flight) or rules.extra_at(next) >= 0)
		if food: eaten[next] = true
		var grows := pending > 0 or food
		var collision := body.find(next)
		if collision >= 0 and (grows or collision != body.size() - 1):
			frames.append({"at": at, "cells": {}})
			break
		body.push_front(next)
		depths.push_front(underground)
		if grows: pending = maxi(0, pending - 1)
		else:
			body.pop_back()
			depths.pop_back()
	return frames


static func choose(snapshot: Dictionary, frames: Array[Dictionary], head: Vector2i,
		ready: Dictionary, underground: bool, predator_remaining: float, slow_active: bool) -> String:
	var options: Dictionary = {}
	var shock_targets := 0
	for actor: Dictionary in snapshot.get("actors", []):
		var boss: bool = actor.enemy_id in ["machine_worm", "chaos_hydra"]
		var controlled: bool = actor.get("ability_frozen", false) or actor.get("ability_stunned", false)
		var speed: float = float(actor.get("ability_speed", 1.0))
		var first: float = float(actor.get("move_left", actor.get("body_phase_left", INF))) / maxf(speed, 0.001)
		var body: Array = actor.get("body_cells", [])
		var lethal: bool = bool(actor.body_lethal) if actor.has("body_lethal") else _intersects(body, _cell_set(actor.get("danger_cells", [])))
		var next_body: Array = actor.get("next_body_cells", [])
		var motion: Vector2i = Vector2i(actor.get("next_cell", actor.cell)) - Vector2i(actor.cell)
		if motion.length_squared() > 2: motion = Vector2i.ZERO
		var hit := _body_contact(frames, body, next_body, INF if controlled else first,
			(float(actor.get("forecast_step_seconds", INF)) / maxf(speed, 0.001)) if motion != Vector2i.ZERO else INF, motion)
		var moving_hit: float = hit if hit >= first and not controlled else INF
		var attack := INF
		for effect: Dictionary in actor.get("effect_cells", []):
			var phase: String = effect.get("phase", "")
			if phase != "warning" or String(effect.get("kind", "")).ends_with("summon"): continue
			var starts: float = float(effect.get("remaining", actor.get("body_phase_left", INF))) / maxf(float(actor.get("clock_speed", 1.0)), 0.001)
			if starts <= HORIZON:
				attack = minf(attack, _cell_contact(frames, effect.cell, starts, starts + float(effect.get("duration", 0.18))))
		if lethal and not boss and not controlled:
			shock_targets += int(_in_range(body, head, ready, Abilities.SHOCK))
			_control_options(options, ready, body, head, minf(moving_hit, attack), hit, underground, predator_remaining)
		if (boss or not controlled) and not slow_active:
			var slow_hit: float = minf(moving_hit if lethal and (boss or hit > predator_remaining) else INF, attack)
			_offer(options, ready, Abilities.SLOW, slow_hit, 3, HORIZON)
		for unit: Dictionary in actor.get("creatures", actor.get("summons", [])):
			if unit.get("phase") != "active" or unit.get("ability_frozen", false) or unit.get("ability_stunned", false): continue
			var cells: Array = unit.get("body_cells", [unit.cell])
			var next_cells: Array = unit.get("next_body_cells", [unit.get("next_cell", unit.cell)])
			var unit_first: float = float(unit.get("move_left", INF)) / maxf(float(unit.get("ability_speed", 1.0)), 0.001)
			var contact := _body_contact(frames, cells, next_cells, unit_first, INF, Vector2i.ZERO)
			shock_targets += int(_in_range(cells, head, ready, Abilities.SHOCK))
			_control_options(options, ready, cells, head, contact if contact >= unit_first else INF,
				contact, underground, predator_remaining)
			if not slow_active and contact >= unit_first and contact > predator_remaining:
				_offer(options, ready, Abilities.SLOW, contact, 3, HORIZON)
		for shot: Dictionary in actor.get("projectiles", []):
			var shot_hit := _projectile_contact(frames, shot, actor)
			if _in_range([shot.cell], head, ready, Abilities.SHOCK):
				_offer(options, ready, Abilities.SHOCK, shot_hit, 0, CONTROL_HORIZON)
			if not slow_active: _offer(options, ready, Abilities.SLOW, shot_hit, 3, HORIZON)
	if options.is_empty():
		return Abilities.SHOCK if shock_targets >= 2 and predator_remaining <= 0.0 else ""
	var best: String = ""
	for id: String in options:
		if best.is_empty() or options[id] < options[best]: best = id
	return best


static func _control_options(options: Dictionary, ready: Dictionary, body: Array, head: Vector2i,
		control_hit: float, body_hit: float, underground: bool, predator_remaining: float) -> void:
	if not underground and body_hit > predator_remaining and ready.has(Abilities.PREDATOR):
		_offer(options, ready, Abilities.PREDATOR, body_hit, 1, minf(HORIZON, float(ready[Abilities.PREDATOR].duration) - MIN_LEAD))
	if control_hit <= predator_remaining: return
	if _in_range(body, head, ready, Abilities.SHOCK):
		_offer(options, ready, Abilities.SHOCK, control_hit, 1, CONTROL_HORIZON)
	if _in_range(body, head, ready, Abilities.FROST):
		_offer(options, ready, Abilities.FROST, control_hit, 2, CONTROL_HORIZON)


static func _offer(options: Dictionary, ready: Dictionary, id: String, hit: float, priority: int, horizon: float) -> void:
	if not ready.has(id) or hit < MIN_LEAD or hit > horizon: return
	# Imminent independent hazards take precedence. For similar impact times,
	# prefer direct prevention over slowing.
	var score := floorf(hit / 0.2) * 4.0 + priority
	if score < float(options.get(id, INF)): options[id] = score


static func _body_contact(frames: Array[Dictionary], body: Array, next_body: Array,
		first: float, period: float, motion: Vector2i) -> float:
	for i in range(frames.size()):
		var frame := frames[i]
		var start := maxf(float(frame.at), MIN_LEAD)
		var end := float(frames[i + 1].at) if i + 1 < frames.size() else HORIZON
		if end <= start: continue
		if start < first and _intersects(body, frame.cells): return start
		if maxf(start, first) < minf(end, first + period) and _intersects(next_body if not next_body.is_empty() else body, frame.cells):
			return maxf(start, first)
		# Extrapolate at most one extra step from a concrete adjacent move.
		if motion != Vector2i.ZERO and maxf(start, first + period) < minf(end, first + 2.0 * period):
			for cell: Vector2i in next_body:
				if frame.cells.has(cell + motion): return maxf(start, first + period)
	return INF


static func _projectile_contact(frames: Array[Dictionary], shot: Dictionary, actor: Dictionary) -> float:
	var cell: Vector2i = shot.cell
	var direction: Vector2i = shot.get("direction", shot.get("heading", Vector2i.ZERO))
	var speed := maxf(float(actor.get("clock_speed", 1.0)), 0.001)
	var period := maxf(0.025, float(shot.get("duration", actor.get("projectile_step_seconds", 0.1))) / speed)
	var at := maxf(0.0, float(shot.get("remaining", period)) / speed)
	var hit := _cell_contact(frames, cell, 0.0, at)
	var route: Array = shot.get("path", [])
	var index: int = int(shot.get("path_index", -1)) + 1
	while at <= HORIZON and hit == INF:
		if not route.is_empty():
			if index >= route.size(): break
			cell = route[index]
		elif direction != Vector2i.ZERO: cell += direction
		else: break
		hit = _cell_contact(frames, cell, at, at + period)
		at += period
		index += 1
	return hit


static func _cell_contact(frames: Array[Dictionary], cell: Vector2i, start: float, end: float) -> float:
	for i in range(frames.size()):
		var at := maxf(MIN_LEAD, maxf(start, float(frames[i].at)))
		if at >= end: break
		var next := float(frames[i + 1].at) if i + 1 < frames.size() else HORIZON
		if at < minf(next, end) and frames[i].cells.has(cell): return at
	return INF


static func _cell_set(cells: Array) -> Dictionary:
	var result: Dictionary = {}
	for cell in cells: result[cell] = true
	return result


static func _intersects(cells: Array, exposed: Dictionary) -> bool:
	for cell in cells:
		if exposed.has(cell): return true
	return false


static func _in_range(cells: Array, head: Vector2i, ready: Dictionary, id: String) -> bool:
	if not ready.has(id): return false
	var radius: float = ready[id].radius
	for cell: Vector2i in cells:
		if Vector2(head - cell).length_squared() <= radius * radius: return true
	return false
