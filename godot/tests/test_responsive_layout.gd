extends RefCounted
## Geometry contracts across actual desktop aspect ratios, without OS changes.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const EnvironmentArt = preload("res://scripts/presentation/world_environment.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SIZES := [Vector2i(640, 576), Vector2i(880, 792), Vector2i(960, 864),
	Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1440, 900),
	Vector2i(2560, 1080), Vector2i(3440, 1440), Vector2i(768, 1024)]
var _failures: Array[String] = []
var _case: String = ""

func run() -> Dictionary:
	var passed: int = 0
	for name in ["test_entire_board_fits", "test_integer_cells_are_maximal", "test_all_cell_centres_align",
		"test_hud_space_and_dynamic_world_geometry", "test_frame_stays_outside_cells", "test_resize_preserves_local_geometry",
		"test_menu_uses_window_with_uniform_readable_scale"]:
		_case = name
		var before: int = _failures.size()
		call(name)
		if before == _failures.size():
			passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(_case + ": " + message)

func test_entire_board_fits() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var bounds: Rect2 = geometry["physical_board"]
		_expect(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(bounds), "All 480 cells must fit " + str(dimensions))
		_expect(is_equal_approx(bounds.size.x / bounds.size.y, 24.0 / 20.0), "Existing board aspect ratio must survive.")

func test_integer_cells_are_maximal() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var transform: Transform2D = geometry["board_transform"]
		var cell: int = geometry["cell_pixels"]
		_expect(cell >= Layout.physical_cell_size(dimensions), "Responsive board must use at least the old cell size.")
		_expect(transform.x.y == 0 and transform.y.x == 0 and transform.x.x == transform.y.y,
			"No shear or separate axis scales may distort cells.")
		var available: Rect2 = geometry["available"]
		var scale: float = Layout.fit_transform(dimensions).x.x
		_expect((cell + 1) * Layout.COLUMNS > available.size.x * scale or (cell + 1) * Layout.ROWS > available.size.y * scale,
			"An extra physical pixel per cell must no longer fit the available area.")

func test_all_cell_centres_align() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var transform: Transform2D = geometry["board_transform"]
		var rect: Rect2 = geometry["physical_board"]
		var cell: int = geometry["cell_pixels"]
		for row in range(20):
			for column in range(24):
				var center: Vector2 = transform * Layout.cell_center(Vector2i(column, row))
				var expected: Vector2 = rect.position + (Vector2(column, row) + Vector2(0.5, 0.5)) * float(cell)
				_expect(center.distance_to(expected) < 0.001, "Every snake/food/enemy cell must use the same transform.")
		for point in Layout.grid_segments():
			var physical: Vector2 = transform * point - Vector2(0.5, 0.5)
			_expect(physical.distance_to(physical.round()) < 0.001, "Grid boundaries must land on physical pixel centres.")

func test_hud_space_and_dynamic_world_geometry() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var canvas: Rect2 = geometry["canvas"]
		var board: Rect2 = geometry["board"]
		if geometry["wide"]:
			_expect(canvas.end.x - board.end.x >= 248.0, "Wide layouts reserve the sidebar.")
		else:
			_expect(board.position.y - canvas.position.y >= 115.0, "Compact layouts reserve the HUD above the board.")
		_expect(canvas.end.y - board.end.y >= 51.0, "Footer must remain separate from the board.")
		for identifier in Catalog.BACKGROUND_IDS:
			var regions: Array[Dictionary] = EnvironmentArt.texture_regions(canvas, board, Vector2(960, 864))
			var covered: float = board.get_area()
			for region in regions:
				var destination: Rect2 = region["destination"]
				covered += destination.get_area()
				_expect(not destination.intersects(board.grow(-0.001)), "World backgrounds are decorative outside the board.")
				var source: Rect2 = region["source"]
				_expect(is_equal_approx(source.size.x / destination.size.x, source.size.y / destination.size.y), "Texture crop uses a uniform scale.")
			_expect(absf(covered - canvas.get_area()) < 1.0, "World art must cover the entire dynamic exterior.")
			for effect in EnvironmentArt.effect_geometry(canvas, board, identifier, 3.7):
				for point in effect["points"]:
					_expect(not board.grow(-0.001).has_point(point), "Exterior particles must never enter playable cells.")

func test_frame_stays_outside_cells() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var canvas: Rect2 = geometry["canvas"]
		var board: Rect2 = geometry["board"]
		for identifier in Catalog.BACKGROUND_IDS:
			var commands: Array[Dictionary] = EnvironmentArt.frame_geometry(canvas, board, identifier)
			_expect(not commands.is_empty() and commands.size() <= 32, "Bounded bezel commands must exist.")
			for command in commands:
				for point in command["points"]:
					_expect(not board.has_point(point), "Recessed frame cannot obscure real edge cells.")

func test_resize_preserves_local_geometry() -> void:
	var expected: Rect2 = Layout.BOARD_RECT
	for width in range(640, 2561, 73):
		for height in [576, 720, 900, 1080]:
			Layout.responsive_geometry(Vector2i(width, height))
			_expect(Layout.BOARD_RECT == expected and Layout.COLUMNS == 24 and Layout.ROWS == 20,
				"Layout calculations must not mutate any game coordinates.")

func test_menu_uses_window_with_uniform_readable_scale() -> void:
	for dimensions in SIZES:
		var transform: Transform2D = Layout.menu_transform(dimensions)
		var rect: Rect2 = transform * Rect2(Layout.CONTENT_ORIGIN, Vector2(736, 720))
		_expect(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(rect), "All menu content must fit the actual window.")
		_expect(is_equal_approx(transform.x.length(), transform.y.length()), "Menu fonts and previews must not stretch.")
		_expect(rect.position.x >= 15.9 and rect.position.y >= 15.9, "Menus retain a small exterior gutter.")
		_expect(transform.x.x >= Layout.fit_transform(dimensions).x.x, "Menus use at least the former readable scale.")
