class_name SnakeRules
extends RefCounted
## Classic raster rules with a bounded turn queue. No rendering or persistence.

const BoardScript = preload("res://scripts/core/snake_board.gd")
const BodyScript = preload("res://scripts/core/snake_body.gd")
enum Phase { MENU, RUNNING, PAUSED, GAME_OVER, WON }

const MAX_QUEUED_TURNS: int = 3
const INITIAL_LENGTH: int = 3

var board = BoardScript.new()
var snake = BodyScript.new()
var score: int = 0
var phase: int = Phase.MENU
var food: Vector2i = Vector2i(-1, -1)
var food_golden: bool = false
var food_in_flight: bool = false
var food_generation: int = 0
var extra_food: Array[Dictionary] = []
var _extra_generation: int = 0
var enemy_lure: Vector2i = Vector2i(-1, -1)
var golden_chance: float = 0.0
var apple_growth: int = 1
var apple_drive_enabled := false
var apple_drive_count := 0
var apple_drive_round_count := 0
var compact_level := 0
var growth_boost_level := 0
var _growth_bonus := 0 # Extra segment drawn by the last recorded own apple.
var own_apple_sequence := 0
var apple_promotion: Callable
var projectile_intercept: Callable
var food_filter: Callable
var last_apple_duplicate: bool = false
var segment_underground: Array[bool] = []
var _pending_growth: int = 0
var _turn_queue: Array[Vector2i] = []
var _random := RandomNumberGenerator.new()

func _init(columns: int = BoardScript.DEFAULT_COLUMNS, rows: int = BoardScript.DEFAULT_ROWS, random_seed: int = -1) -> void:
	board = BoardScript.new(columns, rows)
	if random_seed >= 0:
		_random.seed = random_seed
	else:
		_random.randomize()
	_reset()

func _reset(extra_segments: int = 0, base_length: int = INITIAL_LENGTH) -> void:
	var center := Vector2i(board.columns / 2, board.rows / 2)
	var initial: Array[Vector2i] = []
	for index in range(mini(base_length, center.x + 1)):
		initial.append(center + Vector2i.LEFT * index)
	snake = BodyScript.new(initial, Vector2i.RIGHT)
	score = 0
	extra_food.clear()
	enemy_lure = Vector2i(-1, -1)
	food_in_flight = false
	segment_underground.clear()
	_pending_growth = 0
	clear_turns()
	if extra_segments > 0 or initial.size() < base_length:
		_start_extended_body(base_length + extra_segments)
	_spawn_food()

func start_round(extra_segments: int = 0, base_length: int = INITIAL_LENGTH) -> void:
	_reset(extra_segments, maxi(1, base_length))
	phase = Phase.RUNNING


func _start_extended_body(requested_length: int) -> void:
	# The rectangular board has a Hamiltonian cycle. A consecutive section
	# supplies a connected body and a legal next step even at full capacity,
	# where the next head cell is the tail being released by that same step.
	var route: Array[Vector2i] = []
	var transpose: bool = board.rows % 2 != 0 and board.columns % 2 == 0
	var width: int = board.rows if transpose else board.columns
	var height: int = board.columns if transpose else board.rows
	for y in range(height):
		for x in range(1, width):
			var at := Vector2i(x if y % 2 == 0 else width - x, y)
			route.append(Vector2i(at.y, at.x) if transpose else at)
	for y in range(height - 1, -1, -1):
		route.append(Vector2i(y, 0) if transpose else Vector2i(0, y))
	var length: int = mini(requested_length, route.size())
	var cells: Array[Vector2i] = []
	for index in range(length - 1, -1, -1): cells.append(route[index])
	snake.cells.assign(cells)
	var next: Vector2i = route[length % route.size()]
	snake.direction = next - snake.head

func request_turn(direction: Vector2i) -> bool:
	if phase != Phase.RUNNING or _turn_queue.size() >= MAX_QUEUED_TURNS:
		return false
	if not [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].has(direction):
		return false
	var previous: Vector2i = snake.direction if _turn_queue.is_empty() else _turn_queue.back()
	if direction == previous or direction == -previous:
		return false
	_turn_queue.append(direction)
	return true

func clear_turns() -> void:
	_turn_queue.clear()

func queued_turns() -> Array[Vector2i]:
	return _turn_queue.duplicate()


func pending_growth_count() -> int:
	return _pending_growth

