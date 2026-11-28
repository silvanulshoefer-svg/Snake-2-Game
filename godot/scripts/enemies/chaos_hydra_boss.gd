class_name SnakeChaosHydraBoss
extends RefCounted
## Pure final-boss grid logic. Decorative necks never create collision cells.
## All major attacks belong to one coordinator and reserve their future hazards.

const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const Balance = preload("res://scripts/enemies/hydra_balance.gd")
const HAZARD_FOOD_RADIUS_SQUARED := 4
const NO_CELL: Vector2i = Vector2i(-1, -1)
const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const ROLES: Array[String] = ["destruction", "projectile", "summon"]
const EPSILON: float = Balance.TIME_EPSILON_SECONDS

var warning_bonus := 0.0
var extreme: bool = false # Enlarged geometry, shared by Schwer and Extrem.
var fast_profile: bool = false
var core_size: Vector2i = Vector2i(Balance.CORE_SIZE, Balance.CORE_SIZE)

func configure_difficulty(id: String) -> void:
	fast_profile = id == "extreme"
	extreme = Difficulty.enlarged(id)
	core_size = Balance.EXTREME_CORE_SIZE if extreme else Vector2i(Balance.CORE_SIZE, Balance.CORE_SIZE)
	body_size = core_size

func movement_seconds(seconds: float) -> float:
	return Difficulty.movement(seconds, fast_profile, true)

func attack_seconds(seconds: float) -> float:
	return Difficulty.attack(seconds, fast_profile)

func projectile_seconds(seconds: float) -> float:
	return Difficulty.projectile(seconds, fast_profile)

var enemy_id: String = "chaos_hydra"
var phase: String = "waiting"
var boss_phase: int = 1
var cell: Vector2i = NO_CELL
var next_cell: Vector2i = NO_CELL
var heading: Vector2i = Vector2i.DOWN
var body_size: Vector2i = Vector2i(Balance.CORE_SIZE, Balance.CORE_SIZE)
var core: Dictionary = {}
var previous_core: Dictionary = {}
var next_core: Dictionary = {}
var heads: Array[Dictionary] = []
var previous_heads: Array[Dictionary] = []
var next_heads: Array[Dictionary] = []
var attacks: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var summons: Array[Dictionary] = []
var external_reserved: Array[Vector2i] = []
var external_danger: Array[Vector2i] = []
var phase_left: float = 0.0
var time: float = 0.0
var ability_status: RefCounted = null
var projectile_time: float = 0.0
var _ability_independent_delta: float = -1.0
var _ability_gameplay_delta: float = -1.0
var round_elapsed_seconds: float = 0.0
var _fight_started: bool = false
var _player_step_seconds: float = 0.12
var _core_left: float = 0.0
var _head_left: Array[float] = []
var _spawn_left: float = 0.0
var _attack_left: float = Balance.FIRST_ATTACK_DELAY_SECONDS
var _head_cursor: int = 0
var _next_attack_id: int = 1
var _next_projectile_id: int = 1
var _next_summon_id: int = 1
var _phase_changed_at: float = 0.0
var _in_operation: bool = false
var _escape_budget_remaining: int = Balance.ESCAPE_FRAME_SEARCH_LIMIT
var _random := RandomNumberGenerator.new()


func _init(random_seed: int = -1) -> void:
	if random_seed < 0:
		_random.randomize()
	else:
		_random.seed = random_seed


func clear() -> void:
	phase = "waiting"
	boss_phase = 1
	cell = NO_CELL
	next_cell = NO_CELL
	heading = Vector2i.DOWN
	core.clear()
	previous_core.clear()
	next_core.clear()
	heads.clear()
	previous_heads.clear()
	next_heads.clear()
	attacks.clear()
	projectiles.clear()
	summons.clear()
	external_reserved.clear()
	external_danger.clear()
	phase_left = 0.0
	time = 0.0
	round_elapsed_seconds = 0.0
	_fight_started = false
	_core_left = movement_seconds(Balance.CORE_STEP_SECONDS[0])
	_head_left.assign([movement_seconds(Balance.HEAD_STEP_SECONDS[0]), movement_seconds(Balance.HEAD_STEP_SECONDS[0]), movement_seconds(Balance.HEAD_STEP_SECONDS[0])])
	_spawn_left = 0.0
	_attack_left = Balance.FIRST_ATTACK_DELAY_SECONDS
	_head_cursor = 0
	_next_attack_id = 1
	_next_projectile_id = 1
	_next_summon_id = 1
	_phase_changed_at = 0.0
	_in_operation = false
	_escape_budget_remaining = Balance.ESCAPE_FRAME_SEARCH_LIMIT


func start(rules) -> void:
	clear()
	_in_operation = true
	_try_spawn(rules)
	_in_operation = false
	_refresh_boundary()


func begin_fight(rules) -> bool:
	if _fight_started or phase == "finished":
		return false
	_in_operation = true
	_escape_budget_remaining = Balance.ESCAPE_FRAME_SEARCH_LIMIT
	_fight_started = true
	if not core.is_empty() and _spawn_is_safe(core, heads, rules):
		phase = "active"
		_plan_all_movement(rules)
	else:
		_forget_body()
		phase = "waiting"
		_spawn_left = Balance.SPAWN_RETRY_SECONDS
	_refresh_boundary()
	_in_operation = false
	return phase == "active"


func finish() -> void:
	phase = "finished"
	_fight_started = false
	attacks.clear()
	projectiles.clear()
	summons.clear()
	next_cell = cell
	next_core = core.duplicate(true)
	next_heads = heads.duplicate(true)
	phase_left = 0.0


func set_player_step_seconds(seconds: float) -> void:
	if is_finite(seconds) and seconds > EPSILON:
		_player_step_seconds = seconds


func set_round_elapsed_seconds(seconds: float) -> void:
	if not _fight_started or not is_finite(seconds) or seconds < 0.0:
		return
	round_elapsed_seconds = maxf(round_elapsed_seconds, seconds)
	var number: int = 3 if round_elapsed_seconds + EPSILON >= Balance.PHASE_THREE_ELAPSED_SECONDS else (
		2 if round_elapsed_seconds + EPSILON >= Balance.PHASE_TWO_ELAPSED_SECONDS else 1)
	if number != boss_phase:
		_core_left *= movement_seconds(Balance.CORE_STEP_SECONDS[number - 1]) / movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1])
		for index in range(_head_left.size()):
			_head_left[index] *= movement_seconds(Balance.HEAD_STEP_SECONDS[number - 1]) / movement_seconds(Balance.HEAD_STEP_SECONDS[boss_phase - 1])
		boss_phase = number
		_phase_changed_at = time
		_attack_left = minf(_attack_left, Balance.FIRST_ATTACK_DELAY_SECONDS)
	_refresh_boundary()


