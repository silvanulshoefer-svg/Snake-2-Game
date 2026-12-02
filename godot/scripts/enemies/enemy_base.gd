class_name SnakeEnemyBase
extends RefCounted
## Read-only consumer of SnakeRules. Lifecycle, fair placement and grid helpers.
## Each tick crosses at most one phase/movement boundary so warnings remain visible.

const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const NO_CELL: Vector2i = Vector2i(-1, -1)
const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const TIME_EPSILON_SECONDS: float = 0.000000001

var enemy_id: String = ""
var phase: String = "waiting"
var cell: Vector2i = NO_CELL
var next_cell: Vector2i = NO_CELL
var heading: Vector2i = Vector2i.RIGHT
## Dimensions while facing RIGHT/LEFT. Long actors rotate the rectangle vertically.
var body_size: Vector2i = Vector2i.ONE
var external_reserved: Array[Vector2i] = []
var external_danger: Array[Vector2i] = []
var phase_left: float = 0.0
var time: float = 0.0
var _random := RandomNumberGenerator.new()
var _last_spawn: Vector2i = NO_CELL
var _board_size: Vector2i = Vector2i.ZERO
var _ability_actor_delta: float = -1.0
var _ability_independent_delta: float = -1.0
var ability_status: RefCounted = null
var ability_defeated: bool = false
var projectile_time: float = 0.0
var warning_bonus := 0.0
var extreme: bool = false # Enlarged geometry, shared by Schwer and Extrem.
var fast_profile: bool = false
var difficulty_id: String = "" # Empty until the director configures a tier.
var _normal_body_size: Vector2i = Vector2i.ZERO


func configure_difficulty(id: String) -> void:
	if _normal_body_size == Vector2i.ZERO: _normal_body_size = body_size
	difficulty_id = id
	fast_profile = id == "extreme"
	extreme = Difficulty.enlarged(id)
	body_size = Difficulty.normal_size(_normal_body_size) if extreme else _normal_body_size
	if extreme and enemy_id == "thief": body_size = Vector2i.ONE
	if fast_profile and enemy_id == "mine": body_size += Vector2i(2, 2)


func movement_seconds(seconds: float) -> float:
	return Difficulty.actor_step(enemy_id, seconds, fast_profile)


func attack_seconds(seconds: float) -> float:
	return Difficulty.attack(seconds, fast_profile)


func projectile_seconds(seconds: float) -> float:
	if enemy_id == "frost": return Difficulty.snowball_step(seconds, fast_profile)
	return Difficulty.projectile(seconds, fast_profile)

func unit_size() -> Vector2i:
	return Vector2i.ONE * (3 if fast_profile else 2)

func unit_cells(unit: Dictionary, next: bool = false) -> Array[Vector2i]:
	return Difficulty.cells(unit.get("next_cell" if next else "cell", NO_CELL), unit_size())


func _init(random_seed: int = -1) -> void:
	if random_seed < 0:
		_random.randomize()
	else:
		_random.seed = random_seed


func start(rules) -> void:
	ability_defeated = false
	projectile_time = 0.0
	_board_size = Vector2i(rules.board.columns, rules.board.rows)
	phase = "waiting"
	cell = NO_CELL
	next_cell = NO_CELL
	heading = Vector2i.RIGHT
	phase_left = 0.0
	time = 0.0
	_last_spawn = NO_CELL
	_try_spawn(rules)


func advance_time(delta: float, rules) -> Dictionary:
	var result: Dictionary = {"lethal": false, "food_stolen": false}
	if not is_finite(delta) or delta <= 0.0:
		return result
	var actor_delta: float = _actor_delta(delta)
	time += actor_delta
	if actor_delta <= 0.0 and phase != "explosion":
		result["lethal"] = hits_snake(rules.enemy_contact_cells())
		return result
	if phase == "explosion": actor_delta = _independent_delta(delta)
	match phase:
		"waiting", "cooldown":
			if _countdown(actor_delta):
				_try_spawn(rules)
		"warning":
			if _countdown(actor_delta):
				# A snake can enter the telegraph during its warning. Never turn an
				# occupied or immediately approaching cell into a surprise hazard.
				if _spawn_is_safe(cell, rules):
					_activate(rules)
				else:
					_hide("waiting", Balance.SPAWN_RETRY_SECONDS)
		"active", "countdown", "explosion":
			_active_tick(actor_delta, rules, result)
	result["lethal"] = hits_snake(rules.enemy_contact_cells())
	return result


func advance_ability_time(actor_delta: float, independent_delta: float, rules) -> Dictionary:
	_ability_actor_delta = 0.0 if ability_defeated else actor_delta
	_ability_independent_delta = independent_delta
	projectile_time += independent_delta
	var result: Dictionary = advance_time(maxf(actor_delta, independent_delta), rules)
	_ability_actor_delta = -1.0
	_ability_independent_delta = -1.0
	return result