func shrink_tail(amount: int, minimum_length: int = INITIAL_LENGTH) -> int:
	# Enemy penalties remove only existing tail segments. Scores and accepted
	# future turns still describe the same run and must not be rewritten.
	if phase != Phase.RUNNING or amount <= 0:
		return 0
	var removed: int = mini(amount, maxi(0, snake.cells.size() - maxi(1, minimum_length)))
	if removed > 0:
		snake.cells.resize(snake.cells.size() - removed)
	return removed

func toggle_pause() -> void:
	if phase == Phase.RUNNING:
		phase = Phase.PAUSED
		clear_turns()
	elif phase == Phase.PAUSED:
		phase = Phase.RUNNING

func step(allow_turn: bool = true, abilities: Dictionary = {}) -> Dictionary:
	if phase != Phase.RUNNING:
		return {}
	var previous_direction: Vector2i = snake.direction
	if allow_turn and not _turn_queue.is_empty():
		snake.direction = _turn_queue.pop_front()
	var next: Vector2i = snake.head + snake.direction
	var gravity_exit: Vector2i = abilities.get("gravity_exit", Vector2i(-1, -1))
	var forced_transfer: bool = board.contains(gravity_exit) and gravity_exit != snake.head
	if forced_transfer: next = gravity_exit
	var portal: bool = not board.contains(next) and bool(abilities.get("wall_portal", false))
	var result: Dictionary = {"portal_used": portal, "from": snake.head}
	if portal:
		next = Vector2i(posmod(next.x, board.columns), posmod(next.y, board.rows))
	# Galactic self-contact wins before debug immortality, shield or revival.
	if bool(abilities.get("lethal_self", false)):
		var would_grow: bool = _pending_growth > 0 or (_next_apple_grows() and (next == food and not food_in_flight or extra_at(next) >= 0) and not bool(abilities.get("underground", false)))
		if _body_contains(next,would_grow):
			phase = Phase.GAME_OVER
			clear_turns()
			result["self_collision"] = true
			result["to"] = next
			return result
	if not forced_transfer and bool(abilities.get("safe_collision_movement", false)):
		# A test option changes only the response to an otherwise invalid step.
		# The usual movement, food, growth and collision path below stays shared.
		var safe: Dictionary = _safe_test_step(next, bool(abilities.get("underground", false)))
		if bool(safe.get("repositioned", false)):
			clear_turns()
			return {"safe_repositioned": true, "portal_used": false}
		if safe.has("direction"):
			snake.direction = safe.direction
			next = snake.head + snake.direction
			portal = false
			result["portal_used"] = false
			clear_turns()
	result["to"] = next
	if not board.contains(next) and bool(abilities.get("wall_protection", false)):
		snake.direction = previous_direction
		clear_turns()
		return {"wall_blocked": true, "portal_used": false}
	var underground: bool = bool(abilities.get("underground", false))
	var wormhole: Callable = abilities.get("wormhole", Callable())
	if forced_transfer:
		result["gravity_entry"] = snake.head
	elif not underground and not portal and board.contains(next) and wormhole.is_valid():
		var exit: Vector2i = wormhole.call(next, snake.direction)
		if exit != next:
			result["wormhole_entry"] = next
			next = exit
			result["to"] = next
	var extra_index: int = extra_at(next) if not underground else -1
	var eating: bool = (next == food and not food_in_flight or extra_index >= 0) and not underground
	var grows_from_apple := eating and _next_apple_grows()
	var growing: bool = grows_from_apple or _pending_growth > 0
	var self_collision: bool = _body_contains(next,growing)
	var protected_self: bool = (bool(abilities.get("self_protection", false)) and not underground) or bool(abilities.get("revival_protection", false))
	var shedding: Callable = abilities.get("try_shedding", Callable())
	if self_collision and (bool(abilities.get("active_collision_protection", false)) or (
			not underground and shedding.is_valid() and shedding.call())):
		# Keep the legal pose even when the hit was on a surviving segment.
		snake.direction = previous_direction
		clear_turns()
		return {"self_blocked": true, "portal_used": false, "protected_self_blocked": true}
	var rescue: Callable = abilities.get("before_lethal", Callable())
	if (not board.contains(next) or self_collision) and rescue.is_valid():
		var impact_direction: Vector2i = snake.direction
		snake.direction = previous_direction
		if rescue.call():
			return {"rewind_started": true, "portal_used": false}
		snake.direction = impact_direction
	if board.contains(next) and self_collision and protected_self:
		# Reject the invalid step, never overlap body segments or shrink the snake.
		# Restore a controllable pose and discard the now-invalid queued chain.
		snake.direction = previous_direction
		clear_turns()
		return {"self_blocked": true, "portal_used": false}
	if not board.contains(next) or self_collision:
		phase = Phase.GAME_OVER
		clear_turns()
		return result
	snake.cells.push_front(next)
	if not growing:
		snake.cells.pop_back()
	elif not grows_from_apple:
		_pending_growth -= 1
		result["deferred_growth"] = true
	if eating:
		var apple: Dictionary = extra_food[extra_index] if extra_index >= 0 else {"golden": food_golden}
		var allows_growth := _record_player_apple()
		result["apple_value"] = _collected_value(apple, next)
		result["apple_duplicate"] = last_apple_duplicate
		score += 1
		if allows_growth and apple_growth - 1 + _growth_bonus > 0: _queue_apple_growth(board.columns * board.rows, apple_growth - 1 + _growth_bonus)
		if extra_index >= 0: extra_food.remove_at(extra_index)
		else: _spawn_food()
	if growing and snake.cells.size() == board.columns * board.rows:
		phase = Phase.WON
		clear_turns()
	return result