func advance_ability_time(actor_delta: float, independent_delta: float, rules,
        protected_contact: bool = false, gameplay_delta: float = -1.0) -> Dictionary:
	_ability_independent_delta = independent_delta
	_ability_gameplay_delta = gameplay_delta
	projectile_time += independent_delta
	var result: Dictionary = advance_time(actor_delta, rules, protected_contact)
	_ability_independent_delta = -1.0
	_ability_gameplay_delta = -1.0
	return result


func _independent_delta(delta: float) -> float:
	return _ability_independent_delta if _ability_independent_delta >= 0.0 else delta


func advance_time(delta: float, rules, protected_contact: bool = false) -> Dictionary:
	var result: Dictionary = {"lethal": false, "food_stolen": false}
	if not _fight_started or phase == "finished" or not is_finite(delta) or (delta <= 0.0 and _ability_independent_delta <= 0.0):
		return result
	# A later expiry must never erase contact already present at this boundary.
	if hits_snake(rules.enemy_contact_cells()):
		result["lethal"] = true
		if not protected_contact: return result
	_in_operation = true
	_escape_budget_remaining = Balance.ESCAPE_FRAME_SEARCH_LIMIT
	time += delta
	var slice_end: float = round_elapsed_seconds + (_ability_gameplay_delta if _ability_gameplay_delta >= 0.0 else delta)
	if phase == "waiting":
		_spawn_left = maxf(0.0, _spawn_left - delta)
		if _spawn_left <= EPSILON:
			_try_spawn(rules)
	elif phase == "spawn_warning":
		_spawn_left = maxf(0.0, _spawn_left - delta)
		if _spawn_left <= EPSILON:
			if _spawn_is_safe(core, heads, rules):
				phase = "active"
				_plan_all_movement(rules)
			else:
				_forget_body()
				phase = "waiting"
				_spawn_left = Balance.SPAWN_RETRY_SECONDS
	elif phase == "active":
		# Each call crosses at most one existing boundary for a moving unit.
		# Fresh warnings/shots retain their entire duration even after a hitch.
		result["lethal"] = _tick_projectiles(_independent_delta(delta), rules) or bool(result["lethal"])
		result["lethal"] = _tick_summons(_independent_delta(delta), rules) or bool(result["lethal"])
		if not bool(result["lethal"]) or protected_contact:
			_tick_attacks(delta, rules)
			if delta > 0.0: _tick_movement(delta, rules)
			result["lethal"] = hits_snake(rules.enemy_contact_cells()) or bool(result["lethal"])
		if not bool(result["lethal"]) or protected_contact:
			_attack_left = maxf(0.0, _attack_left - delta)
			if delta > 0.0 and _attack_left <= EPSILON:
				_coordinate_attack(rules)
	set_round_elapsed_seconds(slice_end)
	_refresh_boundary()
	_in_operation = false
	return result


func _part(anchor: Vector2i, size: Variant, direction: Vector2i = Vector2i.DOWN) -> Dictionary:
	var dimensions: Vector2i = size if size is Vector2i else Vector2i(int(size), int(size))
	return {"cell": anchor, "size": dimensions, "heading": direction,
		"previous_cell": anchor, "previous_heading": direction}


func _initial_heads(anchor: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(Balance.HEAD_COUNT):
		var part: Dictionary = _part(anchor + Balance.HEAD_OFFSETS[index], Balance.HEAD_SIZE)
		part["id"] = index + 1
		part["role"] = ROLES[index]
		result.append(part)
	return result


func _forget_body() -> void:
	cell = NO_CELL
	next_cell = NO_CELL
	core.clear()
	previous_core.clear()
	next_core.clear()
	heads.clear()
	previous_heads.clear()
	next_heads.clear()


func _try_spawn(rules) -> void:
	var candidates: Array[Dictionary] = []
	# Reject occupied complete silhouettes cheaply before constructing nested
	# part dictionaries or performing any bounded Snake-route search.
	var forbidden: Dictionary = {}
	for spot: Vector2i in rules.snake.cells + external_reserved:
		forbidden[spot] = true
	forbidden[rules.food] = true
	for y in range(rules.snake.head.y - Balance.SAFE_HEAD_DISTANCE, rules.snake.head.y + Balance.SAFE_HEAD_DISTANCE + 1):
		for x in range(rules.snake.head.x - Balance.SAFE_HEAD_DISTANCE, rules.snake.head.x + Balance.SAFE_HEAD_DISTANCE + 1):
			var spot := Vector2i(x, y)
			if _manhattan(spot, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE:
				forbidden[spot] = true
	for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
		forbidden[rules.snake.head + rules.snake.direction * distance] = true
	var offsets: Array[Vector2i] = _square(Vector2i.ZERO, core_size)
	var min_x: int = 0
	var min_y: int = 0
	var max_x: int = core_size.x
	var max_y: int = core_size.y
	for offset: Vector2i in Balance.HEAD_OFFSETS:
		_append_cells(offsets, _square(offset, Balance.HEAD_SIZE))
		min_x = mini(min_x, offset.x)
		min_y = mini(min_y, offset.y)
		max_x = maxi(max_x, offset.x + Balance.HEAD_SIZE)
		max_y = maxi(max_y, offset.y + Balance.HEAD_SIZE)
	for y in range(-min_y, rules.board.rows - max_y + 1):
		for x in range(-min_x, rules.board.columns - max_x + 1):
			var anchor := Vector2i(x, y)
			var available: bool = true
			for offset: Vector2i in offsets:
				if forbidden.has(anchor + offset):
					available = false
					break
			if available:
				var core_center_offset := Vector2i(floori(float(core_size.x) * 0.5),
					floori(float(core_size.y) * 0.5))
				candidates.append({"cell": anchor,
					"score": _manhattan(anchor + core_center_offset, rules.snake.head)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["score"]) > int(b["score"]))
	for index in range(mini(candidates.size(), Balance.SPAWN_SEARCH_ATTEMPTS)):
		var candidate: Dictionary = candidates[index]
		var proposed: Dictionary = _part(candidate["cell"], core_size)
		var proposed_heads: Array[Dictionary] = _initial_heads(candidate["cell"])
		if not _spawn_is_safe(proposed, proposed_heads, rules):
			continue
		core = proposed.duplicate(true)
		heads = proposed_heads.duplicate(true)
		previous_core = core.duplicate(true)
		next_core = core.duplicate(true)
		previous_heads = heads.duplicate(true)
		next_heads = heads.duplicate(true)
		cell = core["cell"]
		next_cell = cell
		phase = "spawn_warning" if _fight_started else "intro"
		_spawn_left = (Balance.SPAWN_WARNING_SECONDS + warning_bonus) if _fight_started else 0.0
		return
	_forget_body()
	phase = "waiting"
	_spawn_left = Balance.SPAWN_RETRY_SECONDS


func _spawn_is_safe(proposed_core: Dictionary, proposed_heads: Array[Dictionary], rules, check_escape: bool = true) -> bool:
	if not _geometry_is_valid(proposed_core, proposed_heads, rules):
		return false
	var occupied: Array[Vector2i] = _geometry_cells(proposed_core, proposed_heads)
	for spot: Vector2i in occupied:
		if rules.snake.cells.has(spot) or external_reserved.has(spot) or spot == rules.food:
			return false
		if _manhattan(spot, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE:
			return false
		for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
			if spot == rules.snake.head + rules.snake.direction * distance:
				return false
	return not check_escape or _has_escape_with(occupied, rules, Balance.ESCAPE_MIN_STEPS)


func _geometry_is_valid(proposed_core: Dictionary, proposed_heads: Array[Dictionary], rules) -> bool:
	if proposed_core.is_empty() or proposed_heads.size() != Balance.HEAD_COUNT:
		return false
	var parts: Array[Dictionary] = [proposed_core]
	parts.append_array(proposed_heads)
	var seen: Dictionary = {}
	for index in range(parts.size()):
		var expected: Vector2i = core_size if index == 0 else Vector2i(Balance.HEAD_SIZE, Balance.HEAD_SIZE)
		if parts[index]["cell"] == NO_CELL:
			return false
		for spot: Vector2i in _square(parts[index]["cell"], expected):
			if not rules.board.contains(spot) or seen.has(spot):
				return false
			seen[spot] = true
		if index > 0:
			var ideal: Vector2i = proposed_core["cell"] + Balance.HEAD_OFFSETS[index - 1]
			if _manhattan(ideal, parts[index]["cell"]) > Balance.HEAD_WANDER_RADIUS:
				return false
	return true


func _plan_all_movement(rules) -> void:
	_core_left = movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1])
	for index in range(Balance.HEAD_COUNT):
		_head_left[index] = movement_seconds(Balance.HEAD_STEP_SECONDS[boss_phase - 1])
	_plan_core_step(rules)
	for index in range(Balance.HEAD_COUNT):
		_plan_head_step(index, rules)


func _tick_movement(delta: float, rules) -> void:
	if ability_status != null: delta *= float(ability_status.movement.get(ability_status.key_for(self), 1.0))
	_core_left = maxf(0.0, _core_left - delta)
	for index in range(_head_left.size()):
		_head_left[index] = maxf(0.0, _head_left[index] - delta)
	if _core_left <= EPSILON:
		if _geometry_is_valid(next_core, heads, rules) and _movement_clear(next_core, heads, rules):
			previous_core = core.duplicate(true)
			core = next_core.duplicate(true)
			cell = core["cell"]
			heading = core["heading"]
		_core_left = movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1])
		_plan_core_step(rules)
	for index in range(Balance.HEAD_COUNT):
		if _head_left[index] > EPSILON:
			continue
		var proposed: Array[Dictionary] = heads.duplicate(true)
		proposed[index] = next_heads[index].duplicate(true)
		if _geometry_is_valid(core, proposed, rules) and _movement_clear(core, proposed, rules):
			previous_heads[index] = heads[index].duplicate(true)
			heads[index] = next_heads[index].duplicate(true)
		_head_left[index] = movement_seconds(Balance.HEAD_STEP_SECONDS[boss_phase - 1])
		_plan_head_step(index, rules)


