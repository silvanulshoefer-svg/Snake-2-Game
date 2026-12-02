extends RefCounted
## Authored boss artwork. Only the snapshot supplies cells and hazard phases.
## Hybrid artwork follows the interpolated trail independently of collision geometry.

const Balance = preload("res://scripts/enemies/boss_balance.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const LaserBeam = preload("res://scripts/presentation/laser_beam_art.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const ComicAssets = preload("res://scripts/presentation/boss_comic_assets.gd")
const INK := Color("111923")
const RIM := Color("f2f4e8")
const WARNING := Color("ff637a")
const HOT := Color("ff886f")
const TURN_SECONDS := 0.18
const FINISH_SECONDS := 0.8
const ART_SIZE_FACTOR := float(Balance.SEGMENT_SIZE) / 3.0
const PIPE_WIDTH := 38.0 * ART_SIZE_FACTOR
const SEGMENT_ART_HALF := 40.5
const SEGMENT_ART_SCALE: float = Layout.CELL_SIZE * Balance.SEGMENT_SIZE / (SEGMENT_ART_HALF * 2.0)


static func segment_cells(segment: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var cell: Vector2i = segment.get("cell", Vector2i(-9, -9))
	for y in range(Balance.SEGMENT_SIZE):
		for x in range(Balance.SEGMENT_SIZE):
			var at := cell + Vector2i(x, y)
			if at.x >= 0 and at.y >= 0 and at.x < Layout.COLUMNS and at.y < Layout.ROWS:
				cells.append(at)
	return cells


static func segment_rect(segment: Dictionary) -> Rect2:
	var cell: Vector2i = segment.get("cell", Vector2i(-9, -9))
	return Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2.ONE * Layout.CELL_SIZE * Balance.SEGMENT_SIZE)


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
		if cells.size() != Balance.SEGMENT_SIZE * Balance.SEGMENT_SIZE:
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


## The real collision hull. The sprites/pipe are narrower than the 4x4 parts,
## so without this plate a lethal edge lane could look free (Randlücke).
static func hull_plate(state: Dictionary) -> Dictionary:
	var cells: Dictionary = {}
	if not bool(state.get("body_lethal", false)):
		return {"cells": [], "edges": []}
	for spot in state.get("body_cells", []):
		if spot is Vector2i and spot.x >= 0 and spot.y >= 0 and spot.x < Layout.COLUMNS and spot.y < Layout.ROWS:
			cells[spot] = true
	var edges: Array[PackedVector2Array] = []
	var half := Layout.CELL_SIZE * 0.5
	for spot: Vector2i in cells:
		var center := Layout.cell_center(spot)
		for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if cells.has(spot + side): continue
			var normal := Vector2(side) * half
			var along := Vector2(-side.y, side.x) * half
			edges.append(PackedVector2Array([center + normal - along, center + normal + along]))
	return {"cells": cells.keys(), "edges": edges}


static func update_pipe(pipe: Line2D, state: Dictionary, appearance: Dictionary,
		actors: Array[Dictionary]) -> void:
	if actors.size() < 2:
		pipe.visible = false
		return
	var head_path: Array = state.get("head_path", [])
	var tail_index: int = head_path.find(actors[-1].segment.cell)
	if tail_index < 1 or head_path[0] != actors[0].segment.cell:
		pipe.visible = false
		return
	var centers := PackedVector2Array()
	for cell: Vector2i in head_path:
		centers.append(Layout.cell_center(cell) + Vector2.ONE * Layout.CELL_SIZE * (Balance.SEGMENT_SIZE - 1) * 0.5)
	# The model has already committed the new step. Slide a fixed-length
	# window from the previous pose along this trail, including the old tail.
	var start := 0.0
	var previous: Array = state.get("previous_segments", [])
	if previous.size() == actors.size() and previous[0].cell == head_path[1]:
		var old_tail: Vector2i = previous[-1].cell
		if tail_index + 1 == centers.size() and (old_tail - Vector2i(head_path[tail_index])).length_squared() == 1:
			centers.append(Layout.cell_center(old_tail) + Vector2.ONE * Layout.CELL_SIZE * (Balance.SEGMENT_SIZE - 1) * 0.5)
		if tail_index + 1 < centers.size():
			start = 1.0 - float(actors[0].get("visual_progress", 1.0))
	elif previous.size() == actors.size() and previous[1].cell != actors[1].segment.cell:
		var old_head: Vector2i = previous[0].cell
		var new_head: Vector2i = head_path[0]
		if (old_head - new_head).length_squared() == 1 and old_head != head_path[1]:
			centers.insert(0, Layout.cell_center(old_head) + Vector2.ONE * Layout.CELL_SIZE * (Balance.SEGMENT_SIZE - 1) * 0.5)
			start = float(actors[0].get("visual_progress", 1.0))
	# Submitting identical points also rebuilds the Line2D render mesh.
	# Compare the small input trail and fractional step before sampling it.
	var geometry_key := [centers, start, tail_index]
	if pipe.get_meta("trail_geometry", []) != geometry_key:
		pipe.set_meta("trail_geometry", geometry_key)
		_update_pipe_points(pipe, centers, start, tail_index)
	var stage := clampi(int(state.get("boss_phase", 1)), 1, 3)
	var tint := INK.lerp(appearance.accent, 0.46).lerp(HOT, (stage - 1) * 0.24)
	if pipe.default_color != tint: pipe.default_color = tint
	var fade: float = 1.0 - clampf(float(state.get("finish_progress", 0.0)), 0.0, 1.0) * 0.92 \
		if String(state.get("phase", "")) == "finished" else 1.0
	if pipe.modulate.a != fade: pipe.modulate.a = fade
	pipe.visible = true


static func _update_pipe_points(pipe: Line2D, centers: PackedVector2Array, start: float, tail_index: int) -> void:
	var points := PackedVector2Array()
	const SAMPLES_PER_CELL := 16
	points.resize(tail_index * SAMPLES_PER_CELL + 1)
	for i in range(points.size()):
		points[i] = _trail_point(centers, start + float(i) / SAMPLES_PER_CELL)
	pipe.points = points


static func _trail_point(points: PackedVector2Array, position: float) -> Vector2:
	var i := mini(floori(position), points.size() - 2)
	var first := points[i]
	var last := points[i + 1]
	var before := points[i - 1] if i > 0 else first * 2.0 - last
	var after := points[i + 2] if i + 2 < points.size() else last * 2.0 - first
	var t := position - i
	# Shared tangents at each grid point keep turns continuous.
	return first.bezier_interpolate(first + (last - before) / 6.0,
		last - (after - first) / 6.0, last, t)


static func _path_sample(path: PackedVector2Array, fraction: float) -> Vector2:
	var index := clampf(fraction, 0.0, 1.0) * (path.size() - 1)
	var lower := floori(index)
	return path[lower].lerp(path[mini(lower + 1, path.size() - 1)], index - lower)


static func draw_boss(v, state: Dictionary, appearance: Dictionary, seconds: float,
		regions: Array[Dictionary], phase_age: float, rhythm: float, path: PackedVector2Array) -> void:
	var actors: Array[Dictionary] = []
	for region in regions:
		if String(region.kind) == "actor":
			actors.append(region)
		else:
			draw_hazard(v, region, appearance, seconds)
	if actors.is_empty():
		return
	var plate: Dictionary = hull_plate(state)
	for spot: Vector2i in plate.cells:
		v.draw_rect(Rect2(Layout.cell_center(spot) - Vector2.ONE * Layout.CELL_SIZE * 0.5, Vector2.ONE * Layout.CELL_SIZE), Color(WARNING, 0.10))
	for edge: PackedVector2Array in plate.edges:
		v.draw_line(edge[0], edge[1], Color(WARNING, 0.55), 2.0, true)
	var stage: int = clampi(int(state.get("boss_phase", 1)), 1, 3)
	var energy: Color = (appearance.accent as Color).lerp(HOT, [0.0, 0.2, 0.78][stage - 1])
	# Only luminous detail colours change; hull geometry and attack warnings do not.
	energy = energy.lerp(RIM, clampf(rhythm, 0.0, 1.0) * 0.12)
	var finishing: bool = String(state.get("phase", "")) == "finished"
	var intro: bool = String(state.get("phase", "")) == "intro"
	var amount: float = clampf(float(state.get("finish_progress", 0.0)), 0.0, 1.0) if finishing else 0.0
	var build: float = clampf(float(state.get("intro_progress", 1.0)), 0.0, 1.0) if intro else 1.0
	var centers: Array[Vector2] = []
	for region in actors:
		centers.append(region.get("visual_center", region.actor_center))
	var fade: float = 1.0 - amount * 0.92 if finishing else 1.0
	var world := String(appearance.background_id)
	if path.size() > 1:
		var spans := (actors.size() - 1) * 2
		for i in range(actors.size()):
			centers[i] = _path_sample(path, float(i) / (actors.size() - 1))
		for i in range(spans):
			_draw_part(v, world, "joint", _path_sample(path, (float(i) + 0.5) / spans), 0.0, fade)
		for i in range(1, spans):
			var fraction := float(i) / spans
			var tangent := _path_sample(path, fraction - 0.22 / spans) - _path_sample(path, fraction + 0.22 / spans)
			var seam := _path_sample(path, fraction)
			# The small piston travel is normal to the same spline as the armour.
			seam += tangent.normalized().orthogonal() * sin(seconds*4.-i*.74) * .65 * build * fade
			_draw_part(v, world, "armor", seam, tangent.angle() + PI * 0.5, fade)
	var lasers: Array = state.get("lasers", [])
	var live := not lasers.is_empty()
	if path.size() > 1 and (live or stage >= 2):
		# Packets follow the exact interpolated pipe, tail to head.
		for packet in (4 if live else 2):
			var travel := fposmod(seconds*(.92 if live else .39)+packet/(4. if live else 2.),1.)
			var at := _path_sample(path,1.-travel)
			Ink.stamp(v,at,18.+travel*12.,Ink.GLINT,travel,Color(energy,fade*.84))
	for i in range(1, centers.size() - 1):
		var glint := pow(maxf(0.0, cos(seconds * 5.0 - i * 0.85)), 6)
		if glint > 0.18:
			v.draw_circle(centers[i], 2.0 + 1.8 * glint, Color(energy, glint * fade * build))
	if finishing:
		for i in centers.size():
			var f := clampf(amount*1.7-i*.10,0.,1.)
			if f>0. and f<1.: Ink.stamp(v,centers[i],42.+55.*f,Ink.DUST,f,Color(Color.WHITE,sin(PI*f)))
		preload("res://scripts/presentation/impact_art.gd").burst(v, centers[0], amount, 60.0, energy, 10)
	# "Kopfdreher": the model already swapped head and tail in place. During
	# the turn each end cross-fades its old part into its new one while it
	# spins half a turn; collision cells are untouched by this drawing.
	var turning: bool = bool(state.get("head_turn_active", false)) and not finishing
	var turn: float = smoothstep(0.0, 1.0, clampf(float(state.get("head_turn_progress", 1.0)), 0.0, 1.0)) if turning else 1.0
	for index in [actors.size() - 1, 0]:
		var region: Dictionary = actors[index]
		var angle := float(region.get("visual_angle", region.actor_angle))
		var part := "head" if index == 0 else "tail"
		if turning:
			var old_part := "tail" if index == 0 else "head"
			var spin: float = PI * (1.0 - turn)
			_draw_part(v, world, old_part, centers[index], angle + PI * 0.5 + spin, fade * (1.0 - turn))
			_draw_part(v, world, part, centers[index], angle + PI * 0.5 + spin, fade * turn)
			Ink.stamp(v, centers[index], 30.0 + 24.0 * turn, Ink.VOLTAGE, turn, Color(energy, sin(PI * turn) * fade))
			v.draw_arc(centers[index], 34.0 * ART_SIZE_FACTOR, spin, spin + PI * 1.4, 24,
				Color(RIM, sin(PI * turn) * 0.85 * fade), 2.0, true)
		else:
			_draw_part(v, world, part, centers[index], angle + PI * 0.5, fade)
	for index in range(actors.size() - 1, -1, -1):
		var region: Dictionary = actors[index]
		var angle := float(region.get("visual_angle", region.actor_angle))
		if stage >= 2:
			var overlay := ComicAssets.phase_texture(stage, "segment")
			if overlay != null:
				var overlay_size: Vector2 = ComicAssets.display_size("phase", "segment") * ART_SIZE_FACTOR / SEGMENT_ART_SCALE
				v.draw_set_transform(centers[index], angle, Vector2.ONE * SEGMENT_ART_SCALE)
				v.draw_texture_rect(overlay, Rect2(-overlay_size * 0.5, overlay_size), false,
					Color(1.0, 1.0, 1.0, fade * 0.9))
				v.draw_set_transform(Vector2.ZERO)
		var delayed_build: float = clampf(build * 1.5 - float(index) * 0.075, 0.0, 1.0)
		v.draw_set_transform(centers[index], angle, Vector2.ONE * 0.9 * SEGMENT_ART_SCALE)
		if index == 0:
			_charge(v, state, energy, seconds)
		if intro or finishing:
			var assembly := delayed_build if intro else clampf(amount * 1.6 - index * 0.08, 0.0, 1.0)
			Ink.spiral(v, Vector2.ZERO, 33.0, assembly, 6, energy, intro, 0.65)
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
			var sweep := phase_age / .55 - float(region.segment_index)*.055
			if sweep > 0. and sweep < .65:
				Ink.stamp(v,centers[int(region.segment_index)],35.+sweep*52.,Ink.VOLTAGE,sweep,Color(energy,sin(PI*sweep/.65)))
			v.draw_arc(centers[int(region.segment_index)], region.body_rect.size.x * 0.39,
				seconds * 2.0, seconds * 2.0 + PI * 1.5, 24, Color(energy, pulse_fade), 2.0, true)
	_draw_emitters(v, state, energy, seconds)


static func _draw_part(v, world: String, part: String, center: Vector2, angle: float, fade: float) -> void:
	var texture := ComicAssets.boss_texture("machine_worm", world, part)
	if texture == null:
		return
	var size := ComicAssets.display_size("machine_worm", part) * ART_SIZE_FACTOR
	v.draw_set_transform(center, angle)
	v.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color(1.0, 1.0, 1.0, fade))
	v.draw_set_transform(Vector2.ZERO)


