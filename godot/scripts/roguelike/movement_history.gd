extends RefCounted
## Bounded, actually travelled route. Restoring a pose never restores inventory,
## food, score, pending growth, enemies or clocks.
const MAX_STEPS: int = 8
const REVERSE_STEP_SECONDS: float = 0.07
const EPSILON: float = 0.000000001
var states: Array[Dictionary] = []
var rewinding: bool = false
var _route: Array[Vector2i] = []
var _depth_route: Array[bool] = []
var _tick: int = 0
var _rewind_path: Array[Dictionary] = []
var _rewind_elapsed: float = 0.0
var _rewind_index: int = 0


func reset(rules = null, burrow = null) -> void:
	states.clear()
	_route.clear()
	_depth_route.clear()
	_tick = 0
	rewinding = false
	_rewind_path.clear()
	_rewind_elapsed = 0.0
	_rewind_index = 0
	if rules != null:
		_route.assign(rules.snake.cells)
		for index in range(_route.size()):
			_depth_route.append(burrow != null and index < burrow.depths.size() and burrow.depths[index])
		_store(rules, burrow)


func record(rules, burrow) -> void:
	if rewinding: return
	if states.is_empty():
		reset(rules, burrow)
		return
	if states.back().cells == rules.snake.cells:
		# Shift activation and timed emergence can change depth without a step.
		states.pop_back()
		if not _depth_route.is_empty(): _depth_route[0] = burrow.active
		_store(rules, burrow)
		return
	_tick += 1
	_route.push_front(rules.snake.head)
	_depth_route.push_front(burrow.active)
	var bound: int = rules.board.columns * rules.board.rows + MAX_STEPS
	if _route.size() > bound:
		_route.resize(bound)
		_depth_route.resize(bound)
	_store(rules, burrow)


func _store(rules, burrow) -> void:
	var depths: Array[bool] = []
	for index in range(rules.snake.cells.size()):
		depths.append(burrow != null and index < burrow.depths.size() and burrow.depths[index])
	states.append({"tick": _tick, "cells": rules.snake.cells.duplicate(),
		"direction": rules.snake.direction, "depths": depths})
	if states.size() > MAX_STEPS + 1: states.pop_front()


func _pose(index: int, length: int) -> Dictionary:
	var state: Dictionary = states[index]
	var offset: int = _tick - int(state.tick)
	if offset + length > _route.size(): return {}
	var cells: Array[Vector2i] = []
	cells.assign(_route.slice(offset, offset + length))
	var depths: Array[bool] = []
	for segment in range(length):
		depths.append(bool(state.depths[segment]) if segment < state.depths.size() else _depth_route[offset + segment])
	var continuous_underground: bool = true
	for frame in range(index, states.size()):
		if states[frame].depths.is_empty() or not bool(states[frame].depths[0]): continuous_underground = false
	return {"cells": cells, "direction": state.direction, "depths": depths,
		"rewind_seconds": offset * REVERSE_STEP_SECONDS, "continuous_underground": continuous_underground}


func plan(distance: int, length: int, safe: Callable) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if rewinding or states.size() < 2: return result
	var wanted: int = maxi(0, states.size() - 1 - clampi(distance, 1, MAX_STEPS))
	# The requested destination is preferred; if blocked, inspect the saved
	# return route towards the present. Never invent an untravelled location.
	var selected: int = -1
	for index in range(wanted, states.size() - 1):
		var candidate: Dictionary = _pose(index, length)
		if not candidate.is_empty() and safe.call(candidate):
			selected = index
			break
	if selected < 0: return result
	# Every intermediate pose must retain the present length. Hazards during
	# playback are allowed; the controller protects only the replay interval.
	for index in range(states.size() - 2, selected - 1, -1):
		var pose: Dictionary = _pose(index, length)
		if pose.is_empty():
			result.clear()
			return result
		result.append(pose)
	return result


func begin(path: Array[Dictionary]) -> bool:
	if rewinding or path.is_empty(): return false
	_rewind_path = path.duplicate(true)
	_rewind_elapsed = 0.0
	_rewind_index = 0
	rewinding = true
	return true


func advance(seconds: float) -> Array[Dictionary]:
	var crossed: Array[Dictionary] = []
	if not rewinding or not is_finite(seconds) or seconds <= 0.0: return crossed
	_rewind_elapsed += seconds
	while rewinding and _rewind_elapsed + EPSILON >= REVERSE_STEP_SECONDS:
		_rewind_elapsed = maxf(0.0, _rewind_elapsed - REVERSE_STEP_SECONDS)
		crossed.append(_rewind_path[_rewind_index].duplicate(true))
		_rewind_index += 1
		if _rewind_index >= _rewind_path.size(): rewinding = false
	return crossed


func next_boundary() -> float:
	return maxf(EPSILON, REVERSE_STEP_SECONDS - _rewind_elapsed) if rewinding else INF


func progress() -> float:
	return clampf(_rewind_elapsed / REVERSE_STEP_SECONDS, 0.0, 1.0) if rewinding else 1.0


func next_pose() -> Dictionary:
	return _rewind_path[_rewind_index].duplicate(true) if rewinding else {}


func recent_poses(length: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(states.size() - 1, -1, -1):
		var pose: Dictionary = _pose(index, length)
		if not pose.is_empty(): result.append(pose)
	return result
