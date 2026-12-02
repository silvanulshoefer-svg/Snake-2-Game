class_name SnakeMachineWormBoss
extends RefCounted
## A seven-part 4x4 creature following its actual one-cell head history.
## Pure grid logic: the controller owns intro, pause, round clock and death UI.

const Balance = preload("res://scripts/enemies/boss_balance.gd")
const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const Navigation = preload("res://scripts/enemies/worm_navigation.gd")
const NO_CELL: Vector2i = Vector2i(-1, -1)
const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const EPSILON: float = Balance.TIME_EPSILON_SECONDS

var warning_bonus := 0.0
var extreme: bool = false # Enlarged geometry, shared by Schwer and Extrem.
var fast_profile: bool = false
var segment_count: int = Balance.SEGMENT_COUNT

func configure_difficulty(id: String) -> void:
	fast_profile = id == "extreme"
	extreme = Difficulty.enlarged(id)

func movement_seconds(seconds: float) -> float:
	return Difficulty.movement(seconds, fast_profile, true)

func attack_seconds(seconds: float) -> float:
	return Difficulty.attack(seconds, fast_profile)

var enemy_id: String = "machine_worm"
var phase: String = "waiting"
var boss_phase: int = 1
var cell: Vector2i = NO_CELL
var next_cell: Vector2i = NO_CELL
var heading: Vector2i = Vector2i.RIGHT
var body_size: Vector2i = Vector2i.ONE * Balance.SEGMENT_SIZE
var phase_left: float = 0.0
var time: float = 0.0
var ability_status: RefCounted = null
var projectile_time: float = 0.0
var _ability_independent_delta: float = -1.0
var _ability_gameplay_delta: float = -1.0
var round_elapsed_seconds: float = 0.0
var head_path: Array[Vector2i] = []
var segments: Array[Dictionary] = []
var previous_segments: Array[Dictionary] = []
var next_segments: Array[Dictionary] = []
var attacks: Array[Dictionary] = []
var external_reserved: Array[Vector2i] = []
var external_danger: Array[Vector2i] = []
var _next_head_path: Array[Vector2i] = []
var _random := RandomNumberGenerator.new()
var _player_step_seconds: float = 0.12
var _move_seconds: float = Balance.PHASE_ONE_STEP_SECONDS
var _move_left: float = 0.0
var _spawn_left: float = 0.0
var _laser_left: float = attack_seconds(Balance.LASER_PHASE_TWO_INTERVAL_SECONDS)
var _block_left: float = attack_seconds(Balance.BLOCK_INTERVAL_SECONDS)
var _next_attack_id: int = 1
var _fight_started: bool = false
var _phase_changed_at: float = 0.0
var _route: Array[Vector2i] = []
var _route_target: Vector2i = NO_CELL
var _recent_heads: Array[Vector2i] = []
var _failed_steps: int = 0
var _dead_end := NO_CELL
var _avoid_dead_end_until := 0.0
var _last_progress_round_seconds: float = 0.0
var _retreat_left: float = 0.0
var _recovery_count: int = 0
var _navigation_expanded: int = 0
var _navigation_block := ""
var _escape_seen: Dictionary = {}
# Anti-stuck head turn ("Kopfdreher"): the collision cells stay in place while
# the end artwork turns; afterwards the former tail leads.
var _head_turn_left: float = 0.0
var _head_turn_count: int = 0
var _moves_since_turn: int = 1000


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
	heading = Vector2i.RIGHT
	head_path.clear()
	_next_head_path.clear()
	segments.clear()
	previous_segments.clear()
	next_segments.clear()
	attacks.clear()
	external_reserved.clear()
	external_danger.clear()
	phase_left = 0.0
	time = 0.0
	round_elapsed_seconds = 0.0
	_move_seconds = _duration_for_phase(1)
	_move_left = 0.0
	_spawn_left = 0.0
	_laser_left = attack_seconds(Balance.LASER_PHASE_TWO_INTERVAL_SECONDS)
	_block_left = attack_seconds(Balance.BLOCK_INTERVAL_SECONDS)
	_next_attack_id = 1
	_fight_started = false
	_phase_changed_at = 0.0
	_route.clear()
	_route_target = NO_CELL
	_recent_heads.clear()
	_failed_steps = 0
	_dead_end = NO_CELL
	_avoid_dead_end_until = 0.0
	_last_progress_round_seconds = 0.0
	_navigation_block = ""
	_retreat_left = 0.0
	_recovery_count = 0
	_navigation_expanded = 0
	_escape_seen.clear()
	_head_turn_left = 0.0
	_head_turn_count = 0
	_moves_since_turn = 1000


func start(rules) -> void:
	clear()
	_try_spawn(rules)
	_refresh_boundary()


func begin_fight(rules) -> bool:
	if _fight_started or phase == "finished":
		return false
	_fight_started = true
	round_elapsed_seconds = 0.0
	boss_phase = 1
	_move_seconds = _duration_for_phase(1)
	if not head_path.is_empty() and _spawn_path_is_safe(head_path, rules):
		phase = "active"
		_move_left = _move_seconds
		_last_progress_round_seconds = round_elapsed_seconds
		_plan_step(rules)
	else:
		_forget_body()
		phase = "waiting"
		_spawn_left = Balance.SPAWN_RETRY_SECONDS
	_refresh_boundary()
	return phase == "active"


func finish() -> void:
	phase = "finished"
	attacks.clear()
	next_cell = cell
	next_segments = segments.duplicate(true)
	_next_head_path = head_path.duplicate()
	phase_left = 0.0
	_fight_started = false
	_route.clear()
	_retreat_left = 0.0
	_head_turn_left = 0.0


