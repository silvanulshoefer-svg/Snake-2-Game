extends RefCounted
## Independent themed-skin regressions. Synthetic geometry and events are not
## a human judgement of animation, readability, monitor scaling or frame rate.

const View = preload("res://scripts/presentation/board_view.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
const ComicArt = preload("res://scripts/presentation/snake_comic_art.gd")
const ComicVisual = preload("res://tests/comic_sprite_visual.tscn")
const Store = preload("res://scripts/data/preferences_store.gd")
const Router = preload("res://scripts/input/input_router.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const LEGACY_IDS := ["classic", "arctic", "ember", "floral", "scales"]
const THEMED_IDS := ["cyber", "jungle", "galaxy", "retro", "lava", "coral"]
const COMIC_IDS := ["cyber_comic", "jungle_comic", "volcano_comic", "underwater_comic", "space_comic", "retro_comic"]

var _tree: SceneTree
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_failures.clear()
	var passed: int = 0
	for case_name in [
		"test_catalog_keeps_legacy_and_adds_six_complete_designs",
		"test_comic_assets_and_palettes_are_complete",
		"test_comic_batch_limits_long_bodies_and_effects",
		"test_comic_backbone_is_continuous_and_bounded",
		"test_comic_preview_mesh_stays_on_shifted_paths",
		"test_comic_selection_tail_faces_body_for_all_six_skins",
		"test_comic_tail_connector_and_portal_break",
		"test_comic_curves_use_only_dynamic_connectors",
		"test_comic_selections_are_background_independent",
		"test_legacy_colors_and_catalog_are_not_mutated",
		"test_themed_palettes_are_independent_from_custom_color",
		"test_skin_paths_preserve_endpoints_and_finite_turns",
		"test_theme_meshes_have_valid_indices_and_bounded_geometry",
		"test_theme_motifs_remain_distinct_without_effects",
		"test_empty_and_duplicate_paths_are_safe",
		"test_full_board_uses_bounded_reusable_pattern_batches",
		"test_all_72_appearances_leave_rules_untouched",
		"test_all_72_queues_keep_three_turns_and_key_mapping",
		"test_all_72_growth_food_and_points_match_reference",
		"test_all_72_wall_and_body_collisions_match_reference",
		"test_all_72_pauses_clear_queue_without_moving",
		"test_themed_movement_keeps_grid_interpolation",
		"test_each_theme_has_eating_and_growth_feedback",
		"test_each_theme_death_completes_once_and_restart_cleans_up",
		"test_theme_phase_and_effects_freeze_during_pause",
		"test_skin_effect_toggle_preserves_palette_and_gameplay",
		"test_legacy_preferences_default_effects_without_rewriting",
		"test_invalid_skin_effect_values_preserve_saved_bytes",
		"test_all_72_selections_and_effect_choices_persist",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		await call(case_name)
		if _failures.size() == before:
			passed += 1
		await _tree.process_frame
	for path in _paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_paths.clear()
	return {"passed": passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 4207)
	rules.start_round()
	rules.food = Vector2i.ZERO
	return rules


func _view(rules, identifier: String = "cyber", background: String = "classic"):
	var view = View.new()
	_tree.root.add_child(view)
	view.set_process(false)
	view.set_appearance(identifier, background)
	view.reset_visuals(rules)
	return view


func _snapshot(rules) -> Array:
	return [rules.snake.cells.duplicate(), rules.snake.direction, rules.queued_turns(),
		rules.food, rules.score, rules.phase, rules.board.columns, rules.board.rows]


func _step(view, rules) -> void:
	var previous: Array[Vector2i] = rules.snake.cells.duplicate()
	rules.step()
	view.advance_step(previous, rules)


func _eat(view, rules) -> void:
	rules.food = rules.snake.head + rules.snake.direction
	_step(view, rules)


func _new_path() -> String:
	var path: String = "user://test_themed_%s_%s_%s.cfg" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	_paths.append(path)
	return path


func _write(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "Isolated ConfigFile fixture must be writable.")
	if file != null:
		file.store_string(contents)
		file.close()


func test_catalog_keeps_legacy_and_adds_six_complete_designs() -> void:
	var identifiers: Dictionary = {}
	for identifier in Catalog.SKIN_IDS:
		_expect(not identifiers.has(identifier), "Every skin ID must be unique.")
		identifiers[identifier] = true
	_expect(Catalog.SKIN_IDS.size() == 17, "Six modular variants replace the original Comic variants.")
	for identifier in LEGACY_IDS + THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		_expect(Catalog.valid_skin(identifier), "Skin must remain selectable: " + identifier)
	var patterns: Dictionary = {}
	for identifier in THEMED_IDS:
		var skin: Dictionary = Catalog.skin(identifier)
		for key in ["label", "pattern", "head_design", "body_design", "tail_design", "effect", "preview"]:
			_expect(skin.get(key) is String and not str(skin.get(key, "")).is_empty(),
				"New design requires named metadata %s: %s" % [key, identifier])
		for key in ["head", "body", "tail", "outline", "eye", "pupil", "highlight", "accent"]:
			_expect(skin.get(key) is Color, "New design requires palette color %s: %s" % [key, identifier])
		patterns[skin.get("pattern", "")] = true
	_expect(patterns.size() == 6, "Six themed surfaces must have six distinct patterns.")


func test_comic_assets_and_palettes_are_complete() -> void:
	var resource_paths: Dictionary = {}
	for identifier in COMIC_IDS:
		var skin: Dictionary = Catalog.SKINS[identifier]
		var art = ComicArt.new()
		_expect(Catalog.valid_skin(identifier) and bool(skin.get("themed", false)), "Comic variant remains a valid themed selection: " + identifier)
		_expect(str(skin.get("label", "")).ends_with("– Comic"), "Every Comic variant has its requested display name.")
		_expect(str(skin.get("preview", "")) == "comic_texture", "Comic card preview selects the textured renderer.")
		_expect(skin.get("pattern") is String and str(skin.pattern).begins_with("comic_"), "Comic motif IDs stay separate from the existing six motifs.")
		for color_key in ["head", "body", "tail", "outline", "rim", "highlight", "accent", "secondary", "shadow", "eye", "pupil"]:
			_expect(skin.get(color_key) is Color, "Comic palette includes " + color_key + ": " + identifier)
		_expect(art.configure(identifier), "The supplied PNG theme must load from the manifest: " + identifier)
		for texture_key in ["head_idle", "body_large", "body_medium", "body_small",
				"taper_large_to_medium", "taper_medium_to_small", "tail_tip", "effect"]:
			var entry: Dictionary = art.entries.get(texture_key, {})
			var texture: Texture2D = entry.get("texture")
			_expect(texture != null and texture.get_width() > 0 and texture.get_height() > 0,
				"Comic art resource imports for %s/%s." % [identifier, texture_key])
			if texture != null:
				_expect(texture.get_size() == Vector2(128, 128), "The supplied image set retains its 128x128 transparent canvas.")
			resource_paths[str(entry.get("file", ""))] = true
		_expect(not skin.head.is_equal_approx(Color("d73554")), "Comic palette does not inherit the saved legacy custom color.")
		_expect(not art.entries.has("curve_left") and not art.entries.has("curve_right"),
			"Curve PNG resources must not be loaded into the active renderer.")
	_expect(resource_paths.size() == COMIC_IDS.size() * 8, "Each Comic renderer loads only its eight non-curve PNG parts.")


func test_comic_batch_limits_long_bodies_and_effects() -> void:
	var art = ComicArt.new()
	for identifier in COMIC_IDS:
		_expect(art.configure(identifier), "Every Comic theme configures its original PNGs.")
		for length in [2, 3, 4, 5, 6, 7, 100, 200, 480]:
			var layout: Array[String] = art.part_count_for_length(length)
			_expect(layout.size() == length and layout[0] == "head_idle" and layout[-1] == "tail_tip",
				"Taper layout must preserve head, requested body length and terminal tip at %d: %s" % [length, identifier])
			if length == 3:
				_expect(layout[1] == "taper_medium_to_small", "Three-part snakes reduce directly from the head width to the tip.")
			if length == 5:
				_expect(layout.slice(-3) == ["taper_large_to_medium", "taper_medium_to_small", "tail_tip"],
					"Five-part snakes keep both tail transitions without an extra repeated medium segment.")
			if length >= 7:
				_expect(layout[-5] == "taper_large_to_medium" and layout[-3] == "taper_medium_to_small" and
					layout[-2] == "body_small", "Narrowing transitions remain attached to the actual tail.")
			_expect(art.batches.size() == 5 and art.effect_batch.instance_count <= 8,
				"Sprite texture batches are fixed by part type, not one node per segment.")


func test_comic_backbone_is_continuous_and_bounded() -> void:
	var art = ComicArt.new()
	_expect(art.configure("cyber_comic"), "The backbone test loads the existing Comic PNG family.")
	var batch_id: int = art._backbone_batch.get_instance_id()
	for length in [100, 200]:
		var positions := PackedVector2Array()
		var cells: Array[Vector2i] = []
		for index in range(length):
			var row: int = index / Layout.COLUMNS
			var column: int = index % Layout.COLUMNS
			if row % 2 == 1:
				column = Layout.COLUMNS - 1 - column
			var cell := Vector2i(column, row)
			positions.append(Layout.cell_center(cell))
			cells.append(cell)
		art._update_backbone_batches(positions, cells, Layout.CELL_SIZE, Color.WHITE,
			PackedFloat32Array(), Vector2.ZERO)
		var turn_count: int = _turn_count(cells)
		_expect(art._backbone_batch.get_instance_id() == batch_id and
			art._backbone_batch.visible_instance_count == turn_count * ComicArt.CURVE_SAMPLES and
			art._joint_batch.visible_instance_count == turn_count,
			"Long straight runs keep their original sprite rendering; only curve transitions use the fixed connector batches.")
	var curved_cells: Array[Vector2i] = [Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(3, 1)]
	var curved_positions := PackedVector2Array()
	for cell in curved_cells:
		curved_positions.append(Layout.cell_center(cell))
	art._update_backbone_batches(curved_positions, curved_cells, Layout.CELL_SIZE, Color.WHITE,
		PackedFloat32Array(), Vector2.ZERO)
	_expect(art._backbone_batch.visible_instance_count == 2 * ComicArt.CURVE_SAMPLES and
		art._joint_batch.visible_instance_count == 2,
		"Two 90-degree turns receive bounded Bézier connectors while straight sprites remain present.")
	var halfway := PackedVector2Array()
	for index in range(curved_positions.size()):
		halfway.append(curved_positions[index].lerp(curved_positions[index] + Vector2(4, 0), 0.5))
	art._update_backbone_batches(halfway, curved_cells, Layout.CELL_SIZE, Color.WHITE,
		PackedFloat32Array(), Vector2.ZERO)
	_expect(art._backbone_batch.visible_instance_count == 2 * ComicArt.CURVE_SAMPLES and
		art._joint_batch.visible_instance_count == 2,
		"The backbone follows the same interpolated positions as the sprite renderer.")


func test_comic_preview_mesh_stays_on_shifted_paths() -> void:
	var preview: Node2D = ComicVisual.instantiate()
	preview._build_demonstrations()
	for demo in preview.demonstrations:
		var positions: PackedVector2Array = demo.positions
		var cells: Array[Vector2i] = demo.cells
		var art: SnakeComicArt = demo.art
		art._update_backbone_batches(positions, cells, 25.0, Color.WHITE,
			PackedFloat32Array(), Vector2.ZERO)
		var expected_connectors: int = _turn_count(cells) * ComicArt.CURVE_SAMPLES
		_expect(art._backbone_batch.visible_instance_count == expected_connectors,
			"Only actual preview turns receive curve connectors: " + str(demo.label))
	preview.free()


func test_comic_selection_tail_faces_body_for_all_six_skins() -> void:
	var cells: Array[Vector2i] = [Vector2i(10, 10), Vector2i(10, 11), Vector2i(9, 11)]
	var positions := PackedVector2Array()
	for cell in cells:
		positions.append(Layout.cell_center(cell))
	for id in COMIC_IDS:
		var art = ComicArt.new()
		_expect(art.configure(id), "The skin preview loads " + id)
		var tail: Dictionary = art.entries["tail_tip"]
		var preview_front: Vector2 = art._tail_front_direction(positions)
		var angle: float = art._rotation_for(tail, preview_front)
		var normal: Vector2 = Vector2(float(tail.connectors.front.outward_normal[0]),
			float(tail.connectors.front.outward_normal[1])).normalized()
		_expect(normal.rotated(angle).dot(preview_front) > 0.999,
			"The preview aligns the tail's front connector toward the body for " + id)
		var game_front: Vector2 = art._direction_from_positions(positions, cells,
			positions.size() - 1, -1, Layout.CELL_SIZE)
		_expect(game_front.is_equal_approx(preview_front),
			"In-game tail orientation already faces the same body direction for " + id)


func test_comic_tail_connector_and_portal_break() -> void:
	var art = ComicArt.new()
	_expect(art.configure("cyber_comic"), "Tail attachment test loads the supplied connector manifest.")
	var cells: Array[Vector2i] = [Vector2i(10, 5), Vector2i(9, 5), Vector2i(8, 5), Vector2i(7, 5), Vector2i(6, 5)]
	var positions := PackedVector2Array()
	for cell in cells:
		positions.append(Layout.cell_center(cell))
	var layout: Array[String] = art.part_count_for_length(cells.size())
	art._part_transforms.resize(cells.size())
	art._part_types.resize(cells.size())
	for index in range(1, cells.size() - 1):
		var type: String = art._part_type_at(index, cells, layout)
		art._part_types[index] = type
		var entry: Dictionary = art.entries[type]
		art._part_transforms[index] = art._part_transform(index, type, entry, entry.texture,
			positions, cells, Layout.CELL_SIZE)
	var prior_index: int = positions.size() - 2
	var prior_rear: Vector2 = art._connector_world(art._part_transforms[prior_index],
		art.entries[art._part_types[prior_index]], "rear")
	var tail_target: Vector2 = art._tail_connector_target(positions, cells, Layout.CELL_SIZE,
		art.entries.head_idle, positions[0], PI * 0.5, art._head_scale(art._part_scale(art.entries.body_large,
		"body_large", Layout.CELL_SIZE)), positions[-1])
	_expect(tail_target.distance_to(prior_rear) < 0.01,
		"The tail-tip front connector lands directly on the last body connector (distance %.3f, type %s)." % [
			tail_target.distance_to(prior_rear), art._part_types[prior_index]])
	var wrapped_cells: Array[Vector2i] = [Vector2i(1, 5), Vector2i(0, 5), Vector2i(23, 5), Vector2i(22, 5)]
	var wrapped_positions := PackedVector2Array()
	for cell in wrapped_cells:
		wrapped_positions.append(Layout.cell_center(cell))
	art._update_backbone_batches(wrapped_positions, wrapped_cells, Layout.CELL_SIZE, Color.WHITE,
		PackedFloat32Array(), Vector2.ZERO)
	_expect(art._tail_connector_target(wrapped_positions, wrapped_cells, Layout.CELL_SIZE,
		art.entries.head_idle, wrapped_positions[0], 0.0, art._head_scale(art._part_scale(art.entries.body_large,
		"body_large", Layout.CELL_SIZE)), wrapped_positions[-1]) == wrapped_positions[-1],
		"A tail on the far side of a portal does not snap back to the head or bridge the wall.")
	_expect(art._backbone_batch.visible_instance_count == 0 and art._joint_batch.visible_instance_count == 0,
		"Portal traversal creates no curve connector across the screen edge.")


func test_comic_curves_use_only_dynamic_connectors() -> void:
	var base: Array[Vector2i] = [Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0),
		Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5)]
	var layout: Array[String] = ["head_idle", "body_large", "body_large", "body_large",
		"body_large", "body_large", "body_large", "tail_tip"]
	for identifier in COMIC_IDS:
		var art = ComicArt.new()
		_expect(art.configure(identifier), "Dynamic curve test can load the straight PNG resources.")
		_expect(not art.entries.has("curve_left") and not art.entries.has("curve_right"),
			"The old curve textures are absent from active skin entries.")
		var head_entry: Dictionary = art.entries["head_idle"]
		var body_bounds: Array = art.entries["body_large"].alpha_bbox_xywh
		var head_bounds: Array = head_entry.alpha_bbox_xywh
		var head_ratio: float = art._head_scale(1.0) * float(head_bounds[2]) / float(body_bounds[2])
		_expect(head_ratio >= 1.15 and head_ratio <= 1.30, "Visible PNG head remains within the intended body-width ratio.")
		for quarter_turn in range(4):
			var cells: Array[Vector2i] = []
			for cell in base:
				var rotated := Vector2(cell)
				for _step in range(quarter_turn): rotated = Vector2(-rotated.y, rotated.x)
				cells.append(Vector2i(roundi(rotated.x) + 10, roundi(rotated.y) + 8))
			var positions := PackedVector2Array()
			for cell in cells: positions.append(Layout.cell_center(cell))
			var curve_type: String = art._part_type_at(2, cells, layout)
			_expect(curve_type == "body_large", "A corner keeps the existing straight body plate instead of a curve PNG.")
			var entry: Dictionary = art.entries[curve_type]
			var transform: Transform2D = art._part_transform(2, curve_type, entry, entry.texture,
				positions, cells, Layout.CELL_SIZE)
			var source_aspect: float = float(entry.texture.get_width()) / float(entry.texture.get_height())
			var output_aspect: float = transform.x.length() / maxf(0.001, transform.y.length())
			_expect(is_finite(output_aspect) and absf(output_aspect - source_aspect) < 0.001,
				"Corner plate rotation preserves the existing PNG dimensions in all four orientations.")
			art._update_backbone_batches(positions, cells, Layout.CELL_SIZE, Color.WHITE,
				PackedFloat32Array(), Vector2.ZERO)
			_expect(art._backbone_batch.visible_instance_count == ComicArt.CURVE_SAMPLES and
				art._joint_batch.visible_instance_count == 1,
				"Each 90-degree orientation builds one smooth, bounded connector below the existing plate.")
		var tapered_layout: Array[String] = art.part_count_for_length(8)
		var tapered_entry: Dictionary = art.entries[tapered_layout[6]]
		var tapered_bounds: Array = tapered_entry.alpha_bbox_xywh
		var tapered_width: float = art._part_scale(tapered_entry, tapered_layout[6], Layout.CELL_SIZE) * float(tapered_bounds[2]) * 0.5
		_expect(is_equal_approx(art._corner_fill_radius(6, Layout.CELL_SIZE, 8), tapered_width),
			"Curve connector width follows the existing Small-Taper sprite without widening the tail.")
		var straight_cells: Array[Vector2i] = [Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5)]
		var straight_positions := PackedVector2Array([Layout.cell_center(straight_cells[0]),
			Layout.cell_center(straight_cells[1]), Layout.cell_center(straight_cells[2])])
		var straight_entry: Dictionary = art.entries["body_large"]
		var straight_transform: Transform2D = art._part_transform(1, "body_large", straight_entry,
			straight_entry.texture, straight_positions, straight_cells, Layout.CELL_SIZE)
		var original_angle: float = art._rotation_for(straight_entry, Vector2.RIGHT)
		var expected_transform: Transform2D = art._transform(straight_entry,
			straight_entry.texture, straight_positions[1], original_angle,
			art._part_scale(straight_entry, "body_large", Layout.CELL_SIZE))
		_expect(straight_transform.is_equal_approx(expected_transform) and art._part_scale(straight_entry,
			"body_large", Layout.CELL_SIZE) == Layout.CELL_SIZE / 48.0,
			"Straight body plate transforms and size remain unchanged.")


