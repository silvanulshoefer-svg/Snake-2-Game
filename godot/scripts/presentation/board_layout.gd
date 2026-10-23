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


static func canvas_rect(physical_size: Vector2i, transform: Transform2D) -> Rect2:
	var inverse: Transform2D = transform.affine_inverse()
	return Rect2(inverse * Vector2.ZERO, Vector2(physical_size) / transform.x.x)
