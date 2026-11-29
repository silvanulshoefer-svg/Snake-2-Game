extends RefCounted
## Fixed geometry budgets, no nodes, textures, shaders or gameplay timers.
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const MAX_EVENTS := 12
const MAX_GHOST_SEGMENTS := 32
const MAX_TRAILS := 4
const FROST := Color("9beaff")
const VIOLET := Color("c291ff")
const GOLD := Color("ffd36a")
const UNIT_RING: Array[Vector2] = [
	Vector2(1.000000000000, 0.000000000000), Vector2(0.995184726672, 0.098017140330), Vector2(0.980785280403, 0.195090322016),
	Vector2(0.956940335732, 0.290284677254), Vector2(0.923879532511, 0.382683432365), Vector2(0.881921264348, 0.471396736826),
	Vector2(0.831469612303, 0.555570233020), Vector2(0.773010453363, 0.634393284164), Vector2(0.707106781187, 0.707106781187),
	Vector2(0.634393284164, 0.773010453363), Vector2(0.555570233020, 0.831469612303), Vector2(0.471396736826, 0.881921264348),
	Vector2(0.382683432365, 0.923879532511), Vector2(0.290284677254, 0.956940335732), Vector2(0.195090322016, 0.980785280403),
	Vector2(0.098017140330, 0.995184726672), Vector2(0.000000000000, 1.000000000000), Vector2(-0.098017140330, 0.995184726672),
	Vector2(-0.195090322016, 0.980785280403), Vector2(-0.290284677254, 0.956940335732), Vector2(-0.382683432365, 0.923879532511),
	Vector2(-0.471396736826, 0.881921264348), Vector2(-0.555570233020, 0.831469612303), Vector2(-0.634393284164, 0.773010453363),
	Vector2(-0.707106781187, 0.707106781187), Vector2(-0.773010453363, 0.634393284164), Vector2(-0.831469612303, 0.555570233020),
	Vector2(-0.881921264348, 0.471396736826), Vector2(-0.923879532511, 0.382683432365), Vector2(-0.956940335732, 0.290284677254),
	Vector2(-0.980785280403, 0.195090322016), Vector2(-0.995184726672, 0.098017140330), Vector2(-1.000000000000, 0.000000000000),
	Vector2(-0.995184726672, -0.098017140330), Vector2(-0.980785280403, -0.195090322016), Vector2(-0.956940335732, -0.290284677254),
	Vector2(-0.923879532511, -0.382683432365), Vector2(-0.881921264348, -0.471396736826), Vector2(-0.831469612303, -0.555570233020),
	Vector2(-0.773010453363, -0.634393284164), Vector2(-0.707106781187, -0.707106781187), Vector2(-0.634393284164, -0.773010453363),
	Vector2(-0.555570233020, -0.831469612303), Vector2(-0.471396736826, -0.881921264348), Vector2(-0.382683432365, -0.923879532511),
	Vector2(-0.290284677254, -0.956940335732), Vector2(-0.195090322016, -0.980785280403), Vector2(-0.098017140330, -0.995184726672),
	Vector2(-0.000000000000, -1.000000000000), Vector2(0.098017140330, -0.995184726672), Vector2(0.195090322016, -0.980785280403),
	Vector2(0.290284677254, -0.956940335732), Vector2(0.382683432365, -0.923879532511), Vector2(0.471396736826, -0.881921264348),
	Vector2(0.555570233020, -0.831469612303), Vector2(0.634393284164, -0.773010453363), Vector2(0.707106781187, -0.707106781187),
	Vector2(0.773010453363, -0.634393284164), Vector2(0.831469612303, -0.555570233020), Vector2(0.881921264348, -0.471396736826),
	Vector2(0.923879532511, -0.382683432365), Vector2(0.956940335732, -0.290284677254), Vector2(0.980785280403, -0.195090322016),
	Vector2(0.995184726672, -0.098017140330), Vector2(1.000000000000, -0.000000000000),
]


