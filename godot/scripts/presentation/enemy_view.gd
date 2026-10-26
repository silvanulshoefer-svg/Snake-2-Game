class_name SnakeEnemyView
extends Node2D
## Pure snapshot renderer. No movement, collision checks, timer or live tween.

const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const WARNING := Color("f8d181")
const DANGER := Color("ff8c91")
const FRIENDLY := Color("8de2cd")
const INK := Color("101923")
const RIM := Color("f0ece3")
const DIGIT_SEGMENTS := [
	"abcedf", "bc", "abged", "abgcd", "fgbc", "afgcd",
	"afgecd", "abc", "abcdefg", "abfgcd",
]
## Conservative local artwork bounds before VISUAL_SCALE. Each box unions the
## analytic shape envelope with native alpha bounds at all four cardinal angles
## and both sin(time * 6) animation extrema. Sharp polyline joins project beyond
## half the line width, especially the urchin's decorative spines. An additional
## 0.5 local pixel, rounded outward to a half-pixel grid, reserves subpixel/AA
## coverage. The largest reserved half-extent is 15.5 * 1.35 = 20.925 pixels:
## about 7 decorative pixels beyond a cell (native measured overhang: 6 pixels).
## Only the marked 28-pixel cell collides. Edge clamping moves art, never rules.
const DESIGN_BOUNDS := {
	"electro_mine": Rect2(-14.0, -14.0, 28.0, 28.0),
	"thorn_flower": Rect2(-12.5, -14.0, 27.5, 28.0),
	"orbital_mine": Rect2(-12.0, -13.5, 24.0, 23.0),
	"pixel_mine": Rect2(-12.5, -12.5, 25.0, 25.0),
	"lava_rock": Rect2(-12.0, -12.5, 24.5, 25.0),
	"sea_urchin": Rect2(-15.5, -15.5, 31.0, 31.0),
	"crawler_bot": Rect2(-9.0, -11.0, 18.0, 22.0),
	"leaf_beetle": Rect2(-10.5, -12.0, 22.5, 24.0),
	"scout_saucer": Rect2(-12.0, -12.0, 25.5, 24.0),
	"pixel_beetle": Rect2(-9.0, -11.0, 18.0, 22.0),
	"lava_beetle": Rect2(-10.5, -12.0, 22.5, 24.0),
	"crab": Rect2(-10.0, -13.5, 23.5, 27.0),
	"security_drone": Rect2(-12.5, -11.0, 25.0, 22.0),
	"jaguar": Rect2(-9.5, -12.0, 22.0, 24.0),
	"tentacle_alien": Rect2(-13.5, -11.0, 26.0, 22.0),
	"pixel_monster": Rect2(-10.5, -12.0, 22.5, 24.0),
	"fire_spirit": Rect2(-13.5, -14.0, 26.0, 26.0),
	"predator_fish": Rect2(-13.5, -14.0, 26.0, 25.0),
	"energy_bomb": Rect2(-11.0, -11.0, 22.0, 22.0),
	"seed_bomb": Rect2(-12.0, -13.5, 24.5, 25.5),
	"plasma_charge": Rect2(-11.0, -12.0, 23.5, 24.0),
	"pixel_bomb": Rect2(-10.5, -11.0, 21.0, 21.5),
	"volcano": Rect2(-13.5, -10.5, 27.0, 22.5),
	"naval_mine": Rect2(-9.5, -9.5, 19.0, 19.0),
	"collector_bot": Rect2(-11.0, -13.5, 20.0, 21.0),
	"monkey": Rect2(-12.5, -12.5, 24.5, 25.0),
	"collector_alien": Rect2(-10.5, -12.5, 22.5, 25.0),
	"pixel_thief": Rect2(-9.5, -11.0, 18.5, 20.5),
	"fire_imp": Rect2(-13.5, -13.5, 25.5, 27.0),
	"collector_fish": Rect2(-13.5, -11.0, 26.0, 22.0),
}

var _snapshot: Dictionary = {}
var _appearance: Dictionary = {}


func _init() -> void:
	z_index = 1
	_appearance = Catalog.appearance("", "classic")


