extends RefCounted
## Independent raster/lifecycle checks for the first survival boss.
## Uses deterministic observations and explicit attack fixtures, not planner copies.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Worm = preload("res://scripts/enemies/machine_worm_boss.gd")
const Balance = preload("res://scripts/enemies/boss_balance.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for case_name in [
		"test_only_tenth_round_creates_the_machine_worm",
		"test_intro_announces_the_complete_safe_body_without_collisions",
		"test_fight_activation_rechecks_a_non_head_spawn_corner",
		"test_crowded_board_waits_without_forcing_any_spawn",
		"test_all_seven_segments_have_nine_real_collision_cells",
		"test_every_body_corner_can_hit_a_trailing_player_segment",
		"test_connected_body_follows_the_actual_head_history",
		"test_announced_movement_is_cardinal_and_never_leaves_the_board",
		"test_announced_incoming_body_can_catch_a_newly_arrived_player_segment",
		"test_phase_boundaries_follow_twenty_and_forty_elapsed_seconds",
		"test_first_phase_is_slower_than_each_player_difficulty",
		"test_final_phase_moves_faster_than_the_initial_phase",
		"test_equal_seeds_reproduce_and_invalid_time_is_ignored",
		"test_snapshots_cannot_change_nested_body_or_attacks",
		"test_warning_is_nonlethal_then_the_complete_attack_activates",
		"test_active_laser_hits_any_player_segment",
		"test_laser_expires_and_releases_all_food_reservations",
		"test_block_warning_activation_and_expiry_are_atomic",
		"test_occupied_warning_cell_cancels_the_whole_attack",
		"test_attack_activation_preserves_an_already_queued_escape",
		"test_attack_rejects_the_only_distant_exit_of_a_long_snake_corridor",
		"test_preexisting_active_contact_wins_over_a_later_expiry",
		"test_natural_lasers_warn_complete_grid_lines_from_a_body_part",
		"test_phase_three_naturally_creates_bounded_temporary_blocks",
		"test_a_large_slice_cannot_skip_a_new_warning",
		"test_full_board_safety_search_does_not_mutate_a_long_snake",
		"test_restart_finish_and_clear_release_every_owned_hazard",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Machine worm / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 2710)
	rules.start_round()
	rules.food = Vector2i(21, 17)
	return rules


func _actor(rules, seed_value: int = 2710, active: bool = true):
	var actor = Worm.new(seed_value)
	actor.set_player_step_seconds(0.12)
	actor.start(rules)
	if active:
		actor.begin_fight(rules)
	return actor


func _unique(cells: Array) -> bool:
	var seen: Dictionary = {}
	for spot in cells:
		seen[spot] = true
	return seen.size() == cells.size()


func _connected(cells: Array) -> bool:
	if cells.is_empty():
		return false
	var pending: Array = [cells[0]]
	var cursor: int = 0
	while cursor < pending.size():
		var source: Vector2i = pending[cursor]
		for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var adjacent: Vector2i = source + direction
			if cells.has(adjacent) and not pending.has(adjacent):
				pending.append(adjacent)
		cursor += 1
	return pending.size() == cells.size()


