extends RefCounted
## Real model clocks and hazards; no production nodes, wallet or player changes.
const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""

func run() -> Dictionary:
	for method in ["test_frost_radius_uses_any_body_cell_and_circle", "test_frozen_body_clock_and_attack_resume",
		"test_frost_keeps_active_projectiles_moving", "test_frost_keeps_active_fields_and_pauses_pending_fields",
		"test_slow_scales_once_and_frost_recovers_to_slow", "test_shock_cancels_pending_attack_without_moving",
		"test_shock_preserves_active_hazards_and_removes_only_near_projectiles", "test_predator_removes_body_but_preserves_shots",
		"test_predator_is_surface_only_and_keeps_hazard_lethal", "test_summoned_creatures_have_independent_statuses",
		"test_hydra_adds_are_normal_and_boss_is_immune_to_stun", "test_boss_frost_and_slow_keep_real_round_time",
		"test_clear_removes_all_statuses", "test_effect_hitch_updates_no_movement", "test_frozen_contact_is_still_lethal",
		"test_every_normal_round_can_freeze_without_changing_position", "test_all_frost_stages_use_the_requested_circle_and_duration",
		"test_all_shock_radii_filter_projectiles_exactly", "test_frozen_summoner_pauses_warning_but_not_distant_add",
		"test_poison_shock_cancels_new_ring_and_preserves_active_cloud", "test_predator_retires_last_empty_actor_and_allows_reinforcement",
		"test_predator_shot_retires_only_after_leaving_board", "test_effect_boundaries_use_real_seconds",
		"test_active_boss_body_accepts_only_frost_slowdown", "test_predator_handles_enemy_moving_into_stopped_snake"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}

func _expect(condition: bool, detail: String) -> void:
	if not condition: _failures.append("Ability enemy / %s: %s" % [_case, detail])

func _rules():
	var rules = Rules.new(24, 20, 17)
	rules.start_round()
	return rules

func _actor(number: int, rules):
	var director = Director.new(17)
	director.start_round(number, rules)
	var actor = director.enemy
	if number not in [10, 20]:
		actor.cell = Vector2i(3, 3)
		actor.next_cell = actor.cell
		if actor.has_method("_initial_segments"):
			actor.segments.assign(actor._initial_segments(actor.cell))
		actor._activate(rules)
		actor.next_cell = actor.cell
	return director

func test_frost_radius_uses_any_body_cell_and_circle() -> void:
	var rules = _rules()
	var director = _actor(3, rules)
	_expect(director.apply_frost(Vector2i(6, 4), 2.0, 2.0) == 1, "Far corner of the 2x2 footprint counts.")
	director.ability_status.clear()
	_expect(director.apply_frost(Vector2i(6, 6), 2.0, 2.0) == 0, "Diagonal outside circle does not count.")

func test_frozen_body_clock_and_attack_resume() -> void:
	var rules = _rules()
	var director = _actor(13, rules)
	var actor = director.enemy
	actor.phase = "attack_warning"
	actor.phase_left = 0.4
	actor.attack_cells.assign([Vector2i(7, 3)])
	director.apply_frost(actor.cell, 0.0, 0.75)
	var original: Vector2i = actor.cell
	director.advance_time(0.5, rules)
	_expect(actor.cell == original and actor.time == 0.0 and is_equal_approx(actor.phase_left, 0.4), "Body, animation and pending warning pause.")
	director.advance_time(0.25, rules)
	_expect(not bool(director.snapshot().ability_frozen), "Status expires in gameplay seconds.")
	director.advance_time(0.2, rules)
	_expect(is_equal_approx(actor.phase_left, 0.2), "Original warning resumes without a fresh attack.")

func test_frost_keeps_active_projectiles_moving() -> void:
	var rules = _rules()
	var director = _actor(13, rules)
	var actor = director.enemy
	actor.projectiles.assign([{"cell": Vector2i(7, 3), "direction": Vector2i.RIGHT, "remaining": 0.1}])
	director.apply_frost(actor.cell, 0.0, 2.0)
	director.advance_time(0.1, rules)
	_expect(actor.projectiles[0].cell == Vector2i(8, 3) and actor.time == 0.0, "Shot advances while its owner remains frozen.")
	_expect(is_equal_approx(float(director.snapshot().projectile_time), 0.1), "Shot presentation clock is independent.")

