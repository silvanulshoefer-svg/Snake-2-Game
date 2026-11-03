extends RefCounted
## Seeded grid simulations; fixtures intentionally position the public enemy
## fields to reproduce contacts without changing player files or Snake rules.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	var cases: Array[String] = [
		"test_new_director_is_empty", "test_only_configured_rounds_have_one_type",
		"test_seeded_spawns_are_reproducible", "test_spawns_avoid_body_food_head_and_forward_lane",
		"test_nearly_full_board_waits_without_unfair_spawn", "test_warning_is_nonlethal",
		"test_warning_rechecks_new_body_occupancy", "test_clear_removes_all_live_state",
		"test_invalid_deltas_do_not_advance", "test_start_round_discards_old_attack",
		"test_snapshot_is_independent", "test_reserved_cells_are_bounded_unique",
		"test_mine_becomes_lethal_only_after_warning", "test_mine_contact_includes_body",
		"test_mine_cycles_through_cooldown_and_warning", "test_beetle_moves_one_cardinal_cell",
		"test_beetle_turns_at_board_edge", "test_beetle_announces_next_cell",
		"test_chaser_reduces_distance_without_diagonal_motion", "test_chaser_contact_is_lethal",
		"test_bomb_warns_its_exact_square_before_explosion", "test_bomb_countdown_is_nonlethal",
		"test_bomb_explosion_matches_warning_and_checks_body", "test_bomb_spawns_leave_full_blast_inside_board",
		"test_bomb_explosion_expires_and_can_respawn", "test_thief_moves_toward_food",
		"test_thief_food_event_does_not_mutate_snake_score", "test_thief_contact_is_never_lethal",
		"test_long_frames_do_not_skip_warning", "test_all_enemy_simulations_stay_inside_board",
		"test_movement_is_slower_than_every_snake_difficulty",
		"test_all_thirty_cosmetic_variants_have_distinct_designs",
		"test_catalog_fallback_and_copies_are_safe", "test_bomb_urgent_boundary_uses_central_configuration",
		"test_actual_mobile_moves_match_requested_speed_increases",
		"test_actual_stationary_cycles_are_forty_to_sixty_percent_faster",
		"test_spawn_warning_keeps_a_full_second_of_reaction_time",
		"test_mobile_moves_keep_their_complete_warning_interval",
		"test_beetle_turns_after_three_successful_grid_moves",
		"test_beetle_turn_plan_is_stable_until_the_move",
		"test_chaser_intercepts_the_forward_path",
		"test_chaser_turn_does_not_replace_an_announced_move",
		"test_chaser_prediction_is_clipped_at_the_wall",
		"test_moving_enemies_wait_when_body_enters_planned_cell",
		"test_bomb_sixteen_cells_are_lethal_and_outer_ring_is_safe",
	]
	for case_name in cases:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if _failures.size() == before:
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Enemies / %s: %s" % [_case_name, message])


func _rules():
	var rules = Rules.new(24, 20, 17)
	rules.start_round()
	return rules


func _director(number: int, rules, seed_value: int = 17):
	var director = Director.new(seed_value)
	director.start_round(number, rules)
	return director


func _active(number: int, rules):
	var director = _director(number, rules)
	# One phase per call intentionally preserves a visible warning after a hitch.
	for index in range(30):
		if director.snapshot().phase in ["active", "countdown", "explosion"]:
			break
		director.advance_time(0.1, rules)
	return director


func _cells_unique(cells: Array) -> bool:
	var unique: Dictionary = {}
	for cell in cells:
		unique[cell] = true
	return unique.size() == cells.size()


func test_new_director_is_empty() -> void:
	var director = Director.new(1)
	_expect(director.snapshot().enemy_id == "" and director.reserved_cells().is_empty(), "Classic/idle scenes must have no enemy.")
	_expect(not director.hits_snake([Vector2i.ZERO]), "An absent enemy cannot kill.")