func _actor_delta(delta: float) -> float:
	return _ability_actor_delta if _ability_actor_delta >= 0.0 else delta


func _independent_delta(delta: float) -> float:
	return _ability_independent_delta if _ability_independent_delta >= 0.0 else delta


func _unit_delta(unit: Dictionary, delta: float) -> float:
	var result: float = delta
	if ability_status != null:
		# The independent delta is already scaled by slow motion. Child units
		# only add their own freeze/stun, never another slow multiplier.
		var flags: Dictionary = ability_status.flags(self, false, int(unit["id"]))
		if bool(flags["ability_frozen"]) or bool(flags["ability_stunned"]): result = 0.0
	result *= float(ability_status.movement.get(ability_status.key_for(self, int(unit["id"])), 1.0)) if ability_status != null else 1.0
	unit["time"] = float(unit.get("time", time)) + result
	return result


func snapshot() -> Dictionary:
	return {"enemy_id": enemy_id, "phase": phase, "cell": cell, "next_cell": next_cell,
		"extreme": extreme, "body_size": footprint_size_for_heading(),
		"heading": heading, "next_heading": _heading_for_target(next_cell),
		"body_cells": body_cells_at(cell),
		"next_body_cells": body_cells_at(next_cell, _heading_for_target(next_cell)),
		"footprint_size": footprint_size_for_heading(), "phase_left": phase_left, "time": time,
		"warning_cells": warning_cells(), "danger_cells": danger_cells()}


func footprint_size_for_heading(direction: Vector2i = Vector2i.ZERO) -> Vector2i:
	var facing: Vector2i = heading if direction == Vector2i.ZERO else direction
	return Vector2i(body_size.y, body_size.x) if facing.y != 0 else body_size


