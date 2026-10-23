extends RefCounted
## Engine-independent rule regression cases ported from tests/test_model.py.
## The SceneTree test runner calls run(); failures are collected, never asserted.

const Rules = preload("res://scripts/core/snake_rules.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	_passed = 0
	_failures.clear()
	var cases: Array[String] = [
		"test_new_game_waits_in_menu",
		"test_start_and_automatic_step",
		"test_movement_in_all_four_directions",
		"test_direct_reverse_is_rejected_in_every_direction",
		"test_only_first_valid_turn_is_used_per_step",
		"test_rejected_input_does_not_use_turn_slot",
		"test_food_grows_snake_and_increases_score",
		"test_food_remains_free_after_repeated_spawns",
		"test_collision_with_each_wall_ends_game",
		"test_collision_with_body_ends_game",
		"test_vacating_tail_cell_is_not_a_collision",
		"test_filling_board_finishes_without_spawning_food",
		"test_pause_freezes_and_resume_continues_movement",
		"test_inactive_states_ignore_steps_and_turns",
		"test_pause_is_ignored_on_menu_and_finished_screens",
		"test_restart_resets_score_body_direction_and_pending_turn",
		"test_restart_after_win",
		"test_minimum_supported_board_is_playable",
	]
	for case_name in cases:
		_case_name = case_name
		var previous_failures: int = _failures.size()
		call(case_name)
		if _failures.size() == previous_failures:
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _new_game(columns: int = 8, rows: int = 8):
	var game = Rules.new(columns, rows, 17)
	game.start_round()
	return game


func _set_snake(game, cells: Array, direction: Vector2i) -> void:
	game.snake.cells.assign(cells)
	game.snake.direction = direction


func _expect_free_food(game, context: String = "") -> void:
	var food: Vector2i = game.food
	_expect(food.x >= 0 and food.x < game.board.columns,
		"Food x must be in bounds. " + context)
	_expect(food.y >= 0 and food.y < game.board.rows,
		"Food y must be in bounds. " + context)
	_expect(not game.snake.cells.has(food),
		"Food must not occupy a snake cell. " + context)


func _unique_cells(cells: Array) -> int:
	var unique: Dictionary = {}
	for cell in cells:
		unique[cell] = true
	return unique.size()


func test_new_game_waits_in_menu() -> void:
	var game = Rules.new(24, 20, 17)
	_expect(game.phase == Rules.Phase.MENU, "A new game must wait in the menu.")
	_expect(game.score == 0, "Initial score must be zero.")
	_expect(game.snake.cells.size() == 3, "Initial snake must have three segments.")
	_expect(game.snake.direction == Vector2i.RIGHT, "Initial direction must be right.")
	_expect(_unique_cells(game.snake.cells) == 3, "Initial segments must be distinct.")
	if game.snake.cells.size() == 3:
		var head: Vector2i = game.snake.cells[0]
		_expect(game.snake.cells == [head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2],
			"Initial body must extend two cells left from its head.")
	for cell in game.snake.cells:
		_expect(cell.x >= 0 and cell.x < game.board.columns and
			cell.y >= 0 and cell.y < game.board.rows, "Every initial cell must be on board.")
	_expect_free_food(game)


func test_start_and_automatic_step() -> void:
	var game = _new_game()
	_expect(game.phase == Rules.Phase.RUNNING, "Starting must enter the running phase.")
	var before: Array = game.snake.cells.duplicate()
	game.food = Vector2i.ZERO
	game.step()
	_expect(game.snake.cells[0] == before[0] + Vector2i.RIGHT,
		"An automatic step must move the head one cell right.")
	_expect(game.snake.cells.slice(1) == before.slice(0, before.size() - 1),
		"Each body segment must follow its predecessor.")
	_expect(game.score == 0 and game.snake.cells.size() == 3,
		"Movement without food must preserve length and score.")


func test_movement_in_all_four_directions() -> void:
	var cases: Array = [
		[Vector2i.UP, Vector2i.RIGHT], [Vector2i.RIGHT, Vector2i.UP],
		[Vector2i.DOWN, Vector2i.RIGHT], [Vector2i.LEFT, Vector2i.UP],
	]
	for pair in cases:
		var requested: Vector2i = pair[0]
		var initial: Vector2i = pair[1]
		var game = _new_game()
		_set_snake(game, [Vector2i(3, 3), Vector2i(3, 3) - initial,
			Vector2i(3, 3) - initial * 2], initial)
		game.food = Vector2i(7, 7)
		_expect(game.request_turn(requested), "A perpendicular turn must be accepted.")
		game.step()
		_expect(game.snake.cells[0] == Vector2i(3, 3) + requested,
			"Head must move in requested direction %s." % requested)
		_expect(game.snake.direction == requested, "Direction must match the completed turn.")
		_expect(game.phase == Rules.Phase.RUNNING, "A valid turn must not end the round.")


func test_direct_reverse_is_rejected_in_every_direction() -> void:
	for initial in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var game = _new_game()
		_set_snake(game, [Vector2i(3, 3), Vector2i(3, 3) - initial,
			Vector2i(3, 3) - initial * 2], initial)
		game.food = Vector2i(7, 7)
		_expect(not game.request_turn(-initial), "Direct reversal must be rejected.")
		game.step()
		_expect(game.snake.cells[0] == Vector2i(3, 3) + initial,
			"Rejected reversal must preserve the direction of movement.")
		_expect(game.phase == Rules.Phase.RUNNING, "Rejected reversal must not end the round.")


func test_only_first_valid_turn_is_used_per_step() -> void:
	var game = _new_game()
	_set_snake(game, [Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3)], Vector2i.RIGHT)
	game.food = Vector2i(7, 7)
	_expect(game.request_turn(Vector2i.UP), "First valid turn must be accepted.")
	_expect(not game.request_turn(Vector2i.LEFT), "Second rapid turn must be ignored.")
	_expect(not game.request_turn(Vector2i.DOWN), "Third rapid turn must be ignored.")
	game.step()
	_expect(game.snake.cells[0] == Vector2i(3, 2), "Only the first turn may affect this step.")
	_expect(game.phase == Rules.Phase.RUNNING, "Rapid inputs must not reverse into the body.")
	_expect(game.request_turn(Vector2i.LEFT), "A new step must release the turn slot.")
	game.step()
	_expect(game.snake.cells[0] == Vector2i(2, 2), "The next step must accept another turn.")


