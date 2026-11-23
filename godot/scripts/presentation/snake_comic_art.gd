class_name SnakeComicArt
extends RefCounted
## Manifest-driven PNG sprites. One MultiMesh per part type, no per-segment nodes.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
const MANIFEST_PATH := "res://assets/snake_6_worlds/manifest.json"
const ASSET_ROOT := "res://assets/snake_6_worlds/"
const THEME_BY_SKIN := {
	"retro_comic": "01_ruinen",
	"cyber_comic": "02_neon_city",
	"jungle_comic": "03_dschungel",
	"volcano_comic": "04_vulkan",
	"underwater_comic": "05_unterwasser",
	"space_comic": "06_weltraum",
}
const BATCH_TYPES := ["body_large", "body_medium", "body_small",
	"taper_large_to_medium", "taper_medium_to_small"]
const DRAW_ORDER := ["body_large", "taper_large_to_medium", "body_medium",
	"taper_medium_to_small", "body_small"]
const MAX_INSTANCES := 800
const CURVE_SAMPLES := 4
const MAX_CURVE_INSTANCES := MAX_INSTANCES * CURVE_SAMPLES
const MAX_EFFECTS := 8

static var _manifest_cache: Dictionary = {}

var skin_id: String = ""
var theme_id: String = ""
var entries: Dictionary = {}
var batches: Dictionary = {}
var effect_batch: MultiMesh
var _quad: ArrayMesh
var _layout_length: int = -1
var _layout: Array[String] = []
var _part_transforms: Array[Transform2D] = []
var _part_types: Array[String] = []
var _next_instance: Dictionary = {}
var _backbone_batch: MultiMesh
var _joint_batch: MultiMesh


func _init() -> void:
	_quad = _make_quad()
	_backbone_batch = _new_batch(MAX_CURVE_INSTANCES)
	_backbone_batch.mesh = _make_backbone_strip()
	_joint_batch = _new_batch(MAX_INSTANCES)
	_joint_batch.mesh = _make_joint_mesh()


func configure(identifier: String) -> bool:
	var selected_theme: String = str(THEME_BY_SKIN.get(identifier, ""))
	if selected_theme.is_empty():
		return false
	if skin_id == identifier and not entries.is_empty():
		return true
	var manifest: Dictionary = _load_manifest()
	if manifest.is_empty():
		return false
	var loaded: Dictionary = {}
	for raw_entry in manifest.get("assets", []):
		if str(raw_entry.get("theme", "")) != selected_theme:
			continue
		if str(raw_entry.get("type", "")).begins_with("curve_"):
			continue
		var entry: Dictionary = raw_entry.duplicate(true)
		entry.texture = load(ASSET_ROOT + str(entry.file)) as Texture2D
		if entry.texture == null:
			push_error("Comic skin texture failed to load: " + ASSET_ROOT + str(entry.file))
			return false
		loaded[str(entry.type)] = entry
	for type in ["head_idle", "body_large", "body_medium", "body_small",
			"taper_large_to_medium", "taper_medium_to_small", "tail_tip", "effect"]:
		if not loaded.has(type):
			push_error("Comic skin manifest is missing %s/%s." % [selected_theme, type])
			return false
	var new_batches: Dictionary = {}
	for type in BATCH_TYPES:
		new_batches[type] = _new_batch(MAX_INSTANCES)
	var new_effect_batch := _new_batch(MAX_EFFECTS)
	entries = loaded
	batches = new_batches
	effect_batch = new_effect_batch
	skin_id = identifier
	theme_id = selected_theme
	_layout_length = -1
	return true


