extends RefCounted
## Raster and attack-contract checks for the final survival boss.
## Explicit fixtures target lifetime boundaries and complete queued escape routes.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Hydra = preload("res://scripts/enemies/chaos_hydra_boss.gd")
const Balance = preload("res://scripts/enemies/hydra_balance.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for case_name in [
		"test_only_round_twenty_creates_the_final_boss",
		"test_intro_reserves_all_forty_eight_cells_without_lethal_contact",
		"test_core_and_three_heads_have_exact_separate_collision_hulls",
		"test_extreme_spawn_uses_the_complete_enlarged_footprint",
		"test_each_collision_cell_can_kill_a_trailing_player_segment",
		"test_spawn_revalidation_covers_a_head_outer_corner",
		"test_no_safe_spawn_waits_without_forcing_contact",
		"test_independent_cardinal_movements_remain_announced_and_bounded",
		"test_an_announced_head_arrival_catches_a_newly_entered_segment",
		"test_phase_boundaries_and_speed_caps_use_real_elapsed_time",
		"test_phase_boundary_preserves_unspent_movement_fraction",
		"test_seeded_reproduction_invalid_time_and_monotonic_clock",
		"test_snapshot_copies_cannot_edit_nested_geometry_or_attacks",
		"test_area_warning_activation_and_expiry_cover_the_whole_group",
		"test_occupied_area_warning_cancels_the_whole_group",
		"test_projectile_charge_warns_a_complete_aimed_board_ray",
		"test_fired_projectile_keeps_its_original_straight_path",
		"test_projectile_volley_and_simultaneous_count_are_bounded",
		"test_projectile_cannot_materialize_under_a_player_segment",
		"test_summons_warn_free_cells_then_pursue_and_expire",
		"test_announced_summon_step_can_catch_a_newly_entered_segment",
		"test_phase_two_blocks_warn_activate_and_expire_independently",
		"test_coordinator_allows_one_two_and_three_distinct_heads",
		"test_phase_one_round_robin_teaches_each_head_without_overlap",
		"test_summon_planning_includes_warned_creatures_in_its_cap",
		"test_reserved_cells_and_active_danger_limits_are_enforced",
		"test_queued_escape_is_preserved_without_consuming_input",
		"test_long_snake_only_distant_exit_cannot_be_closed",
		"test_escape_search_allows_the_tail_to_vacate",
		"test_existing_warnings_are_included_in_combination_safety",
		"test_existing_active_contact_wins_over_later_expiry",
		"test_large_slice_preserves_every_fresh_warning_duration",
		"test_full_board_safety_does_not_mutate_a_long_snake",
		"test_finish_restart_and_clear_remove_all_owned_hazards",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Chaos Hydra / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 2720)
	rules.start_round()
	rules.food = Vector2i(21, 17)
	return rules


func _actor(rules, seed_value: int = 2720, active: bool = true):
	var actor = Hydra.new(seed_value)
	actor.set_player_step_seconds(0.12)
	actor.start(rules)
	if active:
		actor.begin_fight(rules)
	return actor


func _park(actor) -> void:
	actor._core_left = 1000.0
	actor._head_left.assign([1000.0, 1000.0, 1000.0])
	actor._attack_left = 1000.0


func _fixture(rules, seed_value: int = 2720):
	# Keep known real hulls below a freely navigable projectile/area corridor.
	var actor = _actor(rules, seed_value)
	actor.core = actor._part(Vector2i(14, 12), 4)
	actor.heads = actor._initial_heads(Vector2i(14, 12))
	actor.previous_core = actor.core.duplicate(true)
	actor.next_core = actor.core.duplicate(true)
	actor.previous_heads = actor.heads.duplicate(true)
	actor.next_heads = actor.heads.duplicate(true)
	actor.cell = actor.core.cell
	actor.next_cell = actor.cell
	_park(actor)
	return actor


func _unique(cells: Array) -> bool:
	var seen: Dictionary = {}
	for spot in cells:
		seen[spot] = true
	return seen.size() == cells.size()


