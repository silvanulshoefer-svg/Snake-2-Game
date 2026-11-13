extends RefCounted
## Authored boss artwork. Only the snapshot supplies cells and hazard phases.
## Seven authored 3x3 plates follow the existing interpolated segment tracks.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const ComicAssets = preload("res://scripts/presentation/boss_comic_assets.gd")
const INK := Color("111923")
const RIM := Color("f2f4e8")
const WARNING := Color("ffda86")
const HOT := Color("ff886f")
const TURN_SECONDS := 0.18
const FINISH_SECONDS := 0.8
const PIPE_WIDTH := 126.0
const SEGMENT_ART_HALF := 40.5
const SEGMENT_ART_SCALE: float = Layout.CELL_SIZE * 3.0 / (SEGMENT_ART_HALF * 2.0)


static func segment_cells(segment: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var cell: Vector2i = segment.get("cell", Vector2i(-9, -9))
	for y in range(3):
		for x in range(3):
			var at := cell + Vector2i(x, y)
			if at.x >= 0 and at.y >= 0 and at.x < Layout.COLUMNS and at.y < Layout.ROWS:
				cells.append(at)
	return cells


static func segment_rect(segment: Dictionary) -> Rect2:
	var cell: Vector2i = segment.get("cell", Vector2i(-9, -9))
	return Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2.ONE * Layout.CELL_SIZE * 3.0)


static func segment_pose(index: int, segments: Array[Dictionary], fallback_angle: float) -> Dictionary:
	var count: int = segments.size()
	var part: String = "head" if index == 0 else "tail" if index == count - 1 else "body"
	var angle: float = fallback_angle
	if index == count - 1:
		angle = wrapf(fallback_angle + PI, -PI, PI)
	elif index > 0 and index < count - 1:
		var current: Dictionary = segments[index]
		var to_head: Vector2i = _neighbor_axis(
			segments[index - 1].cell - current.cell,
			Vector2i(current.get("heading", Vector2i.RIGHT)))
		var to_tail: Vector2i = _neighbor_axis(
			segments[index + 1].cell - current.cell,
			-Vector2i(segments[index + 1].get("heading", Vector2i.RIGHT)))
		if to_head.x * to_tail.x + to_head.y * to_tail.y == 0:
			part = "curve"
			angle = _curve_angle(to_head, to_tail)
	return {"part": part, "angle": angle, "scale": Vector2.ONE * SEGMENT_ART_SCALE}


static func _neighbor_axis(delta: Vector2i, fallback: Vector2i) -> Vector2i:
	if absi(delta.x) > absi(delta.y):
		return Vector2i(signi(delta.x), 0)
	if absi(delta.y) > absi(delta.x):
		return Vector2i(0, signi(delta.y))
	if fallback.x != 0:
		return Vector2i(signi(fallback.x), 0)
	if fallback.y != 0:
		return Vector2i(0, signi(fallback.y))
	return Vector2i.RIGHT


static func _curve_angle(to_head: Vector2i, to_tail: Vector2i) -> float:
	for quarter_turn in range(4):
		var angle: float = quarter_turn * PI * 0.5
		var left: Vector2i = _rotate_cardinal(Vector2i.LEFT, angle)
		var down: Vector2i = _rotate_cardinal(Vector2i.DOWN, angle)
		if (left == to_head and down == to_tail) or (left == to_tail and down == to_head):
			return angle
	return 0.0


static func _rotate_cardinal(direction: Vector2i, angle: float) -> Vector2i:
	var rotated: Vector2 = Vector2(direction).rotated(angle)
	return Vector2i(roundi(rotated.x), roundi(rotated.y))


