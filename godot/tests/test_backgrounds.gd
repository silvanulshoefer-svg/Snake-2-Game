extends RefCounted
## Shared-grid, themed-floor and exterior-effect tests; native pixels are separate.

const Backdrop = preload("res://scripts/presentation/board_background.gd")
const EnvironmentArt = preload("res://scripts/presentation/world_environment.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Menus = preload("res://scripts/ui/snake_menus.gd")
const EXPECTED_IDS := ["classic", "garden", "starlight", "paper", "dusk", "lagoon"]
const CANVAS := Rect2(0, 0, 1920, 1080)
const PLAYFIELD := Rect2(120, 120, 1680, 840)

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	_passed = 0
	_failures.clear()
	for case_name in [
		"test_six_stable_ids_have_required_metadata",
		"test_all_thirteen_original_backgrounds_are_local_and_full_size",
		"test_world_sources_keep_original_raster_and_overlay_hides_it",
		"test_all_themes_share_exact_grid_geometry",
		"test_gameplay_rectangle_and_cells_match_source_raster",
		"test_frames_do_not_cover_any_gameplay_area",
		"test_environment_regions_exclude_and_complete_gameplay_cutout",
		"test_preview_playfield_preserves_board_proportions",
		"test_texture_regions_draw_the_full_original_without_crop",
		"test_six_environment_assets_are_local_and_cached",
		"test_theme_effects_have_distinct_kinds",
		"test_effect_polygons_never_enter_gameplay",
		"test_effects_are_deterministic_bounded_and_animated",
		"test_disabled_animations_remove_all_effects",
		"test_background_has_no_process_and_reuses_geometry",
		"test_selection_rebuilds_floor_without_moving_grid",
		"test_snapshot_cannot_modify_live_cache",
		"test_unknown_id_falls_back_safely",
		"test_invalid_or_collapsed_geometry_is_empty",
		"test_rapid_switch_weights_stay_bounded_and_normalized",
		"test_invalid_geometry_does_not_replace_valid_environment",
		"test_retro_pixel_uses_nearest_filter_and_other_themes_linear",
		"test_effect_polygons_stay_triangulable_at_clip_edges_and_time_wrap",
		"test_degenerate_clipped_polygons_are_discarded",
		"test_six_floor_assets_are_local_distinct_and_cached",
		"test_floor_cover_never_stretches_or_samples_outside_asset",
		"test_floor_palettes_are_subtle_and_distinct",
		"test_blending_floors_never_moves_or_duplicates_grid",
		"test_floor_weights_reject_invalid_values_and_keep_a_safe_fallback",
		"test_environment_emits_shared_weights_for_immediate_blend_and_finish",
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


func _gameplay_commands(identifier: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for command in Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier):
		if command["zone"] == "gameplay":
			result.append(command)
	return result


func test_six_stable_ids_have_required_metadata() -> void:
	_expect(Catalog.BACKGROUND_IDS == EXPECTED_IDS, "All six existing save-file IDs must remain available.")
	var expected_labels := ["Cyber Neon", "Dschungel", "Weltraum", "Retro Pixel", "Vulkan", "Unterwasser"]
	for index in range(EXPECTED_IDS.size()):
		var identifier: String = EXPECTED_IDS[index]
		var metadata: Dictionary = Catalog.background(identifier)
		_expect(Catalog.valid_background(identifier), "Missing supported background: " + identifier)
		_expect(metadata["label"] == expected_labels[index], "Wrong theme label for " + identifier)
		for key in ["background", "surface", "border", "grid", "accent", "detail", "floor_color", "floor_grid", "floor_tint"]:
			_expect(metadata.get(key) is Color, "Missing shared palette color %s/%s." % [identifier, key])
		for key in ["asset", "preview", "effect", "frame_style", "floor_asset"]:
			_expect(not str(metadata.get(key, "")).is_empty(), "Missing environment metadata %s/%s." % [identifier, key])
	_expect(not Catalog.valid_background("unavailable"), "Unknown IDs must not be advertised.")


func test_all_thirteen_original_backgrounds_are_local_and_full_size() -> void:
	for identifier in EXPECTED_IDS:
		var path: String = EnvironmentArt.asset_path(identifier)
		_expect(path.begins_with("res://assets/backgrounds/comic13/01_spielwelten/"),
			"World IDs must load the supplied comic originals: " + identifier)
		var texture: Texture2D = EnvironmentArt.texture_for(identifier)
		_expect(texture != null and texture.get_size() == Vector2(1920, 1080),
			"Each original world PNG must load unchanged at 1920x1080: " + identifier)
	var names: Dictionary = {}
	for filename in Menus.MENU_BACKGROUND_FILES.values():
		names[filename] = true
		var path: String = "res://assets/backgrounds/comic13/02_menues/" + str(filename)
		_expect(FileAccess.file_exists(path), "Missing supplied menu background: " + path)
		var texture: Texture2D = load(path) as Texture2D
		_expect(texture != null and texture.get_size() == Vector2(1920, 1080),
			"Each menu original must load unchanged at 1920x1080: " + str(filename))
	_expect(names.size() == 7, "All seven menu-specific originals must be mapped.")


func test_world_sources_keep_original_raster_and_overlay_hides_it() -> void:
	for identifier in EXPECTED_IDS:
		var image := Image.load_from_file(ProjectSettings.globalize_path(EnvironmentArt.asset_path(identifier)))
		_expect(not image.is_empty() and image.get_size() == Vector2i(1920, 1080),
			"The original world image must remain readable at full size: " + identifier)
		if image.is_empty():
			continue
		var old_vertical := _pixel_is_grid(image.get_pixel(120 + 6 * 60, 500))
		var old_horizontal := _pixel_is_grid(image.get_pixel(1000, 120 + 6 * 60))
		_expect(old_vertical and old_horizontal,
			"Supplied original retains its embedded 28x14 raster unchanged: " + identifier)
		var commands: Array[Dictionary] = _gameplay_commands(identifier)
		_expect(commands.size() == 2 and commands[0].kind == "floor" and commands[0].rect == PLAYFIELD
			and is_equal_approx(Color(commands[0].color, commands[0].opacity).a, 1.0),
			"An opaque themed solid floor hides the old source grid without another legacy image: " + identifier)
		_expect(commands[1].kind == "lines" and commands[1].points == Layout.grid_segments(PLAYFIELD),
			"Exactly one programmatic 40x20 grid is drawn over the covered source raster: " + identifier)


func _pixel_is_grid(color: Color) -> bool:
	var high: float = maxf(color.r, maxf(color.g, color.b))
	var low: float = minf(color.r, minf(color.g, color.b))
	return high >= 0.55 and high - low >= 0.20


func test_all_themes_share_exact_grid_geometry() -> void:
	var reference: Array[Dictionary] = _gameplay_commands("classic")
	_expect(reference.size() == 2, "Gameplay drawing must consist only of one themed floor and one real grid.")
	for identifier in EXPECTED_IDS:
		var commands: Array[Dictionary] = _gameplay_commands(identifier)
		_expect(commands[0]["kind"] == "floor" and commands[0]["id"] == identifier,
			"Each board must continue the selected environment with its own floor.")
		_expect(commands[1]["points"] == reference[1]["points"] and commands[1]["width"] == reference[1]["width"],
			"Themes may change floor and grid color, never grid origin, spacing or line count.")
		_expect(commands[1]["points"] == Layout.grid_segments(), "Renderer must use shared logical-coordinate grid segments.")


func test_gameplay_rectangle_and_cells_match_source_raster() -> void:
	_expect(Backdrop.BOARD_RECT == Rect2(120, 120, 1680, 840) and Backdrop.CELL_SIZE == 42,
		"Presentation must use the exact 40x20 playable area inside the source image.")
	var commands: Array[Dictionary] = _gameplay_commands("classic")
	_expect(commands[0]["rect"] == Backdrop.BOARD_RECT, "Surface must fill the entire rectangle, including corner cells.")
	var points: PackedVector2Array = commands[1]["points"]
	_expect(points.size() == 116, "40 x 20 cells require 39 vertical and 19 horizontal interior lines.")
	for column in range(1, 40):
		var x: float = 120 + column * 42
		_expect(points[(column - 1) * 2] == Vector2(x, 120) and points[(column - 1) * 2 + 1] == Vector2(x, 960),
			"Vertical grid must align with exact cell coordinates.")
	for row in range(1, 20):
		var offset: int = 78 + (row - 1) * 2
		var y: float = 120 + row * 42
		_expect(points[offset] == Vector2(120, y) and points[offset + 1] == Vector2(1800, y),
			"Horizontal grid must align with exact cell coordinates.")


func test_frames_do_not_cover_any_gameplay_area() -> void:
	for identifier in EXPECTED_IDS:
		var count: int = 0
		for command in Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier):
			if command["zone"] != "frame":
				continue
			count += 1
			_expect(not Rect2(command["rect"]).intersects(Backdrop.BOARD_RECT), "Frame intrudes on a playable cell.")
			_expect(float(command["color"].a) <= 0.4, "The boundary should be subdued instead of a bright hard frame.")
		_expect(count == 4, "A single quiet outer boundary should use four strips.")


func test_environment_regions_exclude_and_complete_gameplay_cutout() -> void:
	var regions: Array[Rect2] = EnvironmentArt.environment_regions(CANVAS, PLAYFIELD)
	_expect(regions.size() == 4, "A rectangular cutout needs exactly four exterior regions.")
	var area: float = 0.0
	for index in range(regions.size()):
		var region: Rect2 = regions[index]
		_expect(CANVAS.encloses(region) and not region.intersects(PLAYFIELD), "Exterior clipping region overlaps gameplay.")
		area += region.get_area()
		for other in range(index + 1, regions.size()):
			_expect(not region.intersects(regions[other]), "Exterior regions must not overlap each other.")
	_expect(is_equal_approx(area + PLAYFIELD.get_area(), CANVAS.get_area()), "Exterior regions must cover every non-gameplay pixel.")


func test_preview_playfield_preserves_board_proportions() -> void:
	for rect in [Rect2(0, 0, 104, 70), Rect2(3, 7, 185, 94), Rect2(9, 12, 64, 32)]:
		var inner: Rect2 = Backdrop.preview_playfield(rect)
		_expect(rect.encloses(inner) and inner.get_center().is_equal_approx(rect.get_center()), "Preview board must be centered inside its environment.")
		_expect(is_equal_approx(inner.size.x / inner.size.y, 2.0), "Preview geometry must preserve the 40:20 gameplay ratio.")
		for identifier in EXPECTED_IDS:
			var commands: Array[Dictionary] = Backdrop.design_geometry(inner, identifier)
			_expect(commands[0]["rect"] == inner and commands[0]["kind"] == "floor" and commands[0]["id"] == identifier,
				"Preview and live board must use the same selected floor.")


func test_texture_regions_draw_the_full_original_without_crop() -> void:
	for dimensions in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(640, 360)]:
		var source_bounds := Rect2(Vector2.ZERO, dimensions)
		var pieces: Array[Dictionary] = EnvironmentArt.texture_regions(CANVAS, PLAYFIELD, dimensions)
		_expect(pieces.size() == 1, "A supplied background must be one full-image draw, not four cropped strips.")
		if pieces.is_empty():
			continue
		var destination: Rect2 = pieces[0]["destination"]
		var source: Rect2 = pieces[0]["source"]
		_expect(source == source_bounds, "The entire original image must be sampled without crop.")
		_expect(is_equal_approx(destination.size.x / source.size.x, destination.size.y / source.size.y),
			"Texture scaling must remain uniform without stretching.")
		_expect(destination == EnvironmentArt.texture_destination(CANVAS, dimensions),
			"Drawing must use the centered contain-fit destination.")