func _square(anchor: Vector2i, size: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(size):
		for x in range(size):
			result.append(anchor + Vector2i(x, y))
	return result


func _free(actor, rules, count: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var reserved: Array = actor.reserved_cells()
	for y in range(rules.board.rows):
		for x in range(rules.board.columns):
			var spot := Vector2i(x, y)
			if reserved.has(spot) or rules.snake.cells.has(spot) or spot == rules.food:
				continue
			if absi(spot.x - rules.snake.head.x) + absi(spot.y - rules.snake.head.y) < 5:
				continue
			result.append(spot)
			if result.size() == count:
				return result
	return result


func _hits(actor, cells: Array) -> bool:
	var typed: Array[Vector2i] = []
	typed.assign(cells)
	return actor.hits_snake(typed)


func _area(actor, cells: Array[Vector2i], warning: float = 0.2, duration: float = 0.4) -> Dictionary:
	return actor._add_attack("hydra_area", 1, cells, warning, duration)


func _projectile_fixture(actor, rules) -> Dictionary:
	rules.snake.cells.assign([Vector2i(12, 4), Vector2i(11, 4), Vector2i(10, 4)])
	rules.snake.direction = Vector2i.RIGHT
	_expect(actor._plan_projectile(rules), "The open fixture permits a real aimed projectile charge.")
	for attack: Dictionary in actor.attacks:
		if attack.kind == "hydra_projectile":
			return attack
	return {}


func test_only_round_twenty_creates_the_final_boss() -> void:
	var rules = _rules()
	var director = Director.new(2720)
	director.start_round(20, rules)
	_expect(director.actors.size() == 1 and director.snapshot().enemy_id == "chaos_hydra", "Only the final round creates exactly one Hydra.")
	for number in range(1, 20):
		director.start_round(number, rules)
		_expect(director.snapshot().enemy_id != "chaos_hydra", "No earlier round may receive the final boss.")
	director.start_round(10, rules)
	_expect(director.snapshot().enemy_id == "machine_worm" and director.snapshot().segments.size() == 7, "The earlier boss keeps its existing identity and body.")
	for number in [0, 21]:
		director.start_round(number, rules)
		_expect(director.actors.is_empty(), "Invalid rounds cannot spawn a final boss or round twenty-one.")


func test_intro_reserves_all_forty_eight_cells_without_lethal_contact() -> void:
	var rules = _rules()
	var actor = _actor(rules, 2720, false)
	var state: Dictionary = actor.snapshot()
	_expect(state.phase == "intro" and state.body_cells.size() == 48 and state.heads.size() == 3, "The complete creature exists during its harmless introduction.")
	for spot: Vector2i in state.body_cells:
		_expect(actor.warning_cells().has(spot) and actor.reserved_cells().has(spot) and not _hits(actor, [spot]), "Every materializing hull cell is visible/reserved but harmless.")
	var before: Dictionary = actor.snapshot()
	actor.advance_time(100.0, rules)
	_expect(actor.snapshot() == before and actor.danger_cells().is_empty(), "Pure actor logic cannot start the fight or clock by advancing intro time.")


func test_core_and_three_heads_have_exact_separate_collision_hulls() -> void:
	var actor = _actor(_rules())
	var state: Dictionary = actor.snapshot()
	var union: Array[Vector2i] = _square(state.core.cell, Balance.CORE_SIZE)
	_expect(state.core.size == Vector2i(Balance.CORE_SIZE, Balance.CORE_SIZE) and state.heads.size() == 3,
		"The central hull is six by six with exactly three heads.")
	var roles: Array[String] = []
	for part: Dictionary in state.heads:
		_expect(part.size == Vector2i(Balance.HEAD_SIZE, Balance.HEAD_SIZE), "Each independent head keeps its true two by two hull.")
		roles.append(part.role)
		union.append_array(_square(part.cell, Balance.HEAD_SIZE))
	_expect(roles == ["destruction", "projectile", "summon"] and _unique(union) and state.body_cells.size() == 48,
		"Three different roles and their disjoint hulls contribute exactly forty-eight cells.")
	for spot: Vector2i in union:
		_expect(state.body_cells.has(spot), "The complete core/head raster union is represented.")
	var harmless_gaps: int = 0
	for y in range(20):
		for x in range(24):
			var spot := Vector2i(x, y)
			if not union.has(spot):
				_expect(not _hits(actor, [spot]), "Decorative necks and enclosing rectangle add no hidden collision cells.")
				harmless_gaps += 1
	_expect(harmless_gaps == 432 and state.decorative_necks.size() == 3, "The remaining board and three decorative necks remain traversable.")

func test_extreme_spawn_uses_the_complete_enlarged_footprint() -> void:
	var rules = _rules()
	var actor = Hydra.new(2720)
	actor.configure_difficulty("extreme")
	actor.start(rules)
	var state: Dictionary = actor.snapshot()
	var expected_cells: int = (Balance.EXTREME_CORE_SIZE.x * Balance.EXTREME_CORE_SIZE.y
		+ Balance.HEAD_COUNT * Balance.HEAD_SIZE * Balance.HEAD_SIZE)
	_expect(state.phase == "intro" and state.core.size == Balance.EXTREME_CORE_SIZE
		and state.body_cells.size() == expected_cells and _unique(state.body_cells),
		"Extreme difficulty spawns its enlarged, non-overlapping core and heads.")
	for spot: Vector2i in state.body_cells:
		_expect(spot.x >= 0 and spot.y >= 0 and spot.x < rules.board.columns
			and spot.y < rules.board.rows and not rules.snake.cells.has(spot),
			"Every extreme spawn cell stays in the board and clear of the snake.")


func test_each_collision_cell_can_kill_a_trailing_player_segment() -> void:
	var actor = _actor(_rules())
	for spot: Vector2i in actor.snapshot().body_cells:
		_expect(_hits(actor, [Vector2i(23, 19), spot, Vector2i(22, 19)]), "Any core or head cell kills a trailing segment without requiring head contact.")


func test_spawn_revalidation_covers_a_head_outer_corner() -> void:
	var rules = _rules()
	var actor = _actor(rules, 2720, false)
	var corner: Vector2i = actor.snapshot().heads[2].cell + Vector2i.ONE
	rules.snake.cells.append(corner)
	actor.begin_fight(rules)
	_expect(not actor.danger_cells().has(corner) and not _hits(actor, [corner]), "Finishing the intro rechecks all head corners against every player segment.")


func test_no_safe_spawn_waits_without_forcing_contact() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	var actor = _actor(rules)
	for tick in range(4):
		var event: Dictionary = actor.advance_time(1.0, rules)
		_expect(not event.lethal and actor.danger_cells().is_empty() and actor.reserved_cells().is_empty(), "An occupied board waits rather than forcing a lethal spawn.")


func test_independent_cardinal_movements_remain_announced_and_bounded() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor._attack_left = 1000.0
	var moved_heads: Dictionary = {}
	var core_steps: int = 0
	for tick in range(300):
		var before: Dictionary = actor.snapshot()
		actor.advance_time(0.05, rules)
		var after: Dictionary = actor.snapshot()
		if after.core.cell != before.core.cell:
			core_steps += 1
			_expect(after.core.cell == before.next_core.cell, "The core commits its already announced cell.")
		for index in range(3):
			var difference: Vector2i = after.heads[index].cell - before.heads[index].cell
			_expect(absi(difference.x) + absi(difference.y) <= 1, "An independent head never teleports or moves diagonally.")
			if difference != Vector2i.ZERO:
				moved_heads[index] = true
				_expect(after.heads[index].cell == before.next_heads[index].cell, "A head arrives at its own visible promised cell.")
		_expect(after.body_cells.size() == 48 and _unique(after.body_cells), "Moving parts remain distinct complete hulls.")
		for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells"]:
			_expect(_unique(after[key]), "A raster snapshot contains no duplicate " + key)
			for spot: Vector2i in after[key]:
				_expect(rules.board.contains(spot), "Every real and proposed hull/effect stays inside the unchanged board.")
	_expect(core_steps > 0 and moved_heads.size() == 3, "The observation includes real movement from the core and every head.")


func test_an_announced_head_arrival_catches_a_newly_entered_segment() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor._attack_left = 1000.0
	var state: Dictionary = actor.snapshot()
	var target := Vector2i(-1, -1)
	var head_index: int = -1
	for index in range(3):
		for spot: Vector2i in _square(state.next_heads[index].cell, Balance.HEAD_SIZE):
			if not state.body_cells.has(spot):
				target = spot
				head_index = index
	_expect(head_index >= 0 and actor.warning_cells().has(target), "The fixture must include a genuinely new announced head edge.")
	if head_index < 0:
		return
	actor._core_left = 1000.0
	actor._head_left.assign([1000.0, 1000.0, 1000.0])
	actor._head_left[head_index] = 0.1
	rules.snake.cells[1] = target
	var event: Dictionary = actor.advance_time(0.1, rules)
	_expect(event.lethal and actor.danger_cells().has(target), "An actual warned head arrival can catch a player segment that enters after planning.")


func test_phase_boundaries_and_speed_caps_use_real_elapsed_time() -> void:
	var actor = _actor(_rules())
	var first_speed: float = actor.snapshot().move_seconds
	for boundary in [[0.0, 1], [19.999, 1], [20.0, 2], [39.999, 2], [40.0, 3], [59.999, 3]]:
		actor.set_round_elapsed_seconds(boundary[0])
		_expect(actor.snapshot().boss_phase == boundary[1] and actor.snapshot().major_attack_limit == boundary[1], "Exact remaining-time boundaries select their phase and central concurrency cap.")
	_expect(float(actor.snapshot().move_seconds) < first_speed, "The final phase increases real core movement speed.")


func test_phase_boundary_preserves_unspent_movement_fraction() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	actor.set_round_elapsed_seconds(19.9)
	actor._core_left = 1.0
	actor.advance_time(0.1, rules)
	_expect(actor.boss_phase == 2 and is_equal_approx(actor._core_left, 0.9 * Balance.CORE_STEP_SECONDS[1] / Balance.CORE_STEP_SECONDS[0]),
		"The interval ending at a phase boundary uses the previous speed and rescales only its unspent fraction.")


func test_seeded_reproduction_invalid_time_and_monotonic_clock() -> void:
	var rules = _rules()
	var first = _actor(rules, 91)
	var second = _actor(rules, 91)
	for tick in range(100):
		_expect(first.snapshot() == second.snapshot(), "Equal seed and observations reproduce body/head/attack choices.")
		first.advance_time(0.05, rules)
		second.advance_time(0.05, rules)
	var before: Dictionary = first.snapshot()
	for delta in [0.0, -1.0, NAN, INF, -INF]:
		first.advance_time(delta, rules)
		_expect(first.snapshot() == before, "Invalid or nonpositive deltas cannot alter state.")
	first.set_round_elapsed_seconds(40.0)
	first.set_round_elapsed_seconds(0.0)
	_expect(first.boss_phase == 3 and first.round_elapsed_seconds == 40.0, "A stale synchronization cannot move the boss clock backwards.")


func test_snapshot_copies_cannot_edit_nested_geometry_or_attacks() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	_area(actor, _free(actor, rules, 2))
	var original: Dictionary = actor.snapshot()
	var copy: Dictionary = actor.snapshot()
	copy.core.cell = Vector2i(-1, -1)
	copy.heads[0].cell = Vector2i(-1, -1)
	copy.attacks[0].cells.clear()
	for key in ["body_cells", "next_body_cells", "heads", "attacks", "projectiles", "summons", "blocks", "effect_cells", "warning_cells", "danger_cells"]:
		copy[key].clear()
	_expect(actor.snapshot() == original, "Nested snapshots given to rendering cannot edit gameplay geometry or attacks.")


func test_area_warning_activation_and_expiry_cover_the_whole_group() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var cells: Array[Vector2i] = _free(actor, rules, 3)
	_area(actor, cells)
	for spot: Vector2i in cells:
		_expect(actor.warning_cells().has(spot) and not _hits(actor, [spot]), "Every area cell is warned without early lethality.")
	actor.advance_time(0.2, rules)
	for spot: Vector2i in cells:
		_expect(_hits(actor, [spot]), "The entire promised area activates atomically.")
	_expect(actor.attacks.size() == 1 and is_equal_approx(float(actor.attacks[0].remaining), 0.4), "Activation preserves the full active lifetime.")
	actor.advance_time(0.4, rules)
	for spot: Vector2i in cells:
		_expect(not actor.danger_cells().has(spot) and not actor.reserved_cells().has(spot), "Expiry removes both danger and food reservations.")


func test_occupied_area_warning_cancels_the_whole_group() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var cells: Array[Vector2i] = _free(actor, rules, 3)
	_area(actor, cells)
	rules.snake.cells[1] = cells[2]
	actor.advance_time(0.2, rules)
	for spot: Vector2i in cells:
		_expect(not actor.danger_cells().has(spot), "A newly occupied warned field cancels the whole unsafe area instead of spawning under a segment.")


func test_projectile_charge_warns_a_complete_aimed_board_ray() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var attack: Dictionary = _projectile_fixture(actor, rules)
	if attack.is_empty():
		return
	_expect(attack.phase == "warning" and attack.remaining == Balance.PROJECTILE_WARNING_SECONDS[0]
		and attack.path.has(rules.snake.head), "The charge aims at the current real head, with its full configured warning.")
	_expect(attack.path == attack.future_cells and attack.path.size() > 3, "Warning reserves the full future flight path rather than just the muzzle.")
	for spot: Vector2i in attack.path:
		_expect(actor.warning_cells().has(spot) and not actor.danger_cells().has(spot) and rules.board.contains(spot), "Every complete future projectile cell is visibly warned and harmless.")
	var last: Vector2i = attack.path.back()
	_expect(last.x == 0 or last.x == 23 or last.y == 0 or last.y == 19, "The warned fixed ray extends to its board exit.")


func test_fired_projectile_keeps_its_original_straight_path() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var attack: Dictionary = _projectile_fixture(actor, rules)
	if attack.is_empty():
		return
	var path: Array = attack.path.duplicate()
	var axis: Vector2 = attack.axis
	rules.snake.cells.assign([Vector2i(3, 4), Vector2i(2, 4), Vector2i(1, 4)])
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(actor.projectiles.size() == 1, "A finished real charge creates one first-phase projectile.")
	for index in range(path.size()):
		if actor.projectiles.is_empty():
			_expect(false, "The shot cannot disappear before reaching its announced last cell.")
			break
		var shot: Dictionary = actor.projectiles[0]
		_expect(shot.cell == path[index] and shot.axis == axis and shot.path == path, "Moving the Snake after the charge never changes the original shot direction or cell ray.")
		if index > 0:
			var difference: Vector2i = path[index] - path[index - 1]
			_expect(maxi(absi(difference.x), absi(difference.y)) == 1, "A flight step follows the rasterized straight ray without skipping a cell.")
		actor._tick_projectiles(float(shot.duration), rules)
	_expect(actor.projectiles.is_empty(), "The shot disappears immediately after its final in-board cell.")


func test_projectile_volley_and_simultaneous_count_are_bounded() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	actor.set_round_elapsed_seconds(40.0)
	var attack: Dictionary = _projectile_fixture(actor, rules)
	if attack.is_empty():
		return
	rules.snake.cells.assign([Vector2i(3, 4), Vector2i(2, 4), Vector2i(1, 4)])
	_expect(attack.shots_left == 3, "Final phase charges the configured finite three-shot volley.")
	actor._tick_attacks(attack.warning_duration, rules)
	actor._tick_attacks(attack.volley_seconds, rules)
	actor._tick_attacks(attack.volley_seconds, rules)
	_expect(actor.projectiles.size() == 3 and int(attack.shots_left) == 0, "The final volley emits successive shots without exceeding its finite count.")
	for shot: Dictionary in actor.projectiles:
		_expect(shot.path == attack.path and shot.axis == attack.axis, "A volley retains the one fully announced fixed trajectory.")
	actor.attacks.clear()
	while actor.projectiles.size() < Balance.PROJECTILE_MAX_COUNT:
		actor.projectiles.append(actor.projectiles[0].duplicate(true))
	_expect(not actor._plan_projectile(rules) and actor.projectiles.size() == Balance.PROJECTILE_MAX_COUNT, "The central simultaneous projectile limit prevents another charge.")


func test_projectile_cannot_materialize_under_a_player_segment() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var attack: Dictionary = _projectile_fixture(actor, rules)
	if attack.is_empty():
		return
	rules.snake.cells[1] = attack.path[0]
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(actor.projectiles.is_empty() and actor.attacks.is_empty(), "A newly occupied muzzle cancels the charged shot instead of creating instant contact.")


func test_summons_warn_free_cells_then_pursue_and_expire() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	_expect(actor._plan_summon(rules), "The open board permits the summoning head's real attack.")
	if actor.attacks.is_empty():
		return
	var attack: Dictionary = actor.attacks[0]
	_expect(attack.spawn_cells.size() == 1 and attack.phase == "warning", "Phase one introduces one warned creature.")
	for spot: Vector2i in attack.spawn_cells:
		_expect(not rules.snake.cells.has(spot) and spot != rules.food and actor.warning_cells().has(spot), "Summons choose fully announced free cells.")
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(actor.summons.size() == 1, "The creature activates only after the complete warning.")
	if actor.summons.is_empty():
		return
	var creature: Dictionary = actor.summons[0]
	var before_distance: int = absi(creature.cell.x - rules.snake.head.x) + absi(creature.cell.y - rules.snake.head.y)
	_expect(float(creature.move_seconds) > 0.12 and creature.next_cell != creature.cell, "A summoned creature pursues slowly with a real planned step.")
	actor._tick_summons(float(creature.move_seconds), rules)
	creature = actor.summons[0]
	var after_distance: int = absi(creature.cell.x - rules.snake.head.x) + absi(creature.cell.y - rules.snake.head.y)
	_expect(after_distance < before_distance, "An unobstructed summoned creature takes a real step toward the player.")
	actor._tick_summons(Balance.SUMMON_LIFETIME_SECONDS, rules)
	_expect(actor.summons.is_empty(), "Summons have a finite real lifetime.")
	actor._tick_attacks(0.001, rules)
	_expect(actor.attacks.is_empty(), "The expired final summon releases its owning attack group.")


func test_announced_summon_step_can_catch_a_newly_entered_segment() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var creature: Dictionary = {"id": 91, "group_id": 90, "cell": Vector2i(3, 15), "previous_cell": Vector2i(3, 15),
		"next_cell": Vector2i(4, 15), "heading": Vector2i.RIGHT, "phase": "active", "remaining": 5.0,
		"duration": 5.0, "move_seconds": 0.95, "move_left": 0.95}
	actor.summons.append(creature)
	_expect(actor.warning_cells().has(creature.next_cell) and not actor.danger_cells().has(creature.next_cell), "The creature's incoming cell is visible before its movement.")
	rules.snake.cells[1] = creature.next_cell
	_expect(actor._tick_summons(0.95, rules), "A previously announced creature step can hit a newly arrived trailing segment.")


func test_phase_two_blocks_warn_activate_and_expire_independently() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	actor.set_round_elapsed_seconds(20.0)
	_expect(actor._plan_summon(rules), "The second phase can plan a combined summon/block attack.")
	if actor.attacks.is_empty():
		return
	var attack: Dictionary = actor.attacks[0]
	var cells: Array = attack.blocks.duplicate()
	_expect(cells.size() == 2 and attack.spawn_cells.size() == 2, "The configured second phase adds two creatures and two temporary blocked cells.")
	for spot: Vector2i in cells:
		_expect(actor.warning_cells().has(spot) and not actor.danger_cells().has(spot), "Every block has the same full visible pre-activation warning.")
	actor._tick_attacks(attack.warning_duration, rules)
	for spot: Vector2i in cells:
		_expect(actor.danger_cells().has(spot), "All warned blocks become dangerous together.")
	actor._tick_attacks(Balance.BLOCK_ACTIVE_SECONDS, rules)
	for spot: Vector2i in cells:
		_expect(not actor.danger_cells().has(spot), "Blocks expire while their finite summons can still remain active.")
	_expect(actor.summons.size() == 2 and attack.blocks.is_empty(), "Temporary blocking and creature lifetime are separate clocks.")


func test_coordinator_allows_one_two_and_three_distinct_heads() -> void:
	for phase_number in range(1, 4):
		var observed: int = 0
		for seed_value in range(6):
			var rules = _rules()
			var actor = _fixture(rules, seed_value)
			rules.snake.cells.assign([Vector2i(12, 4), Vector2i(11, 4), Vector2i(10, 4)])
			actor.set_round_elapsed_seconds(float((phase_number - 1) * 20))
			for attempt in range(9):
				actor._coordinate_attack(rules)
			var owners: Dictionary = {}
			for attack: Dictionary in actor.attacks:
				_expect(not owners.has(attack.head_id), "One head cannot own two overlapping major attacks.")
				owners[attack.head_id] = true
			_expect(actor.attacks.size() <= phase_number, "The phase coordinator respects the one/two/three-head concurrency cap.")
			observed = maxi(observed, actor.attacks.size())
		_expect(observed == phase_number, "An open fixture must demonstrate the actual allowed simultaneous-head count.")


func test_phase_one_round_robin_teaches_each_head_without_overlap() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	rules.snake.cells.assign([Vector2i(12, 4), Vector2i(11, 4), Vector2i(10, 4)])
	var observed: Array[int] = []
	for unused in range(3):
		_expect(actor._coordinate_attack(rules), "An open teaching fixture can plan the next distinct head attack.")
		if actor.attacks.is_empty():
			continue
		observed.append(actor.attacks[0].head_id)
		_expect(actor.attacks.size() == 1, "The first phase keeps one major attack at a time.")
		_expect(not actor._coordinate_attack(rules) and actor.attacks.size() == 1, "A still-busy first-phase slot cannot be overlapped by another head.")
		actor.attacks.clear()
	_expect(observed == [1, 2, 3], "The teaching coordinator rotates through destruction, projectiles and summoning.")


func test_summon_planning_includes_warned_creatures_in_its_cap() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	actor.set_round_elapsed_seconds(40.0)
	_expect(actor._plan_summon(rules), "The final phase can reserve a three-creature wave.")
	_expect(actor._warned_summon_count() == 3 and not actor._plan_summon(rules), "A head with a pending summon warning cannot reserve a duplicate wave.")
	if actor.attacks.is_empty():
		return
	var attack: Dictionary = actor.attacks[0]
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(actor.summons.size() == 3 and actor.summons.size() <= Balance.SUMMON_MAX_COUNT, "Activating a reserved wave respects the finite creature cap.")


func test_reserved_cells_and_active_danger_limits_are_enforced() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var cells: Array[Vector2i] = _free(actor, rules, Balance.MAX_ATTACK_RESERVED_CELLS + 2)
	var reserved: Array[Vector2i] = []
	reserved.assign(cells.slice(0, Balance.MAX_ATTACK_RESERVED_CELLS))
	_area(actor, reserved)
	var extra: Array[Vector2i] = []
	extra.assign(cells.slice(Balance.MAX_ATTACK_RESERVED_CELLS))
	_expect(not actor._attack_cells_available(extra, rules), "Reserved-warning cells cannot exceed the central finite board-pressure cap.")
	actor.attacks.clear()
	var active_cells: Array[Vector2i] = []
	active_cells.assign(cells.slice(0, Balance.MAX_ATTACK_DANGER_CELLS))
	var existing: Dictionary = _area(actor, active_cells)
	existing.phase = "active"
	var fresh: Dictionary = _area(actor, [cells[Balance.MAX_ATTACK_DANGER_CELLS]])
	_expect(not actor._activate_attack(fresh, rules), "An additional attack cannot exceed the total active attack-cell cap.")


func test_queued_escape_is_preserved_without_consuming_input() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.RIGHT)
	var forced: Vector2i = rules.snake.head + Vector2i.UP
	var original: Array = rules.snake.cells.duplicate()
	_expect(not actor._safe_new_hazard([forced], rules), "A new hazard cannot close the mandatory first buffered turn.")
	var attack: Dictionary = _area(actor, [forced])
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(not actor.danger_cells().has(forced), "Activation rechecks and cancels an attack against an already accepted escape.")
	_expect(rules.snake.cells == original and rules.queued_turns() == [Vector2i.UP, Vector2i.RIGHT], "Safety simulation never consumes or edits real Snake cells or the FIFO.")


func test_long_snake_only_distant_exit_cannot_be_closed() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	actor.set_player_step_seconds(0.075)
	rules.snake.cells.assign([Vector2i(2, 10), Vector2i(1, 10), Vector2i(0, 10)])
	for y in range(11, 20):
		rules.snake.cells.append(Vector2i(0, y))
	for x in range(1, 15):
		rules.snake.cells.append(Vector2i(x, 19))
	rules.snake.direction = Vector2i.RIGHT
	rules.food = Vector2i(21, 2)
	rules.clear_turns()
	var door := Vector2i(20, 9)
	for x in range(24):
		for y in [9, 11]:
			var wall := Vector2i(x, y)
			if wall != door and not rules.snake.cells.has(wall):
				actor.external_danger.append(wall)
	actor.external_danger.append(Vector2i(23, 10))
	var before: Array = rules.snake.cells.duplicate()
	_expect(actor._safe_new_hazard([], rules), "The long narrow fixture has a real distant escape after eighteen forward moves.")
	_expect(not actor._safe_new_hazard([door], rules), "An attack cannot close the only distant exit beyond immediate reaction steps.")
	var attack: Dictionary = _area(actor, [door])
	actor._tick_attacks(attack.warning_duration, rules)
	_expect(not actor.danger_cells().has(door), "Activation repeats full-lifetime combination safety instead of closing the corridor.")
	_expect(rules.snake.cells == before and rules.queued_turns().is_empty(), "Long-horizon checks preserve the actual long body and input queue.")


func test_escape_search_allows_the_tail_to_vacate() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	rules.snake.cells.assign([Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1)])
	rules.snake.direction = Vector2i.UP
	rules.request_turn(Vector2i.RIGHT)
	var blocked: Array[Vector2i] = []
	for y in range(20):
		for x in range(24):
			var spot := Vector2i(x, y)
			if not rules.snake.cells.has(spot):
				blocked.append(spot)
	_expect(actor._has_escape_with(blocked, rules, 12), "A safe sequence can follow vacating tail cells instead of treating the entire current Snake as a static wall.")
	_expect(rules.queued_turns() == [Vector2i.RIGHT] and rules.snake.cells.size() == 4, "Tail-aware simulation leaves the live queue and length unchanged.")


