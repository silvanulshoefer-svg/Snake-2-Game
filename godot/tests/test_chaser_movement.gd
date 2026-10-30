extends RefCounted
## Actual round-three model ticks, including the bottom-row spawn trap. The
## presentation-only turn suite separately protects the rigid smooth artwork.

const Chaser = preload("res://scripts/enemies/chaser_enemy.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Base = preload("res://scripts/enemies/enemy_base.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for method in ["test_real_tick_moves_up", "test_real_tick_moves_down",
		"test_real_tick_moves_left", "test_real_tick_moves_right",
		"test_vertical_targets_remain_reachable_from_every_seeded_spawn",
		"test_bottom_horizontal_only_spawn_is_rejected",
		"test_other_geometrically_mobile_spawn_candidates_keep_existing_safety",
		"test_last_turnable_spawn_row_can_move_up",
		"test_spawn_keeps_its_original_warning_and_horizontal_body",
		"test_following_a_vertically_moving_snake_changes_real_y",
		"test_repeated_cardinal_turns_commit_without_axis_lock",
		"test_actual_steps_keep_the_original_interval",
		"test_plans_do_not_rotate_current_collision_early",
		"test_all_four_footprints_keep_exactly_eight_lethal_cells",
		"test_every_destination_body_cell_still_blocks_on_snake_tail",
		"test_rejected_bottom_turn_cannot_cross_the_board",
		"test_wall_and_corner_spawns_can_turn_inward",
		"test_snake_prediction_keeps_original_lookahead",
		"test_live_collision_is_exactly_the_committed_plan",
		"test_warning_recheck_preserves_spawn_fairness",
		"test_no_legal_move_from_a_valid_spawn_can_enter_horizontal_only_trap"]:
		_case_name = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures.append("Chaser movement / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 37)
	rules.start_round()
	rules.snake.cells.assign([Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2)])
	rules.food = Vector2i(23, 0)
	return rules


func _aim(rules, head: Vector2i, direction: Vector2i) -> void:
	rules.snake.cells.assign([head, head - direction, head - direction * 2])
	rules.snake.direction = direction


func _actor(rules, anchor := Vector2i(10, 8)):
	var actor = Chaser.new(37)
	actor.start(rules)
	actor.cell = anchor
	actor.next_cell = anchor
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = Balance.CHASER_STEP_SECONDS
	return actor


func _expect_cardinal(direction: Vector2i) -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_aim(rules, actor.cell + direction * 7, direction)
	actor._activate(rules)
	var before: Vector2i = actor.cell
	_expect(actor.next_cell == before + direction, "planning must select the real cardinal grid destination")
	actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
	_expect(actor.cell == before + direction and actor.heading == direction, "the logical anchor and heading must really move in the requested direction")
	_expect(actor.snapshot().body_cells.size() == 8, "the moved body must keep eight cells")


func test_real_tick_moves_up() -> void:
	_expect_cardinal(Vector2i.UP)


func test_real_tick_moves_down() -> void:
	_expect_cardinal(Vector2i.DOWN)


func test_real_tick_moves_left() -> void:
	_expect_cardinal(Vector2i.LEFT)


func test_real_tick_moves_right() -> void:
	_expect_cardinal(Vector2i.RIGHT)


func test_vertical_targets_remain_reachable_from_every_seeded_spawn() -> void:
	for seed_value in range(200):
		var rules = _rules()
		var actor = Chaser.new(seed_value)
		actor.start(rules)
		var direction: Vector2i = Vector2i.UP if actor.cell.y > 7 else Vector2i.DOWN
		var target := Vector2i(actor.cell.x, 1 if direction == Vector2i.UP else 18)
		_aim(rules, target, direction)
		actor._activate(rules)
		var before: Vector2i = actor.cell
		actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
		_expect(actor.cell == before + direction, "seed %d must allow an actual vertical step from %s, not remain horizontally trapped" % [seed_value, before])


func test_bottom_horizontal_only_spawn_is_rejected() -> void:
	var rules = _rules()
	var actor = Chaser.new(37)
	var base = Base.new(37)
	base.body_size = Vector2i(4, 2)
	for x in range(21):
		var candidate := Vector2i(x, 18)
		_expect(base._spawn_is_safe(candidate, rules), "the former spawn rule accepted this complete horizontal body")
		_expect(not actor._spawn_is_safe(candidate, rules), "a horizontal-only anchor with no possible vertical rotation must not be selected")


func test_other_geometrically_mobile_spawn_candidates_keep_existing_safety() -> void:
	var rules = _rules()
	var actor = Chaser.new(37)
	var base = Base.new(37)
	base.body_size = Vector2i(4, 2)
	for y in range(18):
		for x in range(24):
			var candidate := Vector2i(x, y)
			_expect(actor._spawn_is_safe(candidate, rules) == base._spawn_is_safe(candidate, rules), "all other candidates retain the original food/body/distance/border checks")