func present(snapshot: Dictionary, background_id: String) -> void:
	_snapshot = snapshot.duplicate(true)
	_appearance = Catalog.appearance(String(snapshot.get("enemy_id", "")), background_id)
	queue_redraw()


func clear() -> void:
	_snapshot.clear()
	queue_redraw()


func geometry_snapshot() -> Array[Dictionary]:
	## These are the very cell rectangles consumed by _draw, not collision rules.
	var regions: Array[Dictionary] = []
	var hazards: Array[Vector2i] = _valid_cells(_snapshot.get("danger_cells", []))
	for cell in _valid_cells(_snapshot.get("warning_cells", [])):
		if cell not in hazards:
			regions.append({"kind": "warning", "cell": cell, "rect": _cell_rect(cell)})
	for cell in hazards:
		regions.append({"kind": "danger", "cell": cell, "rect": _cell_rect(cell)})
	var cell: Vector2i = _snapshot.get("cell", Vector2i(-1, -1))
	var phase: String = String(_snapshot.get("phase", "waiting"))
	if _valid_cell(cell) and phase in ["active", "countdown"]:
		var actor: Dictionary = {"kind": "actor", "cell": cell, "rect": _cell_rect(cell)}
		actor.merge(_actor_geometry(cell))
		regions.append(actor)
	return regions


func actor_visual_bounds() -> Rect2:
	## Decorative body bounds; the unchanged region.rect is the hit cell.
	for region in geometry_snapshot():
		if region["kind"] == "actor":
			return region["actor_rect"]
	return Rect2()


func _actor_geometry(cell: Vector2i) -> Dictionary:
	var angle: float = 0.0
	if String(_snapshot.get("enemy_id", "")) in ["beetle", "chaser", "thief"]:
		var heading: Vector2i = _snapshot.get("heading", Vector2i.RIGHT)
		if heading != Vector2i.ZERO:
			angle = Vector2(heading).angle()
	var local_bounds: Rect2 = DESIGN_BOUNDS.get(String(_appearance["design"]),
		Rect2(-11.5, -11.5, 23.0, 23.0))
	var scale_factor: float = Balance.VISUAL_SCALE
	var orientation := Transform2D(angle, Vector2.ZERO).scaled(Vector2.ONE * scale_factor)
	var relative_bounds: Rect2 = orientation * local_bounds
	var center: Vector2 = Layout.cell_center(cell)
	center.x = clampf(center.x, Layout.BOARD_RECT.position.x - relative_bounds.position.x,
		Layout.BOARD_RECT.end.x - relative_bounds.end.x)
	center.y = clampf(center.y, Layout.BOARD_RECT.position.y - relative_bounds.position.y,
		Layout.BOARD_RECT.end.y - relative_bounds.end.y)
	return {"actor_scale": scale_factor, "actor_angle": angle, "actor_center": center,
		"local_body_bounds": local_bounds,
		"actor_rect": Rect2(relative_bounds.position + center, relative_bounds.size)}


func _valid_cells(source: Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for value in source:
		if value is Vector2i and _valid_cell(value) and value not in result:
			result.append(value)
	return result


func _valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Layout.COLUMNS and cell.y < Layout.ROWS


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2.ONE * Layout.CELL_SIZE)