func test_existing_warnings_are_included_in_combination_safety() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	rules.request_turn(Vector2i.UP)
	var forced: Vector2i = rules.snake.head + Vector2i.UP
	_area(actor, [forced], 1.2, 2.0)
	var harmless: Array[Vector2i] = _free(actor, rules, 1)
	_expect(not actor._safe_new_hazard(harmless, rules), "Another head's pending warning participates in a combined escape test before activation.")
	_expect(rules.queued_turns() == [Vector2i.UP], "Combining warnings never consumes the mandatory turn.")


func test_existing_active_contact_wins_over_later_expiry() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	var attack: Dictionary = _area(actor, [rules.snake.cells[1]], 0.2, 0.001)
	attack.phase = "active"
	attack.remaining = 0.001
	var event: Dictionary = actor.advance_time(5.0, rules)
	_expect(event.lethal, "Already present body contact cannot be erased by advancing beyond a future expiry.")


func test_large_slice_preserves_every_fresh_warning_duration() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.set_round_elapsed_seconds(40.0)
	actor.advance_time(100.0, rules)
	_expect(not actor.attacks.is_empty(), "The large slice exercises a real newly planned attack.")
	for attack: Dictionary in actor.attacks:
		_expect(attack.phase == "warning" and attack.remaining == attack.warning_duration, "A fresh warning retains its full duration after a stalled frame.")
	_expect(actor.projectiles.is_empty() and actor.summons.is_empty(), "A large slice cannot create and skip a fresh charge/spawn in one call.")


