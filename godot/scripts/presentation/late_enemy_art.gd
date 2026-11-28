extends RefCounted
## Artwork for rounds 12–16. Coordinates are authored at their real proportions;
## EnemyView uniformly fits bodies into the model's occupied grid cells.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const IDS := ["electric_beetle", "projectile_hunter", "rammer", "shadow_snake", "illusionist"]
const INK := Color("101923")
const RIM := Color("f0ece3")
const WARNING := Color("f8d181")
const VIOLET := Color("dc8bff")
const BODY_BOUNDS := Rect2(-26, -26, 52, 52)
const RAMMER_BOUNDS := Rect2(-40, -25, 80, 50)


static func draw_actor(v, enemy_id: String, a: Dictionary, seconds: float, state: Dictionary) -> void:
	var body: Color = a.body
	var shade: Color = a.shade
	var accent: Color = a.accent
	var detail: Color = a.detail
	var design: String = a.design
	var visual: Dictionary = state.get("_visual", {})
	var step: float = float(visual.get("gait", sin(seconds * 6.0)))
	match enemy_id:
		"electric_beetle":
			_electric(v, design, body, shade, accent, detail, step)
		"projectile_hunter":
			_hunter(v, design, body, shade, accent, detail)
		"rammer":
			_rammer(v, design, body, shade, accent, detail, step)
		"illusionist":
			_illusionist(v, design, body, shade, accent, detail, step)
	draw_actor_overlay(v, enemy_id, a, seconds, state)


static func draw_actor_overlay(v, enemy_id: String, a: Dictionary, seconds: float, state: Dictionary) -> void:
	var visual: Dictionary = state.get("_visual", {})
	var step: float = float(visual.get("gait", sin(seconds * 6.0)))
	if enemy_id == "electric_beetle" and String(state.get("phase", "")) in ["attack_warning", "attack_active"]:
		var charge_color: Color = WARNING if String(state.get("phase", "")) == "attack_warning" else a.accent
		# Keep the charge telegraph independent from the replaceable body art.
		v.draw_arc(Vector2.ZERO, 23.0, -0.9, 0.9, 16, INK, 3.5, true)
		v.draw_arc(Vector2.ZERO, 23.0, -0.9, 0.9, 16, Color(charge_color, 0.7 + 0.3 * absf(step)), 1.8, true)
		v.draw_arc(Vector2.ZERO, 23.0, PI - 0.9, PI + 0.9, 16, charge_color, 1.8, true)
	elif enemy_id == "projectile_hunter" and String(state.get("phase", "")) == "attack_warning":
		v._disc(Vector2(20, 0), 2.4 + absf(step) * 0.6, WARNING)


