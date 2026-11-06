extends RefCounted
## Rigid artwork contracts for the round-three chaser. Raster state and the
## existing shared motion clock remain authoritative throughout every turn.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Motion = preload("res://scripts/presentation/enemy_motion.gd")
const Chaser = preload("res://scripts/enemies/chaser_enemy.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const EPSILON := 0.002

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var maximum_border_translation: float = 0.0


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_up_to_right_is_rigid", "test_right_to_down_is_rigid",
		"test_down_to_left_is_rigid", "test_left_to_up_is_rigid",
		"test_counterclockwise_turns_are_rigid", "test_turn_takes_the_shortest_wrapped_arc",
		"test_angle_progress_is_monotonic_and_finishes_without_a_snap",
		"test_idle_and_walk_gait_cannot_change_body_size",
		"test_artwork_length_width_and_diagonals_stay_constant",
		"test_fast_retarget_keeps_current_pose_and_fixed_size",
		"test_repeated_turns_do_not_create_nodes_or_animation_queues",
		"test_straight_motion_keeps_the_existing_grid_interpolation",
		"test_clocked_snapshots_do_not_double_advance_the_turn",
		"test_pause_and_resume_preserve_inflight_turn",
		"test_clear_discards_old_turn_before_new_arrival",
		"test_uncommitted_next_heading_cannot_rotate_the_actor",
		"test_six_worlds_keep_distinct_designs_and_identical_turn_geometry",
		"test_wall_and_corner_turns_keep_the_full_body_on_board",
		"test_actual_committed_edge_turns_stay_close_to_motion_path",
		"test_rendering_never_changes_current_collision_cells",
		"test_chaser_model_keeps_eight_cells_and_original_step_duration",
		"test_blocked_border_turn_retains_existing_model_rules",
		"test_invalid_time_and_hitches_cannot_change_scale",
		"test_source_snapshot_and_motion_rectangles_are_not_modified"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if _failures.size() == before: _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate(),
		"maximum_border_translation": maximum_border_translation}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Chaser turn / %s: %s" % [_case, detail])


func _near(actual: Vector2, expected: Vector2, detail: String) -> void:
	_expect(actual.distance_to(expected) < EPSILON, "%s: %s != %s" % [detail, actual, expected])


func _set_body(state: Dictionary, cell: Vector2i, heading: Vector2i) -> void:
	var size := Vector2i(4, 2) if heading.y == 0 else Vector2i(2, 4)
	var cells: Array[Vector2i] = []
	for y in range(size.y):
		for x in range(size.x): cells.append(cell + Vector2i(x, y))
	state.cell = cell
	state.next_cell = cell + heading
	state.heading = heading
	state.body_cells = cells
	state.danger_cells = cells.duplicate()


func _state(cell := Vector2i(8, 8), heading := Vector2i.RIGHT) -> Dictionary:
	var state := {"enemy_id": "chaser", "phase": "active", "body_lethal": true,
		"phase_left": Balance.CHASER_STEP_SECONDS, "step_seconds": Balance.CHASER_STEP_SECONDS,
		"warning_cells": [], "effect_cells": [], "creatures": [], "projectiles": []}
	_set_body(state, cell, heading)
	return state


func _region(view) -> Dictionary:
	for region in view.geometry_snapshot():
		if String(region.kind) == "actor": return region
	_expect(false, "fixture must retain its actor")
	return {}


func _pose(view) -> Dictionary:
	return view.animated_actor_geometry(_region(view))


func _turn(first: Vector2i, last: Vector2i, world: String = "classic",
		anchor := Vector2i(8, 8), move: bool = false) -> Dictionary:
	var view = View.new()
	var state: Dictionary = _state(anchor, first)
	view.present(state, world)
	var before: Dictionary = _pose(view)
	_set_body(state, anchor + last if move else anchor, last)
	view.present(state, world)
	return {"view": view, "state": state, "before": before}


func _verify_rigid_turn(first: Vector2i, last: Vector2i) -> void:
	var fixture: Dictionary = _turn(first, last)
	var scale: float = fixture.before.scale
	var initial_angle: float = Vector2(first).angle()
	var final_angle: float = Vector2(last).angle()
	var initial_pose: Dictionary = _pose(fixture.view)
	_expect(absf(angle_difference(initial_angle, float(initial_pose.angle))) < EPSILON,
		"committed turn starts at the previously visible heading")
	for index in range(33):
		var pose: Dictionary = _pose(fixture.view)
		_expect(is_equal_approx(float(pose.scale), scale), "body scale stays fixed at every quarter-turn sample")
		if index == 16:
			_expect(absf(angle_difference(lerp_angle(initial_angle, final_angle, 0.5), float(pose.angle))) < EPSILON,
				"mid-turn is an actual 45-degree orientation")
		fixture.view._process(Motion.TURN_SECONDS / 32.0)
	_expect(absf(angle_difference(float(_pose(fixture.view).angle), final_angle)) < EPSILON,
		"rotation reaches its committed cardinal heading")
	fixture.view.free()