func _nine(anchor: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(3):
		for x in range(3):
			result.append(anchor + Vector2i(x, y))
	return result


func _group(cells: Array[Vector2i], kind: String = "boss_laser", phase: String = "warning", remaining: float = 0.2) -> Dictionary:
	return {"id": 9001, "kind": kind, "cells": cells.duplicate(), "phase": phase,
		"remaining": remaining, "duration": 0.4, "warning_duration": 0.2,
		"origin": Vector2i(3, 3), "axis": Vector2i.RIGHT}


func _hits(actor, cells: Array) -> bool:
	var typed: Array[Vector2i] = []
	typed.assign(cells)
	return actor.hits_snake(typed)


func test_only_tenth_round_creates_the_machine_worm() -> void:
	var rules = _rules()
	var director = Director.new(2710)
	director.start_round(10, rules)
	_expect(director.actors.size() == 1 and director.snapshot().enemy_id == "machine_worm",
		"Round ten replaces its normal actor with exactly one machine worm.")
	director.start_round(20, rules)
	_expect(director.snapshot().enemy_id == "chaos_hydra" and director.snapshot().phase == "intro",
		"The distinct requested final boss cannot accidentally reuse the machine worm.")
	for number in [0, 21]:
		director.start_round(number, rules)
		_expect(director.actors.is_empty() and director.snapshot().enemy_id.is_empty(),
			"Invalid rounds remain empty.")
	for number in [1, 9, 11, 19]:
		director.start_round(number, rules)
		_expect(director.actors.size() == 1 and director.snapshot().enemy_id != "machine_worm",
			"Existing normal round assignments remain separate from the boss.")


func test_intro_announces_the_complete_safe_body_without_collisions() -> void:
	for seed_value in range(12):
		var rules = _rules()
		var actor = _actor(rules, seed_value, false)
		var state: Dictionary = actor.snapshot()
		_expect(state.phase == "intro" and not bool(state.body_lethal), "The prepared intro body must be nonlethal.")
		_expect(state.segments.size() == 7 and not state.body_cells.is_empty(), "The intro must show the complete seven-part creature.")
		for spot: Vector2i in state.body_cells:
			_expect(rules.board.contains(spot) and not rules.snake.cells.has(spot) and spot != rules.food,
				"All actual spawn corners fit and avoid every player segment and apple.")
			_expect(state.warning_cells.has(spot) and not _hits(actor, [spot]), "The complete arriving body is announced and harmless.")


func test_fight_activation_rechecks_a_non_head_spawn_corner() -> void:
	var rules = _rules()
	var actor = _actor(rules, 91, false)
	var occupied: Vector2i = actor.snapshot().body_cells.back()
	rules.snake.cells.append(occupied)
	actor.begin_fight(rules)
	_expect(not _hits(actor, [occupied]), "A player segment that enters the intro footprint cannot become an instantaneous spawn death.")
	_expect(not actor.danger_cells().has(occupied), "Revalidation covers the tail's outer corner too.")


func test_crowded_board_waits_without_forcing_any_spawn() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	var actor = _actor(rules)
	for tick in range(5):
		var event: Dictionary = actor.advance_time(1.0, rules)
		_expect(not event.lethal and actor.danger_cells().is_empty() and actor.reserved_cells().is_empty(),
			"When no legal seven-part spawn exists the boss waits without forced collisions.")


func test_all_seven_segments_have_nine_real_collision_cells() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var state: Dictionary = actor.snapshot()
	var union: Array[Vector2i] = []
	_expect(state.segments.size() == 7 and bool(state.body_lethal), "The fight begins with a lethal head, five body sections and tail.")
	for section: Dictionary in state.segments:
		for spot: Vector2i in _nine(section.cell):
			_expect(state.body_cells.has(spot), "Every 3x3 section contributes all nine raster cells.")
			if not union.has(spot):
				union.append(spot)
	_expect(_unique(state.body_cells) and union.size() == state.body_cells.size(), "The collision shape is the true unique section union, not its bounding box.")
	_expect(_connected(state.body_cells), "Every segment belongs to one continuous creature.")


func test_every_body_corner_can_hit_a_trailing_player_segment() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for spot: Vector2i in actor.snapshot().body_cells:
		_expect(_hits(actor, [Vector2i(23, 19), spot, Vector2i(22, 19)]),
			"Any boss cell kills on a middle player segment, even without head contact.")


func test_connected_body_follows_the_actual_head_history() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var observed_steps: int = 0
	for tick in range(100):
		var previous: Array = actor.head_path.duplicate()
		actor.advance_time(0.075, rules)
		if actor.head_path.is_empty():
			continue
		if actor.head_path[0] != previous[0]:
			observed_steps += 1
			for index in range(1, actor.head_path.size()):
				_expect(actor.head_path[index] == previous[index - 1], "Following sections retain the head's actual past raster route.")
		var state: Dictionary = actor.snapshot()
		for index in range(state.segments.size()):
			_expect(state.segments[index].cell == actor.head_path[index * 3], "Each body anchor follows three actual head steps behind the previous one.")
		_expect(_connected(state.body_cells), "Turns cannot detach the tail from the creature.")
	_expect(observed_steps >= 10, "The observation must include real movement, not a permanently parked fixture.")


func test_announced_movement_is_cardinal_and_never_leaves_the_board() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for tick in range(180):
		var before: Dictionary = actor.snapshot()
		actor.advance_time(0.05, rules)
		var after: Dictionary = actor.snapshot()
		var difference: Vector2i = after.cell - before.cell
		_expect(absi(difference.x) + absi(difference.y) <= 1, "A single simulation slice never teleports or moves diagonally.")
		if after.cell != before.cell:
			_expect(after.cell == before.next_cell, "Actual head arrival uses its previously announced target.")
		for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells"]:
			_expect(_unique(after[key]), "Snapshot cells are unique in " + key)
			for spot: Vector2i in after[key]:
				_expect(rules.board.contains(spot), "No current or planned body/effect cell leaves the existing grid.")


func test_phase_boundaries_follow_twenty_and_forty_elapsed_seconds() -> void:
	var actor = _actor(_rules())
	for boundary in [[0.0, 1], [19.999, 1], [20.0, 2], [39.999, 2], [40.0, 3], [59.999, 3]]:
		actor.set_round_elapsed_seconds(boundary[0])
		_expect(actor.snapshot().boss_phase == boundary[1], "The exact 40/20-second remaining boundaries choose the correct phase.")


func test_announced_incoming_body_can_catch_a_newly_arrived_player_segment() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var state: Dictionary = actor.snapshot()
	var incoming: Array[Vector2i] = []
	for spot: Vector2i in state.next_body_cells:
		if not state.body_cells.has(spot):
			incoming.append(spot)
	_expect(not incoming.is_empty(), "The fixture includes a genuine announced movement edge.")
	if incoming.is_empty():
		return
	var spot: Vector2i = incoming.back()
	_expect(state.warning_cells.has(spot) and not actor.danger_cells().has(spot), "The incoming cell is warned before the body arrives.")
	rules.snake.cells[1] = spot
	var event: Dictionary = actor.advance_time(actor._move_left, rules)
	_expect(event.lethal and actor.danger_cells().has(spot), "A player segment entering the already warned path is caught by the committed moving body.")


func test_first_phase_is_slower_than_each_player_difficulty() -> void:
	for player_step in [0.18, 0.12, 0.075]:
		var rules = _rules()
		var actor = _actor(rules)
		actor.set_player_step_seconds(player_step)
		_expect(float(actor.snapshot().move_seconds) > player_step, "The hunter starts slower than the player in every difficulty.")


func test_final_phase_moves_faster_than_the_initial_phase() -> void:
	var actor = _actor(_rules())
	var initial: float = actor.snapshot().move_seconds
	actor.set_round_elapsed_seconds(40.0)
	_expect(float(actor.snapshot().move_seconds) < initial, "Overload increases real movement speed.")


func test_equal_seeds_reproduce_and_invalid_time_is_ignored() -> void:
	var rules = _rules()
	var first = _actor(rules, 19)
	var second = _actor(rules, 19)
	for tick in range(70):
		_expect(first.snapshot() == second.snapshot(), "Equal seeds and observations reproduce path and attack state.")
		first.advance_time(0.05, rules)
		second.advance_time(0.05, rules)
	var before: Dictionary = first.snapshot()
	for delta in [0.0, -1.0, NAN, INF, -INF]:
		first.advance_time(delta, rules)
		_expect(first.snapshot() == before, "Invalid or nonpositive deltas do not alter any clock or pose.")


func test_snapshots_cannot_change_nested_body_or_attacks() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.attacks.append(_group([Vector2i(8, 5), Vector2i(9, 5)]))
	var original: Dictionary = actor.snapshot()
	var copy: Dictionary = actor.snapshot()
	copy.segments[0].cell = Vector2i(-1, -1)
	for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells", "effect_cells", "segments", "lasers", "blocks"]:
		copy[key].clear()
	_expect(actor.snapshot() == original, "No nested array or section dictionary returned to rendering can mutate the actor.")


func test_warning_is_nonlethal_then_the_complete_attack_activates() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var cells: Array[Vector2i] = [Vector2i(8, 5), Vector2i(9, 5), Vector2i(10, 5)]
	actor.attacks.append(_group(cells))
	for spot in cells:
		_expect(actor.warning_cells().has(spot) and not _hits(actor, [spot]), "Every warned laser cell is visible but harmless.")
	actor.advance_time(0.2, rules)
	for spot in cells:
		_expect(actor.danger_cells().has(spot) and _hits(actor, [spot]), "At activation all of the promised group becomes lethal together.")
	_expect(actor.attacks.size() == 1 and is_equal_approx(float(actor.attacks[0].remaining), 0.4), "Activation retains the complete active lifetime.")


func test_active_laser_hits_any_player_segment() -> void:
	var actor = _actor(_rules())
	var spot := Vector2i(8, 5)
	actor.attacks.append(_group([spot], "boss_laser", "active"))
	_expect(_hits(actor, [Vector2i(23, 19), spot]), "An active beam also kills on a trailing Snake segment.")


func test_laser_expires_and_releases_all_food_reservations() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var spot := Vector2i(8, 5)
	actor.attacks.append(_group([spot], "boss_laser", "active"))
	actor.advance_time(0.1, rules)
	_expect(actor.danger_cells().has(spot), "The beam stays active before the promised expiry.")
	actor.advance_time(0.1, rules)
	_expect(not actor.danger_cells().has(spot) and not actor.reserved_cells().has(spot), "Expired beams release both danger and food reservation.")


func test_block_warning_activation_and_expiry_are_atomic() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var cells: Array[Vector2i] = [Vector2i(8, 5), Vector2i(8, 6)]
	actor.attacks.append(_group(cells, "boss_block"))
	_expect(not _hits(actor, cells), "Block telegraphs are not yet lethal.")
	actor.advance_time(0.2, rules)
	_expect(_hits(actor, [cells[0]]) and _hits(actor, [cells[1]]), "All blocked cells activate together.")
	actor.advance_time(0.4, rules)
	for spot in cells:
		_expect(not actor.danger_cells().has(spot), "Temporary blocks expire rather than permanently filling the board.")


func test_occupied_warning_cell_cancels_the_whole_attack() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var cells: Array[Vector2i] = [Vector2i(8, 5), Vector2i(9, 5)]
	actor.attacks.append(_group(cells))
	rules.snake.cells.append(cells[1])
	actor.advance_time(0.2, rules)
	_expect(not actor.danger_cells().has(cells[0]) and not actor.danger_cells().has(cells[1]), "Activation rechecks all player segments and cancels a blocked group atomically.")


func test_attack_activation_preserves_an_already_queued_escape() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.RIGHT)
	var forced: Vector2i = rules.snake.head + Vector2i.UP
	actor.attacks.append(_group([forced, forced + Vector2i.RIGHT]))
	var original: Array = rules.snake.cells.duplicate()
	actor.advance_time(0.2, rules)
	_expect(not actor.danger_cells().has(forced), "A new attack cannot close the mandatory first accepted FIFO turn.")
	_expect(rules.queued_turns() == [Vector2i.UP, Vector2i.RIGHT] and rules.snake.cells == original,
		"Fairness simulation never consumes or edits real Snake cells or buffered directions.")


