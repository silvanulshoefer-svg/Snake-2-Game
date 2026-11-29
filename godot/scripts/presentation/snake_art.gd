class_name SnakeArt
extends RefCounted
## Shared classic/themed snake geometry for gameplay, previews and the title.
## Head first, tail last. Motifs are coloured triangles in the same mesh.

const SAMPLE_SPACING := 9.0


class MeshData:
	extends RefCounted
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func vertex(point: Vector2, color: Color) -> int:
		var index: int = vertices.size()
		vertices.append(Vector3(point.x, point.y, 0))
		colors.append(color)
		return index

	func triangle(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func polygon(points: PackedVector2Array, color: Color) -> void:
		if points.size() < 3:
			return
		var first: int = vertices.size()
		for point in points:
			vertex(point, color)
		for index in range(1, points.size() - 1):
			triangle(first, first + index, first + index + 1)

	func line(start: Vector2, finish: Vector2, width: float, color: Color) -> void:
		var direction: Vector2 = (finish - start).normalized()
		var side := Vector2(-direction.y, direction.x) * width * 0.5
		polygon(PackedVector2Array([start + side, finish + side, finish - side, start - side]), color)


static func rounded_path(raw_points: PackedVector2Array, radius: float = 9.0,
		corner_samples: int = 6) -> PackedVector2Array:
	# Eliminate collinear grid anchors first; round only actual bends.
	var clean := PackedVector2Array()
	for point in raw_points:
		if not clean.is_empty() and point.is_equal_approx(clean[-1]):
			continue
		while clean.size() >= 2:
			var first: Vector2 = clean[-1] - clean[-2]
			var second: Vector2 = point - clean[-1]
			if absf(first.cross(second)) > 0.01 or first.dot(second) <= 0.0:
				break
			clean.remove_at(clean.size() - 1)
		clean.append(point)
	if clean.size() < 3:
		return clean
	var result := PackedVector2Array([clean[0]])
	for index in range(1, clean.size() - 1):
		var corner: Vector2 = clean[index]
		var before: Vector2 = corner - clean[index - 1]
		var after: Vector2 = clean[index + 1] - corner
		var rounding: float = minf(radius, minf(before.length(), after.length()) * 0.45)
		var enter: Vector2 = corner - before.normalized() * rounding
		var leave: Vector2 = corner + after.normalized() * rounding
		# Circular-arc cubic controls keep a proper turn radius. Repeating the
		# corner as both controls creates a near-cusp and folded inner edges.
		var control_before: Vector2 = enter + before.normalized() * rounding * 0.55228475
		var control_after: Vector2 = leave - after.normalized() * rounding * 0.55228475
		result.append(enter)
		for sample in range(1, corner_samples + 1):
			var amount: float = float(sample) / float(corner_samples)
			result.append(enter.bezier_interpolate(control_before, control_after, leave, amount))
	result.append(clean[-1])
	return result


static func _resample(path: PackedVector2Array, tail_length: float,
		detail_head: bool) -> PackedVector2Array:
	var result := PackedVector2Array()
	if path.is_empty():
		return result
	var total: float = 0.0
	for index in range(1, path.size()):
		total += path[index - 1].distance_to(path[index])
	var tail_start: float = maxf(0.0, total - minf(tail_length, total * 0.72) - 9.0)
	var walked: float = 0.0
	result.append(path[0])
	for index in range(1, path.size()):
		var length: float = path[index - 1].distance_to(path[index])
		if length < 0.001:
			continue
		var cuts: Array[float] = [0.0, length]
		if tail_start > walked and tail_start < walked + length:
			cuts.append(tail_start - walked)
		if detail_head and 200.0 > walked and 200.0 < walked + length:
			cuts.append(200.0 - walked)
		cuts.sort()
		for part in range(cuts.size() - 1):
			var start: float = cuts[part]
			var finish: float = cuts[part + 1]
			var midpoint: float = walked + (start + finish) * 0.5
			var detailed: bool = midpoint >= tail_start or (detail_head and midpoint <= 200.0)
			# A straight, constant-width span needs one quad, regardless of its
			# length. Add intermediate vertices only for taper and moving bulges.
			var count: int = maxi(1, ceili((finish - start) / SAMPLE_SPACING)) if detailed else 1
			for sample in range(1, count + 1):
				var offset: float = lerpf(start, finish, float(sample) / float(count))
				var point: Vector2 = path[index - 1].lerp(path[index], offset / length)
				if not result[-1].is_equal_approx(point):
					result.append(point)
		walked += length
	return result


static func radius_at(distance: float, total: float, half_width: float,
		tail_length: float, growth: float = 1.0, bulges: Array = []) -> float:
	var from_tail: float = maxf(0.0, total - distance)
	var taper: float = minf(tail_length, total * 0.72)
	var width: float = half_width * pow(smoothstep(0.0, maxf(1.0, taper), from_tail), 0.72)
	if from_tail < 28.0:
		width *= lerpf(clampf(growth, 0.12, 1.0), 1.0, smoothstep(0.0, 28.0, from_tail))
	var resting_width: float = width
	# Every digestion centre lies within the first min(total,180) pixels.
	# Beyond another128 pixels exp(-(128/14)^2)*0.16 rounds away in 1+x,
	# so every original multiplier is exactly1 in double precision. Preserve
	# the same width/clamp without scanning effects along the distant body.
	if not bulges.is_empty() and distance > minf(total,180.0) + 128.0:
		return minf(width, resting_width * 1.20)
	for bulge in bulges:
		var progress: float = clampf(float(bulge.get("age", 0.0)) / 0.55, 0.0, 1.0)
		var center: float = progress * minf(total, 180.0)
		var deviation: float = (distance - center) / 14.0
		width *= 1.0 + exp(-deviation * deviation) * 0.16 * sin(progress * PI)
	# Even deliberately simultaneous food events cannot inflate the body into
	# neighbouring grid cells or stack an excessive visual reaction.
	return minf(width, resting_width * 1.20)


static func outline_color(color: Color) -> Color:
	if color.get_luminance() < 0.09:
		return Color("617179")
	if color.get_luminance() > 0.65:
		return Color("4d5b62")
	return color.darkened(0.22)


static func build_ribbon(path: PackedVector2Array, half_width: float,
		tail_length: float, color: Color, pattern: String = "plain", growth: float = 1.0,
		bulges: Array = [], distance_offset: float = 0.0, total_length: float = -1.0,
		depth_profile: PackedVector2Array = PackedVector2Array()) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var points: PackedVector2Array = _resample(path, tail_length, not bulges.is_empty())
	if points.size() < 2:
		return mesh
	var distances := PackedFloat32Array([distance_offset])
	for index in range(1, points.size()):
		distances.append(distances[-1] + points[index - 1].distance_to(points[index]))
	var total: float = total_length if total_length >= 0.0 else distances[-1]
	var widths := PackedFloat32Array()
	var data := MeshData.new()
	var outline: Color = outline_color(color)
	for index in range(points.size()):
		var tangent: Vector2
		if index == 0:
			tangent = (points[1] - points[0]).normalized()
		elif index == points.size() - 1:
			tangent = (points[-1] - points[-2]).normalized()
		else:
			tangent = (points[index + 1] - points[index - 1]).normalized()
		var side := Vector2(-tangent.y, tangent.x)
		var width: float = radius_at(distances[index], total, half_width, tail_length, growth, bulges)
		widths.append(width)
		# A subpixel matte edge provides contrast, without any outer glow.
		var outer: float = width + minf(0.55, width * 0.2)
		var inner: float = maxf(0.0, width - 0.65)
		var depth: float = _depth_at_distance(depth_profile, distances[index])
		for offset in [outer, width, inner, -inner, -width, -outer]:
			var tint: Color = color if absf(offset) <= inner else outline
			if absf(offset) > width:
				tint.a = 0.0
			if depth > 0.0: tint = _depth_tint(tint, depth, absf(offset) > inner)
			data.vertex(points[index] + side * float(offset), tint)
		if index > 0:
			var first: int = (index - 1) * 6
			var second: int = index * 6
			for band in range(5):
				data.triangle(first + band, second + band, first + band + 1)
				data.triangle(first + band + 1, second + band, second + band + 1)
	_add_pattern(data, points, distances, widths, color, pattern)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.vertices
	arrays[Mesh.ARRAY_COLOR] = data.colors
	arrays[Mesh.ARRAY_INDEX] = data.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _add_pattern(data: MeshData, points: PackedVector2Array,
		distances: PackedFloat32Array, widths: PackedFloat32Array, color: Color,
		pattern: String) -> void:
	if pattern == "plain":
		return
	var total: float = distances[-1]
	var cursor: int = 0
	var position: float = 15.0
	var separation: float = 32.0 if pattern == "botanical" else 24.0
	var ink: Color = color.darkened(0.30) if color.get_luminance() > 0.7 else color.lightened(0.48)
	while position < total - 8.0:
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < position:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], position)
		var center: Vector2 = points[cursor].lerp(points[cursor + 1], amount)
		var along: Vector2 = (points[cursor + 1] - points[cursor]).normalized()
		var side := Vector2(-along.y, along.x)
		var width: float = lerpf(widths[cursor], widths[cursor + 1], amount)
		var scale: float = clampf(width / 10.5, 0.0, 1.5)
		if width >= 3.5:
			match pattern:
				"bands":
					data.polygon(PackedVector2Array([center - along * scale - side * width * 0.82,
						center + along * scale - side * width * 0.82,
						center + along * scale + side * width * 0.82,
						center - along * scale + side * width * 0.82]), ink)
				"mosaic", "diamonds":
					data.polygon(PackedVector2Array([center - along * 5.0 * scale,
						center + side * 4.0 * scale, center + along * 5.0 * scale,
						center - side * 4.0 * scale]), ink)
				"botanical":
					data.line(center - along * 10.0 * scale, center + along * 10.0 * scale, 1.0 * scale, Color.WHITE)
					_leaf(data, center - along * 4.0 * scale, (along * 0.55 + side * 0.83), 7.0 * scale)
					_leaf(data, center + along * 4.0 * scale, (along * 0.55 - side * 0.83), 7.0 * scale)
					_dot(data, center - along * 9.0 * scale - side * 5.0 * scale, 0.85 * scale, Color.WHITE)
					_dot(data, center + along * 10.0 * scale + side * 4.5 * scale, 0.85 * scale, Color.WHITE)
				"scales":
					for offset in [-0.45, 0.45]:
						var mark: Vector2 = center + side * width * float(offset)
						data.line(mark - along * 3.0 * scale - side * 2.5 * scale, mark + along * 1.5 * scale,
							1.0 * scale, ink)
						data.line(mark + along * 1.5 * scale, mark - along * 3.0 * scale + side * 2.5 * scale,
							1.0 * scale, ink)
		position += separation


