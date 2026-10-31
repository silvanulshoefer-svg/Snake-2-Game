extends RefCounted
const Ghost = preload("res://scripts/roguelike/ghost_snake.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String


func run() -> Dictionary:
	for method in ["test_spawn_uses_three_safe_in_bounds_cells", "test_no_safe_spawn_is_rejected",
		"test_shortest_safe_food_path_and_no_frame_search", "test_bfs_detours_around_danger",
		"test_body_neck_blocks_but_vacating_tail_is_usable", "test_unreachable_food_has_safe_continuation",
		"test_no_safe_move_waits_without_expensive_retry", "test_all_body_segments_can_be_destroyed",
		"test_helper_and_player_never_block_each_other", "test_three_durations_and_speed_boost",
		"test_lifetime_and_fade_end_exactly", "test_pause_and_invalid_time_preserve_state",
		"test_render_snapshot_preserves_previous_pose_and_progress", "test_real_normal_and_golden_food_rewards_without_growth",
		"test_magnet_reserved_food_is_never_claimed", "test_fake_apple_cannot_be_targeted_or_rewarded",
		"test_same_food_contact_cannot_reward_twice", "test_stale_generation_cannot_claim_new_apple_at_same_cell",
		"test_reset_cleans_all_transient_state"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Ghost snake / %s: %s" % [_case, message])


func _rules():
	var rules = Rules.new(24, 20, 113)
	rules.start_round()
	rules.food = Vector2i(10, 5)
	return rules


func _ghost(duration: float = 8.0, speed: float = 1.0):
	var ghost = Ghost.new()
	var pose: Array[Vector2i] = [Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5)]
	_expect(ghost.start(pose, duration, 0.12, speed), "valid three-cell ghost starts")
	return ghost


func test_spawn_uses_three_safe_in_bounds_cells() -> void:
	var rules = _rules()
	var ghost = Ghost.new()
	var danger: Array[Vector2i] = [rules.snake.head, rules.snake.head + Vector2i.UP]
	var pose: Array[Vector2i] = ghost.find_spawn(rules, danger)
	_expect(pose.size() == 3, "safe spawn exists")
	if pose.size() != 3: return
	for cell in pose: _expect(rules.board.contains(cell) and cell not in danger, "every segment is inside and safe")
	_expect(pose[0] - pose[1] == pose[1] - pose[2] and pose[0].distance_squared_to(pose[1]) == 1, "contiguous straight body")


func test_no_safe_spawn_is_rejected() -> void:
	var rules = _rules()
	var ghost = Ghost.new()
	var empty: Array[Vector2i] = []
	_expect(ghost.find_spawn(rules, rules.board.free_cells(empty)).is_empty(), "fully hazardous board has no spawn")
	_expect(not ghost.start([], 8.0, 0.12), "invalid spawn cannot start or consume")


func test_shortest_safe_food_path_and_no_frame_search() -> void:
	var rules = _rules()
	var ghost = _ghost()
	ghost.advance(0.06, rules, [])
	_expect(ghost.searches == 0 and ghost.cells[0] == Vector2i(5, 5), "render half-frame performs no BFS or logical move")
	ghost.advance(0.06, rules, [])
	_expect(ghost.searches == 1 and ghost.cells[0] == Vector2i(6, 5), "one logical tick takes shortest safe next step")
	ghost.advance(0.12, rules, [])
	_expect(ghost.searches == 2 and ghost.cells[0] == Vector2i(7, 5), "BFS runs only at next movement tick")


func test_bfs_detours_around_danger() -> void:
	var rules = _rules()
	var ghost = _ghost()
	var danger: Array[Vector2i] = [Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3)]
	ghost.advance(0.12, rules, danger)
	_expect(ghost.cells[0] == Vector2i(5, 6), "shortest route goes around wall of dangerous cells")
	for index in range(7):
		ghost.advance(0.12, rules, danger)
		for cell in ghost.cells: _expect(cell not in danger and rules.board.contains(cell), "route never crosses danger or board edge")


