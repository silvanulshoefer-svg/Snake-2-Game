extends RefCounted
## A bounded, presentation-only history of committed raster poses. Just like
## SnakeBoardView, this interpolates previous -> current; never current -> plan.
## Model clocks correct sub-frame overshoot without inventing a movement tick.

const MAX_TRACKS := 128
const TURN_SECONDS := 0.16
const EPSILON := 0.000000001

var paused: bool = false
var tracks: Dictionary = {}
var _anonymous_projectiles: Dictionary = {}
var _next_projectile_id: int = 1


func clear() -> void:
	tracks.clear()
	_anonymous_projectiles.clear()
	_next_projectile_id = 1


func advance(delta: float) -> void:
	if paused or not is_finite(delta) or delta <= 0.0:
		return
	for track in tracks.values():
		# Production snapshots carry exact model time. Advancing those here as
		# well would add a whole rendered frame to their logical clock.
		if not bool(track.clocked):
			_age(track, delta)


func synchronize(sources: Array[Dictionary]) -> void:
	if paused:
		return
	var seen: Dictionary = {}
	var owners: Dictionary = {}
	for source in sources:
		var key: String = String(source.get("key", ""))
		if key.is_empty():
			continue
		seen[key] = true
		owners[String(source.get("owner", key))] = true
		_update(key, source)
	for key in tracks.keys():
		if not seen.has(key):
			tracks.erase(key)
	for owner in _anonymous_projectiles.keys():
		if not owners.has(owner):
			_anonymous_projectiles.erase(owner)


func _update(key: String, source: Dictionary) -> void:
	var target: Vector2 = source.center
	var rect: Rect2 = source.rect
	var angle: float = float(source.get("angle", 0.0))
	var duration: float = maxf(EPSILON, float(source.get("duration", TURN_SECONDS)))
	var turn_duration: float = minf(float(source.get("turn_seconds", TURN_SECONDS)), duration)
	var clocked: bool = bool(source.get("clocked", false))
	var time: float = float(source.get("time", 0.0))
	if not is_finite(time): time = 0.0
	var cell: Vector2i = source.cell
	if not tracks.has(key):
		if tracks.size() >= MAX_TRACKS:
			return
		tracks[key] = _initial(source, target, rect, cell, angle, duration, time, clocked)
		return
	var track: Dictionary = tracks[key]
	var delta: float = maxf(0.0, time - float(track.time)) if clocked else 0.0
	if clocked:
		_age(track, delta)
	var old_cell: Vector2i = track.cell
	var displacement: Vector2i = cell - old_cell
	var adjacent: bool = maxi(absi(displacement.x), absi(displacement.y)) == 1 if bool(source.get("diagonal", false)) else absi(displacement.x) + absi(displacement.y) == 1
	var discontinuity: bool = time + EPSILON < float(track.time) or (cell != old_cell and (not adjacent or not bool(source.get("continuous", true))))
	if discontinuity:
		tracks[key] = _initial(source, target, rect, cell, angle, duration, time, clocked)
		return
	var pose_changed: bool = not target.is_equal_approx(track.to) or not rect.is_equal_approx(track.rect_to)
	if cell != old_cell or pose_changed:
		var old_pose: Dictionary = _sample(track)
		# A heading can rotate a rectangular footprint around the same anchor.
		# That is a committed pose change as well, even without a grid step.
		var amount: float = clampf(float(source.get("progress" if cell != old_cell else "pose_progress", 0.0)), 0.0, 1.0)
		track.from = old_pose.center
		track.to = target
		track.rect_from = old_pose.rect
		track.rect_to = rect
		track.duration = duration
		track.age = amount * duration
		track.angle_from = old_pose.angle
		track.angle_to = angle
		track.turn_duration = turn_duration
		track.turn_age = amount * duration
		track.cell = cell
	elif clocked and bool(source.get("rescale", false)) and not is_equal_approx(duration, float(track.duration)):
		# Boss and shadow phase/speed adjustments preserve their normalized
		# existing edge progress instead of restarting an animation.
		var fraction: float = clampf(float(track.age) / float(track.duration), 0.0, 1.0)
		track.duration = duration
		track.age = fraction * duration
	if not is_equal_approx(angle, float(track.angle_to)):
		track.angle_from = float(_sample(track).angle)
		track.angle_to = angle
		track.turn_age = 0.0
		track.turn_duration = turn_duration
	track.time = time
	track.clocked = clocked