func test_frost_keeps_active_fields_and_pauses_pending_fields() -> void:
	var rules = _rules()
	var director = _actor(17, rules)
	var actor = director.enemy
	actor.effects.assign([{"cell": Vector2i(7, 3), "kind": "fire", "phase": "active", "remaining": 0.5, "duration": 2.0, "group_id": 1},
		{"cell": Vector2i(8, 3), "kind": "fire", "phase": "warning", "remaining": 0.5, "duration": 2.0, "group_id": 2}])
	director.apply_frost(actor.cell, 0.0, 2.0)
	director.advance_time(0.2, rules)
	_expect(is_equal_approx(actor.effects[0].remaining, 0.3) and is_equal_approx(actor.effects[1].remaining, 0.5), "Active fire ages; not yet activated fire stays in preparation.")
	_expect(director.danger_cells().has(Vector2i(7, 3)) and not director.danger_cells().has(Vector2i(8, 3)), "Active danger remains independent of ice.")

func test_slow_scales_once_and_frost_recovers_to_slow() -> void:
	var rules = _rules()
	var director = _actor(2, rules)
	var actor = director.enemy
	actor.phase_left = 1.0
	director.set_time_slow(true)
	director.advance_time(0.2, rules)
	_expect(is_equal_approx(actor.time, 0.1) and is_equal_approx(actor.phase_left, 0.9), "Exactly half speed.")
	director.apply_frost(actor.cell, 0.0, 0.3)
	director.advance_time(0.3, rules)
	_expect(is_equal_approx(actor.time, 0.1), "Frozen during simultaneous slow.")
	director.advance_time(0.2, rules)
	_expect(is_equal_approx(actor.time, 0.2) and is_equal_approx(actor.phase_left, 0.8), "Thaw returns to half speed without compounding.")

func test_shock_cancels_pending_attack_without_moving() -> void:
	var rules = _rules()
	for number in [7, 12, 13, 14]:
		var director = _actor(number, rules)
		var actor = director.enemy
		actor.phase = "attack_warning"
		actor.phase_left = 0.2
		actor.attack_cells.assign([Vector2i(7, 3)])
		var original: Vector2i = actor.cell
		var result: Dictionary = director.apply_shockwave(actor.cell, 0.0, 2.0)
		_expect(int(result.stunned) == 1 and actor.phase != "attack_warning" and actor.attack_cells.is_empty() and actor.cell == original, "Pending attack cancels, position stays (round %d)." % number)
		director.advance_time(0.2, rules)
		_expect(actor.time == 0.0, "Stun pauses body and new preparation.")

func test_shock_preserves_active_hazards_and_removes_only_near_projectiles() -> void:
	var rules = _rules()
	var director = _actor(13, rules)
	var actor = director.enemy
	actor.projectiles.assign([{"cell": Vector2i(7, 3), "direction": Vector2i.RIGHT, "remaining": 0.1},
		{"cell": Vector2i(10, 3), "direction": Vector2i.RIGHT, "remaining": 0.1}])
	var result: Dictionary = director.apply_shockwave(Vector2i(7, 3), 1.0, 2.0)
	_expect(int(result.projectiles) == 1 and actor.projectiles.size() == 1 and actor.projectiles[0].cell == Vector2i(10, 3), "Only nearby destructible shots are removed.")
	for number in [7, 12]:
		director = _actor(number, rules)
		actor = director.enemy
		actor.phase = "attack_active"
		actor.phase_left = 0.5
		actor.attack_cells.assign([Vector2i(7, 3)])
		director.apply_shockwave(actor.cell, 0.0, 2.0)
		_expect(director.danger_cells().has(Vector2i(7, 3)), "Active laser/discharge survives shock.")