static func geometry(state: Dictionary) -> Array[Dictionary]:
	var regions: Array[Dictionary] = []
	if String(state.get("phase", "waiting")) == "waiting":
		return regions
	for effect in state.get("effect_cells", []):
		if not effect is Dictionary or not effect.get("cell") is Vector2i:
			continue
		var cell: Vector2i = effect.cell
		if cell.x < 0 or cell.y < 0 or cell.x >= Layout.COLUMNS or cell.y >= Layout.ROWS:
			continue
		var region: Dictionary = effect.duplicate(true)
		region["kind"] = "danger" if String(effect.get("phase", "warning")) == "active" else "warning"
		region["effect_kind"] = String(effect.get("kind", ""))
		region["rect"] = Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
			Vector2.ONE * Layout.CELL_SIZE)
		regions.append(region)
	var index: int = 0
	for segment in state.get("segments", []):
		if not segment is Dictionary:
			continue
		var cells: Array[Vector2i] = segment_cells(segment)
		# An incomplete/outside footprint is never silently depicted as safe.
		if cells.size() != 9:
			continue
		var rect: Rect2 = segment_rect(segment)
		var heading: Vector2i = segment.get("heading", Vector2i.RIGHT)
		regions.append({"kind": "actor", "boss_segment": true, "segment_index": index,
			"cell": segment.cell, "rect": rect, "body_rect": rect, "body_cells": cells,
			"actor_rect": rect.grow(-0.5), "actor_center": rect.get_center(),
			"actor_angle": Vector2(heading).angle(), "actor_scale": 1.0,
			"local_body_bounds": Rect2(-rect.size * 0.5, rect.size),
			"long_chaser": false, "state": state, "segment": segment,
			"visual_key": "machine_worm/segment/%d" % index})
		index += 1
	return regions


static func update_pipe(pipe: Line2D, state: Dictionary, appearance: Dictionary,
		actors: Array[Dictionary]) -> void:
	if actors.size() < 2:
		pipe.visible = false
		return
	var head_path: Array = state.get("head_path", [])
	var anchor_indices: Array[int] = []
	for actor in actors:
		var anchor_index: int = head_path.find(actor.segment.cell)
		if anchor_index < 0 or (not anchor_indices.is_empty() and anchor_index <= anchor_indices.back()):
			push_error("Machine worm pipe requires ordered segment anchors in head_path.")
			pipe.visible = false
			return
		anchor_indices.append(anchor_index)
	if anchor_indices.back() >= head_path.size():
		push_error("Machine worm pipe path does not reach its tail anchor.")
		pipe.visible = false
		return

	var centers := PackedVector2Array()
	var actor_index: int = 0
	for path_index in range(anchor_indices.back() + 1):
		while actor_index + 1 < anchor_indices.size() and path_index > anchor_indices[actor_index + 1]:
			actor_index += 1
		var next_actor_index: int = mini(actor_index + 1, actors.size() - 1)
		var interval: int = anchor_indices[next_actor_index] - anchor_indices[actor_index]
		var amount: float = float(path_index - anchor_indices[actor_index]) / float(interval) if interval > 0 else 0.0
		var cell: Vector2i = head_path[path_index]
		var center: Vector2 = Layout.cell_center(cell) + Vector2.ONE * Layout.CELL_SIZE
		var from_segment: Dictionary = actors[actor_index].segment
		var from_center: Vector2 = segment_rect(from_segment).get_center()
		var from_offset: Vector2 = Vector2(actors[actor_index].get("visual_center", from_center)) - from_center
		var to_segment: Dictionary = actors[next_actor_index].segment
		var to_center: Vector2 = segment_rect(to_segment).get_center()
		var to_offset: Vector2 = Vector2(actors[next_actor_index].get("visual_center", to_center)) - to_center
		centers.append(center + from_offset.lerp(to_offset, amount))

	if centers.size() < 2:
		pipe.visible = false
		return
	var points: PackedVector2Array = centers

	var texture := ComicAssets.boss_texture("machine_worm", String(appearance.background_id), "body")
	if texture == null:
		pipe.visible = false
		return
	if pipe.texture != texture:
		pipe.texture = texture
	if pipe.points != points:
		pipe.points = points
	pipe.modulate = Color(1.0, 1.0, 1.0,
		1.0 - clampf(float(state.get("finish_progress", 0.0)), 0.0, 1.0) * 0.92
		if String(state.get("phase", "")) == "finished" else 1.0)
	pipe.visible = true


