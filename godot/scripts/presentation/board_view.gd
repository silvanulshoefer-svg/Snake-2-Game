class_name SnakeBoardView
extends Node2D
## Pure presentation of rule snapshots; never changes the snake or its food.

const BOARD_RECT := Rect2(32, 106, 672, 560)
const CELL_SIZE := 28.0
const MINT := Color("67edb7")
const CORAL := Color("ff7785")
const MAX_PARTICLES := 80

var animate_effects: bool = true
var particles: Array[Dictionary] = []
var _previous: Array[Vector2i] = []
var _current: Array[Vector2i] = []
var _cells: Array[Vector2i] = []
var _direction := Vector2i.RIGHT
var _food := Vector2i(-1, -1)
var _alpha: float = 1.0
var _board_style: StyleBoxFlat
var _head_style: StyleBoxFlat
var _body_styles: Array[StyleBoxFlat] = []
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_random.randomize()
	_board_style = _rounded(Color("0c1926"), 14, Color("25384d"))
	_head_style = _rounded(MINT, 8)
	for index in range(16):
		var fraction: float = float(index) / 15.0
		_body_styles.append(_rounded(Color(0.23 - 0.067 * fraction,
			0.816 - 0.149 * fraction, 0.627 - 0.078 * fraction), 8))


func reset_visuals(rules) -> void:
	_previous.assign(rules.snake.cells)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_food = rules.food
	_alpha = 1.0
	particles.clear()
	queue_redraw()


func advance_step(previous: Array[Vector2i], rules) -> void:
	_previous.assign(previous)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_food = rules.food
	if _current.size() > previous.size():
		_emit_sparks(_center(_current[0]))
	queue_redraw()


func present(rules, alpha: float) -> void:
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_food = rules.food
	_alpha = clampf(alpha, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if not animate_effects or particles.is_empty():
		return
	for index in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[index]
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			particles.remove_at(index)
			continue
		particle["position"] = Vector2(particle["position"]) + Vector2(particle["velocity"]) * delta
		particle["velocity"] = Vector2(particle["velocity"]) + Vector2(0, 35.0) * delta
	queue_redraw()


func _draw() -> void:
	draw_style_box(_board_style, BOARD_RECT)
	for column in range(1, 24):
		var x: float = BOARD_RECT.position.x + float(column) * CELL_SIZE
		draw_line(Vector2(x, 107), Vector2(x, 665), Color("132331"), 1.0)
	for row in range(1, 20):
		var y: float = BOARD_RECT.position.y + float(row) * CELL_SIZE
		draw_line(Vector2(33, y), Vector2(703, y), Color("132331"), 1.0)
	if _food.x >= 0 and _food.y >= 0:
		_draw_apple(_center(_food))
	_draw_snake()
	for particle in particles:
		var fraction: float = float(particle["life"]) / float(particle["duration"])
		var color := Color(1.0, 0.47 + 0.31 * fraction, 0.54 + 0.21 * fraction, fraction)
		draw_circle(Vector2(particle["position"]), maxf(0.8, float(particle["radius"]) * fraction), color, true, -1.0, true)


func visual_positions(alpha: float = -1.0) -> PackedVector2Array:
	## Also useful for verifying interpolation without a visible renderer.
	var amount: float = _alpha if alpha < 0.0 else clampf(alpha, 0.0, 1.0)
	var positions := PackedVector2Array()
	var has_history: bool = _current == _cells and not _previous.is_empty()
	for index in range(_cells.size()):
		var target: Vector2 = _center(_cells[index])
		if has_history:
			# The new tail starts at the old tail on growth, never at the head.
			var old: Vector2 = _center(_previous[mini(index, _previous.size() - 1)])
			positions.append(old.lerp(target, amount))
		else:
			positions.append(target)
	return positions


func _draw_snake() -> void:
	var positions: PackedVector2Array = visual_positions()
	if positions.is_empty():
		return
	_glow(positions[0], MINT, 29.0)
	for index in range(positions.size() - 1):
		draw_line(positions[index], positions[index + 1], Color("26a689"), 18.0, true)
	for index in range(positions.size() - 1, -1, -1):
		var fraction: float = float(index) / float(maxi(1, positions.size() - 1))
		var style: StyleBoxFlat = _head_style if index == 0 else _body_styles[roundi(fraction * 15.0)]
		var rect := Rect2(positions[index] - Vector2(11.5, 11.5), Vector2(23, 23))
		draw_style_box(style, rect)
		if index > 0:
			draw_line(rect.position + Vector2(7, 4), rect.position + Vector2(16, 4), Color("53d7ae"), 1.0, true)
	var direction := Vector2(_direction)
	var side := Vector2(-direction.y, direction.x)
	for sign_value in [-1.0, 1.0]:
		var eye: Vector2 = positions[0] + direction * 5.9 + side * 5.3 * float(sign_value)
		draw_circle(eye, 4.0, Color("edfff6"), true, -1.0, true)
		draw_circle(eye + direction, 2.0, Color("082c25"), true, -1.0, true)


func _draw_apple(center: Vector2) -> void:
	_glow(center, CORAL, 26.0)
	draw_circle(center + Vector2(0, 3), 8.5, Color("9d334f"), true, -1.0, true)
	draw_circle(center + Vector2(-3, 1), 7.5, CORAL, true, -1.0, true)
	draw_circle(center + Vector2(3, 1), 7.5, Color("f8687d"), true, -1.0, true)
	draw_line(center + Vector2(-5, -3), center + Vector2(-5, 0), Color("ffcdc9"), 2.0, true)
	draw_line(center + Vector2(0, -6), center + Vector2(1, -12), Color("c49369"), 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(2, -11), center + Vector2(6, -13),
		center + Vector2(11, -11), center + Vector2(7, -8),
	]), MINT)


func _emit_sparks(center: Vector2) -> void:
	for index in range(12):
		var angle: float = float(index) * TAU / 12.0 + _random.randf_range(-0.15, 0.15)
		var duration: float = _random.randf_range(0.35, 0.62)
		particles.append({
			"position": center,
			"velocity": Vector2.from_angle(angle) * _random.randf_range(32.0, 100.0),
			"life": duration, "duration": duration, "radius": _random.randf_range(2.0, 4.0),
		})
	if particles.size() > MAX_PARTICLES:
		particles = particles.slice(particles.size() - MAX_PARTICLES)


func _glow(center: Vector2, color: Color, radius: float) -> void:
	for index in range(3):
		var tint := Color(color, 0.025 + float(index) * 0.012)
		draw_circle(center, radius * (1.0 - float(index) * 0.25), tint, true, -1.0, true)


func _center(cell: Vector2i) -> Vector2:
	return BOARD_RECT.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


func _rounded(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	return style
