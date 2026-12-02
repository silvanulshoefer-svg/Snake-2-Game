extends RefCounted
## Machine worm deadlock regressions on the real 40x20 board with seven 4x4
## parts and a five-cell player. Each scenario is one short deterministic run.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Worm = preload("res://scripts/enemies/machine_worm_boss.gd")
const Balance = preload("res://scripts/enemies/boss_balance.gd")
const AbilityStatus = preload("res://scripts/enemies/enemy_ability_status.gd")
const Art = preload("res://scripts/presentation/machine_worm_art.gd")
const ComicAssets = preload("res://scripts/presentation/boss_comic_assets.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

# Reproduced with seed 3, stationary player at (34,16), Normal, t=55.1 s:
# the head is coiled into the lower-right corner and the worm's own 2x2 block
# lies beside the hull, so every forward and every backing pose is rejected.
const COILED_PATH: Array[Vector2i] = [Vector2i(36, 16), Vector2i(35, 16), Vector2i(35, 15),
	Vector2i(36, 15), Vector2i(36, 14), Vector2i(36, 13), Vector2i(36, 12), Vector2i(35, 12),
	Vector2i(34, 12), Vector2i(33, 12), Vector2i(33, 11), Vector2i(33, 10), Vector2i(32, 10),
	Vector2i(31, 10), Vector2i(30, 10), Vector2i(29, 10), Vector2i(28, 10), Vector2i(27, 10),
	Vector2i(26, 10), Vector2i(25, 10), Vector2i(24, 10), Vector2i(23, 10), Vector2i(22, 10),
	Vector2i(21, 10), Vector2i(20, 10)]
const OWN_BLOCK: Array[Vector2i] = [Vector2i(34, 18), Vector2i(35, 18), Vector2i(34, 19), Vector2i(35, 19)]

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for case_name in [
		"test_coiled_corner_with_own_block_does_not_freeze",
		"test_head_turn_swaps_ends_without_moving_collision_cells",
		"test_moves_again_after_stun",
		"test_normal_sixty_seconds_without_standstill",
		"test_extreme_sixty_seconds_without_standstill",
		"test_extreme_wall_hugging_player_does_not_pin_worm",
		"test_easy_edge_lane_hitbox_is_drawn",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Worm stuck / %s: %s" % [_case_name, detail])


func _rules(head: Vector2i, seed_value: int = 3):
	var rules = Rules.new(40, 20, seed_value)
	rules.start_round()
	var cells: Array[Vector2i] = []
	for index in range(5):
		cells.append(head + Vector2i.LEFT * index)
	rules.snake.cells.assign(cells)
	rules.snake.direction = Vector2i.RIGHT
	rules.food = Vector2i(17, 0)
	return rules


func _install(worm, path: Array[Vector2i]) -> void:
	worm.head_path = path.duplicate()
	worm.segments = worm._segments_for_path(path)
	worm.previous_segments = worm.segments.duplicate(true)
	worm.next_segments = worm.segments.duplicate(true)
	worm._next_head_path = path.duplicate()
	worm.cell = path[0]
	worm.next_cell = worm.cell
	worm.heading = path[0] - path[1]
	worm._route.clear()
	worm._recent_heads.assign([path[0]])


func _coiled_worm(rules, tier: String = "normal"):
	var worm = Worm.new(3)
	worm.configure_difficulty(tier)
	worm.start(rules)
	worm.begin_fight(rules)
	_install(worm, COILED_PATH)
	worm.phase = "active"
	worm.attacks.assign([{"id": 900, "kind": "boss_block", "cells": OWN_BLOCK.duplicate(),
		"origin": Vector2i(37, 17), "axis": Vector2i.ZERO, "phase": "active", "remaining": 1.9,
		"duration": Balance.BLOCK_ACTIVE_SECONDS, "warning_duration": Balance.BLOCK_WARNING_SECONDS}])
	worm._laser_left = 1000000.0
	worm._block_left = 1000000.0
	worm._move_left = 0.0001
	return worm


func _hull(worm) -> Dictionary:
	var result := {}
	for spot: Vector2i in worm._cells_for_segments(worm.segments):
		result[spot] = true
	return result


func test_coiled_corner_with_own_block_does_not_freeze() -> void:
	var rules = _rules(Vector2i(34, 16))
	var worm = _coiled_worm(rules)
	_expect(worm._path_geometry_is_valid(worm.head_path, rules), "Fixture is a legal seven-part pose.")
	# Cause: backing and turning both shift every part one path index, so the
	# rear-most part at (35,16) would overlap the adjacent own block. With
	# that block present no legal move exists at all.
	var any_move := false
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		any_move = any_move or not worm._candidate_path(direction, rules).is_empty() or not worm._backing_path(direction, rules).is_empty()
	_expect(not any_move, "Reproduction: the adjacent own block leaves no legal move.")
	# Fix at the source: the block planner keeps a free ring around the hull
	# and the announced next pose, so this block can no longer be created.
	worm.attacks.clear()
	var hull := _hull(worm)
	for attempt in range(200):
		worm.attacks.clear()
		worm._random.seed = attempt
		if worm._plan_blocks(rules):
			for spot: Vector2i in worm.attacks[0].cells:
				for dy in range(-Balance.BLOCK_BODY_CLEARANCE, Balance.BLOCK_BODY_CLEARANCE + 1):
					for dx in range(-Balance.BLOCK_BODY_CLEARANCE, Balance.BLOCK_BODY_CLEARANCE + 1):
						_expect(not hull.has(spot + Vector2i(dx, dy)), "Own block %s touches the hull." % spot)
	_expect(not worm._attack_cells_available(OWN_BLOCK, rules, Balance.BLOCK_BODY_CLEARANCE), "The reproduced block position is rejected.")
	worm.attacks.clear()
	var start_hull := _hull(worm)
	var elapsed := 0.0
	var moved_at := -1.0
	while elapsed < 1.0:
		var step: float = minf(0.02, maxf(0.000001, worm.phase_left))
		var before := _hull(worm)
		worm.advance_time(step, rules, true)
		elapsed += step
		var after := _hull(worm)
		for spot: Vector2i in after:
			_expect(rules.board.contains(spot), "Whole hull stays inside the board.")
			_expect(not rules.snake.cells.has(spot), "The body never enters the player snake.")
		if moved_at < 0.0 and (after != start_hull or worm.head_path[0] != COILED_PATH[0]):
			moved_at = elapsed
	_expect(moved_at >= 0.0, "The coiled worm must leave the deadlock within one second (it stayed parked).")


func test_head_turn_swaps_ends_without_moving_collision_cells() -> void:
	var rules = _rules(Vector2i(34, 16))
	var worm = _coiled_worm(rules)
	worm.attacks.clear()
	var before := _hull(worm)
	var old_tail: Vector2i = COILED_PATH[-1]
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		_expect(worm._candidate_path(direction, rules).is_empty(), "The coiled head has no forward move.")
	_expect(worm._try_head_turn(rules), "The coiled worm can turn its head in place.")
	_expect(_hull(worm) == before, "The head turn keeps every collision cell unchanged.")
	_expect(worm.cell == old_tail and worm.head_path[0] == old_tail, "The former tail becomes the head.")
	var state: Dictionary = worm.snapshot()
	_expect(bool(state.get("head_turn_active", false)), "The snapshot exposes the running head-turn animation.")
	var cells_during: Dictionary = _hull(worm)
	worm.advance_time(Balance.HEAD_TURN_SECONDS * 0.5, rules, true)
	_expect(_hull(worm) == cells_during, "The animation does not shift collision cells.")
	var progress: float = float(worm.snapshot().get("head_turn_progress", 0.0))
	_expect(progress > 0.3 and progress < 0.7, "Progress advances during the turn.")
	var elapsed := 0.0
	while elapsed < Balance.HEAD_TURN_SECONDS + 1.0 and worm.cell == old_tail:
		worm.advance_time(0.02, rules, true)
		elapsed += 0.02
	_expect(worm.cell != old_tail, "After the turn the worm drives on from its new head.")
	_expect(not bool(worm.snapshot().get("head_turn_active", true)), "The animation ends.")


func test_moves_again_after_stun() -> void:
	var rules = _rules(Vector2i(6, 3), 11)
	var worm = Worm.new(11)
	worm.configure_difficulty("normal")
	var status = AbilityStatus.new()
	worm.ability_status = status
	worm.start(rules)
	worm.begin_fight(rules)
	var guard := 0
	while worm.phase != "active" and guard < 400:
		worm.advance_time(0.02, rules, true)
		guard += 1
	_expect(worm.phase == "active", "Fixture reaches the active fight.")
	worm._laser_left = 1000000.0
	worm._block_left = 1000000.0
	status.apply(worm, "stun", 1.0)
	var parked: Vector2i = worm.cell
	var stunned := 0.0
	while stunned < 1.0:
		var factor: float = status.factor(worm, true)
		worm.advance_ability_time(0.02 * factor, 0.02, rules, true, 0.02)
		status.advance(0.02)
		stunned += 0.02
	_expect(worm.cell == parked, "A stunned worm stays in place.")
	var after := 0.0
	var moves := 0
	var last: Vector2i = worm.cell
	while after < 2.0:
		worm.advance_ability_time(0.02 * status.factor(worm, true), 0.02, rules, true, 0.02)
		status.advance(0.02)
		after += 0.02
		if worm.cell != last:
			moves += 1
			last = worm.cell
	_expect(moves >= 4, "After the stun the worm keeps moving (moves=%d)." % moves)
	_expect(worm._failed_steps < Balance.STUCK_FAILED_STEPS, "The stun leaves no stuck state behind.")


func _mobility(tier: String, start: Vector2i, seed_value: int) -> void:
	var rules = _rules(start, seed_value)
	var worm = Worm.new(seed_value)
	worm.configure_difficulty(tier)
	worm.set_player_step_seconds({"normal": 0.12, "extreme": 0.07}[tier])
	worm.start(rules)
	worm.begin_fight(rules)
	var t := 0.0
	var still := 0.0
	var max_still := 0.0
	var moves := 0
	var max_ms := 0.0
	while t < 60.0:
		var step: float = minf(0.02, maxf(0.000001, worm.phase_left))
		var before := _hull(worm)
		var own_attacks := {}
		for attack in worm.attacks:
			for spot: Vector2i in attack.cells: own_attacks[spot] = true
		var previous: Vector2i = worm.cell
		var started := Time.get_ticks_usec()
		worm.advance_time(step, rules, true)
		max_ms = maxf(max_ms, (Time.get_ticks_usec() - started) / 1000.0)
		t += step
		if worm.phase != "active":
			still = 0.0
			continue
		if worm.cell != previous:
			moves += 1
			still = 0.0
			_expect(worm._path_geometry_is_valid(worm.head_path, rules), "Legal full body after every move.")
			for spot: Vector2i in _hull(worm):
				if not before.has(spot):
					_expect(not own_attacks.has(spot), "No move enters own warning or laser cells.")
					_expect(not rules.snake.cells.has(spot), "No move enters the player.")
		elif not bool(worm.snapshot().get("head_turn_active", false)):
			still += step
			max_still = maxf(max_still, still)
	_expect(moves >= 150, "%s keeps chasing for the whole fight (moves=%d)." % [tier, moves])
	_expect(max_still < 1.5, "%s never stands still for 1.5 s (max %.2f s)." % [tier, max_still])
	print("WORM-STUCK %s start=%s moves=%d max_still=%.2f max_tick_ms=%.1f turns=%d" % [tier, start, moves, max_still, max_ms, int(worm.snapshot().get("head_turn_count", 0))])


func test_normal_sixty_seconds_without_standstill() -> void:
	_mobility("normal", Vector2i(34, 16), 3)


func test_extreme_sixty_seconds_without_standstill() -> void:
	_mobility("extreme", Vector2i(6, 3), 3)


func _ring() -> Array[Vector2i]:
	var ring: Array[Vector2i] = []
	for x in range(40): ring.append(Vector2i(x, 0))
	for y in range(1, 20): ring.append(Vector2i(39, y))
	for x in range(38, -1, -1): ring.append(Vector2i(x, 19))
	for y in range(18, 0, -1): ring.append(Vector2i(0, y))
	return ring


# Committed build (d6ad179) reproduction: Extrem, seed 3, 15-cell player
# running clockwise along the wall from (30,19). The worm ping-ponged
# between two head cells at the wall (24-move window with 2 unique cells).
func test_extreme_wall_hugging_player_does_not_pin_worm() -> void:
	var rules = Rules.new(40, 20, 3)
	rules.start_round()
	var ring := _ring()
	var at: int = ring.find(Vector2i(30, 19))
	var cells: Array[Vector2i] = []
	for index in range(15): cells.append(ring[posmod(at - index, ring.size())])
	rules.snake.cells.assign(cells)
	rules.snake.direction = Vector2i.LEFT
	var worm = Worm.new(3)
	worm.configure_difficulty("extreme")
	worm.set_player_step_seconds(0.07)
	worm.start(rules)
	worm.begin_fight(rules)
	var t := 0.0
	var clock := 0.0
	var still := 0.0
	var max_still := 0.0
	var history: Array[Vector2i] = []
	var min_unique := 999
	while t < 25.0 and rules.phase != Rules.Phase.GAME_OVER:
		var step: float = minf(0.02, maxf(0.000001, worm.phase_left))
		var before: Vector2i = worm.cell
		worm.advance_time(step, rules, true)
		t += step
		clock += step
		if clock >= 0.07:
			clock -= 0.07
			_hug_wall(rules, worm)
		if worm.phase != "active":
			continue
		if worm.cell != before:
			still = 0.0
			history.append(worm.cell)
			if history.size() > 24: history.pop_front()
			if history.size() == 24:
				var unique := {}
				for spot in history: unique[spot] = true
				min_unique = mini(min_unique, unique.size())
		elif not bool(worm.snapshot().get("head_turn_active", false)):
			still += step
			max_still = maxf(max_still, still)
	_expect(t > 10.0, "Fixture keeps the player alive long enough (%.1f s)." % t)
	_expect(min_unique > 6, "The worm leaves the wall instead of ping-ponging (min unique heads per 24 moves: %d)." % min_unique)
	_expect(max_still < 1.0, "No standstill at the wall (max %.2f s)." % max_still)


func _hug_wall(rules, worm) -> void:
	var direction: Vector2i = rules.snake.direction
	var avoid := {}
	for spot in worm.body_cells_at(worm.cell) + worm._cells_for_segments(worm.next_segments) + worm.danger_cells(): avoid[spot] = true
	for option: Vector2i in [Vector2i(-direction.y, direction.x), direction, Vector2i(direction.y, -direction.x)]:
		var target: Vector2i = rules.snake.head + option
		if rules.board.contains(target) and not avoid.has(target) and not rules.snake.cells.slice(0, rules.snake.cells.size() - 1).has(target):
			if option != direction: rules.request_turn(option)
			break
	rules.step()


# Cause: the 4x4 hitbox is 168 px wide while the middle armour/joint sprites
# and the pipe are narrower, so the lane between the hull and the wall looked
# free but was lethal. The art now draws the exact hitbox as a hull plate.
func test_easy_edge_lane_hitbox_is_drawn() -> void:
	var rules = _rules(Vector2i(34, 5))
	var worm = Worm.new(5)
	worm.configure_difficulty("easy")
	worm.start(rules)
	worm.begin_fight(rules)
	var path: Array[Vector2i] = []
	for index in range(25): path.append(Vector2i(4 + index, 16))
	_install(worm, path)
	worm.phase = "active"
	var hull_px: float = Layout.CELL_SIZE * Balance.SEGMENT_SIZE
	var widest_middle: float = maxf(ComicAssets.display_size("machine_worm", "armor").x, ComicAssets.display_size("machine_worm", "joint").x) * Art.ART_SIZE_FACTOR
	_expect(widest_middle < hull_px and Art.PIPE_WIDTH < hull_px, "Reproduction: middle art (%.0f px) is narrower than the hitbox (%.0f px)." % [widest_middle, hull_px])
	var lane := Vector2i(14, 19)
	var lane_cells: Array[Vector2i] = [lane]
	_expect(worm.hits_snake(lane_cells), "The edge lane under the hull is lethal.")
	var plate: Dictionary = Art.hull_plate(worm.snapshot())
	var plate_cells := {}
	for spot: Vector2i in plate.cells: plate_cells[spot] = true
	_expect(plate_cells == _hull(worm), "The drawn plate is exactly the hitbox.")
	_expect(plate_cells.has(lane), "The lethal edge lane is visibly covered.")
	var outside: Array[Vector2i] = [Vector2i(14, 15)]
	_expect(not worm.hits_snake(outside) and not plate_cells.has(Vector2i(14, 15)), "Free cells stay free and undrawn.")
	_expect(not plate.edges.is_empty(), "The plate has an outline.")