func set_player_step_seconds(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= EPSILON:
		return
	_player_step_seconds = seconds
	_set_move_duration(_duration_for_phase(boss_phase))


func set_round_elapsed_seconds(seconds: float) -> void:
	if not _fight_started or not is_finite(seconds) or seconds < 0.0:
		return
	round_elapsed_seconds = maxf(round_elapsed_seconds, seconds)
	var next_phase: int = 3 if round_elapsed_seconds + EPSILON >= Balance.PHASE_THREE_ELAPSED_SECONDS else (
		2 if round_elapsed_seconds + EPSILON >= Balance.PHASE_TWO_ELAPSED_SECONDS else 1)
	if next_phase != boss_phase:
		boss_phase = next_phase
		_phase_changed_at = time
		_set_move_duration(_duration_for_phase(boss_phase))
		_laser_left = minf(_laser_left, Balance.FIRST_LASER_DELAY_SECONDS)
		if boss_phase == 3:
			_block_left = minf(_block_left, Balance.FIRST_BLOCK_DELAY_SECONDS)
	_refresh_boundary()


func _duration_for_phase(number: int) -> float:
	if number == 1:
		return movement_seconds(maxf(Balance.PHASE_ONE_STEP_SECONDS, _player_step_seconds * Balance.PHASE_ONE_PLAYER_STEP_FACTOR))
	return movement_seconds(Balance.PHASE_TWO_STEP_SECONDS if number == 2 else Balance.PHASE_THREE_STEP_SECONDS)


func _set_move_duration(duration: float) -> void:
	if _move_seconds > EPSILON and _move_left > 0.0:
		_move_left *= duration / _move_seconds
	_move_seconds = duration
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
	if not is_finite(delta) or (delta <= 0.0 and _ability_independent_delta <= 0.0) or not _fight_started or phase == "finished":
		return result
	# Existing contact wins over a later movement or expiry, including body tips.
	if hits_snake(rules.enemy_contact_cells()):
		result["lethal"] = true
		if not protected_contact: return result
	time += delta
	var slice_end: float = round_elapsed_seconds + (_ability_gameplay_delta if _ability_gameplay_delta >= 0.0 else delta)
	if phase == "retreating":
		_retreat_left = maxf(0.0, _retreat_left - delta)
		if _retreat_left <= EPSILON:
			_forget_body()
			phase = "waiting"
			_spawn_left = Balance.SPAWN_RETRY_SECONDS
	elif phase == "waiting":
		_spawn_left = maxf(0.0, _spawn_left - delta)
		if _spawn_left <= EPSILON:
			_try_spawn(rules)
	elif phase == "spawn_warning":
		_spawn_left = maxf(0.0, _spawn_left - delta)
		if _spawn_left <= EPSILON:
			if _spawn_path_is_safe(head_path, rules):
				phase = "active"
				_move_left = _move_seconds
				_last_progress_round_seconds = slice_end
				_failed_steps = 0
				_plan_step(rules)
			else:
				_forget_body()
				phase = "waiting"
				_spawn_left = Balance.SPAWN_RETRY_SECONDS
	elif phase == "active":
		_tick_attacks(delta, rules)
		var movement_factor: float = float(ability_status.movement.get(ability_status.key_for(self), 1.0)) if ability_status != null else 1.0
		if _head_turn_left > 0.0:
			# The turn only animates the ends; collision cells never move here.
			_head_turn_left = maxf(0.0, _head_turn_left - delta * movement_factor)
			if delta > 0.0 and _head_turn_left <= EPSILON:
				_head_turn_left = 0.0
				_plan_step(rules)
				_move_left = _move_seconds
		else:
			_move_left = maxf(0.0, _move_left - delta * movement_factor)
		if _head_turn_left <= 0.0 and delta > 0.0 and _move_left <= EPSILON:
			if not _commit_step(rules):
				_failed_steps += 1
				_route.clear()
			if hits_snake(rules.enemy_contact_cells()) and not protected_contact:
				result["lethal"] = true
				set_round_elapsed_seconds(slice_end)
				_refresh_boundary()
				return result
			_plan_step(rules)
			_move_left = _move_seconds
			# Anti-stuck escalation with explicit triggers: repeated rejected
			# arrivals or a back-and-forth loop. A failed attempt is retried on
			# the next movement interval, so the mechanism is never latched off.
			if _head_turn_left <= 0.0 and (_failed_steps >= Balance.STUCK_FAILED_STEPS
					or (_moves_since_turn >= Balance.HEAD_TURN_COOLDOWN_STEPS and _is_oscillating())):
				_try_head_turn(rules)
		if phase == "active" and delta > 0.0:
			_tick_attack_planning(delta, rules)
	# The interval ending at a phase boundary still uses the previous phase's
	# speed. Only its unspent fraction is rescaled for the phase starting now.
	set_round_elapsed_seconds(slice_end)
	_refresh_boundary()
	result["lethal"] = bool(result["lethal"]) or hits_snake(rules.enemy_contact_cells())
	return result


func _forget_body() -> void:
	cell = NO_CELL
	next_cell = NO_CELL
	head_path.clear()
	_next_head_path.clear()
	segments.clear()
	previous_segments.clear()
	next_segments.clear()
	_route.clear()
	_recent_heads.clear()
	_route_target = NO_CELL


func _try_spawn(rules) -> void:
	# Try straight strips before looking for a folded spawn.
	# Test every complete strip cheaply before bounded complete escape searches.
	var candidates: Array[Dictionary] = []
	var path_length: int = (segment_count - 1) * Balance.SEGMENT_PATH_SPACING + 1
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
	for y in range(maxi(0, rules.board.rows - Balance.SEGMENT_SIZE + 1)):
		for x in range(maxi(0, rules.board.columns - path_length - Balance.SEGMENT_SIZE + 2)):
			var available: bool = true
			for row in range(y, y + Balance.SEGMENT_SIZE):
				for column in range(x, x + path_length + Balance.SEGMENT_SIZE - 1):
					if forbidden.has(Vector2i(column, row)):
						available = false
						break
				if not available:
					break
			if not available:
				continue
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT]:
				var head := Vector2i(x + path_length - 1, y) if direction == Vector2i.RIGHT else Vector2i(x, y)
				candidates.append({"head": head, "heading": direction,
					"score": _manhattan(head + Vector2i.ONE, rules.snake.head)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["score"]) > int(b["score"]))
	for attempt in range(mini(Balance.SPAWN_SEARCH_ATTEMPTS, candidates.size())):
		var selected: Dictionary = candidates[attempt]
		var proposed: Array[Vector2i] = []
		for index in range(path_length):
			proposed.append(selected["head"] - selected["heading"] * index)
		if _accept_spawn(proposed, rules): return
	# A folded starting pose can fit on either side of a long player snake.
	if _try_folded_spawn(path_length, forbidden, rules): return
	_forget_body()
	phase = "waiting"
	_spawn_left = Balance.SPAWN_RETRY_SECONDS