func test_up_to_right_is_rigid() -> void:
	_verify_rigid_turn(Vector2i.UP, Vector2i.RIGHT)


func test_right_to_down_is_rigid() -> void:
	_verify_rigid_turn(Vector2i.RIGHT, Vector2i.DOWN)


func test_down_to_left_is_rigid() -> void:
	_verify_rigid_turn(Vector2i.DOWN, Vector2i.LEFT)


func test_left_to_up_is_rigid() -> void:
	_verify_rigid_turn(Vector2i.LEFT, Vector2i.UP)


func test_counterclockwise_turns_are_rigid() -> void:
	for index in range(DIRECTIONS.size()):
		_verify_rigid_turn(DIRECTIONS[index], DIRECTIONS[posmod(index - 1, DIRECTIONS.size())])


func test_turn_takes_the_shortest_wrapped_arc() -> void:
	for headings in [[Vector2i.LEFT, Vector2i.UP], [Vector2i.UP, Vector2i.LEFT]]:
		var fixture: Dictionary = _turn(headings[0], headings[1])
		fixture.view._process(Motion.TURN_SECONDS * 0.5)
		var first: float = Vector2(headings[0]).angle()
		var angle: float = _pose(fixture.view).angle
		_expect(absf(absf(angle_difference(first, angle)) - PI * 0.25) < EPSILON,
			"crossing the +/-PI boundary takes half of the shortest 90-degree arc")
		fixture.view.free()


func test_angle_progress_is_monotonic_and_finishes_without_a_snap() -> void:
	for index in range(DIRECTIONS.size()):
		var first: Vector2i = DIRECTIONS[index]
		var fixture: Dictionary = _turn(first, DIRECTIONS[(index + 1) % DIRECTIONS.size()])
		var previous: float = 0.0
		for tick in range(65):
			var amount: float = absf(angle_difference(Vector2(first).angle(), float(_pose(fixture.view).angle)))
			_expect(amount + EPSILON >= previous and amount <= PI * 0.5 + EPSILON,
				"rotation progresses continuously without reverse or overshoot")
			previous = amount
			fixture.view._process(Motion.TURN_SECONDS / 64.0)
		var completed: Dictionary = _pose(fixture.view)
		fixture.view._process(0.000001)
		var after: Dictionary = _pose(fixture.view)
		_expect(absf(angle_difference(float(completed.angle), float(after.angle))) < EPSILON,
			"completed rotation cannot jump back")
		_expect(is_equal_approx(float(completed.scale), float(after.scale)), "completed rotation cannot resize")
		fixture.view.free()


func test_idle_and_walk_gait_cannot_change_body_size() -> void:
	var view = View.new()
	view.present(_state(), "garden")
	var scale: float = _pose(view).scale
	for index in range(120):
		view._process(0.017)
		_expect(is_equal_approx(float(_pose(view).scale), scale), "inherited gait may move paws, never scale the full body")
	view.free()


func test_artwork_length_width_and_diagonals_stay_constant() -> void:
	var fixture: Dictionary = _turn(Vector2i.UP, Vector2i.RIGHT, "lagoon")
	var expected: Vector2 = View.LONG_CHASER_BOUNDS.size * float(fixture.before.scale)
	for index in range(49):
		var pose: Dictionary = _pose(fixture.view)
		var transform := Transform2D(float(pose.angle), Vector2(pose.center)).scaled_local(Vector2.ONE * float(pose.scale))
		var first: Vector2 = transform * View.LONG_CHASER_BOUNDS.position
		var length_end: Vector2 = transform * (View.LONG_CHASER_BOUNDS.position + Vector2(View.LONG_CHASER_BOUNDS.size.x, 0))
		var width_end: Vector2 = transform * (View.LONG_CHASER_BOUNDS.position + Vector2(0, View.LONG_CHASER_BOUNDS.size.y))
		var far_end: Vector2 = transform * View.LONG_CHASER_BOUNDS.end
		_expect(absf(first.distance_to(length_end) - expected.x) < EPSILON, "rigid longitudinal distance is preserved")
		_expect(absf(first.distance_to(width_end) - expected.y) < EPSILON, "rigid transverse distance is preserved")
		_expect(absf(first.distance_to(far_end) - expected.length()) < EPSILON, "no shearing or nonuniform stretch")
		fixture.view._process(Motion.TURN_SECONDS / 48.0)
	fixture.view.free()