func test_full_board_safety_does_not_mutate_a_long_snake() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	var original: Array = rules.snake.cells.duplicate()
	var queue: Array = rules.queued_turns()
	_expect(not actor._safe_new_hazard([Vector2i(8, 5)], rules), "An occupied full board rejects a new attack conservatively.")
	_expect(rules.snake.cells == original and rules.queued_turns() == queue, "Even full-board body/FIFO observations remain read-only.")


func test_finish_restart_and_clear_remove_all_owned_hazards() -> void:
	var rules = _rules()
	var actor = _fixture(rules)
	_area(actor, _free(actor, rules, 2))
	actor.finish()
	_expect(actor.snapshot().phase == "finished" and actor.attacks.is_empty() and actor.projectiles.is_empty()
		and actor.summons.is_empty() and actor.danger_cells().is_empty() and actor.reserved_cells().is_empty(), "Finish ends all attacks and collisions while retaining a harmless visual pose.")
	var finished: Dictionary = actor.snapshot()
	actor.advance_time(100.0, rules)
	_expect(actor.snapshot() == finished, "The finished actor cannot restart attacks during the closing animation.")
	actor.start(rules)
	_expect(actor.snapshot().phase == "intro" and actor.attacks.is_empty() and actor.projectiles.is_empty()
		and actor.summons.is_empty() and actor.boss_phase == 1, "A fresh start resets every final-boss attack and phase.")
	actor.clear()
	_expect(actor.snapshot().body_cells.is_empty() and actor.danger_cells().is_empty() and actor.reserved_cells().is_empty(), "Full cleanup releases body, future warnings and food reservations.")
