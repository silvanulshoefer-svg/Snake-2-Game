extends RefCounted
## Deterministic actor simulations. Fixtures only edit public actor state; each
## assertion checks grid behaviour rather than duplicating the implementation.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const IDS := {12: "electric_beetle", 13: "projectile_hunter", 14: "rammer", 15: "shadow_snake", 16: "illusionist"}
const NO_CELL := Vector2i(-1, -1)

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	var cases: Array[String] = [
		"test_exact_round_assignments_and_reserved_bosses",
		"test_complete_spawn_footprints_avoid_snake_food_and_forward_lane",
		"test_crowded_board_waits_without_forcing_any_actor",
		"test_spawn_warning_rechecks_a_non_anchor_body_cell",
		"test_seeded_simulations_are_reproducible_and_ignore_invalid_time",
		"test_snapshots_and_food_reservations_stay_unique_and_inside_grid",
		"test_late_actor_snapshots_are_deep_copies",
		"test_clear_releases_all_late_attacks_and_reservations",
		"test_all_thirty_late_world_variants_are_distinct",
		"test_every_large_actor_corner_is_lethal_after_spawn",
		"test_hitches_do_not_skip_a_new_attack_warning",
		"test_electric_beetle_moves_one_announced_cardinal_step",
		"test_electric_zone_is_exactly_six_by_six_including_body",
		"test_electric_zone_clips_to_the_board_at_all_edges_and_corners",
		"test_electric_warning_is_nonlethal_and_active_ring_hits_body",
		"test_electric_zone_preserves_warning_and_active_durations",
		"test_electric_attack_expires_and_movement_resumes",
		"test_hunter_warns_all_possible_straight_shot_lanes",
		"test_hunter_aims_at_shot_time_then_keeps_a_fixed_cardinal_course",
		"test_projectiles_move_independently_and_despawn_at_board_edge",
		"test_projectile_sweep_hits_a_body_segment_between_endpoints",
		"test_projectile_count_is_bounded_and_each_shot_is_announced",
		"test_rammer_footprint_rotates_and_warning_contains_whole_charge",
		"test_rammer_charge_direction_cannot_follow_a_changed_target",
		"test_rammer_sweep_hits_every_crossed_body_cell",
		"test_rammer_stops_at_edge_then_has_a_recovery_interval",
		"test_shadow_spawns_with_five_contiguous_unique_segments",
		"test_shadow_moves_without_reversing_or_breaking_its_body",
		"test_shadow_can_enter_its_vacating_tail_without_growth",
		"test_shadow_apple_growth_reports_one_theft_without_player_mutation",
		"test_shadow_speed_tracks_the_configured_player_interval",
		"test_illusionist_generates_bounded_temporary_free_fake_apples",
		"test_fake_apple_is_head_only_and_consumed_exactly_once",
		"test_fake_apple_expiry_and_reset_remove_old_contacts",
	]
	for case_name in cases:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if _failures.size() == before:
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Late enemies / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 811)
	rules.start_round()
	rules.food = Vector2i(20, 17)
	return rules


func _director(number: int, rules, seed_value: int = 811):
	var director = Director.new(seed_value)
	director.start_round(number, rules)
	return director


func _actor(number: int, rules):
	var director = _director(number, rules)
	var actor = director.enemy
	actor.cell = Vector2i(3, 3)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	if number == 15:
		actor.segments.assign([Vector2i(7, 3), Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3), Vector2i(3, 3)])
		actor.cell = actor.segments[0]
		actor.next_cell = actor.cell
	actor._activate(rules)
	return actor


func _until(actor, rules, desired: Array[String], limit: int = 700) -> bool:
	for tick in range(limit):
		if actor.phase in desired:
			return true
		actor.advance_time(0.025, rules)
	return actor.phase in desired


func _unique(cells: Array) -> bool:
	var seen: Dictionary = {}
	for spot in cells:
		seen[spot] = true
	return seen.size() == cells.size()


func _same_cells(first: Array, second: Array) -> bool:
	return first.size() == second.size() and first.all(func(spot): return second.has(spot))