const CAST_STYLES := {
	"frost_wave": [Ink.ICE, FROST], "shock_wave": [Ink.BLAST, VIOLET],
	"time_slow": [Ink.SIGHT, VIOLET], "rewind": [Ink.GATE, Color("82ebef")],
	"predator": [Ink.COMET, Color("ff775f")], "doppelganger": [Ink.SILK, VIOLET],
	"phoenix": [Ink.FLAME, GOLD], "burrow": [Ink.DUST, Color("deb58c")],
	"sprint": [Ink.COMET, FROST], "shield": [Ink.SIGIL, FROST],
	"shedding": [Ink.FRACTURE, Color("91ecb1")], "wall_portal": [Ink.GATE, FROST],
	"wormhole": [Ink.VORTEX, VIOLET], "shield_drone": [Ink.SIGHT, Color("82ebef")],
	"chain_lightning": [Ink.VOLTAGE, FROST], "bomb_tail": [Ink.BLAST, GOLD],
	"gravity_jump": [Ink.VORTEX, VIOLET], "gravity_arrive": [Ink.GATE, FROST],
	"golden_harvest": [Ink.GLINT, GOLD], "apple_duplicator": [Ink.SPORES, Color("ffcdb0")],
}


static func activation(v: CanvasItem, id: String, at: Vector2, t: float) -> void:
	var style: Array = CAST_STYLES[id]
	var tint: Color = style[1]
	var inward := id in ["gravity_jump", "rewind", "time_slow", "burrow", "wormhole", "doppelganger"]
	var kick := sin(PI * clampf(t * 2.6, 0.0, 1.0))
	Ink.stamp(v, at, 26.0 + kick * 15.0, style[0], -t if inward else t, Color(tint, 0.8 * (1.0 - t)))
	Ink.spiral(v, at, 38.0 if id == "phoenix" else 24.0, t, 3 + int(style[0]) % 4, tint, inward)


static func state_for(state: Dictionary, id: String) -> Dictionary:
	return state.get("abilities", {}).get(id, {})


static func draw_underlay(v, state: Dictionary, seconds: float) -> void:
	if bool(state_for(state, "time_slow").get("active", false)):
		var center := Layout.BOARD_RECT.get_center()
		for i in 12:
			var axis := Vector2.from_angle(i*TAU/12.-PI*.5)
			var at := center + axis * Layout.BOARD_RECT.size * .47
			v.draw_line(at,at-axis*(11. if i%3==0 else 6.),Color(VIOLET,.43),2.,true)
		v.draw_rect(Layout.BOARD_RECT, Color(0.35, 0.30, 0.75, 0.075))
		for index in range(14):
			var at := Layout.BOARD_RECT.position + Vector2(fposmod(index * 73.2 + seconds * 8, Layout.BOARD_RECT.size.x), fposmod(index * 43.7 - seconds * 12, Layout.BOARD_RECT.size.y))
			v.draw_arc(at, 2.0 + index % 3, seconds * 0.5, seconds * 0.5 + PI * 0.7, 8, Color(VIOLET, 0.26), 0.8, true)
	var trails: Array = state.get("rewind_trails", [])
	for index in range(mini(trails.size(), MAX_TRAILS)):
		var trail: Variant = trails[index]
		if trail is Array or trail is PackedVector2Array:
			var points := PackedVector2Array()
			for item in trail:
				points.append(Layout.cell_center(item) if item is Vector2i else Vector2(item))
			if not points.is_empty(): Ink.stamp(v,points[0],31.,Ink.GATE,-seconds,Color(VIOLET,.38))
			_draw_ghost_path(v, points, 0.10 + index * 0.035, 7.0, seconds, false)
	draw_ghost(v, state.get("ghost", {}), seconds)


