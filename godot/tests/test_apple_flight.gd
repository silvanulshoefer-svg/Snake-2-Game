extends RefCounted
const Flight = preload("res://scripts/roguelike/apple_flight.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Round = preload("res://scripts/roguelike/round_manager.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String

func run() -> Dictionary:
	for method in ["test_claim_hides_only_true_food_until_arrival", "test_gold_counts_once_but_credits_five",
		"test_deferred_growth_preserves_unique_grid_cells", "test_direct_gold_has_ordinary_growth",
		"test_relocation_preserves_kind_and_does_not_reroll", "test_spawn_has_single_seeded_decision",
		"test_actual_spawn_frequencies", "test_classic_seed_sequence_is_unchanged",
		"test_flight_starts_slowly_and_arrives_without_teleport", "test_flight_tracks_moving_turning_head",
		"test_flight_speed_adapts_and_wrap_target_remains_continuous", "test_flight_reset_and_invalid_time",
		"test_last_cell_is_reserved_for_owed_growth", "test_no_false_full_board_win_when_enemies_reserve_food"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}

func _expect(value: bool, message: String) -> void:
	if not value: _failures.append(_case + ": " + message)

func test_claim_hides_only_true_food_until_arrival() -> void:
	var rules = Rules.new(24, 20, 901)
	rules.start_round()
	rules.food_golden = true
	var original: Vector2i = rules.food
	var claim: Dictionary = rules.claim_food()
	_expect(claim.cell == original and claim.golden and claim.value == 5, "claim retains apple kind and origin")
	_expect(rules.food_in_flight and rules.food == Vector2i(-1, -1), "enemies see no loose food")
	_expect(rules.claim_food().is_empty() and rules.score == 0, "repeated claim cannot reward")
	var free: Array[Vector2i] = [Vector2i(0, 0)]
	rules.place_food(free, true)
	_expect(rules.food == Vector2i(-1, -1), "claimed apple prevents replacement spawning")

func test_gold_counts_once_but_credits_five() -> void:
	var rules = Rules.new()
	var rounds = Round.new()
	rules.start_round()
	rounds.start_run()
	rules.food_golden = true
	rules.claim_food()
	var value: int = rules.collect_claimed_food()
	rounds.collect_apple(value)
	_expect(value == 5 and rules.score == 1 and rounds.round_apples == 1, "one collected apple")
	_expect(rounds.wallet.balance == 5 and rounds.wallet.total_collected == 1, "five existing currency units")
	_expect(rules.collect_claimed_food() == 0 and rules.score == 1, "duplicate arrival is rejected")

func test_deferred_growth_preserves_unique_grid_cells() -> void:
	var rules = Rules.new()
	rules.start_round()
	var length: int = rules.snake.cells.size()
	rules.claim_food()
	rules.collect_claimed_food()
	rules.food = Vector2i(0, 0)
	var result: Dictionary = rules.step()
	_expect(rules.snake.cells.size() == length + 1 and result.get("deferred_growth", false), "one tail retained on next valid grid step")
	var unique: Dictionary = {}
	for cell in rules.snake.cells: unique[cell] = true
	_expect(unique.size() == rules.snake.cells.size() and rules.score == 1, "no duplicate body cells or extra score")
	rules.step()
	_expect(rules.snake.cells.size() == length + 1, "growth is consumed once")

func test_direct_gold_has_ordinary_growth() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.food = rules.snake.head + rules.snake.direction
	rules.food_golden = true
	var result: Dictionary = rules.step()
	_expect(result.get("apple_value", 0) == 5 and rules.score == 1 and rules.snake.cells.size() == 4, "direct gold has one ordinary growth step")

func test_relocation_preserves_kind_and_does_not_reroll() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.food_golden = true
	rules.golden_chance = 0.0
	var free: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 1)]
	for index in range(30):
		rules.place_food(free)
		_expect(rules.food_golden, "occupancy relocation keeps gold")
	rules.place_food(free, true)
	_expect(not rules.food_golden, "replacement spawn makes a fresh decision")

func test_spawn_has_single_seeded_decision() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.golden_chance = 0.22
	rules._random.seed = 8011
	var expected := RandomNumberGenerator.new()
	expected.seed = 8011
	var free: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 1), Vector2i(2, 2)]
	for index in range(1000):
		var cell: Vector2i = free[expected.randi_range(0, free.size() - 1)]
		var gold: bool = expected.randi_range(1, 100) <= 22 # Integer percent ticket.
		rules.place_food(free, true)
		_expect(rules.food == cell and rules.food_golden == gold, "one position draw and one combined kind decision")

