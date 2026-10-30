extends RefCounted
## Gravity-only relocation regression: compare optimized placement to the old
## complete-footprint predicate, including candidate order and seeded RNG state.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Gravity = preload("res://scripts/enemies/gravity_core_enemy.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const NO_CELL := Vector2i(-1, -1)

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	for method in ["test_open_board_candidates_keep_legacy_order",
		"test_candidates_keep_all_four_heading_contracts",
		"test_food_and_each_reserved_corner_remain_blocked",
		"test_head_distance_and_forward_corridor_remain_blocked",
		"test_snake_cells_and_current_body_remain_blocked",
		"test_edge_and_corner_placements_match_legacy_filter",
		"test_different_board_dimensions_match_legacy_filter",
		"test_crowded_boards_match_legacy_filter",
		"test_seeded_destinations_and_random_state_are_unchanged",
		"test_queued_escape_does_not_change_or_consume_inputs",
		"test_unavailable_destination_preserves_rng_and_waits",
		"test_full_field_warning_and_lifetime_are_unchanged",
		"test_field_clipping_keeps_every_valid_nonbody_cell",
		"test_gravity_is_head_only_nonlethal_and_finite",
		"test_relocation_keeps_nine_cell_warning_and_rechecks",
		"test_repeated_cycles_keep_bounds_and_detached_snapshots"]:
		_case = method
		var before := _failures.size()
		call(method)
		if _failures.size() == before:
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value:
		_failures.append("Gravity performance / %s: %s" % [_case, detail])


func _rules(columns: int = 24, rows: int = 20):
	var rules = Rules.new(columns, rows, 1729)
	rules.start_round()
	rules.food = Vector2i(columns - 2, rows - 2)
	return rules


func _actor(rules, seed_value: int = 1729):
	var actor = Gravity.new(seed_value)
	actor.cell = Vector2i(3, 3)
	actor.next_cell = actor.cell
	actor._activate(rules)
	return actor