static func make_pattern_mesh(pattern: String, color: Color) -> ArrayMesh:
	# One reusable motif, shared by all its native MultiMesh instances in play.
	# Small menu previews may instead request the same motif in build_ribbon().
	var mesh := ArrayMesh.new()
	if pattern == "plain":
		return mesh
	var data := MeshData.new()
	_add_pattern(data, PackedVector2Array([Vector2(-15, 0), Vector2(15, 0)]),
		PackedFloat32Array([0, 30]), PackedFloat32Array([10.5, 10.5]), color, pattern)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.vertices
	arrays[Mesh.ARRAY_COLOR] = data.colors
	arrays[Mesh.ARRAY_INDEX] = data.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func update_pattern_batch(batch: MultiMesh, path: PackedVector2Array,
		half_width: float, tail_length: float, pattern: String, growth: float = 1.0,
		bulges: Array = [], motif_spacing: float = 0.0, distance_offset: float = 0.0,
		total_length: float = -1.0, append: bool = false,
		depth_profile: PackedVector2Array = PackedVector2Array()) -> void:
	if not append: batch.visible_instance_count = 0
	if pattern == "plain" or path.size() < 2:
		return
	var distances := PackedFloat32Array([distance_offset])
	for index in range(1, path.size()):
		distances.append(distances[-1] + path[index - 1].distance_to(path[index]))
	var total: float = total_length if total_length >= 0.0 else distances[-1]
	var cursor: int = 0
	var position: float = 15.0
	var separation: float = 32.0 if pattern == "botanical" else 24.0
	if motif_spacing > 0.0:
		separation = motif_spacing
	position += maxf(0.0, ceilf((distance_offset - position) / separation)) * separation
	var count: int = maxi(0, batch.visible_instance_count) if append else 0
	var needed: int = count + maxi(0, ceili((distances[-1] - distance_offset) / separation))
	if batch.instance_count < needed:
		batch.instance_count = needed
	while position < minf(total - 8.0, distances[-1]):
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < position:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], position)
		var center: Vector2 = path[cursor].lerp(path[cursor + 1], amount)
		var tangent: Vector2 = (path[cursor + 1] - path[cursor]).normalized()
		var width: float = radius_at(position, total, half_width, tail_length, growth, bulges)
		if pattern == "retro":
			width = floorf(width / maxf(0.1, half_width * 0.25)) * half_width * 0.25
		if width >= 3.5:
			var scale: float = clampf(width / 10.5, 0.0, 1.5)
			batch.set_instance_transform_2d(count, Transform2D(tangent.angle(),
				Vector2.ONE * scale, 0.0, center))
			if not depth_profile.is_empty():
				batch.set_instance_color(count, Color.WHITE.lerp(Color(0.35, 0.23, 0.50, 0.42), _depth_at_distance(depth_profile, position)))
			count += 1
		position += separation
	batch.visible_instance_count = count


