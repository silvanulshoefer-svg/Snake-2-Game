extends RefCounted
## Independent three-segment helper. Searches only on logical movement ticks;
## real food ownership and rewards remain exclusively in SnakeRules/controller.
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const LENGTH: int = 3
const FADE_SECONDS: float = 0.35
var active: bool = false
var remaining: float = 0.0
var cells: Array[Vector2i] = []
var previous: Array[Vector2i] = []
var direction: Vector2i = Vector2i.RIGHT
var elapsed: float = 0.0
var step_seconds: float = 0.12
var fade: float = 0.0
var searches: int = 0


func reset() -> void:
	active = false
	remaining = 0.0
	cells.clear()
	previous.clear()
	elapsed = 0.0
	fade = 0.0
	searches = 0


func find_spawn(rules, danger: Array[Vector2i]) -> Array[Vector2i]:
	var blocked: Dictionary = _cell_set(danger)
	var empty: Array[Vector2i] = []
	var candidates: Array[Vector2i] = rules.board.free_cells(empty)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(rules.snake.head) < b.distance_squared_to(rules.snake.head))
	for head in candidates:
		if blocked.has(head): continue
		for heading in DIRECTIONS:
			var pose: Array[Vector2i] = [head, head - heading, head - heading * 2]
			if rules.board.contains(pose[2]) and not blocked.has(pose[1]) and not blocked.has(pose[2]): return pose
	return []


func start(pose: Array[Vector2i], duration: float, player_step: float, speed: float = 1.0) -> bool:
	if active or pose.size() != LENGTH or duration <= 0.0: return false
	cells.assign(pose)
	previous.assign(cells)
	direction = cells[0] - cells[1]
	remaining = duration
	step_seconds = player_step / maxf(speed, 0.01)
	elapsed = 0.0
	fade = 0.0
	active = true
	return true


func end() -> void:
	if not active: return
	active = false
	remaining = 0.0
	fade = FADE_SECONDS


func check_contact(danger: Array[Vector2i]) -> bool:
	if not active: return false
	for cell in cells:
		if cell in danger:
			end()
			return true
	return false


func advance(seconds: float, rules, danger: Array[Vector2i], max_steps: int = 2) -> Array[Dictionary]:
	var reached: Array[Dictionary] = []
	if not is_finite(seconds) or seconds <= 0.0: return reached
	if not active:
		fade = maxf(0.0, fade - seconds)
		return reached
	if check_contact(danger): return reached
	var live: float = minf(seconds, remaining)
	remaining = maxf(0.0, remaining - seconds)
	var budget: int = clampi(max_steps, 0, 2)
	elapsed += minf(live, step_seconds * float(budget))
	var iterations: int = 0
	while elapsed + 0.000000001 >= step_seconds and iterations < budget and active:
		elapsed = maxf(0.0, elapsed - step_seconds)
		iterations += 1
		var next: Vector2i = _next_cell(rules, danger)
		if next == Vector2i(-1, -1):
			# No safe move: retain the last valid pose; moving hazards can still
			# destroy the ghost, and its lifetime continues to run.
			previous.assign(cells)
			continue
		previous.assign(cells)
		direction = next - cells[0]
		cells.push_front(next)
		cells.pop_back()
		if not rules.food_in_flight and next == rules.food: reached.append({"cell": next, "generation": rules.food_generation})
		var extra: int = rules.extra_at(next)
		if extra >= 0: reached.append({"cell": next, "extra_id": rules.extra_food[extra].id})
	if remaining <= 0.000000001: end()
	return reached


func _cell_set(values: Array[Vector2i]) -> Dictionary:
	var result: Dictionary = {}
	for value in values: result[value] = true
	return result


func _next_cell(rules, danger: Array[Vector2i]) -> Vector2i:
	var blocked: Dictionary = _cell_set(danger)
	for index in range(cells.size() - 1): blocked[cells[index]] = true
	var target: Vector2i = Vector2i(-1, -1) if rules.food_in_flight else rules.food
	for apple in rules.extra_food:
		if not apple.claimed and (target == Vector2i(-1,-1) or Vector2(apple.cell-cells[0]).length_squared() < Vector2(target-cells[0]).length_squared()): target = apple.cell
	# BFS is bounded by the existing 480-cell board, never a render-frame task.
	searches += 1
	var frontier: Array[Vector2i] = [cells[0]]
	var parent: Dictionary = {cells[0]: cells[0]}
	var cursor: int = 0
	if rules.board.contains(target) and not blocked.has(target):
		while cursor < frontier.size():
			var here: Vector2i = frontier[cursor]
			cursor += 1
			if here == target:
				while parent[here] != cells[0] and parent[here] != here: here = parent[here]
				if here != cells[0]: return here
				break
			for heading in DIRECTIONS:
				var next: Vector2i = here + heading
				if rules.board.contains(next) and not blocked.has(next) and not parent.has(next):
					parent[next] = here
					frontier.append(next)
	# A deterministic safe continuation when food is reserved/unreachable.
	var preferred: Array[Vector2i] = [direction]
	for heading in DIRECTIONS:
		if heading not in preferred: preferred.append(heading)
	for heading in preferred:
		var next: Vector2i = cells[0] + heading
		if rules.board.contains(next) and not blocked.has(next): return next
	return Vector2i(-1, -1)


func snapshot() -> Dictionary:
	return {"active": active, "remaining": remaining, "cells": cells.duplicate(),
		"previous": previous.duplicate(), "direction": direction,
		"progress": clampf(elapsed / step_seconds, 0.0, 1.0),
		"fade": fade / FADE_SECONDS, "searches": searches}