func _movement_clear(proposed_core: Dictionary, proposed_heads: Array[Dictionary], rules) -> bool:
	if not extreme: return true
	for spot in _geometry_cells(proposed_core, proposed_heads):
		if spot in rules.snake.cells or spot in external_reserved: return false
	return true


func _plan_core_step(rules) -> void:
	next_core = core.duplicate(true)
	next_cell = cell
	if core.is_empty():
		return
	var choices: Array[Vector2i] = CARDINALS.duplicate()
	choices.sort_custom(func(a: Vector2i, b: Vector2i): return _manhattan(cell + a + Vector2i(2, 2), rules.snake.head) < _manhattan(cell + b + Vector2i(2, 2), rules.snake.head))
	for direction: Vector2i in choices:
		var proposed: Dictionary = _part(cell + direction, core_size, direction)
		proposed["previous_cell"] = cell
		proposed["previous_heading"] = core["heading"]
		if not _geometry_is_valid(proposed, heads, rules) or not _geometry_is_valid(proposed, next_heads, rules):
			continue
		if not _safe_new_hazard(_geometry_cells(proposed, next_heads), rules):
			continue
		next_core = proposed
		next_cell = proposed["cell"]
		return


func _plan_head_step(index: int, rules) -> void:
	next_heads[index] = heads[index].duplicate(true)
	# The projectile head is a fixed emitter for the whole warned volley. Its
	# other two heads remain independently mobile during this charge and shot.
	if index == 1 and _head_is_busy(2):
		return
	var current: Vector2i = heads[index]["cell"]
	var ideal: Vector2i = core["cell"] + Balance.HEAD_OFFSETS[index]
	var choices: Array[Vector2i] = CARDINALS.duplicate()
	# Each head follows its own clock and remains near its own neck attachment.
	choices.sort_custom(func(a: Vector2i, b: Vector2i): return (
		_manhattan(current + a + Vector2i.ONE, rules.snake.head) + _manhattan(current + a, ideal) * 2) < (
		_manhattan(current + b + Vector2i.ONE, rules.snake.head) + _manhattan(current + b, ideal) * 2))
	for direction: Vector2i in choices:
		var proposed_heads: Array[Dictionary] = next_heads.duplicate(true)
		var proposed: Dictionary = heads[index].duplicate(true)
		proposed["cell"] = current + direction
		proposed["heading"] = direction
		proposed["previous_cell"] = current
		proposed["previous_heading"] = heads[index]["heading"]
		proposed_heads[index] = proposed
		if not _geometry_is_valid(core, proposed_heads, rules) or not _geometry_is_valid(next_core, proposed_heads, rules):
			continue
		if not _safe_new_hazard(_geometry_cells(next_core, proposed_heads), rules):
			continue
		next_heads[index] = proposed
		return


func _coordinate_attack(rules) -> bool:
	_attack_left = Balance.ATTACK_RETRY_SECONDS
	if attacks.size() >= Balance.MAJOR_ATTACK_LIMITS[boss_phase - 1]:
		return false
	for unused in range(Balance.HEAD_COUNT):
		var head_id: int = _head_cursor + 1
		_head_cursor = (_head_cursor + 1) % Balance.HEAD_COUNT
		if _head_is_busy(head_id):
			continue
		var planned: bool = false
		match head_id:
			1: planned = _plan_area(rules)
			2: planned = _plan_projectile(rules)
			3: planned = _plan_summon(rules)
		if planned:
			_attack_left = attack_seconds(Balance.ATTACK_INTERVAL_SECONDS[boss_phase - 1])
			return true
	return false


func _head_is_busy(head_id: int) -> bool:
	for attack: Dictionary in attacks:
		if int(attack["head_id"]) == head_id:
			return true
	return false


func _can_plan_head(head_id: int) -> bool:
	return phase == "active" and heads.size() == Balance.HEAD_COUNT and not _head_is_busy(head_id) and attacks.size() < Balance.MAJOR_ATTACK_LIMITS[boss_phase - 1]


