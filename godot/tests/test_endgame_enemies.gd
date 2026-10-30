extends RefCounted
## Seeded grid simulations for rounds 17–19. Behavioural boundary cases use
## public actor state as fixtures; the assertions do not repeat attack planners.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const IDS := {17: "arsonist", 18: "gravity_core", 19: "summoner"}
const NO_CELL := Vector2i(-1, -1)

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	var cases: Array[String] = [
		"test_exact_endgame_assignments_and_reserved_bosses",
		"test_complete_spawn_footprints_are_free_and_announced",
		"test_non_anchor_spawn_overlap_cancels_activation",
		"test_crowded_board_waits_without_forcing_a_spawn",
		"test_each_body_cell_hits_any_player_segment",
		"test_seeded_cycles_reproduce_and_invalid_time_does_nothing",
		"test_all_snapshot_cells_and_reservations_are_unique_and_bounded",
		"test_snapshots_cannot_mutate_live_nested_effects",
		"test_clear_and_restart_remove_all_owned_effects",
		"test_eighteen_requested_world_designs_are_distinct",
		"test_mobile_bodies_use_only_their_announced_grid_step",
		"test_arsonist_regularly_creates_connected_multicell_patches",
		"test_fire_warning_is_nonlethal_then_active_fire_hits_the_body",
		"test_fire_expires_without_refreshing_its_lifetime",
		"test_fire_activation_rechecks_a_newly_occupied_segment",
		"test_fire_activation_preserves_an_already_queued_escape",
		"test_fire_rejects_a_long_corridor_trap_beyond_the_initial_turns",
		"test_simultaneous_fire_groups_cannot_exceed_the_field_limit",
		"test_new_warnings_survive_a_large_time_slice",
		"test_gravity_warning_then_head_only_nonlethal_status",
		"test_gravity_naturally_warns_the_complete_multicell_field_then_expires",
		"test_gravity_effects_expire_and_do_not_stack",
		"test_gravity_relocation_warns_all_nine_new_body_cells",
		"test_gravity_relocation_rechecks_non_anchor_snake_food_and_reservation",
		"test_gravity_relocation_commits_only_the_announced_free_destination",
		"test_summoner_creates_multiple_independent_announced_creatures",
		"test_summon_activation_rechecks_occupied_warning_cells",
		"test_summon_activation_rechecks_food_and_other_reservations",
		"test_creatures_follow_on_cardinal_announced_steps",
		"test_active_creature_hits_any_snake_segment",
		"test_creatures_expire_and_release_food_reservations",
		"test_creature_lifetimes_and_moves_are_independent",
		"test_summon_difficulty_ramps_with_round_time_and_has_a_hard_cap",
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
		_failures.append("Endgame enemies / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 1729)
	rules.start_round()
	rules.food = Vector2i(21, 17)
	return rules


func _director(number: int, rules, seed_value: int = 1729):
	var director = Director.new(seed_value)
	director.start_round(number, rules)
	return director


func _actor(number: int, rules):
	var actor = _director(number, rules).enemy
	actor.cell = Vector2i(3, 3)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	actor._activate(rules)
	return actor


func _unique(cells: Array) -> bool:
	var seen: Dictionary = {}
	for spot in cells:
		seen[spot] = true
	return seen.size() == cells.size()


func _hits(actor, cells: Array) -> bool:
	var probe: Array[Vector2i] = []
	probe.assign(cells)
	return actor.hits_snake(probe)


func _effect(spot: Vector2i, kind: String, phase: String, remaining: float = 0.2, group: int = 99) -> Dictionary:
	return {"cell": spot, "kind": kind, "phase": phase, "remaining": remaining,
		"duration": 0.6, "group_id": group}


func _creature(spot: Vector2i, phase: String = "active", lifetime: float = 2.0) -> Dictionary:
	return {"id": 99, "cell": spot, "next_cell": spot, "heading": Vector2i.RIGHT,
		"phase": phase, "remaining": lifetime, "duration": 2.0,
		"move_left": Balance.SUMMONER_CREATURE_STEP_SECONDS}


func _wait_for(actor, rules, predicate: Callable, limit: int = 800) -> bool:
	for tick in range(limit):
		if predicate.call(actor.snapshot()):
			return true
		actor.advance_time(0.025, rules)
	return predicate.call(actor.snapshot())


func _connected(cells: Array) -> bool:
	if cells.is_empty():
		return false
	var seen: Array = [cells[0]]
	var cursor: int = 0
	while cursor < seen.size():
		var source: Vector2i = seen[cursor]
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var adjacent: Vector2i = source + direction
			if cells.has(adjacent) and not seen.has(adjacent):
				seen.append(adjacent)
		cursor += 1
	return seen.size() == cells.size()


func test_exact_endgame_assignments_and_reserved_bosses() -> void:
	var rules = _rules()
	for number in IDS:
		var director = _director(number, rules)
		_expect(director.snapshot().enemy_id == IDS[number] and director.actors.size() == 1,
			"Every requested round creates exactly its assigned actor.")
		_expect(not Balance.parameters_for(IDS[number]).is_empty(), "Important tuning values must be central.")
	_expect(_director(20, rules).snapshot().enemy_id == "chaos_hydra", "The final boss retains its distinct round-twenty assignment.")
	for number in [0, 21]:
		_expect(_director(number, rules).snapshot().enemy_id.is_empty(), "Invalid rounds stay empty.")


func test_complete_spawn_footprints_are_free_and_announced() -> void:
	for seed_value in range(10):
		for number in IDS:
			var rules = _rules()
			var state: Dictionary = _director(number, rules, seed_value).snapshot()
			_expect(state.phase == "warning" and state.body_cells.size() == (9 if number == 18 else 4),
				"A spawn must announce the real full rectangular body.")
			for spot: Vector2i in state.body_cells:
				_expect(state.warning_cells.has(spot) and rules.board.contains(spot), "Every body corner is visibly announced inside the grid.")
				_expect(not rules.snake.cells.has(spot) and spot != rules.food, "Every occupied cell avoids Snake and apple.")
				var difference: Vector2i = spot - rules.snake.head
				_expect(absi(difference.x) + absi(difference.y) >= Balance.SAFE_HEAD_DISTANCE,
					"All body cells retain the configured reaction distance.")
				for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
					_expect(spot != rules.snake.head + rules.snake.direction * distance, "No corner may appear in the immediate forward lane.")


func test_non_anchor_spawn_overlap_cancels_activation() -> void:
	for number in IDS:
		var rules = _rules()
		var director = _director(number, rules)
		var corner: Vector2i = director.snapshot().body_cells.back()
		rules.snake.cells.append(corner)
		var event: Dictionary = director.advance_time(Balance.SPAWN_WARNING_SECONDS, rules)
		_expect(not event.lethal and not director.hits_snake(rules.snake.cells), "A body segment entering any warned corner cancels activation.")
		_expect(not director.snapshot().danger_cells.has(corner), "A blocked corner cannot turn lethal at warning expiry.")


func test_crowded_board_waits_without_forcing_a_spawn() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	for number in IDS:
		var director = _director(number, rules)
		for tick in range(3):
			var event: Dictionary = director.advance_time(1.0, rules)
			_expect(not event.lethal and not event.food_stolen and director.reserved_cells().is_empty(),
				"A full board waits without illegal spawns, false deaths or apple changes.")


func test_each_body_cell_hits_any_player_segment() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		var state: Dictionary = actor.snapshot()
		_expect(state.body_cells.size() == (9 if number == 18 else 4), "Actual collision dimensions must be 2x2, 3x3 and 2x2.")
		for spot: Vector2i in state.body_cells:
			_expect(_hits(actor, [Vector2i(23, 19), spot, Vector2i(22, 19)]), "Every body cell kills on any Snake segment, including a non-head contact.")


func test_seeded_cycles_reproduce_and_invalid_time_does_nothing() -> void:
	for number in IDS:
		var rules = _rules()
		var first = _director(number, rules, 711)
		var second = _director(number, rules, 711)
		for tick in range(80):
			_expect(first.snapshot() == second.snapshot(), "Equal seeds and observations produce repeatable actor/effect cycles.")
			first.enemy.advance_time(0.075, rules)
			second.enemy.advance_time(0.075, rules)
		var before: Dictionary = first.snapshot()
		for delta in [0.0, -1.0, NAN, INF, -INF]:
			first.advance_time(delta, rules)
			_expect(first.snapshot() == before, "Invalid or zero time cannot change actors or their independent timers.")


func test_all_snapshot_cells_and_reservations_are_unique_and_bounded() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		for tick in range(200):
			var state: Dictionary = actor.snapshot()
			for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells"]:
				_expect(_unique(state[key]), "A cell cannot be duplicated in %s." % key)
				for spot: Vector2i in state[key]:
					_expect(rules.board.contains(spot), "Every body, warning and attack remains inside the existing grid.")
			var reserved: Array = actor.reserved_cells()
			_expect(_unique(reserved), "Food reservations are unique even where fields overlap.")
			for spot: Vector2i in reserved:
				_expect(rules.board.contains(spot), "No food reservation may lie outside the grid.")
			actor.advance_time(0.1, rules)


func test_snapshots_cannot_mutate_live_nested_effects() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		if number == 19:
			actor.creatures.append(_creature(Vector2i(7, 7)))
		else:
			actor.effects.append(_effect(Vector2i(7, 7), "fire" if number == 17 else "gravity", "warning"))
		var before: Dictionary = actor.snapshot()
		var copied: Dictionary = actor.snapshot()
		for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells", "effect_cells", "creatures"]:
			if copied.has(key):
				if not copied[key].is_empty() and copied[key][0] is Dictionary:
					copied[key][0]["cell"] = NO_CELL
				copied[key].clear()
		_expect(actor.snapshot() == before, "Renderer mutation of any returned nested array cannot change live behaviour.")


func test_clear_and_restart_remove_all_owned_effects() -> void:
	for number in IDS:
		var rules = _rules()
		var director = _director(number, rules)
		var actor = director.enemy
		for tick in range(160):
			actor.advance_time(0.05, rules)
		actor.start(rules)
		_expect(actor.snapshot().effect_cells.is_empty() and actor.snapshot().get("creatures", []).is_empty(),
			"Starting again cannot retain fire, gravity or creatures from the previous round.")
		director.clear()
		_expect(director.actors.is_empty() and director.reserved_cells().is_empty() and director.snapshot().effect_cells.is_empty(),
			"Director cleanup releases all owned actors, hazards and food reservations.")
		_expect(not bool(director.status_at(rules.snake.head).get("gravity", false)), "Cleanup also clears gravity contact.")


func test_eighteen_requested_world_designs_are_distinct() -> void:
	var designs: Dictionary = {}
	for enemy_id in IDS.values():
		for background in Catalog.BACKGROUND_IDS:
			var appearance: Dictionary = Catalog.appearance(enemy_id, background)
			_expect(appearance.enemy_id == enemy_id and appearance.background_id == background and not str(appearance.design).is_empty(),
				"All three actors need an explicit appearance for every existing world.")
			_expect(not designs.has(appearance.design), "Every requested actor/world pair has a distinct design identity.")
			designs[appearance.design] = true
	_expect(designs.size() == 18, "Three actors times six worlds must produce eighteen designs.")


func test_mobile_bodies_use_only_their_announced_grid_step() -> void:
	for number in [17, 19]:
		var rules = _rules()
		var actor = _actor(number, rules)
		var start: Vector2i = actor.cell
		var planned: Vector2i = actor.next_cell
		var warning: Array = actor.warning_cells()
		actor.advance_time(actor.phase_left, rules)
		var distance: Vector2i = actor.cell - start
		_expect(absi(distance.x) + absi(distance.y) <= 1, "A moving body advances at most one cardinal grid step.")
		if actor.cell != start:
			_expect(actor.cell == planned, "The actual step must be its already announced destination.")
			for spot: Vector2i in actor.body_cells_at(actor.cell):
				_expect(warning.has(spot), "Every incoming body corner was visible throughout its warning interval.")


func test_arsonist_regularly_creates_connected_multicell_patches() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	_expect(_wait_for(actor, rules, func(state): return not state.effect_cells.is_empty()), "The moving arsonist must create fire without external triggers.")
	var groups: Dictionary = {}
	for effect: Dictionary in actor.effects:
		_expect(effect.kind == "fire" and effect.phase == "warning" and float(effect.remaining) > 0.0,
			"Every new fire cell starts with a positive visible warning.")
		var id = effect.get("group_id", 0)
		if not groups.has(id):
			groups[id] = []
		groups[id].append(effect.cell)
		_expect(not rules.snake.cells.has(effect.cell) and effect.cell != rules.food, "New fire cannot appear on the Snake or its apple.")
	_expect(actor.effects.size() >= 3, "An attack creates connected fire areas instead of isolated single-cell sparks.")
	for cells: Array in groups.values():
		_expect(_connected(cells), "Each simultaneously announced patch must form a connected line or area.")


func test_fire_warning_is_nonlethal_then_active_fire_hits_the_body() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.effects.append(_effect(spot, "fire", "warning"))
	_expect(actor.warning_cells().has(spot) and not _hits(actor, [spot]), "Warned fire is visible but harmless.")
	actor.advance_time(0.2, rules)
	_expect(actor.danger_cells().has(spot) and _hits(actor, [Vector2i(20, 19), spot]), "Active fire kills even when only a middle Snake segment touches it.")
	_expect(actor.effects.size() == 1 and is_equal_approx(float(actor.effects[0].remaining), Balance.ARSONIST_FIELD_SECONDS),
		"Crossing the warning boundary must retain the full configured active lifetime.")


func test_fire_expires_without_refreshing_its_lifetime() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.effects.append(_effect(spot, "fire", "active", 0.2))
	actor.advance_time(0.1, rules)
	_expect(actor.danger_cells().has(spot), "Fire remains active before its promised expiry.")
	actor.advance_time(0.1, rules)
	_expect(not actor.danger_cells().has(spot) and not actor.reserved_cells().has(spot), "At expiry fire and its food reservation disappear completely.")


func test_fire_activation_rechecks_a_newly_occupied_segment() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.effects.append(_effect(spot, "fire", "warning"))
	actor.effects.append(_effect(spot + Vector2i.RIGHT, "fire", "warning"))
	rules.snake.cells.append(spot + Vector2i.RIGHT)
	var event: Dictionary = actor.advance_time(0.2, rules)
	_expect(not event.lethal and not actor.danger_cells().has(spot + Vector2i.RIGHT),
		"A Snake that enters a warned patch must not die when its timer reaches zero.")


func test_fire_activation_preserves_an_already_queued_escape() -> void:
	var rules = _rules()
	rules.snake.cells.assign([Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10), Vector2i(7, 10), Vector2i(6, 10)])
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.RIGHT)
	var actor = _actor(17, rules)
	actor.phase_left = 100.0
	var forced: Vector2i = rules.snake.head + Vector2i.UP
	actor.effects.append(_effect(forced, "fire", "warning"))
	actor.effects.append(_effect(forced + Vector2i.RIGHT, "fire", "warning"))
	actor.advance_time(0.2, rules)
	_expect(not actor.danger_cells().has(forced), "Fire activation cannot close the mandatory first buffered FIFO turn.")
	_expect(rules.queued_turns() == [Vector2i.UP, Vector2i.RIGHT] and rules.snake.cells.size() == 5,
		"Fairness checks must not consume, rewrite or truncate real Snake state.")