func test_predator_removes_body_but_preserves_shots() -> void:
	var rules = _rules()
	var director = _actor(13, rules)
	var actor = director.enemy
	actor.projectiles.assign([{"cell": Vector2i(7, 3), "direction": Vector2i.RIGHT, "remaining": 0.1}])
	var defeated: Array[Dictionary] = director.resolve_predator_contact([Vector2i(4, 4)])
	_expect(defeated.size() == 1 and actor.cell == Vector2i(-1, -1) and actor.projectiles.size() == 1, "Whole body disappears, original active shot persists.")
	director.advance_time(0.1, rules)
	_expect(actor.projectiles[0].cell == Vector2i(8, 3) and actor.cell == Vector2i(-1, -1), "Defeated owner cannot respawn or attack; shot moves.")

func test_predator_is_surface_only_and_keeps_hazard_lethal() -> void:
	var rules = _rules()
	var director = _actor(12, rules)
	var actor = director.enemy
	actor.phase = "attack_active"
	actor.phase_left = 0.5
	actor.attack_cells.assign([Vector2i(4, 4), Vector2i(7, 3)])
	_expect(director.resolve_predator_contact([]).is_empty() and actor.cell == Vector2i(3, 3), "Underground filtered contact cannot kill a surface enemy.")
	director.resolve_predator_contact([Vector2i(4, 4)])
	_expect(director.hits_snake([Vector2i(4, 4)]) and director.danger_cells().has(Vector2i(7, 3)), "Predator cannot absorb electrical danger.")
	director.advance_time(0.5, rules)
	_expect(not director.danger_cells().has(Vector2i(7, 3)), "Detached danger retains its finite original lifetime.")

func test_summoned_creatures_have_independent_statuses() -> void:
	var rules = _rules()
	var director = _actor(19, rules)
	var actor = director.enemy
	actor.creatures.assign([_creature(1, Vector2i(8, 3)), _creature(2, Vector2i(14, 3))])
	director.apply_frost(Vector2i(8, 3), 1.0, 2.0)
	director.advance_time(0.1, rules)
	_expect(is_equal_approx(actor.creatures[0].move_left, 0.3) and is_equal_approx(actor.creatures[1].move_left, 0.2), "Only in-radius add freezes, independent of distant summoner.")
	director.resolve_predator_contact([Vector2i(8, 3)])
	_expect(actor.creatures.size() == 1 and actor.cell == Vector2i(3, 3), "Predator removes add without killing owner.")

func _creature(id: int, cell: Vector2i) -> Dictionary:
	return {"id": id, "cell": cell, "next_cell": cell, "heading": Vector2i.RIGHT,
		"phase": "active", "remaining": 3.0, "duration": 3.0, "move_left": 0.3, "move_seconds": 0.3}

func test_hydra_adds_are_normal_and_boss_is_immune_to_stun() -> void:
	var rules = _rules()
	var director = _actor(20, rules)
	var actor = director.enemy
	actor.summons.assign([_creature(1, Vector2i(8, 3))])
	director.apply_shockwave(Vector2i(8, 3), 1.0, 2.0)
	_expect(bool(director.ability_status.flags(actor, false, 1).ability_stunned), "Boss add can be stunned.")
	_expect(not bool(director.ability_status.flags(actor, true).ability_stunned), "Boss is immune.")
	director.resolve_predator_contact([Vector2i(8, 3)])
	_expect(actor.summons.is_empty() and not actor.phase == "defeated", "Predator kills boss add and preserves boss.")

func test_boss_frost_and_slow_keep_real_round_time() -> void:
	var rules = _rules()
	for number in [10, 20]:
		var director = _actor(number, rules)
		var actor = director.enemy
		actor._fight_started = true
		actor.phase = "waiting"
		actor._spawn_left = 10.0
		director.ability_status.apply(actor, "frost", 2.0)
		director.set_time_slow(true)
		director.advance_time(0.2, rules, 0.2)
		_expect(is_equal_approx(actor.time, 0.075) and is_equal_approx(actor.round_elapsed_seconds, 0.2), "Boss uses .75*.5, real round phase time stays unchanged (round %d)." % number)
		_expect(not bool(director.snapshot().ability_frozen), "Boss receives slowdown without ice lock.")

func test_clear_removes_all_statuses() -> void:
	var rules = _rules()
	var director = _actor(2, rules)
	director.set_time_slow(true)
	director.set_predator(true)
	director.apply_frost(director.enemy.cell, 0.0, 4.0)
	director.clear()
	_expect(director.ability_status.records.is_empty() and not director.ability_status.time_slow and not director.predator_active and director.danger_cells().is_empty(), "Round clear releases all effects.")

