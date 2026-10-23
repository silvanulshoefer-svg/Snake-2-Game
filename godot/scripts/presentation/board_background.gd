class_name SnakeBoardBackground
extends Node2D
## Static, bounded backdrop geometry. Board and menu previews use the same design.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const BOARD_RECT := Rect2(32, 106, 672, 560)
const CELL_SIZE := 28.0

var design_id: String = "classic"
var palette: Dictionary = {}
var geometry_revision: int = 0
var _frame: StyleBoxFlat
var _commands: Array[Dictionary] = []


func _init() -> void:
	set_design("classic")
	set_process(false)


func set_design(identifier: String) -> void:
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	if selected == design_id and not _commands.is_empty():
		return
	design_id = selected
	palette = Catalog.background(design_id)
	_frame = _make_frame(BOARD_RECT, palette)
	_commands = design_geometry(BOARD_RECT, design_id)
	geometry_revision += 1
	queue_redraw()


func geometry_snapshot() -> Array[Dictionary]:
	return _commands.duplicate(true)


func _draw() -> void:
	draw_style_box(_frame, BOARD_RECT)
	_draw_commands(self, _commands)


static func draw_design(canvas: CanvasItem, rect: Rect2, identifier: String) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var colors: Dictionary = Catalog.background(identifier)
	canvas.draw_style_box(_make_frame(rect, colors), rect)
	_draw_commands(canvas, design_geometry(rect, identifier))


