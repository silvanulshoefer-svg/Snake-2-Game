extends RefCounted
## Synchronous, deterministic design tests; native screenshot QA is separate.

const Backdrop = preload("res://scripts/presentation/board_background.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const EXPECTED_IDS := ["classic", "starlight", "dusk", "garden", "paper", "lagoon"]

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	_passed = 0
	_failures.clear()
	for case_name in [
		"test_six_stable_background_ids_are_available",
		"test_background_palettes_have_required_colors",
		"test_designs_have_distinct_geometry_without_using_color",
		"test_geometry_is_deterministic",
		"test_full_board_geometry_respects_rounded_bounds",
		"test_preview_geometry_respects_rounded_bounds",
		"test_command_schema_and_geometry_budget",
		"test_same_selection_reuses_cached_geometry",
		"test_new_selection_rebuilds_geometry_once",
		"test_snapshot_cannot_modify_live_cache",
		"test_unknown_id_falls_back_to_classic",
		"test_empty_or_invalid_rectangles_produce_no_geometry",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if _failures.size() == before:
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _inside_rounded_frame(point: Vector2, rect: Rect2, radius: float) -> bool:
	var p: Vector2 = point - rect.position
	if p.x < -0.02 or p.y < -0.02 or p.x > rect.size.x + 0.02 or p.y > rect.size.y + 0.02:
		return false
	var nearest: Vector2 = p.clamp(Vector2(radius, radius), rect.size - Vector2(radius, radius))
	return p.distance_to(nearest) <= radius + 0.05


func _check_bounds(rect: Rect2) -> void:
	var radius: float = roundf(minf(14.0, minf(rect.size.x, rect.size.y) * 0.10))
	for identifier in EXPECTED_IDS:
		var commands: Array[Dictionary] = Backdrop.design_geometry(rect, identifier)
		_expect(not commands.is_empty(), "Every supported design must produce geometry: " + identifier)
		for command in commands:
			for point in command["points"]:
				_expect(_inside_rounded_frame(point, rect, radius), "Decoration escapes rounded frame: " + identifier)
				if command["kind"] == "lines":
					var half_width: float = command["width"] * 0.5
					for edge in [Vector2(half_width, 0), Vector2(-half_width, 0),
						Vector2(0, half_width), Vector2(0, -half_width)]:
						_expect(_inside_rounded_frame(point + edge, rect, radius),
							"Stroke width escapes the rounded frame: " + identifier)


func test_six_stable_background_ids_are_available() -> void:
	_expect(Catalog.BACKGROUND_IDS == EXPECTED_IDS, "All six documented save-file IDs must remain available.")
	for identifier in EXPECTED_IDS:
		_expect(Catalog.valid_background(identifier), "Missing supported background: " + identifier)
	_expect(not Catalog.valid_background("unavailable"), "Unknown IDs must not be advertised as available.")


func test_background_palettes_have_required_colors() -> void:
	for identifier in EXPECTED_IDS:
		var palette: Dictionary = Catalog.background(identifier)
		for key in ["background", "surface", "border", "grid", "accent", "detail"]:
			_expect(palette.get(key) is Color, "Missing shared palette color %s/%s." % [identifier, key])
		_expect(not str(palette.get("label", "")).is_empty(), "Every design needs a visible label.")
	var paper: Color = Catalog.background("paper")["surface"]
	var classic: Color = Catalog.background("classic")["surface"]
	_expect(paper.get_luminance() > 0.5 and classic.get_luminance() < 0.10,
		"Paper must be a visibly light alternative to the classic dark board.")


func test_designs_have_distinct_geometry_without_using_color() -> void:
	var signatures: Dictionary = {}
	for identifier in EXPECTED_IDS:
		var parts: Array[String] = []
		for command in Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier):
			parts.append(str(command["kind"]) + str(command["points"]))
		var signature: String = "|".join(parts)
		_expect(not signatures.has(signature), "Backgrounds must differ in structure, not only palette: " + identifier)
		signatures[signature] = identifier
	_expect(signatures.size() == 6, "The six choices must provide six distinct compositions.")


func test_geometry_is_deterministic() -> void:
	for identifier in EXPECTED_IDS:
		var before: Array[Dictionary] = Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier)
		var after: Array[Dictionary] = Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier)
		_expect(before == after, "Repeated drawing must not introduce random or moving decorations: " + identifier)