static func _electric(v, design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	match design:
		"coil_scarab":
			for side in [-1, 1]:
				for x in [-12, -2, 8]:
					v._wire(Vector2(x, side * 7), Vector2(x - 3 + step, side * 19), body, 3.0)
				v._box(Rect2(-14, side * 11.0 - 4, 21, 8), shade)
				for x in [-10, -4, 2]:
					v.draw_line(Vector2(x, side * 8), Vector2(x, side * 14), accent, 1.4, true)
			v._box(Rect2(-16, -9, 28, 18), body)
			v._disc(Vector2(-4, 0), 7.0, shade)
			v.draw_arc(Vector2(-4, 0), 4.6, 0, TAU, 24, accent, 2.0, true)
			v._box(Rect2(10, -6, 9, 12), shade)
			v._eyes(Vector2(16, 0), detail, 3.0)
		"storm_firefly":
			for side in [-1, 1]:
				_poly(v, [Vector2(-16, 0), Vector2(-18, side * 13), Vector2(-8, side * 21), Vector2(5, side * 12), Vector2(5, side * 2)], accent)
				v.draw_line(Vector2(-14, side * 4), Vector2(-5, side * 16), shade, 1.4, true)
				v._wire(Vector2(3, side * 6), Vector2(9 + step, side * 17), shade, 1.5)
			v._disc(Vector2(-4, 0), 10.0, body)
			v._disc(Vector2(-9, 0), 5.0, Color("fff3ae"))
			v._disc(Vector2(12, 0), 6.3, shade)
			v._eyes(Vector2(15, 0), accent, 2.8)
			for side in [-1, 1]:
				v._wire(Vector2(14, side * 3), Vector2(19, side * 10), body, 1.4)
		"ion_drone":
			for side in [-1, 1]:
				v._wire(Vector2(-2, side * 6), Vector2(-5, side * 18), detail, 2.0)
				_poly(v, [Vector2(-14, side * 14), Vector2(7, side * 14), Vector2(3, side * 21), Vector2(-15, side * 21)], shade)
				v.draw_line(Vector2(-11, side * 17), Vector2(3, side * 17), accent, 1.4, true)
			_poly(v, [Vector2(-17, 0), Vector2(-8, -11), Vector2(5, -10), Vector2(20, 0), Vector2(5, 10), Vector2(-8, 11)], body)
			v._disc(Vector2(2, 0), 6.8, shade)
			v._disc(Vector2(4, 0), 3.6, accent)
		"pixel_sparkbug":
			for side in [-1, 1]:
				for x in [-13, -3, 7]:
					v._box(Rect2(x, side * 15.0 - 5, 5, 10), shade)
			v._box(Rect2(-17, -11, 29, 22), body)
			v._box(Rect2(10, -7, 10, 14), shade)
			v.draw_rect(Rect2(14, -5, 4, 3), detail)
			v.draw_rect(Rect2(14, 2, 4, 3), detail)
			_poly(v, [Vector2(-6, -9), Vector2(2, -9), Vector2(-2, -1), Vector2(4, -1), Vector2(-7, 9), Vector2(-4, 1), Vector2(-10, 1)], accent)
		"voltaic_scarab":
			for side in [-1, 1]:
				for x in [-12, -2, 8]:
					v._wire(Vector2(x, side * 7), Vector2(x - 4 + step, side * 19), detail, 2.6)
			_poly(v, [Vector2(-19, -4), Vector2(-13, -13), Vector2(0, -15), Vector2(11, -8), Vector2(14, 1), Vector2(5, 13), Vector2(-10, 14), Vector2(-18, 7)], shade)
			v._wire(Vector2(-14, -5), Vector2(-4, 0), detail, 2.5)
			v._wire(Vector2(-4, 0), Vector2(-10, 10), accent, 2.0)
			v._wire(Vector2(-4, 0), Vector2(8, -7), detail, 2.5)
			_poly(v, [Vector2(10, -6), Vector2(18, -8), Vector2(22, 0), Vector2(18, 8), Vector2(10, 6)], body)
			v._eyes(Vector2(17, 0), accent, 3.0)
		"electric_eel":
			var curve := PackedVector2Array([Vector2(-17, -15), Vector2(-5, -19), Vector2(8, -15), Vector2(10, -7), Vector2(1, -3), Vector2(-10, -1), Vector2(-12, 7), Vector2(-3, 15), Vector2(10, 14), Vector2(17, 6)])
			v.draw_polyline(curve, INK, 12.0, true)
			v.draw_polyline(curve, RIM, 10.0, true)
			v.draw_polyline(curve, body, 8.5, true)
			for x in [-7, 0, 7]:
				v._wire(Vector2(x, -17), Vector2(x + 2, -21), detail, 1.2)
			v._disc(Vector2(16, 4), 5.4, shade)
			v._eyes(Vector2(18, 3), accent, 2.8)
	# An explicit bolt identifies the same electrical attack across worlds.
	_poly(v, [Vector2(-5, -6), Vector2(3, -6), Vector2(-1, -1), Vector2(5, -1), Vector2(-5, 7), Vector2(-2, 1), Vector2(-7, 1)], Color("fff2a8"))


static func _hunter(v, design: String, body: Color, shade: Color, accent: Color, detail: Color) -> void:
	match design:
		"mobile_gunbot":
			for side in [-1, 1]:
				v._box(Rect2(-17, side * 15.0 - 5, 28, 10), shade)
				for x in [-12, -4, 4]:
					v._disc(Vector2(x, side * 15), 2.7, body)
			v._box(Rect2(-13, -10, 24, 20), body)
			v._disc(Vector2(-2, 0), 8.5, shade)
			v._box(Rect2(0, -4, 22, 8), body)
			v._box(Rect2(18, -5, 5, 10), detail)
			v.draw_line(Vector2(-6, -5), Vector2(-1, -5), accent, 2.1, true)
		"seed_stalker":
			for side in [-1, 1]:
				_poly(v, [Vector2(-16, 0), Vector2(-20, side * 15), Vector2(-9, side * 21), Vector2(3, side * 10), Vector2(10, side * 13), Vector2(5, 0)], body)
				v.draw_line(Vector2(-15, side * 10), Vector2(-4, side * 3), accent, 1.4, true)
			v._disc(Vector2(-4, 0), 10.0, shade)
			_poly(v, [Vector2(-4, -5), Vector2(16, -8), Vector2(22, -4), Vector2(22, 4), Vector2(16, 8), Vector2(-4, 5)], body)
			v._disc(Vector2(17, 0), 5.0, shade)
			v._disc(Vector2(18, 0), 2.4, detail)
			v._eyes(Vector2(0, 0), accent, 7.0)
		"plasma_sentry":
			for angle in [PI, -1.0, 1.0]:
				var end: Vector2 = Vector2.from_angle(angle) * 20
				v._wire(Vector2.ZERO, end, shade, 3.0)
				v._disc(end, 3.0, detail)
			v._poly(v._regular(13.0, 6), body)
			v._disc(Vector2(-2, 0), 8.0, shade)
			for side in [-1, 1]:
				v._box(Rect2(3, side * 5.0 - 2, 19, 4), detail)
			v._disc(Vector2(7, 0), 4.0, accent)
		"pixel_gunner":
			v._box(Rect2(-18, -17, 9, 34), shade)
			v._box(Rect2(-9, -11, 22, 22), body)
			v._box(Rect2(7, -5, 17, 10), shade)
			v.draw_rect(Rect2(20, -4, 4, 8), detail)
			v.draw_rect(Rect2(-5, -7, 7, 5), accent)
			v.draw_rect(Rect2(-7, 9, 4, 11), shade)
			v.draw_rect(Rect2(6, 9, 4, 11), shade)
		"fire_spitter":
			_poly(v, [Vector2(-20, 10), Vector2(-18, -6), Vector2(-13, -19), Vector2(-7, -11), Vector2(2, -14), Vector2(12, -7), Vector2(16, 0), Vector2(11, 12), Vector2(-1, 17)], shade)
			for side in [-1, 1]:
				_poly(v, [Vector2(3, side * 5), Vector2(16, side * 14), Vector2(13, side * 3)], detail)
			_poly(v, [Vector2(0, -6), Vector2(18, -7), Vector2(23, -2), Vector2(23, 3), Vector2(17, 7), Vector2(0, 6)], body)
			v._disc(Vector2(17, 0), 4.0, detail)
			v._disc(Vector2(18, 0), 2.4, accent)
			v._eyes(Vector2(0, 0), accent, 7.0)
		"spiny_puffer":
			for index in range(11):
				var angle: float = 0.6 + float(index) * 5.1 / 10
				var along := Vector2.from_angle(angle)
				_poly(v, [along * 13 + along.orthogonal() * 2.4, along * 21, along * 13 - along.orthogonal() * 2.4], detail)
			v._disc(Vector2(-2, 0), 15.0, body)
			v.draw_arc(Vector2(-2, 0), 10, 0.4, 2.9, 18, accent, 1.3, true)
			v._disc(Vector2(16, 0), 5.0, shade)
			v._disc(Vector2(18, 0), 2.7, detail)
			v._eyes(Vector2(5, 0), INK, 7.0)


static func _rammer(v, design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	match design:
		"siege_robot":
			for side in [-1, 1]:
				v._box(Rect2(-33, side * 15.0 - 6, 49, 12), shade)
				for x in [-27, -17, -7, 3]:
					v.draw_line(Vector2(x, side * 11), Vector2(x, side * 19), accent, 1.5, true)
			v._box(Rect2(-28, -12, 47, 24), body)
			v._box(Rect2(-21, -7, 19, 14), shade)
			v._box(Rect2(13, -18, 17, 36), shade)
			_poly(v, [Vector2(22, -17), Vector2(36, -12), Vector2(38, 0), Vector2(36, 12), Vector2(22, 17)], body)
			for y in [-8, 0, 8]:
				v.draw_line(Vector2(25, y), Vector2(34, y), detail, 2.3, true)
		"jungle_rhino":
			for side in [-1, 1]:
				for x in [-22, 8]:
					v._box(Rect2(x, side * 15.0 - 5, 10, 10), shade)
			_poly(v, [Vector2(-34, -7), Vector2(-24, -16), Vector2(-4, -17), Vector2(12, -12), Vector2(20, -15), Vector2(29, -9), Vector2(30, 9), Vector2(17, 14), Vector2(-6, 17), Vector2(-27, 13)], body)
			v.draw_arc(Vector2(-7, 0), 12.0, -1.3, 1.3, 18, shade, 1.8, true)
			_poly(v, [Vector2(24, -5), Vector2(37, -12), Vector2(34, 1), Vector2(25, 4)], accent)
			_poly(v, [Vector2(15, -10), Vector2(10, -21), Vector2(24, -14)], shade)
			v._eyes(Vector2(23, 0), INK, 6.5)
		"asteroid_beast":
			_poly(v, [Vector2(-37, 0), Vector2(-29, -16), Vector2(-16, -12), Vector2(-9, -22), Vector2(8, -17), Vector2(17, -20), Vector2(34, -12), Vector2(38, 1), Vector2(29, 15), Vector2(14, 19), Vector2(-3, 15), Vector2(-17, 21), Vector2(-29, 12)], shade)
			for point in [Vector2(-23, -2), Vector2(-6, 8), Vector2(7, -9)]:
				v._disc(point, 5.0, body)
			v._wire(Vector2(-16, -13), Vector2(-4, 0), detail, 1.8)
			v._wire(Vector2(-4, 0), Vector2(17, -8), accent, 1.6)
			v._eyes(Vector2(26, 0), accent, 6.0)
			_poly(v, [Vector2(30, -3), Vector2(37, 0), Vector2(30, 4)], detail)
		"pixel_golem":
			v._box(Rect2(-27, -13, 40, 26), body)
			for side in [-1, 1]:
				v._box(Rect2(-16, side * 16.0 - 5, 24, 10), shade)
				v._box(Rect2(13, side * 13.0 - 7, 18, 14), detail)
			v._box(Rect2(7, -11, 28, 22), shade)
			v.draw_rect(Rect2(24, -8, 7, 5), accent)
			v.draw_rect(Rect2(24, 3, 7, 5), accent)
			v.draw_rect(Rect2(30, -2, 7, 4), body)
			for x in [-20, -10]:
				v.draw_rect(Rect2(x, -8, 5, 16), shade)
		"magma_golem":
			_poly(v, [Vector2(-32, -8), Vector2(-22, -18), Vector2(-1, -17), Vector2(14, -11), Vector2(29, -16), Vector2(36, -6), Vector2(37, 8), Vector2(24, 17), Vector2(4, 15), Vector2(-19, 18), Vector2(-33, 9)], shade)
			for side in [-1, 1]:
				v._disc(Vector2(3, side * 17), 5.0, body)
				_poly(v, [Vector2(21, side * 9), Vector2(32, side * 20), Vector2(35, side * 10)], body)
			v._wire(Vector2(-22, -10), Vector2(-9, -1), detail, 3.0)
			v._wire(Vector2(-9, -1), Vector2(-16, 13), accent, 2.3)
			v._wire(Vector2(-9, -1), Vector2(14, -7), detail, 3.0)
			v._eyes(Vector2(27, 0), accent, 6.0)
		"armored_crab":
			for side in [-1, 1]:
				for x in [-24, -11, 2]:
					v._wire(Vector2(x, side * 7), Vector2(x - 4 + step, side * 20), detail, 2.6)
				v._wire(Vector2(14, side * 7), Vector2(25, side * 16), body, 3.2)
				_poly(v, [Vector2(23, side * 16), Vector2(35, side * 21), Vector2(38, side * 8), Vector2(33, side * 12), Vector2(31, side * 6)], detail)
			_poly(v, [Vector2(-31, -9), Vector2(-19, -15), Vector2(2, -15), Vector2(19, -8), Vector2(23, 0), Vector2(19, 8), Vector2(2, 15), Vector2(-19, 15), Vector2(-31, 9)], body)
			_poly(v, [Vector2(-24, 0), Vector2(-12, -10), Vector2(7, -9), Vector2(17, 0), Vector2(7, 9), Vector2(-12, 10)], shade)
			for x in [-12, -2, 8]:
				v.draw_line(Vector2(x, -7), Vector2(x, 7), accent, 1.2, true)
			v._eyes(Vector2(21, 0), accent, 5.0)


static func _illusionist(v, design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	match design:
		"holo_trickster":
			v._box(Rect2(-17, 17, 34, 4), shade)
			_poly(v, [Vector2(-13, 13), Vector2(-12, -10), Vector2(-6, -18), Vector2(7, -18), Vector2(13, -9), Vector2(12, 13), Vector2(6, 10), Vector2(0, 16), Vector2(-6, 11)], body)
			for y in [-9, -3, 3, 9]:
				v.draw_line(Vector2(-10, y), Vector2(10, y), accent, 1.1, true)
			v._wire(Vector2(13, 2), Vector2(20, -4), detail, 2.0)
		"woodland_spirit":
			_poly(v, [Vector2(-15, 16), Vector2(-12, -4), Vector2(-8, -12), Vector2(0, -15), Vector2(9, -10), Vector2(13, 3), Vector2(15, 16), Vector2(6, 12), Vector2(0, 20), Vector2(-6, 12)], body)
			for side in [-1, 1]:
				v._wire(Vector2(side * 6, -9), Vector2(side * 11, -19), shade, 2.1)
				_poly(v, [Vector2(side * 9, -15), Vector2(side * 20, -18), Vector2(side * 16, -8)], accent)
			v._disc(Vector2(-4, -1), 3.1, detail)
		"cosmic_mage":
			v.draw_arc(Vector2.ZERO, 20.0, -2.6, 0.2, 30, accent, 1.5, true)
			v.draw_arc(Vector2.ZERO, 20.0, 0.6, 2.6, 24, detail, 1.5, true)
			_poly(v, [Vector2(-16, 17), Vector2(-9, -6), Vector2(9, -6), Vector2(16, 17), Vector2(5, 13), Vector2(0, 20), Vector2(-6, 13)], shade)
			_poly(v, [Vector2(-13, -6), Vector2(-3, -22), Vector2(5, -14), Vector2(10, -6)], body)
			v._disc(Vector2(0, -2), 7.5, body)
			v._poly(v._star(4.0, 1.8, 4), accent)
		"pixel_wizard":
			_poly(v, [Vector2(-14, 17), Vector2(-14, 4), Vector2(-10, 4), Vector2(-10, -6), Vector2(10, -6), Vector2(10, 4), Vector2(14, 4), Vector2(14, 17)], body)
			_poly(v, [Vector2(-16, -6), Vector2(-16, -10), Vector2(-8, -10), Vector2(-8, -16), Vector2(-3, -16), Vector2(-3, -22), Vector2(5, -22), Vector2(5, -15), Vector2(10, -15), Vector2(10, -10), Vector2(15, -10), Vector2(15, -6)], shade)
			v.draw_rect(Rect2(-6, -3, 4, 4), accent)
			v.draw_rect(Rect2(3, -3, 4, 4), accent)
			v._box(Rect2(17, -6, 3, 25), detail)
		"fire_demon":
			_poly(v, [Vector2(-17, 15), Vector2(-14, 2), Vector2(-18, -10), Vector2(-9, -5), Vector2(-7, -21), Vector2(1, -11), Vector2(10, -21), Vector2(11, -7), Vector2(19, -9), Vector2(13, 6), Vector2(17, 17), Vector2(4, 12), Vector2(-3, 20)], detail)
			_poly(v, [Vector2(-10, 11), Vector2(-7, -3), Vector2(4, -10), Vector2(11, 1), Vector2(7, 14), Vector2(0, 9)], shade)
			v._eyes(Vector2(1, -1), accent, 5.0)
		"deepsea_ghost":
			for x in [-11, -4, 4, 11]:
				v._wire(Vector2(x, 3), Vector2(x + step * 2, 19 - absf(x) * 0.1), detail, 2.1)
			_poly(v, [Vector2(-17, 2), Vector2(-14, -9), Vector2(-6, -16), Vector2(5, -18), Vector2(14, -10), Vector2(17, 2), Vector2(8, 7), Vector2(-8, 7)], body)
			v.draw_arc(Vector2(0, -1), 10, PI, TAU, 22, accent, 1.5, true)
			v._eyes(Vector2(0, -1), shade, 5.0)
	if design not in ["pixel_wizard", "fire_demon", "deepsea_ghost"]:
		v._eyes(Vector2(1, -2), INK, 4.8)
	# Each conjurer carries the same violet diamond used around false apples.
	var orb := Vector2(18, -8 + step)
	v._disc(orb, 4.0, shade)
	_poly(v, [orb + Vector2(0, -3), orb + Vector2(3, 0), orb + Vector2(0, 3), orb + Vector2(-3, 0)], VIOLET)


static func draw_shadow(v, state: Dictionary, a: Dictionary) -> void:
	var segments: Array = state.get("segments", state.get("body_cells", []))
	if segments.is_empty():
		return
	var design: String = a.design
	var body: Color = _shadow_color(String(a.background_id))
	var shade: Color = body.darkened(0.4)
	var accent: Color = Color("e5b7ff").lerp(a.accent, 0.3)
	var visual: Dictionary = state.get("_visual", {})
	var seconds: float = float(visual.get("seconds", state.get("time", 0.0)))
	var feeding: float = float(visual.get("feeding", 0.0))
	var centers := PackedVector2Array(state.get("_visual_segment_centers", []))
	if centers.size() != segments.size():
		centers.clear()
		for cell in segments: centers.append(Layout.cell_center(cell))
	var path := PackedVector2Array(state.get("_visual_segment_path", centers))
	var angles: Array = state.get("_visual_segment_angles", [])
	if path.size() > 1:
		v.draw_polyline(path,Color(accent,.17),25.+2.*sin(seconds*3.),true)
		Ink.stamp(v,centers[-1],33.,Ink.DUST,seconds*.48,Color(accent,.72))
		if feeding>0.: Ink.stamp(v,centers[0],42.*feeding,Ink.GLINT,seconds,Color("ffbded"))
	# Follow the same actual grid corners as the player snake, including a
	# corner between moving centres. Geometry and collision cells stay intact.
	for index in range(path.size() - 1):
		var start: Vector2 = path[index]
		var end: Vector2 = path[index + 1]
		v.draw_line(start, end, INK, 19.5, true)
		v.draw_line(start, end, RIM, 17.5, true)
		v.draw_line(start, end, body, 16.0, true)
	for index in range(segments.size() - 1, -1, -1):
		var cell: Vector2i = segments[index]
		var heading: Vector2i = state.get("heading", Vector2i.RIGHT) if index == 0 else segments[index - 1] - cell
		# The existing muscle ripple follows the sampled segment centre; its
		# angle changes independently of the authoritative raster direction.
		var wave: float = sin(seconds * 7.2 - index * 0.85)
		var body_scale: float = 0.97 + (wave * 0.5 + 0.5) * 0.025
		var angle: float = float(angles[index]) if index < angles.size() else Vector2(heading).angle()
		v.draw_set_transform(centers[index], angle, Vector2.ONE * body_scale)
		if index == segments.size() - 1 and index > 0:
			_poly(v, [Vector2(11, -7), Vector2(11, 7), Vector2(-10, 0)], body)
		elif index == 0:
			_shadow_head(v, design, body, shade, accent)
		else:
			v._disc(Vector2.ZERO, 8.1, body)
			match design:
				"cyber_serpent":
					v._box(Rect2(-5, -6, 9, 12), shade)
					v.draw_line(Vector2(-2, -4), Vector2(-2, 4), accent, 1.5, true)
				"jungle_serpent":
					_poly(v, [Vector2(-6, 0), Vector2(0, -5), Vector2(6, 0), Vector2(0, 5)], shade)
					v.draw_circle(Vector2.ZERO, 1.5, accent, true, -1, true)
				"alien_worm":
					for side in [-1, 1]:
						_poly(v, [Vector2(-4, side * 5), Vector2(-5, side * 10), Vector2(3, side * 6)], accent)
					v.draw_arc(Vector2.ZERO, 4.5, -1.2, 1.2, 10, shade, 1.8, true)
				"pixel_serpent":
					v._box(Rect2(-6, -6, 12, 12), shade)
					v.draw_rect(Rect2(-3, -3, 6, 6), accent)
				"lava_worm":
					v._wire(Vector2(-5, -5), Vector2(0, 1), Color("ffab71"), 1.7)
					v._wire(Vector2(0, 1), Vector2(-3, 6), Color("ffda91"), 1.3)
				"sea_serpent":
					for side in [-1, 1]:
						_poly(v, [Vector2(-6, side * 5), Vector2(-8, side * 10), Vector2(4, side * 6)], accent)
					v.draw_arc(Vector2.ZERO, 4, -1.1, 1.1, 10, shade, 1.4, true)
		if index > 0:
			var ripple: float = sin(seconds * 7.2 - index * 0.85)
			v.draw_arc(Vector2.ZERO, 5.6 + ripple * 0.5, -1.1, 1.1, 10, Color(accent, 0.35 + 0.2 * absf(ripple)), 1.0, true)
		elif feeding > 0.0:
			v.draw_line(Vector2(4, -2 - feeding), Vector2(8, -2 - feeding), Color("ffe3a3"), 1.4, true)
		v.draw_set_transform(Vector2.ZERO)


static func _shadow_head(v, design: String, body: Color, shade: Color, accent: Color) -> void:
	if design == "pixel_serpent":
		v._box(Rect2(-9, -9, 19, 18), body)
		v.draw_rect(Rect2(3, -7, 4, 4), RIM)
		v.draw_rect(Rect2(3, 3, 4, 4), RIM)
		v.draw_rect(Rect2(5, -6, 2, 2), INK)
		v.draw_rect(Rect2(5, 4, 2, 2), INK)
	else:
		_poly(v, [Vector2(-10, -6), Vector2(-4, -10), Vector2(7, -8), Vector2(11, -3), Vector2(11, 3), Vector2(7, 8), Vector2(-4, 10), Vector2(-10, 6)], body)
		if design in ["alien_worm", "sea_serpent"]:
			for side in [-1, 1]:
				_poly(v, [Vector2(-8, side * 5), Vector2(-10, side * 11), Vector2(0, side * 7)], accent)
		elif design == "cyber_serpent":
			v._box(Rect2(-8, -6, 7, 12), shade)
		elif design == "jungle_serpent":
			_poly(v, [Vector2(-8, 0), Vector2(-2, -5), Vector2(2, 0), Vector2(-2, 5)], shade)
		elif design == "lava_worm":
			v._wire(Vector2(-8, -5), Vector2(-2, 0), Color("ffb76b"), 1.6)
		v._eyes(Vector2(5, 0), RIM, 5.5)
		v._eyes(Vector2(6, 0), INK, 5.5)
	# Violet split tongue is another constant enemy marker across all skins.
	v.draw_line(Vector2(7, 0), Vector2(11, 0), INK, 2.8, true)
	v.draw_line(Vector2(7, 0), Vector2(11, 0), VIOLET, 1.0, true)


static func draw_attack(v, rect: Rect2, cell: Vector2i, active: bool, pulse: float, state: Dictionary, a: Dictionary) -> void:
	var enemy_id: String = state.get("enemy_id", "")
	var center: Vector2 = rect.get_center()
	var accent: Color = a.accent
	if enemy_id == "electric_beetle" and cell in state.get("attack_cells", []):
		var bolt: Color = Color("fff2ad").lerp(accent, 0.25) if active else Color("a4dfff")
		Ink.tile(v,rect,Ink.VOLTAGE,float(state.get("time",0.))*1.3+cell.y*.17,Color(bolt,.85))
		var points := PackedVector2Array([center + Vector2(-7, -6), center + Vector2(-2, -1), center + Vector2(3, -5), center + Vector2(0, 2), center + Vector2(7, 6)])
		v.draw_polyline(points, INK, 4.4 if active else 3.4, true)
		v.draw_polyline(points, bolt, 2.0 if active else 1.2, true)
		if active:
			v.draw_circle(center + Vector2(0, 2), 1.5 + pulse, RIM, true, -1, true)
	elif enemy_id in ["projectile_hunter", "rammer"] and cell in state.get("attack_cells", []):
		var along := Vector2(state.get("attack_axis", Vector2i.RIGHT)).normalized()
		var side := along.orthogonal()
		if enemy_id == "projectile_hunter":
			for offset in [-8.5, 0.0, 8.5]:
				var at: Vector2 = center + along * offset
				v.draw_line(at - along * 2.5, at + along * 2.5, INK, 3.3, true)
				v.draw_line(at - along * 2.5, at + along * 2.5, Color("ff85ad"), 1.2, true)
		else:
			# Chevrons fill the entire announced two-cell-wide swept corridor.
			var chevron := PackedVector2Array([center - along * 4 + side * 5, center + along * 3, center - along * 4 - side * 5])
			v.draw_polyline(chevron, INK, 4.0, true)
			v.draw_polyline(chevron, accent if active else Color("ff936a"), 1.8, true)


static func draw_effect(v, region: Dictionary, pulse: float, a: Dictionary, seconds: float = 0.0) -> void:
	var center: Vector2 = (region.get("visual_rect", region.rect) as Rect2).get_center()
	var kind: String = region.get("effect_kind", region.get("kind", ""))
	if kind == "projectile":
		var along := Vector2(region.get("heading", Vector2i.RIGHT)).normalized()
		var side := along.orthogonal()
		var shot: Color = Color("ffc3aa").lerp(a.accent, 0.45)
		match String(a.background_id):
			"garden":
				# A pointed seed/leaf, matching the living seed cannon.
				v._poly(PackedVector2Array([center + along * 10, center + side * 5, center - along * 8, center - side * 5]), a.body)
				v.draw_line(center - along * 5, center + along * 6, a.accent, 1.6, true)
				v.draw_line(center, center - along * 2 + side * 3, a.shade, 1.2, true)
			"starlight":
				v.draw_line(center - along * 9, center, INK, 7.0, true)
				v.draw_line(center - along * 9, center, a.detail, 3.0, true)
				v._disc(center + along * 3, 5.2, a.accent)
				v.draw_circle(center + along * 4, 2.2, RIM, true, -1, true)
			"paper":
				var points := PackedVector2Array([center + along * 10 + side * 2, center + along * 6 + side * 2, center + along * 6 + side * 5, center - along * 7 + side * 5, center - along * 7 - side * 5, center + along * 6 - side * 5, center + along * 6 - side * 2, center + along * 10 - side * 2])
				v._poly(points, shot)
				v.draw_line(center - along * 4, center + along * 4, RIM, 2.0, true)
			"dusk":
				var points := PackedVector2Array([center + along * 9, center + along * 3 + side * 5, center - along * 7 + side * 5, center - along * 4 + side * 2, center - along * 9 + side, center - along * 9 - side, center - along * 4 - side * 2, center - along * 7 - side * 5, center + along * 3 - side * 5])
				v._poly(points, Color("f8955e"))
				v._poly(PackedVector2Array([center + along * 7, center + side * 3, center - along * 5, center - side * 3]), Color("ffdf96"), false)
			"lagoon":
				v._disc(center - along * 8 - side * 3, 2.0, a.detail)
				v._disc(center - along * 5 + side * 4, 1.6, a.accent)
				v._poly(PackedVector2Array([center + along * 10, center - along * 5 + side * 4, center - along * 2, center - along * 5 - side * 4]), a.accent)
				v.draw_line(center - along * 2, center + along * 7, a.shade, 1.1, true)
			_:
				var points := PackedVector2Array([center + along * 10, center + along * 2 + side * 5.5, center - along * 7 + side * 3, center - along * 7 - side * 3, center + along * 2 - side * 5.5])
				v._poly(points, shot)
				v.draw_line(center - along * 8, center + along * 5, INK, 3.6, true)
				v.draw_line(center - along * 8, center + along * 5, RIM, 1.4, true)
	elif kind == "fake_apple":
		# The fruit uses the real apple's lobes, stem and leaf proportions.
		# Its compact violet halo and four fixed diamond sparks remain readable
		# even at the end of its lifetime; it never receives a lethal red frame.
		v.draw_circle(center, 11.0, Color(VIOLET, 0.15 + pulse * 0.06), true, -1, true)
		v.draw_arc(center, 11.0, 0, TAU, 32, INK, 3.0, true)
		v.draw_arc(center, 11.0, 0, TAU, 32, VIOLET, 1.4, true)
		v.draw_circle(center + Vector2(0, 3), 7.4, Color("9d334f"), true, -1, true)
		v.draw_circle(center + Vector2(-2.6, 1), 6.4, Color("ff7785"), true, -1, true)
		v.draw_circle(center + Vector2(2.6, 1), 6.4, Color("f8687d"), true, -1, true)
		v.draw_line(center + Vector2(-4, -2), center + Vector2(-4, 0), Color("ffcdc9"), 1.6, true)
		v.draw_line(center + Vector2(0, -5), center + Vector2(1, -10), Color("c49369"), 1.7, true)
		_poly(v, [center + Vector2(2, -9), center + Vector2(6, -11), center + Vector2(10, -9), center + Vector2(6, -7)], Color("7de5a2"), false)
		for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var at: Vector2 = center + direction.rotated(sin(seconds * 2.0) * 0.08) * 11.0
			v.draw_circle(at, 1.2, VIOLET, true, -1, true)


static func _shadow_color(world: String) -> Color:
	match world:
		"garden": return Color("a56ac4")
		"starlight": return Color("9874df")
		"paper": return Color("ad65c0")
		"dusk": return Color("b75d97")
		"lagoon": return Color("8373d7")
		_: return Color("9b64d5")


static func _poly(v, points: Array, color: Color, outlined: bool = true) -> void:
	v._poly(PackedVector2Array(points), color, outlined)