func draw(canvas: CanvasItem, positions: PackedVector2Array, cells: Array[Vector2i],
		head_angle: float, cell_size: float, phase: float, effects_enabled: bool,
		rhythm: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE,
		depths: PackedFloat32Array = PackedFloat32Array(), offset: Vector2 = Vector2.ZERO) -> void:
	if entries.is_empty() or positions.is_empty() or positions.size() != cells.size():
		return
	var part_layout: Array[String] = _layout_for_length(positions.size())
	if _part_transforms.size() != positions.size():
		_part_transforms.resize(positions.size())
		_part_types.resize(positions.size())
	for index in range(positions.size()):
		_part_transforms[index] = Transform2D.IDENTITY
		_part_types[index] = ""
	for type in batches:
		(batches[type] as MultiMesh).visible_instance_count = 0
	var body_scale: float = _part_scale(entries["body_large"], "body_large", cell_size)
	_next_instance.clear()
	for type in BATCH_TYPES:
		_next_instance[type] = 0
	_update_backbone_batches(positions, cells, cell_size, tint, depths, offset)
	if _backbone_batch.visible_instance_count > 0:
		canvas.draw_multimesh(_backbone_batch, null)
	if _joint_batch.visible_instance_count > 0:
		canvas.draw_multimesh(_joint_batch, null)
	for index in range(1, positions.size() - 1):
		var part_type: String = _part_type_at(index, cells, part_layout)
		if not batches.has(part_type):
			continue
		var entry: Dictionary = entries[part_type]
		var texture: Texture2D = entry.texture
		var transform: Transform2D = _part_transform(index, part_type, entry, texture,
			positions, cells, cell_size)
		var instance_index: int = int(_next_instance[part_type])
		if instance_index >= MAX_INSTANCES:
			continue
		var depth: float = float(depths[index]) if index < depths.size() else 0.0
		var instance_tint: Color = _depth_tint(tint, depth)
		transform.origin += offset
		_part_transforms[index] = transform
		_part_types[index] = part_type
		(batches[part_type] as MultiMesh).set_instance_transform_2d(instance_index, transform)
		(batches[part_type] as MultiMesh).set_instance_color(instance_index, instance_tint)
		_next_instance[part_type] = instance_index + 1
	for type in DRAW_ORDER:
		var batch: MultiMesh = batches[type]
		batch.visible_instance_count = int(_next_instance[type])
		if batch.visible_instance_count > 0:
			canvas.draw_multimesh(batch, entries[type].texture)
	var sprite_head_angle: float = head_angle + PI * 0.5
	var head_entry: Dictionary = entries["head_idle"]
	var head_scale: float = _head_scale(body_scale)
	var head_center: Vector2 = positions[0] + offset
	if positions.size() > 2 and not _part_types[1].is_empty():
		var body_entry: Dictionary = entries[_part_types[1]]
		var body_front: Vector2 = _connector_world(_part_transforms[1], body_entry, "front")
		if body_front.distance_to(positions[0] + offset) < cell_size * 2.0:
			head_center = _center_for_connector(head_entry, "rear", body_front, sprite_head_angle, head_scale)
	var head_depth: float = float(depths[0]) if not depths.is_empty() else 0.0
	canvas.draw_set_transform(head_center, sprite_head_angle, Vector2.ONE * head_scale)
	canvas.draw_texture(head_entry.texture, -head_entry.texture.get_size() * 0.5,
		_depth_tint(tint, head_depth))
	canvas.draw_set_transform(Vector2.ZERO)
	if positions.size() > 1:
		var tail_entry: Dictionary = entries["tail_tip"]
		var tail_scale: float = _part_scale(tail_entry, "tail_tip", cell_size)
		var tail_angle: float = _rotation_for(tail_entry,
			_direction_from_positions(positions, cells, positions.size() - 1, -1, cell_size))
		var tail_target: Vector2 = positions[-1] + offset
		tail_target = _tail_connector_target(positions, cells, cell_size, head_entry,
			head_center, sprite_head_angle, head_scale, tail_target)
		var tail_center: Vector2 = _center_for_connector(tail_entry, "front", tail_target, tail_angle, tail_scale)
		canvas.draw_set_transform(tail_center, tail_angle, Vector2.ONE * tail_scale)
		canvas.draw_texture(tail_entry.texture, -tail_entry.texture.get_size() * 0.5, tint)
		canvas.draw_set_transform(Vector2.ZERO)
	if effects_enabled:
		_draw_effects(canvas, positions, cell_size, phase, rhythm, depths, offset)