func test_natural_lasers_warn_complete_grid_lines_from_a_body_part() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.set_round_elapsed_seconds(20.0)
	actor._plan_laser(rules)
	_expect(not actor.attacks.is_empty(), "The second phase can produce a real laser attack.")
	for attack: Dictionary in actor.attacks:
		if attack.kind != "boss_laser":
			continue
		_expect(attack.phase == "warning" and float(attack.remaining) >= 0.75, "New beams provide a substantial full warning.")
		_expect(attack.axis in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP], "A laser has one cardinal axis.")
		_expect(actor.snapshot().body_cells.has(attack.origin), "Laser origin belongs to an actual mechanical body component.")
		_expect(_connected(attack.cells) and not attack.cells.is_empty(), "The attack forms one continuous cardinal raster beam.")
		var last: Vector2i = attack.cells.back()
		var first: Vector2i = attack.cells.front()
		_expect(first == attack.origin + attack.axis * 2, "The warned beam starts at the mechanical emitter's outer edge.")
		_expect(last.x == 0 if attack.axis == Vector2i.LEFT else (
			last.x == 23 if attack.axis == Vector2i.RIGHT else (last.y == 0 if attack.axis == Vector2i.UP else last.y == 19)),
			"The complete announced ray reaches its board edge without an unexplained gap.")
		for spot: Vector2i in attack.cells:
			_expect(actor.warning_cells().has(spot) and rules.board.contains(spot), "Every promised beam cell is warned inside the board.")