func _hits(actor, cells: Array) -> bool:
	var probe: Array[Vector2i] = []
	probe.assign(cells)
	return actor.hits_snake(probe)


func _contiguous(cells: Array) -> bool:
	for index in range(1, cells.size()):
		var difference: Vector2i = cells[index] - cells[index - 1]
		if absi(difference.x) + absi(difference.y) != 1:
			return false
	return _unique(cells)


func test_exact_round_assignments_and_reserved_bosses() -> void:
	var rules = _rules()
	for number in IDS:
		var director = _director(number, rules)
		_expect(director.snapshot().enemy_id == IDS[number] and director.actors.size() == 1, "Each requested round must contain exactly its own new actor.")
		_expect(not Balance.parameters_for(IDS[number]).is_empty(), "Every actor exposes central balance values.")
	_expect(_director(20, rules).snapshot().enemy_id == "chaos_hydra", "The final boss retains its distinct round-twenty assignment.")
	for number in [0, 21]:
		_expect(_director(number, rules).snapshot().enemy_id.is_empty(), "Invalid rounds stay empty.")


func test_complete_spawn_footprints_avoid_snake_food_and_forward_lane() -> void:
	for seed_value in range(12):
		for number in IDS:
			var rules = _rules()
			rules.snake.cells.append_array([Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)])
			var state: Dictionary = _director(number, rules, seed_value).snapshot()
			_expect(state.phase == "warning" and not state.body_cells.is_empty(), "An open board offers a visible complete spawn footprint.")
			for spot: Vector2i in state.body_cells:
				_expect(rules.board.contains(spot) and not rules.snake.cells.has(spot) and spot != rules.food, "Every spawn segment fits the grid and avoids all player segments and food.")
				var difference: Vector2i = spot - rules.snake.head
				_expect(absi(difference.x) + absi(difference.y) >= Balance.SAFE_HEAD_DISTANCE, "A large footprint preserves the required head reaction distance.")
				for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
					_expect(spot != rules.snake.head + rules.snake.direction * distance, "No corner may spawn in the immediate forward lane.")


func test_crowded_board_waits_without_forcing_any_actor() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	for number in IDS:
		var director = _director(number, rules)
		for tick in range(4):
			var event: Dictionary = director.advance_time(1.0, rules)
			_expect(not event.lethal and not event.food_stolen and director.reserved_cells().is_empty(), "An occupied board waits without spawning or stealing an apple.")


func test_spawn_warning_rechecks_a_non_anchor_body_cell() -> void:
	for number in IDS:
		var rules = _rules()
		var director = _director(number, rules)
		var covered: Vector2i = director.snapshot().body_cells.back()
		rules.snake.cells.append(covered)
		director.advance_time(100.0, rules)
		_expect(not director.hits_snake(rules.snake.cells) and not director.snapshot().danger_cells.has(covered), "Occupying a warned non-anchor segment cancels spawn activation.")


func test_seeded_simulations_are_reproducible_and_ignore_invalid_time() -> void:
	for number in IDS:
		var rules = _rules()
		var first = _director(number, rules, 412)
		var second = _director(number, rules, 412)
		for tick in range(60):
			_expect(first.snapshot() == second.snapshot(), "Same seed and observations must yield identical movement and attacks.")
			first.enemy.advance_time(0.05, rules)
			second.enemy.advance_time(0.05, rules)
		var before: Dictionary = first.snapshot()
		for delta in [0.0, -1.0, NAN, INF, -INF]:
			first.advance_time(delta, rules)
			_expect(first.snapshot() == before, "Invalid time must not change actor, projectile or fake-apple clocks.")


func test_snapshots_and_food_reservations_stay_unique_and_inside_grid() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		for tick in range(150):
			var state: Dictionary = actor.snapshot()
			for key in ["body_cells", "warning_cells", "danger_cells"]:
				_expect(_unique(state[key]), "The %s array cannot count a cell twice." % key)
				for spot: Vector2i in state[key]:
					_expect(rules.board.contains(spot), "Every body and temporary hazard stays inside the board.")
			var reserved: Array = actor.reserved_cells()
			_expect(_unique(reserved), "Food reservations must be unique.")
			for spot: Vector2i in reserved:
				_expect(rules.board.contains(spot), "Food cannot be reserved beyond the board.")
			actor.advance_time(0.05, rules)