func test_six_environment_assets_are_local_and_cached() -> void:
	for identifier in EXPECTED_IDS:
		var path: String = EnvironmentArt.asset_path(identifier)
		_expect(path == Catalog.background(identifier)["asset"], "Catalog must reference the actual local environment asset.")
		_expect(FileAccess.file_exists(path), "Missing local environment asset: " + path)
		var texture: Texture2D = EnvironmentArt.texture_for(identifier)
		_expect(texture != null, "Environment asset must load as Texture2D: " + path)
		if texture != null:
			_expect(EnvironmentArt.texture_for(identifier).get_instance_id() == texture.get_instance_id(), "Texture must be cached, not reloaded for previews.")
	_expect(EnvironmentArt._texture_cache.size() <= 6, "At most six world textures should remain cached.")


func test_theme_effects_have_distinct_kinds() -> void:
	var kinds: Dictionary = {}
	for identifier in EXPECTED_IDS:
		var effects: Array[Dictionary] = EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, 0.0)
		_expect(not effects.is_empty(), "Every environment needs a subtle exterior effect.")
		if not effects.is_empty():
			var kind: String = effects[0]["kind"]
			_expect(not kinds.has(kind), "Each environment must have its own effect character.")
			kinds[kind] = true


func test_effect_polygons_never_enter_gameplay() -> void:
	var board_polygon: PackedVector2Array = EnvironmentArt._rectangle_points(PLAYFIELD)
	for identifier in EXPECTED_IDS:
		for time in [0.0, 0.35, 3.0, 42.0, 250.0]:
			for effect in EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, time):
				_expect(CANVAS.grow(0.01).encloses(effect["bounds"]), "Effect escapes the logical canvas: " + identifier)
				_expect(not Rect2(effect["bounds"]).intersects(PLAYFIELD), "Effect bounding box touches gameplay: " + identifier)
				_expect(Geometry2D.intersect_polygons(effect["points"], board_polygon).is_empty(), "Actual effect polygon intersects gameplay: " + identifier)
				for point in effect["points"]:
					_expect(not PLAYFIELD.has_point(point), "Effect vertex enters a playable cell: " + identifier)