func _draw() -> void:
	var phase: String = String(_snapshot.get("phase", "waiting"))
	var seconds: float = float(_snapshot.get("time", 0.0))
	var pulse: float = 0.5 + 0.5 * sin(seconds * 7.0)
	var urgent: bool = phase == "countdown" and bool(_snapshot.get("urgent", false))
	var enemy_id: String = String(_snapshot.get("enemy_id", ""))
	for region in geometry_snapshot():
		var rect: Rect2 = region["rect"]
		match String(region["kind"]):
			"warning":
				_draw_warning(rect, pulse, urgent)
			"danger":
				_draw_danger(rect, phase == "explosion", pulse)
			"actor":
				var cell: Vector2i = region["cell"]
				draw_set_transform(region["actor_center"], float(region["actor_angle"]),
					Vector2.ONE * float(region["actor_scale"]))
				_draw_actor(String(_appearance["design"]), seconds)
				draw_set_transform(Vector2.ZERO)
				# Enlarged details can overlap the cell edge. Reapply the unchanged
				# hit-cell outline so decorative overhang is never a hidden hitbox.
				if cell in _snapshot.get("danger_cells", []):
					_draw_danger_frame(rect)
				elif cell in _snapshot.get("warning_cells", []):
					_draw_warning_frame(rect, pulse, urgent)
				if enemy_id == "thief":
					# Teal, open corners mean a harmless competitor, not a red hazard.
					_draw_corners(rect.grow(-1.5), FRIENDLY, 4.0, 1.2)
					draw_set_transform(rect.get_center() + Vector2(7, 7))
					_draw_apple_badge()
					draw_set_transform(Vector2.ZERO)
				elif enemy_id == "bomb" and phase == "countdown":
					draw_set_transform(region["actor_center"], 0.0, Vector2.ONE * Balance.VISUAL_SCALE)
					_draw_countdown(float(_snapshot.get("phase_left", 0.0)), urgent)
					draw_set_transform(Vector2.ZERO)
				_draw_intent(cell, _snapshot.get("next_cell", cell), enemy_id)


func _draw_warning(rect: Rect2, pulse: float, urgent: bool) -> void:
	var color: Color = DANGER.lerp(WARNING, 0.3) if urgent else WARNING
	# Allow for the dark stroke and antialias fringe even on edge cells.
	var inner: Rect2 = rect.grow(-2.2)
	draw_rect(inner, Color(color, 0.09 + pulse * 0.035))
	_draw_warning_frame(rect, pulse, urgent)
	# A hollow diamond/exclamation is a future threat, never an active body.
	var center: Vector2 = rect.get_center()
	draw_polyline(PackedVector2Array([center + Vector2(0, -4), center + Vector2(4, 0),
		center + Vector2(0, 4), center + Vector2(-4, 0), center + Vector2(0, -4)]),
		Color(color, 0.7), 1.0, true)


func _draw_warning_frame(rect: Rect2, pulse: float, urgent: bool) -> void:
	var color: Color = DANGER.lerp(WARNING, 0.3) if urgent else WARNING
	var inner: Rect2 = rect.grow(-2.2)
	_draw_corners(inner, Color(INK, 0.95), 5.0, 3.1)
	_draw_corners(inner, Color(color, 0.72 + pulse * 0.28), 5.0, 1.3)


func _draw_danger(rect: Rect2, explosion: bool, pulse: float) -> void:
	var inner: Rect2 = rect.grow(-2.0)
	draw_rect(inner, Color(DANGER, 0.13 if not explosion else 0.30 + pulse * 0.08))
	_draw_danger_frame(rect)
	if explosion:
		var center: Vector2 = rect.get_center()
		var flash: Color = Color("ffe4a8").lerp(DANGER, pulse * 0.35)
		draw_set_transform(center)
		_poly(_star(10.0, 4.0, 6, float(_snapshot.get("time", 0.0)) * 0.7), flash)
		_disc(Vector2.ZERO, 3.1, Color("fff2c8"))
		draw_set_transform(Vector2.ZERO)


func _draw_danger_frame(rect: Rect2) -> void:
	var inner: Rect2 = rect.grow(-2.0)
	draw_rect(inner, INK, false, 2.5)
	draw_rect(inner, DANGER, false, 1.0)


func _draw_corners(rect: Rect2, color: Color, length: float, width: float) -> void:
	for corner in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var position: Vector2 = rect.position + rect.size * corner
		var inward := Vector2(1.0 if corner.x == 0 else -1.0, 1.0 if corner.y == 0 else -1.0)
		draw_polyline(PackedVector2Array([position + Vector2(inward.x * length, 0),
			position, position + Vector2(0, inward.y * length)]), color, width, true)


func _draw_intent(cell: Vector2i, next_cell: Vector2i, enemy_id: String) -> void:
	if enemy_id not in ["beetle", "chaser", "thief"] or next_cell == cell or not _valid_cell(next_cell):
		return
	var along: Vector2 = Vector2(next_cell - cell).normalized()
	var side := Vector2(-along.y, along.x)
	var tip: Vector2 = Layout.cell_center(cell) + along * 10.5
	var points := PackedVector2Array([tip - along * 2.5 + side * 2.1,
		tip, tip - along * 2.5 - side * 2.1])
	draw_polyline(points, INK, 3.3, true)
	draw_polyline(points, FRIENDLY if enemy_id == "thief" else RIM, 1.2, true)


