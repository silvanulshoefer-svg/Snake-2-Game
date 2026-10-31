extends RefCounted
const Burrow = preload("res://scripts/roguelike/burrow_state.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String

func run() -> Dictionary:
	for method in ["test_no_ownership_cannot_activate", "test_all_distance_levels_are_exact",
		"test_head_first_and_following_depth_history", "test_entry_and_exit_holes_wait_for_tail",
		"test_five_seconds_expire_without_extra_step", "test_all_levels_exhaust_and_refill_only_at_round_reset",
		"test_reconfiguration_and_rejected_activation_preserve_charges", "test_repeated_tunnel_retains_tail_depth_and_holes",
		"test_invalid_time_cannot_spend_duration", "test_snapshot_is_detached",
		"test_growth_retains_depth_of_the_old_tail", "test_portal_positions_do_not_reset_depth",
		"test_full_self_collision_ignores_shield_underneath", "test_underground_does_not_collect_gold",
		"test_surface_contact_filter_preserves_full_body", "test_surface_rules_are_unchanged"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}

func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append(_case + ": " + detail)

func _cells() -> Array[Vector2i]:
	return [Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(1, 4), Vector2i(0, 4)]

func _move(cells: Array[Vector2i], direction: Vector2i = Vector2i.RIGHT) -> Array[Vector2i]:
	var moved: Array[Vector2i] = cells.duplicate()
	moved.push_front(cells[0] + direction)
	moved.pop_back()
	return moved

func test_no_ownership_cannot_activate() -> void:
	var state = Burrow.new()
	state.reset(0, 5)
	_expect(not state.activate(_cells()) and not state.active and not state.available, "unowned has no effect")

func test_all_distance_levels_are_exact() -> void:
	for level in [1, 2, 3]:
		var state = Burrow.new()
		var cells: Array[Vector2i] = _cells()
		state.reset(level, cells.size())
		var distance: int = [3, 5, 8][level - 1]
		_expect(state.activate(cells) and state.remaining_cells == distance, "correct initial distance")
		for step in range(distance):
			var moved: Array[Vector2i] = _move(cells)
			var emerged: bool = state.after_move(cells, moved)
			cells = moved
			_expect(emerged == (step == distance - 1), "only last accepted step emerges")
			_expect(state.active == (step < distance - 1), "no off-by-one underground step")

func test_head_first_and_following_depth_history() -> void:
	var state = Burrow.new()
	var cells: Array[Vector2i] = _cells()
	state.reset(1, cells.size())
	state.activate(cells)
	_expect(state.depths == [true, false, false, false, false], "activation changes only head")
	var next: Array[Vector2i] = _move(cells)
	state.after_move(cells, next)
	_expect(state.depths == [true, true, false, false, false], "neck follows entry position")
	cells = next
	next = _move(cells)
	state.after_move(cells, next)
	_expect(state.depths == [true, true, true, false, false], "second move retains the three-cell tunnel")
	cells = next
	next = _move(cells)
	state.after_move(cells, next)
	_expect(state.depths == [false, true, true, true, false], "exit changes head first")
	_expect(state.previous_depths == [true, true, true, false, false], "old depth retained for interpolation")
	for step in range(5):
		cells = next
		next = _move(cells)
		state.after_move(cells, next)
	_expect(not state.depths.has(true), "all segments eventually return via their actual path")

func test_entry_and_exit_holes_wait_for_tail() -> void:
	var state = Burrow.new()
	var cells: Array[Vector2i] = _cells()
	state.reset(1, cells.size())
	state.activate(cells)
	for step in range(4):
		var next: Array[Vector2i] = _move(cells)
		state.after_move(cells, next)
		cells = next
	_expect(state.holes.size() == 2 and not state.holes[0].open and state.holes[1].open, "entry closes only after tail enters; exit still open")
	for step in range(3):
		var next: Array[Vector2i] = _move(cells)
		state.after_move(cells, next)
		cells = next
	_expect(not state.holes[1].open, "exit closes after last segment surfaces")
	state.advance_time(0.41, cells)
	_expect(state.holes.is_empty(), "closed holes expire, bounded cosmetic state")

func test_five_seconds_expire_without_extra_step() -> void:
	var state = Burrow.new()
	state.reset(4, 5)
	state.activate(_cells())
	_expect(state.next_boundary() == 5.0 and not state.advance_time(4.999, _cells()), "until exact deadline")
	_expect(state.advance_time(0.001, _cells()) and not state.active and not state.depths[0], "head emerges at five seconds without waiting for movement")
	_expect(not state.advance_time(1.0, _cells()), "deadline emits once")

func test_all_levels_exhaust_and_refill_only_at_round_reset() -> void:
	for level in range(1, 5):
		var state = Burrow.new()
		var cells: Array[Vector2i] = _cells()
		var uses: int = 2 if level < 3 else 3
		state.reset(level, cells.size())
		_expect(state.remaining_uses == uses and state.max_uses == uses and state.available, "level %d begins with the full round allocation" % level)
		for use in range(uses):
			_expect(state.activate(cells), "each allocated use activates")
			_expect(state.remaining_uses == uses - use - 1 and not state.available, "accepted activation spends exactly one and disables overlapping activation")
			if level == 4:
				_expect(state.remaining_seconds == 5.0, "each timed use receives a fresh five active seconds")
				state.advance_time(5.0, cells)
			else:
				for step in range([3, 5, 8][level - 1]):
					var moved: Array[Vector2i] = _move(cells)
					state.after_move(cells, moved)
					cells = moved
			_expect(not state.active and state.available == (use + 1 < uses), "availability returns only while unused round charges remain")
		_expect(not state.activate(cells) and state.remaining_uses == 0, "exhausted round cannot create a free tunnel")
		state.configure(level, cells.size())
		_expect(state.remaining_uses == 0 and not state.available, "ordinary configuration cannot refill exhausted uses")
		state.reset(level, cells.size())
		_expect(state.remaining_uses == uses and state.available and state.holes.is_empty() and not state.depths.has(true), "new round restores every charge and clears earlier tunnel history")
		state.reset()
		_expect(state.level == 0 and state.remaining_uses == 0 and state.max_uses == 0 and state.depths.is_empty() and state.holes.is_empty(), "new run clears all owned and active state")

func test_reconfiguration_and_rejected_activation_preserve_charges() -> void:
	var state = Burrow.new()
	state.reset(4, 5)
	var empty: Array[Vector2i] = []
	_expect(not state.activate(empty) and state.remaining_uses == 3, "empty-body rejection spends no charge")
	_expect(state.activate(_cells()) and state.remaining_uses == 2, "accepted activation spends one charge")
	_expect(not state.activate(_cells()) and state.remaining_uses == 2 and state.remaining_seconds == 5.0, "active repeat cannot spend or extend duration")
	state.configure(4, 5)
	_expect(not state.available and state.remaining_uses == 2 and state.active, "reconfiguration preserves an active use and unused charges")
	state.advance_time(5.0, _cells())
	state.configure(4, 5)
	_expect(state.available and state.remaining_uses == 2, "reconfiguration after emergence preserves remaining uses")
	var hud: Dictionary = state.hud_snapshot()
	_expect(hud.burrow_remaining_uses == 2 and hud.burrow_max_uses == 3, "HUD snapshot exposes remaining and total round uses")

func test_repeated_tunnel_retains_tail_depth_and_holes() -> void:
	var state = Burrow.new()
	var cells: Array[Vector2i] = _cells()
	state.reset(1, cells.size())
	state.activate(cells)
	for step in range(3):
		var moved: Array[Vector2i] = _move(cells)
		state.after_move(cells, moved)
		cells = moved
	_expect(state.depths == [false, true, true, true, false] and state.holes.size() == 2, "first tunnel has emerged head and a still-transitioning tail")
	var old_entry: Vector2i = state.holes[0].cell
	var old_exit: Vector2i = state.holes[1].cell
	_expect(state.activate(cells) and state.depths == [true, true, true, true, false], "next use changes only head without erasing old underground body")
	_expect(state.previous_depths == [false, true, true, true, false], "new activation retains old depth interpolation anchors")
	_expect(state.holes.size() == 3 and state.holes[0].cell == old_entry and state.holes[1].cell == old_exit, "previous holes remain while their tail transition is unfinished")
	for step in range(3):
		var moved: Array[Vector2i] = _move(cells)
		state.after_move(cells, moved)
		cells = moved
	_expect(not state.active and not state.available and state.depths == [false, true, true, true, true], "immediate re-entry joins the old and new underground body without granting a third use")
	for step in range(cells.size()):
		var moved: Array[Vector2i] = _move(cells)
		state.after_move(cells, moved)
		cells = moved
	state.advance_time(0.41, cells)
	_expect(not state.depths.has(true) and state.holes.is_empty(), "all earlier holes close only after their segments pass and then expire")

func test_invalid_time_cannot_spend_duration() -> void:
	var state = Burrow.new()
	state.reset(4, 5)
	state.activate(_cells())
	for delta in [0.0, -1.0, INF, NAN]:
		_expect(not state.advance_time(delta, _cells()) and state.remaining_seconds == 5.0, "invalid time ignored")

func test_snapshot_is_detached() -> void:
	var state = Burrow.new()
	state.reset(1, 5)
	state.activate(_cells())
	var snapshot: Dictionary = state.snapshot()
	snapshot.depths[0] = false
	snapshot.holes[0].age = 999.0
	_expect(state.depths[0] and state.holes[0].age == 0.0, "renderer cannot mutate game state")

func test_growth_retains_depth_of_the_old_tail() -> void:
	var state = Burrow.new()
	var cells: Array[Vector2i] = _cells()
	state.reset(3, 5)
	state.activate(cells)
	var grown: Array[Vector2i] = cells.duplicate()
	grown.push_front(cells[0] + Vector2i.RIGHT)
	state.after_move(cells, grown)
	_expect(state.depths.size() == 6 and state.depths == [true, true, false, false, false, false], "owed earlier apple growth keeps correct tail depth")

func test_portal_positions_do_not_reset_depth() -> void:
	var state = Burrow.new()
	var cells: Array[Vector2i] = [Vector2i(23, 8), Vector2i(22, 8), Vector2i(21, 8)]
	state.reset(2, 3)
	state.activate(cells)
	var wrapped: Array[Vector2i] = [Vector2i(0, 8), Vector2i(23, 8), Vector2i(22, 8)]
	state.after_move(cells, wrapped)
	_expect(state.active and state.remaining_cells == 4 and state.depths == [true, true, false], "portal is one grid step and preserves depth sequence")

func test_full_self_collision_ignores_shield_underneath() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.snake.cells.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	rules.snake.direction = Vector2i.RIGHT
	rules.step(true, {"underground": true, "self_protection": true})
	_expect(rules.phase == Rules.Phase.GAME_OVER, "all body depths remain solid to self, shield cannot save")

func test_underground_does_not_collect_gold() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.food = rules.snake.head + rules.snake.direction
	rules.food_golden = true
	var result: Dictionary = rules.step(true, {"underground": true})
	_expect(rules.score == 0 and rules.snake.cells.size() == 3 and not result.has("apple_value") and rules.food_golden, "gold stays on the surface without reward/growth")

func test_surface_contact_filter_preserves_full_body() -> void:
	var rules = Rules.new()
	rules.start_round()
	var full: Array[Vector2i] = rules.snake.cells.duplicate()
	rules.segment_underground.assign([true, false, true])
	_expect(rules.enemy_contact_cells() == [full[1]] and rules.snake.cells == full, "only contact view changes, AI/full body unchanged")

func test_surface_rules_are_unchanged() -> void:
	var rules = Rules.new()
	rules.start_round()
	rules.food = rules.snake.head + rules.snake.direction
	var result: Dictionary = rules.step()
	_expect(result.get("apple_value", 0) == 1 and rules.score == 1 and rules.snake.cells.size() == 4, "ordinary step/food remains default")