func _plan_area(rules) -> bool:
	if not _can_plan_head(1):
		return false
	var radius: int = Balance.AREA_RADIUS[boss_phase - 1]
	for attempt in range(Balance.ATTACK_PLACEMENT_ATTEMPTS):
		var center: Vector2i = rules.snake.head + rules.snake.direction * 4 + Vector2i(
			_random.randi_range(-Balance.AREA_TARGET_RADIUS, Balance.AREA_TARGET_RADIUS),
			_random.randi_range(-Balance.AREA_TARGET_RADIUS, Balance.AREA_TARGET_RADIUS))
		var proposed: Array[Vector2i] = []
		var pattern: int = _next_attack_id % 3
		for offset in range(-radius, radius + 1):
			_append_cell(proposed, center + Vector2i(offset, 0))
			if pattern != 1:
				_append_cell(proposed, center + Vector2i(0, offset))
		if pattern == 2:
			_append_cell(proposed, center + Vector2i(1, 1))
			_append_cell(proposed, center + Vector2i(-1, 1))
		if not _attack_cells_available(proposed, rules) or not _safe_new_hazard(proposed, rules, -1, false,
				Balance.AREA_WARNING_SECONDS[boss_phase - 1] + Balance.AREA_ACTIVE_SECONDS[boss_phase - 1]):
			continue
		_add_attack("hydra_area", 1, proposed, Balance.AREA_WARNING_SECONDS[boss_phase - 1], Balance.AREA_ACTIVE_SECONDS[boss_phase - 1])
		return true
	return false


func _plan_projectile(rules) -> bool:
	if not _can_plan_head(2) or projectiles.size() >= Balance.PROJECTILE_MAX_COUNT:
		return false
	var head: Dictionary = heads[1]
	var center: Vector2i = head["cell"] + Vector2i.ONE
	var aim: Vector2 = Vector2(rules.snake.head - center)
	if aim.length_squared() <= EPSILON:
		return false
	var path: Array[Vector2i] = _projectile_ray(center, rules.snake.head, rules)
	# The muzzle is the first ray cell outside the head's actual 2x2 hull.
	var own: Array[Vector2i] = _square(head["cell"], Balance.HEAD_SIZE)
	while not path.is_empty() and own.has(path[0]):
		path.pop_front()
	if path.is_empty() or rules.snake.cells.has(path[0]) or not _attack_cells_available(path, rules, true):
		return false
	var count: int = mini(Balance.PROJECTILE_VOLLEY_COUNTS[boss_phase - 1], Balance.PROJECTILE_MAX_COUNT - projectiles.size())
	var duration: float = path.size() * projectile_seconds(Balance.PROJECTILE_STEP_SECONDS[boss_phase - 1]) + (count - 1) * Balance.PROJECTILE_VOLLEY_SECONDS[boss_phase - 1]
	if not _safe_new_hazard(path, rules, -1, true, duration + Balance.PROJECTILE_WARNING_SECONDS[boss_phase - 1]):
		return false
	var attack: Dictionary = _add_attack("hydra_projectile", 2, path, Balance.PROJECTILE_WARNING_SECONDS[boss_phase - 1], duration)
	attack["origin"] = center
	attack["axis"] = aim.normalized()
	attack["path"] = path.duplicate()
	attack["shots_left"] = count
	attack["volley_left"] = 0.0
	attack["volley_seconds"] = Balance.PROJECTILE_VOLLEY_SECONDS[boss_phase - 1]
	attack["projectile_seconds"] = projectile_seconds(Balance.PROJECTILE_STEP_SECONDS[boss_phase - 1])
	next_heads[1] = heads[1].duplicate(true)
	return true


func _projectile_ray(origin: Vector2i, target: Vector2i, rules) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var difference: Vector2i = target - origin
	var scale: int = maxi(absi(difference.x), absi(difference.y))
	if scale == 0:
		return result
	var direction: Vector2 = Vector2(difference) / float(scale)
	for step in range(1, maxi(rules.board.columns, rules.board.rows) * 2 + 1):
		var position: Vector2 = Vector2(origin) + direction * float(step)
		var spot := Vector2i(roundi(position.x), roundi(position.y))
		if not rules.board.contains(spot):
			break
		_append_cell(result, spot)
	return result


func unit_size() -> Vector2i:
	return Vector2i.ONE * (3 if fast_profile else 2)

func unit_cells(unit: Dictionary, next: bool = false) -> Array[Vector2i]:
	return Difficulty.cells(unit.get("next_cell" if next else "cell", NO_CELL), unit_size())

