class_name SnakeWormNavigation
extends RefCounted
## Bounded search of full articulated bodies, never a point-sized head search.
const Balance = preload("res://scripts/enemies/boss_balance.gd")
const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


static func candidate_path(path: Array[Vector2i], direction: Vector2i,
		columns: int, rows: int, blocked: Dictionary, parent_validated: bool = false, segment_count: int = Balance.SEGMENT_COUNT) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if path.size() < 2 or not CARDINALS.has(direction) or direction == path[1] - path[0]:
		return result
	result = path.duplicate()
	result.push_front(path[0] + direction)
	result.pop_back()
	if not parent_validated and not geometry_is_valid(result, columns, rows, segment_count):
		return []
	if parent_validated:
		var head: Vector2i = result[0]
		if head.x < 0 or head.y < 0 or head.x + Balance.SEGMENT_SIZE > columns or head.y + Balance.SEGMENT_SIZE > rows:
			return []
		if not _parts_do_not_overlap(result, segment_count):
			return []
	for index in range(segment_count):
		var anchor: Vector2i = result[index * Balance.SEGMENT_PATH_SPACING]
		if blocked.size() <= 9:
			for obstacle: Vector2i in blocked:
				if obstacle.x >= anchor.x and obstacle.x < anchor.x + Balance.SEGMENT_SIZE and obstacle.y >= anchor.y and obstacle.y < anchor.y + Balance.SEGMENT_SIZE:
					return []
			continue
		for y in range(Balance.SEGMENT_SIZE):
			for x in range(Balance.SEGMENT_SIZE):
				if blocked.has(anchor + Vector2i(x, y)):
					return []
	return result


static func geometry_is_valid(path: Array[Vector2i], columns: int, rows: int, segment_count: int = Balance.SEGMENT_COUNT) -> bool:
	var length: int = (segment_count - 1) * Balance.SEGMENT_PATH_SPACING + 1
	if path.size() != length:
		return false
	for index in range(path.size()):
		var at: Vector2i = path[index]
		if at.x < 0 or at.y < 0 or at.x + Balance.SEGMENT_SIZE > columns or at.y + Balance.SEGMENT_SIZE > rows:
			return false
		if index > 0 and _distance(at, path[index - 1]) != 1:
			return false
	return _parts_do_not_overlap(path, segment_count)


static func _parts_do_not_overlap(path: Array[Vector2i], segment_count: int = Balance.SEGMENT_COUNT) -> bool:
	for first in range(segment_count):
		var a: Vector2i = path[first * Balance.SEGMENT_PATH_SPACING]
		for second in range(first + 2, segment_count):
			var b: Vector2i = path[second * Balance.SEGMENT_PATH_SPACING]
			if absi(a.x - b.x) < Balance.SEGMENT_SIZE and absi(a.y - b.y) < Balance.SEGMENT_SIZE:
				return false
	return true


static func find_route(path: Array[Vector2i], heading: Vector2i, target: Vector2i,
		columns: int, rows: int, blocked: Dictionary, first_directions: Array[Vector2i],
		recent: Array[Vector2i], segment_count: int = Balance.SEGMENT_COUNT,
		node_limit: int = Balance.NAVIGATION_NODE_LIMIT) -> Dictionary:
	var visits: Dictionary = {}
	if not geometry_is_valid(path, columns, rows, segment_count):
		return {"route": [], "expanded": 0, "depth": 0, "score": INF}
	for at: Vector2i in recent:
		visits[at] = int(visits.get(at, 0)) + 1
	var beam: Array[Dictionary] = [{"path": path, "heading": heading,
		"route": [], "cost": 0.0, "score": 0.0}]
	var visited: Dictionary = {hash(path): true}
	var best: Dictionary = {}
	var expanded: int = 0
	for depth in range(Balance.NAVIGATION_DEPTH):
		var following: Array[Dictionary] = []
		for node: Dictionary in beam:
			var current_heading: Vector2i = node["heading"]
			var choices: Array[Vector2i] = [current_heading,
				Vector2i(-current_heading.y, current_heading.x), Vector2i(current_heading.y, -current_heading.x)]
			if depth == 0:
				choices = first_directions
			for direction: Vector2i in choices:
				if expanded >= node_limit:
					break
				expanded += 1
				var next: Array[Vector2i] = candidate_path(node["path"], direction, columns, rows, blocked, true, segment_count)
				if next.is_empty():
					continue
				var key: int = hash(next)
				if visited.has(key):
					continue
				visited[key] = true
				var route: Array = node["route"].duplicate()
				route.append(next[0])
				var cost: float = float(node["cost"]) + (0.15 if direction != current_heading else 0.0)
				cost += float(visits.get(next[0], 0)) * Balance.NAVIGATION_VISIT_PENALTY
				for earlier in node["route"]:
					if earlier == next[0]:
						cost += Balance.NAVIGATION_VISIT_PENALTY
				var score: float = float(_distance(next[0] + Vector2i.ONE, target)) + cost
				following.append({"path": next, "heading": direction, "route": route,
					"cost": cost, "score": score})
		if following.is_empty():
			break
		following.sort_custom(func(a: Dictionary, b: Dictionary): return float(a["score"]) < float(b["score"]))
		beam = following.slice(0, Balance.NAVIGATION_BEAM_WIDTH)
		best = beam[0]
		if expanded >= node_limit:
			break
	return {"route": best.get("route", []).duplicate(), "expanded": expanded,
		"depth": best.get("route", []).size(), "score": float(best.get("score", INF))}