func test_effects_are_deterministic_bounded_and_animated() -> void:
	for identifier in EXPECTED_IDS:
		var first: Array[Dictionary] = EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, 0.0)
		_expect(first == EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, 0.0), "Same theme/time must produce deterministic effects.")
		_expect(first != EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, 3.7), "Enabled background animation must change its appearance.")
		_expect(first.size() <= EnvironmentArt.MAX_EFFECTS, "Effect population must stay bounded.")
		var points: int = 0
		for command in first:
			_expect(command["points"] is PackedVector2Array and command["points"].size() >= 3, "Effects need packed finite polygons.")
			_expect(command["color"] is Color and command["id"] == identifier, "Effect metadata must identify the cosmetic theme.")
			points += command["points"].size()
		_expect(points < 1000, "Background effect geometry must remain lightweight.")


func test_disabled_animations_remove_all_effects() -> void:
	var environment = EnvironmentArt.new()
	for identifier in EXPECTED_IDS:
		environment.set_design(identifier, true)
		environment.set_animations_enabled(false)
		_expect(environment.effect_geometry_snapshot().is_empty() and not environment.is_processing(), "Disabling animations must remove all decorative particles immediately.")
		environment.set_animations_enabled(true)
		_expect(not environment.effect_geometry_snapshot().is_empty(), "Re-enabling effects must restore the selected theme.")
	environment.free()