func test_effect_hitch_updates_no_movement() -> void:
	var rules = _rules()
	var director = _actor(2, rules)
	director.apply_frost(director.enemy.cell, 0.0, 2.0)
	var cell: Vector2i = director.enemy.cell
	director.advance_effect_time(5.0)
	_expect(director.enemy.cell == cell and not bool(director.snapshot().ability_frozen), "Discarded motion slice consumes status lifetime only.")

func test_frozen_contact_is_still_lethal() -> void:
	var rules = _rules()
	var director = _actor(2, rules)
	director.apply_frost(director.enemy.cell, 0.0, 2.0)
	_expect(director.hits_snake([Vector2i(4, 4)]), "Frozen whole 2x2 body remains lethal.")

func test_every_normal_round_can_freeze_without_changing_position() -> void:
	var rules = _rules()
	for number in range(1, 20):
		if number == 10: continue
		var director = _actor(number, rules)
		var actor = director.enemy
		var before: Vector2i = actor.cell
		var original_heading: Vector2i = actor.heading
		var before_phase: String = actor.phase
		_expect(director.apply_frost(before, 0.0, 2.0) == 1, "Normal round %d is targetable." % number)
		director.advance_time(0.1, rules)
		_expect(actor.cell == before and actor.heading == original_heading and actor.time == 0.0 and actor.phase == before_phase, "Round %d freezes without relocation, attack or body clock advance." % number)

func test_all_frost_stages_use_the_requested_circle_and_duration() -> void:
	var rules = _rules()
	for pair in [[4.0, 2.0], [6.0, 3.0], [8.0, 4.0]]:
		var director = _actor(19, rules)
		var actor = director.enemy
		actor.cell = Vector2i(20, 15)
		actor.next_cell = actor.cell
		actor.creatures.assign([_creature(1, Vector2i(2 + int(pair[0]), 2)), _creature(2, Vector2i(2 + int(pair[0]), 3))])
		_expect(director.apply_frost(Vector2i(2, 2), float(pair[0]), float(pair[1])) == 1, "Exact radius is included, longer diagonal excluded.")
		director.advance_effect_time(float(pair[1]) - 0.01)
		_expect(bool(director.ability_status.flags(actor, false, 1).ability_frozen), "Freeze retains requested entire duration.")
		director.advance_effect_time(0.01)
		_expect(not bool(director.ability_status.flags(actor, false, 1).ability_frozen), "Freeze ends on exact real-time boundary.")

func test_all_shock_radii_filter_projectiles_exactly() -> void:
	var rules = _rules()
	for radius in [3, 5, 7]:
		var director = _actor(13, rules)
		var actor = director.enemy
		actor.projectiles.assign([{"cell": Vector2i(2 + radius, 2), "direction": Vector2i.RIGHT, "remaining": 0.1},
			{"cell": Vector2i(2 + radius, 3), "direction": Vector2i.RIGHT, "remaining": 0.1}])
		var result: Dictionary = director.apply_shockwave(Vector2i(2, 2), radius, 2.0)
		_expect(int(result.projectiles) == 1 and actor.projectiles[0].cell == Vector2i(2 + radius, 3), "Shock radius %d uses circle with inclusive edge." % radius)

func test_frozen_summoner_pauses_warning_but_not_distant_add() -> void:
	var rules = _rules()
	var director = _actor(19, rules)
	var actor = director.enemy
	var warning: Dictionary = _creature(1, Vector2i(14, 3))
	warning["phase"] = "warning"
	actor.creatures.assign([warning, _creature(2, Vector2i(15, 3))])
	director.apply_frost(actor.cell, 0.0, 2.0)
	director.advance_time(0.1, rules)
	_expect(is_equal_approx(actor.creatures[0].remaining, 3.0), "Owner's not-yet-active summon stays in warning.")
	_expect(is_equal_approx(actor.creatures[1].remaining, 2.9), "Independent already-active summon keeps its clock.")