static func _leaf(data: MeshData, base: Vector2, direction: Vector2, length: float) -> void:
	var side := Vector2(-direction.y, direction.x)
	data.polygon(PackedVector2Array([base,
		base + direction * length * 0.38 - side * length * 0.23,
		base + direction * length * 0.73 - side * length * 0.18,
		base + direction * length,
		base + direction * length * 0.73 + side * length * 0.18,
		base + direction * length * 0.38 + side * length * 0.23]), Color.WHITE)


static func _dot(data: MeshData, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(6):
		points.append(center + Vector2.from_angle(float(index) * TAU / 6.0) * radius)
	data.polygon(points, color)


static func draw_head(canvas: CanvasItem, center: Vector2, angle: float, color: Color,
		half_width: float = 11.0, mouth: float = 0.0, elongation := 1.0) -> void:
	var scale: float = half_width / 11.0
	canvas.draw_set_transform(center, angle,
		Vector2(scale * elongation * (1.0 + mouth * 0.10), scale / elongation * (1.0 - mouth * 0.06)))
	canvas.draw_ellipse(Vector2.ZERO, 13.0, 11.8, outline_color(color), true, -1.0, true)
	canvas.draw_ellipse(Vector2.ZERO, 12.3, 11.1, color, true, -1.0, true)
	for sign_value in [-1.0, 1.0]:
		var eye := Vector2(4.5, 5.0 * float(sign_value))
		canvas.draw_circle(eye, 3.2, Color("fffdf4"), true, -1.0, true)
		canvas.draw_circle(eye + Vector2(0.9, 0), 1.65, Color("182a2c"), true, -1.0, true)
	if mouth > 0.03:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(12.0, 0),
			Vector2(7.0, -3.5 * mouth), Vector2(7.0, 3.5 * mouth)]), color.darkened(0.73))
	else:
		canvas.draw_line(Vector2(8.8, 0), Vector2(11.6, 0), color.darkened(0.55), 0.8, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func skin_path(raw_points: PackedVector2Array, skin: Dictionary,
		radius: float = 9.0) -> PackedVector2Array:
	# Angular mitred joins make a connected pixel silhouette; movement anchors
	# remain untouched, including interpolation between the same grid cells.
	if String(skin.get("pattern", "plain")) == "retro":
		return raw_points.duplicate()
	return rounded_path(raw_points, radius)


static func build_skin_ribbon(path: PackedVector2Array, half_width: float,
		tail_length: float, skin: Dictionary, growth: float = 1.0,
		bulges: Array = [], effects: bool = true, phase: float = 0.0,
		include_pattern: bool = true, distance_offset: float = 0.0, total_length: float = -1.0,
		depth_profile: PackedVector2Array = PackedVector2Array()) -> ArrayMesh:
	if not bool(skin.get("themed", false)):
		return build_ribbon(path, half_width, tail_length, Color(skin["body"]),
			String(skin.get("pattern", "plain")) if include_pattern else "plain", growth, bulges, distance_offset, total_length, depth_profile)
	var points: PackedVector2Array = _resample(path, tail_length, not bulges.is_empty())
	var data := MeshData.new()
	if points.size() < 2:
		return ArrayMesh.new()
	var distances := PackedFloat32Array([distance_offset])
	for index in range(1, points.size()):
		distances.append(distances[-1] + points[index - 1].distance_to(points[index]))
	var total: float = total_length if total_length >= 0.0 else distances[-1]
	var widths := PackedFloat32Array()
	var retro: bool = String(skin["pattern"]) == "retro"
	for index in range(points.size()):
		var before: Vector2 = (points[index] - points[maxi(0, index - 1)]).normalized()
		var after: Vector2 = (points[mini(points.size() - 1, index + 1)] - points[index]).normalized()
		if before.is_zero_approx():
			before = after
		if after.is_zero_approx():
			after = before
		var tangent: Vector2 = (before + after).normalized()
		var side := Vector2(-tangent.y, tangent.x)
		if retro:
			# A miter fills both sides of a right-angle corner without stamp gaps.
			var after_side := Vector2(-after.y, after.x)
			side /= maxf(0.7071, absf(side.dot(after_side)))
		var width: float = radius_at(distances[index], total, half_width, tail_length, growth, bulges)
		if retro:
			width = floorf(width / maxf(0.1, half_width * 0.25)) * half_width * 0.25
		widths.append(width)
		var fill: Color = Color(skin["body"]).lerp(Color(skin["tail"]),
			smoothstep(total * 0.68, maxf(1.0, total), distances[index]))
		if effects:
			fill = fill.lerp(Color(skin["accent"]), 0.025 * (1.0 + sin(phase * 1.9)))
		var depth: float = _depth_at_distance(depth_profile, distances[index])
		if retro and index > 0 and not is_equal_approx(widths[index - 1], width):
			# Carry the preceding width to this anchor, then step in at the same
			# position. The pixel tail has square stairs rather than a smooth wedge.
			_skin_ribbon_row(data, points[index], side, widths[index - 1], half_width, fill, skin, depth)
		_skin_ribbon_row(data, points[index], side, width, half_width, fill, skin, depth)
	if include_pattern:
		_add_skin_pattern(data, points, distances, widths, skin, half_width)
	if effects:
		_add_skin_shimmer(data, points, distances, widths, skin, half_width, phase, depth_profile)
	return _finish_mesh(data)


static func _skin_ribbon_row(data: MeshData, point: Vector2, side: Vector2,
		width: float, half_width: float, fill: Color, skin: Dictionary, depth: float = 0.0) -> void:
	var edge: float = minf(half_width * 0.07, width * 0.22)
	var outer: float = width + edge * 1.9
	var inner: float = maxf(0.0, width - edge * 1.3)
	var edge_color: Color = skin["rim"]
	var shadow: Color = skin["outline"]
	var offsets := [outer, width + edge, width, inner, 0.0, -inner, -width, -width - edge, -outer]
	var colors := [Color(shadow, 0.0), shadow, edge_color, fill.lightened(0.19),
		fill, fill.lerp(Color(skin["shadow"]), 0.53), edge_color.darkened(0.21), shadow, Color(shadow, 0.0)]
	var second: int = data.vertices.size()
	for band in range(offsets.size()):
		var color: Color = Color(colors[band])
		if depth > 0.0: color = _depth_tint(color, depth, band <= 2 or band >= 6)
		data.vertex(point + side * float(offsets[band]), color)
	if second > 0:
		var first: int = second - 9
		for band in range(8):
			data.triangle(first + band, second + band, first + band + 1)
			data.triangle(first + band + 1, second + band, second + band + 1)


static func _finish_mesh(data: MeshData) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if data.vertices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.vertices
	arrays[Mesh.ARRAY_COLOR] = data.colors
	arrays[Mesh.ARRAY_INDEX] = data.indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func make_skin_pattern_mesh(skin: Dictionary, effects: bool = true) -> ArrayMesh:
	if not bool(skin.get("themed", false)):
		return make_pattern_mesh(String(skin["pattern"]), Color(skin["body"]))
	var data := MeshData.new()
	_skin_motif(data, Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, 1.0, skin, effects)
	return _finish_mesh(data)


static func update_skin_pattern_batch(batch: MultiMesh, path: PackedVector2Array,
		half_width: float, tail_length: float, skin: Dictionary, growth: float = 1.0,
		bulges: Array = [], distance_offset: float = 0.0, total_length: float = -1.0,
		append: bool = false, depth_profile: PackedVector2Array = PackedVector2Array()) -> void:
	update_pattern_batch(batch, path, half_width, tail_length, String(skin["pattern"]), growth,
		bulges, float(skin.get("motif_spacing", 0.0)), distance_offset, total_length, append, depth_profile)


static func _add_skin_pattern(data: MeshData, points: PackedVector2Array,
		distances: PackedFloat32Array, widths: PackedFloat32Array, skin: Dictionary,
		half_width: float) -> void:
	var scale: float = half_width / 10.5
	var spacing: float = float(skin.get("motif_spacing", 24.0)) * scale
	var cursor: int = 0
	var position: float = 15.0 * scale
	while position < distances[-1] - 3.0 * scale:
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < position:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], position)
		var center: Vector2 = points[cursor].lerp(points[cursor + 1], amount)
		var along: Vector2 = (points[cursor + 1] - points[cursor]).normalized()
		var width: float = lerpf(widths[cursor], widths[cursor + 1], amount)
		if width >= 3.5 * scale:
			_skin_motif(data, center, along, Vector2(-along.y, along.x), width / 10.5, skin, false)
		position += maxf(2.0, spacing)