func test_background_has_no_process_and_reuses_geometry() -> void:
	var backdrop = Backdrop.new()
	var revision: int = backdrop.geometry_revision
	for _index in range(10):
		backdrop.set_design("classic")
	_expect(backdrop.geometry_revision == revision, "Repeated appearance updates must reuse cached board geometry.")
	_expect(not backdrop.is_processing(), "The shared board must remain completely static.")
	backdrop.free()


func test_selection_rebuilds_floor_without_moving_grid() -> void:
	var backdrop = Backdrop.new()
	for identifier in EXPECTED_IDS:
		var revision: int = backdrop.geometry_revision
		var previous: String = backdrop.design_id
		backdrop.set_design(identifier)
		_expect(backdrop.design_id == identifier and backdrop.geometry_revision == revision + (0 if previous == identifier else 1), "A changed theme should rebuild the floor and border exactly once.")
		_expect(backdrop.geometry_snapshot() == Backdrop.design_geometry(Backdrop.BOARD_RECT, identifier), "Cached board and shared previews must match.")
	backdrop.free()


func test_snapshot_cannot_modify_live_cache() -> void:
	var backdrop = Backdrop.new()
	var original: Array[Dictionary] = backdrop.geometry_snapshot()
	var snapshot: Array[Dictionary] = backdrop.geometry_snapshot()
	snapshot[0]["color"] = Color.RED
	snapshot[1]["points"] = PackedVector2Array([Vector2(-100, -100)])
	snapshot.clear()
	_expect(backdrop.geometry_snapshot() == original, "Snapshot consumers must not change cached drawing commands.")
	backdrop.free()