func _update_backbone_batches(positions: PackedVector2Array, cells: Array[Vector2i],
		cell_size: float, tint: Color, depths: PackedFloat32Array, offset: Vector2) -> void:
	_backbone_batch.visible_instance_count = 0
	_joint_batch.visible_instance_count = 0
	if positions.size() < 2 or positions.size() != cells.size():
		return
	var body_count: int = 0
	var joint_count: int = 0
	for index in range(1, positions.size() - 1):
		if not _can_round_corner(positions, cells, index, cell_size):
			continue
		var incoming: Vector2 = _segment_direction(positions, cells, index - 1, index, cell_size)
		var outgoing: Vector2 = _segment_direction(positions, cells, index, index + 1, cell_size)
		var rounding: float = _corner_radius(positions, index, cell_size)
		if rounding <= 0.01:
			continue
		var corner_fill_radius: float = _corner_fill_radius(index, cell_size, positions.size())
		var enter: Vector2 = positions[index] - incoming * rounding
		var leave: Vector2 = positions[index] + outgoing * rounding
		var control_before: Vector2 = enter + incoming * rounding * 0.55228475
		var control_after: Vector2 = leave - outgoing * rounding * 0.55228475
		var previous: Vector2 = enter
		for sample in range(1, CURVE_SAMPLES + 1):
			var amount: float = float(sample) / float(CURVE_SAMPLES)
			var point: Vector2 = enter.bezier_interpolate(control_before, control_after, leave, amount)
			body_count = _append_curve_segment(body_count, previous, point, corner_fill_radius,
				index, tint, _depth_between(depths, index - 1, index + 1), cell_size, offset)
			previous = point
		var joint_radius: float = minf(corner_fill_radius * 0.32, cell_size * 0.12)
		var joint_transform := Transform2D(0.0, Vector2.ONE * joint_radius * 2.0,
			0.0, enter.bezier_interpolate(control_before, control_after, leave, 0.5) + offset)
		_joint_batch.set_instance_transform_2d(joint_count, joint_transform)
		_joint_batch.set_instance_color(joint_count,
			_depth_tint(tint, _depth_between(depths, index - 1, index + 1)))
		joint_count += 1
	_joint_batch.visible_instance_count = joint_count
	_backbone_batch.visible_instance_count = body_count


func _append_curve_segment(instance: int, from: Vector2, to: Vector2, half_width: float,
		segment_index: int, tint: Color, depth: float, cell_size: float, offset: Vector2) -> int:
	if instance >= _backbone_batch.instance_count:
		return instance
	var distance: float = from.distance_to(to)
	if distance < 0.01:
		return instance
	var transform := Transform2D((to - from).angle(),
		Vector2(distance + cell_size * 0.18, half_width * 2.0), 0.0,
		(from + to) * 0.5 + offset)
	_backbone_batch.set_instance_transform_2d(instance, transform)
	_backbone_batch.set_instance_color(instance, _depth_tint(tint, depth))
	return instance + 1


func _corner_fill_radius(index: int, cell_size: float, segment_count: int) -> float:
	var layout: Array[String] = _layout_for_length(segment_count)
	var part_type: String = layout[index] if index < layout.size() else "body_large"
	var entry: Dictionary = entries.get(part_type, entries["body_large"])
	var bounds: Array = entry.get("alpha_bbox_xywh", [0, 0, 48, 48])
	var half_width: float = _part_scale(entry, part_type, cell_size) * float(bounds[2]) * 0.5
	return maxf(2.0, half_width)


func _segment_direction(positions: PackedVector2Array, cells: Array[Vector2i],
		first: int, second: int, cell_size: float) -> Vector2:
	var direction: Vector2 = positions[second] - positions[first]
	if direction.length_squared() < 0.01 or direction.length() > Layout.BOARD_RECT.size.length() * 0.45:
		direction = _cell_direction(cells[first], cells[second]) * cell_size
	return direction.normalized()


func _can_round_corner(positions: PackedVector2Array, cells: Array[Vector2i],
		index: int, cell_size: float) -> bool:
	return (index > 0 and index < positions.size() - 1 and _is_turn(cells, index) and
		not _is_portal_edge(cells[index - 1], cells[index]) and
		not _is_portal_edge(cells[index], cells[index + 1]) and cell_size > 0.0)


func _corner_radius(positions: PackedVector2Array, index: int, cell_size: float) -> float:
	var before: float = positions[index - 1].distance_to(positions[index])
	var after: float = positions[index].distance_to(positions[index + 1])
	return minf(cell_size * 0.22, minf(before, after) * 0.30)


func _depth_between(depths: PackedFloat32Array, first: int, last: int) -> float:
	if depths.is_empty():
		return 0.0
	var first_index: int = clampi(first, 0, depths.size() - 1)
	var last_index: int = clampi(last, 0, depths.size() - 1)
	var total: float = 0.0
	for index in range(first_index, last_index + 1):
		total += float(depths[index])
	return total / float(last_index - first_index + 1)


