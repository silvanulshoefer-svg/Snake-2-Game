extends RefCounted
## Renderer contracts for the large articulated boss. Native alpha/pixel QA is
## separate: these cases prove the view consumes, rather than invents, hazards.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Art = preload("res://scripts/presentation/machine_worm_art.gd")
const ComicAssets = preload("res://scripts/presentation/boss_comic_assets.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_boss_has_six_own_world_identities",
		"test_comic_parts_cover_all_six_worlds",
		"test_segments_choose_all_curve_rotations_from_neighbors",
		"test_body_texture_ports_repeat_across_worlds",
		"test_body_pipe_follows_grid_path_with_tiled_body_art",
		"test_turning_body_tracks_interpolated_neighbors",
		"test_each_segment_retains_its_nine_cell_geometry",
		"test_art_hull_scales_to_the_exact_raster_footprint",
		"test_bent_body_does_not_fill_empty_bounding_box_cells",
		"test_hazard_geometry_matches_authoritative_cells_and_phase",
		"test_intro_is_visible_without_making_it_lethal",
		"test_presentation_does_not_change_model_snapshots",
		"test_turning_rotates_details_without_moving_collision_envelopes",
		"test_pause_freezes_turn_phase_and_finish_clocks",
		"test_finish_removes_attacks_and_expires_while_model_is_absent",
		"test_new_round_clears_old_boss_turns_and_finish",
		"test_visual_time_validation_and_phase_change_reset",
		"test_invalid_outside_segment_is_not_partially_rendered"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Machine worm art / %s: %s" % [_case, detail])


func fixture(stage: int = 1, phase: String = "active") -> Dictionary:
	var segments: Array[Dictionary] = []
	var cells: Array[Vector2i] = []
	var head_path: Array[Vector2i] = []
	var positions := [Vector2i(17, 3), Vector2i(14, 3), Vector2i(11, 3), Vector2i(8, 3),
		Vector2i(5, 3), Vector2i(5, 6), Vector2i(5, 9)]
	head_path.append(positions[0])
	for index in range(positions.size() - 1):
		var step: Vector2i = Vector2i(signi(positions[index + 1].x - positions[index].x),
			signi(positions[index + 1].y - positions[index].y))
		for _cell_step in range(3):
			head_path.append(head_path[-1] + step)
	for index in range(positions.size()):
		var segment: Dictionary = {"cell": positions[index], "heading": Vector2i.RIGHT if index < 5 else Vector2i.UP}
		segments.append(segment)
		for cell in Art.segment_cells(segment):
			if cell not in cells: cells.append(cell)
	return {"enemy_id": "machine_worm", "cell": positions[0], "heading": Vector2i.RIGHT,
		"segments": segments, "head_path": head_path,
		"body_cells": cells, "body_cells_union": cells.duplicate(),
		"body_lethal": phase == "active", "boss_phase": stage, "phase": phase,
		"intro_progress": 0.5, "danger_cells": cells.duplicate() if phase == "active" else [],
		"warning_cells": [], "effect_cells": [], "lasers": [], "blocks": []}


func actors(view) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for region in view.geometry_snapshot():
		if region.kind == "actor": result.append(region)
	return result


func test_boss_has_six_own_world_identities() -> void:
	var designs: Array[String] = []
	for world in Catalog.BACKGROUND_IDS:
		var appearance: Dictionary = Catalog.appearance("machine_worm", world)
		designs.append(appearance.design)
		_expect(appearance.enemy_label == "Maschinenwurm" and appearance.background_id == world, "boss metadata " + world)
	_expect(Catalog.ENEMY_IDS.size() == 18 and Catalog.BOSS_IDS == ["machine_worm", "chaos_hydra"], "normal catalog remains independent of both bosses")
	var unique: Dictionary = {}
	for design in designs: unique[design] = true
	_expect(unique.size() == 6 and "themed_core" not in designs, "six actual authored designs")


func test_comic_parts_cover_all_six_worlds() -> void:
	for world in Catalog.BACKGROUND_IDS:
		for part in ["head", "body", "tail", "curve"]:
			var texture := ComicAssets.boss_texture("machine_worm", world, part)
			_expect(texture != null and texture.get_size() == Vector2(192, 192),
				"%s/%s is a loaded 192px source image" % [world, part])
			_expect(ComicAssets.display_size("machine_worm", part) == Vector2.ONE * 126.0,
				"%s/%s targets the existing 3x3 footprint" % [world, part])
	for stage in [2, 3]:
		var overlay := ComicAssets.phase_texture(stage, "segment")
		_expect(overlay != null and overlay.get_size() == Vector2(192, 192),
			"phase %d segment overlay loads" % stage)


func test_segments_choose_all_curve_rotations_from_neighbors() -> void:
	var cases: Array[Dictionary] = [
		{"head": Vector2i.LEFT, "tail": Vector2i.DOWN, "angle": 0.0},
		{"head": Vector2i.UP, "tail": Vector2i.LEFT, "angle": PI * 0.5},
		{"head": Vector2i.RIGHT, "tail": Vector2i.UP, "angle": PI},
		{"head": Vector2i.DOWN, "tail": Vector2i.RIGHT, "angle": PI * 1.5},
	]
	for test_case in cases:
		var current := Vector2i(12, 12)
		var segments: Array[Dictionary] = [
			{"cell": current + test_case.head * 3, "heading": test_case.head},
			{"cell": current, "heading": test_case.head},
			{"cell": current + test_case.tail * 3, "heading": -test_case.tail},
		]
		var pose: Dictionary = Art.segment_pose(1, segments, 0.37)
		_expect(pose.part == "curve", "%s/%s neighbor directions select the authored corner" % [test_case.head, test_case.tail])
		_expect(is_equal_approx(float(pose.angle), float(test_case.angle)),
			"%s/%s ports align with the appropriate quarter-turn" % [test_case.head, test_case.tail])
		var half_size: float = Layout.CELL_SIZE * 3.0 * 0.5
		var left_port: Vector2 = (Vector2.LEFT * half_size).rotated(float(pose.angle))
		var bottom_port: Vector2 = (Vector2.DOWN * half_size).rotated(float(pose.angle))
		_expect((left_port - Vector2(test_case.head) * half_size).length() < 0.001 or
			(left_port - Vector2(test_case.tail) * half_size).length() < 0.001,
			"one rotated curve port meets the corresponding neighbor's cell edge")
		_expect((bottom_port - Vector2(test_case.head) * half_size).length() < 0.001 or
			(bottom_port - Vector2(test_case.tail) * half_size).length() < 0.001,
			"the other rotated curve port meets the remaining neighbor's cell edge")
		_expect(pose.scale == Vector2.ONE * Art.SEGMENT_ART_SCALE,
			"corner texture keeps the uniform segment scale")

	var straight: Array[Dictionary] = [
		{"cell": Vector2i(15, 12), "heading": Vector2i.RIGHT},
		{"cell": Vector2i(12, 12), "heading": Vector2i.RIGHT},
		{"cell": Vector2i(9, 12), "heading": Vector2i.RIGHT},
	]
	var straight_pose: Dictionary = Art.segment_pose(1, straight, 0.37)
	_expect(straight_pose.part == "body" and is_equal_approx(float(straight_pose.angle), 0.37),
		"straight body art retains its interpolated direction")
	var head_pose: Dictionary = Art.segment_pose(0, straight, 0.37)
	var tail_pose: Dictionary = Art.segment_pose(2, straight, 0.37)
	_expect(head_pose.part == "head" and is_equal_approx(float(head_pose.angle), 0.37),
		"head art faces along the interpolated forward direction")
	_expect(tail_pose.part == "tail" and is_equal_approx(float(tail_pose.angle), wrapf(0.37 + PI, -PI, PI)),
		"tail tip faces away from its headward neighbor")


func test_body_texture_ports_repeat_across_worlds() -> void:
	for world in Catalog.BACKGROUND_IDS:
		var body: Image = ComicAssets.boss_texture("machine_worm", world, "body").get_image()
		_expect(body.get_pixel(0, 96).a > 0.5 and body.get_pixel(191, 96).a > 0.5,
			"%s straight body reaches both opposite connection edges" % world)
		_expect(ComicAssets.display_size("machine_worm", "body") == Vector2.ONE * Art.PIPE_WIDTH,
			"%s tube keeps the authored display scale when tiled" % world)


func test_body_pipe_follows_grid_path_with_tiled_body_art() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	var pipe: Line2D = view.get_node("MachineWormPipe")
	var rendered: Array[Dictionary] = actors(view)
	_expect(pipe.visible, "the connected body pipe is active for a valid worm path")
	_expect(pipe.texture == ComicAssets.boss_texture("machine_worm", "classic", "body"),
		"the existing world-specific straight body art is tiled along the pipe")
	_expect(pipe.texture_mode == Line2D.LINE_TEXTURE_TILE and
		pipe.joint_mode == Line2D.LINE_JOINT_ROUND and pipe.width == Art.PIPE_WIDTH,
		"the pipe tiles at the authored scale and rounds each grid turn")
	_expect(pipe.points.size() == state.head_path.size(),
		"the pipe has one point for each cell on the grid route")
	_expect(pipe.points.size() == rendered.size() * 3 - 2,
		"the pipe keeps the existing three-cell spacing between segment anchors")
	view.free()


func test_turning_body_tracks_interpolated_neighbors() -> void:
	var path: Array[Vector2i] = []
	var head := Vector2i(25, 8)
	for index in range(20):
		path.append(head - Vector2i.RIGHT * index)
	var state: Dictionary = _state_for_path(path)
	var view = View.new()
	view.present(state, "classic")
	var directions: Array[Vector2i] = [Vector2i.DOWN, Vector2i.DOWN, Vector2i.DOWN,
		Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.RIGHT,
		Vector2i.UP, Vector2i.UP, Vector2i.UP, Vector2i.UP, Vector2i.UP, Vector2i.UP,
		Vector2i.LEFT, Vector2i.LEFT, Vector2i.LEFT, Vector2i.LEFT, Vector2i.LEFT, Vector2i.LEFT]
	var curves_seen: int = 0
	for direction in directions:
		path.push_front(path[0] + direction)
		path.pop_back()
		state = _state_for_path(path)
		view.present(state, "classic")
		var previous: Array[Dictionary] = actors(view)
		var previous_centers: Array[Vector2] = []
		for region in previous:
			previous_centers.append(region.get("visual_center", region.actor_center))
		var segments: Array[Dictionary] = []
		for region in previous:
			segments.append(region.segment)
		var poses: Array[Dictionary] = []
		for index in range(segments.size()):
			var fallback: float = float(previous[index].get("visual_angle", previous[index].actor_angle))
			var pose: Dictionary = Art.segment_pose(index, segments, fallback)
			poses.append(pose)
			if pose.part == "curve": curves_seen += 1
		for frame in range(8):
			view._process(float(state["move_seconds"]) / 8.0)
			var current: Array[Dictionary] = actors(view)
			var centers: Array[Vector2] = []
			for region in current:
				centers.append(region.get("visual_center", region.actor_center))
			for index in range(centers.size()):
				_expect(previous_centers[index].distance_to(centers[index]) <=
					Layout.CELL_SIZE / 8.0 + 0.002, "segment %d glides through a turn without a positional jump" % index)
				var current_pose: Dictionary = Art.segment_pose(index, segments,
					float(current[index].get("visual_angle", current[index].actor_angle)))
				_expect(current_pose.part == poses[index].part,
					"segment %d keeps its chosen art role during the interpolated step" % index)
				if current_pose.part == "curve":
					_expect(is_equal_approx(float(current_pose.angle), float(poses[index].angle)),
						"segment %d keeps its corner orientation during interpolation" % index)
			previous_centers = centers
	_expect(curves_seen > 0, "the multi-direction worm path exercises runtime curve roles")
	view.free()


func _state_for_path(path: Array[Vector2i]) -> Dictionary:
	var state: Dictionary = fixture()
	var segments: Array[Dictionary] = []
	for index in range(7):
		var path_index: int = index * 3
		var direction: Vector2i = path[path_index] - path[path_index + 1]
		segments.append({"cell": path[path_index], "heading": direction})
	state["segments"] = segments
	state["head_path"] = path.duplicate()
	state["cell"] = segments[0].cell
	state["move_seconds"] = 0.24
	return state


func test_each_segment_retains_its_nine_cell_geometry() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	var rendered: Array[Dictionary] = actors(view)
	_expect(rendered.size() == 7, "seven model anchors remain available to the continuous body renderer")
	var union: Dictionary = {}
	for region in rendered:
		_expect(region.body_cells.size() == 9 and region.body_rect.size == Vector2.ONE * Layout.CELL_SIZE * 3.0, "exact 3x3 footprint")
		_expect(Layout.BOARD_RECT.encloses(region.body_rect), "whole segment inside board")
		for cell in region.body_cells: union[cell] = true
	_expect(union.size() == state.body_cells_union.size(), "rendered union equals model footprint")
	view.free()


func test_art_hull_scales_to_the_exact_raster_footprint() -> void:
	var visual_size: float = ComicAssets.display_size("machine_worm", "body").x
	_expect(is_equal_approx(visual_size, Layout.CELL_SIZE * 3.0),
		"The original comic plate keeps its authored 126px display size and 3x3 footprint.")


func test_bent_body_does_not_fill_empty_bounding_box_cells() -> void:
	var view = View.new()
	view.present(fixture(), "garden")
	var empty_center: Vector2 = Layout.cell_center(Vector2i(12, 9))
	_expect(view.actor_visual_bounds().has_point(empty_center), "fixture includes large empty concavity")
	for region in actors(view):
		_expect(not (region.body_rect as Rect2).has_point(empty_center), "empty concavity never a body region")
	view.free()


func test_hazard_geometry_matches_authoritative_cells_and_phase() -> void:
	var state: Dictionary = fixture(3)
	state.effect_cells = [{"kind": "boss_laser", "cell": Vector2i(2, 2), "axis": Vector2i.RIGHT, "phase": "warning"},
		{"kind": "boss_block", "cell": Vector2i(Layout.COLUMNS - 2, Layout.ROWS - 2), "phase": "active"}]
	var view = View.new()
	view.present(state, "dusk")
	var regions: Array[Dictionary] = view.geometry_snapshot()
	_expect(regions.size() == 9, "exactly seven segment and two supplied attack regions")
	_expect(regions[0].kind == "warning" and regions[1].kind == "danger", "authoritative phase, never animated into danger")
	_expect(regions[0].rect.size == Vector2.ONE * Layout.CELL_SIZE and regions[1].rect.size == Vector2.ONE * Layout.CELL_SIZE, "all attacks use normal cells")
	view._process(0.3)
	_expect(view.geometry_snapshot()[0].kind == "warning", "presentation time cannot activate laser")
	view.free()


func test_intro_is_visible_without_making_it_lethal() -> void:
	var view = View.new()
	view.present(fixture(1, "intro"), "starlight")
	_expect(actors(view).size() == 7, "all intro segments visible")
	for region in view.geometry_snapshot():
		_expect(region.kind == "actor" and not region.state.body_lethal, "no intro collision invented")
	view.free()


func test_presentation_does_not_change_model_snapshots() -> void:
	var state: Dictionary = fixture(2)
	var before: Dictionary = state.duplicate(true)
	var view = View.new()
	view.present(state, "lagoon")
	view._process(0.17)
	view.present_boss_finish(state, "lagoon")
	view._process(0.2)
	_expect(state == before, "deep copied input remains unchanged through finish")
	view.free()


func test_turning_rotates_details_without_moving_collision_envelopes() -> void:
	var state: Dictionary = fixture()
	var view = View.new()
	view.present(state, "classic")
	state.segments[0].heading = Vector2i.DOWN
	view.present(state, "classic")
	var before: Dictionary = actors(view)[0]
	view._process(0.09)
	var middle: Dictionary = actors(view)[0]
	_expect(float(middle.visual_angle) > 0 and float(middle.visual_angle) < PI * 0.5, "smooth intermediate heading")
	_expect(middle.actor_center == before.actor_center and middle.body_rect == before.body_rect, "body is anchored to current raster snapshot")
	view._process(0.2)
	_expect(is_equal_approx(float(actors(view)[0].visual_angle), PI * 0.5), "turn reaches committed heading")
	view.free()


func test_pause_freezes_turn_phase_and_finish_clocks() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	state.segments[0].heading = Vector2i.DOWN
	view.present(state, "classic")
	view._process(0.04)
	view.set_animations_paused(true)
	var before: Dictionary = view.animation_snapshot()
	view._process(7.0)
	_expect(view.animation_snapshot() == before, "all articulated clocks freeze")
	view.set_animations_paused(false)
	view.present_boss_finish(state, "classic")
	view._process(0.1)
	view.set_animations_paused(true)
	before = view.animation_snapshot()
	view._process(9.0)
	_expect(view.animation_snapshot() == before and actors(view).size() == 7, "finish clock freezes too")
	view.free()


func test_finish_removes_attacks_and_expires_while_model_is_absent() -> void:
	var view = View.new()
	var state: Dictionary = fixture(3)
	state.effect_cells = [{"kind": "boss_block", "cell": Vector2i(1, 1), "phase": "active"}]
	state.lasers = [{"origin": Vector2i(2, 2), "phase": "active"}]
	view.present_boss_finish(state, "paper")
	_expect(view.geometry_snapshot().size() == 7, "finish has no dangerous cells")
	for region in actors(view): _expect(not region.state.body_lethal and region.state.lasers.is_empty(), "all model attacks absent")
	view._process(0.4)
	_expect(actors(view).size() == 7, "short celebration persists")
	view._process(0.41)
	_expect(view.geometry_snapshot().is_empty() and view.animation_snapshot().tracks.is_empty(), "bounded cleanup without another model snapshot")
	view.free()


func test_new_round_clears_old_boss_turns_and_finish() -> void:
	var view = View.new()
	view.present_boss_finish(fixture(3), "classic")
	view.present({"enemy_id": "mine", "phase": "active", "cell": Vector2i(4, 4), "body_lethal": true}, "classic")
	view._process(1.0)
	_expect(actors(view).size() == 1 and not view.animation_snapshot().has("boss_finish"), "normal enemy survives previous finish deadline")
	view.clear()
	_expect(view.geometry_snapshot().is_empty() and view._boss_turns.is_empty(), "clear removes boss-owned state")
	view.free()


func test_visual_time_validation_and_phase_change_reset() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	view._process(0.5)
	var before: Dictionary = view.animation_snapshot()
	for delta in [NAN, INF, -1.0, 0.0]: view._process(delta)
	_expect(view.animation_snapshot() == before, "invalid time cannot corrupt turn or celebration clocks")
	state.boss_phase = 2
	view.present(state, "classic")
	_expect(view.animation_snapshot().boss_phase_age == 0.0, "new phase emits one feedback pulse")
	view._process(0.1)
	view.present(state, "classic")
	_expect(is_equal_approx(view.animation_snapshot().boss_phase_age, 0.1), "repeated presents do not restart feedback")
	view.free()


func test_invalid_outside_segment_is_not_partially_rendered() -> void:
	var state: Dictionary = fixture()
	state.segments = [{"cell": Vector2i(23, 19), "heading": Vector2i.RIGHT}]
	var view = View.new()
	view.present(state, "classic")
	_expect(view.geometry_snapshot().is_empty(), "no cropped nine-cell actor disguised as a one-cell body")
	view.free()
