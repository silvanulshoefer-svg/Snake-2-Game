class_name SnakeChaserEnemy
extends "res://scripts/enemies/enemy_base.gd"
## Eight-way pursuit on grid anchors; diagonals take sqrt(2) as long.
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i(1,1), Vector2i(-1,1), Vector2i(-1,-1), Vector2i(1,-1)]
var _step_seconds: float = 0.0

func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "chaser"
	body_size = Vector2i(2, 2)

func configure_difficulty(id: String) -> void:
	super(id)
	body_size = Vector2i(3, 3) if extreme else Vector2i(2, 2)

func movement_seconds(seconds: float) -> float:
	return Difficulty.chaser_step(seconds, fast_profile)


func _activate(rules) -> void:
	phase = "active"
	_plan_step(rules)

func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	if not _countdown(delta): return
	_move_planned(rules)
	_plan_step(rules)

func _plan_step(rules) -> void:
	next_cell = _plan_towards(_target_for(rules), rules)
	_step_seconds = movement_seconds(Balance.CHASER_STEP_SECONDS) * maxf(1.0, Vector2(next_cell-cell).length())
	phase_left = _step_seconds

func _heading_for_target(target: Vector2i) -> Vector2i:
	var offset: Vector2i = target-cell
	return offset if target != NO_CELL and offset != Vector2i.ZERO and absi(offset.x) <= 1 and absi(offset.y) <= 1 else heading

func _edge_clear(origin: Vector2i, destination: Vector2i, rules, allow_head: bool) -> bool:
	if not super._can_move(destination, rules, allow_head): return false
	var offset: Vector2i = destination-origin
	# Both swept side strips must fit too; never cut a blocked corner.
	if offset.x != 0 and offset.y != 0:
		return super._can_move(origin+Vector2i(offset.x,0), rules, allow_head) and super._can_move(origin+Vector2i(0,offset.y), rules, allow_head)
	return true

func _move_planned(rules, allow_head: bool = true) -> void:
	var offset: Vector2i = next_cell-cell
	if offset != Vector2i.ZERO and absi(offset.x) <= 1 and absi(offset.y) <= 1 and _edge_clear(cell,next_cell,rules,allow_head):
		heading = offset
		cell = next_cell

func _plan_towards(target: Vector2i, rules, allow_head: bool = true) -> Vector2i:
	# A* on whole-footprint anchors; return one edge and replan against live
	# occupancy next time. Euclidean cost keeps diagonals honest.
	var goal := Vector2i(clampi(target.x,0,rules.board.columns-body_size.x), clampi(target.y,0,rules.board.rows-body_size.y))
	var limit := Vector2i(rules.board.columns-body_size.x, rules.board.rows-body_size.y)
	var blocked: Dictionary = {}
	var obstacles: Array[Vector2i] = external_reserved.duplicate()
	obstacles.append_array(rules.snake.cells.slice(1 if allow_head else 0))
	for spot in obstacles:
		for y in range(maxi(0,spot.y-body_size.y+1),mini(limit.y,spot.y)+1):
			for x in range(maxi(0,spot.x-body_size.x+1),mini(limit.x,spot.x)+1): blocked[Vector2i(x,y)] = true
	# A target inside the Snake's neck is not a reachable anchor. Select the
	# closest legal anchor first instead of exhausting the board every step.
	if blocked.has(goal):
		var found: bool = false
		var nearest_goal: Vector2i = goal
		for radius in range(1,maxi(rules.board.columns,rules.board.rows)):
			var distance: float = INF
			for y in range(maxi(0,goal.y-radius),mini(limit.y,goal.y+radius)+1):
				for x in range(maxi(0,goal.x-radius),mini(limit.x,goal.x+radius)+1):
					var at := Vector2i(x,y)
					var d: float = Vector2(at-goal).length_squared()
					if not blocked.has(at) and d < distance:
						nearest_goal = at
						distance = d
						found = true
			if found: break
		if not found: return cell
		goal = nearest_goal
	var open: Array[Vector2i] = [cell]
	var costs: Dictionary = {cell: 0.0}
	var first: Dictionary = {cell: cell}
	var closed: Dictionary = {}
	var nearest: Vector2i = cell
	while not open.is_empty():
		var index: int = 0
		for i in range(1,open.size()):
			if float(costs[open[i]])+Vector2(open[i]-goal).length() < float(costs[open[index]])+Vector2(open[index]-goal).length(): index = i
		var current: Vector2i = open[index]
		open.remove_at(index)
		if current == goal: return first[current]
		closed[current] = true
		if Vector2(current-goal).length_squared() < Vector2(nearest-goal).length_squared(): nearest = current
		for offset in DIRECTIONS:
			var candidate: Vector2i = current+offset
			if closed.has(candidate) or not _path_edge_clear(current,candidate,blocked,limit): continue
			var cost: float = float(costs[current])+Vector2(offset).length()
			if costs.has(candidate) and float(costs[candidate]) <= cost: continue
			costs[candidate] = cost
			first[candidate] = candidate if current == cell else first[current]
			if not open.has(candidate): open.append(candidate)
	return first[nearest]

func _path_edge_clear(origin: Vector2i, destination: Vector2i, blocked: Dictionary, limit: Vector2i) -> bool:
	if destination.x < 0 or destination.y < 0 or destination.x > limit.x or destination.y > limit.y or blocked.has(destination): return false
	var offset: Vector2i = destination-origin
	return offset.x == 0 or offset.y == 0 or (not blocked.has(origin+Vector2i(offset.x,0)) and not blocked.has(origin+Vector2i(0,offset.y)))

func _target_for(rules) -> Vector2i:
	if rules.enemy_lure != NO_CELL: return rules.enemy_lure
	var target: Vector2i = rules.snake.head
	for distance in range(1,Balance.CHASER_LOOKAHEAD_CELLS+1):
		var candidate: Vector2i = rules.snake.head+rules.snake.direction*distance
		if not rules.board.contains(candidate): break
		target = candidate
	return target

func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result.merge({"compact_chaser": true, "move_seconds": _step_seconds, "step_seconds": _step_seconds,
		"move_progress": clampf(1.0-phase_left/maxf(_step_seconds,0.000001),0.0,1.0)})
	return result