static func draw(v, head: Vector2, angle: float, state: Dictionary, events: Array[Dictionary], seconds: float) -> void:
	var particle_budget: int = maxi(4, 64 / maxi(1, mini(events.size(), MAX_EVENTS)))
	if bool(state_for(state, "predator").get("active", false)):
		v.draw_circle(head, 18.0, Color(1.0, 0.22, 0.18, 0.13), true, -1.0, true)
		v.draw_arc(head, 14.5, angle - 1.9, angle + 1.9, 22, Color("ff705e"), 2.1, true)
		for side in [-1, 1]:
			var eye: Vector2 = head + Vector2(5.5, side * 4.0).rotated(angle)
			v.draw_circle(eye, 2.2, Color("fff1a1"), true, -1.0, true)
			v.draw_line(eye + Vector2(-2, -side).rotated(angle), eye + Vector2(3, side).rotated(angle), Color("ff624d"), 1.0, true)
		for index in range(7):
			var amount: float = fposmod(seconds * 1.8 + index / 7.0, 1.0)
			var at: Vector2 = head + Vector2(-10 - amount * 23, sin(index * 2.4) * (7 + amount * 6)).rotated(angle)
			if Layout.BOARD_RECT.has_point(at): v.draw_circle(at, 1.3, Color(1.0, 0.32, 0.16, (1.0 - amount) * 0.7), true, -1.0, true)
	var phoenix: Dictionary = state.get("phoenix", state_for(state, "phoenix"))
	if float(state.get("phoenix_grace", 0.0)) > 0.2 or bool(phoenix.get("active", false)):
		v.draw_arc(head, 17.0 + sin(seconds * 5.0), -seconds, TAU - seconds, 28, Color(GOLD, 0.72), 1.5, true)
	for index in range(mini(events.size(), MAX_EVENTS)):
		var event: Dictionary = events[index]
		var fraction: float = clampf(float(event.get("age", 0.0)) / maxf(0.001, float(event.get("duration", 0.6))), 0.0, 1.0)
		var center: Vector2 = event.get("center", head)
		var kind: String = String(event.get("kind", ""))
		match kind:
			"frost_wave", "shock_wave":
				var tint: Color = FROST if kind == "frost_wave" else VIOLET
				var radius: float = maxf(20.0, float(event.get("radius", 3.0)) * Layout.CELL_SIZE) * (1.0 - pow(1.0 - fraction, 3))
				_ring(v, center, radius, Color(tint, (1.0 - fraction) * 0.85), 2.6)
				_ring(v, center, radius * 0.88, Color(tint, (1.0 - fraction) * 0.23), 5.0)
				var sparks := PackedVector2Array()
				var count: int = mini(16, particle_budget)
				for particle in range(count):
					var at: Vector2 = center + Vector2.from_angle(particle * TAU / count + 0.1 * sin(particle)) * radius
					if not Layout.BOARD_RECT.grow(-5).has_point(at): continue
					Ink.stamp(v,at,12.+9.*(1.-fraction),Ink.ICE if kind=="frost_wave" else Ink.VOLTAGE,fraction+particle*.17,Color(tint,1.-fraction))
					if kind == "frost_wave":
						for arm in range(3):
							var along: Vector2 = Vector2.from_angle(arm * PI / 3.0) * 3.0
							sparks.append(at - along)
							sparks.append(at + along)
					else:
						var points := PackedVector2Array([at + Vector2(-3, -4), at + Vector2(2, -1), at + Vector2(-1, 1), at + Vector2(4, 4)])
						for edge in range(1, points.size()):
							sparks.append(points[edge - 1])
							sparks.append(points[edge])
				if not sparks.is_empty(): v.draw_multiline(sparks, Color(tint, 1.0 - fraction), 1.0 if kind == "frost_wave" else 1.3, true)
			"combo_ready":
				_ring(v, center, 13.0 + fraction * 13.0, Color(GOLD, (1.0 - fraction) * 0.45), 1.5)
			"apple_combo":
				preload("res://scripts/presentation/impact_art.gd").burst(v, center, fraction, 30.0, GOLD, mini(6, particle_budget))
				Ink.stamp(v,center,40.+18.*fraction,Ink.GLINT,fraction,Color(GOLD,1.-fraction))
				var text_at := center + Vector2(-38.0, -13.0 - fraction * 15.0)
				text_at.x = clampf(text_at.x, Layout.BOARD_RECT.position.x + 3.0, Layout.BOARD_RECT.end.x - 90.0)
				text_at.y = maxf(text_at.y, Layout.BOARD_RECT.position.y + 16.0)
				v.draw_string(ThemeDB.fallback_font, text_at, "COMBO +%d" % int(event.bonus),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(GOLD, 1.0 - fraction))
			"phoenix": _phoenix(v, center, fraction, seconds, mini(20, particle_budget))
			"thaw", "projectile_destroyed", "enemy_destroyed", "ghost_summon", "ghost_dissolve", "doppelganger", "rewind":
				var tint: Color = FROST if kind == "thaw" else Color("ff8166") if kind == "enemy_destroyed" else VIOLET
				if kind in ["doppelganger","ghost_summon","rewind"]: Ink.stamp(v,center,48.+fraction*22.,Ink.GATE if kind=="rewind" else Ink.SIGIL,-fraction,Color(tint,1.-fraction))
				if kind == "enemy_destroyed":
					var chain := int(event.get("chain", 0))
					tint = tint.lerp(GOLD, chain * 0.22)
					preload("res://scripts/presentation/impact_art.gd").burst(v, center, fraction,
						37.0 + 5.0 * chain, tint, mini(6 + chain, particle_budget), 0.2)
				_ring(v, center, 12.0 + (1.0 - pow(1.0 - fraction, 2)) * 36.0, Color(tint, (1.0 - fraction) * 0.7), 1.3)
				var sparks := PackedVector2Array()
				var count: int = mini(12, particle_budget)
				for particle in range(count):
					var at: Vector2 = center + Vector2.from_angle(particle * TAU / count) * (6 + fraction * (28 + particle % 3 * 7))
					if not Layout.BOARD_RECT.grow(-4).has_point(at): continue
					sparks.append(at)
					sparks.append(at + Vector2.from_angle(particle * TAU / count + fraction) * 3.0)
				if not sparks.is_empty(): v.draw_multiline(sparks, Color(tint, 1.0 - fraction), 1.4, true)


