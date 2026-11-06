extends RefCounted
## Starting length is recalculated from saved currency; time is independent.
const Rules = preload("res://scripts/core/snake_rules.gd")
const Rounds = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
var _passed: int = 0
var _failures: Array[String] = []

func run() -> Dictionary:
	for method in ["test_examples", "test_every_possible_length_can_step", "test_capacity_only",
		"test_no_accumulation", "test_normal_growth", "test_food", "test_original_pose",
		"test_reset_state", "test_durations", "test_pause_budget", "test_next_round", "test_transposed_board"]:
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Extrem length: " + message)

func test_examples() -> void:
	var rules = Rules.new(Rules.BoardScript.DEFAULT_COLUMNS, Rules.BoardScript.DEFAULT_ROWS, 713)
	for saved in [0, 10, 25, 50]:
		rules.start_round(saved)
		_expect(rules.snake.cells.size() == 3 + saved, "one extra segment per saved apple")
		_expect(rules.score == 0 and rules.pending_growth_count() == 0, "starting length is not a collection or owed growth")

func test_every_possible_length_can_step() -> void:
	var rules = Rules.new()
	var capacity: int = rules.board.columns * rules.board.rows
	for extra in range(capacity - Rules.INITIAL_LENGTH + 1):
		rules.start_round(extra)
		var occupied: Dictionary = {}
		var previous := Vector2i(-100, -100)
		for cell in rules.snake.cells:
			_expect(rules.board.contains(cell) and not occupied.has(cell), "bounded unique cell at extra %d" % extra)
			if not occupied.is_empty(): _expect(absi(previous.x - cell.x) + absi(previous.y - cell.y) == 1, "connected body at extra %d" % extra)
			occupied[cell] = true
			previous = cell
		rules.food = Vector2i(-1, -1)
		rules.step()
		_expect(rules.phase == Rules.Phase.RUNNING and rules.snake.cells.size() == 3 + extra, "legal first step at length %d including full capacity" % (extra + 3))

func test_capacity_only() -> void:
	var rules = Rules.new()
	var capacity: int = rules.board.columns * rules.board.rows
	for extra in [51, 200, capacity - 4, capacity - 3, capacity - 2, 1000000]:
		rules.start_round(extra)
		_expect(rules.snake.cells.size() == mini(3 + extra, capacity), "only actual capacity limits length")

func test_no_accumulation() -> void:
	var rules = Rules.new()
	for extra in [50, 50, 10, 0, 25]:
		rules.start_round(extra)
		_expect(rules.snake.cells.size() == extra + 3, "fresh base instead of previous body")

func test_normal_growth() -> void:
	var rules = Rules.new()
	for golden in [false, true]:
		rules.start_round(50)
		rules.food = rules.snake.head + rules.snake.direction
		rules.food_golden = golden
		var result: Dictionary = rules.step()
		_expect(rules.snake.cells.size() == 54 and rules.score == 1 and int(result.get("apple_value", 0)) == (5 if golden else 1), "normal/golden food retains one growth and currency value")

func test_food() -> void:
	var rules = Rules.new()
	var capacity: int = rules.board.columns * rules.board.rows
	for extra in [10, 25, 50, capacity - 4, capacity - 3]:
		rules.start_round(extra)
		_expect(rules.food not in rules.snake.cells, "food outside starting body")
		_expect(rules.board.contains(rules.food) if extra < capacity - Rules.INITIAL_LENGTH else rules.food == Vector2i(-1, -1), "no impossible food at full capacity")

func test_original_pose() -> void:
	var rules = Rules.new()
	rules.start_round(0)
	var center := Vector2i(rules.board.columns / 2, rules.board.rows / 2)
	_expect(rules.snake.cells == [center, center + Vector2i.LEFT, center + Vector2i.LEFT * 2] and rules.snake.direction == Vector2i.RIGHT, "zero extra preserves the centered pose")

func test_reset_state() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.food = rules.snake.head + Vector2i.RIGHT
	rules.claim_food()
	rules.collect_claimed_food()
	rules.request_turn(Vector2i.UP)
	rules.start_round(25)
	_expect(rules.queued_turns().is_empty() and rules.pending_growth_count() == 0 and rules.score == 0 and not rules.food_in_flight, "fresh round clears queue and previous owed growth")

func test_durations() -> void:
	var rounds = Rounds.new()
	for number in range(1, 21):
		for balance in [0, 10, 25, 50, 1000000]:
			rounds.start_test_round(number)
			rounds.wallet.balance = balance
			rounds.advance_time(Schedule.duration_for(number) - 0.01)
			_expect(rounds.state == Rounds.State.RUNNING, "all rounds remain active until regular deadline")
			rounds.advance_time(0.01)
			_expect(rounds.remaining_seconds == 0 and rounds.state == (Rounds.State.VICTORY if number == 20 else Rounds.State.ROUND_COMPLETE), "wallet never extends normal/boss rounds")
			_expect(rounds.wallet.balance == balance and not rounds.snapshot().has("bonus_seconds"), "no currency spent and no retired bonus time")

func test_pause_budget() -> void:
	var rounds = Rounds.new()
	rounds.start_run()
	rounds.wallet.balance = 50
	_expect(rounds.active_time_budget(100) == 20, "no hypothetical bonus in effect budget")
	rounds.pause()
	rounds.advance_time(100)
	_expect(rounds.remaining_seconds == 20, "pause freezes clock")
	rounds.resume()
	rounds.advance_time(100)
	_expect(rounds.remaining_seconds == 0, "hitch finishes at regular duration")

func test_next_round() -> void:
	var rounds = Rounds.new()
	rounds.start_run()
	rounds.wallet.balance = 50
	rounds.advance_time(10)
	rounds.reset_round_timer()
	_expect(rounds.remaining_seconds == 20, "reset restores regular duration")
	rounds.advance_time(20)
	rounds.start_next_round()
	_expect(rounds.remaining_seconds == 20 and rounds.wallet.balance == 50, "carried wallet does not add time")

func test_transposed_board() -> void:
	var rules = Rules.new(6, 5, 716)
	rules.start_round(100)
	_expect(rules.snake.cells.size() == 30, "cycle uses actual dimensions")
	rules.step()
	_expect(rules.phase == Rules.Phase.RUNNING, "full transposed cycle releases tail safely")
