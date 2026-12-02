extends RefCounted
## Regression fixtures for four independently reproduced greedy deadlocks and
## finite-DFS enclosures. Recovery is observed through public actor snapshots.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Worm = preload("res://scripts/enemies/machine_worm_boss.gd")
const Balance = preload("res://scripts/enemies/boss_balance.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for case_name in [
		"test_folded_spawn_beside_vertical_snake",
		"test_back_out_of_blocked_corner_during_laser_warning",
		"test_upper_right_wall_remains_mobile_for_sixty_seconds",
		"test_lower_left_self_body_deadlock_does_not_persist",
		"test_upper_wall_corner_has_a_route_or_safe_recovery",
		"test_lower_right_edge_does_not_stall_after_eight_seconds",
		"test_wall_and_body_routes_keep_all_seven_real_hulls_inside",
		"test_blocked_original_path_triggers_visible_harmless_retreat",
		"test_recovery_clears_attacks_before_repositioning",
		"test_recovery_waits_when_the_complete_board_has_no_safe_spawn",
		"test_recovery_reappears_only_after_a_full_spawn_warning",
		"test_recovery_spawn_rechecks_all_player_segments",
		"test_closing_a_small_ring_is_not_a_real_escape",
		"test_boundary_pocket_with_a_circling_snake_is_rejected",
		"test_announced_step_rechecks_a_newly_closed_last_exit",
		"test_pending_laser_and_block_are_in_the_same_escape_test",
		"test_long_snake_fifo_and_tail_are_not_changed_by_route_planning",
		"test_finish_and_clear_discard_recovery_and_future_routes",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Worm navigation / %s: %s" % [_case_name, detail])


func _rules(target: Vector2i = Vector2i(12, 10)):
	var rules = Rules.new(24, 20, 2799)
	rules.start_round()
	rules.snake.cells.assign([target, target - Vector2i.RIGHT, target - Vector2i.RIGHT * 2])
	rules.food = Vector2i(2, 2) if target == Vector2i(22, 17) else Vector2i(21, 17)
	return rules


func _actor(rules):
	var actor = Worm.new(2799)
	actor.start(rules)
	actor.begin_fight(rules)
	return actor


func _stuck_path() -> Array[Vector2i]:
	# The original actor parked here at 13.75s for a stationary player at (22,2).
	return [Vector2i(20, 16), Vector2i(20, 17), Vector2i(21, 17), Vector2i(21, 16),
		Vector2i(21, 15), Vector2i(21, 14), Vector2i(21, 13), Vector2i(21, 12),
		Vector2i(21, 11), Vector2i(21, 10), Vector2i(21, 9), Vector2i(21, 8),
		Vector2i(21, 7), Vector2i(21, 6), Vector2i(21, 5), Vector2i(21, 4),
		Vector2i(21, 3), Vector2i(20, 3), Vector2i(19, 3)]


func _install(actor, path: Array[Vector2i], direction: Vector2i) -> void:
	actor.head_path = path.duplicate()
	actor.segments = actor._segments_for_path(path)
	actor.previous_segments = actor.segments.duplicate(true)
	actor.next_segments = actor.segments.duplicate(true)
	actor._next_head_path = path.duplicate()
	actor.cell = path[0]
	actor.next_cell = actor.cell
	actor.heading = direction
	actor.phase = "active"
	actor.attacks.clear()
	actor._move_left = 0.01
	actor._laser_left = 1000000.0
	actor._block_left = 1000000.0


func _enter_recovery(actor, rules) -> bool:
	for unused in range(60):
		actor._laser_left = 1000000.0
		actor._block_left = 1000000.0
		actor.advance_time(0.025, rules)
		if actor.phase == "retreating":
			return true
	return false


func _mobility(target: Vector2i) -> void:
	var rules = _rules(target)
	var actor = _actor(rules)
	var time: float = 0.0
	var moves: int = 0
	var last_move_at: float = 0.0
	var active_still: float = 0.0
	var max_active_still: float = 0.0
	var ticks: int = 0
	while time < 60.0 - 0.000001 and ticks < 12000:
		# Isolate navigation; normal attack integration has separate suites.
		actor._laser_left = 1000000.0
		actor._block_left = 1000000.0
		var before: Dictionary = actor.snapshot()
		var old_path: Array = actor.head_path.duplicate()
		var delta: float = minf(0.05, 60.0 - time)
		if actor.phase_left > 0.000001:
			delta = minf(delta, actor.phase_left)
		var event: Dictionary = actor.advance_time(delta, rules)
		time += delta
		ticks += 1
		var after: Dictionary = actor.snapshot()
		_expect(not event.lethal, "Navigation cannot spawn or plan beneath the unchanged player fixture.")
		var head_turned: bool = int(after.get("head_turn_count", 0)) > int(before.get("head_turn_count", 0))
		if head_turned:
			# A head turn swaps the leading end in place (a regular step may
			# precede it within the same tick). Collision invariance of the turn
			# itself is asserted in test_worm_stuck.gd.
			moves += 1
			last_move_at = time
			active_still = 0.0
		elif before.phase == "active" and after.phase == "active" and before.cell != after.cell:
			moves += 1
			last_move_at = time
			active_still = 0.0
			var difference: Vector2i = after.cell - before.cell
			_expect(absi(difference.x) + absi(difference.y) == 1, "An ordinary move stays one cardinal cell instead of silently teleporting.")
			_expect(after.cell == before.next_cell, "An actual arrival always follows its previously announced target.")
			for index in range(1, actor.head_path.size()):
				_expect(actor.head_path[index] == old_path[index - 1], "The seven parts retain the actual one-cell head history.")
		elif after.phase == "active":
			active_still += delta
			max_active_still = maxf(max_active_still, active_still)
		else:
			active_still = 0.0
		for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells"]:
			for spot: Vector2i in after[key]:
				_expect(rules.board.contains(spot), "Every actual, planned and recovery hull cell remains inside 24 by 20.")
		if not actor.head_path.is_empty():
			_expect(actor._path_geometry_is_valid(actor.head_path, rules), "The full moving seven-part path never folds through nonadjacent body sections.")
	_expect(time >= 59.999 and ticks < 12000, "The controlled navigation fixture covers the complete sixty active seconds.")
	_expect(moves >= 40 and last_move_at >= 55.0, "Wall and self-body pressure cannot leave the boss permanently parked for the rest of the fight.")
	_expect(max_active_still < 2.0, "A stalled active body must find a route or enter visible recovery promptly.")


func test_upper_right_wall_remains_mobile_for_sixty_seconds() -> void:
	_mobility(Vector2i(22, 2))


func test_lower_left_self_body_deadlock_does_not_persist() -> void:
	_mobility(Vector2i(2, 17))


func test_upper_wall_corner_has_a_route_or_safe_recovery() -> void:
	_mobility(Vector2i(12, 2))


func test_lower_right_edge_does_not_stall_after_eight_seconds() -> void:
	_mobility(Vector2i(22, 17))


func test_wall_and_body_routes_keep_all_seven_real_hulls_inside() -> void:
	_mobility(Vector2i(12, 10))


func test_blocked_original_path_triggers_visible_harmless_retreat() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	_expect(actor._path_geometry_is_valid(actor.head_path, rules), "The old deadlock fixture is a legal full-size body, not malformed state.")
	_expect(_enter_recovery(actor, rules), "A genuine no-exit body configuration must trigger bounded recovery.")
	var state: Dictionary = actor.snapshot()
	_expect(bool(state.get("recovery_active", false)) and state.phase == "finished"
		and state.get("navigation_state") == "retreating", "Recovery exposes the existing visible closing pose and an explicit navigation state.")
	_expect(not state.body_lethal and state.danger_cells.is_empty(), "The withdrawing body becomes harmless before any repositioning.")


func test_recovery_clears_attacks_before_repositioning() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	actor.attacks.append({"id": 909, "kind": "boss_laser", "cells": [Vector2i(8, 5)], "phase": "active",
		"remaining": 10.0, "duration": 10.0, "warning_duration": 1.25, "origin": Vector2i(3, 3), "axis": Vector2i.RIGHT})
	_expect(_enter_recovery(actor, rules), "The blocked actor enters recovery even when another hazard exists.")
	_expect(actor.attacks.is_empty() and actor.danger_cells().is_empty(), "All active/warned attacks end immediately when the body withdraws.")
	var state: Dictionary = actor.snapshot()
	_expect(float(state.get("finish_progress", -1.0)) >= 0.0 and float(state.get("finish_progress", 2.0)) <= 1.0, "The retreat has bounded visual progress instead of an unannounced jump.")


func test_recovery_waits_when_the_complete_board_has_no_safe_spawn() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	_expect(_enter_recovery(actor, rules), "The fixture first reaches the real recovery state.")
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	for unused in range(16):
		var event: Dictionary = actor.advance_time(0.5, rules)
		_expect(not event.lethal and actor.danger_cells().is_empty(), "A crowded recovery never teleports a lethal section onto any player segment.")
	_expect(actor.phase == "waiting" and actor.reserved_cells().is_empty(), "No complete legal spawn means waiting with no hidden reservations.")


func test_recovery_reappears_only_after_a_full_spawn_warning() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	_expect(_enter_recovery(actor, rules), "The blocked fixture reaches recovery.")
	var warned: bool = false
	for unused in range(120):
		actor.advance_time(0.025, rules)
		if actor.phase == "spawn_warning":
			warned = true
			break
	_expect(warned and is_equal_approx(actor._spawn_left, Balance.SPAWN_WARNING_SECONDS), "Repositioning always begins a fresh full-length spawn warning.")
	if not warned:
		return
	_expect(not actor.body_is_lethal() and actor.danger_cells().is_empty(), "A warned recovered body stays harmless until activation.")
	actor.advance_time(Balance.SPAWN_WARNING_SECONDS - 0.01, rules)
	_expect(actor.phase == "spawn_warning", "Recovery cannot skip the final part of its warning.")
	actor.advance_time(0.01, rules)
	_expect(actor.phase == "active" and actor.body_is_lethal(), "A still-safe complete recovered body becomes active only at the warning deadline.")


func test_recovery_spawn_rechecks_all_player_segments() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	_expect(_enter_recovery(actor, rules), "The fixture must first enter recovery.")
	for unused in range(120):
		actor.advance_time(0.025, rules)
		if actor.phase == "spawn_warning":
			break
	_expect(actor.phase == "spawn_warning" and actor.segments.size() == 7, "A recovered warning covers the complete intended body.")
	if actor.segments.is_empty():
		return
	var corner: Vector2i = actor.segments[6].cell + Vector2i(2, 2)
	rules.snake.cells.append(corner)
	var event: Dictionary = actor.advance_time(Balance.SPAWN_WARNING_SECONDS, rules)
	_expect(not event.lethal and not actor.danger_cells().has(corner), "A tail corner occupied after the recovery warning cancels the spawn instead of killing the player.")


func test_closing_a_small_ring_is_not_a_real_escape() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.snake.cells.assign([Vector2i(5, 5), Vector2i(4, 5), Vector2i(4, 6)])
	rules.snake.direction = Vector2i.RIGHT
	var gate := Vector2i(7, 5)
	for y in range(3, 8):
		for x in range(3, 8):
			var spot := Vector2i(x, y)
			if (x in [3, 7] or y in [3, 7]) and spot != gate:
				actor.external_danger.append(spot)
	_expect(actor._safe_new_hazard([], rules), "The nine-cell chamber is navigable while its real exit reaches the outside.")
	_expect(not actor._safe_new_hazard([gate], rules), "A finite DFS can circle in nine cells, but closing its only gate is still an unacceptable complete enclosure.")


func test_boundary_pocket_with_a_circling_snake_is_rejected() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.snake.cells.assign([Vector2i(22, 3), Vector2i(22, 2), Vector2i(23, 2)])
	rules.snake.direction = Vector2i.DOWN
	for y in range(1, 6):
		if y != 3:
			actor.external_danger.append(Vector2i(21, y))
	for x in [22, 23]:
		for y in [1, 5]:
			actor.external_danger.append(Vector2i(x, y))
	_expect(actor._safe_new_hazard([], rules), "The board-edge pocket keeps one actual exit before closure.")
	_expect(not actor._safe_new_hazard([Vector2i(21, 3)], rules), "The board edge plus hazards cannot be treated as a permanent six-cell escape loop.")


func test_announced_step_rechecks_a_newly_closed_last_exit() -> void:
	var rules = _rules()
	rules.food = Vector2i(2, 17)
	rules.snake.cells.assign([Vector2i(22, 3), Vector2i(22, 2), Vector2i(23, 2)])
	rules.snake.direction = Vector2i.DOWN
	var actor = _actor(rules)
	var path: Array[Vector2i] = []
	for x in range(18, -1, -1):
		path.append(Vector2i(x, 2))
	_install(actor, path, Vector2i.RIGHT)
	actor._plan_step(rules)
	var before: Vector2i = actor.cell
	var planned: Vector2i = actor.next_cell
	_expect(planned == Vector2i(19, 2), "The open initial position has a real announced chase step toward the right edge.")
	for y in range(1, 6):
		if y != 3:
			actor.external_danger.append(Vector2i(21, y))
	for x in [22, 23]:
		for y in [1, 5]:
			actor.external_danger.append(Vector2i(x, y))
	actor._commit_step(rules)
	_expect(actor.cell != planned and (actor.cell == before or actor.phase in ["retreating", "waiting"]),
		"Arrival revalidates the changed combination and declines the step that would close the last exit.")


func test_pending_laser_and_block_are_in_the_same_escape_test() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.request_turn(Vector2i.UP)
	var forced: Vector2i = rules.snake.head + Vector2i.UP
	actor.attacks.append({"id": 910, "kind": "boss_laser", "cells": [forced], "phase": "warning",
		"remaining": 1.25, "duration": 0.5, "warning_duration": 1.25, "origin": Vector2i(3, 3), "axis": Vector2i.RIGHT})
	_expect(not actor._safe_new_hazard([Vector2i(8, 5)], rules), "A pending beam, proposed block, current and next full body all share one FIFO-aware escape check.")
	_expect(rules.queued_turns() == [Vector2i.UP], "Combining movement and attacks never consumes the accepted turn.")


func test_long_snake_fifo_and_tail_are_not_changed_by_route_planning() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.snake.cells.assign([Vector2i(12, 10), Vector2i(11, 10), Vector2i(10, 10)])
	for x in range(9, -1, -1):
		rules.snake.cells.append(Vector2i(x, 10))
	for x in range(24):
		rules.snake.cells.append(Vector2i(x, 11))
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.RIGHT)
	var cells: Array = rules.snake.cells.duplicate()
	var queue: Array = rules.queued_turns()
	actor._plan_step(rules)
	actor._safe_new_hazard([], rules)
	_expect(rules.snake.cells == cells and rules.queued_turns() == queue and rules.score == 0, "Body-aware pathfinding and flood/DFS safety remain read-only for the live long Snake, input and apples.")