func _draw_actor(design: String, seconds: float) -> void:
	var body: Color = _appearance["body"]
	var shade: Color = _appearance["shade"]
	var accent: Color = _appearance["accent"]
	var detail: Color = _appearance["detail"]
	var step: float = sin(seconds * 6.0)
	match design:
		"electro_mine":
			_poly(_star(10.3, 6.4, 8), shade)
			_poly(_regular(6.7, 6), body)
			draw_arc(Vector2.ZERO, 4.5, 0.0, TAU, 20, accent, 1.2, true)
			_disc(Vector2.ZERO, 2.0, DANGER)
		"thorn_flower":
			for index in range(5):
				_leaf(float(index) * TAU / 5.0, 10.7, body, shade)
			_disc(Vector2.ZERO, 4.7, detail)
			_poly(_star(3.7, 1.7, 5), accent)
		"orbital_mine":
			for index in range(3):
				var arm: Vector2 = Vector2.from_angle(float(index) * TAU / 3.0 - PI * 0.5)
				_wire(arm * 4.0, arm * 9.2, accent, 2.0)
				_disc(arm * 9.2, 1.3, detail)
			_disc(Vector2.ZERO, 6.5, body)
			draw_arc(Vector2.ZERO, 4.3, 0.3, 2.8, 12, accent, 1.0, true)
			_disc(Vector2(1, 1), 1.6, DANGER)
		"pixel_mine":
			_pixel_cross(body)
			draw_rect(Rect2(-5, -5, 10, 10), shade)
			draw_rect(Rect2(-2, -2, 4, 4), DANGER)
			draw_rect(Rect2(-4, -4, 2, 2), accent)
		"lava_rock":
			_poly(_rock(), shade)
			draw_polyline(PackedVector2Array([Vector2(-7, -4), Vector2(-1, -2), Vector2(1, 3),
				Vector2(7, 7)]), detail, 2.0, true)
			draw_polyline(PackedVector2Array([Vector2(-1, -2), Vector2(3, -7)]), accent, 1.3, true)
			_disc(Vector2(-3, 4), 1.2, accent)
		"sea_urchin":
			_poly(_star(10.4, 5.4, 11), detail)
			_disc(Vector2.ZERO, 6.3, shade)
			for dot in [Vector2(-3, -2), Vector2(2, -3), Vector2(0, 3)]:
				_disc(dot, 1.2, accent)
		"crawler_bot":
			for side in [-1, 1]:
				_box(Rect2(-6, float(side) * 7.0 - 2.0, 12, 4), shade)
				for x in [-4, 0, 4]:
					draw_line(Vector2(x, side * 8.5), Vector2(x, side * 6.0), accent, 1.0)
			_box(Rect2(-7, -5, 14, 10), body)
			draw_rect(Rect2(2, -3, 3, 6), INK)
			draw_rect(Rect2(3, -2, 1.5, 4), detail)
		"leaf_beetle", "lava_beetle":
			_legs(accent, step)
			_poly(PackedVector2Array([Vector2(-7, -5), Vector2(0, -7), Vector2(6, -4),
				Vector2(7, 4), Vector2(0, 7), Vector2(-7, 5)]), body if design == "leaf_beetle" else shade)
			draw_line(Vector2(-6, 0), Vector2(5, 0), shade if design == "leaf_beetle" else detail, 1.6, true)
			if design == "leaf_beetle":
				draw_line(Vector2(-4, -3), Vector2(1, -5), accent, 1.0, true)
			else:
				draw_line(Vector2(-2, -5), Vector2(1, 0), detail, 1.4, true)
				draw_line(Vector2(-4, 4), Vector2(1, 0), accent, 1.0, true)
			_disc(Vector2(6, 0), 3.0, shade)
			_eyes(Vector2(7, 0), accent, 1.7)
		"scout_saucer":
			for angle in [0.0, 2.1, 4.2]:
				var arm := Vector2.from_angle(angle) * 8.3
				_disc(arm, 2.0, detail)
			_poly(PackedVector2Array([Vector2(-9, 0), Vector2(-3, -6), Vector2(6, -5),
				Vector2(10, 0), Vector2(6, 5), Vector2(-3, 6)]), shade)
			_disc(Vector2(1, 0), 4.5, body)
			draw_line(Vector2(3, -2), Vector2(3, 2), accent, 2.0, true)
		"pixel_beetle":
			for side in [-1, 1]:
				for x in [-5, 1, 5]:
					_box(Rect2(x - 1, side * 7.0 - 2, 3, 4), shade)
			_box(Rect2(-7, -5, 14, 10), body)
			draw_rect(Rect2(-5, -3, 5, 2), accent)
			draw_rect(Rect2(3, -3, 3, 2), INK)
			draw_rect(Rect2(3, 1, 3, 2), INK)
		"crab":
			for side in [-1, 1]:
				_wire(Vector2(-3, side * 4), Vector2(-7, side * 8), accent, 1.5)
				_wire(Vector2(1, side * 4), Vector2(-1, side * 9), accent, 1.5)
				_poly(PackedVector2Array([Vector2(4, side * 4), Vector2(9, side * 9),
					Vector2(10, side * 4), Vector2(7, side * 5), Vector2(9, side * 1)]), detail)
			_poly(PackedVector2Array([Vector2(-7, -4), Vector2(3, -6), Vector2(6, 0),
				Vector2(3, 6), Vector2(-7, 4)]), body)
			_eyes(Vector2(5, 0), accent, 2.4)
		"security_drone":
			_poly(PackedVector2Array([Vector2(-9, -8), Vector2(6, -4), Vector2(10, 0),
				Vector2(6, 4), Vector2(-9, 8), Vector2(-5, 0)]), body)
			_poly(PackedVector2Array([Vector2(-7, -5), Vector2(-1, -2), Vector2(-2, 2), Vector2(-7, 5)]), shade)
			_disc(Vector2(4, 0), 3.1, DANGER)
			draw_line(Vector2(-3, -6), Vector2(0, -4), accent, 1.0, true)
		"jaguar":
			_poly(PackedVector2Array([Vector2(-7, -8), Vector2(-1, -6), Vector2(4, -9),
				Vector2(7, -4), Vector2(10, 0), Vector2(7, 4), Vector2(4, 9),
				Vector2(-1, 6), Vector2(-7, 8), Vector2(-6, 0)]), body)
			_disc(Vector2(5, 0), 4.0, accent)
			_eyes(Vector2(3, 0), INK, 3.3)
			for dot in [Vector2(-3, -4), Vector2(-4, 3), Vector2(-1, 1)]:
				draw_circle(dot, 1.3, shade, true, -1.0, true)
			draw_line(Vector2(8, -1), Vector2(8, 1), INK, 1.4, true)
		"tentacle_alien":
			for side in [-1, 1]:
				_wire(Vector2(-2, side * 3), Vector2(-7, side * (7.0 + step)), body, 2.3)
				_wire(Vector2(-7, side * (7.0 + step)), Vector2(-10, side * 5), accent, 1.4)
			_poly(PackedVector2Array([Vector2(-5, -4), Vector2(1, -8), Vector2(7, -5),
				Vector2(10, 0), Vector2(7, 5), Vector2(1, 8), Vector2(-5, 4)]), body)
			_eyes(Vector2(4, 0), INK, 3.2)
			draw_line(Vector2(7, -1), Vector2(7, 1), accent, 1.0, true)
		"pixel_monster":
			_poly(PackedVector2Array([Vector2(-8, -7), Vector2(-2, -7), Vector2(-2, -9),
				Vector2(5, -9), Vector2(5, -5), Vector2(9, -5), Vector2(9, 5),
				Vector2(5, 5), Vector2(5, 9), Vector2(-2, 9), Vector2(-2, 7), Vector2(-8, 7)]), body)
			draw_rect(Rect2(2, -5, 4, 3), INK)
			draw_rect(Rect2(2, 2, 4, 3), INK)
			draw_rect(Rect2(7, -3, 2, 6), shade)
			draw_rect(Rect2(7, -2, 2, 2), RIM)
		"fire_spirit":
			_poly(PackedVector2Array([Vector2(-10, 4), Vector2(-6, -1), Vector2(-7, -8),
				Vector2(-1, -5), Vector2(3, -10), Vector2(5, -5), Vector2(10, -1),
				Vector2(8, 5), Vector2(3, 9), Vector2(0, 6), Vector2(-5, 9)]), detail)
			_poly(PackedVector2Array([Vector2(-3, 4), Vector2(-1, -2), Vector2(3, -5),
				Vector2(7, 0), Vector2(5, 5)]), accent)
			_eyes(Vector2(3, 0), INK, 2.5)
		"predator_fish":
			_fish(body, shade, accent, false)
			_poly(PackedVector2Array([Vector2(-2, -5), Vector2(1, -10), Vector2(4, -5)]), detail)
			draw_line(Vector2(7, 2), Vector2(10, 2), INK, 1.3, true)
			_poly(PackedVector2Array([Vector2(7, 2), Vector2(8, 4), Vector2(9, 2)]), RIM, false)
		"energy_bomb":
			_box(Rect2(-9, -4, 18, 8), shade)
			_box(Rect2(-4, -9, 8, 18), body)
			draw_circle(Vector2.ZERO, 7.6, accent, false, 1.5, true)
			_disc(Vector2.ZERO, 5.2, shade)
		"seed_bomb":
			for angle in [0.5, 2.6, 4.4]:
				_leaf(angle, 10.0, shade, body)
			_poly(PackedVector2Array([Vector2(-7, -3), Vector2(-4, -8), Vector2(3, -8),
				Vector2(7, -2), Vector2(5, 6), Vector2(0, 9), Vector2(-6, 5)]), detail)
			draw_arc(Vector2.ZERO, 5.3, 0.1, PI * 0.9, 10, accent, 1.0, true)
		"plasma_charge":
			for index in range(3):
				_disc(Vector2.from_angle(float(index) * TAU / 3.0) * 6.8, 3.0, detail)
			_disc(Vector2.ZERO, 7.0, body)
			draw_arc(Vector2.ZERO, 9.1, seconds * 0.4, seconds * 0.4 + PI * 1.4, 24, accent, 1.0, true)
		"pixel_bomb":
			_pixel_cross(shade, 8.0)
			draw_rect(Rect2(-5, -5, 10, 10), body)
			draw_rect(Rect2(-1, -10, 4, 3), accent)
			draw_rect(Rect2(3, -10, 3, 2), detail)
		"volcano":
			_poly(PackedVector2Array([Vector2(-10, 9), Vector2(-6, 0), Vector2(-4, -7),
				Vector2(3, -7), Vector2(6, 0), Vector2(10, 9)]), shade)
			_poly(PackedVector2Array([Vector2(-4, -6), Vector2(-1, -8), Vector2(4, -6),
				Vector2(1, -3)]), detail)
			draw_polyline(PackedVector2Array([Vector2(0, -4), Vector2(-2, 1), Vector2(2, 6)]), accent, 2.0, true)
		"naval_mine":
			for index in range(4):
				var arm := Vector2.from_angle(float(index) * PI * 0.5 + PI * 0.25)
				_wire(arm * 4.0, arm * 9.1, detail, 2.2)
			_disc(Vector2.ZERO, 7.0, body)
			draw_arc(Vector2.ZERO, 5.1, 3.5, 5.6, 10, accent, 1.1, true)
		"collector_bot":
			_box(Rect2(-7, -6, 14, 12), body)
			_box(Rect2(-9, -2, 4, 7), shade)
			_wire(Vector2(-2, -6), Vector2(-2, -9), accent, 1.0)
			_disc(Vector2(-2, -9), 1.2, detail)
			draw_rect(Rect2(0, -4, 5, 8), INK)
			draw_rect(Rect2(2, -2, 2, 4), accent)
		"monkey":
			draw_arc(Vector2(-5, 5), 4.0, 0.0, PI * 1.5, 12, INK, 3.8, true)
			draw_arc(Vector2(-5, 5), 4.0, 0.0, PI * 1.5, 12, body, 1.8, true)
			_disc(Vector2(0, -6), 3.5, shade)
			_disc(Vector2(0, 6), 3.5, shade)
			_disc(Vector2(2, 0), 6.8, body)
			_disc(Vector2(5, 0), 4.0, accent)
			_eyes(Vector2(4, 0), INK, 2.3)
		"collector_alien":
			for side in [-1, 1]:
				_wire(Vector2(-2, side * 3), Vector2(-6, side * 8), body, 1.4)
				_disc(Vector2(-6, side * 8), 1.4, detail)
			_poly(PackedVector2Array([Vector2(-6, -4), Vector2(2, -7), Vector2(9, -3),
				Vector2(9, 3), Vector2(2, 7), Vector2(-6, 4)]), body)
			_disc(Vector2(4, 0), 3.2, accent)
			_disc(Vector2(5, 0), 1.3, INK)
		"pixel_thief":
			_box(Rect2(-7, -6, 14, 12), body)
			draw_rect(Rect2(0, -5, 6, 10), shade)
			draw_rect(Rect2(3, -3, 3, 2), RIM)
			draw_rect(Rect2(3, 1, 3, 2), RIM)
			_box(Rect2(-8, -9, 13, 3), detail)
			draw_rect(Rect2(-7, 4, 4, 5), accent)
		"fire_imp":
			_poly(PackedVector2Array([Vector2(-7, -9), Vector2(-1, -6), Vector2(5, -10),
				Vector2(6, -4), Vector2(9, 0), Vector2(6, 6), Vector2(-3, 7), Vector2(-7, 2)]), body)
			_poly(PackedVector2Array([Vector2(-6, 4), Vector2(-10, 8), Vector2(-9, 1)]), detail)
			_eyes(Vector2(3, 0), accent, 2.5)
			draw_line(Vector2(6, 3), Vector2(3, 4), INK, 1.0, true)
		"collector_fish":
			_fish(body, shade, accent, true)
			for x in [-2, 1]:
				draw_line(Vector2(x - 2, -4), Vector2(x, 4), detail, 1.5, true)
		_:
			_draw_themed_core(body, shade, accent, detail)