func _turn_count(cells: Array[Vector2i]) -> int:
	var count: int = 0
	for index in range(1, cells.size() - 1):
		var crosses_portal: bool = absi(cells[index - 1].x - cells[index].x) > Layout.COLUMNS / 2 or \
			absi(cells[index].x - cells[index + 1].x) > Layout.COLUMNS / 2 or \
			absi(cells[index - 1].y - cells[index].y) > Layout.ROWS / 2 or \
			absi(cells[index].y - cells[index + 1].y) > Layout.ROWS / 2
		if crosses_portal:
			continue
		if _cells_have_turn(cells, index):
			count += 1
	return count


func _cells_have_turn(cells: Array[Vector2i], index: int) -> bool:
	var incoming := Vector2(cells[index] - cells[index - 1]).normalized()
	var outgoing := Vector2(cells[index + 1] - cells[index]).normalized()
	return absf(incoming.dot(outgoing)) < 0.1


func test_comic_selections_are_background_independent() -> void:
	var rules = _rules()
	var before: Array = _snapshot(rules)
	var view = _view(rules)
	for identifier in COMIC_IDS:
		for background in Catalog.BACKGROUND_IDS:
			view.set_appearance(identifier, background, Color("c32a4a"))
			view.present(rules, 0.41)
			_expect(view.skin_id == Catalog.canonical_skin_id(identifier) and view.background_id == background,
				"Legacy Comic selection must migrate on independent world " + background)
			_expect(_snapshot(rules) == before, "Comic pose/texture selection cannot modify Snake rules.")
	view.free()