func test_late_actor_snapshots_are_deep_copies() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		for tick in range(60):
			actor.advance_time(0.05, rules)
		var before: Dictionary = actor.snapshot()
		var copied: Dictionary = actor.snapshot()
		for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells", "attack_cells", "effect_cells", "projectiles", "segments", "next_segments", "fake_apples"]:
			if copied.has(key):
				if not copied[key].is_empty() and copied[key][0] is Dictionary:
					copied[key][0]["cell"] = NO_CELL
				copied[key].clear()
		_expect(actor.snapshot() == before, "A renderer or test cannot mutate live arrays through a snapshot.")


func test_clear_releases_all_late_attacks_and_reservations() -> void:
	for number in IDS:
		var rules = _rules()
		var director = _director(number, rules)
		for tick in range(120):
			director.enemy.advance_time(0.05, rules)
		director.clear()
		_expect(director.actors.is_empty() and director.reserved_cells().is_empty() and director.snapshot().effect_cells.is_empty(), "Clearing removes body, projectile, charge, fake apple and food reservations.")
		_expect(director.resolve_head_contact(rules).get("apple_penalty", 0) == 0, "Removed fake apples cannot debit a later wallet.")


func test_all_thirty_late_world_variants_are_distinct() -> void:
	var seen: Dictionary = {}
	for id in IDS.values():
		for world in Catalog.BACKGROUND_IDS:
			var appearance: Dictionary = Catalog.appearance(id, world)
			_expect(appearance.enemy_id == id and appearance.background_id == world and not str(appearance.design).is_empty(), "Every new actor/world pairing must have its own catalog entry.")
			_expect(not seen.has(appearance.design), "Each of the thirty new designs must have a distinct identity.")
			seen[appearance.design] = true
	_expect(seen.size() == 30, "All five actors require six world designs.")


func test_every_large_actor_corner_is_lethal_after_spawn() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		var state: Dictionary = actor.snapshot()
		_expect(state.body_cells.size() == (5 if number == 15 else 6 if number == 14 else 4), "Collision footprint must match requested dimensions or starting snake length.")
		for spot: Vector2i in state.body_cells:
			var isolated_body: Array[Vector2i] = [Vector2i(23, 19), spot, Vector2i(22, 19)]
			_expect(_hits(actor, isolated_body), "Every occupied enemy cell must kill on player body contact, not just head or anchor.")


func test_hitches_do_not_skip_a_new_attack_warning() -> void:
	for number in [12, 13, 14]:
		var rules = _rules()
		var actor = _actor(number, rules)
		actor.phase_left = 0.001
		actor.advance_time(100.0, rules)
		_expect(actor.phase != "attack_active" and actor.phase != "charging", "A stalled frame cannot cross an unseen attack warning into lethal action.")


func test_electric_beetle_moves_one_announced_cardinal_step() -> void:
	var rules = _rules()
	var actor = _actor(12, rules)
	var before: Vector2i = actor.cell
	var planned: Vector2i = actor.next_cell
	var warning: Array = actor.warning_cells()
	actor.advance_time(actor.phase_left, rules)
	var difference: Vector2i = actor.cell - before
	_expect(absi(difference.x) + absi(difference.y) <= 1, "Fast movement remains one cardinal raster step.")
	if actor.cell != before:
		_expect(actor.cell == planned, "A moved beetle must use the previously announced destination.")
		for spot: Vector2i in actor.body_cells_at(actor.cell):
			_expect(warning.has(spot), "All four incoming body cells were visible before moving.")