func test_last_turnable_spawn_row_can_move_up() -> void:
	var rules = _rules()
	var actor = _actor(rules, Vector2i(6, 17))
	_expect(actor._spawn_is_safe(actor.cell, rules), "the adjacent usable row must remain available for spawning")
	_aim(rules, Vector2i(6, 2), Vector2i.UP)
	actor._activate(rules)
	actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
	_expect(actor.cell == Vector2i(6, 16) and actor.heading == Vector2i.UP, "the lowest usable spawn can really rotate and move upward")


func test_spawn_keeps_its_original_warning_and_horizontal_body() -> void:
	var rules = _rules()
	for seed_value in range(40):
		var actor = Chaser.new(seed_value)
		actor.start(rules)
		_expect(actor.phase == "warning" and actor.heading == Vector2i.RIGHT, "a valid spawn retains its original lifecycle and facing")
		_expect(is_equal_approx(actor.phase_left, Balance.SPAWN_WARNING_SECONDS), "spawn warning duration must stay unchanged")
		_expect(actor.snapshot().footprint_size == Vector2i(4, 2), "spawn remains a horizontal 4x2 body")


func test_following_a_vertically_moving_snake_changes_real_y() -> void:
	var rules = _rules()
	_aim(rules, Vector2i(14, 15), Vector2i.UP)
	var actor = _actor(rules, Vector2i(5, 14))
	actor._activate(rules)
	var vertical_steps: int = 0
	var horizontal_steps: int = 0
	for tick in range(10):
		rules.step()
		var before: Vector2i = actor.cell
		actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
		if actor.cell.y < before.y: vertical_steps += 1
		if actor.cell.x > before.x: horizontal_steps += 1
		_expect(actor._manhattan(before, actor.cell) <= 1, "following must remain a sequence of single cardinal grid moves")
	_expect(rules.phase == Rules.Phase.RUNNING and rules.snake.head == Vector2i(14, 5), "the target Snake must actually travel upward using SnakeRules.step")
	_expect(vertical_steps >= 3 and horizontal_steps >= 3, "active interception must follow the moving Snake across both axes")


func test_repeated_cardinal_turns_commit_without_axis_lock() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for cycle in range(5):
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			_aim(rules, actor.cell + direction * 7, direction)
			actor._activate(rules)
			var before: Vector2i = actor.cell
			actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
			_expect(actor.cell == before + direction and actor.heading == direction, "each of twenty successive logical turns must commit once")
	_expect(actor.cell == Vector2i(10, 8), "twenty actual cardinal steps return to the starting anchor without a jump")


func test_actual_steps_keep_the_original_interval() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_aim(rules, Vector2i(10, 1), Vector2i.UP)
	actor._activate(rules)
	var before: Vector2i = actor.cell
	actor.advance_time(Balance.CHASER_STEP_SECONDS - 0.001, rules)
	_expect(actor.cell == before, "the same original interval must elapse before movement")
	actor.advance_time(0.001, rules)
	_expect(actor.cell == before + Vector2i.UP, "the move commits at the existing deadline")
	_expect(is_equal_approx(actor.phase_left, 0.85 / 1.5), "the chaser interval remains the original 0.85/1.5 seconds")


func test_plans_do_not_rotate_current_collision_early() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	_aim(rules, Vector2i(10, 1), Vector2i.UP)
	actor._activate(rules)
	_expect(actor.heading == Vector2i.RIGHT and actor.snapshot().footprint_size == Vector2i(4, 2), "an upcoming vertical turn cannot rotate the current collision early")
	_expect(actor.snapshot().next_heading == Vector2i.UP and actor.snapshot().next_body_cells.size() == 8, "only the next plan has the new orientation")


func test_all_four_footprints_keep_exactly_eight_lethal_cells() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for direction: Vector2i in Base.CARDINALS:
		actor.heading = direction
		var state: Dictionary = actor.snapshot()
		var expected := Vector2i(2, 4) if direction.y != 0 else Vector2i(4, 2)
		_expect(state.footprint_size == expected and state.body_cells.size() == 8, "directional collision dimensions and eight cells stay unchanged")
		var unique: Dictionary = {}
		for spot: Vector2i in state.body_cells:
			unique[spot] = true
			_expect(actor.hits_snake([spot]), "each of the eight actual cells remains lethal")
		_expect(unique.size() == 8 and state.danger_cells == state.body_cells, "danger must equal the unique current footprint exactly")
		_expect(not actor.hits_snake([actor.cell - Vector2i.ONE]), "an unoccupied neighbour is not a new collision")