static func design_geometry(rect: Rect2, identifier: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return result
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	var colors: Dictionary = Catalog.background(selected)
	var scale: float = minf(rect.size.x / 672.0, rect.size.y / 560.0)
	var inset: float = minf(6.0, minf(rect.size.x, rect.size.y) * 0.10)
	var safe: Rect2 = rect.grow(-inset)
	var mask: PackedVector2Array = rounded_outline(rect.grow(-0.8), _corner_radius(rect) - 0.8)
	var grid := PackedVector2Array()
	# Paper uses fine dots and rules, the other designs retain a quiet game grid.
	if selected != "paper":
		for column in range(1, 24):
			var x: float = rect.position.x + rect.size.x * float(column) / 24.0
			grid.append(Vector2(x, safe.position.y))
			grid.append(Vector2(x, safe.end.y))
		for row in range(1, 20):
			var y: float = rect.position.y + rect.size.y * float(row) / 20.0
			grid.append(Vector2(safe.position.x, y))
			grid.append(Vector2(safe.end.x, y))
	match selected:
		"starlight": _night(result, rect, safe, mask, colors, scale)
		"dusk": _hills(result, rect, mask, colors)
		"garden": _garden(result, rect, safe, mask, colors, scale)
		"paper": _paper(result, rect, safe, colors, scale)
		"lagoon": _lagoon(result, rect, safe, colors, scale)
	if selected != "paper":
		# Keep the actual grid readable on top of scenery, including the hills.
		_lines(result, grid, colors["grid"], maxf(0.55, scale))
	return result


static func rounded_outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	var r: float = clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [rect.position + Vector2(r, r),
		Vector2(rect.end.x - r, rect.position.y + r), rect.end - Vector2(r, r),
		Vector2(rect.position.x + r, rect.end.y - r)]
	for corner in range(4):
		for step in range(9):
			var angle: float = PI + float(corner) * PI * 0.5 + float(step) * PI / 16.0
			outline.append(centers[corner] + Vector2.from_angle(angle) * r)
	return outline


static func _corner_radius(rect: Rect2) -> float:
	return minf(14.0, minf(rect.size.x, rect.size.y) * 0.10)


static func _make_frame(rect: Rect2, colors: Dictionary) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = colors["surface"]
	frame.border_color = colors["border"]
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(roundi(_corner_radius(rect)))
	return frame


static func _draw_commands(canvas: CanvasItem, commands: Array[Dictionary]) -> void:
	for command in commands:
		if command["kind"] == "polygon":
			canvas.draw_colored_polygon(command["points"], command["color"])
		else:
			canvas.draw_multiline(command["points"], command["color"], command["width"], true)


static func _lines(commands: Array[Dictionary], points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() >= 2:
		commands.append({"kind": "lines", "points": points, "color": color, "width": width})


static func _polygon(commands: Array[Dictionary], points: PackedVector2Array, color: Color,
		mask: PackedVector2Array) -> void:
	for clipped in Geometry2D.intersect_polygons(points, mask):
		if clipped.size() >= 3:
			commands.append({"kind": "polygon", "points": clipped, "color": color})


static func _disk(center: Vector2, radius: float, count: int = 32) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count):
		points.append(center + Vector2.from_angle(float(index) * TAU / float(count)) * radius)
	return points


static func _night(commands: Array[Dictionary], rect: Rect2, safe: Rect2,
		mask: PackedVector2Array, colors: Dictionary, scale: float) -> void:
	var stars := PackedVector2Array()
	for index in range(42):
		var normalized := Vector2(float((index * 137 + 37) % 997) / 997.0,
			float((index * 211 + 71) % 991) / 991.0)
		var point: Vector2 = safe.position + safe.size * normalized
		stars.append(point - Vector2(0.0, maxf(0.2, scale * 0.4)))
		stars.append(point + Vector2(0.0, maxf(0.2, scale * 0.4)))
	_lines(commands, stars, Color(colors["accent"], 0.34), maxf(0.8, scale * 1.5))
	var constellation := PackedVector2Array()
	var landmarks: Array[Vector2] = [Vector2(0.12, 0.22), Vector2(0.22, 0.17), Vector2(0.31, 0.27),
		Vector2(0.25, 0.39), Vector2(0.38, 0.45), Vector2(0.43, 0.32)]
	for index in range(landmarks.size() - 1):
		constellation.append(rect.position + rect.size * landmarks[index])
		constellation.append(rect.position + rect.size * landmarks[index + 1])
	_lines(commands, constellation, Color(colors["detail"], 0.55), maxf(0.6, scale))
	var center: Vector2 = rect.position + rect.size * Vector2(0.80, 0.19)
	var radius: float = minf(rect.size.x, rect.size.y) * 0.065
	_polygon(commands, _disk(center, radius), Color(colors["accent"], 0.25), mask)
	# An offset dark disc cuts a calm crescent out of the moon.
	_polygon(commands, _disk(center + Vector2(radius * 0.45, -radius * 0.26), radius * 0.92),
		colors["surface"], mask)


static func _hills(commands: Array[Dictionary], rect: Rect2, mask: PackedVector2Array,
		colors: Dictionary) -> void:
	var center: Vector2 = rect.position + rect.size * Vector2(0.73, 0.29)
	_polygon(commands, _disk(center, minf(rect.size.x, rect.size.y) * 0.105),
		Color(colors["accent"], 0.22), mask)
	for layer in range(3):
		var hill := PackedVector2Array()
		for step in range(33):
			var x: float = float(step) / 32.0
			var y: float = 0.57 + layer * 0.13 + sin(x * PI * (1.6 + layer * 0.3) + layer * 1.8) * 0.045
			hill.append(rect.position + rect.size * Vector2(x, y))
		hill.append(rect.end)
		hill.append(Vector2(rect.position.x, rect.end.y))
		var color: Color = Color(colors["surface"]).lerp(colors["detail"], 0.16 + layer * 0.11)
		_polygon(commands, hill, color, mask)


static func _garden(commands: Array[Dictionary], rect: Rect2, safe: Rect2,
		mask: PackedVector2Array, colors: Dictionary, scale: float) -> void:
	var stems := PackedVector2Array()
	for side in range(2):
		var direction: float = 1.0 if side == 0 else -1.0
		var x: float = safe.position.x + safe.size.x * (0.08 if side == 0 else 0.92)
		stems.append(Vector2(x, safe.position.y + safe.size.y * 0.23))
		stems.append(Vector2(x + direction * safe.size.x * 0.055, safe.end.y - safe.size.y * 0.04))
		for index in range(7):
			var origin := Vector2(x + direction * safe.size.x * 0.008 * index,
				safe.position.y + safe.size.y * (0.29 + 0.085 * index))
			var axis := Vector2(direction * rect.size.x * (0.075 if index % 2 == 0 else -0.045),
				-rect.size.y * 0.060)
			var side_axis := Vector2(-axis.y, axis.x).normalized() * minf(rect.size.x, rect.size.y) * 0.016
			var leaf := PackedVector2Array()
			for step in range(9):
				var amount: float = float(step) / 8.0
				leaf.append(origin + axis * amount + side_axis * sin(amount * PI))
			for step in range(7, 0, -1):
				var amount: float = float(step) / 8.0
				leaf.append(origin + axis * amount - side_axis * sin(amount * PI))
			_polygon(commands, leaf, Color(colors["detail"], 0.45 + float(index % 2) * 0.12), mask)
	_lines(commands, stems, Color(colors["detail"], 0.55), maxf(0.6, scale * 1.2))


static func _paper(commands: Array[Dictionary], rect: Rect2, safe: Rect2,
		colors: Dictionary, scale: float) -> void:
	var dots := PackedVector2Array()
	for column in range(1, 24):
		for row in range(1, 20):
			var point: Vector2 = rect.position + rect.size * Vector2(float(column) / 24.0, float(row) / 20.0)
			dots.append(point)
			dots.append(point + Vector2(0.0, maxf(0.15, scale * 0.3)))
	_lines(commands, dots, Color(colors["grid"], 0.60), maxf(0.65, scale * 1.15))
	var rules := PackedVector2Array()
	for row in range(2, 20, 2):
		var y: float = rect.position.y + rect.size.y * float(row) / 20.0
		rules.append(Vector2(safe.position.x, y))
		rules.append(Vector2(safe.end.x, y))
	_lines(commands, rules, Color(colors["detail"], 0.16), maxf(0.5, scale * 0.7))
	var margin_x: float = rect.position.x + rect.size.x * 0.085
	_lines(commands, PackedVector2Array([Vector2(margin_x, safe.position.y), Vector2(margin_x, safe.end.y)]),
		Color(colors["accent"], 0.28), maxf(0.65, scale))


static func _lagoon(commands: Array[Dictionary], rect: Rect2, safe: Rect2,
		colors: Dictionary, scale: float) -> void:
	var contours := PackedVector2Array()
	for ring in range(6):
		var center: Vector2 = rect.position + rect.size * Vector2(0.18, 0.23)
		var previous: Vector2 = center + Vector2(rect.size.x * (0.08 + ring * 0.033), 0)
		for index in range(1, 65):
			var angle: float = float(index) * TAU / 64.0
			var wobble: float = 1.0 + sin(angle * 3.0 + ring * 0.6) * 0.08
			var point: Vector2 = center + Vector2(cos(angle) * rect.size.x,
				sin(angle) * rect.size.y) * (0.08 + ring * 0.033) * wobble
			if safe.has_point(previous) and safe.has_point(point):
				contours.append(previous)
				contours.append(point)
			previous = point
	for row in range(5):
		for step in range(32):
			var from_x: float = float(step) / 32.0
			var to_x: float = float(step + 1) / 32.0
			var from_y: float = 0.58 + row * 0.075 + sin(from_x * TAU * 1.2 + row * 0.4) * 0.024
			var to_y: float = 0.58 + row * 0.075 + sin(to_x * TAU * 1.2 + row * 0.4) * 0.024
			contours.append(safe.position + safe.size * Vector2(from_x, from_y))
			contours.append(safe.position + safe.size * Vector2(to_x, to_y))
	_lines(commands, contours, Color(colors["detail"], 0.58), maxf(0.6, scale))