func test_only_configured_rounds_have_one_type() -> void:
	var rules = _rules()
	var director = Director.new(10)
	var ids: Dictionary = {1: "mine", 2: "beetle", 3: "chaser", 4: "bomb", 5: "thief",
		6: "frost", 7: "laser", 8: "teleport", 9: "spider", 10: "machine_worm", 11: "poison",
		12: "electric_beetle", 13: "projectile_hunter", 14: "rammer", 15: "shadow_snake", 16: "illusionist",
		17: "arsonist", 18: "gravity_core", 19: "summoner", 20: "chaos_hydra"}
	for number in range(1, 21):
		director.start_round(number, rules)
		_expect(director.snapshot().enemy_id == ids.get(number, ""), "Round %d must have exactly its configured normal actor or boss." % number)
	for number in [-3, 0, 21]:
		director.start_round(number, rules)
		_expect(director.snapshot().enemy_id == "", "An invalid round cannot generate an enemy.")


func test_seeded_spawns_are_reproducible() -> void:
	for number in range(1, 6):
		var rules = _rules()
		var first = _director(number, rules, 123)
		var second = _director(number, rules, 123)
		for index in range(25):
			_expect(first.snapshot() == second.snapshot(), "Matching seeds and grid inputs must produce matching state.")
			first.advance_time(0.1, rules)
			second.advance_time(0.1, rules)


func test_spawns_avoid_body_food_head_and_forward_lane() -> void:
	var rules = _rules()
	for seed_value in range(40):
		for number in range(1, 6):
			var director = _director(number, rules, seed_value)
			var cell: Vector2i = director.snapshot().cell
			_expect(rules.board.contains(cell), "A normal board must offer a bounded spawn.")
			_expect(not rules.snake.cells.has(cell) and cell != rules.food, "A spawn must avoid all Snake segments and current food.")
			_expect(absi(cell.x - rules.snake.head.x) + absi(cell.y - rules.snake.head.y) >= 4, "A spawn needs at least four Manhattan cells of reaction distance.")
			for offset in range(1, 4):
				_expect(cell != rules.snake.head + rules.snake.direction * offset, "The three forward cells must remain clear at spawn.")
			for announced in director.snapshot().warning_cells:
				_expect(not rules.snake.cells.has(announced) and announced != rules.food,
					"The complete enlarged warning area must avoid body and food.")
				_expect(absi(announced.x - rules.snake.head.x) + absi(announced.y - rules.snake.head.y) >= 4,
					"Every announced blast cell needs the same safe reaction distance as its actor.")


func test_nearly_full_board_waits_without_unfair_spawn() -> void:
	var rules = _rules()
	var cells: Array[Vector2i] = [Vector2i(12, 10)]
	for y in range(20):
		for x in range(24):
			if Vector2i(x, y) not in [Vector2i(12, 10), Vector2i(13, 10)]:
				cells.append(Vector2i(x, y))
	rules.snake.cells.assign(cells)
	rules.food = Vector2i(13, 10)
	for number in range(1, 6):
		var director = _director(number, rules)
		for index in range(10):
			var result: Dictionary = director.advance_time(0.2, rules)
			_expect(not result.lethal and not result.food_stolen, "No safe spawn must mean waiting, never a forced collision or theft.")
			_expect(director.snapshot().danger_cells.is_empty() and director.reserved_cells().is_empty(), "A crowded board cannot reserve unsafe cells.")


func test_warning_is_nonlethal() -> void:
	var rules = _rules()
	for number in range(1, 6):
		var director = _director(number, rules)
		var data: Dictionary = director.snapshot()
		_expect(not director.hits_snake([data.cell]) and data.danger_cells.is_empty(), "No initial warning/countdown may kill the player.")


func test_warning_rechecks_new_body_occupancy() -> void:
	for number in [1, 2, 3, 5]:
		var rules = _rules()
		var director = _director(number, rules)
		var cell: Vector2i = director.snapshot().cell
		rules.snake.cells.append(cell)
		director.advance_time(5.0, rules)
		_expect(not director.hits_snake(rules.snake.cells), "An occupied warning cell cannot become a sudden lethal obstacle.")
		_expect(not director.snapshot().danger_cells.has(cell), "Activation must recheck the entire current body, including its tail.")