func _is_turn(cells: Array[Vector2i], index: int) -> bool:
	if index <= 0 or index >= cells.size() - 1:
		return false
	var toward_head: Vector2 = _cell_direction(cells[index], cells[index - 1])
	var toward_tail: Vector2 = _cell_direction(cells[index], cells[index + 1])
	return absf(toward_head.dot(toward_tail)) < 0.1


func _is_portal_edge(first: Vector2i, second: Vector2i) -> bool:
	return absi(first.x - second.x) > Layout.COLUMNS / 2 or absi(first.y - second.y) > Layout.ROWS / 2


func _tail_connector_target(positions: PackedVector2Array, cells: Array[Vector2i],
		cell_size: float, head_entry: Dictionary, head_center: Vector2,
		head_angle: float, head_scale: float, fallback: Vector2) -> Vector2:
	if positions.size() == 2 and not _is_portal_edge(cells[0], cells[1]):
		var rear := Vector2(float(head_entry.connectors.rear.position_px[0]),
			float(head_entry.connectors.rear.position_px[1]))
		var pivot := Vector2(float(head_entry.pivot_px[0]), float(head_entry.pivot_px[1]))
		return head_center + (rear - pivot).rotated(head_angle) * head_scale
	if positions.size() > 2 and not _is_portal_edge(cells[-2], cells[-1]):
		var prior_index: int = positions.size() - 2
		if not _part_types[prior_index].is_empty():
			var prior_entry: Dictionary = entries[_part_types[prior_index]]
			var prior_rear: Vector2 = _connector_world(_part_transforms[prior_index], prior_entry, "rear")
			if prior_rear.distance_to(fallback) < cell_size * 2.0:
				return prior_rear
	return fallback


func draw_preview(canvas: CanvasItem, raw_path: PackedVector2Array,
		half_width: float, phase: float = 0.0, effects_enabled: bool = true) -> void:
	if entries.is_empty() or raw_path.size() < 2:
		return
	var path := PackedVector2Array()
	for point in raw_path:
		if path.is_empty() or not point.is_equal_approx(path[-1]):
			path.append(point)
	if path.size() < 2:
		return
	var distances := PackedFloat32Array([0.0])
	for index in range(1, path.size()):
		distances.append(distances[-1] + path[index - 1].distance_to(path[index]))
	var body_entry: Dictionary = entries["body_large"]
	var body_connectors: Dictionary = body_entry.connectors
	var body_front := Vector2(float(body_connectors.front.position_px[0]), float(body_connectors.front.position_px[1]))
	var body_rear := Vector2(float(body_connectors.rear.position_px[0]), float(body_connectors.rear.position_px[1]))
	var body_scale: float = half_width * 2.0 / maxf(1.0, float(body_entry.get("body_width_px", 46.0)))
	# Subdivide the full path and align each plate between consecutive
	# connector points. The front faces the head on every bend.
	var spacing: float = maxf(2.0, body_front.distance_to(body_rear) * body_scale)
	var count: int = maxi(1, roundi(distances[-1] / spacing))
	var cursor: int = 0
	var join: Vector2 = path[0]
	var tail_direction: Vector2 = _tail_front_direction(path)
	var rear_width: float = body_scale * float(body_connectors.rear.body_width_px)
	for index in range(1, count + 1):
		var distance: float = distances[-1] * float(index) / count
		while cursor + 1 < distances.size() - 1 and distances[cursor + 1] < distance:
			cursor += 1
		var amount: float = inverse_lerp(distances[cursor], distances[cursor + 1], distance)
		var rear: Vector2 = path[cursor].lerp(path[cursor + 1], amount)
		if join.is_equal_approx(rear): continue
		var facing: Vector2 = (join - rear).normalized()
		var scale: float = join.distance_to(rear) / maxf(1.0, body_front.distance_to(body_rear))
		var angle: float = _rotation_for(body_entry, facing)
		var center: Vector2 = join - (body_front - Vector2(body_entry.pivot_px[0], body_entry.pivot_px[1])).rotated(angle) * scale
		_draw_texture(canvas, body_entry, center, angle, scale, Color.WHITE)
		join = rear
		tail_direction = facing
		rear_width = scale * float(body_connectors.rear.body_width_px)
	var head_direction: Vector2 = (path[0] - path[1]).normalized()
	var head_scale: float = _head_scale(body_scale)
	var head_angle: float = _rotation_for(entries["head_idle"], head_direction)
	var head_connector: Dictionary = entries["head_idle"].connectors.rear
	var head_pivot := Vector2(float(entries["head_idle"].pivot_px[0]), float(entries["head_idle"].pivot_px[1]))
	var head_point := Vector2(float(head_connector.position_px[0]), float(head_connector.position_px[1]))
	var head_center: Vector2 = path[0] - (head_point - head_pivot).rotated(head_angle) * head_scale
	_draw_texture(canvas, entries["head_idle"], head_center, head_angle, head_scale, Color.WHITE)
	var tail: Dictionary = entries["tail_tip"]
	var tail_scale: float = rear_width / maxf(1.0, float(tail.connectors.front.body_width_px))
	var tail_angle: float = _rotation_for(tail, tail_direction)
	var tail_front: Dictionary = tail.connectors.front
	var tail_pivot := Vector2(float(tail.pivot_px[0]), float(tail.pivot_px[1]))
	var tail_point := Vector2(float(tail_front.position_px[0]), float(tail_front.position_px[1]))
	var tail_center: Vector2 = join - (tail_point - tail_pivot).rotated(tail_angle) * tail_scale
	_draw_texture(canvas, tail, tail_center, tail_angle, tail_scale, Color.WHITE)
	if effects_enabled and skin_id == "cyber_comic":
		_draw_one_effect(canvas, path[0].lerp(path[1], 0.55), 0.0, phase, 0.45)