func test_every_destination_body_cell_still_blocks_on_snake_tail() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for direction: Vector2i in Base.CARDINALS:
		var target: Vector2i = actor.cell + direction
		for spot: Vector2i in actor.body_cells_at(target, direction):
			rules.snake.cells.assign([Vector2i.ZERO, spot])
			_expect(not actor._can_move(target, rules), "every non-head Snake segment continues to block the full destination footprint")


func test_rejected_bottom_turn_cannot_cross_the_board() -> void:
	var rules = _rules()
	var actor = _actor(rules, Vector2i(6, 18))
	actor.next_cell = actor.cell + Vector2i.UP
	actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
	_expect(actor.cell == Vector2i(6, 18) and actor.heading == Vector2i.RIGHT, "the fix must not bypass collision or border checks for an artificially inserted invalid starting state")


func test_wall_and_corner_spawns_can_turn_inward() -> void:
	var rules = _rules()
	for anchor: Vector2i in [Vector2i.ZERO, Vector2i(20, 0), Vector2i(0, 17), Vector2i(20, 17)]:
		var actor = _actor(rules, anchor)
		var direction: Vector2i = Vector2i.DOWN if anchor.y == 0 else Vector2i.UP
		_aim(rules, Vector2i(anchor.x, 10 if anchor.y == 0 else 7), direction)
		actor._activate(rules)
		actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
		_expect(actor.cell == anchor + direction, "the corner body must turn inward by exactly one logical step")
		for spot: Vector2i in actor.snapshot().body_cells:
			_expect(rules.board.contains(spot), "all eight cells remain inside the board at walls/corners")


func test_snake_prediction_keeps_original_lookahead() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for direction: Vector2i in Base.CARDINALS:
		_aim(rules, Vector2i(12, 10), direction)
		_expect(actor._target_for(rules) == rules.snake.head + direction * 2, "the existing two-cell interception target must remain unchanged")
	_aim(rules, Vector2i(10, 0), Vector2i.UP)
	_expect(actor._target_for(rules) == rules.snake.head, "prediction still stops at the board edge")


func test_live_collision_is_exactly_the_committed_plan() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for direction: Vector2i in Base.CARDINALS:
		_aim(rules, actor.cell + direction * 7, direction)
		actor._activate(rules)
		var planned: Array[Vector2i] = actor.snapshot().next_body_cells
		actor.advance_time(Balance.CHASER_STEP_SECONDS, rules)
		_expect(actor.snapshot().body_cells == planned, "logical collision at the deadline equals the previously selected eight cells")


func test_warning_recheck_preserves_spawn_fairness() -> void:
	var rules = _rules()
	var actor = Chaser.new(37)
	actor.start(rules)
	var occupied: Vector2i = actor.snapshot().body_cells.back()
	rules.snake.cells.append(occupied)
	actor.advance_time(Balance.SPAWN_WARNING_SECONDS, rules)
	_expect(actor.phase == "waiting" and actor.danger_cells().is_empty(), "a Snake entering the original warning still cancels activation instead of being killed")


func test_no_legal_move_from_a_valid_spawn_can_enter_horizontal_only_trap() -> void:
	var rules = _rules()
	# Isolate geometry: Snake occupancy can only reject moves, never create an
	# additional route into a position which the board geometry forbids.
	rules.snake.cells.assign([Vector2i(-100, -100)])
	rules.food = Vector2i(-100, -100)
	var actor = Chaser.new(37)
	var queue: Array[Vector3i] = []
	var seen: Dictionary = {}
	for y in range(rules.board.rows):
		for x in range(rules.board.columns):
			var anchor := Vector2i(x, y)
			if actor._spawn_is_safe(anchor, rules):
				var state := Vector3i(x, y, 0)
				queue.append(state)
				seen[state] = true
	var cursor: int = 0
	while cursor < queue.size():
		var state: Vector3i = queue[cursor]
		cursor += 1
		actor.cell = Vector2i(state.x, state.y)
		actor.heading = Base.CARDINALS[state.z]
		_expect(actor._can_move(actor.cell + Vector2i.UP, rules) or actor._can_move(actor.cell + Vector2i.DOWN, rules), "every geometrically reachable state retains at least one vertical route")
		for index in range(Base.CARDINALS.size()):
			var target: Vector2i = actor.cell + Base.CARDINALS[index]
			if not actor._can_move(target, rules): continue
			var next := Vector3i(target.x, target.y, index)
			if seen.has(next): continue
			seen[next] = true
			queue.append(next)
	_expect(seen.size() > 1000, "the proof traverses the complete reachable anchor-and-heading graph, not only selected paths")
