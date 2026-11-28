extends RefCounted
## Pure snapshot artwork for rounds 17–19. Bodies are authored independently
## for each world and fitted uniformly into the model's actual occupied cells.
## The view supplies a separate, pauseable visual clock; the snapshot alone
## decides which cells and phases may be drawn as hazardous.

const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const IDS := ["arsonist", "gravity_core", "summoner"]
const BODY_BOUNDS := Rect2(-34, -34, 68, 68)
const GRAVITY_BOUNDS := Rect2(-40, -40, 80, 80)
const INK := Color("101923")
const RIM := Color("f0ece3")
const WARNING := Color("f8d181")
const GRAVITY := Color("bca6ff")
const FIRE := Color("ff9a65")
## Geometry is owned by the view and released with it. Only nine fixed meshes
## (three arc widths, three corner frames, diamond, chevrons and spark) are cached.
## The original curve points, colors and visual clock remain authoritative.
static func _gravity_arc_mesh(v, width: float) -> ArrayMesh:
	var key: String = "arc/%s" % width
	var cache: Dictionary = v.get_meta("_gravity_meshes", {})
	if cache.has(key): return cache[key]
	var paths: Array[PackedVector2Array] = []
	for radius in [4.0, 8.7]:
		for side in [0.0, PI]:
			var points := PackedVector2Array()
			for index in range(14):
				points.append(Vector2.from_angle(side + 1.8 * float(index) / 13.0) * radius)
			paths.append(points)
	return _gravity_stroke_mesh(v, key, paths, width)