func part_count_for_length(length: int) -> Array[String]:
	return _layout_for_length(length).duplicate()


func _layout_for_length(length: int) -> Array[String]:
	if _layout_length == length:
		return _layout
	_layout_length = length
	_layout.clear()
	if length <= 0:
		return _layout
	_layout.append("head_idle")
	if length == 1:
		return _layout
	if length == 2:
		_layout.append("tail_tip")
		return _layout
	if length == 3:
		_layout.append("taper_medium_to_small")
		_layout.append("tail_tip")
		return _layout
	if length == 4:
		_layout.append_array(["body_large", "taper_large_to_medium", "tail_tip"])
		return _layout
	if length == 5:
		_layout.append_array(["body_large", "taper_large_to_medium", "taper_medium_to_small", "tail_tip"])
		return _layout
	if length == 6:
		_layout.append_array(["body_large", "taper_large_to_medium", "body_medium",
			"taper_medium_to_small", "tail_tip"])
		return _layout
	for _index in range(length - 6):
		_layout.append("body_large")
	_layout.append_array(["taper_large_to_medium", "body_medium", "taper_medium_to_small",
		"body_small", "tail_tip"])
	return _layout


func _draw_effects(canvas: CanvasItem, positions: PackedVector2Array, cell_size: float,
		phase: float, rhythm: Vector2, depths: PackedFloat32Array, offset: Vector2) -> void:
	var count: int = mini(MAX_EFFECTS, maxi(1, ceili(float(positions.size()) / 32.0)))
	if effect_batch.instance_count < count:
		effect_batch.instance_count = count
	var texture: Texture2D = entries["effect"].texture
	var stride: float = float(positions.size()) / float(count)
	for index in range(count):
		var segment_index: int = clampi(int((float(index) + 0.5) * stride), 0, positions.size() - 1)
		var tangent: Vector2 = _direction_from_positions(positions, [], segment_index, 1, cell_size)
		var center: Vector2 = positions[segment_index] + offset + Vector2(-tangent.y, tangent.x) * sin(phase * 1.4 + index * 2.17) * cell_size * 0.16
		var alpha: float = clampf(0.42 + sin(phase * 1.8 + index * 1.9) * 0.13 + rhythm.x * 0.18 + rhythm.y * 0.12, 0.18, 0.78)
		if segment_index < depths.size():
			alpha *= 1.0 - float(depths[segment_index]) * 0.85
		effect_batch.set_instance_transform_2d(index,
			_transform(entries["effect"], texture, center, tangent.angle() + phase * 0.08,
				cell_size / 128.0 * 0.72))
		effect_batch.set_instance_color(index, Color(1.0, 1.0, 1.0, alpha))
	effect_batch.visible_instance_count = count
	canvas.draw_multimesh(effect_batch, texture)