func _accept_spawn(proposed: Array[Vector2i], rules) -> bool:
	if not _spawn_path_is_safe(proposed, rules): return false
	head_path = proposed.duplicate()
	heading = proposed[0] - proposed[1]
	segments = _segments_for_path(head_path)
	previous_segments = segments.duplicate(true)
	next_segments = segments.duplicate(true)
	_next_head_path = head_path.duplicate()
	_recent_heads.assign([head_path[0]])
	_route.clear()
	_failed_steps = 0
	cell = head_path[0]
	next_cell = cell
	phase = "spawn_warning" if _fight_started else "intro"
	_spawn_left = (Balance.SPAWN_WARNING_SECONDS + warning_bonus) if _fight_started else 0.0
	return true


func _try_folded_spawn(length: int, forbidden: Dictionary, rules) -> bool:
	var blocked := {}
	for spot: Vector2i in forbidden:
		for dy in range(body_size.y):
			for dx in range(body_size.x): blocked[spot - Vector2i(dx, dy)] = true
	var bend := Balance.SEGMENT_PATH_SPACING * 2
	@warning_ignore("integer_division")
	var leg := (length - 1 - bend) / 2
	var attempts := 0
	for transpose in [false, true]:
		var offsets: Array[Vector2i] = [Vector2i.ZERO]
		for i in range(1, length):
			var move := Vector2i.RIGHT if i <= leg else (Vector2i.DOWN if i <= leg + bend else Vector2i.LEFT)
			offsets.append(offsets[-1] + (Vector2i(move.y, move.x) if transpose else move))
		var extent := Vector2i(bend, leg) if transpose else Vector2i(leg, bend)
		for y in range(rules.board.rows - extent.y - body_size.y + 1):
			for x in range(rules.board.columns - extent.x - body_size.x + 1):
				var anchor := Vector2i(x, y)
				var free := true
				for index in range(0, length, Balance.SEGMENT_PATH_SPACING):
					if blocked.has(anchor + offsets[index]):
						free = false
						break
				if not free: continue
				var path: Array[Vector2i] = []
				for offset in offsets: path.append(anchor + offset)
				if _accept_spawn(path, rules): return true
				attempts += 1
				if attempts >= Balance.SPAWN_SEARCH_ATTEMPTS: return false
	return false


