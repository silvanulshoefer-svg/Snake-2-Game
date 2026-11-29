extends RefCounted
## Modular sprites follow a rounded version of the interpolated grid path.
## Distances stay in the original path parameter so corners cannot shift every plate behind them.

const ROOT := "res://assets/snake_modular/"
const PARTS := ["head", "armor", "joint", "tail"]
static var _sets: Dictionary = {}

var _armor := MultiMesh.new()
var _joints := MultiMesh.new()


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for batch in [_armor, _joints]:
		batch.transform_format = MultiMesh.TRANSFORM_2D
		batch.use_colors = true
		batch.mesh = quad


static func textures(world: String) -> Dictionary:
	if not _sets.has(world):
		var parts := {}
		for part in PARTS:
			var texture := load(ROOT + world + "/" + part + ".png") as Texture2D
			if texture == null: return {}
			parts[part] = texture
		_sets[world] = parts
	return _sets[world]


func draw_pose(canvas: CanvasItem, chunks: Array[PackedVector2Array], skin: Dictionary, spacing: float,
		head_angle: float, depths: PackedFloat32Array = PackedFloat32Array(), tint: Color = Color.WHITE, bite: float = 0.0, tail_growth: float = 1.0, elongation := 1.0) -> void:
	if chunks.is_empty() or chunks[0].is_empty() or spacing <= 0.0: return
	var art := textures(str(skin.modular_source))
	if art.is_empty(): return
	var capacity: int = 2
	for chunk in chunks:
		for index in range(1, chunk.size()):
			capacity += ceili(chunk[index].distance_to(chunk[index - 1]) / (spacing * 0.5)) + 1
	_reserve(_armor, capacity)
	_reserve(_joints, capacity)
	var armor_count := 0
	var joint_count := 0
	var depth_offset := 0.0
	var tail_angle := head_angle
	var tail_position := chunks[0][0]
	var plate_spacing := spacing * 0.5
	var cap_size := spacing * 1.34
	for chunk in chunks:
		if chunk.size() < 2:
			if not chunk.is_empty(): tail_position = chunk[0]
			continue
		var path := rounded_track(chunk, spacing * 0.29)
		var points: PackedVector2Array = path.points
		var distance: PackedFloat32Array = path.distances
		if points.size() < 2: continue
		var total: float = distance[-1]
		# Match the Machine Worm: joints midway between closely packed plates,
		# with the plates and caps drawn over the joints.
		var cursor := 0
		var sample_at := plate_spacing * 0.5
		var joint := true
		while sample_at < total:
			while cursor + 1 < distance.size() - 1 and distance[cursor + 1] < sample_at:
				cursor += 1
			var center := _point_at(points, distance, sample_at, cursor)
			var shade := _depth_tint(depths, depth_offset + sample_at / spacing, tint)
			if joint:
				_instance(_joints, joint_count, center, 0.0, spacing * 1.28, shade)
				joint_count += 1
			else:
				var angle := _forward_angle(points, distance, sample_at, cursor, spacing, head_angle)
				var fade := smoothstep(0.16, 0.36, (total - sample_at) / spacing)
				shade.a *= fade
				_instance(_armor, armor_count, center, angle, spacing * 1.24, shade)
				armor_count += 1
			joint = not joint
			sample_at += plate_spacing * 0.5
		tail_position = points[-1]
		tail_angle = _forward_angle(points, distance, total, points.size() - 2, spacing, head_angle)
		depth_offset += total / spacing + 1.0
	_armor.visible_instance_count = armor_count
	_joints.visible_instance_count = joint_count
	if joint_count > 0: canvas.draw_multimesh(_joints, art.joint)
	if armor_count > 0: canvas.draw_multimesh(_armor, art.armor)
	if chunks.size() > 1 or chunks[0].size() > 1:
		_draw_cap(canvas, art.tail, tail_position, tail_angle, cap_size * lerpf(0.74, 1.0, tail_growth), _depth_tint(depths, depth_offset - 1.0, tint))
	_draw_cap(canvas, art.head, chunks[0][0], head_angle, cap_size * (1.0 + bite * 0.11), _depth_tint(depths, 0.0, tint), elongation)


static func rounded_track(raw: PackedVector2Array, radius: float) -> Dictionary:
	var points := PackedVector2Array()
	var distances := PackedFloat32Array()
	if raw.is_empty(): return {"points": points, "distances": distances}
	points.append(raw[0])
	distances.append(0.0)
	var travelled := 0.0
	for index in range(1, raw.size()):
		var previous := raw[index - 1]
		var corner := raw[index]
		var incoming := corner - previous
		var length := incoming.length()
		travelled += length
		if length <= 0.001: continue
		if index + 1 < raw.size():
			var outgoing := raw[index + 1] - corner
			var trim := minf(radius, minf(length, outgoing.length()) * 0.48)
			if trim > 0.001 and not is_zero_approx(incoming.normalized().cross(outgoing.normalized())):
				var enter := corner - incoming.normalized() * trim
				var leave := corner + outgoing.normalized() * trim
				for sample in range(5):
					var t := float(sample) / 4.0
					points.append(enter.lerp(corner, t).lerp(corner.lerp(leave, t), t))
					distances.append(travelled - trim + 2.0 * trim * t)
				continue
		points.append(corner)
		distances.append(travelled)
	return {"points": points, "distances": distances}


static func _point_at(points: PackedVector2Array, distance: PackedFloat32Array, at: float, hint: int) -> Vector2:
	var index := hint
	while index > 0 and distance[index] > at: index -= 1
	while index + 1 < distance.size() - 1 and distance[index + 1] < at: index += 1
	return points[index].lerp(points[index + 1], inverse_lerp(distance[index], distance[index + 1], at))


static func _forward_angle(points: PackedVector2Array, distance: PackedFloat32Array, at: float,
		hint: int, spacing: float, fallback: float) -> float:
	var ahead := _point_at(points, distance, maxf(0.0, at - spacing * 0.28), hint)
	var behind := _point_at(points, distance, minf(distance[-1], at + spacing * 0.28), hint)
	return fallback if ahead.is_equal_approx(behind) else (ahead - behind).angle()


static func _depth_tint(depths: PackedFloat32Array, index: float, tint: Color) -> Color:
	if depths.is_empty(): return tint
	var lower := clampi(floori(index), 0, depths.size() - 1)
	var upper := mini(lower + 1, depths.size() - 1)
	return tint.lerp(tint * Color(0.42, 0.56, 0.64, 0.66), lerpf(depths[lower], depths[upper], fposmod(index, 1.0)))


static func _reserve(batch: MultiMesh, count: int) -> void:
	if batch.instance_count < count: batch.instance_count = nearest_po2(count)


static func _instance(batch: MultiMesh, index: int, center: Vector2, angle: float, size: float, tint: Color) -> void:
	var transform := Transform2D(angle + PI * 0.5, Vector2.ONE * size, 0.0, center)
	batch.set_instance_transform_2d(index, transform)
	batch.set_instance_color(index, tint)


static func _draw_cap(canvas: CanvasItem, texture: Texture2D, center: Vector2, angle: float, size: float, tint: Color, elongation := 1.0) -> void:
	canvas.draw_set_transform(center, angle + PI * 0.5, Vector2(1.0 / elongation, elongation))
	canvas.draw_texture_rect(texture, Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