static func _motif_polygon(data: MeshData, center: Vector2, along: Vector2,
		side: Vector2, scale: float, coords: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for point in coords:
		points.append(center + (along * Vector2(point).x + side * Vector2(point).y) * scale)
	data.polygon(points, color)


static func _skin_motif(data: MeshData, center: Vector2, along: Vector2,
		side: Vector2, scale: float, skin: Dictionary, effects: bool) -> void:
	var accent: Color = skin["accent"]
	var secondary: Color = skin["secondary"]
	var shadow: Color = skin["shadow"]
	var ink: Color = skin["highlight"]
	match String(skin["pattern"]):
		"cyber":
			_motif_polygon(data, center, along, side, scale, [Vector2(-8, -5.5), Vector2(3, -5.5),
				Vector2(8, 0), Vector2(3, 5.5), Vector2(-8, 5.5), Vector2(-4, 0)], shadow)
			for sign_value in [-1.0, 1.0]:
				var side_point: Vector2 = center + side * 7.3 * sign_value * scale
				data.line(side_point - along * 7.0 * scale, side_point + along * 6.0 * scale,
					1.2 * scale, accent)
				data.line(side_point + along * 6.0 * scale, center + along * 10.0 * scale,
					1.1 * scale, accent)
				_dot(data, center - along * 7.0 * scale + side * 3.0 * sign_value * scale,
					1.1 * scale, secondary)
			data.line(center - along * 3.0 * scale, center + along * 4.0 * scale, 1.3 * scale, ink)
			if effects:
				data.line(center - along * 4.0 * scale, center + along * 5.0 * scale,
					3.2 * scale, Color(accent, 0.12))
		"jungle":
			for sign_value in [-1.0, 1.0]:
				_motif_polygon(data, center, along, side * sign_value, scale,
					[Vector2(-8, 0.5), Vector2(-4, 6.6), Vector2(2, 8), Vector2(8, 1.2),
					Vector2(1, 1.8), Vector2(-3, -0.5)], secondary)
				_motif_polygon(data, center, along, side * sign_value, scale,
					[Vector2(-6, 0), Vector2(-3, 4.2), Vector2(1, 5.5), Vector2(7, 0.8),
					Vector2(0, 1.5)], accent)
				data.line(center - along * 4.0 * scale, center + along * 4.0 * scale + side * sign_value * 3.0 * scale,
					0.8 * scale, Color(skin["body"]).darkened(0.2))
			_dot(data, center + along * 7.0 * scale, 1.4 * scale, ink)
		"galaxy":
			_motif_polygon(data, center, along, side, scale, [Vector2(-12, -2), Vector2(-5, -6),
				Vector2(6, -3), Vector2(12, 4), Vector2(2, 6), Vector2(-6, 2)], Color(secondary, 0.16))
			_motif_polygon(data, center, along, side, scale, [Vector2(-8, -4), Vector2(2, -2),
				Vector2(8, 4), Vector2(-3, 2)], Color(accent, 0.16))
			_star(data, center - along * 5.0 * scale - side * 2.8 * scale, along, side, 2.5 * scale, ink)
			_star(data, center + along * 5.4 * scale + side * 4.0 * scale, along, side, 1.25 * scale, accent)
			_dot(data, center + along * 8.5 * scale - side * 3.5 * scale, 0.65 * scale, ink)
			_dot(data, center - along * 0.5 * scale + side * 5.8 * scale, 0.7 * scale, secondary.lightened(0.4))
		"retro":
			for block in [Rect2(-7, -7, 5, 5), Rect2(-2, -3, 5, 5), Rect2(3, 2, 5, 5)]:
				var rect: Rect2 = block
				_motif_polygon(data, center, along, side, scale, [rect.position,
					rect.position + Vector2(rect.size.x, 0), rect.end,
					rect.position + Vector2(0, rect.size.y)], accent)
			_motif_polygon(data, center, along, side, scale, [Vector2(-7, 2), Vector2(-2, 2),
				Vector2(-2, 7), Vector2(-7, 7)], secondary)
			_motif_polygon(data, center, along, side, scale, [Vector2(4, -7), Vector2(7, -7),
				Vector2(7, -4), Vector2(4, -4)], ink)
		"lava":
			_motif_polygon(data, center, along, side, scale, [Vector2(-10, -4), Vector2(-4, -8),
				Vector2(3, -5), Vector2(7, 1), Vector2(2, 6), Vector2(-7, 5)], shadow)
			var crack := PackedVector2Array([center - along * 12.0 * scale - side * 2.0 * scale,
				center - along * 3.0 * scale - side * 3.0 * scale,
				center + along * 1.0 * scale + side * 3.0 * scale,
				center + along * 12.0 * scale - side * 2.0 * scale])
			for index in range(crack.size() - 1):
				data.line(crack[index], crack[index + 1], 3.0 * scale, secondary)
				data.line(crack[index], crack[index + 1], 1.1 * scale, accent)
			for branch in [[crack[1], center - along * 2.0 * scale - side * 8.0 * scale],
				[crack[2], center + along * 3.0 * scale + side * 8.0 * scale]]:
				data.line(Vector2(branch[0]), Vector2(branch[1]), 3.0 * scale, secondary)
				data.line(Vector2(branch[0]), Vector2(branch[1]), 1.1 * scale, accent)
			_dot(data, center - along * 4.0 * scale - side * 4.0 * scale, 0.9 * scale, ink)
		"coral":
			for sign_value in [-1.0, 1.0]:
				_motif_polygon(data, center, along, side * sign_value, scale,
					[Vector2(-9, 0), Vector2(-5, 5.5), Vector2(1, 8), Vector2(7, 5), Vector2(10, 0)], shadow)
				_motif_polygon(data, center, along, side * sign_value, scale,
					[Vector2(-7, 0), Vector2(-3, 3.8), Vector2(1, 5.8), Vector2(6, 3.7), Vector2(8, 0)], accent)
				_motif_polygon(data, center, along, side * sign_value, scale,
					[Vector2(-3, 1), Vector2(1, 4.5), Vector2(5, 2.5), Vector2(4, 0.5)], secondary)
			_dot(data, center - along * 6.0 * scale, 1.2 * scale, ink)


static func _star(data: MeshData, center: Vector2, along: Vector2, side: Vector2,
		radius: float, color: Color) -> void:
	# Four convex triangles instead of a concave polygon fan.
	for direction in [along, side, -along, -side]:
		var perpendicular := Vector2(-Vector2(direction).y, Vector2(direction).x)
		data.polygon(PackedVector2Array([center - perpendicular * radius * 0.26,
			center + Vector2(direction) * radius, center + perpendicular * radius * 0.26]), color)


static func _add_skin_shimmer(data: MeshData, points: PackedVector2Array,
		distances: PackedFloat32Array, widths: PackedFloat32Array, skin: Dictionary,
		half_width: float, phase: float, depth_profile: PackedVector2Array = PackedVector2Array()) -> void:
	# At most twelve tiny surface glints in the same mesh: no particles/nodes.
	var total: float = distances[-1]
	var count: int = mini(12, maxi(1, int(total / 75.0)))
	var cursor: int = 0
	for index in range(count):
		var position: float = total * (float(index) + 0.45) / float(count)
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < position:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], position)
		var width: float = lerpf(widths[cursor], widths[cursor + 1], amount)
		if width < half_width * 0.45:
			continue
		var along: Vector2 = (points[cursor + 1] - points[cursor]).normalized()
		var side := Vector2(-along.y, along.x)
		var center: Vector2 = points[cursor].lerp(points[cursor + 1], amount) + side * width * 0.35
		var pulse: float = pow(maxf(0.0, sin(phase * 2.1 + float(index) * 2.4)), 5.0)
		var color := Color(Color(skin["highlight"]), pulse * 0.6)
		if not depth_profile.is_empty(): color.a *= 1.0 - _depth_at_distance(depth_profile, position) * 0.9
		var radius: float = half_width * 0.16
		if String(skin["pattern"]) == "retro":
			_motif_polygon(data, center, along, side, half_width / 10.5,
				[Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)], color)
		else:
			_star(data, center, along, side, radius, color)