func _draw_themed_core(body: Color, shade: Color, accent: Color, detail: Color) -> void:
	# A newly registered mechanic without custom art remains world-themed.
	match String(_appearance["motif"]):
		"leaf":
			_leaf(0.6, 10.0, body, shade)
			_leaf(3.7, 10.0, body, shade)
		"pixel":
			_pixel_cross(body, 8.0)
		"magma":
			_poly(_rock(), shade)
			draw_line(Vector2(-5, -5), Vector2(4, 5), detail, 2.0, true)
		"marine":
			_poly(_star(9.0, 5.0, 5), detail)
		"orbital":
			draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 24, accent, 1.2, true)
		_:
			_box(Rect2(-8, -7, 16, 14), shade)
	_disc(Vector2.ZERO, 5.0, body)
	_disc(Vector2(2, -1), 1.8, accent)


func _fish(body: Color, shade: Color, accent: Color, friendly: bool) -> void:
	_poly(PackedVector2Array([Vector2(-4, 0), Vector2(-10, -6), Vector2(-9, 0), Vector2(-10, 6)]), shade)
	_poly(PackedVector2Array([Vector2(-7, 0), Vector2(-2, -6), Vector2(5, -5),
		Vector2(10, 0), Vector2(5, 6), Vector2(-2, 6)]), body)
	_disc(Vector2(5, -1.5), 2.1 if friendly else 1.6, accent)
	draw_circle(Vector2(5.7, -1.5), 0.8, INK, true, -1.0, true)