func test_finish_and_clear_discard_recovery_and_future_routes() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_install(actor, _stuck_path(), Vector2i.UP)
	_expect(_enter_recovery(actor, rules), "The fixture first reaches the actual recovery state.")
	actor.finish()
	var state: Dictionary = actor.snapshot()
	_expect(state.phase == "finished" and not bool(state.get("recovery_active", false)) and actor.attacks.is_empty()
		and actor.danger_cells().is_empty() and actor.reserved_cells().is_empty(), "Round completion supersedes recovery and releases every hazard and future spawn.")
	actor.advance_time(100.0, rules)
	_expect(actor.snapshot() == state, "A completed recovery cannot later respawn a boss into an intermission.")
	actor.clear()
	_expect(actor.snapshot().body_cells.is_empty() and not bool(actor.snapshot().get("recovery_active", false)), "Full reset removes the old route and recovery flag.")


func test_folded_spawn_beside_vertical_snake() -> void:
	var rules = Rules.new(40, 20, 27)
	rules.start_round()
	rules.snake.cells.clear()
	for y in range(20): rules.snake.cells.append(Vector2i(20, y))
	rules.snake.direction = Vector2i.RIGHT
	for tier in ["hard", "extreme"]:
		var worm = Worm.new(27)
		worm.configure_difficulty(tier)
		worm.start(rules)
		_expect(worm.phase == "intro", "A free room beside the snake supports a folded spawn.")
		_expect(worm._spawn_path_is_safe(worm.head_path, rules), "All folded hulls are safe.")