func test_legacy_colors_and_catalog_are_not_mutated() -> void:
	var original: Dictionary = Catalog.SKINS.duplicate(true)
	for identifier in LEGACY_IDS:
		for chosen in [Color.BLACK, Color.WHITE, Color("da3456")]:
			var skin: Dictionary = Catalog.skin(identifier, chosen)
			for part in ["head", "body", "tail"]:
				_expect(skin[part] == chosen, "Legacy skin must keep the player's freely chosen RGB color.")
			skin["body"] = Color.MAGENTA
	_expect(Catalog.SKINS == original, "Per-view palettes must not mutate the shared catalog.")


func test_themed_palettes_are_independent_from_custom_color() -> void:
	var palettes: Dictionary = {}
	for identifier in THEMED_IDS:
		var first: Dictionary = Catalog.skin(identifier, Color("de2746"))
		var second: Dictionary = Catalog.skin(identifier, Color("1e9246"))
		for part in ["head", "body", "tail", "accent", "highlight"]:
			_expect(first[part] == second[part], "A themed palette must retain its designed colors.")
		palettes[str(first["body"]) + str(first["accent"])] = true
	_expect(palettes.size() == 6, "Each new skin must own a distinct body/accent palette.")


func _sample_path() -> PackedVector2Array:
	return PackedVector2Array([Vector2(300, 150), Vector2(300, 234),
		Vector2(132, 234), Vector2(132, 402), Vector2(440, 402)])