static func draw_boss(v, state: Dictionary, appearance: Dictionary, seconds: float,
		regions: Array[Dictionary], phase_age: float, rhythm: float = 0.0) -> void:
	var actors: Array[Dictionary] = []
	for region in regions:
		if String(region.kind) == "actor":
			actors.append(region)
		else:
			draw_hazard(v, region, appearance, seconds)
	if actors.is_empty():
		return
	var stage: int = clampi(int(state.get("boss_phase", 1)), 1, 3)
	var energy: Color = (appearance.accent as Color).lerp(HOT, [0.0, 0.2, 0.78][stage - 1])
	# Only luminous detail colours change; hull geometry and attack warnings do not.
	energy = energy.lerp(RIM, clampf(rhythm, 0.0, 1.0) * 0.12)
	var finishing: bool = String(state.get("phase", "")) == "finished"
	var intro: bool = String(state.get("phase", "")) == "intro"
	var amount: float = clampf(float(state.get("finish_progress", 0.0)), 0.0, 1.0) if finishing else 0.0
	var build: float = clampf(float(state.get("intro_progress", 1.0)), 0.0, 1.0) if intro else 1.0
	var centers: Array[Vector2] = []
	var segments: Array[Dictionary] = []
	for region in actors:
		centers.append(region.get("visual_center", region.actor_center))
		segments.append(region.segment)
	var fade: float = 1.0 - amount * 0.92 if finishing else 1.0
	for index in range(actors.size() - 1, -1, -1):
		var region: Dictionary = actors[index]
		var pose: Dictionary = segment_pose(index, segments,
			float(region.get("visual_angle", region.actor_angle)))
		var part: String = String(pose.part)
		if index == 0 or index == actors.size() - 1:
			var texture := ComicAssets.boss_texture("machine_worm", String(appearance.background_id), part)
			if texture != null:
				var local_size: Vector2 = ComicAssets.display_size("machine_worm", part) / SEGMENT_ART_SCALE
				var rect := Rect2(-local_size * 0.5, local_size)
				v.draw_set_transform(centers[index], float(pose.angle), pose.scale)
				v.draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, fade))
				v.draw_set_transform(Vector2.ZERO)
		if stage >= 2:
			var overlay := ComicAssets.phase_texture(stage, "segment")
			if overlay != null:
				var overlay_size: Vector2 = ComicAssets.display_size("phase", "segment") / SEGMENT_ART_SCALE
				v.draw_set_transform(centers[index], float(pose.angle), pose.scale)
				v.draw_texture_rect(overlay, Rect2(-overlay_size * 0.5, overlay_size), false,
					Color(1.0, 1.0, 1.0, fade * 0.9))
				v.draw_set_transform(Vector2.ZERO)
		var delayed_build: float = clampf(build * 1.5 - float(index) * 0.075, 0.0, 1.0)
		v.draw_set_transform(centers[index], float(pose.angle), pose.scale * 0.9)
		_hull(v, energy, stage, seconds, index, delayed_build, finishing, amount,
			bool(state.get("body_lethal", false)))
		v.draw_set_transform(Vector2.ZERO)
		v.draw_set_transform(centers[index], float(pose.angle),
			Vector2.ONE * 0.9 * SEGMENT_ART_SCALE)
		if index == 0:
			_charge(v, state, energy, seconds)
		if intro or finishing:
			var radius: float = 28.0 + sin((delayed_build if intro else amount) * PI) * 10.0
			v.draw_arc(Vector2.ZERO, radius, seconds * 2.0 + index,
				seconds * 2.0 + index + PI * 1.5, 26,
				Color(RIM, 0.9 if intro else 1.0 - amount), 1.7, true)
		if stage == 3 and not finishing:
			_overheat(v, energy, seconds, index, String(appearance.background_id))
		v.draw_set_transform(Vector2.ZERO)
	if phase_age < 0.55 and not intro and not finishing:
		for region in actors:
			var pulse_fade: float = (1.0 - phase_age / 0.55) * 0.7
			var offset: Vector2 = centers[int(region.segment_index)] - Vector2(region.actor_center)
			var pulse_rect := Rect2((region.body_rect as Rect2).position + offset,
				(region.body_rect as Rect2).size)
			v.draw_rect(pulse_rect.grow(-5.0), Color(energy, pulse_fade), false, 2.0, true)
	_draw_emitters(v, state, energy, seconds)