func test_unknown_id_falls_back_safely() -> void:
	var backdrop = Backdrop.new()
	backdrop.set_design("garden")
	backdrop.set_design("missing")
	_expect(backdrop.design_id == "classic", "Unknown board ID must fall back to Cyber Neon.")
	_expect(Backdrop.design_geometry(Backdrop.BOARD_RECT, "missing") == Backdrop.design_geometry(Backdrop.BOARD_RECT, "classic"), "Preview fallback must match live board.")
	var environment = EnvironmentArt.new()
	environment.set_design("missing", true)
	_expect(environment.design_id == "classic" and environment.state_snapshot()["weights"] == {"classic": 1.0}, "Unknown environment ID must fall back safely.")
	backdrop.free()
	environment.free()


func test_invalid_or_collapsed_geometry_is_empty() -> void:
	for rect in [Rect2(), Rect2(0, 0, -10, 40), Rect2(0, 0, 100, 0), Rect2(0, 0, 1, 1)]:
		_expect(Backdrop.design_geometry(rect, "dusk").is_empty(), "Collapsed board must not generate invalid geometry.")
	_expect(EnvironmentArt.texture_regions(CANVAS, PLAYFIELD, Vector2.ZERO).is_empty(), "Zero-size texture must not divide by zero.")
	_expect(EnvironmentArt.effect_geometry(CANVAS, CANVAS, "lagoon", 2.0).is_empty(), "No exterior space must produce no decorative effects.")


func test_rapid_switch_weights_stay_bounded_and_normalized() -> void:
	var weights: Dictionary = {"classic": 1.0}
	for index in range(120):
		weights = EnvironmentArt.blended_weights(weights, EXPECTED_IDS[index % 6], 0.11)
		var total: float = 0.0
		_expect(weights.size() <= 6, "Rapid changes must not allocate more world layers than themes.")
		for identifier in weights:
			_expect(identifier in EXPECTED_IDS and float(weights[identifier]) >= 0.0, "Transition must only retain valid positive theme weights.")
			total += float(weights[identifier])
		_expect(is_equal_approx(total, 1.0), "Interrupted crossfade weights must remain normalized without flashing.")
	_expect(EnvironmentArt.blended_weights(weights, "lagoon", 1.0) == {"lagoon": 1.0}, "Transition completion must release previous scalar layers.")
	_expect(EnvironmentArt.TRANSITION_SECONDS >= 0.3 and EnvironmentArt.TRANSITION_SECONDS <= 0.6, "Crossfade duration must match the requested range.")


func test_invalid_geometry_does_not_replace_valid_environment() -> void:
	var environment = EnvironmentArt.new()
	var original: Dictionary = environment.state_snapshot()
	environment.set_geometry(Rect2(0, 0, 100, 100), PLAYFIELD)
	_expect(environment.state_snapshot()["canvas"] == original["canvas"] and environment.state_snapshot()["playfield"] == original["playfield"], "Invalid geometry must not expose gameplay to decoration.")
	environment.free()


func test_retro_pixel_uses_nearest_filter_and_other_themes_linear() -> void:
	var environment = EnvironmentArt.new()
	for identifier in EXPECTED_IDS:
		environment.set_design(identifier, true)
		var expected: int = CanvasItem.TEXTURE_FILTER_NEAREST if identifier == "paper" else CanvasItem.TEXTURE_FILTER_LINEAR
		_expect(environment.texture_filter == expected, "Pixel world must preserve hard pixel edges; other artwork should scale smoothly.")
	environment.free()


func test_effect_polygons_stay_triangulable_at_clip_edges_and_time_wrap() -> void:
	var times: Array[float] = [1.0 / 3.0, 4083.0, 4089.444444444, 2.733333333,
		4095.9999, 4096.0, 4096.0001, 0.0]
	for step in range(600):
		times.append(float(step) / 30.0 if step < 300 else 4060.0 + float(step - 300) / 7.0)
	for identifier in EXPECTED_IDS:
		for time in times:
			for effect in EnvironmentArt.effect_geometry(CANVAS, PLAYFIELD, identifier, time):
				_expect(not Geometry2D.triangulate_polygon(effect["points"]).is_empty(),
					"Clipped decorative polygon must be drawable at %s/%.9f." % [identifier, time])