func test_back_out_of_blocked_corner_during_laser_warning() -> void:
	var rules = Rules.new(40, 20, 28)
	rules.start_round()
	for tier in ["hard", "extreme"]:
		var worm = Worm.new(28)
		worm.configure_difficulty(tier)
		worm.start(rules)
		worm.begin_fight(rules)
		var path: Array[Vector2i] = []
		var length: int = 1 + (worm.segment_count - 1) * Balance.SEGMENT_PATH_SPACING
		for x in range(length): path.append(Vector2i(36 - x, 0))
		_expect(worm._accept_spawn(path, rules), "Corner fixture has valid continuous hulls.")
		worm.phase = "active"
		worm.set_round_elapsed_seconds(42)
		worm.external_reserved.assign([Vector2i(39, 4)])
		var laser_cells: Array[Vector2i] = [rules.snake.head]
		worm._add_attack("boss_laser", laser_cells, worm.cell, Vector2i.LEFT, 0.05, 0.5)
		worm._plan_step(rules)
		_expect(worm.next_cell == Vector2i(35, 0), "Back up one cell with the tail leading.")
		worm.advance_time(worm._move_seconds, rules)
		_expect(worm.cell == Vector2i(35, 0) and worm.phase == "active", "Occupied laser did not hold movement.")
		_expect(worm._path_geometry_is_valid(worm.head_path, rules), "All reversed hulls fit the board.")
