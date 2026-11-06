extends RefCounted
## Logical geometry and integer physical-cell regressions. Native pixels are separate.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const SIZES := [Vector2i(640,576), Vector2i(880,792), Vector2i(960,864), Vector2i(1280,720),
	Vector2i(1600,900), Vector2i(1920,1080), Vector2i(2560,1080), Vector2i(3440,1440), Vector2i(768,1024)]
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	_failures.clear()
	var passed: int = 0
	for name in ["test_layout_matches_unchanged_rules", "test_grid_lines_share_cell_origin_and_step",
			"test_cell_pixel_sizes_are_integer_and_uniform", "test_physical_cells_remain_square_and_source_aligned",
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
		"The renderer and logical rules must share the 40x20 grid.")
	_expect(Layout.BOARD_RECT == Rect2(120,120,1680,840) and Layout.CELL_SIZE == 42.0,
		"The playable rectangle must exactly match all 40x20 source-image cells.")
	_expect(Layout.world_art_safe_rect(Rect2(0,0,1920,1080)) == Layout.BOARD_RECT,
		"The image safe-zone bounds must equal the logical board rectangle.")
	_expect(Layout.cell_center(Vector2i.ZERO) == Vector2(141,141)
		and Layout.cell_center(Vector2i(39,19)) == Vector2(1779,939), "First and last cell centres must align to the image bounds.")


func test_grid_lines_share_cell_origin_and_step() -> void:
	var lines: PackedVector2Array = Layout.grid_segments()
	_expect(lines.size() == 116, "There must be exactly 39 vertical and 19 horizontal interior lines.")
	for column in range(1,40):
		var start: Vector2 = lines[(column-1)*2]
		var end: Vector2 = lines[(column-1)*2+1]
		_expect(start == Vector2(120+column*42,120) and end == Vector2(120+column*42,960),
			"Vertical grid lines must match the new 42-pixel spacing.")
	for row in range(1,20):
		var start: Vector2 = lines[78+(row-1)*2]
		var end: Vector2 = lines[79+(row-1)*2]
		_expect(start == Vector2(120,120+row*42) and end == Vector2(1800,120+row*42),
			"Horizontal grid lines must use the same cell size.")


func test_cell_pixel_sizes_are_integer_and_uniform() -> void:
	var expected := [14,19,21,28,35,42,42,56,16]
	for index in range(SIZES.size()):
		var transform: Transform2D = Layout.fit_transform(SIZES[index])
		_expect(Layout.physical_cell_size(SIZES[index]) == expected[index], "Each window should select its largest fitting integer cell size.")
		_expect(transform.x.y == 0.0 and transform.y.x == 0.0 and transform.x.x == transform.y.y,
			"There must be one scale, with no shear or separate axis rounding.")


func test_physical_cells_remain_square_and_source_aligned() -> void:
	for size in SIZES:
		var transform: Transform2D = Layout.fit_transform(size)
		var physical_cell := Vector2(Layout.CELL_SIZE * transform.x.x, Layout.CELL_SIZE * transform.y.y)
		var physical_board: Rect2 = Layout.responsive_geometry(size)["physical_board"]
		_expect(is_equal_approx(physical_cell.x, physical_cell.y), "Image-backed cells must stay square at every aspect ratio.")
		_expect((physical_board.position - (transform * Layout.BOARD_RECT.position)).length() < 0.0002
			and (physical_board.end - (transform * Layout.BOARD_RECT.end)).length() < 0.0002,
			"The logical board edges must remain on the exact source-image grid bounds.")


func test_all_cell_centres_match_physical_cells() -> void:
	for size in SIZES:
		var transform: Transform2D = Layout.fit_transform(size)
		var origin: Vector2 = transform * Layout.GLOBAL_BOARD_RECT.position
		for row in range(Layout.ROWS):
			for column in range(Layout.COLUMNS):
				var cell := Vector2i(column,row)
				var rendered: Vector2 = transform * Layout.cell_center(cell)
				var expected: Vector2 = origin + (Vector2(cell) + Vector2(0.5, 0.5)) * Layout.CELL_SIZE * transform.x.x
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
	var vertical_step: float = points[80].y-points[78].y
	_expect(is_equal_approx(horizontal_step,vertical_step), "Even a preview's grid must use one cell size.")