func _summon_footprints(anchors: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for at: Vector2i in anchors: _append_cells(result, Difficulty.cells(at, unit_size()))
	return result

func _plan_summon(rules) -> bool:
	if not _can_plan_head(3):
		return false
	var count: int = mini(Balance.SUMMON_COUNTS[boss_phase - 1], Balance.SUMMON_MAX_COUNT - summons.size() - _warned_summon_count())
	if count <= 0:
		return false
	var creatures: Array[Vector2i] = []
	var blocks: Array[Vector2i] = []
	var desired_blocks: int = mini(Balance.BLOCK_COUNTS[boss_phase - 1], Balance.BLOCK_MAX_CELLS - _block_cell_count())
	for attempt in range(Balance.ATTACK_PLACEMENT_ATTEMPTS * 2):
		if creatures.size() >= count and blocks.size() >= desired_blocks:
			break
		var spot := Vector2i(_random.randi_range(0, rules.board.columns - 1), _random.randi_range(0, rules.board.rows - 1))
		if _manhattan(spot, rules.snake.head) < Balance.SUMMON_SPAWN_DISTANCE:
			continue
		var proposed: Array[Vector2i] = _summon_footprints(creatures)
		_append_cells(proposed, blocks)
		var extra: Array[Vector2i] = []
		if creatures.size() < count: extra = Difficulty.cells(spot, unit_size())
		else: extra.append(spot)
		var overlapping: bool = false
		for at in extra:
			if at in proposed: overlapping = true
		if overlapping or not _attack_cells_available(extra, rules): continue
		_append_cells(proposed, extra)
		if not _safe_new_hazard(proposed, rules, -1, false,
				Balance.SUMMON_WARNING_SECONDS[boss_phase - 1] + Balance.SUMMON_LIFETIME_SECONDS):
			continue
		if creatures.size() < count:
			creatures.append(spot)
		else:
			blocks.append(spot)
	if creatures.is_empty():
		return false
	var reserved: Array[Vector2i] = _summon_footprints(creatures)
	_append_cells(reserved, blocks)
	var attack: Dictionary = _add_attack("hydra_summon", 3, reserved, Balance.SUMMON_WARNING_SECONDS[boss_phase - 1], Balance.SUMMON_LIFETIME_SECONDS)
	attack["spawn_cells"] = creatures.duplicate()
	attack["blocks"] = blocks.duplicate()
	attack["block_left"] = Balance.BLOCK_ACTIVE_SECONDS
	attack["summon_seconds"] = Difficulty.movement(Balance.SUMMON_STEP_SECONDS[boss_phase - 1], fast_profile)
	return true


func _warned_summon_count() -> int:
	var result: int = 0
	for attack: Dictionary in attacks:
		if attack["kind"] == "hydra_summon" and attack["phase"] == "warning":
			result += attack.get("spawn_cells", []).size()
	return result


func _block_cell_count() -> int:
	var result: int = 0
	for attack: Dictionary in attacks:
		result += attack.get("blocks", []).size()
	return result


func _add_attack(kind: String, head_id: int, proposed: Array[Vector2i], warning: float, duration: float) -> Dictionary:
	warning += warning_bonus
	var attack: Dictionary = {"id": _next_attack_id, "kind": kind, "head_id": head_id,
		"phase": "warning", "remaining": warning, "duration": duration,
		"warning_duration": warning, "cells": proposed.duplicate(), "future_cells": proposed.duplicate(),
		"origin": heads[head_id - 1]["cell"] + Vector2i.ONE, "axis": Vector2.ZERO, "blocks": []}
	attacks.append(attack)
	_next_attack_id += 1
	return attack


func _attack_cells_available(proposed: Array[Vector2i], rules, allow_snake_on_future_path: bool = false) -> bool:
	var own: Array[Vector2i] = _geometry_cells(core, heads)
	_append_cells(own, _geometry_cells(next_core, next_heads))
	var future: Array[Vector2i] = _attack_future_cells()
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or external_reserved.has(spot) or spot == rules.food:
			return false
		if not allow_snake_on_future_path and rules.snake.cells.has(spot):
			return false
		if own.has(spot) or future.has(spot):
			return false
	var combined: Array[Vector2i] = future.duplicate()
	_append_cells(combined, proposed)
	return combined.size() <= Balance.MAX_ATTACK_RESERVED_CELLS


func _tick_attacks(delta: float, rules) -> void:
	for index in range(attacks.size() - 1, -1, -1):
		var attack: Dictionary = attacks[index]
		if attack["phase"] == "warning":
			attack["remaining"] = maxf(0.0, float(attack["remaining"]) - delta)
			if float(attack["remaining"]) > EPSILON:
				continue
			if not _activate_attack(attack, rules):
				attacks.remove_at(index)
			continue
		attack["remaining"] = maxf(0.0, float(attack["remaining"]) - _independent_delta(delta))
		match String(attack["kind"]):
			"hydra_projectile":
				attack["volley_left"] = maxf(0.0, float(attack.get("volley_left", 0.0)) - delta)
				if delta > 0.0 and int(attack.get("shots_left", 0)) > 0 and float(attack["volley_left"]) <= EPSILON:
					_fire_projectile(attack, rules)
				if int(attack.get("shots_left", 0)) == 0 and not _group_has_projectiles(int(attack["id"])):
					attacks.remove_at(index)
			"hydra_summon":
				attack["block_left"] = maxf(0.0, float(attack.get("block_left", 0.0)) - _independent_delta(delta))
				if float(attack["block_left"]) <= EPSILON:
					attack["blocks"] = []
				if not _group_has_summons(int(attack["id"])):
					attacks.remove_at(index)
			_:
				if float(attack["remaining"]) <= EPSILON:
					attacks.remove_at(index)


func _activate_attack(attack: Dictionary, rules) -> bool:
	var proposed: Array[Vector2i] = []
	proposed.assign(attack["future_cells"])
	var is_projectile: bool = attack["kind"] == "hydra_projectile"
	if not _safe_new_hazard(proposed, rules, int(attack["id"]), is_projectile):
		return false
	if attack.kind == "hydra_summon":
		for anchor: Vector2i in attack.get("spawn_cells", []):
			if not _summon_target_available(anchor, -1, rules): return false
	if not is_projectile and _active_attack_cells().size() + proposed.size() > Balance.MAX_ATTACK_DANGER_CELLS:
		return false
	attack["phase"] = "active"
	attack["remaining"] = float(attack["duration"])
	if is_projectile:
		return _fire_projectile(attack, rules)
	if attack["kind"] == "hydra_summon":
		for spot: Vector2i in attack.get("spawn_cells", []):
			if summons.size() >= Balance.SUMMON_MAX_COUNT:
				break
			var creature: Dictionary = {"id": _next_summon_id, "group_id": int(attack["id"]),
				"cell": spot, "previous_cell": spot, "next_cell": spot, "heading": Vector2i.DOWN,
				"phase": "active", "size": unit_size(), "remaining": Balance.SUMMON_LIFETIME_SECONDS,
				"duration": Balance.SUMMON_LIFETIME_SECONDS, "move_seconds": float(attack["summon_seconds"]),
				"move_left": float(attack["summon_seconds"])}
			summons.append(creature)
			_next_summon_id += 1
			creature["next_cell"] = _plan_summon_step(creature, rules)
	return true


func _fire_projectile(attack: Dictionary, rules) -> bool:
	if int(attack.get("shots_left", 0)) <= 0:
		return true
	var path: Array[Vector2i] = []
	path.assign(attack.get("path", []))
	# A volley cannot materialize under any player segment or bypass a new trap.
	if path.is_empty() or projectiles.size() >= Balance.PROJECTILE_MAX_COUNT or rules.snake.cells.has(path[0]) or not _safe_new_hazard(path, rules, int(attack["id"]), true):
		attack["shots_left"] = 0
		return false
	var shot_seconds: float = float(attack["projectile_seconds"])
	var first_heading: Vector2i = path[1] - path[0] if path.size() > 1 else Vector2i(signi(roundi(Vector2(attack["axis"]).x)), signi(roundi(Vector2(attack["axis"]).y)))
	projectiles.append({"id": _next_projectile_id, "group_id": int(attack["id"]),
		"cell": path[0], "previous_cell": path[0], "next_cell": path[1] if path.size() > 1 else NO_CELL,
		"heading": first_heading, "axis": attack["axis"], "path": path, "path_index": 0,
		"phase": "active", "remaining": shot_seconds, "duration": shot_seconds,
		"move_seconds": shot_seconds, "move_left": shot_seconds})
	_next_projectile_id += 1
	attack["shots_left"] = int(attack["shots_left"]) - 1
	attack["volley_left"] = float(attack["volley_seconds"])
	return true


func _tick_projectiles(delta: float, rules) -> bool:
	var lethal: bool = false
	for index in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[index]
		shot["remaining"] = maxf(0.0, float(shot["remaining"]) - delta)
		shot["move_left"] = shot["remaining"]
		if float(shot["remaining"]) > EPSILON:
			continue
		var next_index: int = int(shot["path_index"]) + 1
		if next_index >= shot["path"].size():
			projectiles.remove_at(index)
			continue
		var target: Vector2i = shot["path"][next_index]
		shot["previous_cell"] = shot["cell"]
		shot["heading"] = target - Vector2i(shot["cell"])
		shot["cell"] = target
		shot["path_index"] = next_index
		shot["next_cell"] = shot["path"][next_index + 1] if next_index + 1 < shot["path"].size() else NO_CELL
		shot["remaining"] = float(shot["duration"])
		shot["move_left"] = shot["remaining"]
		if rules.enemy_contact_cells().has(target):
			if rules.intercept_projectile(target): projectiles.remove_at(index)
			else: lethal = true
	return lethal


func _tick_summons(delta: float, rules) -> bool:
	var lethal: bool = false
	for index in range(summons.size() - 1, -1, -1):
		var creature: Dictionary = summons[index]
		var elapsed: float = delta
		if ability_status != null:
			var flags: Dictionary = ability_status.flags(self, false, int(creature["id"]))
			if bool(flags["ability_frozen"]) or bool(flags["ability_stunned"]): elapsed = 0.0
		creature["time"] = float(creature.get("time", time - delta)) + elapsed
		if elapsed <= 0.0: continue
		creature["remaining"] = maxf(0.0, float(creature["remaining"]) - elapsed)
		if float(creature["remaining"]) <= EPSILON:
			summons.remove_at(index)
			continue
		creature["move_left"] = maxf(0.0, float(creature["move_left"]) - elapsed)
		if float(creature["move_left"]) > EPSILON:
			continue
		var target: Vector2i = creature["next_cell"]
		var old: Vector2i = creature["cell"]
		if _manhattan(old, target) == 1 and _summon_target_available(target, int(creature["id"]), rules, true):
			creature["previous_cell"] = old
			creature["cell"] = target
			creature["heading"] = target - old
			for at in unit_cells(creature):
				if rules.enemy_contact_cells().has(at): lethal = true
		creature["move_left"] = float(creature["move_seconds"])
		creature["next_cell"] = _plan_summon_step(creature, rules)
	return lethal


func _plan_summon_step(creature: Dictionary, rules) -> Vector2i:
	var current: Vector2i = creature["cell"]
	var choices: Array[Vector2i] = CARDINALS.duplicate()
	choices.sort_custom(func(a: Vector2i, b: Vector2i): return _manhattan(current + a, rules.snake.head) < _manhattan(current + b, rules.snake.head))
	for direction: Vector2i in choices:
		var target: Vector2i = current + direction
		if not _summon_target_available(target, int(creature["id"]), rules):
			continue
		if not _safe_new_hazard(Difficulty.cells(target, unit_size()), rules):
			continue
		return target
	return current


func _summon_target_available(target: Vector2i, own_id: int, rules, allow_snake: bool = false) -> bool:
	var body := _geometry_cells(core, heads)
	var planned := _geometry_cells(next_core, next_heads)
	for at: Vector2i in Difficulty.cells(target, unit_size()):
		if not rules.board.contains(at) or external_reserved.has(at) or at == rules.food: return false
		if not allow_snake and rules.snake.cells.has(at): return false
		if at in body or at in planned: return false
		for other: Dictionary in summons:
			if int(other["id"]) != own_id and (at in unit_cells(other) or at in unit_cells(other, true)): return false
		for attack: Dictionary in attacks:
			if attack["kind"] != "hydra_summon" and attack["future_cells"].has(at): return false
			if attack.get("blocks", []).has(at): return false
	return true


func _group_has_projectiles(group_id: int) -> bool:
	for shot: Dictionary in projectiles:
		if int(shot["group_id"]) == group_id:
			return true
	return false


func _group_has_summons(group_id: int) -> bool:
	for creature: Dictionary in summons:
		if int(creature["group_id"]) == group_id:
			return true
	return false


func _safe_new_hazard(proposed: Array[Vector2i], rules, own_attack_id: int = -1,
		allow_snake_on_future_path: bool = false, proposed_lifetime: float = 0.0) -> bool:
	var hazards: Array[Vector2i] = _geometry_cells(core, heads)
	_append_cells(hazards, _geometry_cells(next_core, next_heads))
	_append_cells(hazards, _attack_future_cells(own_attack_id))
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
		if not allow_snake_on_future_path and rules.snake.cells.has(spot):
			return false
		_append_cell(hazards, spot)
	var horizon_seconds: float = maxf(movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1]), proposed_lifetime)
	for attack: Dictionary in attacks:
		var life: float = float(attack["remaining"])
		if attack["phase"] == "warning":
			life += float(attack["duration"])
		horizon_seconds = maxf(horizon_seconds, life)
	for creature: Dictionary in summons:
		horizon_seconds = maxf(horizon_seconds, float(creature["remaining"]))
	for shot: Dictionary in projectiles:
		horizon_seconds = maxf(horizon_seconds, float(shot["remaining"]) +
			(shot["path"].size() - int(shot["path_index"]) - 1) * float(shot["duration"]))
	var steps: int = maxi(Balance.ESCAPE_MIN_STEPS, ceili(horizon_seconds / _player_step_seconds))
	return _has_escape_with(hazards, rules, steps)