static func _depth_at_distance(profile: PackedVector2Array, distance: float) -> float:
	if profile.is_empty(): return 0.0
	var low: int = 0
	var high: int = profile.size() - 1
	while low + 1 < high:
		var middle: int = (low + high) / 2
		if profile[middle].x < distance: low = middle
		else: high = middle
	if low == high: return profile[low].y
	return lerpf(profile[low].y, profile[high].y,
		clampf(inverse_lerp(profile[low].x, profile[high].x, distance), 0.0, 1.0))


static func _depth_tint(color: Color, depth: float, outline: bool) -> Color:
	var underground: Color = Color("bd8aff") if outline else Color("211b36").lerp(color, 0.12)
	underground.a = color.a * (0.70 if outline else 0.65)
	return color.lerp(underground, depth)


static func draw_skin_head(canvas: CanvasItem, center: Vector2, angle: float,
		skin: Dictionary, half_width: float = 11.0, mouth: float = 0.0,
		effects: bool = true, phase: float = 0.0, elongation := 1.0) -> void:
	if not bool(skin.get("themed", false)):
		draw_head(canvas, center, angle, Color(skin["head"]), half_width, mouth, elongation)
		return
	var scale: float = half_width / 11.0
	canvas.draw_set_transform(center, angle,
		Vector2(scale * elongation * (1.0 + mouth * 0.10), scale / elongation * (1.0 - mouth * 0.06)))
	var fill: Color = skin["head"]
	var accent: Color = skin["accent"]
	var secondary: Color = skin["secondary"]
	var shadow: Color = skin["shadow"]
	var ink: Color = skin["highlight"]
	var pattern: String = skin["pattern"]
	var retro: bool = pattern == "retro"
	if retro:
		var shape := PackedVector2Array([Vector2(-12, -7), Vector2(-8, -7), Vector2(-8, -11),
			Vector2(6, -11), Vector2(6, -8), Vector2(12, -8), Vector2(12, -4),
			Vector2(14, -4), Vector2(14, 4), Vector2(12, 4), Vector2(12, 8),
			Vector2(6, 8), Vector2(6, 11), Vector2(-8, 11), Vector2(-8, 7), Vector2(-12, 7)])
		canvas.draw_colored_polygon(shape, Color(skin["outline"]))
		canvas.draw_set_transform(center, angle, Vector2(elongation, 1.0 / elongation) * scale * 0.91)
		canvas.draw_colored_polygon(shape, Color(skin["rim"]))
		canvas.draw_set_transform(center, angle, Vector2(elongation, 1.0 / elongation) * scale * 0.80)
		canvas.draw_colored_polygon(shape, fill)
		canvas.draw_set_transform(center, angle,
			Vector2(scale * elongation * (1.0 + mouth * 0.10), scale / elongation * (1.0 - mouth * 0.06)))
		canvas.draw_rect(Rect2(-7, -7, 7, 4), ink)
		canvas.draw_rect(Rect2(-9, 3, 6, 4), shadow)
	else:
		canvas.draw_ellipse(Vector2.ZERO, 13.9, 12.1, Color(skin["outline"]), true, -1.0, true)
		canvas.draw_ellipse(Vector2.ZERO, 13.1, 11.4, Color(skin["rim"]), true, -1.0, true)
		canvas.draw_ellipse(Vector2.ZERO, 12.3, 10.6, fill, true, -1.0, true)
		canvas.draw_ellipse(Vector2(-3.0, -3.7), 7.0, 4.0, Color(fill.lightened(0.35), 0.55), true, -1.0, true)
	match pattern:
		"cyber":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-9, -5), Vector2(-2, -7),
				Vector2(2, 0), Vector2(-2, 7), Vector2(-9, 5)]), shadow)
			for sign_value in [-1.0, 1.0]:
				canvas.draw_line(Vector2(-8, 5.0 * sign_value), Vector2(-3, 3.0 * sign_value), accent, 1.3, true)
				canvas.draw_circle(Vector2(-6, 7.0 * sign_value), 1.0, secondary, true, -1.0, true)
			canvas.draw_line(Vector2(-7, 0), Vector2(-1, 0), ink, 1.6, true)
		"jungle":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-5, -5),
				Vector2(2, 0), Vector2(-5, 5)]), secondary)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-4, -2),
				Vector2(0, 0), Vector2(-4, 2)]), accent)
			for sign_value in [-1.0, 1.0]:
				canvas.draw_ellipse(Vector2(-3, 7.0 * sign_value), 3.5, 1.4, accent, true, -1.0, true)
		"galaxy":
			canvas.draw_ellipse(Vector2(-4, 0), 5.0, 7.5, Color(secondary, 0.45), true, -1.0, true)
			canvas.draw_line(Vector2(-8, -3), Vector2(-2, 3), accent, 1.4, true)
			canvas.draw_line(Vector2(-5, -4), Vector2(-5, 4), ink, 1.2, true)
			canvas.draw_line(Vector2(-9, 0), Vector2(-1, 0), ink, 1.2, true)
			canvas.draw_circle(Vector2(-7, -6), 0.8, ink, true, -1.0, true)
			canvas.draw_circle(Vector2(-2, 7), 0.6, accent, true, -1.0, true)
		"lava":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-11, -3), Vector2(-5, -8),
				Vector2(0, -4), Vector2(-2, 1), Vector2(-7, 5), Vector2(-11, 3)]), shadow)
			canvas.draw_polyline(PackedVector2Array([Vector2(-7, -8), Vector2(-3, -3),
				Vector2(-5, 2), Vector2(-1, 8)]), secondary, 3.0, true)
			canvas.draw_polyline(PackedVector2Array([Vector2(-7, -8), Vector2(-3, -3),
				Vector2(-5, 2), Vector2(-1, 8)]), accent, 1.1, true)
			canvas.draw_ellipse(Vector2(8.5, 0), 3.0, 6.5, secondary, true, -1.0, true)
		"coral":
			for sign_value in [-1.0, 1.0]:
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8, 6.0 * sign_value),
					Vector2(-9, 11.0 * sign_value), Vector2(-4, 9.0 * sign_value), Vector2(-2, 6.0 * sign_value)]), secondary)
				canvas.draw_circle(Vector2(-5, 4.5 * sign_value), 2.0, accent, true, -1.0, true)
				canvas.draw_circle(Vector2(-4.5, 4.1 * sign_value), 0.65, ink, true, -1.0, true)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-4, -3),
				Vector2(-1, 0), Vector2(-4, 3)]), secondary)
	for sign_value in [-1.0, 1.0]:
		var eye := Vector2(5, 5.1 * sign_value)
		if retro:
			canvas.draw_rect(Rect2(eye - Vector2(3, 3), Vector2(6, 6)), Color(skin["outline"]))
			canvas.draw_rect(Rect2(eye - Vector2(2, 2), Vector2(4, 4)), Color(skin["eye"]))
			canvas.draw_rect(Rect2(eye + Vector2(0, -1), Vector2(2, 3)), Color(skin["pupil"]))
		else:
			canvas.draw_ellipse(eye, 3.65, 3.35, Color(skin["outline"]), true, -1.0, true)
			canvas.draw_circle(eye, 2.85, Color(skin["eye"]), true, -1.0, true)
			canvas.draw_ellipse(eye + Vector2(0.65, 0), 1.25, 1.8, Color(skin["pupil"]), true, -1.0, true)
			canvas.draw_circle(eye + Vector2(0.3, -0.7), 0.65, Color.WHITE, true, -1.0, true)
	if mouth > 0.03:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(12, 0),
			Vector2(7, -3.5 * mouth), Vector2(7, 3.5 * mouth)]), Color(skin["outline"]))
	else:
		canvas.draw_line(Vector2(9, -1.6), Vector2(10.8, 0), shadow, 0.8, not retro)
		canvas.draw_line(Vector2(10.8, 0), Vector2(9, 1.6), shadow, 0.8, not retro)
	if effects and not retro:
		var shimmer: float = 0.18 + 0.12 * sin(phase * 2.1)
		canvas.draw_ellipse(Vector2(-5, -3.5), 3.0, 1.1, Color(ink, shimmer), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