func test_attack_rejects_the_only_distant_exit_of_a_long_snake_corridor() -> void:
	var rules = _rules()
	var actor = _actor(rules)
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
	_expect(actor._safe_new_hazard([], rules), "The unmodified corridor has a real escape beyond its first eighteen forward moves.")
	_expect(not actor._safe_new_hazard([door], rules), "Closing the distant only exit must fail even when immediate turns look safe.")
	actor.attacks.append(_group([door], "boss_block"))
	actor._tick_attacks(0.2, rules)
	_expect(not actor.danger_cells().has(door), "Activation revalidates the complete promised lifetime and cancels the corridor trap.")
	_expect(rules.snake.cells == before and rules.queued_turns().is_empty(), "Long-horizon planning leaves the real long Snake and FIFO untouched.")


func test_preexisting_active_contact_wins_over_a_later_expiry() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var spot: Vector2i = rules.snake.cells[1]
	actor.attacks.append(_group([spot], "boss_laser", "active", 0.001))
	var event: Dictionary = actor.advance_time(5.0, rules)
	_expect(event.lethal, "A body segment already touching active danger cannot survive by advancing past its expiry.")


func test_phase_three_naturally_creates_bounded_temporary_blocks() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.set_round_elapsed_seconds(40.0)
	actor._plan_blocks(rules)
	var block_count: int = 0
	for attack: Dictionary in actor.attacks:
		if attack.kind == "boss_block":
			block_count += attack.cells.size()
			_expect(attack.phase == "warning" and float(attack.remaining) >= 0.75 and float(attack.duration) > 0.0,
				"Every new overload field has a visible warning and finite positive lifetime.")
	_expect(block_count > 0 and block_count <= Balance.BLOCK_MAX_CELLS, "Overload adds only a small finite number of temporary fields.")
	for iteration in range(30):
		actor._plan_blocks(rules)
	var total: int = 0
	for attack: Dictionary in actor.attacks:
		if attack.kind == "boss_block":
			total += attack.cells.size()
	_expect(total <= Balance.BLOCK_MAX_CELLS, "Repeated attack planning cannot bypass the simultaneous field cap.")


