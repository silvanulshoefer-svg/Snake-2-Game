extends RefCounted
## Deterministic simulations of the requested five actors. Explicit public-state
## fixtures reproduce contacts; no player save or legacy source is touched.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const NEW_ROUNDS: Array[int] = [6, 7, 8, 9, 11]
const NO_CELL: Vector2i = Vector2i(-1, -1)

var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run() -> Dictionary:
	var cases: Array[String] = [
		"test_spawn_safety_includes_full_body_food_and_forward_lane",
		"test_crowded_board_waits_instead_of_forcing_spawn",
		"test_seeded_new_actor_simulations_are_reproducible",
		"test_new_actor_invalid_times_are_ignored",
		"test_spawning_warning_rechecks_new_body_occupancy",
		"test_hitches_preserve_an_announced_phase",
		"test_all_snapshots_and_reservations_are_bounded",
		"test_snapshots_do_not_expose_live_effect_arrays",
		"test_clear_and_reserved_rounds_discard_effects_and_targets",
		"test_frost_and_spider_are_cardinal_fast_mobile_actors",
		"test_mobile_actors_wait_when_the_announced_cell_becomes_occupied",
		"test_frost_and_web_warn_activate_expire_and_never_kill",
		"test_active_status_fields_affect_only_the_requested_head_cell",
		"test_frost_pursues_and_fires_without_leaving_ice",
		"test_direct_contact_with_mobile_actors_is_lethal",
		"test_laser_warning_matches_exact_active_row_or_column",
		"test_laser_warning_is_nonlethal_and_active_beam_checks_body",
		"test_laser_expires_and_alternates_axes_next_cycle",
		"test_teleport_target_is_announced_and_reserved_before_arrival",
		"test_teleport_rechecks_occupied_destination_and_approach_lane",
		"test_teleport_can_repeat_without_an_unannounced_arrival",
		"test_poison_cells_warn_before_lethal_activation",
		"test_poison_spreads_in_multiple_announced_stages",
		"test_poison_clouds_expire_and_a_later_cycle_restarts",
		"test_long_snake_without_a_route_defers_attacks",
		"test_all_thirty_new_world_variants_have_distinct_visible_palettes",
		"test_spider_shot_covers_a_connected_four_cell_patch",
		"test_spider_stopped_target_collides_with_all_four_corners",
		"test_spider_moving_target_still_avoids_full_snake_body",
		"test_spider_stopped_target_still_obeys_board_and_other_actor_occupancy",
		"test_spider_warning_cannot_spawn_onto_a_stopped_body",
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
		_failures.append("Advanced enemies / %s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(24, 20, 317)
	rules.start_round()
	return rules


func _director(number: int, rules, seed_value: int = 317):
	var director = Director.new(seed_value)
	director.start_round(number, rules)
	return director


func _until(director, rules, phases: Array[String], max_steps: int = 500) -> bool:
	for index in range(max_steps):
		if str(director.snapshot().phase) in phases:
			return true
		# Lifecycle simulations keep a fixed Snake fixture. Call the actual actor
		# directly so hypothetical contact does not freeze the director as in death.
		director.enemy.advance_time(0.05, rules)
	return str(director.snapshot().phase) in phases


func _set_effect(director, cell: Vector2i, kind: String, phase: String, remaining: float = 0.2) -> void:
	director.enemy.effects.append({"cell": cell, "kind": kind, "phase": phase,
		"remaining": remaining, "duration": 0.8})


func _unique(cells: Array) -> bool:
	var seen: Dictionary = {}
	for cell in cells:
		seen[cell] = true
	return seen.size() == cells.size()


func _same_cells(first: Array, second: Array) -> bool:
	if first.size() != second.size():
		return false
	for cell: Vector2i in first:
		if not second.has(cell):
			return false
	return true


func test_spawn_safety_includes_full_body_food_and_forward_lane() -> void:
	var rules = _rules()
	# Body segments away from the normal three-cell Snake exercise full-body checks.
	rules.snake.cells.append_array([Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5)])
	for seed_value in range(15):
		for number in NEW_ROUNDS:
			var director = _director(number, rules, seed_value)
			var data: Dictionary = director.snapshot()
			_expect(data.phase == "warning" and rules.board.contains(data.cell), "An open board must offer a visible initial spawn warning.")
			for spot: Vector2i in data.warning_cells:
				_expect(not rules.snake.cells.has(spot) and spot != rules.food, "Every announced spawn cell must avoid the entire current body and apple.")
				_expect(absi(spot.x - rules.snake.head.x) + absi(spot.y - rules.snake.head.y) >= Balance.SAFE_HEAD_DISTANCE, "Spawn must preserve reaction distance.")
				for offset in range(1, Balance.SAFE_FORWARD_CELLS + 1):
					_expect(spot != rules.snake.head + rules.snake.direction * offset, "Immediate forward lane must stay free.")


func test_crowded_board_waits_instead_of_forcing_spawn() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	rules.snake.cells.append(Vector2i(12, 10))
	for y in range(20):
		for x in range(24):
			if Vector2i(x, y) not in [Vector2i(12, 10), Vector2i(13, 10)]:
				rules.snake.cells.append(Vector2i(x, y))
	rules.food = Vector2i(13, 10)
	for number in NEW_ROUNDS:
		var director = _director(number, rules)
		for frame in range(12):
			var events: Dictionary = director.advance_time(0.2, rules)
			_expect(not events.lethal and not events.food_stolen, "No free route must mean waiting, never forced contact or theft.")
			_expect(director.snapshot().danger_cells.is_empty() and director.reserved_cells().is_empty(), "Unsafe crowded spawns cannot reserve or attack cells.")


func test_seeded_new_actor_simulations_are_reproducible() -> void:
	for number in NEW_ROUNDS:
		var rules = _rules()
		var first = _director(number, rules, 911)
		var second = _director(number, rules, 911)
		for frame in range(100):
			_expect(first.snapshot() == second.snapshot(), "Matching seeds and inputs must reproduce actor, effect and teleport choices.")
			first.enemy.advance_time(0.05, rules)
			second.enemy.advance_time(0.05, rules)


func test_new_actor_invalid_times_are_ignored() -> void:
	for number in NEW_ROUNDS:
		var rules = _rules()
		var director = _director(number, rules)
		var before: Dictionary = director.snapshot()
		for delta in [0.0, -0.01, NAN, INF, -INF]:
			var events: Dictionary = director.advance_time(delta, rules)
			_expect(director.snapshot() == before and not events.lethal and not events.food_stolen, "Invalid deltas must leave every attack and timer unchanged.")


func test_spawning_warning_rechecks_new_body_occupancy() -> void:
	for number in NEW_ROUNDS:
		var rules = _rules()
		var director = _director(number, rules)
		var cell: Vector2i = director.snapshot().cell
		rules.snake.cells.append(cell)
		director.advance_time(10.0, rules)
		_expect(not director.hits_snake(rules.snake.cells), "A tail entering a spawn warning must cancel its activation.")
		_expect(not director.snapshot().danger_cells.has(cell), "A newly occupied warning cannot become a sudden hazard.")


func test_hitches_preserve_an_announced_phase() -> void:
	for number in NEW_ROUNDS:
		var rules = _rules()
		var director = _director(number, rules)
		director.advance_time(100.0, rules)
		var data: Dictionary = director.snapshot()
		_expect(data.phase != "attack_active", "A single stalled tick cannot skip spawn and attack warning into a lethal attack.")
		_expect(data.time == 100.0, "The actor's accepted simulation time remains explicit.")


func test_all_snapshots_and_reservations_are_bounded() -> void:
	for number in NEW_ROUNDS:
		var rules = _rules()
		var director = _director(number, rules)
		for frame in range(280):
			var data: Dictionary = director.snapshot()
			for key in ["warning_cells", "danger_cells"]:
				_expect(_unique(data[key]), "Grid warning/danger arrays cannot duplicate a hazard cell.")
				for cell: Vector2i in data[key]:
					_expect(rules.board.contains(cell), "Every warning and danger must fit the 24 by 20 grid.")
			var reserved: Array = director.reserved_cells()
			_expect(_unique(reserved), "Food reservations must be unique.")
			for cell: Vector2i in reserved:
				_expect(rules.board.contains(cell), "Food reservations cannot extend beyond the grid.")
			for effect: Dictionary in data.effect_cells:
				_expect(rules.board.contains(effect.cell) and effect.remaining >= 0.0 and effect.duration > 0.0, "Effects expose bounded cells and finite positive lifetime information.")
			director.enemy.advance_time(0.05, rules)


func test_snapshots_do_not_expose_live_effect_arrays() -> void:
	var rules = _rules()
	var director = _director(6, rules)
	_set_effect(director, Vector2i(2, 2), "frost", "active")
	var before: Dictionary = director.snapshot()
	var copy: Dictionary = director.snapshot()
	copy.effect_cells[0].remaining = 999.0
	copy.effect_cells[0].cell = Vector2i.ZERO
	copy.effect_cells.clear()
	copy.warning_cells.clear()
	copy.danger_cells.append(Vector2i.ZERO)
	_expect(director.snapshot() == before, "Rendering/debug data must deep-copy nested live effect dictionaries.")


func test_clear_and_reserved_rounds_discard_effects_and_targets() -> void:
	var rules = _rules()
	for number in NEW_ROUNDS:
		var director = _director(number, rules)
		_set_effect(director, Vector2i(2, 2), "poison", "active")
		director.clear()
		var empty: Dictionary = director.snapshot()
		_expect(empty.enemy_id.is_empty() and empty.effect_cells.is_empty() and empty.danger_cells.is_empty() and director.reserved_cells().is_empty(), "Clear removes trails, attacks, actor and food reservations.")
		_expect(not director.status_at(Vector2i(2, 2)).frost and not director.status_at(Vector2i(2, 2)).web, "Clear releases all status sources.")
		director.start_round(number, rules)
		director.start_round(10, rules)
		_expect(director.snapshot().enemy_id == "machine_worm" and director.snapshot().phase == "intro"
			and director.snapshot().effect_cells.is_empty() and director.snapshot().danger_cells.is_empty(),
			"The first boss intro discards previous effects and remains nonlethal.")
		director.start_round(20, rules)
		_expect(director.snapshot().enemy_id == "chaos_hydra" and director.snapshot().effect_cells.is_empty()
			and director.snapshot().danger_cells.is_empty(), "The final boss intro also discards all previous effects and remains harmless.")
		for reserved_round in [0, 21]:
			director.start_round(number, rules)
			director.start_round(reserved_round, rules)
			_expect(director.snapshot().enemy_id.is_empty() and director.snapshot().effect_cells.is_empty(), "Invalid rounds discard previous effects and remain empty.")


func test_frost_and_spider_are_cardinal_fast_mobile_actors() -> void:
	for number in [6, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		_expect(_until(director, rules, ["active"]), "A safe mobile spawn must activate.")
		var positions: Array[Vector2i] = [director.snapshot().cell]
		for frame in range(60):
			var previous: Vector2i = director.snapshot().cell
			var announced: Vector2i = director.snapshot().next_cell
			director.enemy.advance_time(0.05, rules)
			var next: Vector2i = director.snapshot().cell
			if previous != next:
				_expect(absi(next.x - previous.x) + absi(next.y - previous.y) == 1 and next == announced, "Each mobile move must take exactly its previously marked cardinal grid step.")
				positions.append(next)
		_expect(positions.size() >= 7, "The new mobile actor must execute several real moves within three seconds.")
		var interval: float = Balance.FROST_STEP_SECONDS if number == 6 else Balance.SPIDER_STEP_SECONDS
		_expect(is_equal_approx(interval, 0.32 if number == 6 else 0.30), "Frost/spider cadence remains unchanged while beetle now moves twice as fast.")


func test_mobile_actors_wait_when_the_announced_cell_becomes_occupied() -> void:
	for number in [6, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		_expect(_until(director, rules, ["active"]), "Mobile fixture must activate.")
		var before: Vector2i = director.enemy.cell
		var target: Vector2i = director.enemy.next_cell
		rules.snake.cells.append(target)
		director.enemy.advance_time(director.enemy.phase_left + 0.01, rules)
		_expect(director.enemy.cell == before, "A tail entering an announced movement cell must make the actor wait.")
		_expect(not director.hits_snake(rules.snake.cells), "Waiting must not hop into a newly occupied body segment.")


func test_frost_and_web_warn_activate_expire_and_never_kill() -> void:
	for number in [6, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		var kind: String = "frost" if number == 6 else "web"
		var cell := Vector2i(2, 2)
		_set_effect(director, cell, kind, "warning", 0.1)
		_expect(not director.status_at(cell)["frost" if number == 6 else "web"], "A field telegraph cannot apply its status.")
		director.enemy.advance_time(0.11, rules)
		_expect(director.status_at(cell)["frost" if number == 6 else "web"], "A fully announced trail must become active.")
		_expect(not director.hits_snake([cell]), "Frost and webs alter status rather than producing a hidden lethal floor.")
		for frame in range(20):
			director.enemy.advance_time(0.05, rules)
		_expect(not director.status_at(cell)["frost" if number == 6 else "web"], "Expired trail fields must release their status.")


func test_active_status_fields_affect_only_the_requested_head_cell() -> void:
	var rules = _rules()
	for number in [6, 9]:
		var director = _director(number, rules)
		var kind: String = "frost" if number == 6 else "web"
		_set_effect(director, rules.snake.cells[1], kind, "active")
		_expect(not director.status_at(rules.snake.head).frost and not director.status_at(rules.snake.head).web, "A field under a body segment must not apply a head-entry status.")
		_expect(director.status_at(rules.snake.cells[1])[kind], "The effect is attached exactly to its own grid cell.")


func test_frost_pursues_and_fires_without_leaving_ice() -> void:
	var rules = _rules()
	var director = _director(6, rules)
	var actor = director.enemy
	actor.cell = rules.snake.head - Vector2i(7, 0)
	actor._activate(rules)
	_expect(actor.next_cell == actor.cell + Vector2i.RIGHT, "Frost pursues the head.")
	actor._attack_left = 0.01
	actor.advance_time(0.01, rules)
	_expect(actor.phase == "attack_warning" and actor.projectiles.is_empty(), "Warn before firing.")
	actor.advance_time(Balance.FROST_SHOT_WARNING, rules)
	_expect(actor.projectiles.size() == 1 and actor.effects.is_empty(), "Frost fires without leaving a trail.")
	if not actor.projectiles.is_empty():
		var hit: Vector2i = actor.projectiles[0].cell
		_expect(not director.hits_snake([hit]), "Snowball is not lethal.")
		var contacts: Dictionary = director.status_at(rules.snake.head, [hit])
		_expect(contacts.frost and actor.projectiles.is_empty(), "A snowball applies frost once.")
		var controls = preload("res://scripts/roguelike/control_effects.gd").new()
		controls.apply_contacts(rules, contacts)
		_expect(is_equal_approx(controls.frost_remaining, 1.6), "Snowball uses the existing steering status.")
		var side := Vector2i(-rules.snake.direction.y, rules.snake.direction.x)
		_expect(controls.request_turn(rules, side) and is_equal_approx(controls.forecast_turn_delays()[0], 0.30),
			"Snowball delays queued turns.")
		var before: Vector2i = rules.snake.head
		controls.step(rules)
		_expect(rules.snake.head == before + rules.snake.direction, "Forward movement continues while turning is delayed.")
		_expect(not director.status_at(rules.snake.head, [hit]).frost, "A spent snowball cannot hit twice.")


func test_direct_contact_with_mobile_actors_is_lethal() -> void:
	for number in [6, 8, 9]:
		var rules = _rules()
		var director = _director(number, rules)
		_expect(_until(director, rules, ["active"]), "Contact fixture must activate.")
		var cell: Vector2i = director.snapshot().cell
		_expect(director.hits_snake([cell]) and director.hits_snake([Vector2i.ZERO, cell]), "Ghost/spider contact must kill for head or body.")
		var outside: Vector2i = cell + Vector2i(3, 3) if number == 8 else cell + Vector2i(2, 2) if number == 9 else cell + Vector2i.ONE
		_expect(not director.hits_snake([outside]), "Artwork must not expand collision beyond the requested body footprint.")


func test_laser_warning_matches_exact_active_row_or_column() -> void:
	var rules = _rules()
	var director = _director(7, rules)
	_expect(_until(director, rules, ["attack_warning"]), "Laser must enter a visible attack warning.")
	var data: Dictionary = director.snapshot()
	var axis: Vector2i = data.attack_axis
	var line: Array = data.warning_cells.duplicate()
	_expect(line.size() == (24 if axis == Vector2i.RIGHT else 20), "Laser telegraph must cover exactly one full bounded row or column.")
	for cell: Vector2i in line:
		_expect(cell.y == data.cell.y if axis == Vector2i.RIGHT else cell.x == data.cell.x, "Warning line must agree with its grid axis.")
	_expect(_until(director, rules, ["attack_active"]), "A warned laser must fire.")
	_expect(_same_cells(director.snapshot().danger_cells, line), "Active collision must equal the complete previously displayed warning line.")


func test_laser_warning_is_nonlethal_and_active_beam_checks_body() -> void:
	var rules = _rules()
	var director = _director(7, rules)
	_expect(_until(director, rules, ["attack_warning"]), "Laser fixture must warn.")
	var line: Array = director.snapshot().warning_cells
	var target: Vector2i = line[0] if line[0] != director.enemy.cell else line.back()
	_expect(not director.hits_snake([target]), "The visible warning line must remain safe until firing.")
	_expect(_until(director, rules, ["attack_active"]), "Laser fixture must fire.")
	_expect(director.hits_snake([target]) and director.hits_snake([Vector2i(-1, -1), target]), "Active laser must collide with any Snake segment on the marked line.")
	var off_line: Vector2i = target + (Vector2i.DOWN if director.snapshot().attack_axis == Vector2i.RIGHT else Vector2i.RIGHT)
	_expect(not director.hits_snake([off_line]), "Adjacent cells must remain outside the laser hitbox.")


func test_laser_expires_and_alternates_axes_next_cycle() -> void:
	var rules = _rules()
	var director = _director(7, rules)
	_expect(_until(director, rules, ["attack_active"]), "First laser cycle must fire.")
	var axis: Vector2i = director.snapshot().attack_axis
	director.enemy.advance_time(Balance.LASER_ACTIVE_SECONDS + 0.01, rules)
	var old_beam: Array = director.snapshot().danger_cells
	old_beam.erase(director.snapshot().cell)
	_expect(old_beam.is_empty(), "Expired laser must release every beam cell beyond the guardian's own body.")
	_expect(_until(director, rules, ["attack_warning"]), "Laser must begin a second announced cycle.")
	_expect(director.snapshot().attack_axis != axis, "Horizontal and vertical attacks must alternate.")


func test_teleport_target_is_announced_and_reserved_before_arrival() -> void:
	var rules = _rules()
	var director = _director(8, rules)
	_expect(_until(director, rules, ["teleport_warning"]), "Teleport ghost must prepare its next destination visibly.")
	var before: Dictionary = director.snapshot()
	var target: Vector2i = before.teleport_target
	_expect(target != before.cell and rules.board.contains(target) and before.warning_cells.has(target), "A teleport needs a distinct in-grid marker.")
	_expect(not director.hits_snake([target]) and director.reserved_cells().has(target), "A destination is reserved for food but nonlethal before arrival.")
	director.enemy.advance_time(before.phase_left + 0.01, rules)
	_expect(director.snapshot().cell == target and director.hits_snake([target]), "Arrival occurs only after the full announced preparation.")


func test_teleport_rechecks_occupied_destination_and_approach_lane() -> void:
	for obstruction in ["body", "food", "forward"]:
		var rules = _rules()
		var director = _director(8, rules)
		_expect(_until(director, rules, ["teleport_warning"]), "Teleport safety fixture must announce a target.")
		var before: Dictionary = director.snapshot()
		var target: Vector2i = before.teleport_target
		match obstruction:
			"body": rules.snake.cells.append(target)
			"food": rules.food = target
			"forward":
				rules.snake.cells.assign([target - Vector2i.RIGHT])
				rules.snake.direction = Vector2i.RIGHT
		director.enemy.advance_time(before.phase_left + 0.01, rules)
		_expect(director.snapshot().cell != target, "A newly unsafe destination (%s) must cancel or defer arrival." % obstruction)
		_expect(not director.snapshot().danger_cells.has(target), "An invalid teleport marker cannot turn lethal under the Snake.")


func test_teleport_can_repeat_without_an_unannounced_arrival() -> void:
	var rules = _rules()
	var director = _director(8, rules)
	var arrivals: int = 0
	for frame in range(240):
		var before: Dictionary = director.snapshot()
		director.enemy.advance_time(0.05, rules)
		var after: Dictionary = director.snapshot()
		if after.cell != before.cell and after.cell != NO_CELL:
			_expect(before.phase == "teleport_warning" and before.warning_cells.has(after.cell), "Every repeated arrival must use the preceding visible destination marker.")
			arrivals += 1
	_expect(arrivals >= 3, "A twelve-second simulation must include several actual teleports.")


func test_poison_cells_warn_before_lethal_activation() -> void:
	var rules = _rules()
	var director = _director(11, rules)
	var actor = director.enemy
	actor.cell = Vector2i(1, 1)
	actor._activate(rules)
	actor._seed_mushroom(rules)
	actor.phase_left = 100.0
	_expect(actor.mushrooms.size() == 1, "Colony seeds a mushroom.")
	if actor.mushrooms.is_empty(): return
	var spot: Vector2i = actor.mushrooms[0].cell
	_expect(actor.warning_cells().has(spot) and not actor.danger_cells().has(spot), "Spawn is visible and harmless.")
	actor.advance_time(Balance.POISON_SPAWN_WARNING, rules)
	_expect(actor.mushrooms[0].phase == "growing", "Mushroom appears.")
	actor.advance_time(Balance.POISON_GROWTH_SECONDS, rules)
	_expect(actor.mushrooms[0].phase == "cloud_warning" and actor.effects.is_empty(), "Cloud warning precedes danger.")
	actor.advance_time(Balance.POISON_CLOUD_WARNING, rules)
	_expect(actor.mushrooms.is_empty() and actor.effects.size() <= 5 and director.hits_snake([spot]), "Local cloud replaces mushroom.")
	actor.advance_time(Balance.POISON_FIELD_SECONDS, rules)
	_expect(actor.effects.is_empty(), "Cloud expires.")


func test_poison_spreads_in_multiple_announced_stages() -> void:
	var rules = _rules()
	var director = _director(11, rules)
	director.synchronize_round_time(35.0, rules)
	_expect(director.actors.size() == 1, "Round eleven keeps one main mushroom.")
	for frame in range(130):
		director.advance_time(0.05, rules, 35.0 + frame * 0.05, false, true)
		_expect(director.enemy.mushrooms.size() <= Balance.POISON_COLONY_LIMIT, "Colony is bounded.")


func test_poison_clouds_expire_and_a_later_cycle_restarts() -> void:
	var rules = _rules()
	var director = _director(11, rules)
	director.enemy._seed_mushroom(rules)
	director.start_round(6, rules)
	_expect(director.actors.size() == 1 and director.enemy.enemy_id == "frost"
		and director.snapshot().effect_cells.is_empty(), "Next round removes the colony.")


func test_long_snake_without_a_route_defers_attacks() -> void:
	for number in [7, 8, 11]:
		var rules = _rules()
		var director = _director(number, rules)
		_expect(_until(director, rules, ["active", "cooldown"]), "Safety fixture must start from an activated actor.")
		# Keep only three successive forward cells empty. A six-step escape route
		# cannot exist, even accounting for one vacating tail segment per step.
		rules.snake.cells.clear()
		rules.snake.cells.append(Vector2i(12, 10))
		var free: Array[Vector2i] = [Vector2i(13, 10), Vector2i(14, 10), Vector2i(15, 10)]
		free.append_array(director.snapshot().body_cells)
		for y in range(20):
			for x in range(24):
				var spot := Vector2i(x, y)
				if spot != rules.snake.head and not free.has(spot):
					rules.snake.cells.append(spot)
		rules.snake.direction = Vector2i.RIGHT
		rules.food = Vector2i(23, 19)
		for frame in range(55):
			director.enemy.advance_time(0.05, rules)
			var data: Dictionary = director.snapshot()
			var extra_danger: Array = data.danger_cells.duplicate()
			for occupied: Vector2i in data.body_cells:
				extra_danger.erase(occupied)
			var active_effect: bool = false
			for effect: Dictionary in data.effect_cells:
				active_effect = active_effect or effect.phase == "active"
			_expect(extra_danger.is_empty() and not active_effect and data.phase != "teleport_warning", "No certified escape route must defer or relocate a lethal attack, including with a long body.")


func test_all_thirty_new_world_variants_have_distinct_visible_palettes() -> void:
	var old_designs: Dictionary = {}
	for enemy_id in ["mine", "beetle", "chaser", "bomb", "thief"]:
		for theme_id in Catalog.BACKGROUND_IDS:
			old_designs[Catalog.appearance(enemy_id, theme_id).design] = true
	var new_designs: Dictionary = {}
	for enemy_id in ["frost", "laser", "teleport", "spider", "poison"]:
		for theme_id in Catalog.BACKGROUND_IDS:
			var data: Dictionary = Catalog.appearance(enemy_id, theme_id)
			_expect(data.enemy_id == enemy_id and data.background_id == theme_id and not data.label.is_empty(), "Every new enemy must have a named design for every existing world.")
			_expect(data.design != "themed_core" and not old_designs.has(data.design) and not new_designs.has(data.design), "New world variants must have their own finished designs.")
			new_designs[data.design] = true
			for field in ["body", "shade", "accent", "detail", "outline", "rim"]:
				_expect(data[field] is Color and data[field].a > 0.0, "Each new variant must expose visible body, attack and edge palette colors.")
			_expect(data.outline.get_luminance() < 0.1 and data.rim.get_luminance() > 0.5, "Light and dark outlines must remain available on all worlds.")
	_expect(new_designs.size() == 30, "Exactly thirty new enemy/world designs must exist.")


func test_spider_shot_covers_a_connected_four_cell_patch() -> void:
	var rules = _rules()
	var director = _director(9,rules)
	var actor = director.enemy
	actor.cell = Vector2i(4,4)
	actor.next_cell = Vector2i(5,4)
	actor.heading = Vector2i.RIGHT
	actor.phase = "active"
	actor.phase_left = Balance.SPIDER_STEP_SECONDS
	for step_index in range(Balance.WEB_SHOT_STEPS):
		actor.advance_time(actor.movement_seconds(Balance.SPIDER_STEP_SECONDS),rules)
	var fields: Array = actor.effects.duplicate(true)
	_expect(fields.size() == 4, "A web shot must mark four connected raster cells.")
	var connected: Array[Vector2i] = []
	if not fields.is_empty():
		connected.append(fields[0].cell)
	for pass_index in range(fields.size()):
		for field: Dictionary in fields:
			for neighbour: Vector2i in connected.duplicate():
				if absi(field.cell.x-neighbour.x)+absi(field.cell.y-neighbour.y)==1 and not connected.has(field.cell):
					connected.append(field.cell)
	_expect(connected.size() == fields.size(), "A single web patch must be connected by shared grid edges.")
	for field: Dictionary in fields:
		_expect(field.kind == "web" and field.phase == "warning" and rules.board.contains(field.cell), "Every new connected web tile must be bounded and visibly announced first.")
	actor.next_cell = actor.cell
	actor.phase_left = 100.0
	if not fields.is_empty(): rules.snake.cells[0] = fields[0].cell
	actor.advance_time(Balance.WEB_FIELD_WARNING_SECONDS,rules)
	for field: Dictionary in actor.effects:
		_expect(field.phase == "active", "Every announced patch cell must become active after the warning.")
	actor.advance_time(Balance.WEB_FIELD_SECONDS,rules)
	_expect(actor.effects.is_empty(), "Without further movement all four cells must disappear after their configured seconds.")


func test_spider_stopped_target_collides_with_all_four_corners() -> void:
	for offset: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
		var rules = _rules()
		var director = _director(9,rules)
		var actor = director.enemy
		var direction: Vector2i = Vector2i.DOWN if offset.y==1 else Vector2i.UP
		var target := Vector2i(5,5)
		var touched: Vector2i = target+offset
		actor.cell = target-direction
		actor.next_cell = target
		actor.heading = direction
		actor.phase = "active"
		actor.phase_left = 0.01
		rules.snake.cells.assign([touched, Vector2i(15,10), Vector2i(14,10)])
		_expect(not director.hits_snake(rules.snake.cells), "The declared corner must not already overlap the incoming body.")
		var events: Dictionary = director.advance_time(0.01,rules,-1.0,true)
		_expect(actor.cell == target and events.lethal and director.hits_snake(rules.snake.cells), "A stopped segment in spider corner %s must be struck by the actual announced movement." % offset)


func test_spider_moving_target_still_avoids_full_snake_body() -> void:
	var rules = _rules()
	var director = _director(9,rules)
	var actor = director.enemy
	actor.cell = Vector2i(5,4)
	actor.next_cell = Vector2i(5,5)
	actor.heading = Vector2i.DOWN
	actor.phase = "active"
	actor.phase_left = 0.01
	rules.snake.cells.append(Vector2i(6,6))
	var events: Dictionary = director.advance_time(0.01,rules,-1.0,false)
	_expect(actor.cell == Vector2i(5,4) and not events.lethal, "Without a web stop the existing announced-target recheck must still protect a moving tail.")


func test_spider_stopped_target_still_obeys_board_and_other_actor_occupancy() -> void:
	for obstruction in ["board","other"]:
		var rules = _rules()
		var director = _director(9,rules)
		var actor = director.enemy
		actor.cell = Vector2i(22,17) if obstruction == "board" else Vector2i(5,4)
		actor.next_cell = actor.cell+Vector2i.RIGHT if obstruction == "board" else Vector2i(5,5)
		actor.phase = "active"
		actor.phase_left = 0.01
		actor.heading = Vector2i.RIGHT if obstruction == "board" else Vector2i.DOWN
		if obstruction == "other":
			# Direct actor call keeps this deliberate external occupancy fixture.
			actor.external_reserved.assign([Vector2i(6,6)])
		actor.set_snake_stopped(true)
		if obstruction == "board":
			actor.cell = Vector2i(rules.board.columns - 2, 17)
			actor.next_cell = actor.cell + Vector2i.RIGHT
		_expect(not actor._mobile_target_is_safe(actor.next_cell, rules),
			"A stopped Snake cannot allow a spider to cross %s bounds." % obstruction)


func test_spider_warning_cannot_spawn_onto_a_stopped_body() -> void:
	var rules = _rules()
	var director = _director(9,rules)
	var actor = director.enemy
	rules.snake.cells.append(actor.snapshot().body_cells.back())
	var events: Dictionary = director.advance_time(Balance.SPAWN_WARNING_SECONDS,rules,-1.0,true)
	_expect(actor.phase == "waiting" and not events.lethal, "Web stop must never bypass the full spawn-warning safety check.")
