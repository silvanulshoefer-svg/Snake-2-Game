class_name SnakeBoardLayout
extends RefCounted
## One source for the visual grid and its cell-aligned physical presentation.

const Board = preload("res://scripts/core/snake_board.gd")
const COLUMNS := Board.DEFAULT_COLUMNS
const ROWS := Board.DEFAULT_ROWS
const CELL_SIZE := 42.0
const BOARD_ORIGIN := Vector2(120, 120)
const BOARD_RECT := Rect2(BOARD_ORIGIN, Vector2(COLUMNS, ROWS) * CELL_SIZE)
const CONTENT_ORIGIN := Vector2(112, 72)
const DESIGN_SIZE := Vector2(1920, 1080)
const WORLD_ART_SIZE := DESIGN_SIZE
const WORLD_ART_SAFE_ZONE := Rect2(Vector2(120.0 / 1920.0, 120.0 / 1080.0),
	Vector2(1680.0 / 1920.0, 840.0 / 1080.0))
const GLOBAL_BOARD_RECT := BOARD_RECT


static func cell_center(cell: Vector2i) -> Vector2:
	return BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


## Uniform linear scale for artwork whose occupied area follows a grid footprint.
## Using area also enlarges square art when only the long axis gains a cell.
static func footprint_scale(size: Vector2, reference: Vector2) -> float:
	return sqrt(size.x * size.y / (reference.x * reference.y))


static func grid_segments(rect: Rect2 = BOARD_RECT) -> PackedVector2Array:
	var points := PackedVector2Array()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return points
	var step: float = minf(rect.size.x / float(COLUMNS), rect.size.y / float(ROWS))
	var origin: Vector2 = rect.get_center() - Vector2(COLUMNS, ROWS) * step * 0.5
	var end: Vector2 = origin + Vector2(COLUMNS, ROWS) * step
	for column in range(1, COLUMNS):
		var x: float = origin.x + float(column) * step
		points.append(Vector2(x, origin.y))
		points.append(Vector2(x, end.y))
	for row in range(1, ROWS):
		var y: float = origin.y + float(row) * step
		points.append(Vector2(origin.x, y))
		points.append(Vector2(end.x, y))
	return points


static func fit_transform(physical_size: Vector2i) -> Transform2D:
	if physical_size.x <= 0 or physical_size.y <= 0:
		return Transform2D.IDENTITY
	var available: float = minf(float(physical_size.x) / DESIGN_SIZE.x, float(physical_size.y) / DESIGN_SIZE.y)
	var pixels_per_cell: int = maxi(1, floori(available * CELL_SIZE))
	var uniform_scale: float = float(pixels_per_cell) / CELL_SIZE
	var offset: Vector2 = (Vector2(physical_size) - DESIGN_SIZE * uniform_scale) * 0.5
	return Transform2D(Vector2(uniform_scale, 0), Vector2(0, uniform_scale), offset)


static func physical_cell_size(physical_size: Vector2i) -> int:
	return roundi(fit_transform(physical_size).x.x * CELL_SIZE)


static func menu_transform(physical_size: Vector2i) -> Transform2D:
	# Menus use the screen rather than retaining the old board's wide margins.
	# Keep a readable uniform scale and a small, predictable exterior gutter.
	if physical_size.x <= 0 or physical_size.y <= 0:
		return Transform2D.IDENTITY
	var content_size := Vector2(736, 720)
	var available: Vector2 = Vector2(physical_size) - Vector2(32, 32)
	var uniform_scale: float = maxf(0.1, minf(available.x / content_size.x, available.y / content_size.y))
	var offset: Vector2 = (Vector2(physical_size) - content_size * uniform_scale) * 0.5 - CONTENT_ORIGIN * uniform_scale
	return Transform2D(Vector2(uniform_scale, 0), Vector2(0, uniform_scale), offset)


static func canvas_rect(physical_size: Vector2i, transform: Transform2D) -> Rect2:
	var inverse: Transform2D = transform.affine_inverse()
	return Rect2(inverse * Vector2.ZERO, Vector2(physical_size) / transform.x.x)


static func world_art_safe_rect(canvas: Rect2) -> Rect2:
	if canvas.size.x <= 0.0 or canvas.size.y <= 0.0:
		return Rect2()
	var image_scale: float = minf(canvas.size.x / WORLD_ART_SIZE.x, canvas.size.y / WORLD_ART_SIZE.y)
	var image_size: Vector2 = WORLD_ART_SIZE * image_scale
	var image_rect := Rect2(canvas.get_center() - image_size * 0.5, image_size)
	return Rect2(image_rect.position + WORLD_ART_SAFE_ZONE.position * image_size,
		WORLD_ART_SAFE_ZONE.size * image_size)


static func responsive_geometry(physical_size: Vector2i, boss_hud: bool = false, abilities: bool = false, extended_hud: bool = false) -> Dictionary:
	# The image contains the playable grid, so the board may not shrink around HUD controls.
	var transform: Transform2D = fit_transform(physical_size)
	var canvas: Rect2 = canvas_rect(physical_size, transform)
	var ui_canvas: Rect2 = canvas
	ui_canvas.position -= CONTENT_ORIGIN
	var ui_board := Rect2(BOARD_ORIGIN - CONTENT_ORIGIN, BOARD_RECT.size)
	var physical_board := Rect2(transform * BOARD_RECT.position, BOARD_RECT.size * transform.x.x)
	var available := Rect2(ui_canvas.position, ui_canvas.size)
	return {"canvas": ui_canvas, "board": ui_board, "wide": ui_canvas.size.x >= 1100.0,
		"board_transform": transform, "physical_board": physical_board,
		"cell_pixels": physical_cell_size(physical_size), "available": available}