func test_clear_removes_all_live_state() -> void:
	var rules = _rules()
	for number in range(1, 6):
		var director = _active(number, rules)
		director.clear()
		_expect(director.snapshot().enemy_id == "" and director.snapshot().danger_cells.is_empty() and director.snapshot().warning_cells.is_empty(), "Clear must remove actor, warning and attack cells.")
		_expect(director.reserved_cells().is_empty(), "Clear must release food reservations.")
		var before: Dictionary = director.snapshot()
		director.advance_time(100.0, rules)
		_expect(director.snapshot() == before, "Old time cannot revive a removed enemy.")


func test_invalid_deltas_do_not_advance() -> void:
	var rules = _rules()
	var director = _director(1, rules)
	var before: Dictionary = director.snapshot()
	for delta in [0.0, -1.0, NAN, INF, -INF]:
		var result: Dictionary = director.advance_time(delta, rules)
		_expect(director.snapshot() == before and not result.lethal and not result.food_stolen, "Invalid simulation time must be ignored.")


func test_start_round_discards_old_attack() -> void:
	var rules = _rules()
	var director = _active(4, rules)
	director.enemy.phase = "explosion"
	director.start_round(2, rules)
	_expect(director.snapshot().enemy_id == "beetle" and director.snapshot().danger_cells.is_empty(), "A new round cannot inherit an earlier bomb explosion.")
	_expect(director.snapshot().time == 0.0, "A new actor must begin with a clean phase timer.")


func test_snapshot_is_independent() -> void:
	var rules = _rules()
	var director = _active(1, rules)
	var before: Dictionary = director.snapshot()
	var copy: Dictionary = director.snapshot()
	copy.cell = Vector2i.ZERO
	copy.phase = "explosion"
	copy.warning_cells.append(Vector2i.ZERO)
	copy.danger_cells.clear()
	_expect(director.snapshot() == before, "Rendering snapshots and their arrays must not mutate live enemy state.")


func test_reserved_cells_are_bounded_unique() -> void:
	var rules = _rules()
	for number in range(1, 6):
		var director = _active(number, rules)
		var cells: Array = director.reserved_cells()
		_expect(_cells_unique(cells), "Reservations must not contain duplicate grid coordinates.")
		for cell in cells:
			_expect(rules.board.contains(cell), "Only bounded cells can reserve replacement food.")


func test_mine_becomes_lethal_only_after_warning() -> void:
	var rules = _rules()
	var director = _director(1, rules)
	var cell: Vector2i = director.snapshot().cell
	director.advance_time(0.2, rules)
	_expect(not director.hits_snake([cell]), "A short part of the warning must remain safe.")
	for index in range(20):
		if director.snapshot().phase == "active":
			break
		director.advance_time(0.1, rules)
	_expect(director.snapshot().phase == "active" and director.hits_snake([cell]), "A fully announced active mine is lethal on its occupied cells.")
	_expect(not director.hits_snake([cell + Vector2i.RIGHT * 2]), "The mine covers its four body cells, without a further invisible hitbox.")


func test_mine_contact_includes_body() -> void:
	var rules = _rules()
	var director = _active(1, rules)
	var cell: Vector2i = director.snapshot().cell
	_expect(director.hits_snake([Vector2i.ZERO, Vector2i.ONE, cell]), "A body segment touching a mine must count as contact.")


func test_mine_cycles_through_cooldown_and_warning() -> void:
	var rules = _rules()
	var director = _active(1, rules)
	var phases: Dictionary = {}
	for index in range(100):
		director.advance_time(0.1, rules)
		phases[director.snapshot().phase] = true
	_expect(phases.has("cooldown") and phases.has("warning") and phases.has("active"), "The mine must disappear, warn again and reactivate.")


func test_beetle_moves_one_cardinal_cell() -> void:
	var rules = _rules()
	var director = _active(2, rules)
	var start: Vector2i = director.snapshot().cell
	for index in range(25):
		director.advance_time(0.1, rules)
		var next: Vector2i = director.snapshot().cell
		var distance: int = absi(next.x - start.x) + absi(next.y - start.y)
		_expect(distance <= 1, "Each simulation step may move at most one cardinal cell.")
		if distance == 1:
			return
	_expect(false, "A beetle must eventually move on an unobstructed board.")


