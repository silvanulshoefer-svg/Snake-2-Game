extends RefCounted
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Apple = preload("res://scripts/presentation/collectible_apple_art.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const CYAN := Color("65fff4")
const GOLD := Color("ffd36b")
static var _apple_template_vertices := PackedVector2Array()
static var _apple_template_colors := PackedColorArray()

static func sprint_streak(head: Vector2, angle: float, seconds: float, index: int) -> PackedVector2Array:
	var start := head + Vector2(-38 - index * 7, sin(seconds * 14 + index) * 24).rotated(angle)
	return PackedVector2Array([start, start + Vector2(18, 0).rotated(angle)])


static func draw(v, state: Dictionary, head: Vector2, path: PackedVector2Array, seconds: float, events: Array[Dictionary], rhythm: Vector2 = Vector2.ZERO, heading_angle: float = 0.0, sprint_strength: float = -1.0) -> void:
	if state.is_empty(): return
	var accent: float = clampf(rhythm.x * 0.72 + rhythm.y * 0.28, 0.0, 1.0)
	var flames: Array = state.get("flames", [])
	var fire: Vector2 = flame_accent(flames.size(), rhythm)
	var flame_vertices := PackedVector2Array()
	var flame_colors := PackedColorArray()
	var radius: float = float(state.get("static_radius", 0)) * Layout.CELL_SIZE
	if radius > 0:
		v.draw_circle(head, radius, Color("539dff", 0.035 + accent * 0.012), true, -1, true)
		v.draw_arc(head, radius, 0, TAU, 64, Color("68aaff", 0.25 + accent * 0.11), 1.4 + accent * 0.25, true)
	if sprint_strength < 0.0: sprint_strength = float(bool(state.get("sprinting", false)))
	if sprint_strength > 0.001:
		Ink.wake(v,head,Vector2.from_angle(heading_angle),48.,seconds*1.8,Color(CYAN,.76*sprint_strength))
		if v._has_portal_history():
			for part in v.portal_paths():
				flame_vertices.append_array(_ribbon(part))
		else: flame_vertices.append_array(_ribbon(path))
		flame_colors.resize(flame_vertices.size())
		flame_colors.fill(Color(CYAN, 0.23 * sprint_strength))
		if bool(state.get("sprinting", false)) and sprint_strength < 1.0:
			v.draw_arc(head, 12.0 + 12.0 * sprint_strength, heading_angle - 2.2,
				heading_angle + 2.2, 16, Color(CYAN, sin(PI * sprint_strength) * 0.75), 2.0, true)
		for index in range(5):
			var segment := sprint_streak(head, heading_angle, seconds, index)
			if Layout.BOARD_RECT.has_point(segment[0]):
				v.draw_line(segment[0], segment[1], Color(CYAN, 0.6 * sprint_strength), 1.5, true)
	# The same three flame tips sway together. Calculate their trigonometry
	# and tint once, preserving the original triangles and per-flame fading.
	var tips: Array[Vector2] = []
	if not flames.is_empty():
		for index in range(3): tips.append(Vector2(index*6-6+sin(seconds*12+index)*3,(-9-4*sin(seconds*8+index))*fire.x))
	var tip_tint: Color = Color("ffc66b").lerp(Color("fff2b6"),fire.y*0.25)
	var vertex_index := flame_vertices.size()
	var vertex_count := vertex_index + flames.size() * 9
	flame_vertices.resize(vertex_count)
	flame_colors.resize(vertex_count)
	for flame in flames:
		var at: Vector2 = Layout.cell_center(flame.cell)
		var alpha: float = minf(1, float(flame.remaining) * 2)
		Ink.stamp(v,at,29.,Ink.FLAME,seconds*.92+float(flame.cell.x)*.11,Color(Color.WHITE,alpha*.86))
		var base_left := Color("e74722", alpha * (0.7 + fire.y * 0.06))
		var peak := Color(tip_tint, alpha * (0.8 + fire.y * 0.1))
		var base_right := Color("f57b2c", alpha * (0.7 + fire.y * 0.06))
		for index in range(3):
			var x: float = index * 6 - 6
			flame_vertices[vertex_index] = at + Vector2(x - 5, 6)
			flame_vertices[vertex_index + 1] = at + tips[index]
			flame_vertices[vertex_index + 2] = at + Vector2(x + 5, 6)
			flame_colors[vertex_index] = base_left
			flame_colors[vertex_index + 1] = peak
			flame_colors[vertex_index + 2] = base_right
			vertex_index += 3
	# Extra ordinary apples share the exact circle/leaf geometry in one surface.
	for apple in state.get("extra_food", []):
		if not apple.claimed and not apple.golden:
			var at := Layout.cell_center(apple.cell)
			at.y += sin(seconds * 2.8 + apple.cell.x * 1.3 + apple.cell.y * 0.73) * 1.8
			_append_apple(at, flame_vertices, flame_colors)
	for flight in state.get("extra_flights", []):
		if not flight.golden: _append_apple(flight.position, flame_vertices, flame_colors)
	if bool(state.get("black_hole", false)):
		Ink.stamp(v,head,54.,Ink.VORTEX,-seconds*.8,Color("c6a5ff",.83))
		v.draw_circle(head, 26 + accent * 1.4, Color("170d2f", 0.24 + accent * 0.025), true, -1, true)
		for index in range(3):
			var points := PackedVector2Array()
			for step in range(30):
				var angle: float = seconds * 2 + index * TAU / 3 + step * 0.18
				points.append(head + Vector2.from_angle(angle) * (8 + step * 0.8) * (1.0 + accent * 0.035))
			var added: PackedVector2Array = _ribbon(points, 0.75, false)
			flame_vertices.append_array(added)
			for vertex in range(added.size()): flame_colors.append(Color(CYAN if index == 0 else Color("b082ff"), 0.5 + accent * 0.08))
	if not flame_vertices.is_empty():
		# One colored triangle surface for all flames, rather than hundreds of draws.
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = flame_vertices
		arrays[Mesh.ARRAY_COLOR] = flame_colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		v._extended_flame_mesh = mesh
		v.draw_mesh(v._extended_flame_mesh, null)
	else:
		v._extended_flame_mesh = null
	for decoy in state.get("decoys", []):
		var points := PackedVector2Array()
		for at in decoy.cells: points.append(Layout.cell_center(at))
		if points.size() < 2: continue
		var alpha: float = minf(0.6, float(decoy.remaining))
		v.draw_polyline(points, Color(GOLD, alpha), 12, true)
		v.draw_circle(points[0], 7, Color(GOLD, alpha), true, -1, true)
		v.draw_circle(points[0] + Vector2(-2,-2), 1.8, Color.WHITE)
		v.draw_circle(points[0] + Vector2(2,-2), 1.8, Color.WHITE)
	for apple in state.get("extra_food", []):
		if bool(apple.claimed): continue
		var at: Vector2 = Layout.cell_center(apple.cell)
		if apple.golden:
			at.y += sin(seconds * 2.8 + apple.cell.x * 1.3 + apple.cell.y * 0.73) * 1.8
			Apple.gold(v, at, Layout.CELL_SIZE, seconds)
	for flight in state.get("extra_flights", []):
		if flight.golden: Apple.gold(v, flight.position, Layout.CELL_SIZE, seconds)
		v.draw_line(flight.position, flight.position + (flight.position-head).normalized()*24, Color(CYAN if flight.cosmic else GOLD, 0.55), 2, true)
	for event in events:
		var kind: String = str(event.kind)
		if kind not in ["time_cut", "apple_grow", "fire_smoke", "king_fade", "black_implode"]: continue
		var fraction: float = clampf(float(event.age) / float(event.duration), 0, 1)
		var at: Vector2 = event.center
		if kind == "time_cut":
			var text: String = "−%s s" % str(event.get("seconds", 0.5)).replace(".", ",")
			v.draw_string(ThemeDB.fallback_font, at + Vector2(-20, -25-fraction*22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(GOLD, 1-fraction))
		elif kind == "fire_smoke":
			v.draw_circle(at+Vector2(0,-fraction*14), 6+fraction*5, Color("af9c9b", (1-fraction)*0.25), true, -1, true)
		else:
			var tint: Color = Color("7dff96") if kind == "apple_grow" else Color("b082ff") if kind == "black_implode" else GOLD
			v.draw_arc(at, 5 + 24 * (1-fraction if kind == "black_implode" else fraction), 0, TAU, 24, Color(tint, 1-fraction), 2, true)

static func flame_accent(count: int, rhythm: Vector2) -> Vector2:
	# One bounded intensity value for the entire existing flame surface. More
	# flames soften the accent without removing/changing any hazard or lifetime.
	var crowd: float = maxf(0.4, 1.0 / (1.0 + maxi(0, count - 24) * 0.018))
	var pulse: float = clampf(rhythm.x, 0.0, 1.0)
	var downbeat: float = clampf(rhythm.y, 0.0, 1.0)
	return Vector2(1.0 + (pulse * 0.12 + downbeat * 0.06) * crowd,
		(pulse * 0.7 + downbeat * 0.3) * crowd)


static func _ribbon(path: PackedVector2Array, width: float = 14.5, taper: bool = true) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count: int = mini(32, path.size())
	if count < 2: return result
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index in range(count):
		var tangent: Vector2 = path[mini(count-1,index+1)] - path[maxi(0,index-1)]
		var normal := Vector2(-tangent.y,tangent.x).normalized()
		var radius: float = width * ((1.0-float(index)/count) if taper else 1.0)
		left.append(path[index]+normal*radius)
		right.append(path[index]-normal*radius)
	for index in range(count-1):
		result.append_array(PackedVector2Array([left[index],right[index],left[index+1],left[index+1],right[index],right[index+1]]))
	return result

static func _append_apple(at: Vector2, vertices: PackedVector2Array, colors: PackedColorArray) -> void:
	if _apple_template_vertices.is_empty(): _build_apple_template()
	var start: int = vertices.size()
	vertices.resize(start+_apple_template_vertices.size())
	for index in range(_apple_template_vertices.size()): vertices[start+index]=at+_apple_template_vertices[index]
	colors.append_array(_apple_template_colors)


static func _build_apple_template() -> void:
	# Exact existing tessellation/colour order, retained once rather than
	# rebuilding all circles, trigonometry and little arrays per apple/frame.
	var at := Vector2.ZERO
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	# Packed arrays are reference-counted; append updates the supplied buffers.
	for entry in [[Vector2(-3,1),Color("ff7785")],[Vector2(3,1),Color("f8687d")]]:
		for step in range(24):
			vertices.append_array(PackedVector2Array([at+entry[0],at+entry[0]+Vector2.from_angle(step*TAU/24)*7.5,at+entry[0]+Vector2.from_angle((step+1)*TAU/24)*7.5]))
			for index in range(3): colors.append(entry[1])
	for part in [[PackedVector2Array([Vector2(-6,-3),Vector2(-4,-3),Vector2(-4,0),Vector2(-6,-3),Vector2(-4,0),Vector2(-6,0)]),Color("ffcdc9")],[PackedVector2Array([Vector2(-1,-6),Vector2(0,-12),Vector2(2,-12),Vector2(-1,-6),Vector2(2,-12),Vector2(1,-6)]),Color("c49369")],[PackedVector2Array([Vector2(2,-11),Vector2(6,-13),Vector2(11,-11),Vector2(2,-11),Vector2(11,-11),Vector2(7,-8)]),Color("7de5a2")]]:
		for point in part[0]:
			vertices.append(at+point)
			colors.append(part[1])
	_apple_template_vertices=vertices
	_apple_template_colors=colors