static func _hull(v, energy: Color, stage: int, seconds: float, index: int,
		build: float, finishing: bool, amount: float, lethal: bool) -> void:
	var fade: float = 1.0 - amount * 0.92 if finishing else 1.0
	# Deliberately fixed corners complete the square danger footprint even when
	# the authored plate has chamfers. Intro/finish corners use harmless teal.
	var border: Color = Color("8de2cd") if not lethal or finishing else HOT.darkened(0.12)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var at := Vector2(sx, sy) * 40.5
			v.draw_line(at, at - Vector2(sx * 5.5, 0), Color(border, fade * 0.75), 1.1, true)
			v.draw_line(at, at - Vector2(0, sy * 5.5), Color(border, fade * 0.75), 1.1, true)
	var wave: float = 0.5 + 0.5 * sin(seconds * (3.0 + stage * 2.0) - index * 0.9)
	for sign_value in [-1.0, 1.0]:
		for slot in range(3):
			var at := Vector2(-15.0 + slot * 15.0, sign_value * 34.0)
			v.draw_line(at, at + Vector2(7.0, 0), Color(energy, fade * (0.25 + wave * 0.7)), 2.0, true)
	if stage >= 2:
		# Extra reactor rails identify phase two even between laser attacks.
		for sign_value in [-1.0, 1.0]:
			v.draw_arc(Vector2.ZERO, 33.0, sign_value * 0.3, sign_value * 0.3 + 0.7, 11,
				Color(energy, fade * (0.6 + wave * 0.3)), 2.2, true)
	for pip in range(stage):
		v.draw_circle(Vector2(-7.0 + float(pip) * 7.0, -30.0), 1.8, Color(energy, fade), true, -1, true)
	if build < 1.0:
		var scan: float = lerpf(-37.0, 37.0, build)
		v.draw_line(Vector2(-26, scan), Vector2(26, scan), Color(RIM, 0.8), 1.8, true)