func test_beetle_turns_at_board_edge() -> void:
	var rules = _rules()
	var director = _active(2, rules)
	director.enemy.cell = Vector2i(22, 0)
	director.enemy.heading = Vector2i.RIGHT
	director.enemy.next_cell = Vector2i(21, 0)
	for index in range(30):
		director.advance_time(0.1, rules)
		_expect(rules.board.contains(director.snapshot().cell), "An edge turn must remain on the board.")
	_expect(director.snapshot().cell != Vector2i(22, 0), "An outward edge heading must reverse or turn inward.")


func test_beetle_announces_next_cell() -> void:
	var rules = _rules()
	var director = _active(2, rules)
	var data: Dictionary = director.snapshot()
	_expect(data.next_cell != data.cell and data.warning_cells.has(data.next_cell), "A moving beetle must reveal its next grid position.")
	for target: Vector2i in data.next_body_cells:
		_expect(data.warning_cells.has(target), "The entire next body must be marked before the move.")
		if not data.body_cells.has(target):
			_expect(not data.danger_cells.has(target), "Only overlap with the present body may already be lethal.")


func test_chaser_reduces_distance_without_diagonal_motion() -> void:
	var rules = _rules()
	var director = _active(3, rules)
	director.enemy.cell = Vector2i(0, 0)
	director.enemy.next_cell = Vector2i(1, 0)
	var previous: Vector2i = director.snapshot().cell
	var initial: int = absi(previous.x - rules.snake.head.x) + absi(previous.y - rules.snake.head.y)
	for index in range(30):
		director.advance_time(0.1, rules)
		var cell: Vector2i = director.snapshot().cell
		_expect(maxi(absi(cell.x - previous.x), absi(cell.y - previous.y)) <= 1, "A chase step cannot cut diagonally.")
		previous = cell
	_expect(absi(previous.x - rules.snake.head.x) + absi(previous.y - rules.snake.head.y) < initial, "The chaser must approach the stationary head.")


func test_chaser_contact_is_lethal() -> void:
	var rules = _rules()
	var director = _active(3, rules)
	_expect(director.hits_snake([director.snapshot().cell]), "An active chaser must collide on its body anchor.")


func test_bomb_warns_its_exact_square_before_explosion() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	director.enemy.cell = Vector2i(5, 5)
	var data: Dictionary = director.snapshot()
	_expect(data.body_cells.size() == 4 and data.warning_cells.size() == 16, "A two-by-two bomb must announce a complete four-by-four blast.")
	for y in range(-1, 3):
		for x in range(-1, 3):
			_expect(data.warning_cells.has(data.cell + Vector2i(x, y)), "Every body and immediately surrounding square cell must be announced.")


func test_bomb_countdown_is_nonlethal() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	var warnings: Array = director.snapshot().warning_cells
	director.advance_time(0.5, rules)
	_expect(not director.hits_snake(warnings), "A standing bomb and its countdown footprint are not yet dangerous.")


func test_bomb_explosion_matches_warning_and_checks_body() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	var warnings: Array = director.snapshot().warning_cells.duplicate()
	for index in range(80):
		if director.snapshot().phase == "explosion":
			break
		director.advance_time(0.1, rules)
	var data: Dictionary = director.snapshot()
	_expect(data.phase == "explosion" and data.danger_cells.size() == warnings.size(), "Only the announced area may turn lethal.")
	for cell in warnings:
		_expect(data.danger_cells.has(cell) and director.hits_snake([Vector2i(-1, -1), cell]), "Every visible blast cell must collide, including a body segment.")
	_expect(not director.hits_snake([data.cell + Vector2i(3, 3)]), "Cells beyond the announced square remain safe.")


