extends RefCounted
## Passive state for the eight-ability pack. Only durable counters cross the shop boundary.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const IDS := ["chain_lightning", "bomb_tail", "shedding", "shield_drone", "golden_harvest", "discount_hunter", "apple_duplicator", "wormhole"]
const CHAIN := [0.0, 12.0, 10.0, 8.0]
const BOMB := [0.0, 15.0, 12.0, 9.0]
const DRONE := [0.0, 15.0, 12.0, 10.0]
const HARVEST := [0, 12, 9, 6]
const WORM_USES := [0, 1, 3, -1]
const DUPLICATION := [0.0, 0.75, 0.8, 0.85]
const MAX_DUPLICATES := 8
signal enemy_blast_hit(cell: Vector2i)
signal activated(id: String)

var levels: Dictionary = {}
var clocks: Dictionary = {}
var harvested := 0
var drone_charges := 0
var bombs: Array[Dictionary] = []
var gates: Array[Vector2i] = []
var gate_retry := 0.0
var gate_layout_level := 0
var gate_used := 0
var gate_cooldown := 0.0
var shedding_grace := 0.0
var effects: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var chain_checked := false


func configure(manager) -> void:
	for id in IDS:
		var level: int = manager.ability_level(id)
		var previous: int = levels.get(id, 0)
		if previous == level: continue
		if level == 0:
			levels.erase(id)
			clocks.erase(id)
		else:
			levels[id] = level
		match id:
			"chain_lightning": _configure_clock(id, previous, CHAIN[level])
			"bomb_tail": _configure_clock(id, previous, BOMB[level])
			"wormhole":
				gate_retry = 0.0
				if level == 0: gates.clear()
			"golden_harvest":
				harvested = mini(harvested, HARVEST[level] - 1) if level > 0 else 0
			"shield_drone":
				drone_charges = level if previous == 0 else clampi(drone_charges + level - previous, 0, level)
				if drone_charges > 0: clocks.erase(id)
	if not levels.has("bomb_tail"): bombs.clear()


func _configure_clock(id: String, previous: int, duration: float) -> void:
	if duration > 0.0:
		clocks[id] = duration if previous == 0 else minf(duration, float(clocks.get(id, duration)))


func reset() -> void:
	levels.clear()
	clocks.clear()
	harvested = 0
	drone_charges = 0
	clear_transients()


func clear_transients() -> void:
	bombs.clear()
	gates.clear()
	gate_retry = 0.0
	gate_used = 0
	gate_cooldown = 0.0
	shedding_grace = 0.0
	effects.clear()


func advance(seconds: float, rules, director, event_cells: Array[Vector2i] = []) -> void:
	if seconds <= 0.0: return
	shedding_grace = maxf(0.0, shedding_grace - seconds)
	for id in clocks:
		clocks[id] = maxf(0.0, float(clocks[id]) - seconds)
	for index in range(effects.size() - 1, -1, -1):
		effects[index].left -= seconds
		if effects[index].left <= 0.0: effects.remove_at(index)
	if levels.has("shield_drone") and drone_charges == 0 and ready("shield_drone"):
		drone_charges = levels.shield_drone
		clocks.erase("shield_drone")
	if ready("chain_lightning") and not chain_checked:
		chain_checked = true
		var hits: Array[Vector2i] = director.chain_stun(rules.snake.head, levels.chain_lightning, 4.0, 1.5)
		if not hits.is_empty():
			var origin: Vector2i = rules.snake.head
			for hit in hits:
				effect("chain_lightning_impact", hit, 54.0)
				effect("chain_lightning_bolt", origin, 35.0, hit)
				origin = hit
			clocks.chain_lightning = CHAIN[levels.chain_lightning]
			activated.emit("chain_lightning")
	for index in range(bombs.size() - 1, -1, -1):
		var bomb: Dictionary = bombs[index]
		bomb.left -= seconds
		if bomb.left > 0.0: continue
		var area: Array[Vector2i] = []
		for x in range(-bomb.radius, bomb.radius + 1):
			for y in range(-bomb.radius, bomb.radius + 1):
				var offset := Vector2i(x, y)
				if offset.length_squared() <= bomb.radius * bomb.radius and rules.board.contains(bomb.cell + offset):
					area.append(bomb.cell + offset)
		for hit in director.resolve_bomb_blast(area): enemy_blast_hit.emit(hit.cell)
		if bomb.stun: director.stun_survivors(area, 2.0)
		effect("bomb_tail_explosion", bomb.cell, (2.0 * bomb.radius + 1.0) * Layout.CELL_SIZE, Vector2i(-1, -1), 0.42)
		bombs.remove_at(index)
	gate_cooldown = maxf(0.0, gate_cooldown - seconds)
	gate_retry -= seconds
	prepare_gates(rules, director, event_cells)