func test_full_board_geometry_respects_rounded_bounds() -> void:
	_check_bounds(Backdrop.BOARD_RECT)


func test_preview_geometry_respects_rounded_bounds() -> void:
	for rect in [Rect2(0, 0, 104, 70), Rect2(3, 7, 185, 94), Rect2(9, 12, 64, 32)]:
		_check_bounds(rect)


func test_command_schema_and_geometry_budget() -> void:
	for identifier in EXPECTED_IDS:
		var commands: Array[Dictionary] = Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier)
		var point_count: int = 0
		_expect(commands.size() <= 20, "Static decorations should need few draw batches: " + identifier)
		for command in commands:
			_expect(command["kind"] in ["lines", "polygon"], "Unsupported draw-command kind.")
			_expect(command["color"] is Color, "Every draw command needs a concrete color.")
			_expect(command["points"] is PackedVector2Array, "Geometry must be packed and reusable.")
			point_count += command["points"].size()
			if command["kind"] == "lines":
				_expect(command["points"].size() % 2 == 0 and command["width"] > 0,
					"Multiline batches require complete segment pairs and positive width.")
			else:
				_expect(command["points"].size() >= 3, "Filled decorations require a valid polygon.")
		_expect(point_count <= 2000, "A static design should not allocate excessive geometry: " + identifier)


func test_same_selection_reuses_cached_geometry() -> void:
	var backdrop = Backdrop.new()
	var revision: int = backdrop.geometry_revision
	var frame_id: int = backdrop._frame.get_instance_id()
	for _index in range(10):
		backdrop.set_design("classic")
	_expect(backdrop.geometry_revision == revision and backdrop._frame.get_instance_id() == frame_id,
		"Repeated appearance updates must preserve the cached commands and frame.")
	_expect(not backdrop.is_processing(), "Static backgrounds must not run a per-frame animation callback.")
	backdrop.free()


func test_new_selection_rebuilds_geometry_once() -> void:
	var backdrop = Backdrop.new()
	for identifier in EXPECTED_IDS:
		var revision: int = backdrop.geometry_revision
		var old_id: String = backdrop.design_id
		backdrop.set_design(identifier)
		_expect(backdrop.design_id == identifier, "The requested supported design must become active.")
		_expect(backdrop.geometry_revision == revision + (0 if old_id == identifier else 1),
			"Only a changed selection should rebuild cached geometry.")
		_expect(backdrop.geometry_snapshot() == Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier),
			"Cached board geometry must match the shared preview renderer.")
	backdrop.free()


func test_snapshot_cannot_modify_live_cache() -> void:
	var backdrop = Backdrop.new()
	var original: Array[Dictionary] = backdrop.geometry_snapshot()
	var snapshot: Array[Dictionary] = backdrop.geometry_snapshot()
	snapshot[0]["points"] = PackedVector2Array([Vector2(-100, -100)])
	snapshot[0]["color"] = Color.RED
	snapshot.clear()
	_expect(backdrop.geometry_snapshot() == original, "Snapshot consumers must not alter the live cached backdrop.")
	backdrop.free()


func test_unknown_id_falls_back_to_classic() -> void:
	var backdrop = Backdrop.new()
	backdrop.set_design("garden")
	backdrop.set_design("missing")
	_expect(backdrop.design_id == "classic", "An unknown persisted ID must fall back safely.")
	_expect(Backdrop.design_geometry(Backdrop.BOARD_RECT, "missing") ==
		Backdrop.design_geometry(Backdrop.BOARD_RECT, "classic"), "Preview fallback must match the board fallback.")
	backdrop.free()


func test_empty_or_invalid_rectangles_produce_no_geometry() -> void:
	for rect in [Rect2(), Rect2(0, 0, -10, 40), Rect2(0, 0, 100, 0), Rect2(0, 0, 1, 1)]:
		_expect(Backdrop.design_geometry(rect, "dusk").is_empty(),
			"A hidden or collapsed preview must not generate invalid polygons.")