func _mesh_arrays(mesh: ArrayMesh) -> Array:
	_expect(mesh.get_surface_count() == 1, "A nonempty themed snake must use one triangle surface.")
	if mesh.get_surface_count() == 0:
		return []
	_expect(mesh.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLES, "All body geometry must consist of triangles.")
	return mesh.surface_get_arrays(0)


func _expect_valid_mesh(mesh: ArrayMesh, path: PackedVector2Array, detail: String) -> void:
	var arrays: Array = _mesh_arrays(mesh)
	if arrays.is_empty():
		return
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_expect(vertices.size() >= 6 and colors.size() == vertices.size(), detail + ": Each vertex needs a palette color.")
	_expect(indices.size() >= 6 and indices.size() % 3 == 0, detail + ": Indices must form complete triangles.")
	for index in indices:
		_expect(index >= 0 and index < vertices.size(), detail + ": Triangle indices must reference existing vertices.")
	for vertex in vertices:
		_expect(is_finite(vertex.x) and is_finite(vertex.y) and is_zero_approx(vertex.z), detail + ": Mesh coordinates must be finite and two-dimensional.")
		var point := Vector2(vertex.x, vertex.y)
		var distance: float = INF
		for index in range(path.size() - 1):
			distance = minf(distance, point.distance_to(Geometry2D.get_closest_point_to_segment(point, path[index], path[index + 1])))
		_expect(distance < 24.5, detail + ": Body, outlines and motifs cannot extend an unbounded distance from the same centreline.")
	for color in colors:
		_expect(is_finite(color.r) and is_finite(color.g) and is_finite(color.b) and is_finite(color.a), detail + ": Palette colors must remain finite.")