func body_cells_at(anchor: Vector2i, heading_override: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if anchor == NO_CELL:
		return result
	var size: Vector2i = footprint_size_for_heading(heading_override)
	for y in range(size.y):
		for x in range(size.x):
			result.append(anchor + Vector2i(x, y))
	return result


func _heading_for_target(target: Vector2i) -> Vector2i:
	return target - cell if target != NO_CELL and _manhattan(cell, target) == 1 else heading


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if cell == NO_CELL:
		return result
	result.assign(_spawn_area(cell))
	for spot: Vector2i in body_cells_at(next_cell, _heading_for_target(next_cell)):
		if not result.has(spot):
			result.append(spot)
	return result


func warning_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase == "warning":
		result.assign(_spawn_area(cell))
	elif phase == "active" and next_cell != NO_CELL and next_cell != cell:
		result.assign(body_cells_at(next_cell, _heading_for_target(next_cell)))
	return result


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase == "active" and cell != NO_CELL:
		result.assign(body_cells_at(cell))
	return result


func hits_snake(cells: Array[Vector2i]) -> bool:
	for danger: Vector2i in danger_cells():
		if cells.has(danger):
			return true
	return false


func _try_spawn(rules) -> void:
	var candidates := _spawn_candidates(rules)
	if candidates.is_empty():
		_hide("waiting", Balance.SPAWN_RETRY_SECONDS)
		return
	cell = candidates[_random.randi_range(0, candidates.size() - 1)]
	_last_spawn = cell
	next_cell = cell
	phase = "warning"
	phase_left = Balance.SPAWN_WARNING_SECONDS + warning_bonus
	_after_spawn(rules)


func _spawn_candidates(rules) -> Array[Vector2i]:
	return _placement_candidates(rules, body_cells_at(Vector2i.ZERO), _last_spawn)


## Translate the footprint once. A blocked tile excludes exactly the anchors
## which would place a body (or a clipped blast margin) over that tile.
func _placement_candidates(rules, offsets: Array[Vector2i], excluded: Vector2i, extra_blocked: Array[Vector2i] = [],
		border: int = 0, blast_margin: int = 0) -> Array[Vector2i]:
	var board_size := Vector2i(rules.board.columns, rules.board.rows)
	var first := Vector2i.ONE * border
	var end := board_size - first
	for offset in offsets:
		first = first.max(Vector2i.ONE * border - offset)
		end = end.min(board_size - Vector2i.ONE * border - offset)
	var candidates: Array[Vector2i] = []
	if offsets.is_empty() or first.x >= end.x or first.y >= end.y: return candidates
	if blast_margin > 0:
		offsets.clear()
		for y in range(-blast_margin, body_size.y + blast_margin):
			for x in range(-blast_margin, body_size.x + blast_margin):
				offsets.append(Vector2i(x, y))
	var blocked: Array[Vector2i] = rules.snake.cells.duplicate()
	blocked.append(rules.food)
	blocked.append_array(external_reserved)
	blocked.append_array(extra_blocked)
	var head: Vector2i = rules.snake.head
	var clearance := Balance.SAFE_HEAD_DISTANCE - 1
	for dy in range(-clearance, clearance + 1):
		var width := clearance - absi(dy)
		for dx in range(-width, width + 1):
			blocked.append(head + Vector2i(dx, dy))
	for step in range(1, Balance.SAFE_FORWARD_CELLS + 1):
		blocked.append(head + rules.snake.direction * step)
	var unavailable := PackedByteArray()
	unavailable.resize(board_size.x * board_size.y)
	var bounds := Rect2i(first, end - first)
	for spot in blocked:
		if not rules.board.contains(spot): continue
		for offset in offsets:
			var anchor := spot - offset
			if bounds.has_point(anchor): unavailable[anchor.y * board_size.x + anchor.x] = 1
	if bounds.has_point(excluded): unavailable[excluded.y * board_size.x + excluded.x] = 1
	for y in range(first.y, end.y):
		for x in range(first.x, end.x):
			if unavailable[y * board_size.x + x] == 0: candidates.append(Vector2i(x, y))
	return candidates


func _spawn_is_safe(candidate: Vector2i, rules) -> bool:
	# The whole body must fit, even if an attack footprint is clipped at an edge.
	for spot: Vector2i in body_cells_at(candidate):
		if not rules.board.contains(spot):
			return false
	var area: Array[Vector2i] = _spawn_area(candidate)
	if area.is_empty():
		return false
	for spot: Vector2i in area:
		if not rules.board.contains(spot) or rules.snake.cells.has(spot) or spot == rules.food or external_reserved.has(spot):
			return false
		if _manhattan(spot, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE:
			return false
		for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
			if spot == rules.snake.head + rules.snake.direction * distance:
				return false
	return true


func _spawn_area(candidate: Vector2i) -> Array[Vector2i]:
	return body_cells_at(candidate)


func _after_spawn(_rules) -> void:
	pass


func _activate(_rules) -> void:
	phase = "active"
	phase_left = 0.0


func _active_tick(_delta: float, _rules, _result: Dictionary) -> void:
	pass


func _hide(next_phase: String, delay: float) -> void:
	phase = next_phase
	phase_left = delay
	cell = NO_CELL
	next_cell = NO_CELL


func _countdown(delta: float) -> bool:
	if ability_status != null and ((phase == "active" and enemy_id != "rammer") or phase == "charging"): delta *= float(ability_status.movement.get(ability_status.key_for(self), 1.0))
	phase_left = maxf(0.0, phase_left - delta)
	# Fractional frame partitions must not add a complete frame for arithmetic
	# dust at an exact phase boundary. Real positive durations remain intact.
	if phase_left <= TIME_EPSILON_SECONDS:
		phase_left = 0.0
	return phase_left == 0.0


func _can_move(target: Vector2i, rules, allow_head: bool = true,
		target_heading: Vector2i = Vector2i.ZERO) -> bool:
	if target == NO_CELL:
		return false
	var direction: Vector2i = _heading_for_target(target) if target_heading == Vector2i.ZERO else target_heading
	for spot: Vector2i in body_cells_at(target, direction):
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
		# Native membership avoids a GDScript/property lookup per segment.
		# Start after the head only when that exact contact is allowed.
		if rules.snake.cells.find(spot,1 if allow_head else 0) >= 0:
			return false
	return true


func _move_planned(rules, allow_head: bool = true) -> void:
	# next_cell was visible for the whole preceding movement interval. Body
	# segments that entered it meanwhile cause a wait, never an unannounced hop.
	if next_cell != NO_CELL and _manhattan(cell, next_cell) == 1 and _can_move(next_cell, rules, allow_head):
		heading = next_cell - cell
		cell = next_cell


func _plan_towards(target: Vector2i, rules, allow_head: bool = true) -> Vector2i:
	var difference: Vector2i = target - cell
	var preferred: Array[Vector2i] = []
	if absi(difference.x) >= absi(difference.y):
		if difference.x != 0:
			preferred.append(Vector2i(signi(difference.x), 0))
		if difference.y != 0:
			preferred.append(Vector2i(0, signi(difference.y)))
	else:
		if difference.y != 0:
			preferred.append(Vector2i(0, signi(difference.y)))
		if difference.x != 0:
			preferred.append(Vector2i(signi(difference.x), 0))
	for direction: Vector2i in preferred:
		var candidate: Vector2i = cell + direction
		if _can_move(candidate, rules, allow_head):
			return candidate
	return cell


func _manhattan(first: Vector2i, second: Vector2i) -> int:
	return absi(first.x - second.x) + absi(first.y - second.y)