func test_fire_rejects_a_long_corridor_trap_beyond_the_initial_turns() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	actor.phase_left = 100.0
	actor._attack_left = 100.0
	actor.next_cell = actor.cell
	actor.set_player_step_seconds(0.075)
	# A long contiguous Snake enters a one-cell corridor. Its only later exit
	# is eighteen steps ahead; the immediate six/twelve steps look harmless.
	rules.snake.cells.assign([Vector2i(2, 10), Vector2i(1, 10), Vector2i(0, 10)])
	for y in range(11, 20):
		rules.snake.cells.append(Vector2i(0, y))
	for x in range(1, 13):
		rules.snake.cells.append(Vector2i(x, 19))
	rules.snake.direction = Vector2i.RIGHT
	rules.clear_turns()
	rules.food = Vector2i(21, 2)
	var door := Vector2i(20, 9)
	for x in range(24):
		for y in [9, 11]:
			var wall := Vector2i(x, y)
			if wall != door and not rules.snake.cells.has(wall):
				actor.external_danger.append(wall)
	actor.external_danger.append(Vector2i(23, 10))
	actor.effects.append(_effect(door, "fire", "warning"))
	var original: Array = rules.snake.cells.duplicate()
	actor.advance_time(0.2, rules)
	_expect(actor.effects.is_empty() and not actor.danger_cells().has(door),
		"Fire must cancel when it closes the only distant exit before its full active lifetime ends.")
	_expect(rules.snake.cells == original and rules.queued_turns().is_empty(),
		"A long-horizon safety search cannot mutate the real long Snake or fabricate queue turns.")