func test_fast_retarget_keeps_current_pose_and_fixed_size() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	var scale: float = fixture.before.scale
	for heading in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		fixture.view._process(0.031)
		var before: Dictionary = _pose(fixture.view)
		_set_body(fixture.state, fixture.state.cell, heading)
		fixture.view.present(fixture.state, "classic")
		var after: Dictionary = _pose(fixture.view)
		_near(after.center, before.center, "retarget starts at the currently visible center")
		_expect(absf(angle_difference(float(before.angle), float(after.angle))) < EPSILON,
			"retarget starts at the currently visible heading")
		_expect(is_equal_approx(float(after.scale), scale), "new target cannot change body scale")
	fixture.view._process(Balance.CHASER_STEP_SECONDS)
	_expect(absf(angle_difference(float(_pose(fixture.view).angle), Vector2.UP.angle())) < EPSILON,
		"latest target wins after overlapping turn requests")
	fixture.view.free()


func test_repeated_turns_do_not_create_nodes_or_animation_queues() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	for index in range(100):
		_set_body(fixture.state, fixture.state.cell, DIRECTIONS[index % DIRECTIONS.size()])
		fixture.view.present(fixture.state, "classic")
		fixture.view._process(0.013)
		_expect(fixture.view.get_child_count() == 0, "rotation cannot accumulate tween or segment nodes")
		_expect(fixture.view.animation_snapshot().motion.tracks.size() == 1, "only the current committed motion track survives")
		_expect(is_equal_approx(float(_pose(fixture.view).scale), float(fixture.before.scale)), "rapid turns keep fixed size")
	fixture.view.free()


func test_straight_motion_keeps_the_existing_grid_interpolation() -> void:
	for heading in DIRECTIONS:
		var fixture: Dictionary = _turn(heading, heading, "classic", Vector2i(8, 8), true)
		var start: Vector2 = fixture.before.center
		var target: Vector2 = _region(fixture.view).actor_center
		for tick in range(17):
			var progress: float = float(tick) / 16.0
			_near(_region(fixture.view).visual_center, start.lerp(target, progress), "same previous-to-current linear raster interpolation")
			_expect(is_equal_approx(float(_pose(fixture.view).scale), float(fixture.before.scale)), "walking cannot resize the rigid body")
			fixture.view._process(Balance.CHASER_STEP_SECONDS / 16.0)
		fixture.view.free()


func test_clocked_snapshots_do_not_double_advance_the_turn() -> void:
	var view = View.new()
	var state: Dictionary = _state()
	state.time = 1.0
	state._motion = {"left": Balance.CHASER_STEP_SECONDS}
	view.present(state, "classic")
	_set_body(state, state.cell + Vector2i.DOWN, Vector2i.DOWN)
	state.time += Balance.CHASER_STEP_SECONDS
	state._motion.left = Balance.CHASER_STEP_SECONDS - 0.05
	view.present(state, "classic")
	var before: Dictionary = _pose(view)
	view._process(0.2)
	var after: Dictionary = _pose(view)
	_near(after.center, before.center, "visual processing cannot add a second model-clock delta")
	_expect(is_equal_approx(float(after.angle), float(before.angle)), "clocked heading also waits for model time")
	_expect(is_equal_approx(float(after.scale), float(before.scale)), "clock ownership cannot resize the body")
	view.free()


func test_pause_and_resume_preserve_inflight_turn() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	fixture.view._process(0.055)
	var before: Dictionary = _pose(fixture.view)
	fixture.view.set_animations_paused(true)
	fixture.view._process(12.0)
	_expect(_pose(fixture.view) == before, "pause freezes the complete rendered turn pose")
	fixture.view.set_animations_paused(false)
	fixture.view._process(Motion.TURN_SECONDS - 0.055)
	_expect(absf(angle_difference(float(_pose(fixture.view).angle), PI * 0.5)) < EPSILON, "resume consumes only the missing turn time")
	fixture.view.free()


func test_clear_discards_old_turn_before_new_arrival() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	fixture.view._process(0.04)
	fixture.view.clear()
	_expect(fixture.view.geometry_snapshot().is_empty(), "reset removes prior actor and visible pose")
	_expect(fixture.view.animation_snapshot().motion.tracks.is_empty(), "reset removes prior turn history")
	fixture.view.present(_state(Vector2i(15, 10), Vector2i.LEFT), "dusk")
	_near(_pose(fixture.view).center, _region(fixture.view).actor_center, "fresh arrival starts at its current body")
	_expect(absf(angle_difference(float(_pose(fixture.view).angle), PI)) < EPSILON, "fresh arrival never replays an old turn")
	fixture.view.free()


