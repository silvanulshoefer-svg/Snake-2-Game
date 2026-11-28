extends RefCounted
## Own procedural geometry. Permanent effects allocate no particles or nodes.
const Layout = preload("res://scripts/presentation/board_layout.gd")
const CYAN := Color("65fff4")
const VIOLET := Color("b894ff")
const MAX_SPARKS: int = 16

static func body(v, paths: Array[PackedVector2Array], active: bool, seconds: float, rhythm: Vector2 = Vector2.ZERO) -> void:
	if not active: return
	var beat: float = clampf(rhythm.x * 0.65 + rhythm.y * 0.35, 0.0, 1.0)
	var total: int = 0
	for path in paths:
		if path.size() < 2: continue
		v.draw_polyline(path, Color(VIOLET, 0.11 + beat * 0.015), 28.0, true)
		v.draw_polyline(path, Color(CYAN, 0.13 + 0.025 * sin(seconds * 3.0) + beat * 0.025), 25.0, true)
		var stride: int = maxi(1, ceili(float(path.size()) / MAX_SPARKS))
		for index in range(0, path.size(), stride):
			if total >= MAX_SPARKS: break
			total += 1
			var at: Vector2 = path[index] + Vector2.from_angle(seconds + index * 1.73) * 10.0
			if Layout.BOARD_RECT.has_point(at): v.draw_circle(at, 1.5, Color(CYAN if index % 2 else VIOLET, 0.65), true, -1.0, true)

static func head(v, at: Vector2, suction: bool, flight: Dictionary, events: Array[Dictionary], seconds: float, rhythm: Vector2 = Vector2.ZERO) -> void:
	if suction:
		var ink = preload("res://scripts/presentation/arcade_ink.gd")
		ink.stamp(v,at,48.,ink.GATE,-seconds*.64,Color(CYAN,.62))
		var beat: float = clampf(rhythm.x * 0.7 + rhythm.y * 0.3, 0.0, 1.0)
		for ring in range(2):
			v.draw_arc(at, 17.0 + ring * 4.0 + beat * 0.8, seconds * 2 + ring * PI, seconds * 2 + ring * PI + 3.9, 24, Color(CYAN if ring == 0 else VIOLET, 0.48 + beat * 0.08), 1.3 + beat * 0.15, true)
	if bool(flight.get("active", false)) and bool(flight.get("cosmic", false)):
		var apple: Vector2 = flight.position
		var along: Vector2 = (at - apple).normalized()
		var side := Vector2(-along.y, along.x)
		for index in range(4):
			var points := PackedVector2Array()
			for step in range(6):
				points.append(apple - along * step * 9.0 + side * sin(step * 0.8 + seconds * 12 + index) * (1 + index))
			v.draw_polyline(points, Color(CYAN if index % 2 else VIOLET, 0.46 - index * 0.07), 1.8, true)
	for event in events:
		var kind: String = str(event.get("kind", ""))
		if kind not in ["cosmic_collect", "galactic_enemy", "galactic_boss", "galactic_wall"]: continue
		var fraction: float = clampf(float(event.age) / float(event.duration), 0.0, 1.0)
		var center: Vector2 = event.center
		var radius: float = (110.0 if kind == "galactic_boss" else 38.0 if kind == "galactic_enemy" else 27.0) * fraction + 5.0
		var alpha: float = 1.0 - fraction
		v.draw_arc(center, radius, 0, TAU, 40, Color(CYAN, alpha * 0.8), 3.5 if kind == "galactic_boss" else 2.0, true)
		v.draw_circle(center, maxf(0.5, radius * (1.0 - fraction)), Color(VIOLET, alpha * 0.18), true, -1.0, true)
		for index in range(12 if kind == "galactic_boss" else 6):
			var direction := Vector2.from_angle(index * TAU / (12 if kind == "galactic_boss" else 6) + 0.2)
			var point: Vector2 = center + direction * radius
			if Layout.BOARD_RECT.has_point(point):
				v.draw_line(point, point + direction * 8.0 * alpha, Color(VIOLET, alpha), 2.0, true)