func test_electric_zone_is_exactly_six_by_six_including_body() -> void:
	var rules = _rules()
	var actor = _actor(12, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "Electric beetle must begin charging regularly.")
	# Keep the geometry case away from edges; clipping is covered separately.
	actor.cell = Vector2i(8, 5)
	actor.next_cell = actor.cell
	actor.attack_cells = actor._charge_ring(rules)
	var state: Dictionary = actor.snapshot()
	_expect(actor.body_size == Vector2i(2, 2) and state.body_cells.size() == 4, "The discharge must not enlarge the beetle's actual body.")
	_expect(state.attack_cells.size() == 36 and _unique(state.attack_cells), "A centered six-by-six discharge has exactly thirty-six unique cells including the body.")
	for y in range(20):
		for x in range(24):
			var spot := Vector2i(x, y)
			var in_zone: bool = x >= 6 and x <= 11 and y >= 3 and y <= 8
			_expect(state.attack_cells.has(spot) == in_zone, "Electricity extends exactly two grid cells beyond each side of the two-by-two body.")
	for spot: Vector2i in state.body_cells:
		_expect(state.attack_cells.has(spot), "The discharge includes all four beetle body cells.")
	_expect(_same_cells(state.warning_cells, state.attack_cells), "The complete electrical zone must be announced without extra movement cells.")
	var anchor: Vector2i = actor.cell
	actor.advance_time(actor.phase_left * 0.5, rules)
	_expect(actor.cell == anchor and actor.phase == "attack_warning", "A charging beetle stops and retains a genuine warning interval.")


func test_electric_zone_clips_to_the_board_at_all_edges_and_corners() -> void:
	# Full corners, each straight edge, and positions one cell from every edge.
	var examples: Dictionary = {
		Vector2i.ZERO: 16, Vector2i(22, 0): 16, Vector2i(0, 18): 16, Vector2i(22, 18): 16,
		Vector2i(0, 8): 24, Vector2i(22, 8): 24, Vector2i(8, 0): 24, Vector2i(8, 18): 24,
		Vector2i(1, 8): 30, Vector2i(21, 8): 30, Vector2i(8, 1): 30, Vector2i(8, 17): 30,
		Vector2i(1, 1): 25, Vector2i(21, 1): 25, Vector2i(1, 17): 25, Vector2i(21, 17): 25,
	}
	for anchor: Vector2i in examples:
		var rules = _rules()
		var actor = _actor(12, rules)
		actor.cell = anchor
		actor.next_cell = anchor
		actor.phase = "attack_warning"
		actor.attack_cells = actor._charge_ring(rules)
		var zone: Array = actor.snapshot().attack_cells.duplicate()
		_expect(zone.size() == examples[anchor] and _unique(zone), "Clipping must retain exactly the available part of the thirty-six-cell zone at %s." % anchor)
		for spot: Vector2i in zone:
			_expect(rules.board.contains(spot), "Clipped electricity may not escape the board.")
		for spot: Vector2i in actor.body_cells_at(anchor):
			_expect(zone.has(spot), "Clipping must retain every body cell.")
		_expect(_same_cells(actor.warning_cells(), zone), "Every clipped warning must show exactly the forthcoming discharge.")
		actor.advance_time(actor.phase_left, rules)
		_expect(actor.phase == "attack_active" and _same_cells(actor.danger_cells(), zone), "After the warning, the clipped danger zone must match it exactly.")


func test_electric_warning_is_nonlethal_and_active_ring_hits_body() -> void:
	var rules = _rules()
	var actor = _actor(12, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "The electric warning must be reachable.")
	var ring: Array = actor.snapshot().attack_cells.duplicate()
	for spot: Vector2i in ring:
		_expect(_hits(actor, [spot]) == actor.body_cells_at(actor.cell).has(spot), "Charging electricity adds no collision; the existing beetle body remains lethal.")
	_expect(_until(actor, rules, ["attack_active"]), "A safe ring activates after its complete warning.")
	for spot: Vector2i in ring:
		_expect(_hits(actor, [Vector2i(23, 19), spot]), "Active ring contact must include every player body segment.")
	_expect(_same_cells(actor.snapshot().attack_cells, ring), "The active hazard must retain the warned ring.")
	_expect(_same_cells(actor.danger_cells(), ring), "All and only the warned electrical cells become dangerous.")