func test_body_neck_blocks_but_vacating_tail_is_usable() -> void:
	var rules = _rules()
	var ghost = Ghost.new()
	var pose: Array[Vector2i] = [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6)]
	ghost.start(pose, 8.0, 0.12)
	rules.food = Vector2i(5, 6)
	ghost.advance(0.12, rules, [])
	_expect(ghost.cells[0] != Vector2i(5, 6), "occupied neck cannot be entered")
	ghost = _ghost()
	rules.food = Vector2i(3, 5)
	var danger: Array[Vector2i] = [Vector2i(5, 4), Vector2i(6, 5), Vector2i(5, 6)]
	_expect(ghost._next_cell(rules, danger) == Vector2i(-1, -1), "no ordinary reversal through occupied neck")
	var corner: Array[Vector2i] = [Vector2i(5, 5), Vector2i(4, 5), Vector2i(4, 6)]
	ghost.reset()
	ghost.start(corner, 8.0, 0.12)
	rules.food = Vector2i(4, 6)
	ghost.advance(0.12, rules, [])
	_expect(ghost.cells[0] == Vector2i(5, 6), "vacating tail remains accessible in next safe route")


func test_unreachable_food_has_safe_continuation() -> void:
	var rules = _rules()
	rules.food = Vector2i(10, 5)
	var ghost = _ghost()
	var danger: Array[Vector2i] = [rules.food, Vector2i(5, 4)]
	ghost.advance(0.12, rules, danger)
	_expect(ghost.active and ghost.cells[0] == Vector2i(6, 5), "unreachable target uses safe forward continuation")


func test_no_safe_move_waits_without_expensive_retry() -> void:
	var rules = _rules()
	var ghost = _ghost()
	var danger: Array[Vector2i] = [Vector2i(5, 4), Vector2i(6, 5), Vector2i(5, 6)]
	var before: Array[Vector2i] = ghost.cells.duplicate()
	ghost.advance(1.0, rules, danger)
	_expect(ghost.active and ghost.cells == before and ghost.searches <= 2 and ghost.remaining == 7.0, "surrounded helper waits safely with bounded work while lifetime passes")


func test_all_body_segments_can_be_destroyed() -> void:
	for index in range(3):
		var ghost = _ghost()
		var danger: Array[Vector2i] = [ghost.cells[index]]
		_expect(ghost.check_contact(danger) and not ghost.active and ghost.remaining == 0.0, "every segment contact destroys helper immediately")
		_expect(not ghost.check_contact(danger), "ended helper cannot be destroyed repeatedly")


func test_helper_and_player_never_block_each_other() -> void:
	var rules = _rules()
	var ghost = _ghost()
	rules.snake.cells.assign(ghost.cells)
	var original: Array[Vector2i] = rules.snake.cells.duplicate()
	ghost.advance(0.12, rules, [])
	_expect(ghost.active and rules.snake.cells == original and rules.phase == Rules.Phase.RUNNING, "ghost passes player without modifying player body or phase")


func test_three_durations_and_speed_boost() -> void:
	for level in range(3):
		var duration: float = [8.0, 12.0, 18.0][level]
		var speed: float = 1.25 if level == 2 else 1.0
		var ghost = _ghost(duration, speed)
		_expect(ghost.remaining == duration and is_equal_approx(ghost.step_seconds, 0.12 / speed), "requested lifetime and speed")
		ghost.advance(ghost.step_seconds, _rules(), [])
		_expect(ghost.cells[0] == Vector2i(6, 5), "boost changes interval without skipping cells")


func test_lifetime_and_fade_end_exactly() -> void:
	var rules = _rules()
	var ghost = _ghost(0.24)
	ghost.advance(0.239, rules, [])
	_expect(ghost.active, "helper stays active until exact end")
	ghost.advance(0.001, rules, [])
	_expect(not ghost.active and ghost.fade == Ghost.FADE_SECONDS, "end starts a bounded dissolve")
	ghost.advance(Ghost.FADE_SECONDS, rules, [])
	_expect(ghost.fade == 0.0, "dissolve clears after finite time")


func test_pause_and_invalid_time_preserve_state() -> void:
	var ghost = _ghost()
	var before: Dictionary = ghost.snapshot()
	for seconds in [0.0, -1.0, INF, NAN]: ghost.advance(seconds, _rules(), [])
	_expect(ghost.snapshot() == before, "no advance or invalid gameplay deltas cannot change timer, body, or pathfinding")


func test_render_snapshot_preserves_previous_pose_and_progress() -> void:
	var ghost = _ghost()
	var rules = _rules()
	ghost.advance(0.12, rules, [])
	ghost.advance(0.06, rules, [])
	var data: Dictionary = ghost.snapshot()
	_expect(data.previous[0] == Vector2i(5, 5) and data.cells[0] == Vector2i(6, 5) and is_equal_approx(data.progress, 0.5), "previous/current raster cells support fluid half-step rendering")
	data.cells[0] = Vector2i(99, 99)
	_expect(ghost.cells[0] == Vector2i(6, 5), "render snapshot cannot mutate authoritative helper")