func _draw_one_effect(canvas: CanvasItem, position: Vector2, angle: float, phase: float, alpha: float) -> void:
	var entry: Dictionary = entries["effect"]
	var texture: Texture2D = entry.texture
	canvas.draw_set_transform(position, angle + sin(phase) * 0.08, Vector2.ONE * (0.25))
	canvas.draw_texture(texture, -texture.get_size() * 0.5, Color(1.0, 1.0, 1.0, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_texture(canvas: CanvasItem, entry: Dictionary, position: Vector2,
		angle: float, scale: float, tint: Color) -> void:
	var texture: Texture2D = entry.texture
	canvas.draw_set_transform(position, angle, Vector2.ONE * scale)
	canvas.draw_texture(texture, -Vector2(entry.pivot_px[0], entry.pivot_px[1]), tint)
	canvas.draw_set_transform(Vector2.ZERO)


func _transform(entry: Dictionary, texture: Texture2D, position: Vector2,
		angle: float, scale: float) -> Transform2D:
	var pivot := Vector2(float(entry.pivot_px[0]), float(entry.pivot_px[1]))
	var center_offset: Vector2 = (texture.get_size() * 0.5 - pivot).rotated(angle) * scale
	var origin: Vector2 = position + center_offset
	var scaled_size: Vector2 = texture.get_size() * scale
	return Transform2D(angle, scaled_size, 0.0, origin)


func _rotation_for(entry: Dictionary, desired_front: Vector2) -> float:
	var connectors: Dictionary = entry.get("connectors", {})
	var front: Variant = connectors.get("front")
	if front == null or desired_front.is_zero_approx():
		return 0.0
	var normal := Vector2(float(front.outward_normal[0]), float(front.outward_normal[1])).normalized()
	return desired_front.angle() - normal.angle()


func _tail_front_direction(positions: PackedVector2Array) -> Vector2:
	if positions.size() < 2:
		return Vector2.ZERO
	return (positions[-2] - positions[-1]).normalized()


func _part_scale(entry: Dictionary, type: String, cell_size: float) -> float:
	var bounds: Array = entry.get("alpha_bbox_xywh", [0, 0, 48, 48])
	var visible_width: float = maxf(1.0, float(bounds[2]))
	var width_factor: float = 1.0
	if type in ["body_medium", "taper_medium_to_small"]:
		width_factor = 0.75
	elif type in ["body_small", "tail_tip"]:
		width_factor = 0.50
	return cell_size * width_factor / visible_width


func _part_type_at(index: int, cells: Array[Vector2i], layout: Array[String]) -> String:
	var type: String = layout[index]
	return "body_large" if type.begins_with("curve_") else type


func _part_transform(index: int, part_type: String, entry: Dictionary, texture: Texture2D,
		positions: PackedVector2Array, cells: Array[Vector2i], cell_size: float) -> Transform2D:
	var direction: Vector2 = positions[index - 1] - positions[index]
	if (index > 0 and index < positions.size() - 1 and _is_turn(cells, index) and
			not _is_portal_edge(cells[index - 1], cells[index]) and
			not _is_portal_edge(cells[index], cells[index + 1])):
		var toward_head: Vector2 = direction.normalized()
		var toward_tail: Vector2 = positions[index + 1] - positions[index]
		if toward_tail.length_squared() < 0.01 or toward_tail.length() > Layout.BOARD_RECT.size.length() * 0.45:
			toward_tail = _cell_direction(cells[index], cells[index + 1]) * cell_size
		var tangent: Vector2 = (toward_head - toward_tail.normalized()).normalized()
		if not tangent.is_zero_approx():
			direction = tangent
	if direction.length_squared() < 0.01 or direction.length() > Layout.BOARD_RECT.size.length() * 0.45:
		direction = _cell_direction(cells[index], cells[index - 1]) * cell_size
	var angle: float = _rotation_for(entry, direction.normalized())
	return _transform(entry, texture, positions[index], angle, _part_scale(entry, part_type, cell_size))


func _head_scale(body_scale: float) -> float:
	var head_bounds: Array = entries["head_idle"].alpha_bbox_xywh
	var body_bounds: Array = entries["body_large"].alpha_bbox_xywh
	var head_visible_width: float = float(head_bounds[2])
	var body_visible_width: float = float(body_bounds[2])
	return body_scale * body_visible_width * 1.22 / maxf(head_visible_width, 1.0)


func _connector_world(transform: Transform2D, entry: Dictionary, side: String) -> Vector2:
	var connector: Dictionary = entry.connectors[side]
	var texture: Texture2D = entry.texture
	var point := Vector2(float(connector.position_px[0]), float(connector.position_px[1])) - texture.get_size() * 0.5
	var normalized := Vector2(point.x / maxf(1.0, texture.get_width()),
		point.y / maxf(1.0, texture.get_height()))
	return transform.origin + transform.x * normalized.x + transform.y * normalized.y


func _center_for_connector(entry: Dictionary, side: String, target: Vector2,
		angle: float, scale: float) -> Vector2:
	var connector: Dictionary = entry.connectors[side]
	var texture: Texture2D = entry.texture
	var point := Vector2(float(connector.position_px[0]), float(connector.position_px[1])) - texture.get_size() * 0.5
	return target - point.rotated(angle) * scale


func _new_batch(capacity: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.use_colors = true
	batch.mesh = _quad
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	return batch


func _make_backbone_strip() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var row_offsets := [-0.5, -0.36, 0.0, 0.36, 0.5]
	var row_colors := [Color("101820"), Color("263741"), Color("a0b0b5"),
		Color("263741"), Color("101820")]
	for along in [-0.5, 0.5]:
		for row in range(row_offsets.size()):
			vertices.append(Vector3(along, row_offsets[row], 0.0))
			colors.append(row_colors[row])
	for row in range(row_offsets.size() - 1):
		var first: int = row
		var second: int = row + row_offsets.size()
		indices.append_array(PackedInt32Array([first, second, first + 1,
			first + 1, second, second + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_joint_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var radii := [0.5, 0.36, 0.18, 0.0]
	var ring_colors := [Color("101820"), Color("a6b5ba"), Color("101820")]
	for ring in range(radii.size() - 1):
		for step in range(8):
			var point := Vector2.from_angle(float(step) * TAU / 8.0)
			vertices.append(Vector3(point.x * float(radii[ring]), point.y * float(radii[ring]), 0.0))
			colors.append(ring_colors[ring])
	for ring in range(radii.size() - 2):
		var outer: int = ring * 8
		var inner: int = (ring + 1) * 8
		for step in range(8):
			var next: int = (step + 1) % 8
			indices.append_array(PackedInt32Array([outer + step, outer + next, inner + step,
				outer + next, inner + next, inner + step]))
	var center_index: int = vertices.size()
	vertices.append(Vector3.ZERO)
	colors.append(ring_colors[-1])
	var inner_ring: int = (radii.size() - 2) * 8
	for step in range(8):
		indices.append_array(PackedInt32Array([inner_ring + step, inner_ring + (step + 1) % 8, center_index]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_quad() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0),
		Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0),
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN,
	])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _cell_direction(from_cell: Vector2i, to_cell: Vector2i) -> Vector2:
	var difference: Vector2i = to_cell - from_cell
	if absi(difference.x) > Layout.COLUMNS / 2:
		difference.x -= signi(difference.x) * Layout.COLUMNS
	if absi(difference.y) > Layout.ROWS / 2:
		difference.y -= signi(difference.y) * Layout.ROWS
	return Vector2(difference).normalized()


func _direction_from_positions(positions: PackedVector2Array, cells: Array,
		index: int, neighbor_offset: int, cell_size: float) -> Vector2:
	var neighbor_index: int = clampi(index + neighbor_offset, 0, positions.size() - 1)
	var direction: Vector2 = positions[neighbor_index] - positions[index]
	if direction.length_squared() < 0.01 or direction.length() > Layout.BOARD_RECT.size.length() * 0.45:
		if not cells.is_empty() and index < cells.size() and neighbor_index < cells.size():
			direction = _cell_direction(cells[index], cells[neighbor_index]) * cell_size
	if direction.length_squared() < 0.01:
		return Vector2.RIGHT
	return direction.normalized()


func _depth_tint(tint: Color, depth: float) -> Color:
	if depth <= 0.0:
		return tint
	var shade := tint.lerp(Color("77649c", tint.a), clampf(depth * 0.78, 0.0, 0.78))
	shade.a = tint.a * lerpf(1.0, 0.66, clampf(depth, 0.0, 1.0))
	return shade


func _load_manifest() -> Dictionary:
	if not _manifest_cache.is_empty():
		return _manifest_cache
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Comic sprite manifest is missing: " + MANIFEST_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not parsed is Dictionary or not parsed.get("assets", []) is Array:
		push_error("Comic sprite manifest is invalid: " + MANIFEST_PATH)
		return {}
	_manifest_cache = parsed
	return _manifest_cache