func test_electric_zone_preserves_warning_and_active_durations() -> void:
	var rules = _rules()
	var actor = _actor(12, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "The electric warning must be reachable.")
	_expect(is_equal_approx(actor.phase_left, Balance.ELECTRIC_BEETLE_WARNING_SECONDS), "The enlarged zone keeps the existing complete charge time.")
	var warned: Array = actor.warning_cells().duplicate()
	var before: Dictionary = actor.snapshot()
	for delta in [0.0, -1.0, NAN, INF, -INF]:
		actor.advance_time(delta, rules)
		_expect(actor.snapshot() == before, "Nonadvancing clocks cannot consume the electrical warning or alter its zone.")
	actor.advance_time(Balance.ELECTRIC_BEETLE_WARNING_SECONDS - 0.0001, rules)
	_expect(actor.phase == "attack_warning" and _same_cells(actor.warning_cells(), warned), "The whole warning persists until its existing deadline.")
	actor.advance_time(0.0001, rules)
	_expect(actor.phase == "attack_active" and is_equal_approx(actor.phase_left, Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS), "Activation starts the unchanged full discharge lifetime.")
	actor.advance_time(Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS - 0.0001, rules)
	_expect(actor.phase == "attack_active" and _same_cells(actor.danger_cells(), warned), "The enlarged discharge retains its exact zone for the complete active interval.")
	actor.advance_time(0.0001, rules)
	_expect(actor.phase == "active" and actor.attack_cells.is_empty(), "The attack expires at its existing deadline and releases every electrical field.")
	_expect(is_equal_approx(actor.phase_left, actor.movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS)), "Movement resumes with the original grid step interval.")


func test_electric_attack_expires_and_movement_resumes() -> void:
	var rules = _rules()
	var actor = _actor(12, rules)
	_expect(_until(actor, rules, ["attack_active"]), "The electric attack activates.")
	var ring: Array = actor.snapshot().attack_cells.duplicate()
	actor.advance_time(actor.phase_left, rules)
	_expect(actor.phase != "attack_active", "Electricity must end after its configured short lifetime.")
	for spot: Vector2i in ring:
		_expect(actor.danger_cells().has(spot) == actor.body_cells_at(actor.cell).has(spot), "Expired electrical fields cannot remain lethal outside the unchanged beetle body.")
	_expect(_until(actor, rules, ["active"]), "The beetle resumes ordinary mobile activity after discharging.")


func test_hunter_warns_all_possible_straight_shot_lanes() -> void:
	var rules = _rules()
	var actor = _actor(13, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "The hunter periodically prepares a shot.")
	var state: Dictionary = actor.snapshot()
	_expect(not state.attack_cells.is_empty() and actor.projectiles.is_empty(), "A shot must have a visible lane warning before any projectile exists.")
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var spot: Vector2i = actor._muzzle(direction)
		while rules.board.contains(spot):
			_expect(state.warning_cells.has(spot), "Every possible cardinal flight lane must be warned before shot-time aiming.")
			spot += direction


func test_hunter_aims_at_shot_time_then_keeps_a_fixed_cardinal_course() -> void:
	var rules = _rules()
	var actor = _actor(13, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "Shot warning is reachable.")
	rules.snake.cells.assign([Vector2i(actor.cell.x, 16), Vector2i(actor.cell.x, 17), Vector2i(actor.cell.x, 18)])
	actor.advance_time(actor.phase_left, rules)
	_expect(actor.projectiles.size() == 1, "The warning produces exactly one projectile.")
	if actor.projectiles.is_empty():
		return
	var direction: Vector2i = actor.projectiles[0].direction
	_expect(direction == Vector2i.DOWN, "The shot uses the head's direction at firing time.")
	rules.snake.cells.assign([Vector2i(20, 2), Vector2i(19, 2), Vector2i(18, 2)])
	for tick in range(3):
		actor.advance_time(0.01, rules)
		if not actor.projectiles.is_empty():
			_expect(actor.projectiles[0].direction == direction, "The fired projectile cannot home toward a changed Snake head.")


func test_projectiles_move_independently_and_despawn_at_board_edge() -> void:
	var rules = _rules()
	var actor = _actor(13, rules)
	actor.phase_left = 100.0
	actor.next_cell = actor.cell
	actor.projectiles.assign([{"cell": Vector2i(22, 5), "direction": Vector2i.RIGHT, "remaining": 0.01}])
	var anchor: Vector2i = actor.cell
	actor.advance_time(0.01, rules)
	_expect(actor.cell == anchor and actor.projectiles.size() == 1 and actor.projectiles[0].cell == Vector2i(23, 5), "An independent projectile moves while its shooter stands still.")
	actor.advance_time(1.0, rules)
	_expect(actor.projectiles.is_empty(), "A projectile disappears immediately after leaving the raster.")


