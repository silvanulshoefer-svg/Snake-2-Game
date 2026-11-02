class_name SnakeIllusionistEnemy
extends "res://scripts/enemies/advanced_enemy_base.gd"
## Finite, reserved decoys. The controller alone resolves player-head pickups.

var fake_apples: Array[Dictionary] = []
var _steps: int = 0
var _create_left: float = 0.0


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "illusionist"
	body_size = Vector2i(2, 2)


func start(rules) -> void:
	fake_apples.clear()
	super.start(rules)


func _activate(rules) -> void:
	phase = "active"
	_steps = 0
	_create_left = attack_seconds(Balance.ILLUSIONIST_CREATE_INTERVAL_SECONDS)
	phase_left = movement_seconds(Balance.ILLUSIONIST_STEP_SECONDS)
	next_cell = _plan_mobile(rules, true)


func advance_time(delta: float, rules) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0:
		return {"lethal": false, "food_stolen": false}
	for index in range(fake_apples.size() - 1, -1, -1):
		fake_apples[index]["remaining"] = maxf(0.0, float(fake_apples[index]["remaining"]) - delta)
		if float(fake_apples[index]["remaining"]) <= TIME_EPSILON_SECONDS:
			fake_apples.remove_at(index)
	return super.advance_time(delta, rules)


func _active_tick(delta: float, rules, _result: Dictionary) -> void:
	_create_left = maxf(0.0, _create_left - delta)
	if _create_left <= TIME_EPSILON_SECONDS:
		_create_fake_apples(rules)
		_create_left = attack_seconds(Balance.ILLUSIONIST_CREATE_INTERVAL_SECONDS)
	if _countdown(delta):
		if _move_mobile(rules):
			_steps += 1
		next_cell = _plan_mobile(rules, _steps % Balance.ILLUSIONIST_TURN_STEPS == 0)
		phase_left = movement_seconds(Balance.ILLUSIONIST_STEP_SECONDS)


func _create_fake_apples(rules) -> void:
	var free: Array[Vector2i] = []
	var reserved: Array[Vector2i] = reserved_cells()
	for y in range(rules.board.rows):
		for x in range(rules.board.columns):
			var spot := Vector2i(x, y)
			if not rules.snake.cells.has(spot) and spot != rules.food and not reserved.has(spot) and not external_reserved.has(spot) and _fake_spawn_has_warning_distance(spot, rules):
				free.append(spot)
	var count: int = mini(Balance.FAKE_APPLE_BATCH_COUNT, Balance.FAKE_APPLE_MAX_COUNT - fake_apples.size())
	for index in range(count):
		if free.is_empty():
			break
		var selected: int = _random.randi_range(0, free.size() - 1)
		fake_apples.append({"cell": free[selected], "remaining": Balance.FAKE_APPLE_LIFETIME_SECONDS,
			"duration": Balance.FAKE_APPLE_LIFETIME_SECONDS})
		free.remove_at(selected)


func _fake_spawn_has_warning_distance(spot: Vector2i, rules) -> bool:
	if _manhattan(spot, rules.snake.head) < Balance.SAFE_HEAD_DISTANCE:
		return false
	for distance in range(1, Balance.SAFE_FORWARD_CELLS + 1):
		if spot == rules.snake.head + rules.snake.direction * distance:
			return false
	return true


func consume_head_contact(head: Vector2i) -> int:
	for index in range(fake_apples.size() - 1, -1, -1):
		if fake_apples[index]["cell"] == head and float(fake_apples[index]["remaining"]) > 0.0:
			fake_apples.remove_at(index)
			return Balance.FAKE_APPLE_WALLET_PENALTY
	return 0


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = super.reserved_cells()
	for fake: Dictionary in fake_apples:
		_append_unique(result, fake["cell"])
	return result


func snapshot() -> Dictionary:
	var result: Dictionary = super.snapshot()
	result["fake_apples"] = fake_apples.duplicate(true)
	var boundary: float = float(result["phase_left"])
	if phase == "active":
		boundary = minf(boundary, _create_left)
	for fake: Dictionary in fake_apples:
		var remaining: float = float(fake["remaining"])
		boundary = remaining if boundary <= 0.0 else minf(boundary, remaining)
		result["effect_cells"].append({"cell": fake["cell"], "kind": "fake_apple", "phase": "active",
			"remaining": remaining, "duration": float(fake["duration"])})
	result["phase_left"] = boundary
	return result