func _test_step_is_valid(next: Vector2i, underground: bool) -> bool:
	if not board.contains(next): return false
	var growing: bool = _pending_growth > 0 or (_next_apple_grows() and (next == food and not food_in_flight or extra_at(next) >= 0) and not underground)
	return not _body_contains(next,growing)


func _body_contains(at: Vector2i, growing: bool) -> bool:
	# Native Array.find avoids a full temporary body copy. The first match
	# also preserves collision behaviour for deliberately malformed test poses.
	var index: int = snake.cells.find(at)
	return index >= 0 and index < snake.cells.size()-(0 if growing else 1)


func _safe_test_step(next: Vector2i, underground: bool) -> Dictionary:
	if _test_step_is_valid(next, underground): return {}
	var heading: Vector2i = snake.direction
	for direction in [Vector2i(-heading.y, heading.x), Vector2i(heading.y, -heading.x), -heading]:
		if _test_step_is_valid(snake.head + direction, underground):
			return {"direction": direction}
	# A body can enclose its own head. Reconstruct one valid contiguous pose
	# only in that exceptional test case; never overlap cells or truncate length.
	reconfigure_length(snake.cells.size())
	return {"repositioned": true}


func reconfigure_length(length: int) -> bool:
	if length < INITIAL_LENGTH or length >= board.columns * board.rows: return false
	var route: Array[Vector2i] = []
	for y in range(board.rows):
		for x in range(board.columns):
			route.append(Vector2i(x if y % 2 == 0 else board.columns - 1 - x, y))
	var cells: Array[Vector2i] = []
	for index in range(length - 1, -1, -1): cells.append(route[index])
	snake.cells.assign(cells)
	snake.direction = route[length] - route[length - 1]
	segment_underground.clear()
	clear_turns()
	# Preserve owed growth, points and wallet. Food is relocated by the caller
	# if the new complete body covers it; no apple collection is synthesized.
	return true

func _spawn_food() -> void:
	var occupied: Array[Vector2i] = snake.cells.duplicate()
	for apple in extra_food: occupied.append(apple.cell)
	var free: Array[Vector2i] = board.free_cells(occupied)
	place_food(free, true)


