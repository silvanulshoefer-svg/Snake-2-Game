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
		"test_spine_follows_straight_and_bent_trails",
		"test_spine_keeps_body_positions_when_a_turn_commits",
		"test_each_segment_retains_its_sixteen_cell_geometry",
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
	var positions := [Vector2i(21, 3), Vector2i(17, 3), Vector2i(13, 3), Vector2i(9, 3),
		Vector2i(5, 3), Vector2i(5, 7), Vector2i(5, 11)]
	head_path.append(positions[0])
	for index in range(positions.size() - 1):
		var step: Vector2i = Vector2i(signi(positions[index + 1].x - positions[index].x),
			signi(positions[index + 1].y - positions[index].y))
		for _cell_step in range(4):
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
	for world in ComicAssets.WORLD_ASSETS:
		for part in ComicAssets.WORM_PARTS:
			var texture := ComicAssets.boss_texture("machine_worm", world, part)
			_expect(texture != null and texture.get_size() == Vector2(192, 192), "%s/%s loads at 192x192" % [world, part])


func test_spine_follows_straight_and_bent_trails() -> void:
	var view = View.new()
	var state := fixture()
	view.present(state, "classic")
	var pipe: Line2D = view.get_node("MachineWormPipe")
	var points := pipe.points
	_expect(pipe.visible and pipe.texture == null and points.size() > 3, "continuous untextured spine is visible")
	var regions := actors(view)
	_expect(points[0].is_equal_approx(regions[0].actor_center)
		and points[-1].is_equal_approx(regions[-1].actor_center), "spine reaches head and tail")
	var has_turn := false
	for i in range(1, points.size() - 1):
		if absf((points[i] - points[i - 1]).cross(points[i + 1] - points[i])) > 0.01:
			has_turn = true
	_expect(has_turn, "bent path has a curved transition")
	var path: Array[Vector2i] = []
	for x in range(30, 5, -1):
		path.append(Vector2i(x, 8))
	for i in range(7):
		state.segments[i].cell = path[i * 4]
		state.segments[i].heading = Vector2i.RIGHT
	state.head_path = path
	view.clear()
	view.present(state, "classic")
	_expect(pipe.visible and pipe.points.size() > 3, "straight path remains continuous")
	for point in pipe.points:
		_expect(is_equal_approx(point.y, pipe.points[0].y), "straight trail has no sideways drift")
	view.free()


func test_spine_keeps_body_positions_when_a_turn_commits() -> void:
	var state := fixture()
	var pipe := Line2D.new()
	var appearance := Catalog.appearance("machine_worm", "classic")
	Art.update_pipe(pipe, state, appearance, Art.geometry(state))
	var before := pipe.points
	state.previous_segments = state.segments.duplicate(true)
	state.head_path.push_front(Vector2i(21, 2))
	state.head_path.pop_back()
	for i in range(state.segments.size()):
		state.segments[i].cell = state.head_path[i * 4]
	var regions := Art.geometry(state)
	regions[0]["visual_progress"] = 0.0
	Art.update_pipe(pipe, state, appearance, regions)
	var after := pipe.points
	_expect(after.size() == before.size() and after[0].is_equal_approx(before[0])
		and after[-1].is_equal_approx(before[-1]), "commit keeps both visible endpoints")
	for i in range(16, before.size() - 16):
		_expect(before[i].is_equal_approx(after[i]), "commit keeps the interior trail in place")
	regions[0]["visual_progress"] = 0.5
	Art.update_pipe(pipe, state, appearance, regions)
	_expect(pipe.points[0].distance_to(before[0]) > 0.0
		and pipe.points[0].distance_to(before[0]) < Layout.CELL_SIZE, "head advances within the step")
	pipe.free()


func test_each_segment_retains_its_sixteen_cell_geometry() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	var rendered: Array[Dictionary] = actors(view)
	_expect(rendered.size() == 7, "seven model anchors remain available to the continuous body renderer")
	var union: Dictionary = {}
	for region in rendered:
		_expect(region.body_cells.size() == 16 and region.body_rect.size == Vector2.ONE * Layout.CELL_SIZE * 4.0, "exact 4x4 footprint")
		_expect(Layout.BOARD_RECT.encloses(region.body_rect), "whole segment inside board")
		for cell in region.body_cells: union[cell] = true
	_expect(union.size() == state.body_cells_union.size(), "rendered union equals model footprint")
	view.free()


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