func test_rejected_input_does_not_use_turn_slot() -> void:
	var game = _new_game()
	_expect(not game.request_turn(Vector2i.RIGHT), "The current direction must be ignored.")
	_expect(not game.request_turn(Vector2i.LEFT), "A reversal must be ignored.")
	_expect(not game.request_turn(Vector2i.ZERO), "A zero vector must be ignored.")
	_expect(not game.request_turn(Vector2i(1, 1)), "A diagonal must be ignored.")
	_expect(not game.request_turn(Vector2i(2, 0)), "A non-unit vector must be ignored.")
	_expect(game.request_turn(Vector2i.UP), "Invalid inputs must not consume the turn slot.")


func test_food_grows_snake_and_increases_score() -> void:
	var game = _new_game()
	_set_snake(game, [Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3)], Vector2i.RIGHT)
	var expected: Array = game.snake.cells.duplicate()
	expected.push_front(Vector2i(4, 3))
	game.food = Vector2i(4, 3)
	game.step()
	_expect(game.snake.cells == expected, "Eating must add the head without removing the tail.")
	_expect(game.score == 1, "One food must increase the score by one.")
	_expect(game.phase == Rules.Phase.RUNNING, "Eating on a non-full board must continue play.")
	_expect_free_food(game)


func test_food_remains_free_after_repeated_spawns() -> void:
	for random_seed in range(10):
		var game = Rules.new(8, 8, random_seed)
		_expect_free_food(game, "Seed %d, initial state." % random_seed)
		for iteration in range(20):
			game.start_round()
			_expect_free_food(game, "Seed %d, restart %d." % [random_seed, iteration])
			_set_snake(game, [Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3)], Vector2i.RIGHT)
			game.food = Vector2i(4, 3)
			game.step()
			_expect_free_food(game, "Seed %d, after eating %d." % [random_seed, iteration])


func test_collision_with_each_wall_ends_game() -> void:
	var cases: Array = [
		[Vector2i.UP, [Vector2i(3, 0), Vector2i(3, 1), Vector2i(3, 2)]],
		[Vector2i.RIGHT, [Vector2i(7, 3), Vector2i(6, 3), Vector2i(5, 3)]],
		[Vector2i.DOWN, [Vector2i(3, 7), Vector2i(3, 6), Vector2i(3, 5)]],
		[Vector2i.LEFT, [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)]],
	]
	for wall_case in cases:
		var game = _new_game()
		_set_snake(game, wall_case[1], wall_case[0])
		game.food = Vector2i(7, 7)
		game.step()
		_expect(game.phase == Rules.Phase.GAME_OVER,
			"Wall collision must end the round for direction %s." % wall_case[0])
		_expect(game.score == 0, "Wall collision must not award a point.")


func test_collision_with_body_ends_game() -> void:
	var game = _new_game()
	_set_snake(game, [Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4),
		Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 3)], Vector2i.RIGHT)
	game.food = Vector2i(7, 7)
	_expect(game.request_turn(Vector2i.DOWN), "Turn toward an occupied body cell is a legal input.")
	game.step()
	_expect(game.phase == Rules.Phase.GAME_OVER, "Entering the body must end the round.")
	_expect(game.score == 0, "Body collision must not award a point.")