static func escape_region_is_open(head: Vector2i, length: int, hazards: Dictionary,
		columns: int, rows: int) -> bool:
	if hazards.has(head):
		return false
	var required: int = maxi(Balance.ESCAPE_MIN_REGION_CELLS, length + Balance.ESCAPE_LENGTH_MARGIN_CELLS)
	var free_cells: int = columns * rows
	for spot: Vector2i in hazards:
		if spot.x >= 0 and spot.y >= 0 and spot.x < columns and spot.y < rows:
			free_cells -= 1
	if free_cells < required:
		return false
	# More than half of all free cells is necessarily the largest component.
	# Stop this common open-board flood early without weakening that proof.
	var majority: int = maxi(required, free_cells / 2 + 1)
	var component: Array[Vector2i] = flood(head, hazards, columns, rows, majority)
	if component.size() < required:
		return false
	if component.size() >= majority:
		return true
	# A little enclosed ring can support a short Snake circling indefinitely.
	# It still fails if the large usable outside component has been cut off.
	var seen: Dictionary = {}
	for at: Vector2i in component:
		seen[at] = true
	for y in range(rows):
		for x in range(columns):
			var at := Vector2i(x, y)
			if seen.has(at) or hazards.has(at):
				continue
			var other: Array[Vector2i] = flood(at, hazards, columns, rows, component.size() + 1)
			if other.size() > component.size():
				return false
			for visited_cell: Vector2i in other:
				seen[visited_cell] = true
	return true


static func terminal_space_is_usable(body: Array[Vector2i], hazards: Dictionary,
		columns: int, rows: int) -> bool:
	var blocked: Dictionary = hazards.duplicate()
	# The next non-growth step releases the tail; every other real segment
	# remains occupied. The time search has already simulated earlier releases.
	for index in range(1, maxi(1, body.size() - 1)):
		blocked[body[index]] = true
	return flood(body[0], blocked, columns, rows, Balance.ESCAPE_TERMINAL_FREE_CELLS).size() >= Balance.ESCAPE_TERMINAL_FREE_CELLS


static func flood(origin: Vector2i, blocked: Dictionary, columns: int, rows: int,
		limit: int = 0) -> Array[Vector2i]:
	var frontier: Array[Vector2i] = []
	if origin.x < 0 or origin.y < 0 or origin.x >= columns or origin.y >= rows or blocked.has(origin):
		return frontier
	frontier.append(origin)
	var seen: Dictionary = {origin: true}
	var cursor: int = 0
	while cursor < frontier.size():
		var current: Vector2i = frontier[cursor]
		cursor += 1
		for direction: Vector2i in CARDINALS:
			var next: Vector2i = current + direction
			if next.x < 0 or next.y < 0 or next.x >= columns or next.y >= rows or seen.has(next) or blocked.has(next):
				continue
			seen[next] = true
			frontier.append(next)
			if limit > 0 and frontier.size() >= limit:
				return frontier
	return frontier


static func _distance(first: Vector2i, second: Vector2i) -> int:
	return absi(first.x - second.x) + absi(first.y - second.y)