func test_skin_paths_preserve_endpoints_and_finite_turns() -> void:
	var raw: PackedVector2Array = _sample_path()
	for identifier in THEMED_IDS:
		var path: PackedVector2Array = Art.skin_path(raw, Catalog.skin(identifier))
		_expect(path[0] == raw[0] and path[-1] == raw[-1], "All style paths preserve exact head and tail anchors.")
		_expect(path.size() >= raw.size() and path.size() <= 40, "Curve detail stays bounded by the number of original turns.")
		for index in range(path.size()):
			_expect(is_finite(path[index].x) and is_finite(path[index].y), "Curve points must remain finite.")
			if index > 0:
				_expect(not path[index].is_equal_approx(path[index - 1]), "Actual style paths must not introduce zero-length edges.")
		if identifier == "retro":
			_expect(path == raw, "Pixel geometry keeps the commissioned angular corners.")
		else:
			_expect(path.size() > raw.size() and not path.has(raw[1]), "Organic skins round the same logical grid corner.")


func test_theme_meshes_have_valid_indices_and_bounded_geometry() -> void:
	for identifier in THEMED_IDS:
		var skin: Dictionary = Catalog.skin(identifier)
		var path: PackedVector2Array = Art.skin_path(_sample_path(), skin)
		for enabled in [false, true]:
			var mesh: ArrayMesh = Art.build_skin_ribbon(path, 10.5, 68.0, skin, 0.7,
				[{"age": 0.275}], enabled, 0.8)
			_expect_valid_mesh(mesh, path, identifier)
		var plain: ArrayMesh = Art.build_skin_ribbon(path, 10.5, 68.0, skin, 1.0, [], false, 0.0, false)
		var patterned: ArrayMesh = Art.build_skin_ribbon(path, 10.5, 68.0, skin, 1.0, [], false)
		_expect(patterned.surface_get_array_len(0) > plain.surface_get_array_len(0), "Each themed body includes real decorative geometry even with effects disabled.")
		var colors: PackedColorArray = plain.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var rim_found: bool = false
		var shadow_found: bool = false
		for color in colors:
			if color.a < 0.98:
				continue
			var rim: Color = skin["rim"]
			var shadow: Color = skin["outline"]
			rim_found = rim_found or absf(color.r - rim.r) + absf(color.g - rim.g) + absf(color.b - rim.b) < 0.015
			shadow_found = shadow_found or absf(color.r - shadow.r) + absf(color.g - shadow.g) + absf(color.b - shadow.b) < 0.015
		_expect(rim_found and shadow_found, "The permanent light/dark contrast edge must exist independently of optional glow or shimmer.")


