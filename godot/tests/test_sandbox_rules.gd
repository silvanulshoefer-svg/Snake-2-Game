extends RefCounted
## Test movement options share the production step and never allow bad bodies.
const Rules = preload("res://scripts/core/snake_rules.gd")
var _failures: Array[String] = []
var _case: String = ""

func run() -> Dictionary:
	_failures.clear()
	var passed: int = 0
	for method in ["test_normal_wall_stays_lethal", "test_wall_escape_in_four_directions", "test_self_collision_turns_to_legal_neighbor", "test_enclosed_head_repositions_complete_body", "test_vacating_tail_keeps_normal_path", "test_forced_turn_discards_stale_queue", "test_length_limits_do_not_mutate", "test_lengths_are_contiguous_and_controllable"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if _failures.size() == before: passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}

func _expect(value: bool, description: String) -> void:
	if not value: _failures.append(_case + ": " + description)

func _valid(rules) -> bool:
	var seen: Dictionary = {}
	for cell in rules.snake.cells:
		if not rules.board.contains(cell) or seen.has(cell): return false
		seen[cell] = true
	return true

func test_normal_wall_stays_lethal() -> void:
	var rules = Rules.new()
	rules.start_round()
	var last_column: int = rules.board.columns - 1
	rules.snake.cells.assign([Vector2i(last_column, 4), Vector2i(last_column - 1, 4), Vector2i(last_column - 2, 4)])
	rules.snake.direction = Vector2i.RIGHT
	rules.step()
	_expect(rules.phase == Rules.Phase.GAME_OVER, "normal wall collision remains lethal")

func test_wall_escape_in_four_directions() -> void:
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var rules = Rules.new()
		rules.start_round()
		var head := Vector2i(10, 0) if direction == Vector2i.UP else Vector2i(10, rules.board.rows - 1) if direction == Vector2i.DOWN else Vector2i(rules.board.columns - 1, 10) if direction == Vector2i.RIGHT else Vector2i(0, 10)
		rules.snake.cells.assign([head, head - direction, head - direction * 2])
		rules.snake.direction = direction
		rules.food = Vector2i(-1, -1)
		for index in range(60): rules.step(true, {"safe_collision_movement": true})
		_expect(_valid(rules) and rules.phase == Rules.Phase.RUNNING, "wall escape stays on board")
		_expect(rules.snake.cells.size() == 3 and rules.snake.head != head, "body moves at same length")

func test_self_collision_turns_to_legal_neighbor() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.snake.cells.assign([Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3)])
	rules.snake.direction = Vector2i.RIGHT
	rules.food = Vector2i(-1, -1)
	rules.step(true, {"safe_collision_movement": true, "underground": true})
	_expect(_valid(rules) and rules.snake.cells.size() == 5, "self escape preserves body")
	_expect(rules.phase == Rules.Phase.RUNNING and rules.snake.head == Vector2i(2, 1), "chooses open left turn")

func test_enclosed_head_repositions_complete_body() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.snake.cells.assign([Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)])
	rules.snake.direction = Vector2i.RIGHT
	rules.score = 17
	rules.food = Vector2i(-1, -1)
	var result: Dictionary = rules.step(true, {"safe_collision_movement": true})
	_expect(bool(result.get("safe_repositioned", false)), "enclosed head gets valid replacement")
	_expect(_valid(rules) and rules.snake.cells.size() == 9 and rules.score == 17, "length and score preserved")
	var previous: Vector2i = rules.snake.head
	rules.step(true, {"safe_collision_movement": true})
	_expect(_valid(rules) and rules.snake.head != previous, "continues after replacement")

func test_vacating_tail_keeps_normal_path() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.snake.cells.assign([Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1)])
	rules.snake.direction = Vector2i.RIGHT
	rules.food = Vector2i(-1, -1)
	var result: Dictionary = rules.step(true, {"safe_collision_movement": true})
	_expect(_valid(rules) and rules.snake.head == Vector2i(2, 1), "vacating tail is legal")
	_expect(not bool(result.get("safe_repositioned", false)), "no unnecessary body replacement")

func test_forced_turn_discards_stale_queue() -> void:
	var rules = Rules.new()
	rules.start_round()
	var last_column: int = rules.board.columns - 1
	rules.snake.cells.assign([Vector2i(last_column, 3), Vector2i(last_column - 1, 3), Vector2i(last_column - 2, 3)])
	rules.snake.direction = Vector2i.RIGHT
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.LEFT)
	rules.step(false, {"safe_collision_movement": true})
	_expect(rules.queued_turns().is_empty(), "discard incompatible queued chain")
	_expect(rules.request_turn(Vector2i.LEFT), "new valid input accepted")

func test_length_limits_do_not_mutate() -> void:
	var rules = Rules.new()
	rules.start_round()
	var previous: Array = rules.snake.cells.duplicate()
	var capacity: int = rules.board.columns * rules.board.rows
	for length in [-1, 0, 2, capacity, capacity + 1]: _expect(not rules.reconfigure_length(length), "invalid length rejected")
	_expect(rules.snake.cells == previous, "invalid length does not edit body")

func test_lengths_are_contiguous_and_controllable() -> void:
	var capacity: int = Rules.BoardScript.DEFAULT_COLUMNS * Rules.BoardScript.DEFAULT_ROWS
	for length in [3, 4, 24, 25, 399, capacity - 2, capacity - 1]:
		var rules = Rules.new()
		rules.start_round()
		rules.food = Vector2i(-1, -1)
		_expect(rules.reconfigure_length(length), "accepted in-range length")
		_expect(_valid(rules) and rules.snake.cells.size() == length, "unique board cells")
		for index in range(1, length):
			var distance: Vector2i = rules.snake.cells[index] - rules.snake.cells[index - 1]
			_expect(absi(distance.x) + absi(distance.y) == 1, "body is contiguous")
		rules.step(true, {"safe_collision_movement": true})
		_expect(_valid(rules) and rules.phase == Rules.Phase.RUNNING, "configured body moves immediately")