static func _charge(v, state: Dictionary, energy: Color, time: float) -> void:
	var warning: bool = false
	var active: bool = false
	var charge := 0.0
	for laser in state.get("lasers", []):
		warning = warning or String(laser.get("phase", "")) == "warning"
		active = active or String(laser.get("phase", "")) == "active"
		if laser.get("phase") == "warning":
			charge = maxf(charge, 1.0 - clampf(float(laser.get("remaining", 0.0)) / maxf(0.01, float(laser.get("warning_duration", 1.0))), 0.0, 1.0))
	if not warning and not active:
		return
	Ink.stamp(v, Vector2(25, 0), 29.0 if warning else 37.0,
		Ink.SIGHT if warning else Ink.BLAST, time * 1.4)
	# Capacitor vanes close around the aperture; the rotating highlight continues at full charge.
	for i in 3:
		var angle := time * 2.4 + i * TAU / 3
		v.draw_arc(Vector2(24,0), 12.0 - charge * 4.0, angle, angle + 0.68, 7, Color(energy, 0.5 + charge * 0.45), 1.8, true)
	var radius: float = 8.0 + sin(time * 15) * 1.3
	v.draw_arc(Vector2(24, 0), radius, -1.6, 1.6, 18, RIM if active else WARNING, 2.0, true)
	for side in [-1.0, 1.0]:
		v.draw_line(Vector2(6, side * 7), Vector2(19, side * 4), energy if active else WARNING, 1.8, true)
	if active:
		v.draw_circle(Vector2(31, 0), 3.0, RIM, true, -1, true)
	elif warning:
		var travel := fposmod(time * 2.6, 1.0)
		for side in [-1.0, 1.0]:
			var point := Vector2(8, side * 8).lerp(Vector2(24, 0), travel)
			v.draw_circle(point, 1.5, Color(RIM, sin(PI * travel)))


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
	if kind == "boss_laser":
		if active: v.draw_rect(rect, Color(color, 0.16))
		else: v._draw_warning_frame(rect, pulse, color)
		var axis: Vector2i = region.get("axis", Vector2i.RIGHT)
		var charge := 1.0 - smoothstep(.06,maxf(.08,float(region.get("warning_duration",1.))),float(region.get("remaining",0.)))
		LaserBeam.draw(v, rect, axis, LaserBeam.WORM_ACTIVE if active else LaserBeam.WARNING,
			color, seconds, 1.0 if active else charge)
		return
	else:
		if active:
			v.draw_rect(rect.grow(-1.5), Color(INK, 0.75))
			v.draw_rect(rect.grow(-2.5), Color(color, 0.30 + pulse * 0.12))
		else:
			color = Color("ff9b72")
		Ink.tile(v, rect, Ink.FRACTURE if active else Ink.SIGHT, seconds * 0.65, Color(color, 0.65))
		v.draw_rect(rect.grow(-3.5), color, false, 1.4, true)
		if active:
			var pop := 1.0 - clampf((float(region.get("duration", 0.0)) - float(region.get("remaining", 0.0))) / 0.32, 0.0, 1.0)
			if pop > 0.0: Ink.spiral(v, center, 20.0, 1.0 - pop, 4, color)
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
		var cells: Array = laser.get("cells", [])
		if not cells.is_empty() and not active:
			Ink.stamp(v, Layout.cell_center(cells.back()), 36.0, Ink.SIGHT, seconds * 0.65, WARNING)
		v.draw_circle(center, 9.0, INK, true, -1, true)
		v.draw_arc(center, 7.0, seconds * 3, seconds * 3 + PI * 1.6, 18, energy if active else WARNING, 2.0, true)
		v.draw_circle(center, 3.5, RIM if active else WARNING, true, -1, true)


static func _poly(v, points: PackedVector2Array, color: Color, edge: Color, width: float) -> void:
	v.draw_colored_polygon(points, color)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	v.draw_polyline(loop, INK, width + 1.8, true)
	v.draw_polyline(loop, edge, width, true)