static func _gravity_stroke_mesh(v, key: String, paths: Array[PackedVector2Array], width: float) -> ArrayMesh:
	var cache: Dictionary = v.get_meta("_gravity_meshes", {})
	if cache.has(key): return cache[key]
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	# Match the native line renderer's compensated stroke and alpha feather;
	# an uncompensated opaque center would make the cached artwork look heavier.
	var core_width: float = lerpf(width * 0.5, width - 0.625, clampf((width - 2.5) / 2.5, 0.0, 1.0))
	var feather: float = 1.25 * minf(1.0, core_width)
	var offsets: Array[float] = [-core_width * 0.5 - feather, -core_width * 0.5, core_width * 0.5, core_width * 0.5 + feather]
	for points in paths:
		var start: int = vertices.size()
		var closed: bool = points[0].is_equal_approx(points[points.size() - 1])
		var sections: int = points.size() + (0 if closed else 2)
		for section in range(sections):
			var index: int = section if closed else clampi(section - 1, 0, points.size() - 1)
			var previous: int = points.size() - 2 if index == 0 and closed else maxi(0, index - 1)
			var following: int = 1 if index == points.size() - 1 and closed else mini(points.size() - 1, index + 1)
			var before: Vector2 = (points[index] - points[previous]).normalized()
			var after: Vector2 = (points[following] - points[index]).normalized()
			if index == 0 and not closed: before = after
			if index == points.size() - 1 and not closed: after = before
			var normal: Vector2 = Vector2(-(before.y + after.y), before.x + after.x).normalized()
			var miter: float = 1.0 / maxf(0.5, normal.dot(Vector2(-after.y, after.x)))
			var cap: bool = not closed and section in [0, sections - 1]
			var center: Vector2 = points[index] + (after * feather * (-1.0 if section == 0 else 1.0) if cap else Vector2.ZERO)
			for band in range(4):
				var at: Vector2 = center + normal * offsets[band] * miter
				vertices.append(Vector3(at.x, at.y, 0.0))
				colors.append(Color(1.0, 1.0, 1.0, 0.0 if cap or band in [0, 3] else 1.0))
		for index in range(sections - 1):
			for band in range(3):
				var a: int = start + index * 4 + band
				indices.append_array(PackedInt32Array([a, a + 1, a + 4, a + 1, a + 5, a + 4]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cache[key] = mesh
	v.set_meta("_gravity_meshes", cache)
	return mesh


static func _gravity_corner_mesh(v, inset: float, length: float, width: float) -> ArrayMesh:
	var key: String = "corner/%s/%s/%s" % [inset, length, width]
	var cache: Dictionary = v.get_meta("_gravity_meshes", {})
	if cache.has(key): return cache[key]
	var inner := Rect2(Vector2.ONE * (-Layout.CELL_SIZE * 0.5 + inset), Vector2.ONE * (Layout.CELL_SIZE - inset * 2.0))
	var paths: Array[PackedVector2Array] = []
	for corner in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var at: Vector2 = inner.position + inner.size * corner
		var inward := Vector2(1.0 if corner.x == 0 else -1.0, 1.0 if corner.y == 0 else -1.0)
		paths.append(PackedVector2Array([at + Vector2(inward.x * length, 0), at, at + Vector2(0, inward.y * length)]))
	return _gravity_stroke_mesh(v, key, paths, width)


static func _gravity_chevron_mesh(v) -> ArrayMesh:
	var cache: Dictionary = v.get_meta("_gravity_meshes", {})
	if cache.has("chevrons"): return cache.chevrons
	var paths: Array[PackedVector2Array] = []
	for y in [-3, 3]:
		paths.append(PackedVector2Array([Vector2(-3, y - 2), Vector2(0, y), Vector2(3, y - 2)]))
	return _gravity_stroke_mesh(v, "chevrons", paths, 1.2)


static func draw_gravity_spark(v, region: Dictionary, seconds: float) -> void:
	if String(region.get("phase", "active")) != "active": return
	var cache: Dictionary = v.get_meta("_gravity_meshes", {})
	var mesh: ArrayMesh
	if cache.has("spark"):
		mesh = cache.spark
	else:
		var vertices := PackedVector3Array([Vector3.ZERO])
		var colors := PackedColorArray([Color.WHITE])
		var indices := PackedInt32Array()
		for radius in [0.8, 1.45]:
			for index in range(16):
				var at: Vector2 = Vector2.from_angle(TAU * float(index) / 16.0) * radius
				vertices.append(Vector3(at.x, at.y, 0.0))
				colors.append(Color(1.0, 1.0, 1.0, 1.0 if radius == 0.8 else 0.0))
		for index in range(16):
			var a: int = 1 + index
			var b: int = 1 + (index + 1) % 16
			indices.append_array(PackedInt32Array([0, a, b, a, a + 16, b, a + 16, b + 16, b]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		cache["spark"] = mesh
		v.set_meta("_gravity_meshes", cache)
	var seed: float = float(region.cell.x * 3 + region.cell.y * 7)
	var progress: float = fmod(seconds * 0.8 + seed * 0.12, 1.0)
	var at: Vector2 = region.rect.get_center() + Vector2.from_angle(seed) * (8 - progress * 6)
	v.draw_mesh(mesh, null, Transform2D(0.0, at), Color("f4f5e9"))


static func draw_actor(v, enemy_id: String, a: Dictionary, seconds: float, state: Dictionary) -> void:
	var step: float = float((state.get("_visual", {}) as Dictionary).get("gait", sin(seconds * 6.0)))
	match enemy_id:
		"arsonist": _arsonist(v, a, step)
		"gravity_core": _gravity_core(v, a, seconds)
		"summoner": _summoner(v, a, step)
	draw_actor_overlay(v, enemy_id, state)


static func draw_actor_overlay(v, enemy_id: String, state: Dictionary) -> void:
	if enemy_id not in IDS:
		return
	if String(state.get("phase", "")) in ["attack_warning", "summon_warning"]:
		# A small charging crest leaves the enemy silhouette readable.
		v.draw_arc(Vector2.ZERO, 25.5, -2.8, -0.35, 20, INK, 3.4, true)
		v.draw_arc(Vector2.ZERO, 25.5, -2.8, -0.35, 20, WARNING, 1.4, true)


static func _arsonist(v, a: Dictionary, step: float) -> void:
	var body: Color = a.body
	var shade: Color = a.shade
	var accent: Color = a.accent
	var detail: Color = a.detail
	match String(a.design):
		"flame_robot":
			for side in [-1, 1]:
				v._box(Rect2(-14, side * 18.0 - 5, 25, 10), shade)
				for x in [-10, -2, 6]: v._disc(Vector2(x, side * 18), 2.6, body)
			v._box(Rect2(-17, -12, 29, 24), body)
			v._box(Rect2(-12, -8, 10, 16), shade)
			for y in [-4, 1, 6]: v.draw_line(Vector2(-10, y), Vector2(-4, y), accent, 1.4, true)
			v._box(Rect2(8, -6, 15, 12), shade)
			v._box(Rect2(18, -8, 5, 16), detail)
			_flame(v, Vector2(2, 0), 8.0, FIRE, accent, step)
		"fire_beetle":
			for side in [-1, 1]:
				for x in [-12, -2, 9]:
					v._wire(Vector2(x, side * 8), Vector2(x - 4 + step, side * 22), shade, 2.8)
				v._wire(Vector2(14, side * 4), Vector2(22, side * 13), body, 1.7)
			v._disc(Vector2(-6, 0), 15, body)
			v.draw_arc(Vector2(-6, 0), 10, -1.9, 1.9, 24, shade, 1.6, true)
			v.draw_line(Vector2(-20, 0), Vector2(6, 0), shade, 1.6, true)
			for y in [-7, 7]: v._disc(Vector2(-9, y), 3.3, Color("ffc274"))
			v._disc(Vector2(14, 0), 7.0, shade)
			v._eyes(Vector2(17, 0), accent, 3.2)
		"plasma_entity":
			for index in range(6):
				var angle: float = float(index) * TAU / 6.0
				var end: Vector2 = Vector2.from_angle(angle) * (22 + step)
				v._wire(Vector2.from_angle(angle + 0.4) * 10, end, detail, 2.0)
				v._disc(end, 2.1, accent)
			v._poly(v._star(17.5, 12.0, 7, 0.2), body)
			v._disc(Vector2.ZERO, 10.0, shade)
			v.draw_arc(Vector2.ZERO, 7.0, -1.0, 3.8, 24, detail, 2.0, true)
			_flame(v, Vector2(2, 0), 8.0, accent, detail, step)
		"pixel_fire_wisp":
			_poly(v, [Vector2(-19, 15), Vector2(-19, -3), Vector2(-13, -3), Vector2(-13, -16), Vector2(-6, -16), Vector2(-6, -24), Vector2(1, -24), Vector2(1, -12), Vector2(9, -12), Vector2(9, -19), Vector2(16, -19), Vector2(16, -4), Vector2(22, -4), Vector2(22, 15), Vector2(13, 23), Vector2(-8, 23)], detail)
			v._box(Rect2(-10, -3, 22, 20), body)
			v.draw_rect(Rect2(-6, 1, 5, 6), INK)
			v.draw_rect(Rect2(5, 1, 5, 6), INK)
			v.draw_rect(Rect2(-1, 10, 5, 4), accent)
		"ember_golem":
			for side in [-1, 1]:
				_poly(v, [Vector2(-10, side * 12), Vector2(-15, side * 25), Vector2(-24, side * 20), Vector2(-22, side * 8)], shade)
			_poly(v, [Vector2(-19, -10), Vector2(-11, -21), Vector2(2, -19), Vector2(12, -23), Vector2(20, -13), Vector2(24, 0), Vector2(17, 18), Vector2(2, 23), Vector2(-14, 18), Vector2(-20, 6)], shade)
			v._wire(Vector2(-12, -14), Vector2(-3, -2), detail, 3.1)
			v._wire(Vector2(-3, -2), Vector2(-9, 17), detail, 2.3)
			v._wire(Vector2(-3, -2), Vector2(15, -8), accent, 2.3)
			v._poly(v._regular(8.5, 5), body)
			v._eyes(Vector2(13, 0), accent, 5.0)
		"thermal_angler":
			_poly(v, [Vector2(-10, 0), Vector2(-25, -14), Vector2(-22, 0), Vector2(-25, 14)], shade)
			_poly(v, [Vector2(-17, 0), Vector2(-8, -17), Vector2(6, -15), Vector2(21, -5), Vector2(23, 5), Vector2(9, 17), Vector2(-7, 17)], body)
			for side in [-1, 1]:
				_poly(v, [Vector2(-6, side * 9), Vector2(3, side * 25), Vector2(10, side * 12)], detail)
			v._wire(Vector2(8, -12), Vector2(15, -22), shade, 1.8)
			v._wire(Vector2(15, -22), Vector2(23, -19), detail, 1.5)
			v._disc(Vector2(23, -19), 2.4, FIRE)
			v._disc(Vector2(14, -3), 3.9, shade)
			v._disc(Vector2(15, -3), 2.2, accent)
			for x in [-6, 0, 6]: v._disc(Vector2(x, 5), 2.0, FIRE)


static func _gravity_core(v, a: Dictionary, seconds: float) -> void:
	var body: Color = a.body
	var shade: Color = a.shade
	var accent: Color = a.accent
	var detail: Color = a.detail
	match String(a.design):
		"gravity_reactor":
			for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
				var along := Vector2.from_angle(angle)
				v._wire(along * 16, along * 31, body, 5.0)
				v._disc(along * 31, 4.4, shade)
				v._disc(along * 31, 2.0, accent)
			v._poly(v._regular(25, 8), shade)
			v._disc(Vector2.ZERO, 19, body)
			v.draw_arc(Vector2.ZERO, 14, 0, TAU, 40, accent, 2.3, true)
			v._disc(Vector2.ZERO, 8.0, shade)
			v._poly(v._regular(4.5, 4), detail)
		"runic_monolith":
			_poly(v, [Vector2(-26, 22), Vector2(-21, -19), Vector2(-7, -33), Vector2(16, -29), Vector2(27, -13), Vector2(24, 25), Vector2(3, 34)], shade)
			_poly(v, [Vector2(-17, 17), Vector2(-14, -14), Vector2(-3, -24), Vector2(14, -19), Vector2(17, 20), Vector2(0, 27)], body)
			for y in [-13, 0, 13]:
				v._wire(Vector2(-7, y - 4), Vector2(6, y), accent, 1.8)
				v._wire(Vector2(6, y), Vector2(-4, y + 5), accent, 1.8)
			for side in [-1, 1]:
				v._leaf(float(side) * 0.65 + PI * 0.5, 30, body, detail)
		"black_hole":
			# Elliptical accretion discs are authored as ellipses, never a
			# stretched sprite; the black event horizon remains circular.
			for index in range(3):
				var points := PackedVector2Array()
				for point in range(49):
					var angle: float = float(point) * TAU / 48.0
					points.append(Vector2(cos(angle) * (34 - index * 3), sin(angle) * (14 + index * 4)))
				v.draw_polyline(points, INK, 4.0, true)
				v.draw_polyline(points, detail if index % 2 == 0 else accent, 1.8, true)
			v._disc(Vector2.ZERO, 20, INK)
			v.draw_arc(Vector2.ZERO, 22.5, -2.9, -0.2, 26, accent, 2.6, true)
			v.draw_arc(Vector2.ZERO, 26, 0.2, 2.7, 22, body, 1.8, true)
			v._disc(Vector2(28, -12), 2.0, RIM)
		"pixel_energy_sphere":
			_poly(v, [Vector2(-29, -13), Vector2(-21, -13), Vector2(-21, -25), Vector2(-10, -25), Vector2(-10, -32), Vector2(11, -32), Vector2(11, -25), Vector2(22, -25), Vector2(22, -13), Vector2(30, -13), Vector2(30, 13), Vector2(22, 13), Vector2(22, 25), Vector2(10, 25), Vector2(10, 32), Vector2(-11, 32), Vector2(-11, 25), Vector2(-22, 25), Vector2(-22, 13), Vector2(-29, 13)], body)
			v._box(Rect2(-16, -16, 32, 32), shade)
			v._box(Rect2(-9, -9, 18, 18), accent)
			v.draw_rect(Rect2(-5, -5, 10, 10), detail)
			for x in [-22, 18]: v.draw_rect(Rect2(x, -9, 5, 18), detail)
		"magma_heart":
			v._poly(_rock(34), shade)
			v._poly(_rock(24), body)
			for angle in [0.2, 1.7, 3.2, 4.7]:
				var along := Vector2.from_angle(angle)
				v._wire(along * 6, along * 17 + along.orthogonal() * 4, detail, 3.5)
				v._wire(along * 17 + along.orthogonal() * 4, along * 29, accent, 2.2)
			v._disc(Vector2.ZERO, 10, detail)
			v._disc(Vector2(-1, -1), 5, accent)
		"abyss_vortex":
			v._disc(Vector2.ZERO, 31, shade)
			for arm in range(3):
				var points := PackedVector2Array()
				for index in range(28):
					var progress: float = float(index) / 27.0
					var angle: float = float(arm) * TAU / 3.0 + progress * 4.7 + seconds * 0.5
					points.append(Vector2.from_angle(angle) * (3 + progress * 26))
				v.draw_polyline(points, INK, 6, true)
				v.draw_polyline(points, accent if arm == 1 else body, 3.2, true)
			v._disc(Vector2.ZERO, 6, detail)
			for index in range(4):
				var at := Vector2.from_angle(float(index) * TAU / 4.0 + seconds * 0.4) * 34
				v._disc(at, 1.6, accent)


static func _summoner(v, a: Dictionary, step: float) -> void:
	var body: Color = a.body
	var shade: Color = a.shade
	var accent: Color = a.accent
	var detail: Color = a.detail
	match String(a.design):
		"drone_commander":
			for side in [-1, 1]:
				v._wire(Vector2(2, side * 8), Vector2(7, side * 21), shade, 3.0)
				v._box(Rect2(-4, side * 19.0 - 5, 17, 10), body)
				v.draw_line(Vector2(0, side * 19), Vector2(9, side * 19), accent, 1.8, true)
			v._box(Rect2(-17, -13, 29, 26), shade)
			v._box(Rect2(-13, -9, 22, 18), body)
			v._box(Rect2(9, -7, 12, 14), shade)
			v._eyes(Vector2(16, 0), detail, 3.0)
			v._wire(Vector2(-8, -10), Vector2(-12, -23), accent, 1.5)
			v._disc(Vector2(-12, -23), 2.4, detail)
			for x in [-9, -3, 3]: v.draw_line(Vector2(x, -3), Vector2(x + 3, 0), accent, 1.6, true)
		"jungle_shaman":
			for side in [-1, 1]:
				v._leaf(-PI * 0.5 + side * 0.55, 25, body, accent)
			_poly(v, [Vector2(-15, 21), Vector2(-11, -6), Vector2(12, -6), Vector2(18, 21)], shade)
			_poly(v, [Vector2(-13, -12), Vector2(-7, -20), Vector2(10, -17), Vector2(15, -5), Vector2(9, 7), Vector2(-8, 8)], body)
			v._eyes(Vector2(3, -4), INK, 5.3)
			v._wire(Vector2(21, -19), Vector2(21, 23), body, 2.2)
			v._poly(_offset(v._regular(5, 4), Vector2(21, -18)), detail)
			v._wire(Vector2(-13, 4), Vector2(-23, 13 + step), accent, 2.2)
			v.draw_line(Vector2(-3, 11), Vector2(8, 11), detail, 2.2, true)
		"alien_commander":
			for side in [-1, 1]:
				v._wire(Vector2(-8, side * 7), Vector2(-20, side * 18), body, 3)
				v._wire(Vector2(-20, side * 18), Vector2(-25, side * (11 + step)), detail, 2.3)
			v._poly(v._regular(18, 6), shade)
			_poly(v, [Vector2(-6, -20), Vector2(8, -18), Vector2(20, -7), Vector2(23, 0), Vector2(16, 15), Vector2(3, 20), Vector2(-8, 11)], body)
			for y in [-7, 0, 7]: v._disc(Vector2(11, y), 2.4, accent)
			v._poly(_offset(v._regular(4, 3), Vector2(-8, 0)), detail)
		"pixel_necromancer":
			_poly(v, [Vector2(-20, 23), Vector2(-20, 12), Vector2(-14, 12), Vector2(-14, -6), Vector2(-9, -6), Vector2(-9, -16), Vector2(-4, -16), Vector2(-4, -24), Vector2(4, -24), Vector2(4, -16), Vector2(12, -16), Vector2(12, -6), Vector2(17, -6), Vector2(17, 12), Vector2(22, 12), Vector2(22, 23)], shade)
			v._box(Rect2(-8, -7, 19, 17), body)
			v.draw_rect(Rect2(-5, -3, 5, 4), accent)
			v.draw_rect(Rect2(5, -3, 5, 4), accent)
			v.draw_rect(Rect2(-6, 13, 17, 4), detail)
			v._box(Rect2(23, -14, 3, 36), body)
			v._box(Rect2(19, -20, 11, 9), accent)
		"infernal_caller":
			for side in [-1, 1]:
				_poly(v, [Vector2(side * 10, -9), Vector2(side * 22, -25), Vector2(side * 21, -11), Vector2(side * 15, -1)], detail)
			_poly(v, [Vector2(-22, 23), Vector2(-18, 4), Vector2(-13, -9), Vector2(0, -17), Vector2(14, -10), Vector2(19, 6), Vector2(24, 23), Vector2(5, 19), Vector2(-6, 23)], shade)
			_poly(v, [Vector2(-11, -5), Vector2(0, -12), Vector2(11, -5), Vector2(8, 7), Vector2(0, 14), Vector2(-8, 7)], body)
			v._eyes(Vector2(0, -2), accent, 5.4)
			v._wire(Vector2(-15, 5), Vector2(-24, 16 + step), detail, 2.5)
			v._wire(Vector2(15, 5), Vector2(24, 16 - step), detail, 2.5)
			_flame(v, Vector2(0, 12), 7, detail, accent, step)
		"abyss_summoner":
			for index in range(5):
				var x: float = -16 + index * 8
				v._wire(Vector2(x * 0.7, 7), Vector2(x, 23), detail, 2.8)
				v._wire(Vector2(x, 23), Vector2(x + step * 2, 16), accent, 1.7)
			_poly(v, [Vector2(-21, 7), Vector2(-20, -6), Vector2(-10, -20), Vector2(3, -24), Vector2(17, -15), Vector2(23, 1), Vector2(20, 9)], body)
			v._disc(Vector2(0, -5), 10, shade)
			v._disc(Vector2(0, -5), 5.4, accent)
			v._disc(Vector2(1, -5), 2.6, INK)
			for x in [-13, 13]: v._disc(Vector2(x, 0), 2.0, detail)


static func draw_effect(v, region: Dictionary, pulse: float, a: Dictionary, seconds: float) -> void:
	var rect: Rect2 = region.rect
	var center: Vector2 = rect.get_center()
	var active: bool = String(region.get("phase", "active")) == "active"
	var kind: String = String(region.get("effect_kind", region.get("kind", "")))
	if kind == "gravity":
		# Open violet/teal arcs and inward chevrons indicate a speed status,
		# never a lethal red frame. Phase is distinct even without animation.
		var color: Color = GRAVITY.lerp(a.accent, 0.2) if active else GRAVITY
		if active: v.draw_rect(rect.grow(-2.3), Color(color, 0.12))
		if active: Ink.tile(v,rect,Ink.VORTEX,seconds*.48+float(region.cell.x+region.cell.y)*.13,Color(color,.64))
		var turn: float = seconds * 1.4 + float(region.cell.x + region.cell.y) * 0.45
		var transform := Transform2D(turn, center)
		v.draw_mesh(_gravity_arc_mesh(v, 3.0), null, transform, INK)
		v.draw_mesh(_gravity_arc_mesh(v, 1.2 if active else 0.85), null, transform, color)
		if active:
			v.draw_mesh(_gravity_chevron_mesh(v), null, Transform2D(0.0, center), RIM)
		else:
			v.draw_mesh(_gravity_corner_mesh(v, 3.5, 4.0, 1.1), null, Transform2D(0.0, center), color)
		return
	if kind != "fire": return
	var cycle: float = seconds*.9 + region.cell.x*.13+region.cell.y*.21
	Ink.tile(v,rect,Ink.FLAME if active else Ink.SIGHT,cycle,Color(Color.WHITE,.85) if active else FIRE)
	var color: Color = FIRE.lerp(a.detail, 0.25)
	if a.background_id == "starlight": color = Color("d6a0ff")
	elif a.background_id == "garden": color = Color("ffc85d")
	elif a.background_id == "lagoon": color = Color("ffac88")
	if not active:
		v._draw_warning_frame(rect, pulse, FIRE)
		v.draw_arc(center, 6.6, 0, TAU, 24, INK, 3.3, true)
		v.draw_arc(center, 6.6, 0, TAU, 24, FIRE, 1.2, true)
		v.draw_line(center + Vector2(0, -4), center + Vector2(0, 1), FIRE, 1.7, true)
		v.draw_circle(center + Vector2(0, 4), 0.9, FIRE)
		return
	var opacity: float = clampf(float(region.get("remaining", 2.0)) / 0.6, 0.35, 1.0)
	v.draw_rect(rect.grow(-2.0), Color(color, 0.19 * opacity))
	v._draw_danger_frame(rect)
	v.draw_set_transform(center)
	if a.background_id == "paper":
		_poly(v, [Vector2(-8, 8), Vector2(-8, -1), Vector2(-4, -1), Vector2(-4, -7), Vector2(0, -7), Vector2(0, -10), Vector2(4, -10), Vector2(4, -3), Vector2(8, -3), Vector2(8, 8)], color)
		v.draw_rect(Rect2(-2, 1, 5, 7), RIM)
	elif a.background_id == "lagoon":
		for offset in [Vector2(-5, 4), Vector2(1, 0), Vector2(5, -5)]:
			v._disc(offset, 2.6, color)
		v.draw_arc(Vector2(0, 2), 8.0, 0.2, 2.6, 14, RIM, 1.4, true)
	elif a.background_id == "starlight":
		v._poly(v._star(10.0, 5.5, 6, seconds * 0.3), color)
		v._disc(Vector2.ZERO, 3.3, RIM)
	else:
		_flame(v, Vector2.ZERO, 9.0, color, RIM, sin(seconds * 7 + region.cell.x))
	v.draw_set_transform(Vector2.ZERO)


static func draw_attack(v, rect: Rect2, cell: Vector2i, active: bool, pulse: float, state: Dictionary) -> void:
	if String(state.get("enemy_id", "")) != "gravity_core" or active: return
	var target: Vector2i = state.get("teleport_target", Vector2i(-9, -9))
	if cell.x < target.x or cell.y < target.y or cell.x >= target.x + 3 or cell.y >= target.y + 3: return
	var center: Vector2 = rect.get_center()
	v.draw_arc(center, 8.0 + pulse, 0, TAU, 24, INK, 3.2, true)
	v.draw_arc(center, 8.0 + pulse, 0, TAU, 24, GRAVITY, 1.5, true)
	if cell == target:
		var target_rect := Rect2(rect.position, Vector2.ONE * Layout.CELL_SIZE * 3)
		v._draw_warning_frame(target_rect, pulse, GRAVITY)


static func draw_creature(v, region: Dictionary, a: Dictionary, seconds: float) -> void:
	var creature: Dictionary = region.state
	var rect: Rect2 = region.rect
	var visual_rect: Rect2 = region.get("visual_rect", rect)
	var active: bool = String(creature.get("phase", "warning")) == "active"
	if not active:
		Ink.tile(v,rect,Ink.SIGIL,seconds*.8,GRAVITY)
		v._draw_warning(rect, 0.5 + 0.5 * sin(seconds * 7), 0.0, GRAVITY)
		v.draw_arc(rect.get_center(), 8.5, 0.0, TAU, 24, INK, 3.4, true)
		v.draw_arc(rect.get_center(), 8.5, 0.0, TAU, 24, GRAVITY, 1.5, true)
		return
	var scale := Layout.footprint_scale(rect.size, Vector2.ONE * Layout.CELL_SIZE)
	var age := float(region.get("animation", {}).get("age",1.0))
	if age < .34: Ink.stamp(v,visual_rect.get_center(),(26.+30.*age/.34)*scale,Ink.SIGIL,age*2.,Color(a.detail,1.-age/.34))
	var heading: Vector2i = creature.get("heading", Vector2i.RIGHT)
	var angle: float = float(region.get("visual_angle", Vector2(heading).angle() if heading != Vector2i.ZERO else 0.0))
	var gait: float = sin(seconds * 11.0 + float(creature.get("id", 0)) * 1.7)
	# Gait follows the interpolated body. Ordinary movement has no separate
	# current-cell frame, destination marker or direction arrow.
	var body_scale: float = 1.52 + absf(gait) * 0.045
	v.draw_set_transform(visual_rect.get_center(), angle, Vector2.ONE * body_scale * scale)
	var body: Color = a.body
	var shade: Color = a.shade
	var accent: Color = a.accent
	var detail: Color = a.detail
	# Hinged fins flank the six existing little silhouettes.
	for side: int in [-1,1]:
		var tip := Vector2(-8.+gait*1.5,side*(11.+gait*1.6))
		var limb := PackedVector2Array([Vector2(1,side*4),tip,Vector2(-9,side*5),Vector2(-5,side*3)])
		v._poly(limb,shade)
		v.draw_line(tip,Vector2(-4,side*5),accent,1.25,true)
	match String(a.background_id):
		"classic":
			v._box(Rect2(-6, -5, 11, 10), body)
			for side in [-1, 1]: v._box(Rect2(-3 + gait * side * 0.8, side * 7.0 - 1, 7, 2), shade)
			v._box(Rect2(3, -3, 5, 6), shade)
			v._eyes(Vector2(6, 0), detail, 1.8)
		"garden":
			_poly(v, [Vector2(-7, 3), Vector2(-5, -5), Vector2(3, -6), Vector2(8, -1), Vector2(7, 5), Vector2(0, 7)], body)
			for y in [-5, 5]: v._wire(Vector2(-4, y * 0.5), Vector2(-8 + gait * signf(y) * 0.7, y), shade, 1.1)
			v._eyes(Vector2(5, 0), accent, 2.1)
		"starlight":
			v._poly(v._regular(7, 5), body)
			for side in [-1, 1]: v._wire(Vector2(-3, side * 4), Vector2(-7 + gait * side, side * 7), detail, 1.1)
			v._disc(Vector2(3, 0), 3.3, shade)
			v._disc(Vector2(4, 0), 1.4, accent)
		"paper":
			v._box(Rect2(-6, -6, 12, 12), body)
			v.draw_rect(Rect2(1, -4, 4, 3), INK)
			v.draw_rect(Rect2(1, 1, 4, 3), INK)
			v.draw_rect(Rect2(-8, 3 + signf(gait), 4, 3), detail)
		"dusk":
			v._poly(_rock(8), shade)
			v._wire(Vector2(-5, -3), Vector2(0, 1), detail, 1.7)
			v._wire(Vector2(0, 1), Vector2(-2, 6), accent, 1.1)
			v._eyes(Vector2(4, 0), accent, 2.4)
			v.draw_circle(Vector2(-4, -2 + gait * 0.5), 0.8, Color("fff0ac"), true, -1, true)
		"lagoon":
			_poly(v, [Vector2(-5, 0), Vector2(-9, -5 + gait * 0.7), Vector2(-8, gait), Vector2(-9, 5 + gait * 0.7)], detail)
			_poly(v, [Vector2(-6, 0), Vector2(-1, -6), Vector2(5, -4), Vector2(9, 0), Vector2(4, 5), Vector2(-1, 6)], body)
			v._disc(Vector2(5, -1), 1.5, accent)
	v.draw_set_transform(Vector2.ZERO)
	# End-of-life cue never makes the lethal body disappear or flicker.
	if float(creature.get("remaining", 3.0)) < 1.0:
		v.draw_arc(visual_rect.get_center(), 8.5, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.05, float(creature.remaining)), 24, RIM, 1.2, true)


static func _flame(v, at: Vector2, radius: float, outer: Color, inner: Color, step: float) -> void:
	var points := PackedVector2Array([Vector2(-0.8, 0.8), Vector2(-1, 0.1), Vector2(-0.5, -0.7), Vector2(-0.2, -0.2), Vector2(0.2, -1.1), Vector2(0.5, -0.4), Vector2(0.8, -0.7), Vector2(0.9, 0.2), Vector2(0.4, 0.9), Vector2(-0.2, 1.0)])
	for index in range(points.size()): points[index] = at + points[index] * radius + Vector2(step * 0.4 if index in [2, 4, 6] else 0.0, 0)
	v._poly(points, outer)
	_poly(v, [at + Vector2(-radius * 0.35, radius * 0.6), at + Vector2(0, -radius * 0.2), at + Vector2(radius * 0.3, radius * 0.6)], inner)


static func _rock(radius: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for index in range(9):
		result.append(Vector2.from_angle(float(index) * TAU / 9) * radius * (0.88 if index % 2 == 0 else 1.0))
	return result


static func _offset(points: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	for index in range(points.size()): points[index] += at
	return points


static func _poly(v, points: Array, fill: Color) -> void:
	v._poly(PackedVector2Array(points), fill)