func _initial(source: Dictionary, center: Vector2, rect: Rect2, cell: Vector2i,
		angle: float, duration: float, time: float, clocked: bool) -> Dictionary:
	return {"from": center, "to": center, "rect_from": rect, "rect_to": rect,
		"cell": cell, "angle_from": angle, "angle_to": angle,
		"age": duration, "duration": duration, "turn_age": TURN_SECONDS,
		"turn_duration": minf(TURN_SECONDS, duration), "time": time,
		"clocked": clocked, "owner": String(source.get("owner", ""))}


func _age(track: Dictionary, delta: float) -> void:
	track.age = minf(float(track.duration), float(track.age) + delta)
	track.turn_age = minf(float(track.turn_duration), float(track.turn_age) + delta)


func sample(key: String) -> Dictionary:
	return _sample(tracks[key]) if tracks.has(key) else {}


func _sample(track: Dictionary) -> Dictionary:
	var amount: float = clampf(float(track.age) / float(track.duration), 0.0, 1.0)
	var turn: float = smoothstep(0.0, 1.0, clampf(float(track.turn_age) / float(track.turn_duration), 0.0, 1.0))
	var first: Rect2 = track.rect_from
	var last: Rect2 = track.rect_to
	return {"center": Vector2(track.from).lerp(track.to, amount),
		"rect": Rect2(first.position.lerp(last.position, amount), first.size.lerp(last.size, amount)),
		"angle": lerp_angle(float(track.angle_from), float(track.angle_to), turn), "progress": amount}


func projectile_keys(owner: String, units: Array, time: float, duration: float) -> Array[String]:
	## Hunter projectiles have no model IDs. Match their committed trajectories,
	## including removal/reordering, rather than borrowing their array indexes.
	var previous: Array = _anonymous_projectiles.get(owner, [])
	var used: Dictionary = {}
	var matches: Dictionary = {}
	var candidates: Array[Dictionary] = []
	var current: Array[Dictionary] = []
	var result: Array[String] = []
	for unit_index in range(units.size()):
		var unit: Dictionary = units[unit_index]
		var cell: Vector2i = unit.get("cell", Vector2i(-1, -1))
		var direction: Vector2i = unit.get("direction", Vector2i.RIGHT)
		for index in range(previous.size()):
			var candidate: Dictionary = previous[index]
			if candidate.direction != direction: continue
			var delta: float = maxf(0.0, time - float(candidate.time))
			var steps: int = maxi(0, floori((delta + duration - float(candidate.remaining) + EPSILON) / duration))
			var expected: Vector2i = candidate.cell + direction * steps
			if cell != expected and cell != candidate.cell: continue
			var error: float = float(absi(cell.x - expected.x) + absi(cell.y - expected.y))
			error += absf(float(unit.get("remaining", duration)) - (float(candidate.remaining) - delta + steps * duration)) * 0.01
			candidates.append({"unit": unit_index, "previous": index, "error": error})
	# Solve the strongest trajectory matches before considering any stationary
	# fallback. A new muzzle shot may occupy an older shot's previous cell.
	candidates.sort_custom(func(first: Dictionary, last: Dictionary): return float(first.error) < float(last.error))
	for candidate in candidates:
		if matches.has(candidate.unit) or used.has(candidate.previous): continue
		matches[candidate.unit] = candidate.previous
		used[candidate.previous] = true
	for unit_index in range(units.size()):
		var unit: Dictionary = units[unit_index]
		var cell: Vector2i = unit.get("cell", Vector2i(-1, -1))
		var direction: Vector2i = unit.get("direction", Vector2i.RIGHT)
		var selected: int = int(matches.get(unit_index, -1))
		var key: String
		if selected >= 0:
			key = String(previous[selected].key)
		else:
			key = "%s/projectile/%d" % [owner, _next_projectile_id]
			_next_projectile_id += 1
		result.append(key)
		current.append({"key": key, "cell": cell, "direction": direction,
			"remaining": float(unit.get("remaining", duration)), "time": time})
	_anonymous_projectiles[owner] = current
	return result


func diagnostic_snapshot() -> Dictionary:
	return {"paused": paused, "tracks": tracks.duplicate(true)}