func test_theme_motifs_remain_distinct_without_effects() -> void:
	var geometries: Dictionary = {}
	for identifier in THEMED_IDS:
		var mesh: ArrayMesh = Art.make_skin_pattern_mesh(Catalog.skin(identifier), false)
		var arrays: Array = _mesh_arrays(mesh)
		if arrays.is_empty():
			continue
		# Deliberately exclude colors: six recolorings of one motif would fail.
		var signature: int = [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX]].hash()
		geometries[signature] = true
		_expect(arrays[Mesh.ARRAY_VERTEX].size() < 160, "A reusable motif stays small enough to batch rather than allocating nodes per segment.")
	_expect(geometries.size() == 6, "All six skins require geometrically distinct motifs with effects off.")


func test_empty_and_duplicate_paths_are_safe() -> void:
	for identifier in THEMED_IDS:
		var skin: Dictionary = Catalog.skin(identifier)
		for raw in [PackedVector2Array(), PackedVector2Array([Vector2(100, 100)]),
				PackedVector2Array([Vector2(100, 100), Vector2(100, 100), Vector2(100, 100)])]:
			var path: PackedVector2Array = Art.skin_path(raw, skin)
			var mesh: ArrayMesh = Art.build_skin_ribbon(path, 10.5, 68.0, skin)
			_expect(mesh.get_surface_count() == 0, "Empty/fully collapsed growth geometry must skip drawing safely.")


func test_full_board_uses_bounded_reusable_pattern_batches() -> void:
	var raw := PackedVector2Array()
	for row in range(Layout.ROWS):
		for column in range(Layout.COLUMNS):
			raw.append(Layout.cell_center(Vector2i(column if row % 2 == 0 else Layout.COLUMNS - 1 - column, row)))
	for identifier in THEMED_IDS:
		var skin: Dictionary = Catalog.skin(identifier)
		var path: PackedVector2Array = Art.skin_path(raw, skin)
		var mesh: ArrayMesh = Art.build_skin_ribbon(path, 10.5, 68.0, skin, 1.0, [], false, 0.0, false)
		_expect(mesh.get_surface_count() == 1 and mesh.surface_get_array_len(0) < 9000, "Even a full board keeps ribbon geometry linear and bounded.")
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_2D
		batch.mesh = Art.make_skin_pattern_mesh(skin, false)
		batch.instance_count = 800
		var source: ArrayMesh = batch.mesh
		for _iteration in range(3):
			Art.update_skin_pattern_batch(batch, path, 10.5, 68.0, skin)
		_expect(batch.mesh == source and batch.visible_instance_count > 100 and batch.visible_instance_count <= ceili((raw.size() - 1) * Layout.CELL_SIZE / float(skin.motif_spacing)),
			"Full-board motifs reuse their native mesh and retain a finite number of instances.")
		Art.update_skin_pattern_batch(batch, PackedVector2Array(), 10.5, 68.0, skin)
		_expect(batch.visible_instance_count == 0, "Clearing a path must hide all stale motif instances.")


func test_all_72_appearances_leave_rules_untouched() -> void:
	var rules = _rules()
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.LEFT)
	var expected: Array = _snapshot(rules)
	var view = _view(rules)
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			view.set_appearance(identifier, background, Color("ce2374"))
			view.present(rules, 0.37)
			view._process(0.13)
			_expect(_snapshot(rules) == expected, "Cosmetics cannot change cells, direction, queue, food, score or phase.")
			_expect(view.skin_id == identifier and view.background_id == background, "Every pair must be selected without fallback.")
	_expect(view.BOARD_RECT == Layout.BOARD_RECT and view.CELL_SIZE == 42.0, "The real gameplay rectangle and cell size must remain unchanged.")
	view.free()


func test_all_72_queues_keep_three_turns_and_key_mapping() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			var rules = _rules()
			var reference = _rules()
			var view = _view(rules, identifier, background)
			for keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
				var direction: Vector2i = Router.direction_for_key(keycode)
				_expect(rules.request_turn(direction) == reference.request_turn(direction), "Skin selection cannot change input acceptance.")
			_expect(rules.queued_turns().size() == 3, "Exactly three valid future turns must fit; the fourth is ignored.")
			for _index in range(3):
				_step(view, rules)
				reference.step()
				_expect(_snapshot(rules) == _snapshot(reference), "One queued turn per step must match the unrendered reference.")
			_expect(rules.queued_turns().is_empty() and rules.phase == Rules.Phase.RUNNING, "Valid queued corners must complete safely.")
			view.free()


func test_all_72_growth_food_and_points_match_reference() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			var rules = _rules()
			var reference = _rules()
			var view = _view(rules, identifier, background)
			for _index in range(4):
				rules.food = rules.snake.head + rules.snake.direction
				reference.food = reference.snake.head + reference.snake.direction
				_step(view, rules)
				reference.step()
				_expect(_snapshot(rules) == _snapshot(reference), "Growth, points and seeded respawn must match the reference.")
				_expect(not rules.snake.cells.has(rules.food) and rules.board.contains(rules.food), "New food must occupy a valid free cell.")
			_expect(rules.score == 4 and rules.snake.cells.size() == 7, "Four apples must grant exactly four points and four segments.")
			view.free()