static func ghost_positions(state: Dictionary) -> PackedVector2Array:
	var cells: Array = state.get("cells", [])
	var previous: Array = state.get("previous", cells)
	var alpha: float = clampf(float(state.get("progress", 1.0)), 0.0, 1.0)
	var result := PackedVector2Array()
	for index in range(mini(cells.size(), MAX_GHOST_SEGMENTS)):
		var cell: Vector2i = cells[index]
		var old: Vector2i = previous[mini(index, previous.size() - 1)] if not previous.is_empty() else cell
		var target: Vector2 = Layout.cell_center(cell)
		if old.distance_squared_to(cell) > 4:
			# A ghost never draws a diagonal seam across a portal or spawn jump.
			result.append(target)
		else: result.append(Layout.cell_center(old).lerp(target, alpha))
	return result


static func draw_ghost(v, state: Dictionary, seconds: float) -> void:
	if not bool(state.get("active", false)) and float(state.get("fade", 0.0)) <= 0.0: return
	_draw_ghost_path(v, ghost_positions(state), ghost_opacity(state) * 0.56, 8.0, seconds, true)


static func ghost_opacity(state: Dictionary) -> float:
	# The model's fade counter starts only when the helper has ended. Its
	# normal active snapshot deliberately contains fade=0 and stays visible.
	return 1.0 if bool(state.get("active", false)) else clampf(float(state.get("fade", 0.0)), 0.0, 1.0)