func test_simultaneous_fire_groups_cannot_exceed_the_field_limit() -> void:
	var rules = _rules()
	var actor = _actor(17, rules)
	var max_groups: int = 0
	for tick in range(700):
		actor.advance_time(0.025, rules)
		_expect(actor.effects.size() <= Balance.ARSONIST_MAX_FIELDS, "Concurrent fire is bounded by its central limit.")
		var groups: Dictionary = {}
		for effect: Dictionary in actor.effects:
			groups[effect.get("group_id", -1)] = true
		max_groups = maxi(max_groups, groups.size())
	_expect(max_groups >= 2, "Successive attacks can leave several finite fire areas present simultaneously.")


func test_new_warnings_survive_a_large_time_slice() -> void:
	for number in IDS:
		var rules = _rules()
		var actor = _actor(number, rules)
		actor.phase_left = 0.001
		actor.advance_time(100.0, rules)
		for effect: Dictionary in actor.snapshot().effect_cells:
			_expect(effect.phase == "warning", "A large frame must not consume a newly generated field warning in the same call.")
		for creature: Dictionary in actor.snapshot().get("creatures", []):
			_expect(creature.phase == "warning", "A newly summoned creature cannot skip its spawn warning in a hitch.")


func test_gravity_warning_then_head_only_nonlethal_status() -> void:
	var rules = _rules()
	var actor = _actor(18, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.effects.append(_effect(spot, "gravity", "warning"))
	_expect(not bool(actor.status_at(spot).get("gravity", false)) and not _hits(actor, [spot]), "Gravity warning is nonlethal and cannot accelerate the Snake.")
	actor.advance_time(0.2, rules)
	_expect(bool(actor.status_at(spot).get("gravity", false)), "An active field reports contact exactly at the queried head cell.")
	_expect(not bool(actor.status_at(spot + Vector2i.RIGHT).get("gravity", false)) and not _hits(actor, [spot]),
		"An adjacent head is unaffected and gravity itself is not a lethal fire field.")


func test_gravity_naturally_warns_the_complete_multicell_field_then_expires() -> void:
	var rules = _rules()
	var actor = _actor(18, rules)
	actor._relocate_left = 100.0
	_expect(_wait_for(actor, rules, func(state): return not state.effect_cells.is_empty()),
		"The core must generate its surrounding gravity field without injected contacts.")
	var expected_side: int = Balance.GRAVITY_FIELD_RADIUS * 2 + 1
	_expect(actor.effects.size() == expected_side * expected_side - 9,
		"The configured radius covers the whole square surrounding the lethal three-by-three body.")
	for effect: Dictionary in actor.effects:
		_expect(effect.phase == "warning" and actor.warning_cells().has(effect.cell)
			and not bool(actor.status_at(effect.cell).get("gravity", false)),
			"Every natural field cell has its full non-active visible warning.")
	actor.advance_time(Balance.GRAVITY_WARNING_SECONDS, rules)
	for effect: Dictionary in actor.effects:
		_expect(effect.phase == "active" and bool(actor.status_at(effect.cell).get("gravity", false))
			and is_equal_approx(float(effect.remaining), Balance.GRAVITY_FIELD_SECONDS),
			"All warned cells activate with the full configured finite lifetime.")
	actor.advance_time(Balance.GRAVITY_FIELD_SECONDS, rules)
	_expect(actor.effects.is_empty(), "The naturally generated field fully expires before another interval starts.")


func test_gravity_effects_expire_and_do_not_stack() -> void:
	var rules = _rules()
	var actor = _actor(18, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.effects.append(_effect(spot, "gravity", "active"))
	actor.effects.append(_effect(spot, "gravity", "active"))
	_expect(actor.status_at(spot).get("gravity", false) is bool and actor.status_at(spot).gravity,
		"Overlapping fields expose one boolean contact instead of an accumulated multiplier.")
	actor.advance_time(0.2, rules)
	_expect(not bool(actor.status_at(spot).get("gravity", false)) and actor.effects.is_empty(), "All expired fields release the speed effect immediately.")


func test_gravity_relocation_warns_all_nine_new_body_cells() -> void:
	var rules = _rules()
	var actor = _actor(18, rules)
	_expect(_wait_for(actor, rules, func(state): return state.phase == "teleport_warning"), "The gravity core must periodically announce a relocation.")
	var state: Dictionary = actor.snapshot()
	_expect(state.teleport_target != NO_CELL and state.teleport_target != state.cell, "Relocation changes the core's position.")
	var target: Array = actor.body_cells_at(state.teleport_target)
	_expect(target.size() == 9, "The destination warning covers a complete three-by-three body.")
	for spot: Vector2i in target:
		_expect(state.warning_cells.has(spot) and not rules.snake.cells.has(spot) and spot != rules.food,
			"All incoming corners must be announced and free before relocating.")
	for spot: Vector2i in state.body_cells:
		_expect(_hits(actor, [spot]), "The old body remains lethal until the announced relocation commits.")


func test_gravity_relocation_rechecks_non_anchor_snake_food_and_reservation() -> void:
	for obstacle in ["snake", "food", "reservation"]:
		var rules = _rules()
		var actor = _actor(18, rules)
		_expect(_wait_for(actor, rules, func(state): return state.phase == "teleport_warning"), "A relocation is available for a blocked-corner boundary test.")
		var start: Vector2i = actor.cell
		var target: Vector2i = actor.teleport_target
		var corner: Vector2i = actor.body_cells_at(target).back()
		if obstacle == "snake":
			rules.snake.cells.append(corner)
		elif obstacle == "food":
			rules.food = corner
		else:
			actor.external_reserved.append(corner)
		actor.advance_time(actor.phase_left, rules)
		_expect(actor.cell == start and actor.cell != target, "A %s in any of the nine target cells cancels the relocation." % obstacle)
		_expect(not actor.danger_cells().has(corner), "A blocked destination must not become lethal at the warning boundary.")


func test_gravity_relocation_commits_only_the_announced_free_destination() -> void:
	var rules = _rules()
	var actor = _actor(18, rules)
	_expect(_wait_for(actor, rules, func(state): return state.phase == "teleport_warning"), "A free relocation must be planned.")
	var target: Vector2i = actor.teleport_target
	rules.snake.direction = Vector2i.LEFT
	actor.advance_time(actor.phase_left, rules)
	_expect(actor.cell == target, "A changed head cannot silently redirect the already announced relocation.")
	_expect(actor.snapshot().body_cells.size() == 9, "The complete destination is the new collision body.")


func test_summoner_creates_multiple_independent_announced_creatures() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	var saw_warning: bool = false
	var highest: int = 0
	for tick in range(520):
		actor.advance_time(0.025, rules)
		highest = maxi(highest, actor.creatures.size())
		for creature: Dictionary in actor.creatures:
			if creature.phase == "warning":
				saw_warning = true
				_expect(actor.warning_cells().has(creature.cell) and not actor.danger_cells().has(creature.cell),
					"Spawn warnings must be visible and nonlethal.")
				_expect(not rules.snake.cells.has(creature.cell) and creature.cell != rules.food, "A creature never materializes directly on Snake or apple.")
	_expect(saw_warning and highest >= 2, "Regular summons produce several independent simultaneous creatures, each with a warning.")


func test_summon_activation_rechecks_occupied_warning_cells() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.creatures.append(_creature(spot, "warning", 0.2))
	rules.snake.cells.append(spot)
	var event: Dictionary = actor.advance_time(0.2, rules)
	_expect(not event.lethal and not actor.danger_cells().has(spot), "A newly occupied spawn warning must cancel instead of producing an instant body death.")
	_expect(actor.creatures.is_empty(), "A cancelled creature releases its occupied spawn cell.")


func test_summon_activation_rechecks_food_and_other_reservations() -> void:
	for obstacle in ["food", "reservation"]:
		var rules = _rules()
		var actor = _actor(19, rules)
		actor.phase_left = 100.0
		var spot := Vector2i(8, 5)
		actor.creatures.append(_creature(spot, "warning", 0.2))
		if obstacle == "food":
			rules.food = spot
		else:
			actor.external_reserved.append(spot)
		actor.advance_time(0.2, rules)
		_expect(actor.creatures.is_empty() and not actor.danger_cells().has(spot),
			"A %s arriving during the creature warning must cancel its activation." % obstacle)


func test_creatures_follow_on_cardinal_announced_steps() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(6, 7)
	var warned := Vector2i(7, 7)
	var creature: Dictionary = _creature(spot)
	creature.next_cell = warned
	creature.move_left = 0.2
	actor.creatures.append(creature)
	_expect(actor.warning_cells().has(warned), "An active creature's next independent move is announced.")
	var old_distance: int = absi(spot.x - rules.snake.head.x) + absi(spot.y - rules.snake.head.y)
	actor.advance_time(0.2, rules)
	_expect(actor.creatures.size() == 1 and actor.creatures[0].cell == warned, "A creature advances precisely one previously announced grid step.")
	if actor.creatures.is_empty():
		return
	var next: Vector2i = actor.creatures[0].next_cell
	var new_distance: int = absi(next.x - rules.snake.head.x) + absi(next.y - rules.snake.head.y)
	_expect(new_distance < old_distance, "Its following planned step approaches the Snake's current head.")
	_expect(actor.creatures[0].remaining < 2.0 and actor.cell == Vector2i(3, 3), "Creature lifetime/movement advance independently while the owner waits.")


func test_active_creature_hits_any_snake_segment() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	var spot := Vector2i(8, 5)
	actor.creatures.append(_creature(spot))
	_expect(_hits(actor, [Vector2i(23, 19), spot]), "A one-cell creature hits middle or tail segments as well as the head.")
	_expect(not _hits(actor, [spot + Vector2i.DOWN]), "Adjacent grid cells outside its body remain nonlethal.")


func test_creatures_expire_and_release_food_reservations() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	actor.phase_left = 100.0
	var spot := Vector2i(8, 5)
	actor.creatures.append(_creature(spot, "active", 0.2))
	_expect(actor.reserved_cells().has(spot), "An active creature prevents a real apple from spawning under it.")
	actor.advance_time(0.2, rules)
	_expect(actor.creatures.is_empty() and not actor.danger_cells().has(spot) and not actor.reserved_cells().has(spot),
		"Finite lifetime removes collision, visuals and food reservations together.")


func test_creature_lifetimes_and_moves_are_independent() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	actor.phase_left = 100.0
	var first: Dictionary = _creature(Vector2i(7, 6), "active", 0.2)
	var second: Dictionary = _creature(Vector2i(8, 7), "active", 1.0)
	second.id = 100
	second.next_cell = Vector2i(9, 7)
	second.move_left = 0.1
	actor.creatures.append(first)
	actor.creatures.append(second)
	actor.advance_time(0.1, rules)
	_expect(actor.creatures.size() == 2 and actor.creatures[0].cell == Vector2i(7, 6)
		and actor.creatures[1].cell == Vector2i(9, 7), "One creature can move while the other's independent movement clock still waits.")
	actor.advance_time(0.1, rules)
	_expect(actor.creatures.size() == 1 and actor.creatures[0].id == 100
		and is_equal_approx(float(actor.creatures[0].remaining), 0.8),
		"Expiring the older creature cannot expire or refresh a younger creature's independent lifetime.")


func test_summon_difficulty_ramps_with_round_time_and_has_a_hard_cap() -> void:
	var rules = _rules()
	var actor = _actor(19, rules)
	actor.set_round_elapsed_seconds(0.0)
	var initial: float = actor.summon_interval_seconds()
	var initial_limit: int = actor.creature_limit()
	actor.set_round_elapsed_seconds(Balance.SUMMONER_RAMP_SECONDS * 0.5)
	var middle: float = actor.summon_interval_seconds()
	actor.set_round_elapsed_seconds(Balance.SUMMONER_RAMP_SECONDS)
	var final_interval: float = actor.summon_interval_seconds()
	_expect(initial_limit < actor.creature_limit() and actor.creature_limit() == Balance.SUMMONER_MAX_CREATURES,
		"Round progress raises the simultaneous count limit until it reaches the central hard cap.")
	_expect(initial > middle and middle > final_interval and final_interval > 0.0,
		"Real round progress gradually increases frequency while keeping a positive interval.")
	actor.set_round_elapsed_seconds(1000.0)
	_expect(is_equal_approx(actor.summon_interval_seconds(), final_interval), "The final summon rate is bounded beyond the round duration.")
	var highest: int = 0
	for tick in range(1200):
		actor.advance_time(0.025, rules)
		highest = maxi(highest, actor.creatures.size())
		_expect(actor.creatures.size() <= Balance.SUMMONER_MAX_CREATURES, "Warning and active creatures together stay below the configured hard cap.")
	_expect(highest >= 3, "The late-round rate can sustain several independent creatures at once.")