func test_all_72_wall_and_body_collisions_match_reference() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			var rules = _rules()
			rules.snake.cells.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
			var view = _view(rules, identifier, background)
			var stopped: Array = rules.snake.cells.duplicate()
			_step(view, rules)
			_expect(rules.phase == Rules.Phase.GAME_OVER and rules.snake.cells == stopped, "Every skin must stop at the same wall without moving its hitbox.")
			rules.start_round()
			rules.food = Vector2i.ZERO
			rules.snake.cells.assign([Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 6), Vector2i(7, 5), Vector2i(8, 5)])
			rules.snake.direction = Vector2i.RIGHT
			view.reset_visuals(rules)
			stopped = rules.snake.cells.duplicate()
			_step(view, rules)
			_expect(rules.phase == Rules.Phase.GAME_OVER and rules.snake.cells == stopped, "All themed bodies must collide on exactly the same occupied logical cell.")
			view.free()


func test_all_72_pauses_clear_queue_without_moving() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			var rules = _rules()
			var view = _view(rules, identifier, background)
			rules.request_turn(Vector2i.UP)
			rules.toggle_pause()
			view.set_animations_paused(true)
			var expected: Array = _snapshot(rules)
			_expect(rules.queued_turns().is_empty() and not rules.request_turn(Vector2i.UP), "Paused skins must share the cleared and disabled queue.")
			rules.step()
			view._process(1.0)
			_expect(_snapshot(rules) == expected, "Pause cannot move, grow or score any themed snake.")
			rules.toggle_pause()
			view.set_animations_paused(false)
			_step(view, rules)
			_expect(rules.snake.head == expected[0][0] + Vector2i.RIGHT and rules.score == 0, "Resume continues the original committed heading.")
			view.free()


func test_themed_movement_keeps_grid_interpolation() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		var rules = _rules()
		var view = _view(rules, identifier)
		for direction in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
			rules.request_turn(direction)
			_step(view, rules)
			var start: PackedVector2Array = view.visual_positions(0.0)
			var finish: PackedVector2Array = view.visual_positions(1.0)
			for fraction in [0.0, 0.25, 0.5, 0.75, 1.0]:
				var positions: PackedVector2Array = view.visual_positions(fraction)
				for index in range(positions.size()):
					_expect(positions[index].is_equal_approx(start[index].lerp(finish[index], fraction)), "Every themed segment must interpolate the same grid edge.")
				_expect(is_finite(view.head_angle(fraction)), "Head heading must remain finite during all turns.")
		view.free()


func test_each_theme_has_eating_and_growth_feedback() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		var rules = _rules()
		var view = _view(rules, identifier)
		var eaten: Vector2i = rules.snake.head + rules.snake.direction
		_eat(view, rules)
		_expect(rules.score == 1 and rules.snake.cells.size() == 4, "The themed meal must grant immediate logical growth and points.")
		_expect(view.food_ghosts.size() == 1 and view.food_ghosts[0]["center"] == Layout.cell_center(eaten), "Each skin must animate the actual eaten apple.")
		_expect(view.growth_effects.size() == 1 and view.digestion_effects.size() == 1 and view.particles.size() == 12, "Every theme must retain all existing bounded meal effects.")
		var before: float = view.growth_scale(3)
		view._process(0.09)
		_expect(view.growth_scale(3) > before and view.growth_scale(3) < 1.0, "The new tail must grow smoothly for every skin.")
		view._process(0.7)
		_expect(view.growth_effects.is_empty() and view.digestion_effects.is_empty() and view.food_ghosts.is_empty() and view.particles.is_empty(), "Temporary effects must expire for all themes.")
		view.free()


func test_each_theme_death_completes_once_and_restart_cleans_up() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		var rules = _rules()
		var view = _view(rules, identifier)
		_eat(view, rules)
		view.set_process(true)
		var completions: Array[int] = [0]
		view.death_finished.connect(func() -> void: completions[0] += 1)
		view.start_death(0.015)
		view.start_death(1.0)
		await _tree.create_timer(0.09).timeout
		await _tree.process_frame
		_expect(completions[0] == 1 and not view.is_dying(),
			"%s must complete one native death animation exactly once (callbacks=%s, progress=%s)." % [identifier, completions[0], view._death_progress])
		rules.start_round()
		view.reset_visuals(rules)
		_expect(view.skin_id == identifier and rules.score == 0 and rules.snake.cells.size() == 3, "Restart must retain the design and restore initial logical state.")
		_expect(view.self_modulate == Color.WHITE and is_zero_approx(view._death_progress) and is_zero_approx(view._eat_pulse), "Restart restores opacity and cancels death/bite state.")
		_expect(view._death_tween == null and view._eat_tween == null and view.particles.is_empty() and view.food_ghosts.is_empty() and view.digestion_effects.is_empty(), "Restart cannot leak old native tweens or meal effects into a new round.")
		view.free()