static func _draw_ghost_path(v, points: PackedVector2Array, opacity: float, width: float, seconds: float, eyes: bool) -> void:
	if points.is_empty(): return
	for index in range(1, mini(points.size(), MAX_GHOST_SEGMENTS)):
		if points[index - 1].distance_squared_to(points[index]) > pow(Layout.CELL_SIZE * 1.6, 2): continue
		v.draw_line(points[index - 1], points[index], Color("9c8bff", opacity * 0.44), width * 2.35, true)
		v.draw_line(points[index - 1], points[index], Color("b7d8ff", opacity), width * 1.65, true)
		v.draw_line(points[index - 1], points[index], Color("6f7cde", opacity), width * 1.20, true)
	for index in range(mini(points.size(), MAX_GHOST_SEGMENTS)):
		var at: Vector2 = points[index]
		v.draw_circle(at, width * 0.81, Color("9db8ff", opacity * 0.65), true, -1.0, true)
		if index % 2 == 0:
			var particle: Vector2 = at + Vector2(sin(seconds * 1.5 + index) * 12, -10 - fposmod(seconds * 8 + index * 4, 13))
			if Layout.BOARD_RECT.has_point(particle): v.draw_circle(particle, 1.0, Color("c7aeff", opacity * 0.7), true, -1.0, true)
	if eyes:
		var angle: float = (points[0] - points[1]).angle() if points.size() > 1 else 0.0
		for side in [-1, 1]: v.draw_circle(points[0] + Vector2(3, side * 3).rotated(angle), 1.4, Color("e7f7ff", opacity * 1.5), true, -1.0, true)


static func draw_enemy_status(v, rect: Rect2, state: Dictionary, seconds: float) -> void:
	if bool(state.get("ability_frozen", false)) or bool(state.get("ability_frosted", false)):
		var frozen: bool = bool(state.get("ability_frozen", false))
		v.draw_rect(rect.grow(1.0), Color(FROST, 0.17 if frozen else 0.08))
		v.draw_rect(rect.grow(1.0), Color(FROST, 0.7 if frozen else 0.4), false, 1.2)
		for index in range(4):
			var at: Vector2 = rect.position + rect.size * Vector2(0.2 + (index % 2) * 0.6, 0.2 + (index / 2) * 0.6)
			_snow(v, at, 3.2, Color(FROST, 0.7))
	if bool(state.get("ability_stunned", false)):
		var center: Vector2 = rect.get_center()
		v.draw_arc(center, minf(rect.size.x, rect.size.y) * 0.55, seconds, seconds + TAU * 0.75, 20, Color(VIOLET, 0.7), 1.4, true)
		for index in range(3):
			var at: Vector2 = center + Vector2.from_angle(seconds * 1.8 + index * TAU / 3) * minf(rect.size.x, rect.size.y) * 0.5
			v.draw_circle(at, 1.6, Color("e2c2ff"), true, -1.0, true)