func test_vacating_tail_cell_is_not_a_collision() -> void:
	var game = _new_game()
	_set_snake(game, [Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 4)],
		Vector2i.RIGHT)
	game.food = Vector2i(7, 7)
	_expect(game.request_turn(Vector2i.DOWN), "The turn into a vacating tail must be accepted.")
	game.step()
	_expect(game.phase == Rules.Phase.RUNNING, "Moving into the vacating tail must stay legal.")
	_expect(game.snake.cells == [Vector2i(3, 4), Vector2i(3, 3), Vector2i(2, 3), Vector2i(2, 4)],
		"The tail must vacate while the head enters its former cell.")


func test_filling_board_finishes_without_spawning_food() -> void:
	var game = _new_game(4, 4)
	_set_snake(game, [
		Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(2, 1),
		Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3),
	], Vector2i.LEFT)
	game.score = 12
	game.food = Vector2i.ZERO
	game.step()
	_expect(game.phase == Rules.Phase.WON, "Filling the board must finish successfully.")
	_expect(game.snake.cells.size() == 16, "A full 4x4 board must contain sixteen segments.")
	_expect(_unique_cells(game.snake.cells) == 16, "Every full-board segment must be unique.")
	_expect(game.score == 13, "The final food must still award its point.")
	_expect(game.food == Vector2i(-1, -1), "A full board must have no food.")


func test_pause_freezes_and_resume_continues_movement() -> void:
	var game = _new_game()
	game.food = Vector2i.ZERO
	var before: Array = game.snake.cells.duplicate()
	game.toggle_pause()
	_expect(game.phase == Rules.Phase.PAUSED, "Pausing must enter the paused phase.")
	game.step()
	_expect(game.snake.cells == before, "A paused step must not move the snake.")
	_expect(not game.request_turn(Vector2i.UP), "Paused turns must be ignored.")
	game.toggle_pause()
	_expect(game.phase == Rules.Phase.RUNNING, "Resuming must return to running.")
	game.step()
	_expect(game.snake.cells[0] == before[0] + Vector2i.RIGHT,
		"Movement must continue in its previous direction after resuming.")


func test_inactive_states_ignore_steps_and_turns() -> void:
	for phase in [Rules.Phase.MENU, Rules.Phase.PAUSED, Rules.Phase.GAME_OVER, Rules.Phase.WON]:
		var game = _new_game()
		game.phase = phase
		var before: Array = game.snake.cells.duplicate()
		var before_food: Vector2i = game.food
		var before_score: int = game.score
		_expect(not game.request_turn(Vector2i.UP), "Inactive phases must ignore turns.")
		game.step()
		_expect(game.phase == phase, "Inactive step must preserve the phase.")
		_expect(game.snake.cells == before, "Inactive step must preserve the body.")
		_expect(game.snake.direction == Vector2i.RIGHT, "Inactive turn must preserve direction.")
		_expect(game.food == before_food and game.score == before_score,
			"Inactive step must preserve food and score.")


func test_pause_is_ignored_on_menu_and_finished_screens() -> void:
	for phase in [Rules.Phase.MENU, Rules.Phase.GAME_OVER, Rules.Phase.WON]:
		var game = _new_game()
		game.phase = phase
		game.toggle_pause()
		_expect(game.phase == phase, "Pause must not change a menu or finished phase.")


func test_restart_resets_score_body_direction_and_pending_turn() -> void:
	var game = _new_game()
	_expect(game.request_turn(Vector2i.UP), "Setup must register a pending turn.")
	game.phase = Rules.Phase.GAME_OVER
	game.score = 42
	_set_snake(game, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)], Vector2i.UP)
	game.food = Vector2i(-1, -1)
	game.start_round()
	_expect(game.phase == Rules.Phase.RUNNING, "Restart must run immediately.")
	_expect(game.score == 0, "Restart must reset score.")
	_expect(game.snake.cells.size() == 3, "Restart must restore three segments.")
	_expect(game.snake.direction == Vector2i.RIGHT, "Restart must restore rightward movement.")
	_expect_free_food(game)
	var head: Vector2i = game.snake.cells[0]
	game.food = Vector2i.ZERO
	game.step()
	_expect(game.snake.cells[0] == head + Vector2i.RIGHT, "Restart must discard the pending turn.")


func test_restart_after_win() -> void:
	var game = _new_game()
	game.phase = Rules.Phase.WON
	game.score = 61
	game.food = Vector2i(-1, -1)
	game.start_round()
	_expect(game.phase == Rules.Phase.RUNNING, "Restart after winning must run immediately.")
	_expect(game.score == 0 and game.snake.cells.size() == 3,
		"Restart after winning must restore initial score and length.")
	_expect_free_food(game)


func test_minimum_supported_board_is_playable() -> void:
	# Unsupported dimensions are not instantiated: the constructor's assertion
	# intentionally stops execution in a debug engine, unlike Python ValueError.
	var game = _new_game(4, 4)
	_expect(game.board.columns == 4 and game.board.rows == 4,
		"The minimum supported board must keep its 4x4 dimensions.")
	_expect(game.phase == Rules.Phase.RUNNING, "A 4x4 round must start normally.")
	_expect(game.snake.cells.size() == 3, "A minimum board must fit the initial snake.")
	_expect_free_food(game)