func _has_escape_with(hazards: Array[Vector2i], rules, steps: int) -> bool:
	if rules.snake.cells.is_empty():
		return false
	var blocked: Dictionary = {}
	for spot: Vector2i in hazards + external_danger + external_reserved:
		blocked[spot] = true
	var limit: int = mini(Balance.ESCAPE_SEARCH_LIMIT, _escape_budget_remaining) if _in_operation else Balance.ESCAPE_SEARCH_LIMIT
	if limit <= 0:
		return false
	var budget: Array[int] = [limit]
	var result: bool = _search_escape(rules.snake.cells, rules.snake.direction, steps, blocked,
		rules.food, false, rules, budget, rules.queued_turns(), 0)
	if _in_operation:
		_escape_budget_remaining -= limit - budget[0]
	return result


func _search_escape(body: Array[Vector2i], direction: Vector2i, steps: int,
		hazards: Dictionary, food: Vector2i, ate: bool, rules, budget: Array[int],
		planned: Array[Vector2i], step_index: int) -> bool:
	if steps <= 0:
		return true
	budget[0] -= 1
	if budget[0] <= 0:
		return false
	var choices: Array[Vector2i] = [direction, Vector2i(-direction.y, direction.x), Vector2i(direction.y, -direction.x)]
	if step_index < planned.size():
		choices.assign([planned[step_index]])
	for next_direction: Vector2i in choices:
		var target: Vector2i = body[0] + next_direction
		if not rules.board.contains(target) or hazards.has(target):
			continue
		var growing: bool = not ate and target == food
		var occupied: Array[Vector2i] = body.duplicate()
		if not growing:
			occupied.pop_back()
		if occupied.has(target):
			continue
		occupied.push_front(target)
		if _search_escape(occupied, next_direction, steps - 1, hazards, food,
				ate or growing, rules, budget, planned, step_index + 1):
			return true
	return false