func gate_size() -> Vector2i:
	return [Vector2i.ONE, Vector2i.ONE, Vector2i(2, 1), Vector2i(2, 2)][int(levels.get("wormhole", 0))]


func gate_cells(anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in gate_size().y:
		for x in gate_size().x:
			cells.append(anchor + Vector2i(x, y))
	return cells


func gate_index(cell: Vector2i) -> int:
	for index in gates.size():
		if Rect2i(gates[index], gate_size()).has_point(cell): return index
	return -1


func _safe_gate(anchor: Vector2i, bounds: Rect2i, blocked: Dictionary) -> bool:
	for cell in gate_cells(anchor):
		if not bounds.has_point(cell) or blocked.has(cell): return false
	return true


func prepare_gates(rules, director, event_cells: Array[Vector2i] = []) -> void:
	var level := int(levels.get("wormhole", 0))
	if level == 0 or (gates.size() == 2 and gate_layout_level == level) or gate_retry > 0.0: return
	gate_retry = 0.5
	var blocked := {}
	for occupied in [director.reserved_cells(), director.danger_cells(), event_cells]:
		for cell: Vector2i in occupied:
			blocked[cell] = true
			for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				blocked[cell + direction] = true
	for cell: Vector2i in rules.snake.cells: blocked[cell] = true
	blocked[rules.food] = true
	for apple in rules.extra_food: blocked[apple.cell] = true
	var middle: int = rules.board.columns >> 1
	var bounds := [
		Rect2i(3, 3, middle - 3, rules.board.rows - 6),
		Rect2i(middle, 3, rules.board.columns - middle - 3, rules.board.rows - 6),
	]
	if gates.size() == 2 and _safe_gate(gates[0], bounds[0], blocked) and _safe_gate(gates[1], bounds[1], blocked):
		gate_layout_level = level
		return
	gates.clear()
	var replacements: Array[Vector2i] = []
	for half: Rect2i in bounds:
		var candidates: Array[Vector2i] = []
		for y in range(half.position.y, half.end.y):
			for x in range(half.position.x, half.end.x):
				var anchor := Vector2i(x, y)
				if _safe_gate(anchor, half, blocked): candidates.append(anchor)
		if candidates.is_empty(): return
		replacements.append(candidates[rng.randi_range(0, candidates.size() - 1)])
	gates.assign(replacements)
	gate_layout_level = level


func gate_available() -> bool:
	var level := int(levels.get("wormhole", 0))
	return level > 0 and (level == 3 or gate_used < WORM_USES[level])


func use_gate() -> void:
	gate_used += 1
	gate_cooldown = 0.35



func ready(id: String) -> bool:
	return levels.has(id) and float(clocks.get(id, 0.0)) <= 0.000000001


func next_boundary() -> float:
	var boundary := INF
	for left: float in clocks.values():
		if left > 0.000000001: boundary = minf(boundary, left)
	for bomb in bombs:
		if bomb.left > 0.000000001: boundary = minf(boundary, bomb.left)
	return boundary


func leave_tail(cell: Vector2i) -> void:
	if not ready("bomb_tail"): return
	var level: int = levels.bomb_tail
	bombs.append({"cell": cell, "left": 0.9, "radius": 2 if level == 1 else 3, "stun": level == 3})
	clocks.bomb_tail = BOMB[level]
	activated.emit("bomb_tail")


func intercept(cell: Vector2i) -> bool:
	if drone_charges <= 0: return false
	drone_charges -= 1
	effect("shield_drone_impact", cell, 55.0)
	if drone_charges == 0: clocks.shield_drone = DRONE[levels.shield_drone]
	return true


func promote(value: int, at: Vector2i) -> int:
	if not levels.has("golden_harvest"): return value
	harvested += 1
	if harvested < HARVEST[levels.golden_harvest]: return value
	harvested = 0
	effect("golden_harvest_effect", at, 70.0)
	activated.emit("golden_harvest")
	return 5


func duplicate_apple(rules, director) -> void:
	if not levels.has("apple_duplicator") or rng.randf() >= DUPLICATION[levels.apple_duplicator]: return
	var count := 0
	for apple in rules.extra_food:
		if apple.get("duplicate", false): count += 1
	if count >= MAX_DUPLICATES: return
	var excluded: Array[Vector2i] = director.reserved_cells()
	excluded.append_array(director.danger_cells())
	for anchor in gates: excluded.append_array(gate_cells(anchor))
	var apple: Dictionary = rules.spawn_extra(excluded, true)
	if not apple.is_empty():
		effect("apple_duplicator_effect", apple.cell, 58.0)
		activated.emit("apple_duplicator")


func free_cells(rules, director) -> Array[Vector2i]:
	var occupied: Array[Vector2i] = director.reserved_cells()
	occupied.append_array(director.danger_cells())
	occupied.append_array(rules.snake.cells)
	occupied.append(rules.food)
	for apple in rules.extra_food: occupied.append(apple.cell)
	return rules.board.free_cells(occupied)


func exit_for(entry: Vector2i, heading: Vector2i, rules, director) -> Vector2i:
	if gates.size() != 2: return entry
	var index := gate_index(entry)
	if index < 0 or not gate_available() or gate_cooldown > 0.0: return entry
	var exit: Vector2i = gates[1 - index] + entry - gates[index]
	var onward: Vector2i = exit + heading
	if exit == rules.snake.head or onward == entry or not rules.board.contains(onward): return entry
	if rules.snake.cells.has(exit) or rules.snake.cells.has(onward): return entry
	if director.is_cell_reserved(exit) or director.is_cell_reserved(onward): return entry
	var cells: Array[Vector2i] = [exit, onward]
	return entry if director.hits_snake(cells) else exit


func effect(asset: String, cell: Vector2i, size: float, target: Vector2i = Vector2i(-1, -1), duration: float = 0.27) -> void:
	effects.append({"asset": asset, "cell": cell, "size": size, "target": target, "left": duration, "duration": duration})


func hud_state() -> Dictionary:
	var state := {}
	if levels.has("wormhole"):
		var level := int(levels.wormhole)
		state.wormhole = "∞" if level == 3 else "%d/%d" % [maxi(0, WORM_USES[level] - gate_used), WORM_USES[level]]
	if levels.has("shield_drone"): state["shield_drone"] = "%d/%d" % [drone_charges, levels.shield_drone]
	if levels.has("golden_harvest"): state["golden_harvest"] = "%d/%d" % [harvested, HARVEST[levels.golden_harvest]]
	return state


func checkpoint() -> Dictionary:
	return {"clocks": clocks.duplicate(), "harvested": harvested, "gate_used": gate_used, "drone": drone_charges, "rng": str(rng.state)}


func restore(data: Dictionary) -> void:
	var uses: Variant = data.get("gate_used", 0)
	if uses is int or (uses is float and is_finite(uses)): gate_used = clampi(int(uses), 0, 1000000)
	if data.get("clocks") is Dictionary:
		for id in clocks:
			var value: Variant = data.clocks.get(id)
			if (value is float or value is int) and is_finite(float(value)): clocks[id] = clampf(float(value), 0.0, float(clocks[id]))
	var harvest: Variant = data.get("harvested")
	if harvest is int or harvest is float: harvested = clampi(int(harvest), 0, maxi(0, HARVEST[int(levels.get("golden_harvest", 0))] - 1))
	var drone: Variant = data.get("drone")
	if (drone is int or drone is float) and levels.has("shield_drone"):
		drone_charges = clampi(int(drone), 0, levels.shield_drone)
		if drone_charges == 0:
			var remaining: Variant = data.get("clocks", {}).get("shield_drone") if data.get("clocks") is Dictionary else null
			clocks.shield_drone = clampf(float(remaining), 0.0, DRONE[levels.shield_drone]) if remaining is int or remaining is float else DRONE[levels.shield_drone]
	var random_state: Variant = data.get("rng")
	if random_state is String and random_state.is_valid_int(): rng.state = random_state.to_int()