func test_theme_phase_and_effects_freeze_during_pause() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		var rules = _rules()
		var view = _view(rules, identifier)
		_eat(view, rules)
		view._process(0.12)
		view.present(rules, 0.42)
		view.set_animations_paused(true)
		var positions: PackedVector2Array = view.visual_positions()
		var particles: Array = view.particles.duplicate(true)
		var digestion: Array = view.digestion_effects.duplicate(true)
		var phase: float = float(view.get("_skin_phase"))
		view.present(rules, 0.99)
		view._process(1.0)
		_expect(view.visual_positions() == positions and view.particles == particles and view.digestion_effects == digestion, "Pause freezes movement and existing effects on every theme.")
		_expect(is_equal_approx(float(view.get("_skin_phase")), phase), "Pause must freeze the individual skin-effect phase.")
		view.set_animations_paused(false)
		view._process(0.02)
		_expect(float(view.get("_skin_phase")) > phase, "Resume must advance the skin phase again.")
		view.free()


func test_skin_effect_toggle_preserves_palette_and_gameplay() -> void:
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		var rules = _rules()
		var view = _view(rules, identifier)
		var expected: Array = _snapshot(rules)
		var palette: Dictionary = view.skin.duplicate(true)
		view.set("skin_effects_enabled", false)
		var phase: float = float(view.get("_skin_phase"))
		view._process(0.15)
		_expect(is_equal_approx(float(view.get("_skin_phase")), phase), "Optional skin shimmer must stop when disabled.")
		_expect(view.skin == palette and _snapshot(rules) == expected, "Effects off cannot erase the base palette or affect rules.")
		_eat(view, rules)
		view._process(0.1)
		_expect(rules.score == 1 and view.growth_scale(3) > 0.12, "Disabling cosmetic skin effects must keep ordinary food/growth feedback running.")
		view.free()


func test_legacy_preferences_default_effects_without_rewriting() -> void:
	var path: String = _new_path()
	for identifier in LEGACY_IDS:
		_write(path, "[appearance]\nskin_id=\"%s\"\nbackground_id=\"lagoon\"\nsnake_color=Color(0.2, 0.4, 0.7, 1)\nbackground_animations=false\n\n[future]\nvalue=93\n" % identifier)
		var contents: String = FileAccess.get_file_as_string(path)
		var store = Store.new()
		_expect(store.load_preferences(path), "Previous valid ConfigFile format must load without migration errors.")
		_expect(store.get("skin_effects") == true, "The new optional field defaults to enabled for old files.")
		_expect(store.skin_id == identifier and store.background_id == "lagoon" and not store.background_animations, "All previous IDs and background animation choices remain valid.")
		_expect(FileAccess.get_file_as_string(path) == contents, "Loading old formats must never rewrite the user's bytes.")


func test_invalid_skin_effect_values_preserve_saved_bytes() -> void:
	var path: String = _new_path()
	for invalid in ["\"false\"", "0", "1.0", "[]"]:
		_write(path, "[appearance]\nskin_id=\"cyber\"\nbackground_id=\"dusk\"\nskin_effects=%s\n" % invalid)
		var contents: String = FileAccess.get_file_as_string(path)
		var store = Store.new()
		_expect(not store.load_preferences(path) and not store.error_message.is_empty(), "Wrong saved effect types must report a warning.")
		_expect(store.skin_id == "cyber" and store.background_id == "dusk" and store.get("skin_effects") == true, "Invalid optional effect values cannot discard valid selections.")
		_expect(FileAccess.get_file_as_string(path) == contents, "Invalid saved values stay read-only until explicit correction.")
	var valid = Store.new()
	valid.load_preferences(path)
	_expect(valid.save_selection("coral", "lagoon", Color("ab3456"), false, false), "Explicit valid selection may correct readable invalid preferences.")
	var saved: String = FileAccess.get_file_as_string(path)
	for invalid in ["false", 0, 1, 1.0, [], {}]:
		_expect(not valid.save_selection("lava", "garden", Color.WHITE, true, invalid), "Invalid effect requests cannot partially save a different selection.")
		_expect(valid.skin_id == "coral" and valid.background_id == "lagoon" and valid.get("skin_effects") == false, "Rejected effect types preserve the current session selection.")
		_expect(FileAccess.get_file_as_string(path) == saved, "Rejected effect types preserve saved bytes.")


func test_all_72_selections_and_effect_choices_persist() -> void:
	var path: String = _new_path()
	_write(path, "[future]\nvalue=93\n")
	var first = Store.new()
	first.load_preferences(path)
	var chosen := Color("a52b76")
	for identifier in THEMED_IDS + Catalog.MODULAR_SKINS.keys():
		for background in Catalog.BACKGROUND_IDS:
			for enabled in [false, true]:
				_expect(first.save_selection(identifier, background, chosen, not enabled, enabled), "Every themed pair and both independent effect settings must write a real ConfigFile.")
				var next = Store.new()
				_expect(next.load_preferences(path), "Fresh preference instances must read saved themed choices.")
				_expect(next.skin_id == identifier and next.background_id == background and next.snake_color.is_equal_approx(chosen), "IDs and the unused custom RGB choice must survive theme selection.")
				_expect(next.get("skin_effects") == enabled and next.background_animations == (not enabled), "Skin and background effects must persist independently.")
	_expect(first.save_selection("classic", "classic"), "Returning to legacy solid selection must remain supported.")
	var restored = Store.new()
	_expect(restored.load_preferences(path) and restored.snake_color.is_equal_approx(chosen), "Returning to solid must restore the player's retained custom color.")
	_expect(restored.get("skin_effects") == true and not restored.background_animations,
		"Omitting both effect arguments preserves their last independently saved choices.")
	var config := ConfigFile.new()
	_expect(config.load(path) == OK and config.get_value("future", "value", 0) == 93, "Saving new cosmetic fields must preserve unrelated future config entries.")