func test_uncommitted_next_heading_cannot_rotate_the_actor() -> void:
	var view = View.new()
	var state: Dictionary = _state()
	view.present(state, "classic")
	var before: Dictionary = _pose(view)
	state.next_heading = Vector2i.DOWN
	state.next_cell = state.cell + Vector2i.DOWN
	view.present(state, "classic")
	view._process(0.5)
	_near(_pose(view).center, before.center, "planned target cannot move the actor")
	_expect(is_equal_approx(float(_pose(view).angle), float(before.angle)), "planned target cannot preview a turn")
	view.free()


func test_six_worlds_keep_distinct_designs_and_identical_turn_geometry() -> void:
	var designs: Dictionary = {}
	var reference: Array = []
	for world in Catalog.BACKGROUND_IDS:
		var fixture: Dictionary = _turn(Vector2i.UP, Vector2i.RIGHT, world)
		designs[Catalog.appearance("chaser", world).design] = true
		var poses: Array = []
		for tick in range(17):
			var pose: Dictionary = _pose(fixture.view)
			poses.append({"center": pose.center, "angle": pose.angle, "scale": pose.scale, "rect": pose.rect})
			fixture.view._process(Motion.TURN_SECONDS / 16.0)
		if reference.is_empty(): reference = poses
		else: _expect(poses == reference, "cosmetic world cannot change rigid rotation geometry")
		fixture.view.free()
	_expect(designs.size() == 6, "all six authored chaser identities remain selected")


func _assert_on_board(pose: Dictionary, region: Dictionary) -> void:
	var rect: Rect2 = pose.rect
	_expect(Layout.BOARD_RECT.grow(EPSILON).encloses(rect), "complete rotating artwork remains inside the board")
	var offset: float = Vector2(pose.center).distance_to(region.visual_center)
	maximum_border_translation = maxf(maximum_border_translation, offset)
	_expect(offset <= Layout.CELL_SIZE * 1.5, "edge correction stays within one-and-a-half grid cells of unchanged motion center")
	_expect(is_equal_approx(float(pose.scale), float(region.actor_scale)), "edge correction translates without shrinking")


func test_wall_and_corner_turns_keep_the_full_body_on_board() -> void:
	for world in Catalog.BACKGROUND_IDS:
		for anchor in [Vector2i(0, 0), Vector2i(Layout.COLUMNS - 4, 0),
			Vector2i(0, Layout.ROWS - 4), Vector2i(Layout.COLUMNS - 4, Layout.ROWS - 4),
			Vector2i(0, 5), Vector2i(Layout.COLUMNS - 4, 5), Vector2i(12, 0),
			Vector2i(12, Layout.ROWS - 4)]:
			for direction in range(DIRECTIONS.size()):
				var fixture: Dictionary = _turn(DIRECTIONS[direction], DIRECTIONS[(direction + 1) % DIRECTIONS.size()], world, anchor)
				for tick in range(33):
					_assert_on_board(_pose(fixture.view), _region(fixture.view))
					fixture.view._process(Motion.TURN_SECONDS / 32.0)
				fixture.view.free()


func test_actual_committed_edge_turns_stay_close_to_motion_path() -> void:
	for first in DIRECTIONS:
		for last in DIRECTIONS:
			if first == last or first == -last: continue
			for y in range(Layout.ROWS):
				for x in range(Layout.COLUMNS):
					var state: Dictionary = _state(Vector2i(x, y), first)
					if not _body_on_board(state.body_cells): continue
					var committed: Dictionary = _state(Vector2i(x, y) + last, last)
					if not _body_on_board(committed.body_cells): continue
					var fixture: Dictionary = _turn(first, last, "classic", state.cell, true)
					for tick in range(9):
						_assert_on_board(_pose(fixture.view), _region(fixture.view))
						fixture.view._process(Motion.TURN_SECONDS / 8.0)
					fixture.view.free()


func _body_on_board(cells: Array) -> bool:
	for cell in cells:
		if cell.x < 0 or cell.y < 0 or cell.x >= Layout.COLUMNS or cell.y >= Layout.ROWS: return false
	return true