static func draw_icon(v, id: String, center: Vector2, radius: float, color: Color) -> void:
	match id:
		"frost_wave": _snow(v, center, radius, color)
		"time_slow", "rewind":
			v.draw_arc(center, radius, 0.3, TAU - 0.2, 18, color, 1.2, true)
			v.draw_line(center, center + Vector2(0, -radius * 0.65), color, 1.2, true)
			v.draw_line(center, center + Vector2(radius * 0.5, 0), color, 1.2, true)
			if id == "rewind": v.draw_polyline(PackedVector2Array([center + Vector2(-radius - 2, -3), center + Vector2(-radius, 1), center + Vector2(-radius + 4, -2)]), color, 1.3, true)
		"shock_wave":
			v.draw_arc(center, radius, 0, TAU, 18, Color(color, 0.5), 1.0, true)
			v.draw_polyline(PackedVector2Array([center + Vector2(2, -radius), center + Vector2(-3, 1), center + Vector2(2, 0), center + Vector2(-2, radius)]), color, 1.7, true)
		"predator":
			v.draw_colored_polygon(PackedVector2Array([center + Vector2(-radius, -radius), center + Vector2(-3, 4), center + Vector2(3, 4), center + Vector2(radius, -radius), center + Vector2(0, -3)]), Color(color, 0.75))
			for side in [-1, 1]: v.draw_circle(center + Vector2(side * 3.0, -1), 1.1, Color("fff1b5"), true, -1.0, true)
		"doppelganger":
			v.draw_arc(center + Vector2(0, -1), radius * 0.8, PI, TAU, 16, color, 1.5, true)
			v.draw_polyline(PackedVector2Array([center + Vector2(-radius * 0.8, -1), center + Vector2(-radius * 0.8, radius), center + Vector2(-2, radius - 3), center + Vector2(2, radius), center + Vector2(radius * 0.8, radius - 2), center + Vector2(radius * 0.8, -1)]), color, 1.4, true)
		_:
			v.draw_arc(center, radius * 0.7, 0, TAU, 16, color, 1.0, true)
			v.draw_line(center - Vector2(radius * 0.4, 0), center + Vector2(radius * 0.4, 0), color, 1.0, true)


static func _snow(v, at: Vector2, radius: float, tint: Color) -> void:
	var lines := PackedVector2Array()
	for index in range(3):
		var along: Vector2 = Vector2.from_angle(index * PI / 3.0) * radius
		lines.append(at - along)
		lines.append(at + along)
	v.draw_multiline(lines, tint, 1.0, true)


static func _ring(v, center: Vector2, radius: float, color: Color, width: float) -> void:
	# Clipped arc segments never paint the HUD even beside a board boundary.
	var lines := PackedVector2Array()
	var clip: Rect2 = Layout.BOARD_RECT.grow(-width)
	for index in range(64):
		var start: Vector2 = center + UNIT_RING[index] * radius
		var end: Vector2 = center + UNIT_RING[index + 1] * radius
		if clip.has_point(start) and clip.has_point(end):
			lines.append(start)
			lines.append(end)
	if not lines.is_empty(): v.draw_multiline(lines, color, width, true)


static func _phoenix(v, center: Vector2, fraction: float, seconds: float, count: int) -> void:
	var fade: float = 1.0 - fraction
	_ring(v, center, 14.0 + fraction * 56.0, Color(GOLD, fade * 0.8), 3.0)
	for index in range(count):
		var angle: float = index * TAU / count + fraction * 4
		var at: Vector2 = center + Vector2.from_angle(angle) * (8 + fraction * 45)
		if not Layout.BOARD_RECT.grow(-12).has_point(at): continue
		var size: float = (5 + sin(index * 2.3 + seconds * 7) * 2) * fade
		v.draw_colored_polygon(PackedVector2Array([at + Vector2(-size, 3), at + Vector2(0, -size * 2.5), at + Vector2(size, 3)]), Color("ff8546", fade * 0.8))
		v.draw_circle(at, maxf(0.1, size * 0.5), Color(GOLD, fade), true, -1.0, true)
	Ink.stamp(v,center,70.+32.*fraction,Ink.FLAME,fraction,Color(GOLD,fade*.84))
	var bird: Vector2 = center + Vector2(0, -28 - fraction * 22)
	if not Layout.BOARD_RECT.grow(-38).has_point(bird): bird = center
	var stretch: float = sin(fraction * PI) * 1.2 + 0.5
	var polygon := PackedVector2Array([Vector2(0, -16), Vector2(5, -7), Vector2(26, -17), Vector2(17, 1), Vector2(6, 5), Vector2(0, 20), Vector2(-6, 5), Vector2(-17, 1), Vector2(-26, -17), Vector2(-5, -7)])
	for index in range(polygon.size()): polygon[index] = bird + polygon[index] * stretch
	v.draw_colored_polygon(polygon, Color(GOLD, fade * 0.7))
