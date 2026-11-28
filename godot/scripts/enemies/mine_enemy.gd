class_name SnakeMineEnemy
extends "res://scripts/enemies/enemy_base.gd"
## A stationary, announced hazard. Every relocation gets a fresh warning.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "mine"
	body_size = Vector2i(2, 2)


func _spawn_candidates(rules) -> Array[Vector2i]:
	var candidates := super._spawn_candidates(rules)
	if not fast_profile: return candidates
	var nearby: Array[Vector2i] = []
	for anchor in candidates:
		var closest: Vector2i = rules.snake.head.clamp(anchor, anchor + body_size - Vector2i.ONE)
		if _manhattan(closest, rules.snake.head) <= Balance.SAFE_HEAD_DISTANCE + 3:
			nearby.append(anchor)
	# Test local placements first, then allow a more distant safe placement.
	for pool in [nearby, candidates]:
		var options: Array[Vector2i] = pool
		for attempt in range(mini(24, options.size())):
			var index := _random.randi_range(0, options.size() - 1)
			var candidate := options[index]
			options.remove_at(index)
			if _spawn_is_safe(candidate, rules): return [candidate]
	return []


func _spawn_is_safe(candidate: Vector2i, rules) -> bool:
	if not super._spawn_is_safe(candidate, rules): return false
	if not fast_profile: return true
	var blocked: Array[Vector2i] = external_danger.duplicate()
	blocked.append_array(body_cells_at(candidate))
	return _escape(rules.snake.cells, rules.snake.direction, rules.queued_turns(), 0, blocked, rules)


func _escape(body: Array[Vector2i], direction: Vector2i, turns: Array[Vector2i], depth: int,
		blocked: Array[Vector2i], rules) -> bool:
	if depth == 5: return true
	for heading in CARDINALS:
		if heading == -direction or (depth < turns.size() and heading != turns[depth]): continue
		var target := body[0] + heading
		if not rules.board.contains(target) or target in blocked or target in body: continue
		var next := body.duplicate()
		next.push_front(target)
		if _escape(next, heading, turns, depth + 1, blocked, rules): return true
	return false


func _activate(_rules) -> void:
	phase = "active"
	phase_left = Balance.MINE_ACTIVE_SECONDS
	next_cell = cell


func _active_tick(delta: float, _rules, _result: Dictionary) -> void:
	if _countdown(delta):
		_hide("cooldown", attack_seconds(Balance.MINE_COOLDOWN_SECONDS))