static func _robot(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	_poly(v, _cut_square(25, 7), a.body, RIM, 1.0)
	for sign_value in [-1.0, 1.0]:
		_poly(v, PackedVector2Array([Vector2(-23, sign_value * 17), Vector2(-11, sign_value * 27), Vector2(16, sign_value * 24), Vector2(25, sign_value * 13)]), a.shade, a.body, 1.0)
		for x in [-15, -7, 1]:
			v.draw_line(Vector2(x, sign_value * 20), Vector2(x + 3, sign_value * 24), Color(INK, 0.9), 2.2, true)
	if head:
		_poly(v, PackedVector2Array([Vector2(2, -22), Vector2(27, -16), Vector2(34, -8), Vector2(34, 8), Vector2(27, 16), Vector2(2, 22)]), a.shade, a.accent, 1.2)
		for side in [-1.0, 1.0]:
			v.draw_line(Vector2(12, side * 10), Vector2(27, side * 8), INK, 6, true)
			v.draw_line(Vector2(13, side * 10), Vector2(27, side * 8), e, 2.8, true)
			v.draw_circle(Vector2(28, side * 3), 2.3, RIM, true, -1, true)
		v.draw_rect(Rect2(24, -3, 9, 6), INK)
	elif tail:
		_poly(v, PackedVector2Array([Vector2(-34, 0), Vector2(-13, -23), Vector2(20, -18), Vector2(25, 0), Vector2(20, 18), Vector2(-13, 23)]), a.shade, a.accent, 1.2)
		v.draw_line(Vector2(-27, 0), Vector2(15, 0), e, 2.5, true)
	else:
		_reactor(v, e, a.detail, time, index, stage, 13.0)
		for x in [-18, 17]:
			for y in [-13, 13]: v.draw_circle(Vector2(x, y), 2, RIM, true, -1, true)


static func _centipede(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	for side in [-1.0, 1.0]:
		for leg in range(3):
			var x: float = -18 + leg * 15
			var gait: float = sin(time * (7 + stage * 2) - index * 0.9 + leg) * 3.0
			_wire(v, Vector2(x, side * 13), Vector2(x - 8 + gait, side * 26), a.body, 4.2)
			_wire(v, Vector2(x - 8 + gait, side * 26), Vector2(x - 3 + gait, side * 30), a.detail, 2.0)
	_poly(v, PackedVector2Array([Vector2(-25, -10), Vector2(-13, -24), Vector2(13, -24), Vector2(28, -9), Vector2(28, 9), Vector2(13, 24), Vector2(-13, 24), Vector2(-25, 10)]), a.body, RIM, 1.0)
	for x in [-15, -3, 9]:
		v.draw_arc(Vector2(x, 0), 17.0, -1.1, 1.1, 12, a.shade, 3.0, true)
		v.draw_line(Vector2(x, -12), Vector2(x + 6, -9), e.darkened(0.2), 1.5, true)
	if head:
		for side in [-1.0, 1.0]:
			_wire(v, Vector2(17, side * 12), Vector2(28, side * 19), a.detail, 2.1)
			v.draw_circle(Vector2(24, side * 8), 4.4, INK, true, -1, true)
			v.draw_circle(Vector2(25, side * 8), 2.6, e, true, -1, true)
			_wire(v, Vector2(26, side * 5), Vector2(32, side * 10), a.shade, 3.0)
	elif tail:
		for side in [-1.0, 1.0]: _wire(v, Vector2(-17, side * 9), Vector2(-29, side * 15), a.detail, 2.8)
	else:
		v.draw_circle(Vector2(-3, 0), 5, a.shade, true, -1, true)
		v.draw_circle(Vector2(-3, 0), 2.7 + absf(sin(time * 3 - index)) * 0.7, e, true, -1, true)


static func _alien(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	_poly(v, PackedVector2Array([Vector2(-28, 0), Vector2(-20, -16), Vector2(-4, -27), Vector2(21, -22), Vector2(30, 0), Vector2(21, 22), Vector2(-4, 27), Vector2(-20, 16)]), a.body, a.detail, 1.1)
	for side in [-1.0, 1.0]:
		_poly(v, PackedVector2Array([Vector2(-16, side * 12), Vector2(-22, side * 22), Vector2(-6, side * 30), Vector2(13, side * 26), Vector2(5, side * 15)]), a.shade, RIM, 0.8)
		v.draw_line(Vector2(-12, side * 21), Vector2(6, side * 24), e, 1.4, true)
	if head:
		_poly(v, PackedVector2Array([Vector2(-2, -14), Vector2(17, -19), Vector2(30, -5), Vector2(32, 0), Vector2(30, 5), Vector2(17, 19), Vector2(-2, 14)]), a.shade, a.accent, 1.1)
		for side in [-1.0, 1.0]:
			v.draw_circle(Vector2(17, side * 8), 6.0, INK, true, -1, true)
			v.draw_circle(Vector2(18, side * 8), 3.3, e, true, -1, true)
			v.draw_line(Vector2(12, side * 7), Vector2(23, side * 7), a.detail, 1.2, true)
		v.draw_circle(Vector2(29, 0), 3.2, a.detail, true, -1, true)
	elif tail:
		_poly(v, PackedVector2Array([Vector2(-33, 0), Vector2(-13, -17), Vector2(14, -11), Vector2(20, 0), Vector2(14, 11), Vector2(-13, 17)]), a.shade, e, 1.2)
		for side in [-1.0, 1.0]: v.draw_arc(Vector2(-4, 0), 17, side * 0.4, side * 0.4 + 1.5, 15, a.detail, 1.6, true)
	else:
		_reactor(v, e, a.detail, time * 0.7, index, stage, 13.5)
		v.draw_arc(Vector2.ZERO, 21, time * 0.6 + index, time * 0.6 + index + 3.8, 26, a.accent, 1.2, true)


static func _pixel(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	_poly(v, PackedVector2Array([Vector2(-28, -14), Vector2(-21, -14), Vector2(-21, -26), Vector2(20, -26), Vector2(20, -19), Vector2(28, -19), Vector2(28, 19), Vector2(20, 19), Vector2(20, 26), Vector2(-21, 26), Vector2(-21, 14), Vector2(-28, 14)]), a.body, RIM, 1.0)
	for side in [-1.0, 1.0]:
		v.draw_rect(Rect2(-16, side * 19 - 4, 29, 8), a.shade)
		for slot in range(3):
			var color: Color = e if slot == int(time * (3 + stage) + index) % 3 else (a.shade as Color).lightened(0.1)
			v.draw_rect(Rect2(-13 + slot * 10, side * 19 - 2, 5, 4), color)
	if head:
		v.draw_rect(Rect2(3, -13, 28, 26), a.shade)
		v.draw_rect(Rect2(18, -10, 14, 6), INK)
		v.draw_rect(Rect2(18, 4, 14, 6), INK)
		v.draw_rect(Rect2(21, -9, 9, 3), e)
		v.draw_rect(Rect2(21, 6, 9, 3), e)
		v.draw_rect(Rect2(25, -3, 8, 6), a.detail)
	elif tail:
		_poly(v, PackedVector2Array([Vector2(-33, -5), Vector2(-23, -5), Vector2(-23, -14), Vector2(-11, -14), Vector2(-11, -21), Vector2(19, -21), Vector2(19, 21), Vector2(-11, 21), Vector2(-11, 14), Vector2(-23, 14), Vector2(-23, 5), Vector2(-33, 5)]), a.shade, e, 1.0)
		v.draw_rect(Rect2(-17, -3, 28, 6), e)
	else:
		v.draw_rect(Rect2(-13, -13, 26, 26), INK)
		v.draw_rect(Rect2(-10, -10, 20, 20), a.detail)
		v.draw_rect(Rect2(-6, -6, 12, 12), e)
		v.draw_rect(Rect2(-2, -2, 4, 4), RIM)


static func _lava(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	_poly(v, PackedVector2Array([Vector2(-29, -8), Vector2(-19, -27), Vector2(1, -30), Vector2(24, -19), Vector2(32, 0), Vector2(21, 24), Vector2(-3, 29), Vector2(-26, 18)]), a.shade, a.body, 1.3)
	for side in [-1.0, 1.0]:
		_poly(v, PackedVector2Array([Vector2(-21, side * 8), Vector2(-10, side * 24), Vector2(10, side * 23), Vector2(19, side * 10), Vector2(1, side * 4)]), (a.body as Color).darkened(0.12), RIM.darkened(0.4), 0.8)
		var line := PackedVector2Array([Vector2(-23, side * 4), Vector2(-9, side * 10), Vector2(-2, side * 5), Vector2(17, side * 12), Vector2(28, side * 3)])
		v.draw_polyline(line, Color("ee6845"), 3.5, true)
		v.draw_polyline(line, Color(e, 0.65 + 0.3 * sin(time * (4 + stage) - index)), 1.4, true)
	if head:
		_poly(v, PackedVector2Array([Vector2(6, -14), Vector2(27, -12), Vector2(33, 0), Vector2(27, 12), Vector2(6, 14), Vector2(13, 0)]), a.shade, e, 1.1)
		for side in [-1.0, 1.0]:
			v.draw_line(Vector2(17, side * 8), Vector2(28, side * 5), INK, 5, true)
			v.draw_line(Vector2(18, side * 8), Vector2(28, side * 5), RIM.lerp(e, 0.25), 2, true)
	elif tail:
		_poly(v, PackedVector2Array([Vector2(-33, 0), Vector2(-16, -19), Vector2(17, -17), Vector2(23, 0), Vector2(17, 17), Vector2(-16, 19)]), a.shade, a.body, 1.3)
		v.draw_line(Vector2(-27, 0), Vector2(15, 0), e, 2.0, true)
	else:
		v.draw_circle(Vector2.ZERO, 11, INK, true, -1, true)
		_poly(v, _star(9 + sin(time * 3 - index), 6, 6), e, a.detail, 1.0)


static func _eel(v, a: Dictionary, e: Color, time: float, index: int, head: bool, tail: bool, stage: int) -> void:
	_poly(v, PackedVector2Array([Vector2(-30, 0), Vector2(-22, -18), Vector2(-5, -25), Vector2(18, -22), Vector2(31, -8), Vector2(31, 8), Vector2(18, 22), Vector2(-5, 25), Vector2(-22, 18)]), a.body, RIM, 1.1)
	for side in [-1.0, 1.0]:
		_poly(v, PackedVector2Array([Vector2(-17, side * 12), Vector2(-23, side * 25), Vector2(-4, side * (29 + sin(time * 5 - index))), Vector2(11, side * 24), Vector2(5, side * 15)]), a.shade, a.detail, 0.8)
		for x in [-14, -5, 4]:
			v.draw_line(Vector2(x, side * 9), Vector2(x - 3, side * 17), a.shade, 2, true)
			v.draw_circle(Vector2(x + 1, side * 19), 1.6, e, true, -1, true)
	if head:
		_poly(v, PackedVector2Array([Vector2(4, -17), Vector2(27, -12), Vector2(34, 0), Vector2(27, 12), Vector2(4, 17), Vector2(11, 0)]), a.shade, a.accent, 1.1)
		for side in [-1.0, 1.0]:
			v.draw_circle(Vector2(21, side * 7), 4.1, INK, true, -1, true)
			v.draw_circle(Vector2(22, side * 7), 2.4, e, true, -1, true)
			_wire(v, Vector2(27, side * 3), Vector2(32, side * 10), a.detail, 1.6)
		v.draw_line(Vector2(22, 0), Vector2(33, 0), a.detail, 1.4, true)
	elif tail:
		_poly(v, PackedVector2Array([Vector2(-34, -1), Vector2(-20, -10), Vector2(-13, -23), Vector2(13, -13), Vector2(22, 0), Vector2(13, 13), Vector2(-13, 23), Vector2(-20, 10)]), a.shade, a.detail, 1.0)
		v.draw_line(Vector2(-28, 0), Vector2(12, 0), e, 1.6, true)
	else:
		_reactor(v, e, a.detail, time * 0.6, index, stage, 10.0)
		for side in [-1.0, 1.0]: v.draw_arc(Vector2.ZERO, 18, side * 0.5, side * 0.5 + 1.8, 18, a.accent, 1.1, true)


static func _charge(v, state: Dictionary, energy: Color, time: float) -> void:
	var warning: bool = false
	var active: bool = false
	for laser in state.get("lasers", []):
		warning = warning or String(laser.get("phase", "")) == "warning"
		active = active or String(laser.get("phase", "")) == "active"
	if not warning and not active:
		return
	var radius: float = 8.0 + sin(time * 15) * 1.3
	v.draw_arc(Vector2(24, 0), radius, -1.6, 1.6, 18, RIM if active else WARNING, 2.0, true)
	for side in [-1.0, 1.0]:
		v.draw_line(Vector2(6, side * 7), Vector2(19, side * 4), energy if active else WARNING, 1.8, true)
	if active:
		v.draw_circle(Vector2(31, 0), 3.0, RIM, true, -1, true)


static func _overheat(v, energy: Color, time: float, index: int, world: String) -> void:
	# Bounded sparks remain within the hull, including during diagonal turns.
	for spark in range(3):
		var t: float = fmod(time * 1.7 + index * 0.17 + spark * 0.31, 1.0)
		var angle: float = spark * 2.1 + index * 0.8 + sin(time * 2) * 0.2
		var at: Vector2 = Vector2.from_angle(angle) * (18 + t * 12)
		var tint: Color = Color(energy.lerp(RIM, 0.5), (1.0 - t) * 0.9)
		if world == "paper":
			v.draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * 2.0), tint)
		else:
			v.draw_line(at, at + Vector2.from_angle(angle + 0.5) * (1.5 + t * 2), tint, 1.2, true)
	var arc := PackedVector2Array([Vector2(-18, -18), Vector2(-10, -22 + sin(time * 17 + index) * 2), Vector2(-4, -15), Vector2(4, -22), Vector2(16, -18)])
	v.draw_polyline(arc, Color(energy, 0.4 + absf(sin(time * 11 + index)) * 0.4), 1.1, true)


static func draw_hazard(v, region: Dictionary, a: Dictionary, seconds: float) -> void:
	var rect: Rect2 = region.rect
	var center: Vector2 = rect.get_center()
	var active: bool = String(region.kind) == "danger"
	var kind: String = String(region.get("effect_kind", ""))
	var pulse: float = 0.5 + 0.5 * sin(seconds * (19.0 if active else 8.0))
	var color: Color = HOT.lerp(a.detail, 0.12) if active else WARNING
	v.draw_rect(rect.grow(-1.5), Color(INK, 0.75))
	v.draw_rect(rect.grow(-2.5), Color(color, 0.30 + pulse * 0.12 if active else 0.10 + pulse * 0.07))
	if kind == "boss_laser":
		var axis: Vector2i = region.get("axis", Vector2i.RIGHT)
		var along: Vector2 = Vector2(axis).normalized()
		if along == Vector2.ZERO: along = Vector2.RIGHT
		var reach: float = Layout.CELL_SIZE * 0.5 - 1.5
		var side: Vector2 = along.orthogonal()
		v.draw_line(center - along * reach, center + along * reach, INK, 9.0 if active else 4.0, true)
		v.draw_line(center - along * reach, center + along * reach, color, 6.0 if active else 1.6, true)
		if active:
			v.draw_line(center - along * reach, center + along * reach, RIM, 2.0, true)
		else:
			for sign_value in [-1.0, 1.0]:
				v.draw_line(center + side * sign_value * 8 - along * 4, center + side * sign_value * 8 + along * 4, Color(color, 0.65), 1.0, true)
	else:
		v.draw_rect(rect.grow(-3.5), color, false, 1.4, true)
		if active:
			var block := PackedVector2Array([center + Vector2(-8, -6), center + Vector2(-3, -10), center + Vector2(8, -6), center + Vector2(10, 5), center + Vector2(3, 10), center + Vector2(-8, 7)])
			_poly(v, block, (a.shade as Color).darkened(0.2), color, 1.1)
			v.draw_line(center + Vector2(-5, -2), center + Vector2(4, 3), RIM, 1.4, true)
		else:
			for side in [-1.0, 1.0]:
				v.draw_line(center + Vector2(-6, side * 6), center + Vector2(6, -side * 6), color, 1.4, true)
	# The timer bar is inside the cell and reads as charge/expiry, not a gridline.
	var duration: float = maxf(0.001, float(region.get("duration", 1.0)))
	var ratio: float = clampf(float(region.get("remaining", duration)) / duration, 0.0, 1.0)
	v.draw_rect(Rect2(rect.position + Vector2(5, 22), Vector2(18.0 * ratio, 1.5)), Color(color, 0.9))


static func _draw_emitters(v, state: Dictionary, energy: Color, seconds: float) -> void:
	for laser in state.get("lasers", []):
		var origin: Vector2i = laser.get("origin", Vector2i(-1, -1))
		if origin.x < 0 or origin.y < 0 or origin.x >= Layout.COLUMNS or origin.y >= Layout.ROWS:
			continue
		var active: bool = String(laser.get("phase", "warning")) == "active"
		var center: Vector2 = Layout.cell_center(origin)
		v.draw_circle(center, 9.0, INK, true, -1, true)
		v.draw_arc(center, 7.0, seconds * 3, seconds * 3 + PI * 1.6, 18, energy if active else WARNING, 2.0, true)
		v.draw_circle(center, 3.5, RIM if active else WARNING, true, -1, true)


static func _reactor(v, energy: Color, detail: Color, time: float, index: int, stage: int, radius: float) -> void:
	v.draw_circle(Vector2.ZERO, radius + 3, INK, true, -1, true)
	v.draw_arc(Vector2.ZERO, radius, time * (1 + stage * 0.3) - index, time * (1 + stage * 0.3) - index + PI * 1.65, 28, energy, 2.3, true)
	v.draw_arc(Vector2.ZERO, radius - 4.0, -time * 1.5 + index, -time * 1.5 + index + PI * 1.5, 24, detail, 1.5, true)
	v.draw_circle(Vector2.ZERO, 3.0 + absf(sin(time * 3 - index)) * 0.6, RIM, true, -1, true)


static func _wire(v, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	v.draw_line(from, to, INK, width + 1.8, true)
	v.draw_line(from, to, color, width, true)


static func _poly(v, points: PackedVector2Array, color: Color, edge: Color, width: float) -> void:
	v.draw_colored_polygon(points, color)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	v.draw_polyline(loop, INK, width + 1.8, true)
	v.draw_polyline(loop, edge, width, true)


static func _cut_square(half: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half + cut, -half), Vector2(half - cut, -half),
		Vector2(half, -half + cut), Vector2(half, half - cut), Vector2(half - cut, half),
		Vector2(-half + cut, half), Vector2(-half, half - cut), Vector2(-half, -half + cut)])


static func _pixel_hull() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-40, -24), Vector2(-32, -24), Vector2(-32, -40),
		Vector2(24, -40), Vector2(24, -32), Vector2(40, -32), Vector2(40, 24),
		Vector2(32, 24), Vector2(32, 40), Vector2(-24, 40), Vector2(-24, 32), Vector2(-40, 32)])


static func _star(radius: float, inner: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count * 2):
		points.append(Vector2.from_angle(float(index) * PI / count) * (radius if index % 2 == 0 else inner))
	return points