func test_bomb_spawns_leave_full_blast_inside_board() -> void:
	var rules = _rules()
	for seed_value in range(30):
		var director = _director(4, rules, seed_value)
		director.enemy.phase = "explosion"
		var data: Dictionary = director.snapshot()
		_expect(data.danger_cells.size() in [9, 12, 16], "A bomb blast is a bounded four-by-four square, clipped at board edges.")
		for cell in data.danger_cells:
			_expect(rules.board.contains(cell), "A blast must never reach outside the physical grid.")


func test_bomb_explosion_expires_and_can_respawn() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	var saw_explosion: bool = false
	var saw_clear: bool = false
	var saw_new_countdown: bool = false
	for index in range(180):
		director.advance_time(0.1, rules)
		var data: Dictionary = director.snapshot()
		if data.phase == "explosion":
			saw_explosion = true
		elif saw_explosion and data.danger_cells.is_empty():
			saw_clear = true
			if data.phase in ["warning", "countdown"]:
				saw_new_countdown = true
	_expect(saw_explosion and saw_clear and saw_new_countdown, "The blast must expire completely before a new announced bomb.")


func test_thief_moves_toward_food() -> void:
	var rules = _rules()
	var director = _active(5, rules)
	director.enemy.cell = Vector2i.ZERO
	director.enemy.next_cell = Vector2i.RIGHT
	rules.food = Vector2i(8, 0)
	for index in range(6):
		director.advance_time(0.1, rules)
	var cell: Vector2i = director.snapshot().cell
	_expect(cell.x > 0 and cell.y == 0 and cell.x < 8, "The faster thief must approach food along the grid before reaching it.")


func test_thief_food_event_does_not_mutate_snake_score() -> void:
	var rules = _rules()
	var director = _active(5, rules)
	rules.food = Vector2i(2, 0)
	director.enemy.cell = Vector2i(1, 0)
	director.enemy.next_cell = rules.food
	var cells: Array = rules.snake.cells.duplicate()
	var score: int = rules.score
	var reported: bool = false
	for index in range(30):
		var result: Dictionary = director.advance_time(0.1, rules)
		reported = reported or result.food_stolen
		_expect(not result.lethal, "A theft event is economic and cannot kill.")
		if reported:
			break
	_expect(reported, "Reaching food must produce a theft event for the controller.")
	_expect(rules.snake.cells == cells and rules.score == score, "Enemy logic cannot grow, move or score for the player.")


func test_thief_contact_is_never_lethal() -> void:
	var rules = _rules()
	var director = _active(5, rules)
	for phase in ["warning", "active", "cooldown"]:
		director.enemy.phase = phase
		_expect(not director.hits_snake([director.enemy.cell]) and director.snapshot().danger_cells.is_empty(), "The apple thief must remain nonlethal in every phase.")


func test_long_frames_do_not_skip_warning() -> void:
	var rules = _rules()
	for number in range(1, 6):
		var director = _director(number, rules)
		director.advance_time(100.0, rules)
		var data: Dictionary = director.snapshot()
		_expect(data.phase not in ["cooldown", "waiting"], "One huge frame cannot consume a complete announced attack and erase it unseen.")


func test_all_enemy_simulations_stay_inside_board() -> void:
	var rules = _rules()
	for number in range(1, 6):
		var director = _director(number, rules)
		for index in range(400):
			director.advance_time(0.1, rules)
			var data: Dictionary = director.snapshot()
			for cell in data.warning_cells + data.danger_cells + director.reserved_cells():
				_expect(rules.board.contains(cell), "Moving, warning and attacking coordinates must stay on the original board.")


func test_movement_is_slower_than_every_snake_difficulty() -> void:
	for enemy_id in ["beetle", "chaser", "thief"]:
		var interval: float = Balance.parameters_for(enemy_id).step_seconds
		_expect(interval > 0.18, "The doubled beetle/thief and unchanged chaser remain slower than easy Snake.")
	_expect(Balance.SPAWN_WARNING_SECONDS >= 1.0 and Balance.BOMB_COUNTDOWN_SECONDS >= 3.0, "Spawns and bombs retain their visible reaction interval.")