func _legs(color: Color, step: float) -> void:
	for side in [-1, 1]:
		for x in [-5, 0, 4]:
			var foot := Vector2(float(x) - 2.0 + step * 0.5, float(side) * 9.0)
			_wire(Vector2(x, side * 4), foot, color, 1.3)


func _eyes(center: Vector2, color: Color, separation: float) -> void:
	for side in [-1, 1]:
		draw_circle(center + Vector2(0, float(side) * separation), 1.25, color, true, -1.0, true)


func _leaf(angle: float, radius: float, fill: Color, vein: Color) -> void:
	var along := Vector2.from_angle(angle)
	var side := Vector2(-along.y, along.x)
	_poly(PackedVector2Array([along * 1.0, along * 4.5 + side * 3.0,
		along * radius, along * 4.5 - side * 3.0]), fill)
	draw_line(along * 2.0, along * (radius - 1.5), vein, 1.0, true)


func _wire(start: Vector2, end: Vector2, color: Color, width: float) -> void:
	draw_line(start, end, INK, width + 1.7, true)
	draw_line(start, end, color, width, true)


func _disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center, radius + 1.2, INK, true, -1.0, true)
	draw_circle(center, radius + 0.45, RIM, true, -1.0, true)
	draw_circle(center, radius, fill, true, -1.0, true)