func _attack_future_cells(own_attack_id: int = -1) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for attack: Dictionary in attacks:
		if int(attack["id"]) == own_attack_id:
			continue
		if attack["phase"] == "warning" or attack["kind"] == "hydra_area":
			_append_cells(result, attack["future_cells"])
		elif attack["kind"] == "hydra_projectile" and int(attack.get("shots_left", 0)) > 0:
			_append_cells(result, attack["future_cells"])
		elif attack["kind"] == "hydra_summon":
			_append_cells(result, attack.get("blocks", []))
	for shot: Dictionary in projectiles:
		for index in range(int(shot["path_index"]), shot["path"].size()):
			_append_cell(result, shot["path"][index])
	for creature: Dictionary in summons:
		_append_cells(result, unit_cells(creature))
		_append_cells(result, unit_cells(creature, true))
	return result


func _active_attack_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for attack: Dictionary in attacks:
		if attack["phase"] != "active":
			continue
		if attack["kind"] == "hydra_area":
			_append_cells(result, attack["cells"])
		elif attack["kind"] == "hydra_summon":
			_append_cells(result, attack.get("blocks", []))
	for shot: Dictionary in projectiles:
		_append_cell(result, shot["cell"])
	for creature: Dictionary in summons:
		_append_cells(result, unit_cells(creature))
	return result


func _square(anchor: Vector2i, size: Variant) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if anchor == NO_CELL:
		return result
	var dimensions: Vector2i = size if size is Vector2i else Vector2i(int(size), int(size))
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			result.append(anchor + Vector2i(x, y))
	return result