func test_a_large_slice_cannot_skip_a_new_warning() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.set_round_elapsed_seconds(40.0)
	actor.advance_time(100.0, rules)
	for attack: Dictionary in actor.attacks:
		_expect(attack.phase == "warning", "A newly created hazard never burns through its complete warning in the same stalled frame.")


func test_full_board_safety_search_does_not_mutate_a_long_snake() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	rules.snake.cells.clear()
	for y in range(20):
		for x in range(24):
			rules.snake.cells.append(Vector2i(x, y))
	var original: Array = rules.snake.cells.duplicate()
	var queue: Array = rules.queued_turns()
	_expect(not actor._safe_new_hazard([Vector2i(8, 5)], rules), "An occupied full-board proposal is rejected conservatively.")
	_expect(rules.snake.cells == original and rules.queued_turns() == queue, "Even a very long Snake is left intact by bounded safety checks.")


func test_restart_finish_and_clear_release_every_owned_hazard() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor.attacks.append(_group([Vector2i(8, 5)], "boss_block", "active"))
	actor.finish()
	_expect(actor.snapshot().phase == "finished" and actor.attacks.is_empty() and actor.danger_cells().is_empty(), "Completion stops every attack while allowing a harmless closing pose.")
	actor.start(rules)
	_expect(actor.snapshot().phase == "intro" and actor.attacks.is_empty(), "Restart returns to a fresh nonlethal intro.")
	actor.clear()
	_expect(actor.snapshot().body_cells.is_empty() and actor.reserved_cells().is_empty() and actor.danger_cells().is_empty(), "Full cleanup releases body, warning and food reservations.")