func _poly(points: PackedVector2Array, fill: Color, outlined: bool = true) -> void:
	draw_colored_polygon(points, fill)
	if outlined:
		var edge: PackedVector2Array = points.duplicate()
		edge.append(points[0])
		draw_polyline(edge, INK, 2.0, true)
		draw_polyline(edge, Color(RIM, 0.8), 0.65, true)


func _box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(1.0), INK)
	draw_rect(rect.grow(0.35), RIM)
	draw_rect(rect, fill)


func _regular(radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count):
		points.append(Vector2.from_angle(float(index) * TAU / float(count)) * radius)
	return points


func _star(radius: float, inner: float, count: int, angle: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count * 2):
		points.append(Vector2.from_angle(angle + float(index) * PI / float(count)) * (radius if index % 2 == 0 else inner))
	return points


func _rock() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-9, -5), Vector2(-5, -10), Vector2(4, -8),
		Vector2(10, -2), Vector2(8, 6), Vector2(0, 10), Vector2(-8, 6)])


func _pixel_cross(fill: Color, extent: float = 10.0) -> void:
	_poly(PackedVector2Array([Vector2(-4, -extent), Vector2(4, -extent), Vector2(4, -6),
		Vector2(6, -6), Vector2(6, -4), Vector2(extent, -4), Vector2(extent, 4),
		Vector2(6, 4), Vector2(6, 6), Vector2(4, 6), Vector2(4, extent),
		Vector2(-4, extent), Vector2(-4, 6), Vector2(-6, 6), Vector2(-6, 4),
		Vector2(-extent, 4), Vector2(-extent, -4), Vector2(-6, -4), Vector2(-6, -6), Vector2(-4, -6)]), fill)