func test_actual_spawn_frequencies() -> void:
	var rules = Rules.new(24, 20, 517)
	rules.start_round()
	var free: Array[Vector2i] = [Vector2i.ZERO]
	for chance in [0.0, 0.02, 0.10, 0.12, 0.20, 0.22, 1.0]:
		rules.golden_chance = chance
		var gold: int = 0
		for index in range(20000):
			rules.place_food(free, true)
			if rules.food_golden: gold += 1
		_expect(absf(float(gold) / 20000.0 - chance) < 0.012, "seeded spawn sample matches %s within 1.2 percentage points" % chance)

func test_classic_seed_sequence_is_unchanged() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules._random.seed = 902
	var expected := RandomNumberGenerator.new()
	expected.seed = 902
	var free: Array[Vector2i] = [Vector2i.ZERO, Vector2i(2, 2), Vector2i(4, 4)]
	for index in range(300):
		rules.place_food(free, true)
		_expect(rules.food == free[expected.randi_range(0, 2)] and not rules.food_golden, "zero chance consumes no extra random draw")

func test_flight_starts_slowly_and_arrives_without_teleport() -> void:
	var flight = Flight.new()
	flight.start(Vector2.ZERO, true)
	var target := Vector2(168, 0)
	_expect(not flight.advance(1.0 / 60.0, target, 28.0, 0.12) and flight.position.x < 3.0, "first frame shows eased departure")
	for index in range(120):
		var previous: Vector2 = flight.position
		var arrived: bool = flight.advance(1.0 / 60.0, target, 28.0, 0.12)
		_expect(flight.position.distance_to(previous) <= 28.0 * 48.0 / 60.0 + 0.01, "finite continuous flight speed")
		if arrived: break
	_expect(not flight.active and flight.position.distance_to(target) <= Flight.CONTACT_PIXELS and flight.age < 0.8, "short flight rewards only at visual overlap")

func test_flight_tracks_moving_turning_head() -> void:
	var flight = Flight.new()
	flight.start(Vector2.ZERO, false)
	var target := Vector2(168, 0)
	for index in range(120):
		target += Vector2(2, 0) if index < 12 else Vector2(0, 2)
		if flight.advance(1.0 / 60.0, target, 28.0, 0.12): break
	_expect(not flight.active and flight.position.distance_to(target) <= Flight.CONTACT_PIXELS, "arrival tracks new target instead of old destination")

func test_flight_speed_adapts_and_wrap_target_remains_continuous() -> void:
	var slow = Flight.new()
	var fast = Flight.new()
	slow.start(Vector2.ZERO, false)
	fast.start(Vector2.ZERO, false)
	for index in range(12):
		slow.advance(1.0 / 60.0, Vector2(168, 0), 28.0, 0.18)
		fast.advance(1.0 / 60.0, Vector2(168, 0), 28.0, 0.075)
	_expect(fast.position.x >= slow.position.x, "speed follows snake difficulty")
	var previous: Vector2 = slow.position
	slow.advance(1.0 / 60.0, Vector2(-500, 0), 28.0, 0.18)
	_expect(slow.position.distance_to(previous) < 23.0 and slow.active, "portal target jump never teleports the apple")

func test_flight_reset_and_invalid_time() -> void:
	var flight = Flight.new()
	flight.start(Vector2(1, 2), true)
	for delta in [0.0, -1.0, INF, NAN]:
		_expect(not flight.advance(delta, Vector2(30, 2), 28.0, 0.12) and flight.position == Vector2(1, 2), "invalid time cannot move or reward")
	flight.reset()
	_expect(not flight.active and flight.age == 0.0, "lifecycle resets the flight")

func test_last_cell_is_reserved_for_owed_growth() -> void:
	var rules = Rules.new(4, 4, 7)
	rules.start_round()
	rules.snake.cells.assign([Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(3, 2), Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2),
		Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)])
	rules.food = Vector2i(3, 0)
	rules.food_golden = true
	rules.claim_food()
	_expect(rules.collect_claimed_food() == 5 and rules.food == Vector2i(-1, -1), "last free cell cannot spawn another apple before growth")
	rules.place_food(rules.board.free_cells(rules.snake.cells), true)
	_expect(rules.food == Vector2i(-1, -1), "controller retry cannot create extra final-cell food")
	rules.step()
	_expect(rules.phase == Rules.Phase.WON and rules.snake.cells.size() == 16 and rules.score == 1, "one full-board win after the owed segment materializes")

func test_no_false_full_board_win_when_enemies_reserve_food() -> void:
	var rules = Rules.new(6, 4, 7)
	rules.start_round()
	rules.claim_food()
	rules.collect_claimed_food()
	var no_safe_food: Array[Vector2i] = []
	rules.place_food(no_safe_food, true)
	rules.step()
	_expect(rules.phase == Rules.Phase.RUNNING and rules.snake.cells.size() == 4, "no safe food due to enemies is not a full-board win")