func test_poison_shock_cancels_new_ring_and_preserves_active_cloud() -> void:
	var rules = _rules()
	var director = _actor(11, rules)
	var actor = director.enemy
	actor.phase = "attack_warning"
	actor.phase_left = 0.2
	actor.attack_cells.assign([Vector2i(7, 3)])
	actor.effects.append({"cell": Vector2i(8, 3), "kind": "poison", "phase": "active", "remaining": 1.0, "duration": 1.0})
	director.apply_shockwave(actor.cell, 0.0, 2.0)
	_expect(actor.attack_cells.is_empty() and actor.phase == "active" and director.danger_cells().has(Vector2i(8, 3)), "Poison preparation cancels while cloud survives.")
	director.advance_time(0.1, rules)
	_expect(is_equal_approx(actor.effects[0].remaining, 0.9), "Cloud continues during stun.")

func test_predator_retires_last_empty_actor_and_allows_reinforcement() -> void:
	var rules = _rules()
	var director = _actor(7, rules)
	var actor = director.enemy
	director.resolve_predator_contact([actor.cell])
	_expect(director.actors.is_empty() and director.enemy == null, "Last empty actor is actually removed, with no stale zero phase deadline.")
	director.synchronize_round_time(Balance.SECOND_ACTOR_AFTER_SECONDS, rules)
	_expect(director.actors.size() == 1 and director.enemy != null, "Scheduled second enemy still appears after first was defeated.")

func test_predator_shot_retires_only_after_leaving_board() -> void:
	var rules = _rules()
	var director = _actor(13, rules)
	var actor = director.enemy
	actor.projectiles.append({"cell": Vector2i(23, 3), "direction": Vector2i.RIGHT, "remaining": 0.1})
	director.resolve_predator_contact([actor.cell])
	_expect(director.actors.size() == 1 and director.enemy == actor, "Existing projectile retains its update owner.")
	director.advance_time(0.1, rules)
	_expect(director.actors.is_empty() and director.enemy == null, "Owner and its resources are released after last projectile expires.")

func test_effect_boundaries_use_real_seconds() -> void:
	var rules = _rules()
	var director = _actor(2, rules)
	var actor = director.enemy
	actor.phase_left = 0.2
	director.set_time_slow(true)
	_expect(is_equal_approx(director.next_effect_boundary(), 0.4), "Half-speed movement deadline converts to real seconds.")
	director.apply_frost(actor.cell, 0.0, 1.0)
	_expect(is_equal_approx(director.next_effect_boundary(), 1.0), "Frozen stale movement deadline cannot create a polling loop.")

func test_active_boss_body_accepts_only_frost_slowdown() -> void:
	var rules = _rules()
	var director = _actor(20, rules)
	var actor = director.enemy
	actor.core = {"cell": Vector2i(3, 3), "size": 4, "heading": Vector2i.DOWN}
	actor.cell = Vector2i(3, 3)
	actor.phase = "active"
	_expect(director.apply_frost(Vector2i(8, 3), 2.0, 2.0) == 1, "Far body edge catches frost.")
	_expect(is_equal_approx(director.ability_status.factor(actor, true), 0.75), "Boss receives exactly 25 percent slowdown.")
	director.apply_shockwave(actor.cell, 1.0, 3.0)
	_expect(not bool(director.ability_status.flags(actor, true).ability_stunned), "Actual boss geometry cannot be stunned.")
	_expect(director.resolve_predator_contact([actor.cell]).is_empty() and director.enemy == actor, "Actual boss geometry cannot be eaten.")

func test_predator_handles_enemy_moving_into_stopped_snake() -> void:
	var rules = _rules()
	var director = _actor(9, rules)
	var actor = director.enemy
	actor.cell = rules.snake.head + Vector2i(1, -1)
	actor.next_cell = actor.cell + Vector2i.LEFT
	actor.heading = Vector2i.LEFT
	actor.phase_left = 0.1
	director.set_predator(true)
	var result: Dictionary = director.advance_time(0.1, rules, -1.0, true)
	_expect(not bool(result.lethal) and result.get("defeated", []).size() == 1, "Entering spider is destroyed before its body event can kill the stopped snake.")
	_expect(director.enemy == null and director.actors.is_empty(), "Actor resources retire immediately after final field-free contact.")