func test_projectile_sweep_hits_a_body_segment_between_endpoints() -> void:
	var rules = _rules()
	rules.snake.cells.assign([Vector2i(19, 15), Vector2i(7, 5), Vector2i(18, 15)])
	var actor = _actor(13, rules)
	actor.phase_left = 100.0
	actor.projectiles.assign([{"cell": Vector2i(5, 5), "direction": Vector2i.RIGHT, "remaining": 0.001}])
	var event: Dictionary = actor.advance_time(0.4, rules)
	_expect(not event.lethal and actor.projectiles[0].cell == Vector2i(6, 5), "A stalled tick advances only one visible grid step, never skipping an occupied intermediate cell.")
	event = actor.advance_time(0.4, rules)
	_expect(event.lethal and actor.projectiles[0].cell == Vector2i(7, 5), "The next individual grid boundary must detect the middle player body segment.")


func test_projectile_count_is_bounded_and_each_shot_is_announced() -> void:
	var rules = _rules()
	var actor = _actor(13, rules)
	var seen_warning: bool = false
	var previous_count: int = 0
	var produced: bool = false
	for tick in range(500):
		if actor.phase == "attack_warning":
			seen_warning = true
		actor.advance_time(0.025, rules)
		if actor.projectiles.size() > previous_count:
			_expect(seen_warning, "Every newly appearing projectile needs a preceding visible charge.")
			produced = true
			seen_warning = false
		_expect(actor.projectiles.size() <= Balance.PROJECTILE_MAX_COUNT, "Simultaneous projectiles cannot exceed central configuration.")
		previous_count = actor.projectiles.size()
	_expect(produced, "The hunter actually shoots during the simulation.")


func test_rammer_footprint_rotates_and_warning_contains_whole_charge() -> void:
	var rules = _rules()
	var actor = _actor(14, rules)
	_expect(actor.footprint_size_for_heading(Vector2i.RIGHT) == Vector2i(3, 2) and actor.footprint_size_for_heading(Vector2i.DOWN) == Vector2i(2, 3), "The six-cell rammer footprint must rotate with its movement direction.")
	_expect(_until(actor, rules, ["attack_warning"]), "The rammer eventually announces a charge.")
	var state: Dictionary = actor.snapshot()
	_expect(state.charge_direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP], "The charge axis must be cardinal.")
	for step in range(1, int(state.charge_steps_left) + 1):
		for spot: Vector2i in actor.body_cells_at(actor.cell + state.charge_direction * step, state.charge_direction):
			_expect(state.warning_cells.has(spot), "Every cell swept by all six body cells must be in the announced corridor.")


func test_rammer_charge_direction_cannot_follow_a_changed_target() -> void:
	var rules = _rules()
	var actor = _actor(14, rules)
	_expect(_until(actor, rules, ["attack_warning"]), "The rammer warns before charging.")
	var direction: Vector2i = actor.charge_direction
	rules.snake.cells.assign([Vector2i(21, 17), Vector2i(20, 17), Vector2i(19, 17)])
	_expect(_until(actor, rules, ["charging"]), "The announced rammer charge begins.")
	var before: Vector2i = actor.cell
	actor.advance_time(0.05, rules)
	var difference: Vector2i = actor.cell - before
	_expect(actor.charge_direction == direction and (difference == Vector2i.ZERO or (difference.x * direction.y == difference.y * direction.x and difference.x * direction.x + difference.y * direction.y > 0)), "Moving the target cannot turn an already announced charge.")


