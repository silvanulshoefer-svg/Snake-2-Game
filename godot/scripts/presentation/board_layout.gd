class_name SnakeBoardLayout
extends RefCounted
## One source for the visual grid and its cell-aligned physical presentation.

const COLUMNS := 24
const ROWS := 20
const CELL_SIZE := 28.0
const BOARD_ORIGIN := Vector2(32, 106)
const BOARD_RECT := Rect2(BOARD_ORIGIN, Vector2(COLUMNS, ROWS) * CELL_SIZE)
const CONTENT_ORIGIN := Vector2(112, 72)
const DESIGN_SIZE := Vector2(960, 864)
const GLOBAL_BOARD_RECT := Rect2(BOARD_ORIGIN + CONTENT_ORIGIN, BOARD_RECT.size)


static func cell_center(cell: Vector2i) -> Vector2:
	return BOARD_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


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
	# A one-pixel line is crisp at pixel centres. All grid steps are integers.
	var board_origin: Vector2 = GLOBAL_BOARD_RECT.position * uniform_scale + offset
	offset += board_origin.round() + Vector2(0.5, 0.5) - board_origin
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


static func responsive_geometry(physical_size: Vector2i, boss_hud: bool = false, abilities: bool = false, extended_hud: bool = false) -> Dictionary:
	# UI keeps its readable design scale. The board independently uses the
	# largest integer cell size in the space left by the HUD, never stretching.
	var ui_transform: Transform2D = fit_transform(physical_size)
	var ui_canvas: Rect2 = canvas_rect(physical_size, ui_transform)
	ui_canvas.position -= CONTENT_ORIGIN
	var wide: bool = ui_canvas.size.x >= 1100.0
	var top: float = 24.0 if wide else 116.0
	if boss_hud and not wide:
		top += 24.0
	var bottom: float = 52.0 if wide else 60.0
	if abilities and not wide: bottom = 160.0 if extended_hud else 124.0
	var sidebar: float = 248.0 if wide else 0.0
	var available := Rect2(ui_canvas.position + Vector2(24, top),
		Vector2(maxf(ui_canvas.size.x - 48.0 - sidebar, 24.0), maxf(ui_canvas.size.y - top - bottom, 20.0)))
	var ui_scale: float = ui_transform.x.x
	var cell_pixels: int = maxi(1, floori(minf(available.size.x * ui_scale / COLUMNS,
		available.size.y * ui_scale / ROWS)))
	var physical_board_size := Vector2(COLUMNS, ROWS) * float(cell_pixels)
	var physical_center: Vector2 = ui_transform * (CONTENT_ORIGIN + available.get_center())
	var physical_origin: Vector2 = (physical_center - physical_board_size * 0.5).floor() + Vector2(0.5, 0.5)
	var board_scale: float = float(cell_pixels) / CELL_SIZE
	var board_transform := Transform2D(Vector2(board_scale, 0), Vector2(0, board_scale),
		physical_origin - BOARD_ORIGIN * board_scale)
	var ui_board := Rect2(ui_transform.affine_inverse() * physical_origin - CONTENT_ORIGIN,
		physical_board_size / ui_scale)
	return {"canvas": ui_canvas, "board": ui_board, "wide": wide,
		"board_transform": board_transform, "physical_board": Rect2(physical_origin, physical_board_size),
		"cell_pixels": cell_pixels, "available": available}
