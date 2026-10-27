extends RefCounted
## Full-footprint geometry and two-actor lifecycle regressions. Fixed positions
## are deliberate fixtures; no player files or random live run are changed.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	for case_name: String in [
		"test_requested_body_dimensions_cover_every_cell",
		"test_spawn_safety_checks_non_anchor_body_cells",
		"test_activation_rechecks_non_anchor_body_cells",
		"test_larger_movement_checks_entire_destination",
		"test_chaser_rotates_only_when_announced_move_executes",
		"test_chaser_rejects_rotation_that_would_cross_the_border",
		"test_all_large_actor_bodies_stay_inside_board_during_simulation",
		"test_bomb_square_clips_at_corners_and_edges",
		"test_teleport_marks_and_reserves_all_nine_target_cells",
		"test_teleport_rechecks_each_non_anchor_target_cell",
		"test_second_actor_appears_at_twenty_seconds_once",
		"test_second_spawn_avoids_first_actor_and_entire_snake",
		"test_two_laser_cycles_keep_independent_timers",
		"test_overlapping_poison_clouds_expire_independently",
		"test_clear_discards_both_actors_and_nested_snapshot_state",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		call(case_name)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Enemy rebalance / %s: %s" % [_case_name, message])


func _rules():
	var rules = Rules.new(24, 20, 27)
	rules.start_round()
	return rules


func _director(number: int, rules, seed_value: int = 27):
	var director = Director.new(seed_value)
	director.start_round(number, rules)
	return director


func _body_size(number: int, heading: Vector2i) -> Vector2i:
	if number == 3:
		return Vector2i(2, 4) if heading.y != 0 else Vector2i(4, 2)
	return Vector2i(3, 3) if number == 8 else Vector2i(2, 2)


func _until_teleport(director, rules) -> void:
	for index in range(160):
		if director.enemy.phase == "teleport_warning":
			return
		director.enemy.advance_time(0.05, rules)
	_expect(false, "An open-board teleport must eventually announce a target.")


func test_requested_body_dimensions_cover_every_cell() -> void:
	var rules = _rules()
	for number in [1, 2, 3, 4, 8, 9]:
		var director = _director(number, rules)
		director.enemy.cell = Vector2i(5, 5)
		director.enemy.phase = "countdown" if number == 4 else "active"
		for heading: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			director.enemy.heading = heading
			var data: Dictionary = director.snapshot()
			var size: Vector2i = _body_size(number, heading)
			_expect(data.footprint_size == size and data.body_cells.size() == size.x * size.y, "Each requested dimension must occupy actual unique raster cells.")
			for y in range(-1, size.y + 1):
				for x in range(-1, size.x + 1):
					var spot: Vector2i = data.cell + Vector2i(x, y)
					var inside: bool = x >= 0 and y >= 0 and x < size.x and y < size.y
					_expect(data.body_cells.has(spot) == inside, "Body occupancy must exactly form its requested rectangle.")
					var probe: Array[Vector2i] = [spot]
					_expect(director.hits_snake(probe) == (inside and number != 4), "Each non-anchor body cell must collide, except the harmless bomb countdown.")


func test_spawn_safety_checks_non_anchor_body_cells() -> void:
	for number in [1, 2, 3, 4, 8, 9]:
		var rules = _rules()
		var actor = _director(number, rules).enemy
		var anchor := Vector2i(2, 2)
		var corner: Vector2i = anchor + _body_size(number, Vector2i.RIGHT) - Vector2i.ONE
		_expect(actor._spawn_is_safe(anchor, rules), "The empty fixture must allow its complete body first.")
		rules.snake.cells.append(corner)
		_expect(not actor._spawn_is_safe(anchor, rules), "A non-anchor body segment must prevent the complete spawn.")
		rules.snake.cells.pop_back()
		rules.food = corner
		_expect(not actor._spawn_is_safe(anchor, rules), "Food in a non-anchor occupied cell must prevent spawn.")