func test_real_normal_and_golden_food_rewards_without_growth() -> void:
	for golden in [false, true]:
		var rules = _rules()
		var ghost = _ghost()
		rules.food = Vector2i(6, 5)
		rules.food_golden = golden
		var length: int = rules.snake.cells.size()
		var generation: int = rules.food_generation
		var reached: Array[Dictionary] = ghost.advance(0.12, rules, [])
		_expect(reached == [{"cell": Vector2i(6, 5), "generation": generation}], "helper reports real food generation at arrival once")
		var value: int = rules.collect_ghost_food(reached[0].cell, reached[0].generation)
		_expect(value == (5 if golden else 1) and rules.score == 1 and rules._pending_growth == 0, "same real-food value and one score with no growth debt")
		_expect(rules.snake.cells.size() == length and ghost.cells.size() == 3 and rules.food != Vector2i(-1, -1), "both bodies keep length, existing food spawn runs")


func test_magnet_reserved_food_is_never_claimed() -> void:
	var rules = _rules()
	var ghost = _ghost()
	rules.food = Vector2i(6, 5)
	var claimed: Dictionary = rules.claim_food()
	_expect(not claimed.is_empty(), "magnet atomically reserves real apple")
	_expect(ghost.advance(0.12, rules, []).is_empty() and rules.collect_ghost_food(Vector2i(6, 5), rules.food_generation) == 0, "ghost cannot duplicate magnet reservation")
	_expect(rules.collect_claimed_food() == 1 and rules.collect_claimed_food() == 0 and rules.score == 1, "magnet still gets exactly one eventual reward")


func test_fake_apple_cannot_be_targeted_or_rewarded() -> void:
	var rules = _rules()
	rules.food = Vector2i(-1, -1)
	var ghost = _ghost()
	var fake_cell := Vector2i(6, 5)
	_expect(ghost.advance(0.12, rules, []).is_empty(), "moving over a non-real apple cell reports no real-food collection")
	_expect(rules.collect_ghost_food(fake_cell, rules.food_generation) == 0 and rules.score == 0, "fake/absent apple has no currency reward")


func test_same_food_contact_cannot_reward_twice() -> void:
	# A constrained board makes immediate respawn on the old helper cell
	# deterministic, exposing repeat-signal rewards without relying on RNG luck.
	var rules = Rules.new(4, 4, 113)
	rules.start_round()
	var body: Array[Vector2i] = [Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1),
		Vector2i(2, 1), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	rules.snake.cells.assign(body)
	rules.food = Vector2i(3, 3)
	var generation: int = rules.food_generation
	var value: int = rules.collect_ghost_food(Vector2i(3, 3), generation)
	_expect(value == 1, "first real contact earns one reward")
	_expect(rules.collect_ghost_food(Vector2i(3, 3), generation) == 0 and rules.score == 1, "repeated old-cell contact cannot reward the removed apple twice")


func test_stale_generation_cannot_claim_new_apple_at_same_cell() -> void:
	var rules = _rules()
	var cell := Vector2i(6, 5)
	rules.food = cell
	var old_generation: int = rules.food_generation
	_expect(rules.collect_ghost_food(cell, old_generation) == 1, "original generation is harvested")
	var candidates: Array[Vector2i] = [cell]
	rules.place_food(candidates, true)
	var new_generation: int = rules.food_generation
	_expect(new_generation > old_generation, "new real food owns a new monotonic generation")
	_expect(rules.collect_ghost_food(cell, old_generation) == 0 and rules.score == 1, "old collision token cannot steal a new apple at same coordinates")
	_expect(rules.collect_ghost_food(cell, new_generation) == 1 and rules.score == 2, "new apple remains collectable exactly once with its own token")


func test_reset_cleans_all_transient_state() -> void:
	var ghost = _ghost()
	ghost.advance(0.12, _rules(), [])
	ghost.end()
	ghost.reset()
	_expect(not ghost.active and ghost.cells.is_empty() and ghost.previous.is_empty() and ghost.remaining == 0.0 and ghost.fade == 0.0 and ghost.searches == 0, "round/run cleanup leaves no helper or timer")