func _spawn_path_is_safe(proposed: Array[Vector2i], rules, check_escape: bool = true) -> bool:
	if not _path_geometry_is_valid(proposed, rules):
		return false
	var occupied: Array[Vector2i] = _cells_for_segments(_segments_for_path(proposed))
	for spot: Vector2i in occupied:
		if rules.snake.cells.has(spot) or spot == rules.food or external_reserved.has(spot):
			return false
		if _manhattan(spot, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE:
			return false
		for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
			if spot == rules.snake.head + rules.snake.direction * distance:
				return false
	return not check_escape or _has_escape_with(occupied, rules, Balance.ESCAPE_MIN_STEPS)


func _segments_for_path(path: Array[Vector2i]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if path.size() < (segment_count - 1) * Balance.SEGMENT_PATH_SPACING + 1:
		return result
	for index in range(segment_count):
		var path_index: int = index * Balance.SEGMENT_PATH_SPACING
		var direction: Vector2i = path[path_index] - path[path_index + 1] if path_index + 1 < path.size() else path[path_index - 1] - path[path_index]
		var old: Dictionary = segments[index] if index < segments.size() else {}
		result.append({"cell": path[path_index], "heading": direction,
			"previous_cell": old.get("cell", path[path_index]),
			"previous_heading": old.get("heading", direction), "index": index, "size": body_size})
	return result


func _path_geometry_is_valid(path: Array[Vector2i], rules) -> bool:
	return Navigation.geometry_is_valid(path, rules.board.columns, rules.board.rows, segment_count)


func _candidate_path(direction: Vector2i, rules, allow_snake: bool = false) -> Array[Vector2i]:
	var proposed: Array[Vector2i] = []
	if head_path.is_empty() or not CARDINALS.has(direction) or direction == -heading:
		return proposed
	proposed = head_path.duplicate()
	proposed.push_front(head_path[0] + direction)
	proposed.pop_back()
	if not _path_geometry_is_valid(proposed, rules):
		return []
	var body: Array[Vector2i] = _cells_for_segments(_segments_for_path(proposed))
	var own_attacks: Dictionary = _own_attack_obstacles()
	var current: Dictionary = _hull_lookup()
	for spot: Vector2i in body:
		# A protected player already inside the hull does not freeze it; the
		# body still never enters a player cell it does not already cover.
		if own_attacks.has(spot) or external_reserved.has(spot) or (not allow_snake and rules.snake.cells.has(spot) and not current.has(spot)):
			return []
	return proposed


func _hull_lookup() -> Dictionary:
	var result: Dictionary = {}
	for spot: Vector2i in _cells_for_segments(segments):
		result[spot] = true
	return result


func _own_attack_obstacles() -> Dictionary:
	# The body never drives into its own warned or active laser/block cells.
	# Cells it already covers stay passable so an older attack line cannot
	# freeze the body that is merely leaving it.
	var result: Dictionary = {}
	if attacks.is_empty():
		return result
	var current: Dictionary = _hull_lookup()
	for attack: Dictionary in attacks:
		for at: Vector2i in attack["cells"]:
			if not current.has(at):
				result[at] = true
	return result


func _plan_step(rules) -> void:
	if phase != "active":
		return
	_navigation_block = ""
	if _manhattan(_route_target, rules.snake.head) > 3:
		_route.clear()
	if not _route.is_empty():
		var cached: Array[Vector2i] = _candidate_path(_route[0] - cell, rules)
		if (time >= _avoid_dead_end_until or _route[0] != _dead_end) and not cached.is_empty() and _safe_new_hazard(_cells_for_segments(_segments_for_path(cached)), rules, true):
			_announce_path(cached)
			return
		_route.clear()
	var choices: Array[Vector2i] = [heading, Vector2i(-heading.y, heading.x), Vector2i(heading.y, -heading.x)]
	var first_directions: Array[Vector2i] = []
	var feasible_pose := false
	for direction: Vector2i in choices:
		var proposed: Array[Vector2i] = _candidate_path(direction, rules)
		if not proposed.is_empty():
			feasible_pose = true
			if _safe_new_hazard(_cells_for_segments(_segments_for_path(proposed)), rules, true):
				first_directions.append(direction)
	if first_directions.size() > 1 and _recent_heads.size() >= 2:
		var just_left: Vector2i = _recent_heads[-2] - cell
		first_directions.erase(just_left)
	if not first_directions.is_empty():
		var blocked := _movement_obstacles(rules)
		var planned: Dictionary = Navigation.find_route(head_path, heading, rules.snake.head,
			rules.board.columns, rules.board.rows, blocked, first_directions, _recent_heads, segment_count)
		if int(planned["depth"]) < Balance.NAVIGATION_DEPTH and first_directions.size() > 1:
			# The joint beam died early: every kept candidate ran the complete
			# seven-part body into a pocket. Compare each first move on its own
			# and prefer the one whose whole body survives longest.
			planned = _deepest_first_move(first_directions, blocked, rules, planned)
		_navigation_expanded = int(planned["expanded"])
		_route.assign(planned["route"].slice(0, Balance.NAVIGATION_CACHE_STEPS))
		_route_target = rules.snake.head
		if not _route.is_empty():
			var selected: Array[Vector2i] = _candidate_path(_route[0] - cell, rules)
			if not selected.is_empty():
				_announce_path(selected)
				return
	var tail_choices: Array[Vector2i] = []
	for tail_direction in CARDINALS:
		var backing := _backing_path(tail_direction, rules)
		if not backing.is_empty() and _safe_new_hazard(_cells_for_segments(_segments_for_path(backing)), rules, true):
			tail_choices.append(tail_direction)
	if not tail_choices.is_empty():
		var reversed := head_path.duplicate()
		reversed.reverse()
		var retreat := Navigation.find_route(reversed, reversed[0] - reversed[1], rules.snake.head,
			rules.board.columns, rules.board.rows, _movement_obstacles(rules), tail_choices, _recent_heads, segment_count)
		var anchors: Array = retreat.route
		if not anchors.is_empty():
			_dead_end = cell
			_avoid_dead_end_until = time + 6.0 * _move_seconds
			_announce_path(_backing_path(anchors[0] - reversed[0], rules))
			return
	# Last resort: neither a forward nor a backing pose exists. Swap head and
	# tail in place when the former tail has a legal, safe forward move.
	if _try_head_turn(rules):
		return
	_navigation_block = "player_escape" if feasible_pose else "geometry_or_occupancy"
	next_cell = cell
	_next_head_path = head_path.duplicate()
	next_segments = segments.duplicate(true)
	_route.clear()


func _movement_obstacles(rules) -> Dictionary:
	var blocked := {}
	var current: Dictionary = _hull_lookup()
	for spot: Vector2i in rules.snake.cells:
		if not current.has(spot):
			blocked[spot] = true
	for spot: Vector2i in external_reserved:
		blocked[spot] = true
	blocked.merge(_own_attack_obstacles())
	return blocked


func _backing_path(tail_direction: Vector2i, rules) -> Array[Vector2i]:
	var reversed := head_path.duplicate()
	reversed.reverse()
	var path := Navigation.candidate_path(reversed, tail_direction, rules.board.columns, rules.board.rows, _movement_obstacles(rules), true, segment_count)
	path.reverse()
	return path


func _announce_path(path: Array[Vector2i]) -> void:
	_next_head_path = path
	next_cell = path[0]
	next_segments = _segments_for_path(path)


func _commit_step(rules) -> bool:
	if next_cell == cell or next_cell == NO_CELL or _manhattan(next_cell, cell) != 1:
		return false
	# Revalidate the whole planned body against the current Snake pose.
	var direction: Vector2i = next_cell - cell
	var backing := next_cell == head_path[1]
	var proposed: Array[Vector2i] = _backing_path(_next_head_path[-1] - head_path[-1], rules) if backing else _candidate_path(direction, rules)
	if proposed.is_empty() or proposed != _next_head_path:
		_route.clear()
		return false
	var proposed_body: Array[Vector2i] = _cells_for_segments(_segments_for_path(proposed))
	if not _safe_new_hazard(proposed_body, rules, true):
		_route.clear()
		return false
	previous_segments = segments.duplicate(true)
	head_path = proposed
	segments = next_segments.duplicate(true)
	heading = head_path[0] - head_path[1]
	cell = head_path[0]
	_failed_steps = 0
	_moves_since_turn += 1
	_last_progress_round_seconds = round_elapsed_seconds
	_recent_heads.append(cell)
	while _recent_heads.size() > Balance.NAVIGATION_RECENT_CELLS:
		_recent_heads.pop_front()
	if not _route.is_empty() and _route[0] == cell:
		_route.pop_front()
	else:
		_route.clear()
	return true


func _deepest_first_move(first_directions: Array[Vector2i], blocked: Dictionary, rules, fallback: Dictionary) -> Dictionary:
	# Same total node budget as one ordinary search, split per first move.
	@warning_ignore("integer_division")
	var budget: int = maxi(Balance.NAVIGATION_NODE_LIMIT / first_directions.size(), 90)
	var best: Dictionary = fallback
	var expanded: int = int(fallback["expanded"])
	for direction: Vector2i in first_directions:
		var single: Array[Vector2i] = [direction]
		var option: Dictionary = Navigation.find_route(head_path, heading, rules.snake.head,
			rules.board.columns, rules.board.rows, blocked, single, _recent_heads, segment_count, budget)
		expanded += int(option["expanded"])
		if int(option["depth"]) > int(best["depth"]) or (int(option["depth"]) == int(best["depth"])
				and float(option["score"]) < float(best["score"])):
			best = option
	best = best.duplicate()
	best["expanded"] = expanded
	return best


func _is_oscillating() -> bool:
	# Backing and forward steps record their head cell. A real chase visits new
	# cells; a ping-pong between a pocket and its entrance revisits two or three.
	if _recent_heads.size() < Balance.OSCILLATION_WINDOW:
		return false
	var seen: Dictionary = {}
	for index in range(_recent_heads.size() - Balance.OSCILLATION_WINDOW, _recent_heads.size()):
		seen[_recent_heads[index]] = true
	return seen.size() <= Balance.OSCILLATION_MAX_CELLS


func _try_head_turn(rules) -> bool:
	# The seven anchors sit at path indices 0, 4, ... 24, so the reversed path
	# covers exactly the same collision cells. Nothing is teleported, removed or
	# respawned; only the leading end changes.
	if phase != "active" or head_path.size() < 2 or segments.is_empty():
		return false
	var reversed: Array[Vector2i] = head_path.duplicate()
	reversed.reverse()
	if not _path_geometry_is_valid(reversed, rules):
		return false
	var new_heading: Vector2i = reversed[0] - reversed[1]
	var blocked: Dictionary = _movement_obstacles(rules)
	var usable: bool = false
	for direction: Vector2i in [new_heading, Vector2i(-new_heading.y, new_heading.x), Vector2i(new_heading.y, -new_heading.x)]:
		var proposed: Array[Vector2i] = Navigation.candidate_path(reversed, direction,
			rules.board.columns, rules.board.rows, blocked, false, segment_count)
		if proposed.is_empty():
			continue
		if _safe_new_hazard(_cells_for_segments(_segments_for_path(proposed)), rules, true):
			usable = true
			break
	if not usable:
		return false
	var old_segments: Array[Dictionary] = segments.duplicate(true)
	head_path = reversed
	heading = new_heading
	cell = head_path[0]
	segments = _segments_for_path(head_path)
	for index in range(segments.size()):
		# Same footprint: no slide. The view turns each part by its heading.
		segments[index]["previous_cell"] = segments[index]["cell"]
		segments[index]["previous_heading"] = old_segments[segments.size() - 1 - index]["heading"]
	previous_segments = segments.duplicate(true)
	next_segments = segments.duplicate(true)
	_next_head_path = head_path.duplicate()
	next_cell = cell
	_route.clear()
	_recent_heads.assign([cell])
	_dead_end = NO_CELL
	_failed_steps = 0
	_moves_since_turn = 0
	_head_turn_count += 1
	_head_turn_left = Balance.HEAD_TURN_SECONDS
	_navigation_block = "head_turn"
	_refresh_boundary()
	return true


func _begin_recovery() -> void:
	if phase != "active":
		return
	phase = "retreating"
	_retreat_left = Balance.RECOVERY_RETREAT_SECONDS
	_recovery_count += 1
	attacks.clear()
	_route.clear()
	next_cell = cell
	next_segments = segments.duplicate(true)
	_next_head_path = head_path.duplicate()
	_refresh_boundary()


func _tick_attack_planning(delta: float, rules) -> void:
	if boss_phase >= 2:
		_laser_left = maxf(0.0, _laser_left - delta)
		if _laser_left <= EPSILON:
			_plan_laser(rules)
			_laser_left = attack_seconds(Balance.LASER_PHASE_TWO_INTERVAL_SECONDS) if boss_phase == 2 else attack_seconds(Balance.LASER_PHASE_THREE_INTERVAL_SECONDS)
	if boss_phase == 3:
		_block_left = maxf(0.0, _block_left - delta)
		if _block_left <= EPSILON:
			_plan_blocks(rules)
			_block_left = attack_seconds(Balance.BLOCK_INTERVAL_SECONDS)


func _plan_laser(rules) -> bool:
	var count: int = 0
	for attack: Dictionary in attacks:
		if attack["kind"] == "boss_laser":
			count += 1
	if count >= Balance.LASER_MAX_COUNT or cell == NO_CELL:
		return false
	var origin: Vector2i = cell + Vector2i.ONE
	var choices: Array[Vector2i] = CARDINALS.duplicate()
	choices.sort_custom(func(a: Vector2i, b: Vector2i): return _manhattan(origin + a * 4, rules.snake.head) < _manhattan(origin + b * 4, rules.snake.head))
	for direction: Vector2i in choices:
		var proposed: Array[Vector2i] = []
		var cursor: Vector2i = origin + direction * 2
		var head_box := Rect2i(cell, body_size)
		while head_box.has_point(cursor):
			cursor += direction
		while rules.board.contains(cursor):
			proposed.append(cursor)
			cursor += direction
		# A beam never runs through the worm's own hull.
		if proposed.is_empty() or not _attack_cells_available(proposed, rules, 0) or not _safe_new_hazard(proposed, rules):
			continue
		# Nor may it close every forward pose the body could take next.
		if not _keeps_a_forward_pose(proposed, rules):
			continue
		_add_attack("boss_laser", proposed, origin, direction, Balance.LASER_WARNING_SECONDS, Balance.LASER_ACTIVE_SECONDS)
		return true
	return false


func _keeps_a_forward_pose(proposed: Array[Vector2i], rules) -> bool:
	var had_pose: bool = false
	var lookup: Dictionary = {}
	for spot: Vector2i in proposed:
		lookup[spot] = true
	for direction: Vector2i in [heading, Vector2i(-heading.y, heading.x), Vector2i(heading.y, -heading.x)]:
		var pose: Array[Vector2i] = _candidate_path(direction, rules)
		if pose.is_empty():
			continue
		had_pose = true
		var free: bool = true
		for spot: Vector2i in _cells_for_segments(_segments_for_path(pose)):
			if lookup.has(spot):
				free = false
				break
		if free:
			return true
	# Without any forward pose the beam takes nothing away from the body.
	return not had_pose


func _plan_blocks(rules) -> bool:
	var total: int = 0
	for attack: Dictionary in attacks:
		if attack["kind"] == "boss_block":
			total += attack["cells"].size()
	var patch_cells: int = Balance.BLOCK_PATCH_SIZE * Balance.BLOCK_PATCH_SIZE
	if total + patch_cells > Balance.BLOCK_MAX_CELLS:
		return false
	for attempt in range(Balance.BLOCK_PATTERN_ATTEMPTS):
		var anchor: Vector2i = rules.snake.head + rules.snake.direction * 3 + Vector2i(
			_random.randi_range(-Balance.BLOCK_TARGET_RADIUS, Balance.BLOCK_TARGET_RADIUS),
			_random.randi_range(-Balance.BLOCK_TARGET_RADIUS, Balance.BLOCK_TARGET_RADIUS))
		var proposed: Array[Vector2i] = []
		for y in range(Balance.BLOCK_PATCH_SIZE):
			for x in range(Balance.BLOCK_PATCH_SIZE):
				proposed.append(anchor + Vector2i(x, y))
		# Blocks keep a free ring around the hull so the body can still shift.
		if not _attack_cells_available(proposed, rules, Balance.BLOCK_BODY_CLEARANCE) or not _safe_new_hazard(proposed, rules):
			continue
		_add_attack("boss_block", proposed, cell + Vector2i.ONE, Vector2i.ZERO,
			Balance.BLOCK_WARNING_SECONDS, Balance.BLOCK_ACTIVE_SECONDS)
		return true
	return false


func _attack_cells_available(proposed: Array[Vector2i], rules, body_clearance: int = -1) -> bool:
	# body_clearance < 0 ignores the hull, 0 excludes it, n also excludes a
	# ring of n cells around it.
	var own_body: Dictionary = {}
	if body_clearance >= 0:
		# The announced next pose counts as body too: a new attack must not
		# invalidate the step that was already promised.
		var hull: Array[Vector2i] = body_cells_at(cell)
		_append_cells(hull, _cells_for_segments(next_segments))
		for spot: Vector2i in hull:
			for dy in range(-body_clearance, body_clearance + 1):
				for dx in range(-body_clearance, body_clearance + 1):
					own_body[spot + Vector2i(dx, dy)] = true
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or rules.snake.cells.has(spot) or spot == rules.food or external_reserved.has(spot) or own_body.has(spot):
			return false
		for attack: Dictionary in attacks:
			if attack["cells"].has(spot):
				return false
	return true


func _add_attack(kind: String, proposed: Array[Vector2i], origin: Vector2i, axis: Vector2i,
		warning: float, duration: float) -> void:
	warning += warning_bonus
	attacks.append({"id": _next_attack_id, "kind": kind, "cells": proposed.duplicate(),
		"origin": origin, "axis": axis, "phase": "warning", "remaining": warning,
		"duration": duration, "warning_duration": warning})
	_next_attack_id += 1


func _tick_attacks(delta: float, rules) -> void:
	for index in range(attacks.size() - 1, -1, -1):
		var attack: Dictionary = attacks[index]
		var elapsed: float = delta if attack["phase"] == "warning" else _independent_delta(delta)
		attack["remaining"] = maxf(0.0, float(attack["remaining"]) - elapsed)
		if float(attack["remaining"]) > EPSILON:
			continue
		if attack["phase"] == "active":
			attacks.remove_at(index)
			continue
		var proposed: Array[Vector2i] = []
		proposed.assign(attack["cells"])
		# Never move a telegraph to another row, activate beneath a newly arrived
		# body or combine individually safe attacks into an inescapable enclosure.
		if attack.kind == "boss_laser" and rules.snake.cells.any(func(at: Vector2i) -> bool: return proposed.has(at)):
			attack["remaining"] = 0.12
			continue
		if not _safe_new_hazard(proposed, rules, false, int(attack["id"])):
			attacks.remove_at(index)
			continue
		attack["phase"] = "active"
		attack["remaining"] = float(attack["duration"])
		# A freshly active group keeps its complete lifetime even after a hitch.


func _safe_new_hazard(proposed: Array[Vector2i], rules, moving_body: bool = false, own_attack_id: int = -1) -> bool:
	# The current tail remains dangerous until the announced arrival. Keeping
	# both footprints is conservative and cannot invent an early tail escape.
	var hazards: Array[Vector2i] = body_cells_at(cell)
	if not moving_body:
		_append_cells(hazards, _cells_for_segments(next_segments))
	var horizon_seconds: float = maxf(Balance.LASER_WARNING_SECONDS + Balance.LASER_ACTIVE_SECONDS,
		Balance.BLOCK_WARNING_SECONDS + Balance.BLOCK_ACTIVE_SECONDS)
	for attack: Dictionary in attacks:
		# Future warnings are conditional. They are revalidated on activation
		# and must not hold the articulated body in a geometric trap.
		if int(attack["id"]) != own_attack_id and (not moving_body or attack.phase == "active"):
			_append_cells(hazards, attack["cells"])
		elif moving_body:
			continue
		var remaining: float = float(attack["remaining"])
		if attack["phase"] == "warning":
			remaining += float(attack["duration"])
		horizon_seconds = maxf(horizon_seconds, remaining)
	var before: Array[Vector2i] = hazards.duplicate()
	var current: Dictionary = _hull_lookup() if moving_body else {}
	for spot: Vector2i in proposed:
		if not rules.board.contains(spot) or external_reserved.has(spot):
			return false
		if rules.snake.cells.has(spot) and not current.has(spot):
			return false
		if not hazards.has(spot):
			hazards.append(spot)
	# A protected player whose head is already inside the moving hull has no
	# escape route through it to preserve; new player cells were rejected above.
	if moving_body and current.has(rules.snake.head):
		return true
	var horizon: int = maxi(Balance.ESCAPE_MIN_STEPS, ceili(horizon_seconds / _player_step_seconds))
	if _has_escape_with(hazards, rules, horizon):
		return true
	if moving_body:
		# The old tail is no longer occupied after this commit.
		var released: Array[Vector2i] = proposed.duplicate()
		for attack in attacks:
			if attack.phase == "active": _append_cells(released, attack.cells)
		if _has_escape_with(released, rules, horizon): return true
	# A bad queued turn or an existing hazard can already make the player
	# escape search fail. Allow a physical move that adds no trapped route.
	return moving_body and not _has_escape_with(before, rules, horizon) and _opens_escape_space(proposed, before, rules)


func _opens_escape_space(proposed: Array[Vector2i], before: Array, rules) -> bool:
	var old_body := body_cells_at(cell)
	var old_blocked := {}
	var new_blocked := {}
	for at: Vector2i in before + external_danger:
		old_blocked[at] = true
		if not old_body.has(at): new_blocked[at] = true
	for at in proposed: new_blocked[at] = true
	var head: Vector2i = rules.snake.head
	var cols: int = rules.board.columns
	var rows: int = rules.board.rows
	var old_reach := Navigation.flood(head, old_blocked, cols, rows).size()
	return old_reach > 0 and Navigation.flood(head, new_blocked, cols, rows, old_reach).size() >= old_reach


func _has_escape_with(hazards: Array[Vector2i], rules, steps: int) -> bool:
	if rules.snake.cells.is_empty():
		return false
	var blocked: Dictionary = {}
	for spot: Vector2i in hazards + external_danger:
		blocked[spot] = true
	if not Navigation.escape_region_is_open(rules.snake.head, rules.snake.cells.size(), blocked,
		rules.board.columns, rules.board.rows):
		return false
	var budget: Array[int] = [Balance.ESCAPE_SEARCH_LIMIT]
	_escape_seen.clear()
	return _search_escape(rules.snake.cells, rules.snake.direction, steps, blocked,
		rules.food, false, rules, budget, rules.queued_turns(), 0)


func _search_escape(body: Array[Vector2i], direction: Vector2i, steps: int,
		hazards: Dictionary, food: Vector2i, ate: bool, rules, budget: Array[int],
		planned: Array[Vector2i], step_index: int) -> bool:
	if steps <= 0:
		return Navigation.terminal_space_is_usable(body, hazards, rules.board.columns, rules.board.rows)
	budget[0] -= 1
	if budget[0] <= 0:
		return false
	var key: Vector2i = Vector2i(hash(body), steps)
	if _escape_seen.has(key):
		return false
	_escape_seen[key] = true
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


func _cells_for_segments(parts: Array[Dictionary]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for part: Dictionary in parts:
		var anchor: Vector2i = part["cell"]
		for y in range(Balance.SEGMENT_SIZE):
			for x in range(Balance.SEGMENT_SIZE):
				var spot: Vector2i = anchor + Vector2i(x, y)
				if not seen.has(spot):
					seen[spot] = true
					result.append(spot)
	return result


func body_cells_at(anchor: Vector2i, _heading_override: Vector2i = Vector2i.ZERO) -> Array[Vector2i]:
	if anchor == NO_CELL or segments.is_empty():
		return []
	if anchor == next_cell and next_cell != cell:
		return _cells_for_segments(next_segments)
	var result: Array[Vector2i] = _cells_for_segments(segments)
	if anchor != cell:
		for index in range(result.size()):
			result[index] += anchor - cell
	return result


func body_is_lethal() -> bool:
	return phase == "active" and not segments.is_empty()


func warning_cells() -> Array[Vector2i]:
	var body: Array[Vector2i] = []
	var upcoming: Array[Vector2i] = []
	if phase in ["intro", "spawn_warning", "active"]: body = body_cells_at(cell)
	if phase == "active": upcoming = _cells_for_segments(next_segments)
	return _warning_from_body(body, upcoming)


func _warning_from_body(current: Array[Vector2i], upcoming: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if phase in ["intro", "spawn_warning"]:
		result.assign(current)
	elif phase == "active":
		for spot in upcoming:
			if not current.has(spot):
				result.append(spot)
	for attack: Dictionary in attacks:
		if attack["phase"] == "warning":
			_append_cells(result, attack["cells"])
	return result


func danger_cells() -> Array[Vector2i]:
	var body: Array[Vector2i] = []
	if body_is_lethal(): body = body_cells_at(cell)
	return _danger_from_body(body)


func _danger_from_body(body: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if body_is_lethal(): result.assign(body)
	if phase != "active":
		return result
	for attack: Dictionary in attacks:
		if attack["phase"] == "active":
			_append_cells(result, attack["cells"])
	return result


func reserved_cells() -> Array[Vector2i]:
	if phase in ["finished", "retreating"]:
		return []
	var result: Array[Vector2i] = body_cells_at(cell)
	_append_cells(result, _cells_for_segments(next_segments))
	for attack: Dictionary in attacks:
		_append_cells(result, attack["cells"])
	return result


func hits_snake(cells: Array[Vector2i]) -> bool:
	if phase != "active" or cells.is_empty(): return false
	for segment in segments:
		var bounds := Rect2i(segment.cell, Vector2i.ONE * Balance.SEGMENT_SIZE)
		for spot in cells:
			if bounds.has_point(spot): return true
	for attack in attacks:
		if attack.phase == "active":
			for spot in cells:
				if attack.cells.has(spot): return true
	return false


func status_at(_head: Vector2i) -> Dictionary:
	return {"frost": false, "web": false}


func _refresh_boundary() -> void:
	var boundary: float = INF
	if phase in ["waiting", "spawn_warning"]:
		boundary = maxf(EPSILON, _spawn_left)
	elif phase == "retreating":
		boundary = maxf(EPSILON, _retreat_left)
	elif phase == "active":
		boundary = maxf(EPSILON, _head_turn_left if _head_turn_left > 0.0 else _move_left)
		if boss_phase >= 2:
			boundary = minf(boundary, maxf(EPSILON, _laser_left))
		if boss_phase == 3:
			boundary = minf(boundary, maxf(EPSILON, _block_left))
		for attack: Dictionary in attacks:
			boundary = minf(boundary, maxf(EPSILON, float(attack["remaining"])))
		var next_phase_at: float = Balance.PHASE_TWO_ELAPSED_SECONDS if boss_phase == 1 else Balance.PHASE_THREE_ELAPSED_SECONDS
		if boss_phase < 3:
			boundary = minf(boundary, maxf(EPSILON, next_phase_at - round_elapsed_seconds))
	phase_left = boundary if is_finite(boundary) else 0.0


func snapshot() -> Dictionary:
	var lasers: Array[Dictionary] = []
	var blocks: Array[Dictionary] = []
	var effects: Array[Dictionary] = []
	for attack: Dictionary in attacks:
		if attack["kind"] == "boss_laser":
			lasers.append(attack.duplicate(true))
		else:
			blocks.append(attack.duplicate(true))
		for spot: Vector2i in attack["cells"]:
			effects.append({"cell": spot, "kind": attack["kind"], "phase": attack["phase"],
				"remaining": attack["remaining"], "duration": attack["duration"],
				"warning_duration": attack["warning_duration"], "origin": attack["origin"],
				"axis": attack["axis"], "id": attack["id"]})
	var body := body_cells_at(cell)
	var upcoming := _cells_for_segments(next_segments)
	return {"extreme": extreme, "segment_count": segment_count, "segment_size": body_size, "body_size": body_size, "enemy_id": enemy_id, "phase": "finished" if phase == "retreating" else phase, "boss_phase": boss_phase,
		"cell": cell, "next_cell": next_cell, "heading": heading,
		"next_heading": next_cell - cell if next_cell != cell else heading,
		"time": time, "round_elapsed_seconds": round_elapsed_seconds,
		"phase_changed_at": _phase_changed_at, "phase_left": phase_left,
		"body_lethal": body_is_lethal(), "body_cells": body,
		"body_cells_union": body.duplicate(), "next_body_cells": upcoming,
		"footprint_size": body_size, "head_path": head_path.duplicate(),
		"segments": segments.duplicate(true), "previous_segments": previous_segments.duplicate(true),
		"next_segments": next_segments.duplicate(true), "attacks": attacks.duplicate(true),
		"lasers": lasers, "blocks": blocks, "effect_cells": effects,
		"move_seconds": _move_seconds, "step_seconds": _move_seconds,
		"move_progress": clampf(1.0 - _move_left / _move_seconds, 0.0, 1.0),
		"navigation_state": phase, "navigation_route": _route.duplicate(),
		"navigation_expanded": _navigation_expanded, "navigation_failed_steps": _failed_steps,
		"navigation_block": _navigation_block, "navigation_last_progress": _last_progress_round_seconds,
		"recovery_count": _recovery_count, "recovery_active": phase == "retreating",
		"head_turn_active": _head_turn_left > 0.0, "head_turn_count": _head_turn_count,
		"head_turn_progress": clampf(1.0 - _head_turn_left / Balance.HEAD_TURN_SECONDS, 0.0, 1.0) if _head_turn_left > 0.0 else 1.0,
		"finish_progress": clampf(1.0 - _retreat_left / Balance.RECOVERY_RETREAT_SECONDS, 0.0, 1.0) if phase == "retreating" else 0.0,
		"warning_cells": _warning_from_body(body, upcoming), "danger_cells": _danger_from_body(body),
		"teleport_target": NO_CELL, "attack_axis": heading}


func _append_cells(target: Array[Vector2i], source: Array) -> void:
	for spot: Vector2i in source:
		if not target.has(spot):
			target.append(spot)


func _manhattan(first: Vector2i, second: Vector2i) -> int:
	return absi(first.x - second.x) + absi(first.y - second.y)


func black_hole_pull(rules) -> void:
	if phase != "active" or head_path.is_empty(): return
	# Weak attraction advances the already validated pursuit edge. Never perform
	# a second navigation search or commit outside the boss's normal clock.
	_move_left = maxf(EPSILON, _move_left - 0.075)
	_refresh_boundary()