func test_activation_rechecks_non_anchor_body_cells() -> void:
	for number in [1, 2, 3, 8, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		var corner: Vector2i = director.snapshot().body_cells.back()
		rules.snake.cells.append(corner)
		director.advance_time(Balance.SPAWN_WARNING_SECONDS, rules)
		_expect(director.snapshot().phase == "waiting" and not director.hits_snake(rules.snake.cells), "A newly occupied non-anchor warning must cancel activation of the whole actor.")


func test_larger_movement_checks_entire_destination() -> void:
	for number in [2, 3, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		director.enemy.cell = Vector2i(5, 5)
		director.enemy.next_cell = Vector2i(6, 5)
		director.enemy.heading = Vector2i.RIGHT
		director.enemy.phase = "active"
		director.enemy.phase_left = 0.01
		var size: Vector2i = _body_size(number, Vector2i.RIGHT)
		rules.snake.cells.append(Vector2i(6 + size.x - 1, 5 + size.y - 1))
		director.advance_time(0.01, rules)
		_expect(director.enemy.cell == Vector2i(5, 5), "A tail in the leading non-anchor corner must block a whole-body move.")


func test_chaser_rotates_only_when_announced_move_executes() -> void:
	var rules = _rules()
	var director = _director(3, rules)
	var actor = director.enemy
	actor.cell = Vector2i(5, 5)
	actor.next_cell = Vector2i(5, 6)
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = 0.2
	var before: Dictionary = director.snapshot()
	_expect(before.footprint_size == Vector2i(4, 2) and before.next_body_cells.size() == 8, "Current body keeps old facing while its rotated target is announced.")
	_expect(before.next_body_cells.has(Vector2i(6, 9)) and not before.next_body_cells.has(Vector2i(8, 6)), "The vertical preview must occupy two by four cells.")
	director.advance_time(0.199, rules)
	_expect(actor.heading == Vector2i.RIGHT and actor.cell == Vector2i(5, 5), "Announcing a turn cannot rotate the live collision early.")
	director.advance_time(0.001, rules)
	_expect(actor.heading == Vector2i.DOWN and actor.cell == Vector2i(5, 6), "The body must rotate exactly when the announced move executes.")
	_expect(director.snapshot().body_cells == before.next_body_cells, "The new live body must equal the complete previous rotated preview.")


func test_chaser_rejects_rotation_that_would_cross_the_border() -> void:
	var rules = _rules()
	var director = _director(3, rules)
	var actor = director.enemy
	actor.cell = Vector2i(20, 18)
	actor.next_cell = Vector2i(20, 19)
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = 0.001
	director.advance_time(0.001, rules)
	_expect(actor.cell == Vector2i(20, 18) and actor.heading == Vector2i.RIGHT, "A safe horizontal body cannot turn into a vertical body extending past the bottom edge.")
	for spot: Vector2i in director.snapshot().body_cells:
		_expect(rules.board.contains(spot), "Rejected border turns must leave every current occupied cell inside.")


func test_all_large_actor_bodies_stay_inside_board_during_simulation() -> void:
	var rules = _rules()
	for number in [1, 2, 3, 4, 8, 9]:
		for seed_value in range(5):
			var director = _director(number, rules, seed_value)
			for tick in range(160):
				var data: Dictionary = director.snapshot()
				for key in ["body_cells", "next_body_cells", "warning_cells", "danger_cells"]:
					for spot: Vector2i in data[key]:
						_expect(rules.board.contains(spot), "Complete live/announced bodies and attacks must stay on the original board.")
				director.enemy.advance_time(0.05, rules)


func test_bomb_square_clips_at_corners_and_edges() -> void:
	var rules = _rules()
	var director = _director(4, rules)
	for anchor: Vector2i in [Vector2i(5, 5), Vector2i.ZERO, Vector2i(22, 18), Vector2i(0, 5)]:
		director.enemy.cell = anchor
		director.enemy.phase = "countdown"
		var warning: Array = director.snapshot().warning_cells
		var expected: Array[Vector2i] = []
		for y in range(-1, 3):
			for x in range(-1, 3):
				var spot: Vector2i = anchor + Vector2i(x, y)
				if rules.board.contains(spot):
					expected.append(spot)
		_expect(warning == expected and not director.hits_snake(expected), "Only bounded cells of the exact square must warn harmlessly.")
		director.enemy.phase = "explosion"
		_expect(director.snapshot().danger_cells == expected, "Clipped active collision must exactly equal the clipped warning.")
		for spot: Vector2i in expected:
			var probe: Array[Vector2i] = [spot]
			_expect(director.hits_snake(probe), "All sixteen interior, twelve edge, or nine corner cells must collide while active.")
		director.enemy.phase = "cooldown"
		_expect(not director.hits_snake(expected), "Expired explosions release every previously dangerous cell.")


func test_teleport_marks_and_reserves_all_nine_target_cells() -> void:
	var rules = _rules()
	var director = _director(8, rules)
	_until_teleport(director, rules)
	var actor = director.enemy
	var target_cells: Array[Vector2i] = actor.body_cells_at(actor.teleport_target)
	_expect(target_cells.size() == 9, "Teleport must use a complete three-by-three destination.")
	for spot: Vector2i in target_cells:
		_expect(director.snapshot().warning_cells.has(spot) and director.reserved_cells().has(spot), "Every target cell must be visible and reserved before arrival.")
		var probe: Array[Vector2i] = [spot]
		_expect(not director.hits_snake(probe), "Destination warnings must remain harmless before arrival.")
	actor.advance_time(actor.phase_left, rules)
	_expect(director.snapshot().body_cells == target_cells, "Actual arrival must occupy exactly its nine announced cells.")


func test_teleport_rechecks_each_non_anchor_target_cell() -> void:
	for obstruction in ["body", "food"]:
		for offset: Vector2i in [Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
			var rules = _rules()
			var director = _director(8, rules)
			_until_teleport(director, rules)
			var actor = director.enemy
			var old: Vector2i = actor.cell
			var corner: Vector2i = actor.teleport_target + offset
			if obstruction == "body":
				rules.snake.cells.append(corner)
			else:
				rules.food = corner
			actor.advance_time(actor.phase_left, rules)
			_expect(actor.cell == old, "A newly occupied non-anchor target must cancel the entire teleport, including food and body.")


func test_second_actor_appears_at_twenty_seconds_once() -> void:
	for number in [7, 11]:
		var rules = _rules()
		var director = _director(number, rules)
		director.synchronize_round_time(19.999, rules)
		_expect(director.actors.size() == 1, "No reinforcement may appear before twenty seconds.")
		director.synchronize_round_time(20.0, rules)
		_expect(director.actors.size() == 2 and director.enemy == director.actors[0], "At twenty seconds there must be precisely two independent actors.")
		_expect(director.snapshot().actors[1].phase == "warning", "The second actor receives an ordinary spawn warning.")
		director.synchronize_round_time(100.0, rules)
		director.synchronize_round_time(10.0, rules)
		_expect(director.actors.size() == 2, "Repeated, later or old clock updates cannot add a third actor.")
	for number in [1, 6, 8, 9, 10, 12]:
		var rules = _rules()
		var director = _director(number, rules)
		director.synchronize_round_time(21.0, rules)
		_expect(director.actors.size() <= 1, "Other rounds must never receive an unrequested reinforcement.")


func test_second_spawn_avoids_first_actor_and_entire_snake() -> void:
	for number in [7, 11]:
		for seed_value in range(20):
			var rules = _rules()
			var director = _director(number, rules, seed_value)
			director.synchronize_round_time(20.0, rules)
			var first = director.actors[0]
			var second = director.actors[1]
			_expect(second.cell != first.cell and second.cell != Vector2i(-1, -1), "An open-board reinforcement must appear apart from the first actor.")
			for spot: Vector2i in second.snapshot().body_cells:
				_expect(not first.reserved_cells().has(spot) and not rules.snake.cells.has(spot) and spot != rules.food, "Complete reinforcement spawn must avoid the other actor, body and apple.")


func test_two_laser_cycles_keep_independent_timers() -> void:
	var rules = _rules()
	var director = _director(7, rules)
	director.synchronize_round_time(20.0, rules)
	var first = director.actors[0]
	var second = director.actors[1]
	first.cell = Vector2i(2, 2)
	first.phase = "attack_warning"
	first.phase_left = 0.1
	first.attack_cells.assign([Vector2i(2, 2), Vector2i(3, 2)])
	second.cell = Vector2i(4, 4)
	second.phase = "cooldown"
	second.phase_left = 0.7
	director.advance_time(0.1, rules, 20.1)
	_expect(first.phase == "attack_active" and second.phase == "cooldown", "The first laser must fire while the second remains in its own cooldown.")
	_expect(is_equal_approx(second.phase_left, 0.6), "Each laser must consume only its own phase timer.")
	var first_only: Array[Vector2i] = [Vector2i(3, 2)]
	_expect(director.hits_snake(first_only), "Aggregated director collision must include the independently firing laser.")


func test_overlapping_poison_clouds_expire_independently() -> void:
	var rules = _rules()
	var director = _director(11, rules)
	director.synchronize_round_time(20.0, rules)
	var shared := Vector2i(3, 3)
	for index in range(2):
		var actor = director.actors[index]
		actor.cell = Vector2i(2 + index * 4, 2)
		actor.phase = "cooldown"
		actor.phase_left = 5.0
		actor.effects.append({"cell": shared, "kind": "poison", "phase": "active", "remaining": 0.1 if index == 0 else 0.3, "duration": 0.3})
	var probe: Array[Vector2i] = [shared]
	_expect(director.snapshot().danger_cells.count(shared) == 1 and director.hits_snake(probe), "Overlapping clouds must expose one dangerous grid cell without dropping either source.")
	director.advance_time(0.11, rules, 20.11)
	_expect(director.actors[0].effects.is_empty() and director.actors[1].effects.size() == 1 and director.hits_snake(probe), "Expiry of one cloud must leave the second actor's overlapping cloud lethal.")
	director.advance_time(0.20, rules, 20.31)
	_expect(not director.hits_snake(probe), "A shared cell becomes safe after its final independent cloud expires.")


func test_clear_discards_both_actors_and_nested_snapshot_state() -> void:
	for number in [7, 11]:
		var rules = _rules()
		var director = _director(number, rules)
		director.synchronize_round_time(20.0, rules)
		var before: Dictionary = director.snapshot()
		var copy: Dictionary = director.snapshot()
		copy.actors[1].cell = Vector2i.ZERO
		copy.actors[1].warning_cells.clear()
		copy.actors.clear()
		_expect(director.snapshot() == before, "Nested two-actor snapshots must never expose mutable live state.")
		director.clear()
		director.synchronize_round_time(30.0, rules)
		_expect(director.actors.is_empty() and director.enemy == null and director.snapshot().actors.is_empty(), "Clear must discard every actor and prevent old clock updates from reviving them.")
		_expect(director.reserved_cells().is_empty() and director.snapshot().effect_cells.is_empty(), "Clear must remove all fields, warnings and reservations from both sources.")