func test_degenerate_clipped_polygons_are_discarded() -> void:
	var flat := PackedVector2Array([Vector2(2, 3), Vector2(4, 3), Vector2(6, 3)])
	var sliver := PackedVector2Array([Vector2(104.7273, 171.0129), Vector2(104.6961, 171), Vector2(104.7584, 171)])
	_expect(EnvironmentArt._drawable_polygon(flat).is_empty(), "A flat clipping result must never reach the renderer.")
	_expect(EnvironmentArt._drawable_polygon(sliver).is_empty(), "The native Vulkan clipping regression must discard its subpixel sliver.")
	var square := PackedVector2Array([Vector2(0, 0), Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4), Vector2(0, 0)])
	var cleaned: PackedVector2Array = EnvironmentArt._drawable_polygon(square)
	_expect(cleaned.size() == 4 and not Geometry2D.triangulate_polygon(cleaned).is_empty(),
		"Adjacent/closing duplicates should be removed while preserving a visible valid polygon.")


func test_six_floor_assets_are_local_distinct_and_cached() -> void:
	var paths: Dictionary = {}
	for identifier in EXPECTED_IDS:
		var path: String = Backdrop.floor_asset_path(identifier)
		_expect(path.begins_with("res://assets/backgrounds/floors/") and path.ends_with(".png"),
			"Floors must be separate local images rather than the old baked-grid environment.")
		_expect(not paths.has(path), "Every environment requires its own floor asset.")
		paths[path] = true
		_expect(FileAccess.file_exists(path), "Missing thematic floor asset: " + path)
		var texture: Texture2D = Backdrop.floor_texture_for(identifier)
		_expect(texture != null, "The local floor image must load as a Texture2D: " + path)
		if texture != null:
			_expect(texture.get_instance_id() == Backdrop.floor_texture_for(identifier).get_instance_id(),
				"Live board and menu previews should share one cached floor texture.")
	_expect(Backdrop._floor_texture_cache.size() <= 6, "Floor texture caching must be bounded by the six themes.")


func test_floor_cover_never_stretches_or_samples_outside_asset() -> void:
	for rect in [Backdrop.BOARD_RECT, Rect2(3, 9, 120, 100), Rect2(0, 0, 336, 280)]:
		for dimensions in [Vector2(1024, 1024), Vector2(1280, 960), Vector2(960, 1280), Vector2(2048, 512)]:
			var source: Rect2 = Backdrop.floor_source_region(rect, dimensions)
			_expect(Rect2(Vector2.ZERO, dimensions).grow(0.001).encloses(source),
				"Cover cropping must remain within the floor texture.")
			_expect(source.get_center().is_equal_approx(dimensions * 0.5), "Cover cropping must remain centered.")
			_expect(is_equal_approx(rect.size.x / source.size.x, rect.size.y / source.size.y),
				"Both floor axes must use one scale, independently from the grid geometry.")
	_expect(Backdrop.floor_source_region(Backdrop.BOARD_RECT, Vector2.ZERO) == Rect2(),
		"A missing or zero-size floor must use the solid fallback without dividing by zero.")


func test_floor_palettes_are_subtle_and_distinct() -> void:
	var palettes: Dictionary = {}
	for identifier in EXPECTED_IDS:
		var colors: Dictionary = Catalog.background(identifier)
		var floor_color: Color = colors["floor_color"]
		palettes[floor_color.to_html()] = true
		_expect(floor_color.srgb_to_linear().get_luminance() < 0.035, "Fallback floor must stay dark enough for snake and apple.")
		_expect(float(colors["floor_opacity"]) > 0.0 and float(colors["floor_opacity"]) < 0.75,
			"Floor texture contrast must be subdued below the gameplay objects.")
		_expect(Color(colors["floor_grid"]).get_luminance() > floor_color.get_luminance(),
			"Each theme needs a visible grid contrast against its floor.")
	_expect(palettes.size() == 6, "The six floors must not revert to one common neutral solid board.")


