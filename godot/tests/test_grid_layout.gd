extends RefCounted
## Logical geometry and integer physical-cell regressions. Native pixels are separate.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const SIZES := [Vector2i(640,576), Vector2i(880,792), Vector2i(960,864), Vector2i(1280,720), Vector2i(768,1024)]
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	_failures.clear()
	var passed: int = 0
	for name in ["test_layout_matches_unchanged_rules", "test_grid_lines_share_cell_origin_and_step",
			"test_cell_pixel_sizes_are_integer_and_uniform", "test_physical_grid_is_on_pixel_centres",
			"test_all_cell_centres_match_physical_cells", "test_environment_canvas_covers_window",
			"test_invalid_size_and_empty_grid_are_safe", "test_preview_cells_are_square"]:
		_case = name
		var before: int = _failures.size()
		call(name)
		if before == _failures.size():
			passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(_case + ": " + message)


func test_layout_matches_unchanged_rules() -> void:
	var rules = Rules.new()
	_expect(rules.board.columns == Layout.COLUMNS and rules.board.rows == Layout.ROWS,
		"The renderer must use exactly the existing logical board dimensions.")
	_expect(Layout.BOARD_RECT == Rect2(32,106,672,560) and Layout.CELL_SIZE == 28.0,
		"Fixing physical pixels must preserve local coordinates and all 480 cells.")
	_expect(Layout.cell_center(Vector2i.ZERO) == Vector2(46,120)
		and Layout.cell_center(Vector2i(23,19)) == Vector2(690,652), "First and last cells must retain their centres.")


func test_grid_lines_share_cell_origin_and_step() -> void:
	var lines: PackedVector2Array = Layout.grid_segments()
	_expect(lines.size() == 84, "There must be exactly 23 vertical and 19 horizontal interior lines.")
	for column in range(1,24):
		var start: Vector2 = lines[(column-1)*2]
		var end: Vector2 = lines[(column-1)*2+1]
		_expect(start == Vector2(32+column*28,106) and end == Vector2(32+column*28,666),
			"Vertical grid lines must share the exact origin and 28-pixel step used by the snake.")
	for row in range(1,20):
		var start: Vector2 = lines[46+(row-1)*2]
		var end: Vector2 = lines[47+(row-1)*2]
		_expect(start == Vector2(32,106+row*28) and end == Vector2(704,106+row*28),
			"Horizontal grid lines must use the same cell size.")


func test_cell_pixel_sizes_are_integer_and_uniform() -> void:
	var expected := [18,25,28,23,22]
	for index in range(SIZES.size()):
		var transform: Transform2D = Layout.fit_transform(SIZES[index])
		_expect(Layout.physical_cell_size(SIZES[index]) == expected[index], "Each window should select its largest fitting integer cell size.")
		_expect(transform.x.y == 0.0 and transform.y.x == 0.0 and transform.x.x == transform.y.y,
			"There must be one scale, with no shear or separate axis rounding.")


func test_physical_grid_is_on_pixel_centres() -> void:
	for size in SIZES:
		var transform: Transform2D = Layout.fit_transform(size)
		var points: PackedVector2Array = Layout.grid_segments(Layout.GLOBAL_BOARD_RECT)
		for point in points:
			var physical: Vector2 = transform * point - Vector2(0.5,0.5)
			_expect(physical.distance_to(physical.round()) < 0.0002, "Every physical grid boundary must land on a pixel centre.")


func test_all_cell_centres_match_physical_cells() -> void:
	for size in SIZES:
		var transform: Transform2D = Layout.fit_transform(size)
		var origin: Vector2 = transform * Layout.GLOBAL_BOARD_RECT.position
		var step: int = Layout.physical_cell_size(size)
		for row in range(20):
			for column in range(24):
				var cell := Vector2i(column,row)
				var rendered: Vector2 = transform * (Layout.CONTENT_ORIGIN + Layout.cell_center(cell))
				var expected: Vector2 = origin + (Vector2(cell)+Vector2(0.5,0.5))*float(step)
				_expect(rendered.distance_to(expected) < 0.0002, "Snake and food centres must align with every transformed cell.")


func test_environment_canvas_covers_window() -> void:
	for size in SIZES:
		var transform: Transform2D = Layout.fit_transform(size)
		var canvas: Rect2 = Layout.canvas_rect(size,transform)
		_expect((transform*canvas.position).length() < 0.0002
			and (transform*canvas.end-Vector2(size)).length() < 0.0002, "The surrounding image must fill the physical window.")
		_expect(canvas.encloses(Layout.GLOBAL_BOARD_RECT), "The full playable board must remain visible at every supported size.")


func test_invalid_size_and_empty_grid_are_safe() -> void:
	_expect(Layout.fit_transform(Vector2i.ZERO) == Transform2D.IDENTITY, "A transient zero viewport must remain safe.")
	_expect(Layout.grid_segments(Rect2()).is_empty(), "A collapsed preview must have no lines.")


func test_preview_cells_are_square() -> void:
	var rect := Rect2(7,11,100,50)
	var points: PackedVector2Array = Layout.grid_segments(rect)
	var horizontal_step: float = points[2].x-points[0].x
	var vertical_step: float = points[48].y-points[46].y
	_expect(is_equal_approx(horizontal_step,vertical_step), "Even a preview's grid must use one cell size.")