func place_food(candidates: Array[Vector2i], new_apple: bool = false) -> void:
	if food_in_flight: return
	if food_filter.is_valid(): candidates = candidates.filter(food_filter)
	if not extra_food.is_empty():
		var unique: Array[Vector2i] = []
		var occupied: Dictionary = {}
		for apple in extra_food: occupied[apple.cell] = true
		for at in candidates:
			if not occupied.has(at): unique.append(at)
		candidates = unique
	# A claimed apple's growth already owns the last free cell. Do not spawn
	# another apple there before the owed tail segment materializes.
	if new_apple and candidates.size() <= _pending_growth:
		food = Vector2i(-1, -1)
		return
	food = candidates[_random.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else Vector2i(-1, -1)
	# Occupancy-only relocation preserves the existing apple's kind. Each actual
	# spawn makes one independent decision, never one decision per power-up.
	if new_apple and food != Vector2i(-1, -1):
		food_generation += 1
		food_golden = golden_chance > 0.0 and _golden_ticket()


# Integer percent tickets (1..100); golden_chance carries whole percentage points.
func _golden_ticket() -> bool:
	return _random.randi_range(1, 100) <= clampi(roundi(golden_chance * 100.0), 0, 100)


func claim_food() -> Dictionary:
	if phase != Phase.RUNNING or food_in_flight or food == Vector2i(-1, -1): return {}
	var claimed := {"golden": food_golden, "value": 5 if food_golden else 1, "cell": food}
	food_in_flight = true
	food = Vector2i(-1, -1)
	return claimed


func collect_claimed_food(maximum_length: int = 0) -> int:
	if phase != Phase.RUNNING or not food_in_flight: return 0
	var value: int = _collected_value({"golden": food_golden}, snake.head)
	food_in_flight = false
	score += 1
	# Growth retains the tail on the next legal grid step. Appending a duplicate
	# tail at a sub-cell arrival would create an invalid collision footprint.
	if _record_player_apple(): _queue_apple_growth(maximum_length, apple_growth + _growth_bonus)
	_spawn_food()
	return value


func cancel_food_flight() -> void:
	food_in_flight = false


func collect_ghost_food(cell: Vector2i, generation: int) -> int:
	# The existing food/reservation is the single owner. The helper grants the
	# normal currency/count reward, without player or helper growth.
	if phase != Phase.RUNNING or food_in_flight or food != cell or not board.contains(cell) or generation != food_generation: return 0
	var value: int = _collected_value({"golden": food_golden}, cell)
	score += 1
	food = Vector2i(-1, -1)
	var occupied: Array[Vector2i] = snake.cells.duplicate()
	occupied.append(cell)
	place_food(board.free_cells(occupied), true)
	return value


func enemy_contact_cells() -> Array[Vector2i]:
	if segment_underground.is_empty(): return snake.cells
	var surface: Array[Vector2i] = []
	for index in range(snake.cells.size()):
		if index >= segment_underground.size() or not segment_underground[index]:
			surface.append(snake.cells[index])
	return surface


func extra_at(at: Vector2i) -> int:
	for index in range(extra_food.size()):
		if extra_food[index].cell == at and not extra_food[index].claimed: return index
	return -1

func spawn_extra(occupied: Array[Vector2i], duplicate: bool = false) -> Dictionary:
	var blocked: Array[Vector2i] = occupied.duplicate()
	blocked.append_array(snake.cells)
	blocked.append(food)
	for apple in extra_food: blocked.append(apple.cell)
	var free: Array[Vector2i] = board.free_cells(blocked)
	if food_filter.is_valid(): free = free.filter(food_filter)
	if free.is_empty(): return {}
	_extra_generation += 1
	var apple := {"id": _extra_generation, "cell": free[_random.randi_range(0, free.size()-1)], "golden": _golden_ticket(), "claimed": false}
	extra_food.append(apple)
	if duplicate: apple["duplicate"] = true
	return apple.duplicate()

func collect_extra(id: int, growth: bool = true, maximum_length: int = 0) -> int:
	if phase != Phase.RUNNING: return 0
	for index in range(extra_food.size()):
		if int(extra_food[index].id) != id: continue
		var value: int = _collected_value(extra_food[index], snake.head)
		extra_food.remove_at(index)
		score += 1
		if growth and _record_player_apple(): _queue_apple_growth(maximum_length, apple_growth + _growth_bonus)
		return value
	return 0


func _next_apple_grows() -> bool:
	if apple_drive_enabled and apple_drive_count % 2 == 0: return false
	if compact_level == 0: return true
	# A forecast and the actual pickup use the same ticket without consuming RNG.
	return posmod(hash([_random.state, own_apple_sequence]), 100) >= 10 * compact_level


func _record_player_apple() -> bool:
	var grows := _next_apple_grows()
	# Wachstumsschub only adds to an apple that really grows (compact body and
	# apple drive win first). Own salt keeps it independent of the compact ticket.
	_growth_bonus = 1 if grows and posmod(hash([_random.state, own_apple_sequence, "growth_boost"]), 100) < 10 * growth_boost_level else 0
	own_apple_sequence += 1
	if apple_drive_enabled:
		apple_drive_count += 1
		apple_drive_round_count += 1
	return grows


func _collected_value(apple: Dictionary, at: Vector2i) -> int:
	last_apple_duplicate = bool(apple.get("duplicate", false))
	var value: int = 5 if apple.golden else 1
	return int(apple_promotion.call(value, at)) if apple_promotion.is_valid() else value


func intercept_projectile(at: Vector2i) -> bool:
	return projectile_intercept.is_valid() and bool(projectile_intercept.call(at))

func _queue_apple_growth(maximum_length: int, amount: int = -1) -> void:
	# Include already reserved growth so simultaneous arrivals cannot overshoot.
	# Never remove body cells or growth owed by another mechanic.
	if amount < 0: amount = apple_growth
	if maximum_length > 0:
		amount = mini(amount, maxi(0, maximum_length - snake.cells.size() - _pending_growth))
	_pending_growth += amount

func enemy_target() -> Vector2i:
	return snake.head if enemy_lure == Vector2i(-1, -1) else enemy_lure
