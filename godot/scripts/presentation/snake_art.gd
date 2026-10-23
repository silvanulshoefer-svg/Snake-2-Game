class_name SnakeArt
extends RefCounted
## Shared flat, continuous snake geometry for gameplay, previews and the title.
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
		bulges: Array = []) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var points: PackedVector2Array = _resample(path, tail_length, not bulges.is_empty())
	if points.size() < 2:
		return mesh
	var distances := PackedFloat32Array([0.0])
	for index in range(1, points.size()):
		distances.append(distances[-1] + points[index - 1].distance_to(points[index]))
	var total: float = distances[-1]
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
		for offset in [outer, width, inner, -inner, -width, -outer]:
			var tint: Color = color if absf(offset) <= inner else outline
			if absf(offset) > width:
				tint.a = 0.0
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
		bulges: Array = []) -> void:
	batch.visible_instance_count = 0
	if pattern == "plain" or path.size() < 2:
		return
	var distances := PackedFloat32Array([0.0])
	for index in range(1, path.size()):
		distances.append(distances[-1] + path[index - 1].distance_to(path[index]))
	var total: float = distances[-1]
	var cursor: int = 0
	var position: float = 15.0
	var separation: float = 32.0 if pattern == "botanical" else 24.0
	var needed: int = maxi(0, ceili(total / separation))
	if batch.instance_count < needed:
		batch.instance_count = needed
	var count: int = 0
	while position < total - 8.0:
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < position:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], position)
		var center: Vector2 = path[cursor].lerp(path[cursor + 1], amount)
		var tangent: Vector2 = (path[cursor + 1] - path[cursor]).normalized()
		var width: float = radius_at(position, total, half_width, tail_length, growth, bulges)
		if width >= 3.5:
			var scale: float = clampf(width / 10.5, 0.0, 1.5)
			batch.set_instance_transform_2d(count, Transform2D(tangent.angle(),
				Vector2.ONE * scale, 0.0, center))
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
		half_width: float = 11.0, mouth: float = 0.0) -> void:
	var scale: float = half_width / 11.0
	canvas.draw_set_transform(center, angle,
		Vector2(scale * (1.0 + mouth * 0.10), scale * (1.0 - mouth * 0.06)))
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
