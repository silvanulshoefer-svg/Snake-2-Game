extends RefCounted
## Extrem profile contracts and complete raster geometry; ordinary profiles stay exact.
const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Profile = preload("res://scripts/enemies/enemy_difficulty.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const WormBalance = preload("res://scripts/enemies/boss_balance.gd")
const HydraBalance = preload("res://scripts/enemies/hydra_balance.gd")
const Navigation = preload("res://scripts/enemies/worm_navigation.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""

func run() -> Dictionary:
	for method in ["test_interval_factors_are_exact", "test_ordinary_profiles_keep_all_original_dimensions",
		"test_all_twenty_rounds_spawn_complete_bounded_bodies", "test_spawn_warning_lifetimes_are_unchanged",
		"test_profile_configuration_never_accumulates_sizes", "test_normal_footprints_use_full_integer_cells",
		"test_rotated_chaser_keeps_ten_cells", "test_chaser_checks_added_edge_cell_and_snake_tail",
		"test_beetle_random_spawn_facing_fits_at_edges", "test_new_collision_cells_are_lethal",
		"test_shadow_has_six_actual_segments", "test_shadow_player_step_factor_scales_once",
		"test_worm_has_eight_connected_real_segments", "test_worm_navigation_checks_eighth_segment",
		"test_worm_all_phase_speeds_and_cooldowns", "test_worm_movement_preserves_geometry",
		"test_hydra_has_thirty_two_actual_cells", "test_hydra_added_core_column_is_collidable",
		"test_hydra_rejects_partial_core_outside_board", "test_hydra_phase_speeds_and_cooldowns",
		"test_hydra_movement_stays_connected_and_bounded", "test_attack_warnings_and_active_times_stay_full",
		"test_projectiles_use_twenty_percent_faster_grid_steps", "test_projectiles_check_each_arrival_cell",
		"test_hunter_muzzles_remain_outside_enlarged_body", "test_slow_motion_scales_extreme_movement_once",
		"test_frost_then_slow_resumes_without_compounding", "test_boss_frost_and_slow_preserve_real_round_clock",
		"test_summoner_children_use_full_two_cell_footprints", "test_summoner_child_bounds_and_other_cells_are_checked",
		"test_summoner_child_second_cell_accepts_frost_shock_and_predator", "test_hydra_summon_second_cell_is_dangerous",
		"test_hydra_summon_complete_footprint_blocks_placement", "test_sandbox_spawns_inherit_profile",
		"test_reinforcements_inherit_profile", "test_clear_and_round_restart_do_not_leak_profile_geometry",
		"test_every_mobile_actor_uses_faster_actual_clock", "test_actual_attack_cooldowns_use_profile",
		"test_hydra_enlarged_summons_match_full_warned_zone", "test_hydra_attacks_preserve_phase_warning_times"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}

func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures.append("Extrem enemies / %s: %s" % [_case, detail])

func _close(actual: float, expected: float, detail: String) -> void:
	_expect(is_equal_approx(actual, expected), "%s (%s instead of %s)" % [detail, actual, expected])

func _rules():
	var rules = Rules.new(24, 20, 391)
	rules.start_round()
	rules.food = Vector2i(21, 17)
	return rules

func _director(number: int, rules, id: String = "extreme", seed_value: int = 391):
	var director = Director.new(seed_value)
	director.set_difficulty(id)
	director.start_round(number, rules)
	return director

func _active(number: int, rules):
	var director = _director(number, rules)
	var actor = director.enemy
	actor.cell = Vector2i(3, 3)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	if actor.has_method("_initial_segments"):
		actor.cell = Vector2i(7, 3)
		actor.next_cell = actor.cell
		actor.segments.assign(actor._initial_segments(actor.cell))
	actor._activate(rules)
	actor.next_cell = actor.cell
	return director

func _bounded(cells: Array, rules, detail: String) -> void:
	for at in cells: _expect(rules.board.contains(at), "%s: %s" % [detail, at])

func _creature(anchor: Vector2i = Vector2i(10, 3)) -> Dictionary:
	return {"id": 88, "cell": anchor, "next_cell": anchor, "heading": Vector2i.RIGHT,
		"phase": "active", "remaining": 4.0, "duration": 4.0, "move_left": 1.0,
		"group_id": 77, "move_seconds": 1.0, "time": 0.0}

func _hydra_fixture(rules):
	var director = _director(20, rules, "extreme", 2720)
	director.begin_boss_fight(rules)
	var actor = director.enemy
	actor.core = actor._part(Vector2i(14, 12), actor.core_size)
	actor.heads = actor._initial_heads(Vector2i(14, 12))
	actor.previous_core = actor.core.duplicate(true)
	actor.next_core = actor.core.duplicate(true)
	actor.previous_heads = actor.heads.duplicate(true)
	actor.next_heads = actor.heads.duplicate(true)
	actor.cell = actor.core.cell
	actor.next_cell = actor.cell
	actor._core_left = 1000.0
	actor._head_left.assign([1000.0, 1000.0, 1000.0])
	actor._attack_left = 1000.0
	rules.snake.cells.assign([Vector2i(12, 4), Vector2i(11, 4), Vector2i(10, 4)])
	rules.snake.direction = Vector2i.RIGHT
	return actor

func test_interval_factors_are_exact() -> void:
	_close(Profile.movement(1.0, true), 1.0 / (1.30*0.90), "Normal movement +30%")
	_close(Profile.movement(1.0, true, true), 1.0 / (1.20*0.95), "Boss movement +20%")
	_close(Profile.projectile(1.0, true), 1.0 / (1.20*0.95), "Projectile movement +20%")
	_close(Profile.attack(1.0, true), 1.0 / 1.15, "Attack cooldown +15% frequency")
	for seconds in [0.12, 0.5, 2.5]:
		_close(Profile.movement(seconds, false), seconds/0.90, "Ordinary movement untouched")
		_close(Profile.attack(seconds, false), seconds, "Ordinary cooldown untouched")

func test_ordinary_profiles_keep_all_original_dimensions() -> void:
	var rules = _rules()
	for id in ["easy", "normal", "hard"]:
		for number in range(1, 21):
			var director = _director(number, rules, id)
			var actor = director.enemy
			_expect(not actor.extreme, "%s / %d must stay ordinary" % [id, number])
			if number == 10:
				_expect(actor.segment_count == 7 and actor.snapshot().body_cells.size() == 63, "Original worm")
			elif number == 20:
				_expect(actor.core_size == Vector2i(4, 4) and actor.snapshot().body_cells.size() == 28, "Original hydra")
			else:
				_expect(actor.body_size == actor._normal_body_size, "Original rectangular geometry / %d" % number)
				_close(actor.movement_seconds(0.7), 0.7/0.90, "Original movement / %d" % number)
				_close(actor.attack_seconds(2.0), 2.0, "Original cooldown / %d" % number)

func test_all_twenty_rounds_spawn_complete_bounded_bodies() -> void:
	var rules = _rules()
	for seed_value in [11, 391, 2026]:
		for number in range(1, 21):
			var director = _director(number, rules, "extreme", seed_value)
			var state: Dictionary = director.snapshot()
			_expect(not state.body_cells.is_empty(), "Spawn %d seed %d" % [number, seed_value])
			_bounded(state.body_cells, rules, "Current body round %d" % number)
			_bounded(state.next_body_cells, rules, "Next body round %d" % number)
			_expect(state.extreme, "Snapshot profile %d" % number)

func test_spawn_warning_lifetimes_are_unchanged() -> void:
	var rules = _rules()
	for number in range(1, 21):
		var actor = _director(number, rules).enemy
		if number not in [10, 20]: _close(actor.phase_left, Balance.SPAWN_WARNING_SECONDS, "Full spawn warning")
		elif number == 10: _expect(actor.phase == "intro", "Worm intro still controller-owned")
		else: _expect(actor.phase == "intro", "Hydra intro still controller-owned")

func test_profile_configuration_never_accumulates_sizes() -> void:
	var actor = _director(3, _rules()).enemy
	for _index in range(30): actor.configure_difficulty("extreme")
	_expect(actor.body_size == Vector2i(3, 3), "Repeated ticks cannot enlarge repeatedly")
	actor.configure_difficulty("hard")
	_expect(actor.body_size == Vector2i(2, 2), "Return to original dimensions")
	actor.configure_difficulty("extreme")
	_expect(actor.body_size == Vector2i(3, 3), "Re-entry deterministic")

func test_normal_footprints_use_full_integer_cells() -> void:
	for pair in [[Vector2i.ONE, Vector2i(2, 1)], [Vector2i(2, 2), Vector2i(3, 2)],
		[Vector2i(3, 2), Vector2i(4, 2)], [Vector2i(4, 2), Vector2i(5, 2)], [Vector2i(3, 3), Vector2i(4, 3)]]:
		_expect(Profile.normal_size(pair[0]) == pair[1], "Smallest added full long-axis cell")

func test_rotated_chaser_keeps_ten_cells() -> void:
	var actor = _active(3, _rules()).enemy
	for direction in actor.CARDINALS:
		actor.heading = direction
		_expect(actor.body_cells_at(actor.cell).size() == 9, "All cardinal rotations retain ten cells")
		_expect(actor.snapshot().body_size == Vector2i(3, 3), "Snapshot matches actual orientation")

func test_chaser_checks_added_edge_cell_and_snake_tail() -> void:
	var rules = _rules()
	var actor = _active(3, rules).enemy
	_expect(not actor._can_move(Vector2i(22, 3), rules, true, Vector2i.RIGHT), "Fifth column cannot leave board")
	_expect(not actor._can_move(Vector2i(3, 18), rules, true, Vector2i.UP), "Fifth row cannot leave board")
	rules.snake.cells.assign([Vector2i(12, 10), Vector2i(6, 3), Vector2i(7, 3)])
	_expect(not actor._can_move(Vector2i(4, 3), rules, true, Vector2i.RIGHT), "Tail in new fifth column blocks full-body movement")

func test_beetle_random_spawn_facing_fits_at_edges() -> void:
	var rules = _rules()
	for seed_value in range(1, 33):
		var actor = _director(2, rules, "extreme", seed_value).enemy
		_bounded(actor.body_cells_at(actor.cell), rules, "Random beetle facing")

func test_new_collision_cells_are_lethal() -> void:
	var rules = _rules()
	for number in [2, 3, 6, 7, 8, 9, 11, 12, 13, 14, 16, 17, 18, 19]:
		var actor = _active(number, rules).enemy
		var new_corner: Vector2i = actor.cell + actor.footprint_size_for_heading() - Vector2i.ONE
		var contact: Array[Vector2i] = [new_corner]
		_expect(actor.hits_snake(contact), "Added full raster corner kills in round %d" % number)

func test_shadow_has_six_actual_segments() -> void:
	var actor = _active(15, _rules()).enemy
	_expect(actor.segments.size() == 6 and actor.body_size == Vector2i.ONE, "Articulated body gains a segment, no thick overlapping turns")
	_expect(actor.snapshot().body_cells.size() == 6 and actor.snapshot().footprint_size == Vector2i.ONE, "Snapshot matches real segments")

func test_shadow_player_step_factor_scales_once() -> void:
	var actor = _active(15, _rules()).enemy
	actor.set_player_step_seconds(0.1)
	_close(actor._step_seconds, 0.1 * Balance.SHADOW_STEP_FACTOR / (1.3*0.9), "Hard player speed and Extrem once")
	for _index in range(8): actor.configure_difficulty("extreme"); actor.set_player_step_seconds(0.1)
	_close(actor._step_seconds, 0.1 * Balance.SHADOW_STEP_FACTOR / (1.3*0.9), "Repeated configuration is stable")

func test_worm_has_eight_connected_real_segments() -> void:
	var rules = _rules()
	var actor = _director(10, rules).enemy
	_expect(actor.segment_count == 8 and actor.segments.size() == 8, "Eight actual segments")
	_expect(actor.snapshot().body_cells.size() == 72, "63→72 cells = +14.3%")
	_expect(actor._path_geometry_is_valid(actor.head_path, rules), "Whole continuous history is valid")
	for segment in actor.snapshot().segments: _expect(segment.size == Vector2i(3, 3), "Rendering receives unchanged segment size")

func test_worm_navigation_checks_eighth_segment() -> void:
	var path: Array[Vector2i] = []
	for x in range(21, -1, -1): path.append(Vector2i(x, 3))
	_expect(Navigation.geometry_is_valid(path, 24, 20, 8), "22 history cells form eight valid segments")
	_expect(not Navigation.geometry_is_valid(path, 24, 20), "Old seven-segment contract remains exact")
	var candidate: Array[Vector2i] = Navigation.candidate_path(path, Vector2i.DOWN, 24, 20, {Vector2i(2, 3): true}, false, 8)
	_expect(candidate.is_empty(), "Obstacle on eighth segment is checked by route search")

func test_worm_all_phase_speeds_and_cooldowns() -> void:
	var actor = _director(10, _rules()).enemy
	actor.set_player_step_seconds(0.12)
	_close(actor._duration_for_phase(1), WormBalance.PHASE_ONE_STEP_SECONDS / (1.2*0.95), "Worm phase 1")
	_close(actor._duration_for_phase(2), WormBalance.PHASE_TWO_STEP_SECONDS / (1.2*0.95), "Worm phase 2")
	_close(actor._duration_for_phase(3), WormBalance.PHASE_THREE_STEP_SECONDS / (1.2*0.95), "Worm phase 3")
	_close(actor._laser_left, WormBalance.LASER_PHASE_TWO_INTERVAL_SECONDS / 1.15, "Worm laser cooldown")
	_close(actor._block_left, WormBalance.BLOCK_INTERVAL_SECONDS / 1.15, "Worm block cooldown")

func test_worm_movement_preserves_geometry() -> void:
	var rules = _rules()
	var director = _director(10, rules)
	director.begin_boss_fight(rules)
	var previous: Vector2i = director.enemy.cell
	var moved: bool = false
	for _index in range(32):
		director.advance_time(0.05, rules, -1.0, false, true)
		var actor = director.enemy
		if actor.cell != previous and actor.cell != actor.NO_CELL: moved = true
		_bounded(actor.snapshot().body_cells, rules, "Moving eight-part worm")
		_bounded(actor.snapshot().next_body_cells, rules, "Planned eight-part worm")
		if not actor.head_path.is_empty(): _expect(actor._path_geometry_is_valid(actor.head_path, rules), "Real full body remains valid")
	_expect(moved, "Enlarged boss still moves")

func test_hydra_has_thirty_two_actual_cells() -> void:
	var actor = _director(20, _rules()).enemy
	_expect(actor.core_size == Vector2i(5, 4) and actor.heads.size() == 3, "Core gains column, three heads preserved")
	_expect(actor.snapshot().body_cells.size() == 32, "28→32 cells = +14.3%")
	_expect(actor.snapshot().core.size == Vector2i(5, 4), "Snapshot carries actual core size")

func test_hydra_added_core_column_is_collidable() -> void:
	var rules = _rules()
	var director = _director(20, rules)
	director.begin_boss_fight(rules)
	var actor = director.enemy
	for y in range(4):
		var contact: Array[Vector2i] = [actor.cell + Vector2i(4, y)]
		_expect(actor.hits_snake(contact), "Every cell in new core column is lethal")

func test_hydra_rejects_partial_core_outside_board() -> void:
	var rules = _rules()
	var actor = _director(20, rules).enemy
	var proposed: Dictionary = actor._part(Vector2i(20, 12), actor.core_size)
	_expect(not actor._geometry_is_valid(proposed, actor.heads, rules), "Fifth column cannot pass right boundary")

func test_hydra_phase_speeds_and_cooldowns() -> void:
	var actor = _director(20, _rules()).enemy
	_close(actor._core_left, HydraBalance.CORE_STEP_SECONDS[0] / (1.2*0.95), "Initial core movement")
	for duration in HydraBalance.HEAD_STEP_SECONDS: _close(actor.movement_seconds(duration), duration / (1.2*0.95), "Head movement")
	for duration in HydraBalance.ATTACK_INTERVAL_SECONDS: _close(actor.attack_seconds(duration), duration / 1.15, "Coordinated attack cooldown")
	for duration in HydraBalance.PROJECTILE_STEP_SECONDS: _close(actor.projectile_seconds(duration), duration / (1.2*0.95), "Hydra projectile speed")

func test_hydra_movement_stays_connected_and_bounded() -> void:
	var rules = _rules()
	var director = _director(20, rules)
	director.begin_boss_fight(rules)
	for _index in range(32):
		director.advance_time(0.1, rules, -1.0, false, true)
		var actor = director.enemy
		_bounded(actor.snapshot().body_cells, rules, "Moving hydra")
		_bounded(actor.snapshot().next_body_cells, rules, "Planned hydra")
		if not actor.core.is_empty(): _expect(actor._geometry_is_valid(actor.core, actor.heads, rules), "Parts remain separate and connected to core")

func test_attack_warnings_and_active_times_stay_full() -> void:
	var rules = _rules()
	var actor = _active(12, rules).enemy
	actor._attack_left = 0.0
	actor._active_tick(0.01, rules, {})
	_expect(actor.phase == "attack_warning", "Discharge still warns")
	_close(actor.phase_left, Balance.ELECTRIC_BEETLE_WARNING_SECONDS, "Full electric warning")
	var warned: Array = actor.attack_cells.duplicate()
	actor._active_tick(actor.phase_left, rules, {})
	_expect(actor.phase == "attack_active" and actor.attack_cells == warned, "Exact warned zone becomes dangerous")
	_close(actor.phase_left, Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS, "Full active discharge lifetime")
	var hunter = _active(13, rules).enemy
	hunter._attack_left = 0.0
	hunter._active_tick(0.01, rules, {})
	_close(hunter.phase_left, Balance.PROJECTILE_HUNTER_WARNING_SECONDS, "Full projectile warning")
	var summoner = _active(19, rules).enemy
	summoner._warn_creature(rules)
	_expect(not summoner.creatures.is_empty(), "Summon plan exists")
	if not summoner.creatures.is_empty(): _close(summoner.creatures[0].remaining, Balance.SUMMONER_WARNING_SECONDS, "Full summoned-unit warning")

func test_projectiles_use_twenty_percent_faster_grid_steps() -> void:
	var rules = _rules()
	var actor = _active(13, rules).enemy
	var duration: float = Balance.PROJECTILE_STEP_SECONDS / (1.2*0.95)
	actor.projectiles.assign([{"cell": Vector2i(4, 3), "direction": Vector2i.RIGHT, "remaining": duration}])
	actor._tick_projectiles(duration, rules)
	_expect(actor.projectiles[0].cell == Vector2i(5, 3), "One faster grid step")
	_close(actor.projectiles[0].remaining, duration, "Next step keeps same speed")
	_close(actor.snapshot().projectile_step_seconds, duration, "View receives exact projectile interpolation duration")

func test_projectiles_check_each_arrival_cell() -> void:
	var rules = _rules()
	var actor = _active(13, rules).enemy
	rules.snake.cells.assign([Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5)])
	actor.projectiles.assign([{"cell": Vector2i(4, 3), "direction": Vector2i.RIGHT, "remaining": Balance.PROJECTILE_STEP_SECONDS / (1.2*0.95)}])
	_expect(actor._tick_projectiles(3.0, rules), "Large elapsed time cannot jump over first occupied cell")
	_expect(actor.projectiles[0].cell == Vector2i(5, 3), "Only one collision boundary per model slice")

func test_hunter_muzzles_remain_outside_enlarged_body() -> void:
	var actor = _active(13, _rules()).enemy
	for heading in actor.CARDINALS:
		actor.heading = heading
		for direction in actor.CARDINALS:
			_expect(not actor.body_cells_at(actor.cell).has(actor._muzzle(direction)), "Attack starts outside current rotated full body")

func test_slow_motion_scales_extreme_movement_once() -> void:
	var rules = _rules()
	var director = _active(13, rules)
	var actor = director.enemy
	actor.phase_left = 1.0
	actor._attack_left = 10.0
	director.set_time_slow(true)
	director.advance_time(0.2, rules)
	_close(actor.time, 0.1, "Exactly one half-speed clock")
	_close(actor.phase_left, 0.9, "Extrem interval is not halved twice")
	_close(actor.movement_seconds(Balance.PROJECTILE_HUNTER_STEP_SECONDS), Balance.PROJECTILE_HUNTER_STEP_SECONDS / (1.3*0.9), "Profile remains independent of status")

func test_frost_then_slow_resumes_without_compounding() -> void:
	var rules = _rules()
	var director = _active(13, rules)
	var actor = director.enemy
	actor.phase_left = 1.0
	actor._attack_left = 10.0
	director.set_time_slow(true)
	director.apply_frost(actor.cell, 0.0, 0.3)
	director.advance_time(0.3, rules)
	_close(actor.time, 0.0, "Frozen actor clock")
	director.advance_time(0.2, rules)
	_close(actor.time, 0.1, "Thaw restores one slow factor")
	_close(actor.phase_left, 0.9, "Unspent interval preserved")

func test_boss_frost_and_slow_preserve_real_round_clock() -> void:
	var rules = _rules()
	for number in [10, 20]:
		var director = _director(number, rules)
		director.begin_boss_fight(rules)
		var actor = director.enemy
		director.set_time_slow(true)
		director.apply_frost(actor.cell, 0.0, 2.0)
		director.advance_time(0.2, rules, 0.2, false, true)
		_close(actor.time, 0.075, "Boss factor 0.5×0.75 exactly once")
		_close(actor.round_elapsed_seconds, 0.2, "Real survival timer remains unscaled")

func test_summoner_children_use_full_two_cell_footprints() -> void:
	var actor = _active(19, _rules()).enemy
	actor.creatures.assign([_creature()])
	_expect(actor.unit_cells(actor.creatures[0]).size() == 2, "Two real child cells")
	_expect(actor.danger_cells().has(Vector2i(11, 3)), "Added child cell is dangerous")
	_expect(actor.reserved_cells().has(Vector2i(11, 3)), "Added child cell reserves space")
	_expect(actor.snapshot().creatures[0].body_cells.size() == 2, "Renderer receives full child hull")
	_close(actor.snapshot().creatures[0].move_seconds, Balance.SUMMONER_CREATURE_STEP_SECONDS / (1.3*0.9), "Independent child movement speed")

func test_summoner_child_bounds_and_other_cells_are_checked() -> void:
	var rules = _rules()
	var actor = _active(19, rules).enemy
	_expect(not actor._creature_spawn_is_safe(Vector2i(23, 3), rules), "Partial spawn outside board is rejected")
	_expect(not actor._creature_move_is_safe(Vector2i(23, 3), 88, rules), "Partial move outside board is rejected")
	actor.external_reserved.assign([Vector2i(11, 3)])
	_expect(not actor._creature_move_is_safe(Vector2i(10, 3), 88, rules), "Added cell checks foreign occupancy")

func test_summoner_child_second_cell_accepts_frost_shock_and_predator() -> void:
	var rules = _rules()
	var director = _active(19, rules)
	var actor = director.enemy
	actor.creatures.assign([_creature()])
	_expect(director.apply_frost(Vector2i(11, 3), 0.0, 1.0) == 1, "Frost can target second child cell")
	director.ability_status.clear()
	_expect(director.apply_shockwave(Vector2i(11, 3), 0.0, 1.0).stunned == 1, "Shock can target second child cell")
	director.ability_status.clear()
	director.resolve_predator_contact([Vector2i(11, 3)])
	_expect(actor.creatures.is_empty(), "Predator consumes complete child on second-cell contact")

func test_hydra_summon_second_cell_is_dangerous() -> void:
	var rules = _rules()
	var director = _director(20, rules)
	director.begin_boss_fight(rules)
	var actor = director.enemy
	actor.summons.assign([_creature(Vector2i(3, 3))])
	_expect(actor.danger_cells().has(Vector2i(4, 3)), "Hydra child second cell is lethal")
	_expect(actor.snapshot().summons[0].body_cells.size() == 2, "Hydra child render hull matches collision")

func test_hydra_summon_complete_footprint_blocks_placement() -> void:
	var rules = _rules()
	var actor = _director(20, rules).enemy
	_expect(not actor._summon_target_available(Vector2i(23, 3), -1, rules), "Summon cannot hang off edge")
	actor.external_reserved.assign([Vector2i(4, 3)])
	_expect(not actor._summon_target_available(Vector2i(3, 3), -1, rules), "Added cell cannot enter foreign reserved hull")

func test_sandbox_spawns_inherit_profile() -> void:
	var rules = _rules()
	var director = _director(3, rules)
	director.set_sandbox_enabled(true)
	_expect(director.spawn_existing("beetle", 1, rules), "Sandbox uses existing actor registry")
	_expect(director.actors.size() == 2 and director.actors[1].extreme and director.actors[1].body_size == Vector2i(3, 2), "Added actor inherits profile before placement")
	_bounded(director.actors[1].snapshot().body_cells, rules, "Sandbox enlarged beetle")

func test_reinforcements_inherit_profile() -> void:
	var rules = _rules()
	for number in [7, 11]:
		var director = _director(number, rules)
		director.synchronize_round_time(Balance.SECOND_ACTOR_AFTER_SECONDS, rules)
		_expect(director.actors.size() == 2 and director.actors[1].body_size == Vector2i(2, 1), "Reinforcement receives enlarged footprint")

func test_clear_and_round_restart_do_not_leak_profile_geometry() -> void:
	var rules = _rules()
	var director = _director(20, rules)
	director.clear()
	director.set_difficulty("hard")
	director.start_round(20, rules)
	_expect(director.enemy.snapshot().body_cells.size() == 28, "Normal new run restores original hydra")
	director.set_difficulty("extreme")
	director.start_round(10, rules)
	_expect(director.enemy.snapshot().body_cells.size() == 72, "Boss round restart restores enlarged worm")
	_expect(not director.set_difficulty("unknown"), "Unknown difficulty is rejected")

func test_every_mobile_actor_uses_faster_actual_clock() -> void:
	var rules = _rules()
	for number in [2, 3, 5, 6, 8, 9, 12, 13, 15, 16, 17, 19]:
		var extreme_actor = _active(number, rules).enemy
		var ordinary_actor = _director(number, rules, "hard").enemy
		ordinary_actor._activate(rules)
		_close(extreme_actor.phase_left, ordinary_actor.phase_left / 1.3, "Actual activated movement clock / round %d" % number)
	var extreme_gravity = _active(18, rules).enemy
	var ordinary_gravity = _director(18, rules, "hard").enemy
	ordinary_gravity._activate(rules)
	_close(extreme_gravity._relocate_left, ordinary_gravity._relocate_left / 1.3, "Actual gravity relocation clock")

func test_actual_attack_cooldowns_use_profile() -> void:
	var rules = _rules()
	for fixture in [[7, "phase_left"], [11, "phase_left"], [12, "_attack_left"], [13, "_attack_left"],
		[14, "phase_left"], [16, "_create_left"], [17, "_attack_left"], [18, "_field_left"], [19, "_summon_left"]]:
		var extreme_actor = _active(fixture[0], rules).enemy
		var ordinary_actor = _director(fixture[0], rules, "hard").enemy
		ordinary_actor._activate(rules)
		_close(extreme_actor.get(fixture[1]), ordinary_actor.get(fixture[1]) / 1.15, "Actual attack cooldown / round %d" % fixture[0])

func test_hydra_enlarged_summons_match_full_warned_zone() -> void:
	var rules = _rules()
	var actor = _hydra_fixture(rules)
	actor.set_round_elapsed_seconds(40.0)
	_expect(actor._plan_summon(rules), "Enlarged boss can plan real summon/block attack")
	if actor.attacks.is_empty(): return
	var attack: Dictionary = actor.attacks[0]
	var warned: Array = attack.future_cells.duplicate()
	_expect(attack.spawn_cells.size() == 3 and warned.size() == 9, "Three two-cell creatures plus three unchanged block cells")
	for at in warned: _expect(actor.warning_cells().has(at), "Every future dangerous cell is warned")
	_close(attack.remaining, HydraBalance.SUMMON_WARNING_SECONDS[2], "Full final-phase summon warning")
	actor._tick_attacks(attack.remaining, rules)
	_expect(actor.summons.size() == 3, "All three complete units activate after warning")
	var active: Array[Vector2i] = actor._active_attack_cells()
	_expect(active.size() == warned.size(), "Actual active area equals full warned area")
	for at in warned: _expect(active.has(at), "No extra or omitted activation cell")
	for child in actor.summons:
		_bounded(actor.unit_cells(child), rules, "Actual summoned unit")
		_close(child.move_seconds, HydraBalance.SUMMON_STEP_SECONDS[2] / (1.3*0.9), "Normal child speed in final boss")
		_close(child.remaining, HydraBalance.SUMMON_LIFETIME_SECONDS, "Unchanged child lifetime")

func test_hydra_attacks_preserve_phase_warning_times() -> void:
	for phase_number in range(1, 4):
		var rules = _rules()
		var actor = _hydra_fixture(rules)
		actor.set_round_elapsed_seconds(float((phase_number - 1) * 20))
		_expect(actor._plan_projectile(rules), "Real phase %d projectile plan" % phase_number)
		if actor.attacks.is_empty(): continue
		var attack: Dictionary = actor.attacks[0]
		_close(attack.warning_duration, HydraBalance.PROJECTILE_WARNING_SECONDS[phase_number - 1], "Projectile warning remains full")
		_close(attack.projectile_seconds, HydraBalance.PROJECTILE_STEP_SECONDS[phase_number - 1] / (1.2*0.95), "Only flight becomes faster")
		_expect(attack.shots_left == HydraBalance.PROJECTILE_VOLLEY_COUNTS[phase_number - 1], "Original phase volley pattern")