func _legacy_candidates(actor, rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(rules.board.rows):
		for x in range(rules.board.columns):
			var target := Vector2i(x, y)
			if target != actor.cell and actor._spawn_area_is_available(target, rules) and not actor._overlaps_current_body(target):
				result.append(target)
	return result


func _legacy_destination(actor, rules) -> Vector2i:
	var candidates: Array[Vector2i] = _legacy_candidates(actor, rules)
	for attempt in range(Balance.ENDGAME_PLACEMENT_ATTEMPTS):
		if candidates.is_empty():
			break
		var index: int = actor._random.randi_range(0, candidates.size() - 1)
		var target: Vector2i = candidates[index]
		candidates.remove_at(index)
		if actor._safe_new_hazard(actor.body_cells_at(target), rules, false):
			return target
	return NO_CELL


func _compare(actor, rules, detail: String) -> void:
	_expect(actor._relocation_candidates(rules) == _legacy_candidates(actor, rules), detail)


func test_open_board_candidates_keep_legacy_order() -> void:
	var rules = _rules()
	_compare(_actor(rules), rules, "Every candidate and its y/x order must equal the original complete-footprint filter.")


func test_candidates_keep_all_four_heading_contracts() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		actor.heading = direction
		rules.snake.direction = direction
		_compare(actor, rules, "All headings keep the same square core and placement restrictions.")
		_expect(actor.body_cells_at(actor.cell).size() == 9, "The core must always occupy exactly nine cells.")


func test_food_and_each_reserved_corner_remain_blocked() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for spot in [Vector2i(0, 0), Vector2i(23, 0), Vector2i(0, 19), Vector2i(23, 19), Vector2i(9, 6)]:
		rules.food = spot
		actor.external_reserved.assign([spot + Vector2i(2, 2), Vector2i(-1, -1), Vector2i(30, 30)])
		_compare(actor, rules, "Food/reservations block every overlapping anchor, including non-anchor body corners.")


func test_head_distance_and_forward_corridor_remain_blocked() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for head in [Vector2i(0, 0), Vector2i(12, 10), Vector2i(23, 19)]:
		for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			rules.snake.cells.assign([head, head - direction, head - direction * 2])
			rules.snake.direction = direction
			_compare(actor, rules, "The original Manhattan safety radius and projected forward cells remain protected.")


func test_snake_cells_and_current_body_remain_blocked() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for spot in [Vector2i(0, 19), Vector2i(8, 5), Vector2i(20, 9)]:
		rules.snake.cells.append(spot)
	_compare(actor, rules, "Every snake segment and every current core cell prevents a future overlapping core.")
	for target in actor._relocation_candidates(rules):
		for spot in actor.body_cells_at(target):
			_expect(not rules.snake.cells.has(spot) and not actor.body_cells_at(actor.cell).has(spot), "No accepted footprint overlaps the snake or old body.")


func test_edge_and_corner_placements_match_legacy_filter() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for anchor in [Vector2i(0, 0), Vector2i(21, 0), Vector2i(0, 17), Vector2i(21, 17), Vector2i(0, 8), Vector2i(21, 8)]:
		actor.cell = anchor
		_compare(actor, rules, "Corner/edge origins must not alter valid destination ordering or clipping.")


func test_different_board_dimensions_match_legacy_filter() -> void:
	for size in [Vector2i(24, 20), Vector2i(10, 8), Vector2i(4, 4), Vector2i(4, 6)]:
		var rules = _rules(size.x, size.y)
		_compare(_actor(rules), rules, "Small and rectangular boards retain the full-footprint containment contract.")


func test_crowded_boards_match_legacy_filter() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for y in range(12):
		for x in range(24):
			var spot := Vector2i(x, y)
			if not rules.snake.cells.has(spot):
				rules.snake.cells.append(spot)
	_compare(actor, rules, "A long snake must produce exactly the same free destinations without scanning its array per footprint cell.")


func test_seeded_destinations_and_random_state_are_unchanged() -> void:
	var rules = _rules()
	for seed_value in range(24):
		var optimized = _actor(rules, seed_value)
		var legacy = _actor(rules, seed_value)
		var chosen: Vector2i = optimized._choose_destination(rules)
		_expect(chosen == _legacy_destination(legacy, rules), "The same seed must select exactly the original destination.")
		_expect(optimized._random.state == legacy._random.state, "Candidate filtering cannot consume or change RNG draws.")


func test_queued_escape_does_not_change_or_consume_inputs() -> void:
	var rules = _rules()
	rules.request_turn(Vector2i.UP)
	rules.request_turn(Vector2i.LEFT)
	var queue: Array[Vector2i] = rules.queued_turns()
	var body: Array[Vector2i] = rules.snake.cells.duplicate()
	for seed_value in range(6):
		var optimized = _actor(rules, seed_value)
		var legacy = _actor(rules, seed_value)
		optimized.external_danger.assign([Vector2i(13, 8), Vector2i(14, 8)])
		legacy.external_danger = optimized.external_danger.duplicate()
		_expect(optimized._choose_destination(rules) == _legacy_destination(legacy, rules), "The actual bounded moving-tail escape check must still approve the same destination.")
	_expect(rules.queued_turns() == queue and rules.snake.cells == body, "Placement cannot consume queued turns or mutate real snake segments.")


func test_unavailable_destination_preserves_rng_and_waits() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for y in range(20):
		for x in range(24):
			actor.external_reserved.append(Vector2i(x, y))
	var random_state: int = actor._random.state
	actor._relocate_left = 0.001
	actor.advance_time(0.001, rules)
	_expect(actor.teleport_target == NO_CELL and actor.phase == "active", "A full board waits without silently relocating or forcing a new hazard.")
	_expect(actor._random.state == random_state and is_equal_approx(actor._relocate_left, Balance.ADVANCED_ATTACK_RETRY_SECONDS), "An empty candidate list consumes no random draws and keeps the original retry interval.")


func test_full_field_warning_and_lifetime_are_unchanged() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor._relocate_left = 100.0
	actor.advance_time(Balance.GRAVITY_FIELD_INTERVAL_SECONDS, rules)
	_expect(actor.effects.size() == 40, "All forty surrounding field cells remain present.")
	for effect in actor.effects:
		_expect(effect.phase == "warning" and is_equal_approx(effect.remaining, Balance.GRAVITY_WARNING_SECONDS), "New warnings preserve their complete configured lifetime.")
	actor.advance_time(Balance.GRAVITY_WARNING_SECONDS, rules)
	for effect in actor.effects:
		_expect(effect.phase == "active" and is_equal_approx(effect.remaining, Balance.GRAVITY_FIELD_SECONDS), "Activation cannot consume any of the promised active lifetime.")
	actor.advance_time(Balance.GRAVITY_FIELD_SECONDS, rules)
	_expect(actor.effects.is_empty(), "The complete field expires at the original configured boundary.")


func test_field_clipping_keeps_every_valid_nonbody_cell() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	for anchor in [Vector2i(0, 0), Vector2i(21, 0), Vector2i(0, 17), Vector2i(21, 17)]:
		actor.cell = anchor
		actor.effects.clear()
		actor._warn_field(rules)
		_expect(actor.effects.size() == 16, "A corner keeps the clipped five-by-five area minus its nine body cells.")
		for effect in actor.effects:
			_expect(rules.board.contains(effect.cell) and not actor.body_cells_at(anchor).has(effect.cell), "Every clipped cell remains on the board and outside the unchanged core.")


func test_gravity_is_head_only_nonlethal_and_finite() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	actor._warn_field(rules)
	var spot: Vector2i = actor.effects[0].cell
	_expect(not actor.status_at(spot).gravity, "A warning cannot speed the snake up early.")
	actor._tick_effects(Balance.GRAVITY_WARNING_SECONDS)
	_expect(actor.status_at(spot).gravity and not actor.status_at(Vector2i(23, 19)).gravity, "Only actual head contact reports gravity, without stacking.")
	var probe: Array[Vector2i] = [spot]
	_expect(not actor.hits_snake(probe), "The gravity field is still nonlethal.")
	probe.assign([actor.cell + Vector2i(2, 2)])
	_expect(actor.hits_snake(probe), "Every core body corner remains lethal.")
	actor._tick_effects(Balance.GRAVITY_FIELD_SECONDS)
	_expect(not actor.status_at(spot).gravity, "Leaving or expiring the field releases the status.")


func test_relocation_keeps_nine_cell_warning_and_rechecks() -> void:
	for obstacle in ["none", "snake", "food", "reservation"]:
		var rules = _rules()
		var actor = _actor(rules)
		actor._relocate_left = 0.001
		actor.advance_time(0.001, rules)
		var start: Vector2i = actor.cell
		var target: Vector2i = actor.teleport_target
		_expect(target != NO_CELL and actor.phase == "teleport_warning" and is_equal_approx(actor.phase_left, Balance.GRAVITY_RELOCATE_WARNING_SECONDS), "Relocation must keep its original visible warning and duration.")
		var corner: Vector2i = target + Vector2i(2, 2)
		for spot in actor.body_cells_at(target):
			_expect(actor.warning_cells().has(spot), "Every one of the nine destination cells must be announced.")
		if obstacle == "snake": rules.snake.cells.append(corner)
		elif obstacle == "food": rules.food = corner
		elif obstacle == "reservation": actor.external_reserved.append(corner)
		actor.advance_time(Balance.GRAVITY_RELOCATE_WARNING_SECONDS, rules)
		_expect(actor.cell == (target if obstacle == "none" else start), "The original final safety check still rejects a newly blocked non-anchor corner.")
		_expect(actor.effects.is_empty(), "Relocation cannot carry old gravity fields to its destination.")


func test_repeated_cycles_keep_bounds_and_detached_snapshots() -> void:
	var rules = _rules()
	var actor = _actor(rules)
	var saw_active := false
	var relocations := 0
	for tick in range(960):
		var old: Vector2i = actor.cell
		actor.advance_time(0.025, rules)
		if actor.cell != old:
			relocations += 1
		_expect(actor.effects.size() <= 40, "Repeated explosions retain the field-count bound.")
		for effect in actor.effects:
			_expect(rules.board.contains(effect.cell), "Repeated effects cannot leave the board.")
			if effect.phase == "active": saw_active = true
		if not actor.effects.is_empty():
			var detached: Dictionary = actor.snapshot()
			detached.effect_cells[0].remaining = -20.0
			_expect(actor.effects[0].remaining >= 0.0, "Snapshots remain detached from live effect dictionaries.")
	_expect(saw_active and relocations >= 2, "Several unchanged field and relocation cycles must complete.")