func test_all_thirty_cosmetic_variants_have_distinct_designs() -> void:
	var designs: Dictionary = {}
	var original_ids: Array[String] = ["mine", "beetle", "chaser", "bomb", "thief"]
	_expect(Catalog.BACKGROUND_IDS.size() == 6, "All five original types must still cover the existing six worlds.")
	for enemy_id in original_ids:
		for theme_id in Catalog.BACKGROUND_IDS:
			var data: Dictionary = Catalog.appearance(enemy_id, theme_id)
			_expect(data.enemy_id == enemy_id and data.background_id == theme_id and not data.label.is_empty(), "A cosmetic entry must preserve its requested type and world.")
			_expect(data.design != "themed_core" and not designs.has(data.design), "Every currently requested pair requires its own finished design.")
			designs[data.design] = true
			for field in ["body", "shade", "accent", "detail", "outline", "rim"]:
				_expect(data[field] is Color and data[field].a > 0.0, "Each design needs visible palette and edge colors.")
			_expect(data.outline.get_luminance() < 0.1 and data.rim.get_luminance() > 0.5, "Dual light/dark edging must remain available on every world.")
	_expect(designs.size() == 30, "The catalog must contain all thirty finished enemy/world combinations.")


func test_catalog_fallback_and_copies_are_safe() -> void:
	for theme_id in Catalog.BACKGROUND_IDS:
		var fallback: Dictionary = Catalog.appearance("future", theme_id)
		_expect(fallback.design == "themed_core" and fallback.background_id == theme_id and not fallback.motif.is_empty(), "A later type must inherit the chosen world's fallback motif.")
	var first: Dictionary = Catalog.appearance("mine", "classic")
	first.body = Color.TRANSPARENT
	first.design = "modified"
	_expect(Catalog.appearance("mine", "classic").design != "modified", "Editing a returned palette cannot alter the central catalog.")
	_expect(Catalog.appearance("mine", "unknown").background_id == "classic", "Unknown backgrounds must use the existing default world.")


func test_bomb_urgent_boundary_uses_central_configuration() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	director.enemy.phase = "countdown"
	director.enemy.phase_left = Balance.BOMB_URGENT_SECONDS + 0.01
	_expect(not director.snapshot().urgent, "Urgency must remain off before the configured final interval.")
	director.enemy.phase_left = Balance.BOMB_URGENT_SECONDS
	_expect(director.snapshot().urgent, "The urgency boundary must use the shared balance parameter.")
	director.enemy.phase = "explosion"
	_expect(not director.snapshot().urgent, "Urgency is a countdown phase, never a second attack phase.")


func test_actual_mobile_moves_match_requested_speed_increases() -> void:
	var previous_intervals: Dictionary = {2: 0.8 / 1.5, 3: 0.85 / 1.5, 5: 0.75 / 1.5}
	for number in [2, 3, 5]:
		var rules = _rules()
		var director = _active(number, rules)
		director.enemy.cell = Vector2i(2, 2)
		director.enemy.next_cell = Vector2i(3, 2)
		director.enemy.heading = Vector2i.RIGHT
		director.enemy.phase_left = Balance.parameters_for(director.snapshot().enemy_id).step_seconds
		var start: Vector2i = director.snapshot().cell
		var elapsed_seconds: float = 0.0
		while director.snapshot().cell == start and elapsed_seconds < 1.0:
			director.advance_time(0.0005, rules)
			elapsed_seconds += 0.0005
		var expected: float = float(previous_intervals[number]) / (2.0 if number in [2, 5] else 1.0)
		_expect(absf(elapsed_seconds - expected) <= 0.0006, "Observed %s interval %.4f must match %.4f: beetle/thief twice as fast, chaser unchanged." % [director.snapshot().enemy_id, elapsed_seconds, expected])
		_expect(absi(director.snapshot().cell.x - start.x) + absi(director.snapshot().cell.y - start.y) == 1, "Increased cadence still performs one cardinal move per boundary.")


