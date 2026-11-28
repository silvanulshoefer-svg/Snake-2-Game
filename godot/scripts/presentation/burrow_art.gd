extends RefCounted
## Presentation only: bounded local colour sampling keeps one connected ribbon.
const Layout = preload("res://scripts/presentation/board_layout.gd")
const VIOLET := Color("bd8aff")
const DARK := Color("211b36")
const HOLE_FADE := 0.20
const TRANSITION_SECONDS := 0.14
const PATH_SPACING := 14.0


static func has_depth(state: Dictionary) -> bool:
	for key in ["depths", "previous_depths"]:
		for depth in state.get(key, []):
			if bool(depth): return true
	return false


static func segment_depths(state: Dictionary, count: int, alpha: float) -> PackedFloat32Array:
	var current: Array = state.get("depths", [])
	var previous: Array = state.get("previous_depths", current)
	var result := PackedFloat32Array()
	for i in range(count):
		var value: float = float(bool(current[i])) if i < current.size() else 0.0
		var before: float = float(bool(previous[i])) if i < previous.size() else value
		var amount: float = smoothstep(0.0, 1.0, alpha)
		# Shift and timed emergence can occur between grid steps. Their own
		# gameplay ages provide a short dissolve even when grid alpha is one.
		if i == 0 and not is_equal_approx(value, before):
			for hole in state.get("holes", []):
				if bool(hole.get("entering", false)) == (value > before) and float(hole.get("age", 1.0)) < TRANSITION_SECONDS:
					amount = minf(amount, smoothstep(0.0, TRANSITION_SECONDS, float(hole.age)))
		result.append(lerpf(before, value, amount))
	return result


