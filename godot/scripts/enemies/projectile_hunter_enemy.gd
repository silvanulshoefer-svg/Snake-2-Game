class_name SnakeProjectileHunterEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Four possible firing lanes warn before a shot locks its cardinal direction.
## Each projectile has its own grid clock, independent of the hunter's phase.

var projectiles: Array[Dictionary] = []
var _steps: int = 0
var _attack_left: float = 0.0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "projectile_hunter"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	projectiles.clear()
	super.start(rules)


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	_attack_left = attack_seconds(Balance.PROJECTILE_HUNTER_ATTACK_INTERVAL_SECONDS)
	phase_left = movement_seconds(Balance.PROJECTILE_HUNTER_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func advance_time(delta: float, rules) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0:
		return {"lethal": false, "food_stolen": false}
	var swept_hit: bool = _tick_projectiles(_independent_delta(delta), rules)
	var result: Dictionary = super.advance_time(delta, rules)
	result["lethal"] = bool(result["lethal"]) or swept_hit
	return result


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if phase == "active":
		_attack_left = maxf(0.0, _attack_left - delta)
		if _attack_left <= TIME_EPSILON_SECONDS:
			next_cell = cell
			attack_cells = _all_firing_lanes(rules)
			attack_axis = _shot_direction(rules.enemy_target())
			phase = "attack_warning"
			phase_left = (Balance.PROJECTILE_HUNTER_WARNING_SECONDS + warning_bonus)
			return
		if _countdown(delta):
			if _move_mobile(rules):
				_steps += 1
			next_cell = _plan_mobile(rules, _steps % Balance.PROJECTILE_HUNTER_TURN_STEPS == 0)
			phase_left = movement_seconds(Balance.PROJECTILE_HUNTER_STEP_SECONDS)
	elif phase == "attack_warning":
		attack_axis = _shot_direction(rules.enemy_target())
		if _countdown(delta):
			_fire_projectile(rules)
			attack_cells.clear()
			phase = "active"
			_attack_left = attack_seconds(Balance.PROJECTILE_HUNTER_ATTACK_INTERVAL_SECONDS)
			phase_left = movement_seconds(Balance.PROJECTILE_HUNTER_STEP_SECONDS)
			next_cell = _plan_mobile(rules, true)


func _shot_direction(target: Vector2i) -> Vector2i:
	var difference: Vector2i = target - cell
	if absi(difference.x) >= absi(difference.y):
		return Vector2i(signi(difference.x), 0) if difference.x != 0 else heading
	return Vector2i(0, signi(difference.y))


func _muzzle(direction: Vector2i) -> Vector2i:
	var size: Vector2i = footprint_size_for_heading()
	if direction == Vector2i.RIGHT:
		return cell + Vector2i(size.x, 0)
	if direction == Vector2i.LEFT:
		return cell + Vector2i(-1, size.y - 1)
	if direction == Vector2i.DOWN:
		return cell + Vector2i(size.x - 1, size.y)
	return cell + Vector2i(0, -1)


func _all_firing_lanes(rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for direction: Vector2i in CARDINALS:
		var spot: Vector2i = _muzzle(direction)
		while rules.board.contains(spot):
			_append_unique(result, spot)
			spot += direction
	return result


func _fire_projectile(rules) -> void:
	if projectiles.size() >= Balance.PROJECTILE_MAX_COUNT:
		return
	var direction: Vector2i = _shot_direction(rules.enemy_target())
	var origin: Vector2i = _muzzle(direction)
	if rules.board.contains(origin):
		if rules.projectile_intercept.is_valid() and rules.enemy_contact_cells().has(origin) and rules.intercept_projectile(origin):
			return
		projectiles.append({"cell": origin, "direction": direction,
			"remaining": projectile_seconds(Balance.PROJECTILE_STEP_SECONDS)})


func _tick_projectiles(delta: float, rules) -> bool:
	var lethal: bool = false
	# Snake/depth state cannot change inside this projectile-only sweep.
	var contact: Array[Vector2i] = []
	if not projectiles.is_empty(): contact = rules.enemy_contact_cells()
	for index in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[index]
		if contact.has(projectile["cell"]):
			if rules.intercept_projectile(projectile["cell"]):
				projectiles.remove_at(index)
				continue
			lethal = true
		projectile["remaining"] = maxf(0.0, float(projectile["remaining"]) - delta)
		if float(projectile["remaining"]) > TIME_EPSILON_SECONDS:
			continue
		# One boundary advances one cell. Controller partitions against the
		# minimum projectile deadline; a hitch never skips an occupied cell.
		var target: Vector2i = projectile["cell"] + projectile["direction"]
		if not rules.board.contains(target):
			projectiles.remove_at(index)
			continue
		projectile["cell"] = target
		projectile["remaining"] = projectile_seconds(Balance.PROJECTILE_STEP_SECONDS)
		if contact.has(target):
			if rules.intercept_projectile(target): projectiles.remove_at(index)
			else: lethal = true
	return lethal


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.danger_cells()
	for projectile: Dictionary in projectiles:
		_append_unique(result, projectile["cell"])
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["projectile_step_seconds"] = projectile_seconds(Balance.PROJECTILE_STEP_SECONDS)
	result["attack_cells"] = attack_cells.duplicate()
	result["projectiles"] = projectiles.duplicate(true)
	var boundary: float = float(result["phase_left"])
	if phase == "active":
		boundary = minf(boundary, _attack_left)
	for projectile: Dictionary in projectiles:
		var remaining: float = float(projectile["remaining"])
		boundary = remaining if boundary <= 0.0 else minf(boundary, remaining)
		result["effect_cells"].append({"cell": projectile["cell"], "kind": "projectile",
			"phase": "active", "heading": projectile["direction"],
			"remaining": remaining, "duration": projectile_seconds(Balance.PROJECTILE_STEP_SECONDS)})
	result["phase_left"] = boundary
	return result