func test_actual_stationary_cycles_are_forty_to_sixty_percent_faster() -> void:
	var old_cycles: Dictionary = {1: 5.1, 4: 7.5}
	for number in [1, 4]:
		var rules = _rules()
		var director = _director(number, rules)
		var elapsed_seconds: float = 0.0
		var left_initial_warning: bool = false
		var reached_new_warning: bool = false
		while elapsed_seconds < 9.0:
			director.advance_time(0.01, rules)
			elapsed_seconds += 0.01
			var phase: String = director.snapshot().phase
			if phase != "warning":
				left_initial_warning = true
			elif left_initial_warning:
				reached_new_warning = true
				break
		var rate_increase: float = float(old_cycles[number]) / elapsed_seconds
		_expect(reached_new_warning and rate_increase >= 1.4 and rate_increase <= 1.6,
			"Observed %s warning-to-warning cycles must be 40-60%% more frequent; measured factor %.4f." % [director.snapshot().enemy_id, rate_increase])


func test_spawn_warning_keeps_a_full_second_of_reaction_time() -> void:
	for number in range(1, 6):
		var rules = _rules()
		var director = _director(number, rules)
		director.advance_time(0.99, rules)
		_expect(director.snapshot().phase == "warning" and director.snapshot().danger_cells.is_empty(),
			"Faster spawning must never activate an actor before a full second of warning.")
		director.advance_time(0.01, rules)
		_expect(director.snapshot().phase == "warning", "The configured 1.1s warning must still remain visible at exactly 1.0s.")


func test_mobile_moves_keep_their_complete_warning_interval() -> void:
	for number in [2, 3, 5]:
		var rules = _rules()
		var director = _active(number, rules)
		director.enemy.cell = Vector2i(2, 2)
		director.enemy.next_cell = Vector2i(3, 2)
		var interval: float = Balance.parameters_for(director.snapshot().enemy_id).step_seconds
		director.enemy.phase_left = interval
		var start: Vector2i = director.snapshot().cell
		var announced: Vector2i = director.snapshot().next_cell
		director.advance_time(interval * 0.5, rules)
		_expect(director.snapshot().cell == start and director.snapshot().next_cell == announced,
			"Every moving type must preserve its announced destination until its configured boundary.")
		director.advance_time(interval * 0.5 - 0.001, rules)
		_expect(director.snapshot().cell == start, "A move cannot happen before its full configured interval.")
		director.advance_time(0.001, rules)
		_expect(director.snapshot().cell == announced, "The eventual move must use the destination that was actually announced.")


func _beetle_in_open_space(rules):
	var director = _active(2, rules)
	director.enemy.cell = Vector2i(5, 5)
	director.enemy.next_cell = Vector2i(6, 5)
	director.enemy.heading = Vector2i.RIGHT
	director.enemy._steps_since_turn = 0
	director.enemy.phase_left = Balance.BEETLE_STEP_SECONDS
	return director


func test_beetle_turns_after_three_successful_grid_moves() -> void:
	var rules = _rules()
	var director = _beetle_in_open_space(rules)
	for index in range(3):
		var announced: Vector2i = director.snapshot().next_cell
		director.advance_time(director.enemy.movement_seconds(Balance.BEETLE_STEP_SECONDS), rules)
		var data: Dictionary = director.snapshot()
		_expect(data.cell == announced, "Each beetle move must execute the previously visible destination.")
		if index < 2:
			_expect(data.heading == Vector2i.RIGHT, "The initial three-cell patrol remains a predictable straight line.")
	var final: Dictionary = director.snapshot()
	_expect(final.cell == Vector2i(8, 5) and final.next_cell.x == 8 and absi(final.next_cell.y - 5) == 1,
		"After three steps the beetle must announce a 90-degree interior turn, before reaching a wall.")
	_expect(final.warning_cells.has(final.next_cell), "The more frequent turn requires a full visible destination warning.")