func test_rammer_sweep_hits_every_crossed_body_cell() -> void:
	for offset in [1, 2, 3]:
		var rules = _rules()
		var actor = _actor(14, rules)
		actor.cell = Vector2i(3, 3)
		actor.heading = Vector2i.RIGHT
		actor.phase = "charging"
		actor.phase_left = 0.001
		actor.charge_direction = Vector2i.RIGHT
		actor.charge_steps_left = 5
		rules.snake.cells.assign([Vector2i(20, 15), Vector2i(5 + offset, 4), Vector2i(19, 15)])
		var hit: bool = false
		for step in range(5):
			var before: Vector2i = actor.cell
			var event: Dictionary = actor.advance_time(0.3, rules)
			_expect(actor.cell.x - before.x <= 1, "Even a stalled charge tick may not skip an intervening raster cell.")
			hit = hit or bool(event.lethal)
		_expect(hit, "A high-speed charge must detect intermediate non-anchor body contact at offset %d." % offset)


func test_rammer_stops_at_edge_then_has_a_recovery_interval() -> void:
	var rules = _rules()
	var actor = _actor(14, rules)
	actor.cell = Vector2i(20, 2)
	actor.heading = Vector2i.RIGHT
	actor.phase = "charging"
	actor.phase_left = 0.001
	actor.charge_direction = Vector2i.RIGHT
	actor.charge_steps_left = 10
	for step in range(12):
		if actor.phase == "cooldown":
			break
		actor.advance_time(1.0, rules)
	for spot: Vector2i in actor.body_cells_at(actor.cell):
		_expect(rules.board.contains(spot), "The charging footprint must stop fully inside a board edge.")
	_expect(actor.phase == "cooldown" and actor.phase_left > 0.0, "A completed charge has a real standing recovery interval.")
	var anchor: Vector2i = actor.cell
	actor.advance_time(actor.phase_left * 0.5, rules)
	_expect(actor.cell == anchor and actor.phase == "cooldown", "The rammer cannot immediately charge again while recovering.")


func test_shadow_spawns_with_five_contiguous_unique_segments() -> void:
	for seed_value in range(20):
		var rules = _rules()
		var director = _director(15, rules, seed_value)
		var cells: Array = director.snapshot().body_cells
		_expect(cells.size() == 5 and _contiguous(cells), "A fresh enemy Snake needs five unique cardinally connected segments.")
		_expect(_same_cells(cells, director.snapshot().segments), "Snapshot body collision must include exactly head, body and tail.")


func test_shadow_moves_without_reversing_or_breaking_its_body() -> void:
	var rules = _rules()
	var actor = _actor(15, rules)
	var moved: bool = false
	for tick in range(180):
		var before: Array = actor.segments.duplicate()
		var heading: Vector2i = actor.heading
		actor.advance_time(0.025, rules)
		_expect(_contiguous(actor.segments), "Enemy Snake stays connected and cannot intersect itself.")
		for spot: Vector2i in actor.segments:
			_expect(rules.board.contains(spot), "Enemy Snake avoids walls.")
		if actor.segments[0] != before[0]:
			moved = true
			var difference: Vector2i = actor.segments[0] - before[0]
			_expect(difference != -heading and absi(difference.x) + absi(difference.y) == 1, "Enemy head uses one cardinal step and never reverses into its neck.")
	_expect(moved, "The enemy Snake must actively move toward food.")


func test_shadow_can_enter_its_vacating_tail_without_growth() -> void:
	var rules = _rules()
	var actor = _actor(15, rules)
	actor.segments.assign([Vector2i(4, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3)])
	actor.cell = actor.segments[0]
	actor.heading = Vector2i.UP
	rules.food = Vector2i(4, 2)
	actor._activate(rules)
	actor.advance_time(actor.phase_left, rules)
	_expect(actor.segments[0] == Vector2i(4, 3) and actor.segments.size() == 8 and _contiguous(actor.segments), "The food-seeking route may follow its tail when that tail vacates this step.")