func _geometry_cells(proposed_core: Dictionary, proposed_heads: Array[Dictionary]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if proposed_core.is_empty():
		return result
	_append_cells(result, _square(proposed_core["cell"], core_size))
	for part: Dictionary in proposed_heads:
		_append_cells(result, _square(part["cell"], Balance.HEAD_SIZE))
	return result


func body_cells_at(anchor: Vector2i, _heading_override: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	if anchor == NO_CELL:
		return []
	if anchor == next_cell and next_cell != cell:
		return _geometry_cells(next_core, next_heads)
	var result: Array[Vector2i] = _geometry_cells(core, heads)
	if anchor != cell:
		for index in range(result.size()):
			result[index] += anchor - cell
	return result


func body_is_lethal() -> bool:
	return phase == "active" and not core.is_empty()


func warning_cells() -> Array[Vector2i]:
	return _warnings_from_body(_geometry_cells(core, heads), _geometry_cells(next_core, next_heads))


func _warnings_from_body(occupied: Array[Vector2i], upcoming: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase in ["intro", "spawn_warning"]:
		result.assign(occupied)
	elif phase == "active":
		for spot: Vector2i in upcoming:
			if not occupied.has(spot):
				_append_cell(result, spot)
	if phase != "active":
		return result
	for attack: Dictionary in attacks:
		if attack["phase"] == "warning" or (attack["kind"] == "hydra_projectile" and int(attack.get("shots_left", 0)) > 0):
			_append_cells(result, attack["future_cells"])
	for shot: Dictionary in projectiles:
		for index in range(int(shot["path_index"]) + 1, shot["path"].size()):
			_append_cell(result, shot["path"][index])
	for creature: Dictionary in summons:
		if creature["next_cell"] != creature["cell"]:
			_append_cells(result, unit_cells(creature, true))
	return result


func danger_cells() -> Array[Vector2i]:
	if phase != "active": return []
	return _dangers_from_body(_geometry_cells(core, heads))


func _dangers_from_body(body: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if body_is_lethal():
		result.assign(body)
	if phase == "active":
		_append_cells(result, _active_attack_cells())
	return result


func reserved_cells() -> Array[Vector2i]:
	if phase == "finished":
		return []
	var result: Array[Vector2i] = _geometry_cells(core, heads)
	_append_cells(result, _geometry_cells(next_core, next_heads))
	_append_cells(result, _attack_future_cells())
	return result


func hits_snake(cells: Array[Vector2i]) -> bool:
	if phase != "active" or cells.is_empty(): return false
	if body_is_lethal():
		var core_bounds := Rect2i(core.cell, core_size)
		for spot in cells:
			if core_bounds.has_point(spot): return true
		for head in heads:
			var bounds := Rect2i(head.cell, Vector2i.ONE * Balance.HEAD_SIZE)
			for spot in cells:
				if bounds.has_point(spot): return true
	for spot in _active_attack_cells():
		if cells.has(spot):
			return true
	return false


func status_at(_head: Vector2i) -> Dictionary:
	return {"frost": false, "web": false}


func _refresh_boundary() -> void:
	var boundary: float = INF
	if phase in ["waiting", "spawn_warning"]:
		boundary = maxf(EPSILON, _spawn_left)
	elif phase == "active":
		boundary = minf(maxf(EPSILON, _core_left), maxf(EPSILON, _attack_left))
		for remaining: float in _head_left:
			boundary = minf(boundary, maxf(EPSILON, remaining))
		for attack: Dictionary in attacks:
			if attack["phase"] == "warning" or attack["kind"] == "hydra_area":
				boundary = minf(boundary, maxf(EPSILON, float(attack["remaining"])))
			if attack["phase"] == "active" and attack["kind"] == "hydra_projectile" and int(attack.get("shots_left", 0)) > 0:
				boundary = minf(boundary, maxf(EPSILON, float(attack["volley_left"])))
			if attack["phase"] == "active" and attack["kind"] == "hydra_summon" and not attack.get("blocks", []).is_empty():
				boundary = minf(boundary, maxf(EPSILON, float(attack["block_left"])))
		for shot: Dictionary in projectiles:
			boundary = minf(boundary, maxf(EPSILON, float(shot["remaining"])))
		for creature: Dictionary in summons:
			boundary = minf(boundary, maxf(EPSILON, minf(float(creature["remaining"]), float(creature["move_left"])) ))
		if boss_phase < 3:
			var next_phase_at: float = Balance.PHASE_TWO_ELAPSED_SECONDS if boss_phase == 1 else Balance.PHASE_THREE_ELAPSED_SECONDS
			boundary = minf(boundary, maxf(EPSILON, next_phase_at - round_elapsed_seconds))
	phase_left = boundary if is_finite(boundary) else 0.0


func snapshot() -> Dictionary:
	var displayed_heads: Array[Dictionary] = heads.duplicate(true)
	var effects: Array[Dictionary] = []
	var blocks: Array[Dictionary] = []
	for index in range(displayed_heads.size()):
		displayed_heads[index]["move_seconds"] = movement_seconds(Balance.HEAD_STEP_SECONDS[boss_phase - 1])
		displayed_heads[index]["move_progress"] = clampf(1.0 - _head_left[index] / movement_seconds(Balance.HEAD_STEP_SECONDS[boss_phase - 1]), 0.0, 1.0)
		displayed_heads[index]["attack_phase"] = "idle"
		displayed_heads[index]["attack_kind"] = ""
		displayed_heads[index]["charge_progress"] = 0.0
	for attack: Dictionary in attacks:
		var index: int = int(attack["head_id"]) - 1
		if index >= 0 and index < displayed_heads.size():
			displayed_heads[index]["attack_phase"] = attack["phase"]
			displayed_heads[index]["attack_kind"] = attack["kind"]
			displayed_heads[index]["charge_progress"] = clampf(1.0 - float(attack["remaining"]) / float(attack["warning_duration"]), 0.0, 1.0) if attack["phase"] == "warning" else 1.0
		if attack["phase"] == "warning":
			for spot: Vector2i in attack["future_cells"]:
				var kind: String = "hydra_block" if attack.get("blocks", []).has(spot) else String(attack["kind"])
				effects.append(_effect(spot, kind, "warning", attack))
		elif attack["kind"] == "hydra_area":
			for spot: Vector2i in attack["cells"]:
				effects.append(_effect(spot, "hydra_area", "active", attack))
		if attack["phase"] == "active" and attack["kind"] == "hydra_projectile" and int(attack.get("shots_left", 0)) > 0:
			for spot: Vector2i in attack["future_cells"]:
				effects.append(_effect(spot, "hydra_projectile", "warning", attack))
		if not attack.get("blocks", []).is_empty():
			blocks.append({"id": attack["id"], "head_id": 3, "kind": "hydra_block", "phase": attack["phase"],
				"cells": attack["blocks"].duplicate(), "remaining": attack["remaining"] if attack["phase"] == "warning" else attack["block_left"],
				"duration": Balance.BLOCK_ACTIVE_SECONDS, "warning_duration": attack["warning_duration"]})
			if attack["phase"] == "active":
				for spot: Vector2i in attack["blocks"]:
					var effect: Dictionary = _effect(spot, "hydra_block", "active", attack)
					effect["remaining"] = attack["block_left"]
					effect["duration"] = Balance.BLOCK_ACTIVE_SECONDS
					effects.append(effect)
	var displayed_shots: Array[Dictionary] = projectiles.duplicate(true)
	for shot: Dictionary in displayed_shots:
		shot["move_progress"] = clampf(1.0 - float(shot["remaining"]) / float(shot["duration"]), 0.0, 1.0)
		effects.append({"cell": shot["cell"], "kind": "hydra_projectile", "phase": "active", "heading": shot["heading"],
			"remaining": shot["remaining"], "duration": shot["duration"], "id": shot["id"], "axis": shot["axis"]})
		for path_index in range(int(shot["path_index"]) + 1, shot["path"].size()):
			effects.append({"cell": shot["path"][path_index], "kind": "hydra_projectile", "phase": "warning", "heading": shot["heading"],
				"remaining": shot["remaining"], "duration": shot["duration"], "id": shot["id"], "axis": shot["axis"]})
	var displayed_summons: Array[Dictionary] = summons.duplicate(true)
	for creature: Dictionary in displayed_summons:
		creature["size"] = unit_size()
		creature["body_cells"] = unit_cells(creature)
		creature["next_body_cells"] = unit_cells(creature, true)
		creature["move_progress"] = clampf(1.0 - float(creature["move_left"]) / float(creature["move_seconds"]), 0.0, 1.0)
		effects.append({"cell": creature["cell"], "kind": "hydra_summon", "phase": "active", "heading": creature["heading"],
			"remaining": creature["remaining"], "duration": creature["duration"], "id": creature["id"]})
		if creature["next_cell"] != creature["cell"]:
			effects.append({"cell": creature["next_cell"], "kind": "hydra_summon", "phase": "warning", "heading": creature["next_cell"] - creature["cell"],
				"remaining": creature["move_left"], "duration": creature["move_seconds"], "id": creature["id"]})
	var necks: Array[Dictionary] = []
	if not core.is_empty():
		for part: Dictionary in heads:
			necks.append({"head_id": part["id"], "from": Vector2(core["cell"]) + Vector2(core_size) * 0.5,
				"to": Vector2(part["cell"]) + Vector2.ONE, "lethal": false})
	var body := _geometry_cells(core, heads)
	var upcoming := _geometry_cells(next_core, next_heads)
	return {"extreme": extreme, "core_size": core_size, "head_size": Vector2i(Balance.HEAD_SIZE, Balance.HEAD_SIZE), "body_size": body_size, "enemy_id": enemy_id, "phase": phase, "boss_phase": boss_phase, "phase_left": phase_left,
		"cell": cell, "next_cell": next_cell, "heading": heading, "next_heading": next_cell - cell if next_cell != cell else heading,
		"core": core.duplicate(true), "previous_core": previous_core.duplicate(true), "next_core": next_core.duplicate(true),
		"heads": displayed_heads, "previous_heads": previous_heads.duplicate(true), "next_heads": next_heads.duplicate(true),
		"decorative_necks": necks, "body_lethal": body_is_lethal(), "body_cells": body,
		"body_cells_union": body.duplicate(), "next_body_cells": upcoming,
		"footprint_size": body_size, "attacks": attacks.duplicate(true), "projectiles": displayed_shots, "summons": displayed_summons,
		"blocks": blocks, "effect_cells": effects, "warning_cells": _warnings_from_body(body, upcoming), "danger_cells": _dangers_from_body(body),
		"time": time, "round_elapsed_seconds": round_elapsed_seconds, "phase_changed_at": _phase_changed_at,
		"move_seconds": movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1]), "step_seconds": movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1]),
		"move_progress": clampf(1.0 - _core_left / movement_seconds(Balance.CORE_STEP_SECONDS[boss_phase - 1]), 0.0, 1.0),
		"major_attack_limit": Balance.MAJOR_ATTACK_LIMITS[boss_phase - 1], "attack_head_cursor": _head_cursor + 1,
		"teleport_target": NO_CELL, "attack_axis": heading}


func _effect(spot: Vector2i, kind: String, effect_phase: String, attack: Dictionary) -> Dictionary:
	return {"cell": spot, "kind": kind, "phase": effect_phase, "head_id": attack["head_id"],
		"id": attack["id"], "remaining": attack["remaining"], "duration": attack["duration"],
		"warning_duration": attack["warning_duration"], "origin": attack["origin"], "axis": attack["axis"]}


func _append_cell(target: Array[Vector2i], spot: Vector2i) -> void:
	if not target.has(spot):
		target.append(spot)


func _append_cells(target: Array[Vector2i], source: Array) -> void:
	for spot: Vector2i in source:
		_append_cell(target, spot)


func _manhattan(first: Vector2i, second: Vector2i) -> int:
	return absi(first.x - second.x) + absi(first.y - second.y)


func black_hole_pull(rules) -> void:
	if phase != "active" or core.is_empty(): return
	# The normal core planner pursues the head and validates connected parts.
	_core_left = maxf(EPSILON, _core_left - 0.075)
	_refresh_boundary()