func test_beetle_turn_plan_is_stable_until_the_move() -> void:
	var rules = _rules()
	var director = _beetle_in_open_space(rules)
	for index in range(3):
		director.advance_time(director.enemy.movement_seconds(Balance.BEETLE_STEP_SECONDS), rules)
	var announced: Vector2i = director.snapshot().next_cell
	var start: Vector2i = director.snapshot().cell
	director.advance_time(director.enemy.movement_seconds(Balance.BEETLE_STEP_SECONDS) * 0.5, rules)
	_expect(director.snapshot().cell == start and director.snapshot().next_cell == announced,
		"A faster patrol may not change its announced turn halfway through the warning.")
	director.advance_time(director.enemy.movement_seconds(Balance.BEETLE_STEP_SECONDS) * 0.5, rules)
	_expect(director.snapshot().cell == announced, "A planned turn must still land on the announced grid cell.")


func _chaser_interception_fixture(rules):
	rules.snake.cells.assign([Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10)])
	rules.snake.direction = Vector2i.RIGHT
	var director = _active(3, rules)
	director.enemy.cell = Vector2i(14, 9)
	director.enemy.next_cell = director.enemy.cell
	director.enemy.phase_left = 0.001
	director.advance_time(0.001, rules)
	return director


func test_chaser_intercepts_the_forward_path() -> void:
	var rules = _rules()
	var director = _chaser_interception_fixture(rules)
	var data: Dictionary = director.snapshot()
	_expect(data.next_cell == Vector2i(13, 9),
		"The full-size chaser must still move toward its two-cell forward interception point.")
	_expect(data.warning_cells.has(data.next_cell) and data.cell == Vector2i(14, 9),
		"Interception must only prepare an announced cardinal move; it cannot teleport to the future path.")


func test_chaser_turn_does_not_replace_an_announced_move() -> void:
	var rules = _rules()
	var director = _chaser_interception_fixture(rules)
	var announced: Vector2i = director.snapshot().next_cell
	var start: Vector2i = director.snapshot().cell
	rules.snake.direction = Vector2i.UP
	director.advance_time(director.enemy._step_seconds * 0.5, rules)
	_expect(director.snapshot().cell == start and director.snapshot().next_cell == announced,
		"A Snake direction change must not secretly replace the chaser's already announced attack.")
	director.advance_time(director.enemy._step_seconds * 0.5, rules)
	_expect(director.snapshot().cell == announced, "The old visible destination must be executed before a new prediction is planned.")
	_expect(director.snapshot().warning_cells.has(director.snapshot().next_cell), "The next prediction needs its own new warning interval.")


func test_chaser_prediction_is_clipped_at_the_wall() -> void:
	var rules = _rules()
	rules.snake.cells.assign([Vector2i(23, 19), Vector2i(22, 19), Vector2i(21, 19)])
	rules.snake.direction = Vector2i.DOWN
	var director = _active(3, rules)
	director.enemy.cell = Vector2i(19, 17)
	director.enemy.next_cell = director.enemy.cell
	director.enemy.phase_left = 0.001
	director.advance_time(0.001, rules)
	_expect(director.snapshot().next_cell == Vector2i(20, 17),
		"At the bottom wall the chaser must plan toward the last valid Snake path cell, not an off-board prediction.")


func test_moving_enemies_wait_when_body_enters_planned_cell() -> void:
	for number in [2, 3, 5]:
		var rules = _rules()
		var director = _active(number, rules)
		director.enemy.cell = Vector2i(6, 6)
		director.enemy.next_cell = Vector2i(7, 6)
		director.enemy.phase_left = 0.001
		rules.snake.cells.append(Vector2i(7, 6))
		director.advance_time(0.001, rules)
		_expect(director.snapshot().cell == Vector2i(6, 6),
			"Increased speed must not move through a body segment that entered an announced destination.")


func test_bomb_sixteen_cells_are_lethal_and_outer_ring_is_safe() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	director.enemy.cell = Vector2i(5, 5)
	director.enemy.phase = "explosion"
	_expect(director.snapshot().danger_cells.size() == 16, "The blast must contain exactly sixteen cells.")
	for y in range(-2, 4):
		for x in range(-2, 4):
			var sample: Array[Vector2i] = [Vector2i(5, 5) + Vector2i(x, y)]
			_expect(director.hits_snake(sample) == (x >= -1 and x <= 2 and y >= -1 and y <= 2), "The complete four-by-four square must collide, with its outer ring safe.")