static func _compact_profile(profile: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in profile:
		while result.size() >= 2:
			var a: Vector2 = result[-2]
			var b: Vector2 = result[-1]
			var expected: float = lerpf(a.y, point.y, inverse_lerp(a.x, point.x, b.x))
			if absf(expected - b.y) > 0.0001: break
			result.remove_at(result.size() - 1)
		result.append(point)
	return result


static func geometry_paths(paths: Array[PackedVector2Array], profile: PackedVector2Array) -> Array[PackedVector2Array]:
	# Retain the existing LOD everywhere except an actual depth transition.
	# A 240-cell body needs only a few extra rows at the tunnel entrance/exit.
	var result: Array[PackedVector2Array] = []
	var cursor: int = 1
	var distance: float = 0.0
	for path in paths:
		var output := PackedVector2Array()
		if path.is_empty():
			result.append(output)
			continue
		output.append(path[0])
		for i in range(1, path.size()):
			var length: float = path[i - 1].distance_to(path[i])
			while cursor + 1 < profile.size() and profile[cursor].x <= distance + length:
				if profile[cursor].x > distance + 0.001 and profile[cursor].x < distance + length - 0.001:
					output.append(path[i - 1].lerp(path[i], (profile[cursor].x - distance) / maxf(0.001, length)))
				cursor += 1
			output.append(path[i])
			distance += length
		result.append(output)
	return result


static func depth_profile(paths: Array[PackedVector2Array], positions: PackedVector2Array,
		depths: PackedFloat32Array) -> PackedVector2Array:
	# Walk the ordered body once. Nearby coils cannot steal the colour of a
	# different segment, and portal gaps contribute no board-spanning distance.
	var result := PackedVector2Array()
	if positions.is_empty(): return result
	var cursor: int = 0
	var distance: float = 0.0
	for path in paths:
		for i in range(path.size()):
			var point: Vector2 = path[i]
			if i > 0: distance += path[i - 1].distance_to(point)
			while cursor + 1 < positions.size() and positions[cursor + 1].distance_squared_to(point) < positions[cursor].distance_squared_to(point):
				cursor += 1
			var nearest: float = positions[cursor].distance_squared_to(point)
			var value: float = depths[cursor]
			for edge_index in [cursor - 1, cursor]:
				if edge_index < 0 or edge_index + 1 >= positions.size(): continue
				var edge: Vector2 = positions[edge_index + 1] - positions[edge_index]
				if edge.length_squared() > 2010.0 or edge.length_squared() < 0.001: continue
				var t: float = clampf((point - positions[edge_index]).dot(edge) / edge.length_squared(), 0.0, 1.0)
				var candidate: float = point.distance_squared_to(positions[edge_index] + edge * t)
				if candidate < nearest:
					nearest = candidate
					value = lerpf(depths[edge_index], depths[edge_index + 1], t)
			if not result.is_empty() and is_equal_approx(result[-1].x, distance):
				# Two seam endpoints share one arc distance. Their logical depth
				# follows the downstream segment rather than an unrelated screen edge.
				result[-1].y = value
			else: result.append(Vector2(distance, value))
	return _compact_profile(result)


static func detailed_path(path: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	if path.is_empty(): return result
	result.append(path[0])
	for i in range(1, path.size()):
		var count: int = maxi(1, ceili(path[i - 1].distance_to(path[i]) / PATH_SPACING))
		for part in range(1, count + 1):
			result.append(path[i - 1].lerp(path[i], float(part) / float(count)))
	return result


static func head_skin(skin: Dictionary, depth: float) -> Dictionary:
	if depth <= 0.001: return skin
	var result: Dictionary = skin.duplicate()
	for part in ["body", "head", "tail", "accent", "secondary", "shadow", "highlight"]:
		if result.has(part): result[part] = Color(result[part]).lerp(Color(DARK, 0.78), depth * 0.86)
	for part in ["outline", "rim"]:
		if result.has(part): result[part] = Color(result[part]).lerp(Color(VIOLET, 0.85), depth)
	return result


static func draw_holes(canvas: CanvasItem, state: Dictionary, world: String, seconds: float) -> void:
	var palette := {"classic": Color("8a91e8"), "garden": Color("b3a878"), "starlight": Color("b8a0ff"),
		"paper": Color("d5b098"), "dusk": Color("e2a180"), "lagoon": Color("80d5dd")}
	var accent: Color = palette.get(world, VIOLET)
	var holes: Array = state.get("holes", [])
	for i in range(mini(holes.size(), 6)):
		var hole: Dictionary = holes[i]
		var age: float = float(hole.get("age", 0.0))
		var openness: float = smoothstep(0.0, 0.12, age)
		if not bool(hole.get("open", false)):
			openness *= 1.0 - smoothstep(0.0, HOLE_FADE, float(hole.get("closing_age", 0.0)))
		if openness < 0.001: continue
		var center: Vector2 = Layout.cell_center(hole.cell)
		if age < .44 or not bool(hole.get("open", false)):
			var ink = preload("res://scripts/presentation/arcade_ink.gd")
			ink.stamp(canvas,center,47.*openness,ink.DUST,seconds,Color(accent,openness))
		canvas.draw_set_transform(center, -0.2, Vector2(1.0, 0.86) * openness)
		canvas.draw_ellipse(Vector2.ZERO, 17, 17, Color(accent, 0.15), true, -1.0, true)
		canvas.draw_ellipse(Vector2.ZERO, 14.5, 14.0, Color("090e1d"), true, -1.0, true)
		canvas.draw_arc(Vector2.ZERO, 15.5, 0.2, PI + 0.15, 24, Color(accent, 0.8), 1.7, true)
		canvas.draw_arc(Vector2.ZERO, 14.0, PI + 0.2, TAU + 0.1, 20, Color(VIOLET, 0.5), 1.0, true)
		canvas.draw_set_transform(Vector2.ZERO)
		var puff: float = clampf(age / 0.42, 0.0, 1.0)
		if puff < 1.0:
			for k in range(8):
				var angle: float = float(k) * TAU / 8 + i * 0.4
				var point: Vector2 = center + Vector2.from_angle(angle) * (8 + puff * 18)
				canvas.draw_circle(point, (1.0 - puff) * 1.8 + 0.3, Color(accent, (1.0 - puff) * 0.65), true, -1.0, true)


static func draw_trace(canvas: CanvasItem, positions: PackedVector2Array, depths: PackedFloat32Array, angle: float, seconds: float) -> void:
	# A fixed budget keeps long snakes from producing an unbounded particle trail.
	var stride: int = maxi(2, ceili(float(positions.size()) / 14.0))
	for i in range(0, positions.size(), stride):
		if depths[i] < 0.1: continue
		var point: Vector2 = positions[i] + Vector2(sin(seconds * 2.5 + i), cos(seconds * 2 + i)) * 3.0
		canvas.draw_circle(point, 0.8, Color(VIOLET, depths[i] * 0.45), true, -1.0, true)
	if positions.is_empty() or depths[0] < 0.05: return
	canvas.draw_set_transform(positions[0], angle)
	var ink := Color("e7cfff", depths[0] * 0.88)
	canvas.draw_polyline(PackedVector2Array([Vector2(0, -4), Vector2(6, 0), Vector2(0, 4)]), ink, 1.5, true)
	canvas.draw_set_transform(Vector2.ZERO)