func _draw_apple_badge() -> void:
	draw_circle(Vector2.ZERO, 4.5, INK, true, -1.0, true)
	draw_circle(Vector2(-1.1, 0.5), 2.4, Color("f88888"), true, -1.0, true)
	draw_circle(Vector2(1.1, 0.5), 2.4, Color("e75e72"), true, -1.0, true)
	draw_line(Vector2.ZERO, Vector2(0.5, -2.8), RIM, 1.1, true)
	draw_line(Vector2(0.6, -2.1), Vector2(2.9, -2.8), FRIENDLY, 1.3, true)


func _draw_countdown(seconds: float, urgent: bool) -> void:
	var number: int = clampi(ceili(maxf(0.0, seconds)), 0, 9)
	draw_circle(Vector2.ZERO, 5.6, INK, true, -1.0, true)
	var segments: String = DIGIT_SEGMENTS[number]
	var endpoints := {
		"a": [Vector2(-2, -4), Vector2(2, -4)],
		"b": [Vector2(2.2, -3.6), Vector2(2.2, -0.5)],
		"c": [Vector2(2.2, 0.5), Vector2(2.2, 3.6)],
		"d": [Vector2(-2, 4), Vector2(2, 4)],
		"e": [Vector2(-2.2, 0.5), Vector2(-2.2, 3.6)],
		"f": [Vector2(-2.2, -3.6), Vector2(-2.2, -0.5)],
		"g": [Vector2(-2, 0), Vector2(2, 0)],
	}
	for key in segments:
		var line: Array = endpoints[key]
		draw_line(line[0], line[1], DANGER if urgent else WARNING, 1.25, true)