func test_blending_floors_never_moves_or_duplicates_grid() -> void:
	var backdrop = Backdrop.new()
	var expected: PackedVector2Array = Layout.grid_segments()
	var weights: Dictionary = {"classic": 1.0}
	for step in range(30):
		weights = EnvironmentArt.blended_weights(weights, EXPECTED_IDS[step % 6], 0.23)
		backdrop.set_theme_weights(weights)
		var grid_count: int = 0
		var floor_count: int = 0
		for command in backdrop.geometry_snapshot():
			if command["kind"] == "lines":
				grid_count += 1
				_expect(command["points"] == expected, "Floor transitions must never move a grid vertex.")
			elif command["kind"] == "floor":
				floor_count += 1
				_expect(command["rect"] == Backdrop.BOARD_RECT and float(command["opacity"]) > 0.0,
					"Blended floors must stay strictly underneath the same playable rectangle.")
		_expect(grid_count == 1 and floor_count >= 1 and floor_count <= 6,
			"A transition may blend at most six floors, but must draw the real grid exactly once.")
		var before: int = backdrop.geometry_revision
		backdrop.set_theme_weights(weights)
		_expect(backdrop.geometry_revision == before, "Identical weights must not rebuild cached floor commands.")
	backdrop.free()


func test_floor_weights_reject_invalid_values_and_keep_a_safe_fallback() -> void:
	_expect(Backdrop.normalized_weights({"unknown": 1.0, "classic": NAN, "garden": -2.0,
		"dusk": INF, "lagoon": "invalid"}, "paper") == {"paper": 1.0},
		"Bad external weights must never produce invalid alpha or lose the floor fallback.")
	_expect(Backdrop.normalized_weights({}, "missing") == {"classic": 1.0},
		"An invalid fallback must resolve to the stable default theme.")
	var weights: Dictionary = Backdrop.normalized_weights({"classic": 2, "garden": 6.0})
	_expect(is_equal_approx(weights["classic"], 0.25) and is_equal_approx(weights["garden"], 0.75),
		"Valid scalar weights must be normalized before drawing.")


func test_grid_hairlines_and_frame_width_follow_display_scale() -> void:
	var backdrop = Backdrop.new()
	var points: PackedVector2Array = Layout.grid_segments()
	for scale in [0.5, 0.75, 1.0, 1.5, 2.0]:
		backdrop.set_display_scale(scale)
		for command in backdrop.geometry_snapshot():
			if command["kind"] == "lines":
				_expect(command["points"] == points and float(command["width"]) == -1.0,
					"One-pixel hairlines must preserve every logical boundary under a uniform canvas transform.")
			elif command["zone"] == "frame":
				var rect: Rect2 = command["rect"]
				_expect(absf(minf(rect.size.x, rect.size.y) * scale - 1.0) < 0.0001,
					"The subdued exterior boundary should also stay one physical pixel wide.")
	var before: Array[Dictionary] = backdrop.geometry_snapshot()
	for invalid in [0.0, -1.0, NAN, INF]:
		backdrop.set_display_scale(invalid)
		_expect(backdrop.geometry_snapshot() == before, "Invalid display scales must not damage existing geometry.")
	backdrop.free()


func test_environment_emits_shared_weights_for_immediate_blend_and_finish() -> void:
	var environment = EnvironmentArt.new()
	var backdrop = Backdrop.new()
	var emissions: Array[Dictionary] = []
	environment.theme_weights_changed.connect(func(weights: Dictionary) -> void:
		emissions.append(weights.duplicate())
		backdrop.set_theme_weights(weights))
	environment.set_design("garden", true)
	_expect(emissions.size() == 1 and backdrop.theme_weights_snapshot() == {"garden": 1.0},
		"Immediate theme loading must synchronize exterior and floor.")
	environment.design_id = "dusk"
	environment._from_weights = {"garden": 1.0}
	environment._blend_to_selected(0.5)
	_expect(emissions.size() == 2 and backdrop.theme_weights_snapshot() == {"garden": 0.5, "dusk": 0.5},
		"Every exterior fade update must send the identical weights to the floor.")
	environment._finish_transition()
	_expect(emissions.size() == 3 and backdrop.theme_weights_snapshot() == {"dusk": 1.0},
		"Fade completion must release old floor and exterior weights together.")
	if not emissions.is_empty():
		emissions[0]["classic"] = 999.0
	_expect(environment.state_snapshot()["weights"] == {"dusk": 1.0},
		"Signal receivers must not be able to mutate live transition weights.")
	backdrop.free()
	environment.free()