func test_shadow_apple_growth_reports_one_theft_without_player_mutation() -> void:
	var rules = _rules()
	var actor = _actor(15, rules)
	actor.segments.assign([Vector2i(6, 4), Vector2i(5, 4), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4)])
	actor.cell = actor.segments[0]
	actor.heading = Vector2i.RIGHT
	rules.food = Vector2i(7, 4)
	actor._activate(rules)
	var player: Array = rules.snake.cells.duplicate()
	var event: Dictionary = actor.advance_time(actor.phase_left, rules)
	_expect(event.food_stolen and actor.segments.size() == 6 and actor.segments[0] == rules.food, "Reaching a real apple grows exactly one enemy segment and emits one theft.")
	_expect(rules.score == 0 and rules.snake.cells == player and rules.food == Vector2i(7, 4), "Enemy logic may not directly mutate player food, score, body or wallet.")
	for tick in range(20):
		_expect(not actor.advance_time(0.01, rules).food_stolen, "The same unreplaced apple cannot be counted twice.")
	_expect(actor.segments.size() == 6, "An unreplaced apple cannot repeatedly grow the enemy.")


func test_shadow_speed_tracks_the_configured_player_interval() -> void:
	for interval in [0.18, 0.12, 0.075]:
		var rules = _rules()
		var actor = _actor(15, rules)
		actor.set_player_step_seconds(interval)
		actor._activate(rules)
		var before: Vector2i = actor.segments[0]
		actor.advance_time(interval / 0.90 - 0.00001, rules)
		_expect(actor.segments[0] == before, "Enemy Snake waits the full configured player step interval.")
		actor.advance_time(0.00001, rules)
		_expect(actor.segments[0] != before, "Enemy Snake moves at the requested player-equivalent speed.")


func test_illusionist_generates_bounded_temporary_free_fake_apples() -> void:
	var rules = _rules()
	var actor = _actor(16, rules)
	var generated: bool = false
	var previous: Dictionary = {}
	for tick in range(300):
		actor.advance_time(0.05, rules)
		var seen: Dictionary = {}
		for fake: Dictionary in actor.fake_apples:
			generated = true
			_expect(rules.board.contains(fake.cell) and fake.cell != rules.food and not rules.snake.cells.has(fake.cell), "A fake apple appears only on a genuinely free raster cell.")
			if not previous.has(fake.cell):
				_expect(not actor.body_cells_at(actor.cell).has(fake.cell), "A newly created fake apple avoids its creator's complete footprint.")
			_expect(not seen.has(fake.cell) and fake.remaining > 0.0 and fake.duration > 0.0, "Fake apples are unique with positive bounded lifetimes.")
			seen[fake.cell] = true
		_expect(actor.fake_apples.size() <= Balance.FAKE_APPLE_MAX_COUNT, "Concurrent fake apples obey central limits.")
		previous = seen
	_expect(generated, "The illusionist actually creates fake apples during play.")


func test_fake_apple_is_head_only_and_consumed_exactly_once() -> void:
	var rules = _rules()
	var actor = _actor(16, rules)
	var body_cell: Vector2i = rules.snake.cells[1]
	actor.fake_apples.assign([{"cell": body_cell, "remaining": 1.0, "duration": 1.0}])
	_expect(actor.consume_head_contact(rules.snake.head) == 0 and actor.fake_apples.size() == 1, "Player body contact cannot consume a fake or debit the wallet.")
	_expect(actor.consume_head_contact(body_cell) == 1 and actor.fake_apples.is_empty(), "Head contact consumes one fake and requests exactly one wallet apple.")
	_expect(actor.consume_head_contact(body_cell) == 0, "A consumed fake cannot be triggered again.")
	_expect(rules.score == 0 and rules.snake.cells.size() == 3, "Actor contact reports a penalty without mutating the player model itself.")


func test_fake_apple_expiry_and_reset_remove_old_contacts() -> void:
	var rules = _rules()
	var actor = _actor(16, rules)
	actor.fake_apples.assign([{"cell": Vector2i(7, 7), "remaining": 0.01, "duration": 1.0}])
	actor.phase_left = 100.0
	actor.advance_time(0.01, rules)
	_expect(actor.fake_apples.is_empty() and actor.consume_head_contact(Vector2i(7, 7)) == 0, "An uncollected fake expires exactly at its lifetime boundary.")
	actor.fake_apples.assign([{"cell": Vector2i(7, 7), "remaining": 1.0, "duration": 1.0}])
	actor.start(rules)
	_expect(actor.fake_apples.is_empty(), "Restarting an actor cannot retain previous fake apples.")
