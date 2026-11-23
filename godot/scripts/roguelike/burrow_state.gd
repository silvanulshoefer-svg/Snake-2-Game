extends RefCounted
## Run-round ability state and depth history. Positions, input and collisions
## remain in SnakeRules. Every following segment inherits its predecessor's depth.
const TIMED_SECONDS: float = 5.0
const DISTANCE_BY_LEVEL: Array[int] = [0, 3, 5, 8, 0]
const USES_BY_LEVEL: Array[int] = [0, 2, 2, 3, 3]
const MAX_HOLES: int = 6
const HOLE_CLOSE_SECONDS: float = 0.40
const EPSILON: float = 0.000000001
var level: int = 0
var available: bool = false
var active: bool = false
var remaining_cells: int = 0
var remaining_seconds: float = 0.0
var remaining_uses: int = 0
var max_uses: int = 0
var bonus_uses: int = 0
var distance_multiplier: float = 1.0
var depths: Array[bool] = []
var previous_depths: Array[bool] = []
var holes: Array[Dictionary] = []
var _versions: Array[int] = []
var _version: int = 0


func reset(new_level: int = 0, length: int = 0) -> void:
	level = clampi(new_level, 0, 4)
	max_uses = USES_BY_LEVEL[level] + (bonus_uses if level > 0 else 0)
	remaining_uses = max_uses
	available = remaining_uses > 0
	active = false
	remaining_cells = 0
	remaining_seconds = 0.0
	depths.clear()
	_versions.clear()
	_version = 0
	holes.clear()
	_ensure_length(length)
	previous_depths.assign(depths)


func configure(new_level: int, length: int) -> void:
	var used: int = max_uses - remaining_uses
	level = clampi(new_level, 0, 4)
	max_uses = USES_BY_LEVEL[level] + (bonus_uses if level > 0 else 0)
	remaining_uses = maxi(0, max_uses - used)
	available = remaining_uses > 0 and not active
	_ensure_length(length)


func _ensure_length(length: int) -> void:
	depths.resize(maxi(0, length))
	_versions.resize(maxi(0, length))
	previous_depths.resize(maxi(0, length))


func activate(cells: Array[Vector2i]) -> bool:
	if not available or active or remaining_uses <= 0 or cells.is_empty(): return false
	_ensure_length(cells.size())
	previous_depths.assign(depths)
	available = false
	remaining_uses -= 1
	active = true
	remaining_cells = roundi(DISTANCE_BY_LEVEL[level] * distance_multiplier)
	remaining_seconds = TIMED_SECONDS if level == 4 else 0.0
	_version += 1
	depths[0] = true
	_versions[0] = _version
	_open_hole(cells[0], true)
	return true


func after_move(previous: Array[Vector2i], cells: Array[Vector2i]) -> bool:
	# Call only after an actual accepted grid move, not a shield-cancelled step.
	_ensure_length(previous.size())
	previous_depths.assign(depths)
	var old_depths: Array[bool] = depths.duplicate()
	var old_versions: Array[int] = _versions.duplicate()
	var emerged: bool = false
	if active and level < 4:
		remaining_cells = maxi(0, remaining_cells - 1)
		if remaining_cells == 0:
			_emerge(cells[0])
			emerged = true
	depths.resize(cells.size())
	_versions.resize(cells.size())
	for index in range(cells.size() - 1, 0, -1):
		var source: int = mini(index - 1, old_depths.size() - 1)
		depths[index] = old_depths[source]
		_versions[index] = old_versions[source]
	if not cells.is_empty():
		depths[0] = active
		_versions[0] = _version
	_update_open_holes()
	return emerged


func advance_time(seconds: float, cells: Array[Vector2i]) -> bool:
	if not is_finite(seconds) or seconds <= 0.0: return false
	for index in range(holes.size() - 1, -1, -1):
		holes[index].age += seconds
		if not bool(holes[index].open):
			holes[index].closing_age += seconds
			if float(holes[index].closing_age) >= HOLE_CLOSE_SECONDS:
				holes.remove_at(index)
	if not active or level != 4: return false
	remaining_seconds = maxf(0.0, remaining_seconds - seconds)
	if remaining_seconds > EPSILON: return false
	remaining_seconds = 0.0
	previous_depths.assign(depths)
	_emerge(cells[0])
	if not depths.is_empty():
		depths[0] = false
		_versions[0] = _version
	_update_open_holes()
	return true


func _emerge(cell: Vector2i) -> void:
	active = false
	available = remaining_uses > 0
	remaining_cells = 0
	remaining_seconds = 0.0
	_version += 1
	_open_hole(cell, false)


func _open_hole(cell: Vector2i, entering: bool) -> void:
	holes.append({"cell": cell, "entering": entering, "open": true,
		"age": 0.0, "closing_age": 0.0, "version": _version})
	if holes.size() > MAX_HOLES: holes.pop_front()
	_update_open_holes()


func _update_open_holes() -> void:
	for hole in holes:
		if not bool(hole.open): continue
		var passed: bool = true
		for version in _versions:
			if version < int(hole.version):
				passed = false
				break
		if passed:
			hole.open = false
			hole.closing_age = 0.0


func next_boundary() -> float:
	return remaining_seconds if active and level == 4 and remaining_seconds > EPSILON else INF


func restore_depth_pose(restored: Array[bool], cells: Array[Vector2i]) -> void:
	# Rewind restores physical depth only, never spent uses or elapsed budgets.
	# An expired dig cannot be resurrected by restoring an old position.
	var keep_active: bool = active and not restored.is_empty() and restored[0]
	if active and not keep_active: _emerge(cells[0])
	active = keep_active
	depths.assign(restored)
	_ensure_length(cells.size())
	if not depths.is_empty(): depths[0] = keep_active
	previous_depths.assign(depths)
	_version += 1
	_versions.fill(_version)
	available = remaining_uses > 0 and not active
	_update_open_holes()


func snapshot() -> Dictionary:
	return {"level": level, "available": available, "active": active,
		"remaining_cells": remaining_cells, "remaining_seconds": remaining_seconds,
		"remaining_uses": remaining_uses, "max_uses": max_uses,
		"depths": depths.duplicate(), "previous_depths": previous_depths.duplicate(),
		"holes": holes.duplicate(true)}


func hud_snapshot() -> Dictionary:
	return {"burrow_level": level, "burrow_available": available, "burrow_active": active,
		"burrow_remaining_cells": remaining_cells, "burrow_remaining_seconds": remaining_seconds,
		"burrow_remaining_uses": remaining_uses, "burrow_max_uses": max_uses}