func test_rendering_never_changes_current_collision_cells() -> void:
	for heading in DIRECTIONS:
		var fixture: Dictionary = _turn(Vector2i.RIGHT, heading)
		var region: Dictionary = _region(fixture.view)
		for tick in range(21):
			var now: Dictionary = _region(fixture.view)
			for field in ["cell", "body_cells", "body_rect", "actor_center", "actor_rect", "rect"]:
				_expect(now[field] == region[field], "turn cannot modify authoritative " + field)
			_expect(now.body_cells.size() == 8, "all eight collision cells remain present during rotation")
			fixture.view._process(0.011)
		fixture.view.free()


func test_chaser_model_keeps_eight_cells_and_original_step_duration() -> void:
	var rules = Rules.new(Layout.COLUMNS, Layout.ROWS, 37)
	rules.start_round()
	rules.snake.cells.assign([Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2)])
	var actor = Chaser.new(37)
	actor.start(rules)
	actor.cell = Vector2i(10, 8)
	actor.next_cell = Vector2i(10, 9)
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = Balance.CHASER_STEP_SECONDS
	var before: Dictionary = actor.snapshot()
	var view = View.new()
	view.present(before, "classic")
	actor.advance_time(Balance.CHASER_STEP_SECONDS - 0.001, rules)
	_expect(actor.cell == Vector2i(10, 8) and actor.heading == Vector2i.RIGHT, "model never commits movement early")
	actor.advance_time(0.001, rules)
	_expect(actor.cell == Vector2i(10, 9) and actor.heading == Vector2i.DOWN, "model keeps its original one-step deadline")
	_expect(actor.snapshot().body_cells == before.next_body_cells, "committed collision equals the eight planned cells")
	_expect(actor.snapshot().footprint_size == Vector2i(2, 2), "vertical model footprint stays exactly 2x4")
	_expect(is_equal_approx(actor.phase_left, actor._step_seconds), "next movement uses the existing balance interval")
	view.present(actor.snapshot(), "classic")
	view._process(Motion.TURN_SECONDS * 0.5)
	var body: Array[Vector2i] = actor.snapshot().body_cells
	for spot: Vector2i in body: _expect(actor.hits_snake([spot]), "every current body cell remains lethal")
	_expect(not actor.hits_snake([Vector2i(8, 8)]), "unoccupied cells do not become collision hazards")
	view.free()


func test_blocked_border_turn_retains_existing_model_rules() -> void:
	var rules = Rules.new(Layout.COLUMNS, Layout.ROWS, 38)
	rules.start_round()
	var actor = Chaser.new(38)
	actor.start(rules)
	actor.cell = Vector2i(Layout.COLUMNS - 2, Layout.ROWS - 2)
	actor.next_cell = Vector2i(Layout.COLUMNS - 2, Layout.ROWS - 1)
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = 0.001
	actor.advance_time(0.001, rules)
	_expect(actor.cell == Vector2i(Layout.COLUMNS - 2, Layout.ROWS - 2) and actor.heading == Vector2i.RIGHT, "out-of-board rotated bodies stay rejected")
	_expect(actor.snapshot().body_cells.size() == 4 and _body_on_board(actor.snapshot().body_cells), "blocked body keeps all valid 4x2 cells")


func test_invalid_time_and_hitches_cannot_change_scale() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	var before: Dictionary = _pose(fixture.view)
	for delta in [0.0, -0.1, NAN, INF]: fixture.view._process(delta)
	_expect(_pose(fixture.view) == before, "invalid frame deltas cannot corrupt a turn")
	fixture.view._process(100.0)
	_expect(is_equal_approx(float(_pose(fixture.view).scale), float(before.scale)), "large frame hitch finishes without resizing")
	_expect(absf(angle_difference(float(_pose(fixture.view).angle), PI * 0.5)) < EPSILON, "hitch finishes at committed heading")
	fixture.view.free()


func test_source_snapshot_and_motion_rectangles_are_not_modified() -> void:
	var fixture: Dictionary = _turn(Vector2i.RIGHT, Vector2i.DOWN)
	var original: Dictionary = fixture.state.duplicate(true)
	fixture.view._process(0.08)
	var region: Dictionary = _region(fixture.view)
	var before: Dictionary = fixture.view.animation_snapshot().motion.duplicate(true)
	for index in range(20): _pose(fixture.view)
	_expect(fixture.state == original, "renderer cannot write scale, heading or body data into caller snapshot")
	_expect(fixture.view.animation_snapshot().motion == before, "geometry sampling cannot alter shared interpolation history")
	_expect(region.visual_rect.size.x != region.visual_rect.size.y or not region.visual_rect.has_area(),
		"fixture retains its changing descriptive footprint separately from rigid artwork")
	fixture.view.free()
