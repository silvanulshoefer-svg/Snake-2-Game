extends RefCounted
## Geometry contracts across actual desktop aspect ratios, without OS changes.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const EnvironmentArt = preload("res://scripts/presentation/world_environment.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SIZES := [Vector2i(640, 576), Vector2i(880, 792), Vector2i(960, 864),
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1440, 900),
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
		_expect(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(bounds), "All 392 cells must fit " + str(dimensions))
		_expect(is_equal_approx(bounds.size.x / bounds.size.y, float(Layout.COLUMNS) / Layout.ROWS), "Source raster aspect ratio must survive.")
		if is_equal_approx(float(dimensions.x) / float(dimensions.y), 16.0 / 9.0):
			var fit: Transform2D = Layout.fit_transform(dimensions)
			var canvas: Rect2 = Layout.canvas_rect(dimensions, fit)
			var art_safe: Rect2 = Layout.world_art_safe_rect(canvas)
			var board: Rect2 = Rect2(geometry["board"].position + Layout.CONTENT_ORIGIN,
				geometry["board"].size)
			_expect(art_safe.is_equal_approx(board), "The full logical 28×14 board must coincide with the PNG raster at " + str(dimensions))

func test_integer_cells_are_maximal() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var transform: Transform2D = geometry["board_transform"]
		var cell: int = geometry["cell_pixels"]
		_expect(cell == Layout.physical_cell_size(dimensions), "Every cell must use the exact uniform canvas scale of the source raster.")
		_expect(transform.x.y == 0 and transform.y.x == 0 and transform.x.x == transform.y.y,
			"No shear or separate axis scales may distort cells.")

func test_all_cell_centres_align() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var transform: Transform2D = geometry["board_transform"]
		var rect: Rect2 = geometry["physical_board"]
		_expect((rect.position - transform * Layout.BOARD_RECT.position).length() < 0.001
			and (rect.end - transform * Layout.BOARD_RECT.end).length() < 0.001,
			"The displayed image grid bounds must equal the transformed logical board bounds.")
		for cell in [Vector2i.ZERO, Vector2i(Layout.COLUMNS - 1, 0),
			Vector2i(0, Layout.ROWS - 1), Vector2i(Layout.COLUMNS - 1, Layout.ROWS - 1)]:
			var expected: Vector2 = rect.position + (Vector2(cell) + Vector2(0.5, 0.5)) * Layout.CELL_SIZE * transform.x.x
			_expect((transform * Layout.cell_center(cell)).distance_to(expected) < 0.001,
				"Corner cell centers use the same uniform transform as the PNG raster.")

func test_hud_space_and_dynamic_world_geometry() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var canvas: Rect2 = geometry["canvas"]
		var board: Rect2 = geometry["board"]
		var source_board := Rect2(board.position + Layout.CONTENT_ORIGIN, board.size)
		_expect(canvas.encloses(board), "The complete board remains inside the letterboxed content area.")
		if is_equal_approx(float(dimensions.x) / float(dimensions.y), 16.0 / 9.0):
			_expect(Layout.world_art_safe_rect(Layout.canvas_rect(dimensions,
				Layout.fit_transform(dimensions))).is_equal_approx(source_board),
				"The board coincides exactly with the PNG raster at 16:9.")
			_expect(board.position.y - canvas.position.y >= 47.0 and canvas.end.y - board.end.y >= 119.0,
				"HUD and footer remain in the clear image bands outside the board.")
		for identifier in Catalog.BACKGROUND_IDS:
			var texture: Texture2D = EnvironmentArt.texture_for(identifier)
			_expect(texture != null, "Each supplied world image must be available: " + identifier)
			if texture == null:
				continue
			var texture_size: Vector2 = texture.get_size()
			var fitted: Rect2 = EnvironmentArt.texture_destination(canvas, texture_size)
			_expect(canvas.grow(0.02).encloses(fitted) and is_equal_approx(fitted.size.x / fitted.size.y,
				texture_size.x / texture_size.y), "World images must be fully visible and proportional: " + identifier)
			var regions: Array[Dictionary] = EnvironmentArt.texture_regions(canvas, board, texture_size)
			_expect(regions.size() == 1, "Each supplied world image is drawn as one complete background.")
			if not regions.is_empty():
				var destination: Rect2 = regions[0]["destination"]
				var source: Rect2 = regions[0]["source"]
				_expect(destination == fitted and source == Rect2(Vector2.ZERO, texture_size),
					"Original PNG is fully sampled with a centered uniform contain fit.")
			for effect in EnvironmentArt.effect_geometry(canvas, source_board, identifier, 3.7):
				for point in effect["points"]:
					_expect(not source_board.grow(-0.001).has_point(point), "Exterior particles must never enter playable cells.")

func test_frame_stays_outside_cells() -> void:
	for dimensions in SIZES:
		var geometry: Dictionary = Layout.responsive_geometry(dimensions)
		var board: Rect2 = geometry["board"]
		if is_equal_approx(float(dimensions.x) / float(dimensions.y), 16.0 / 9.0):
			_expect(Layout.world_art_safe_rect(Layout.canvas_rect(dimensions,
				Layout.fit_transform(dimensions))).is_equal_approx(Rect2(board.position + Layout.CONTENT_ORIGIN, board.size)),
				"No decorative frame can replace or offset the source-image edge cells.")

func test_resize_preserves_local_geometry() -> void:
	var expected: Rect2 = Layout.BOARD_RECT
	for width in range(640, 2561, 73):
		for height in [576, 720, 900, 1080]:
			Layout.responsive_geometry(Vector2i(width, height))
			_expect(Layout.BOARD_RECT == expected and Layout.COLUMNS == 40 and Layout.ROWS == 20,
				"Layout calculations must not mutate any game coordinates.")

func test_menu_uses_window_with_uniform_readable_scale() -> void:
	for dimensions in SIZES:
		var transform: Transform2D = Layout.menu_transform(dimensions)
		var rect: Rect2 = transform * Rect2(Layout.CONTENT_ORIGIN, Vector2(736, 720))
		_expect(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(rect), "All menu content must fit the actual window.")
		_expect(is_equal_approx(transform.x.length(), transform.y.length()), "Menu fonts and previews must not stretch.")
		_expect(rect.position.x >= 15.9 and rect.position.y >= 15.9, "Menus retain a small exterior gutter.")
		_expect(transform.x.x >= Layout.fit_transform(dimensions).x.x, "Menus use at least the former readable scale.")
