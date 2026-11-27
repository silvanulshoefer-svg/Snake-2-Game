class_name SnakeFrostEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"

var projectiles: Array[Dictionary] = []
var _attack_left := 0.0
var _snow_hit := false


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "frost"


func start(rules) -> void:
	projectiles.clear()
	_snow_hit = false
	super.start(rules)


func _activate(rules) -> void:
	phase = "active"
	_attack_left = attack_seconds(Balance.FROST_SHOT_INTERVAL)
	_plan_step(rules)


func _plan_step(rules) -> void:
	next_cell = _pursuit_step(rules, false)
	phase_left = movement_seconds(Balance.FROST_STEP_SECONDS)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if phase == "attack_warning":
		if _countdown(delta):
			var origin := cell + attack_axis
			if _launch_cell_clear(origin, rules):
				projectiles.append({"cell": origin, "direction": attack_axis,
					"remaining": projectile_seconds(Balance.FROST_SHOT_STEP), "range_left": Balance.FROST_SHOT_RANGE})
			attack_cells.clear()
			_activate(rules)
		return
	_attack_left = maxf(0.0, _attack_left - delta)
	if _attack_left <= TIME_EPSILON_SECONDS:
		_attack_left = attack_seconds(Balance.FROST_SHOT_INTERVAL)
		var aim: Vector2 = Vector2(rules.snake.head - cell)
		if not aim.is_zero_approx() and projectiles.size() < Balance.FROST_MAX_SHOTS:
			attack_axis = Vector2i(Vector2.from_angle(snappedf(aim.angle(), PI / 4.0)).round())
			var origin := cell + attack_axis
			if _launch_cell_clear(origin, rules):
				attack_cells.assign([origin])
				next_cell = cell
				phase = "attack_warning"
				phase_left = (Balance.FROST_SHOT_WARNING + warning_bonus)
				return
	if _countdown(delta):
		if next_cell != cell and _pursuit_edge_clear(next_cell, rules):
			heading = next_cell - cell
			cell = next_cell
		_plan_step(rules)


func _launch_cell_clear(origin: Vector2i, rules) -> bool:
	return rules.board.contains(origin) and not external_reserved.has(origin) and not rules.snake.cells.has(origin)


func advance_time(delta: float, rules) -> Dictionary:
	if is_finite(delta) and delta > 0.0:
		_tick_snowballs(_independent_delta(delta), rules)
	return super.advance_time(delta, rules)


func _tick_snowballs(delta: float, rules) -> void:
	if projectiles.is_empty(): return
	consume_snowball_contact(rules.enemy_contact_cells(), false)
	for index in range(projectiles.size() - 1, -1, -1):
		var shot := projectiles[index]
		shot.remaining -= delta
		if shot.remaining > TIME_EPSILON_SECONDS: continue
		var target: Vector2i = shot.cell + shot.direction
		shot.range_left -= 1
		if shot.range_left <= 0 or not rules.board.contains(target):
			projectiles.remove_at(index)
			continue
		shot.cell = target
		shot.remaining = projectile_seconds(Balance.FROST_SHOT_STEP)
	consume_snowball_contact(rules.enemy_contact_cells(), false)


func consume_snowball_contact(cells: Array[Vector2i], report: bool = true) -> bool:
	for index in range(projectiles.size() - 1, -1, -1):
		if cells.has(projectiles[index].cell):
			var hit: Vector2i = projectiles[index].cell
			projectiles.remove_at(index)
			_snow_hit = true
			_add_field(hit, "snow_hit", 0.0, 0.24, 4)
	if not report: return false
	var hit := _snow_hit
	_snow_hit = false
	return hit


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	var step_time := projectile_seconds(Balance.FROST_SHOT_STEP)
	result["projectile_step_seconds"] = step_time
	result["projectiles"] = projectiles.duplicate(true)
	for shot in projectiles:
		result.effect_cells.append({"cell": shot.cell, "kind": "snowball", "phase": "active",
			"heading": shot.direction, "remaining": shot.remaining, "duration": step_time})
	return result
