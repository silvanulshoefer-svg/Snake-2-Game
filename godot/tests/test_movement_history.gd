extends RefCounted
const History = preload("res://scripts/roguelike/movement_history.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Burrow = preload("res://scripts/roguelike/burrow_state.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String


func run() -> Dictionary:
	for method in ["test_empty_history_has_no_invented_rewind", "test_three_five_eight_actual_steps",
		"test_route_and_state_storage_remain_bounded", "test_only_safe_destination_is_selected",
		"test_blocked_target_falls_back_toward_present", "test_no_safe_target_returns_no_path",
		"test_real_growth_keeps_current_length_without_fabricating_tail", "test_insufficient_growth_route_rejects",
		"test_portal_history_keeps_real_discontinuity", "test_segment_depths_and_stationary_changes_are_recorded",
		"test_reverse_clock_crosses_every_waypoint", "test_invalid_time_and_no_advance_pause",
		"test_history_cannot_change_wallet_food_score_or_ladings", "test_paths_are_detached_and_reset_clears_playback"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Movement history / %s: %s" % [_case, message])


func _fixture() -> Dictionary:
	var rules = Rules.new(24, 20, 113)
	rules.start_round()
	rules.snake.cells.assign([Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5)])
	rules.snake.direction = Vector2i.RIGHT
	rules.food = Vector2i(-1, -1)
	var burrow = Burrow.new()
	burrow.reset(3, 3)
	var history = History.new()
	history.reset(rules, burrow)
	return {"rules": rules, "burrow": burrow, "history": history}


func _move(data: Dictionary, direction: Vector2i = Vector2i.RIGHT, food: bool = false, portal: bool = false) -> void:
	var previous: Array[Vector2i] = data.rules.snake.cells.duplicate()
	data.rules.snake.direction = direction
	if food: data.rules.food = data.rules.snake.head + direction
	data.rules.step(true, {"wall_portal": portal, "underground": data.burrow.active})
	_expect(data.rules.phase == Rules.Phase.RUNNING, "fixture records only accepted, valid movement")
	data.burrow.after_move(previous, data.rules.snake.cells)
	data.history.record(data.rules, data.burrow)
	data.rules.food = Vector2i(-1, -1)


func _safe(_pose: Dictionary) -> bool:
	return true


func test_empty_history_has_no_invented_rewind() -> void:
	var history = History.new()
	_expect(history.plan(8, 3, _safe).is_empty() and not history.begin([]), "no history cannot activate")
	var data: Dictionary = _fixture()
	_expect(data.history.plan(3, 3, _safe).is_empty(), "spawn body is not an invented earlier move")


func test_three_five_eight_actual_steps() -> void:
	for distance in [3, 5, 8]:
		var data: Dictionary = _fixture()
		for index in range(10): _move(data)
		var path: Array[Dictionary] = data.history.plan(distance, 3, _safe)
		_expect(path.size() == distance and path.back().cells[0] == Vector2i(15 - distance, 5), "exact requested earlier head position")
		for index in range(path.size()):
			_expect(path[index].cells == [Vector2i(14 - index, 5), Vector2i(13 - index, 5), Vector2i(12 - index, 5)], "entire three-cell body reverses actual trail")
			_expect(path[index].direction == Vector2i.RIGHT, "original heading is restored, not reversed movement input")


func test_route_and_state_storage_remain_bounded() -> void:
	var data: Dictionary = _fixture()
	for lap in range(15):
		for heading in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			for index in range(10): _move(data, heading)
	_expect(data.history.states.size() == History.MAX_STEPS + 1, "only eight previous moves and current pose retained")
	_expect(data.history._route.size() <= 24 * 20 + History.MAX_STEPS and data.history._depth_route.size() == data.history._route.size(), "body trail and depths have board-dependent upper bound")
	_expect(data.history.plan(8, 3, _safe).size() == 8, "bounded history still resolves all eight steps")


func test_only_safe_destination_is_selected() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	var visited: Array[Vector2i] = []
	var safe := func(pose: Dictionary) -> bool:
		visited.append(pose.cells[0])
		return true
	var path: Array[Dictionary] = data.history.plan(5, 3, safe)
	_expect(visited == [Vector2i(8, 5)] and path.back().cells[0] == Vector2i(8, 5), "requested safe pose wins immediately")


func test_blocked_target_falls_back_toward_present() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	var safe := func(pose: Dictionary) -> bool: return pose.cells[0].x >= 10
	var path: Array[Dictionary] = data.history.plan(5, 3, safe)
	_expect(path.size() == 3 and path.back().cells[0] == Vector2i(10, 5), "closest safe pose along saved route toward present")


func test_no_safe_target_returns_no_path() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	var never := func(_pose: Dictionary) -> bool: return false
	_expect(data.history.plan(8, 3, never).is_empty() and not data.history.rewinding, "no safe destination cannot start playback")


func test_real_growth_keeps_current_length_without_fabricating_tail() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	_move(data, Vector2i.RIGHT, true)
	_expect(data.rules.snake.cells.size() == 4, "fixture grew through normal real-food rule")
	var path: Array[Dictionary] = data.history.plan(5, 4, _safe)
	_expect(path.size() == 5, "actual older route supports current grown length")
	for pose in path:
		_expect(pose.cells.size() == 4 and pose.cells[0] - pose.cells[3] == Vector2i(3, 0), "earlier pose retains four distinct travelled cells")


func test_insufficient_growth_route_rejects() -> void:
	var data: Dictionary = _fixture()
	_move(data, Vector2i.RIGHT, true)
	_expect(data.history.plan(3, 4, _safe).is_empty(), "cannot fabricate an unknown earlier fourth tail cell")
	_expect(not data.history.rewinding, "failure leaves state untouched")


func test_portal_history_keeps_real_discontinuity() -> void:
	var data: Dictionary = _fixture()
	data.rules.snake.cells.assign([Vector2i(22, 5), Vector2i(21, 5), Vector2i(20, 5)])
	data.history.reset(data.rules, data.burrow)
	_move(data, Vector2i.RIGHT, false, true)
	_move(data, Vector2i.RIGHT, false, true)
	_move(data, Vector2i.RIGHT, false, true)
	var path: Array[Dictionary] = data.history.plan(3, 3, _safe)
	_expect(path[0].cells == [Vector2i(0, 5), Vector2i(23, 5), Vector2i(22, 5)], "real portal body retains opposite-edge discontinuity")
	_expect(path[1].cells[0] == Vector2i(23, 5) and path[2].cells[0] == Vector2i(22, 5), "replay crosses actual wrapped route, no invented middle cells")


func test_segment_depths_and_stationary_changes_are_recorded() -> void:
	var data: Dictionary = _fixture()
	data.burrow.activate(data.rules.snake.cells)
	data.history.record(data.rules, data.burrow)
	_expect(data.history.states.size() == 1 and data.history.states.back().depths == [true, false, false], "shift changes head depth without inventing movement")
	for index in range(4): _move(data)
	var path: Array[Dictionary] = data.history.plan(3, 3, _safe)
	_expect(path.back().depths == [true, true, false], "every segment's recorded underground depth is restored")
	var spent: int = data.burrow.remaining_uses
	data.history.begin(path)
	data.history.advance(1.0)
	_expect(data.burrow.remaining_uses == spent, "playback never refunds burrow uses")


func test_reverse_clock_crosses_every_waypoint() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	var path: Array[Dictionary] = data.history.plan(8, 3, _safe)
	_expect(data.history.begin(path), "valid history begins once")
	_expect(not data.history.begin(path) and is_equal_approx(data.history.next_boundary(), 0.07), "overlapping playback is rejected")
	_expect(data.history.advance(0.035).is_empty() and is_equal_approx(data.history.progress(), 0.5), "half-step renders continuous reverse progress")
	var first: Array[Dictionary] = data.history.advance(0.035)
	_expect(first.size() == 1 and first[0].cells[0] == Vector2i(12, 5), "first reverse boundary crossed exactly")
	var rest: Array[Dictionary] = data.history.advance(10.0)
	_expect(rest.size() == 7 and not data.history.rewinding and is_inf(data.history.next_boundary()) and data.history.next_pose().is_empty(), "long frame crosses all seven remaining saved poses and stops")


func test_invalid_time_and_no_advance_pause() -> void:
	var data: Dictionary = _fixture()
	for index in range(3): _move(data)
	data.history.begin(data.history.plan(3, 3, _safe))
	var before: Dictionary = data.history.next_pose()
	for delta in [-1.0, 0.0, INF, NAN]: _expect(data.history.advance(delta).is_empty(), "invalid time ignored")
	_expect(data.history.next_pose() == before and data.history.progress() == 0.0, "without gameplay advancement playback remains paused")


func test_history_cannot_change_wallet_food_score_or_ladings() -> void:
	var data: Dictionary = _fixture()
	for index in range(8): _move(data)
	data.rules.score = 17
	data.rules.food = Vector2i(21, 16)
	data.rules.food_golden = true
	data.rules._pending_growth = 1
	var cells: Array[Vector2i] = data.rules.snake.cells.duplicate()
	var uses: int = data.burrow.remaining_uses
	data.history.begin(data.history.plan(8, 3, _safe))
	data.history.advance(1.0)
	_expect(data.rules.snake.cells == cells and data.rules.score == 17 and data.rules.food == Vector2i(21, 16) and data.rules.food_golden and data.rules._pending_growth == 1, "history returns poses only; no rule, food, score or growth rollback")
	_expect(data.burrow.remaining_uses == uses, "no power-up charge restoration")


func test_paths_are_detached_and_reset_clears_playback() -> void:
	var data: Dictionary = _fixture()
	for index in range(3): _move(data)
	var path: Array[Dictionary] = data.history.plan(3, 3, _safe)
	data.history.begin(path)
	path[0].cells[0] = Vector2i(99, 99)
	var next: Dictionary = data.history.next_pose()
	next.cells[0] = Vector2i(98, 98)
	_expect(data.history.next_pose().cells[0] == Vector2i(7, 5), "caller mutations cannot edit playback")
	data.history.reset()
	_expect(data.history.states.is_empty() and data.history._route.is_empty() and not data.history.rewinding, "new round/run resets route and effect")
