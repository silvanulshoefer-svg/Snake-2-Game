class_name SnakeEnemyDirector
extends RefCounted
## Round actors and real-time reinforcement scheduling. No Snake mutations.
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Beetle = preload("res://scripts/enemies/beetle_enemy.gd")
const Chaser = preload("res://scripts/enemies/chaser_enemy.gd")
const Bomb = preload("res://scripts/enemies/bomb_enemy.gd")
const Thief = preload("res://scripts/enemies/thief_enemy.gd")
const Frost = preload("res://scripts/enemies/frost_enemy.gd")
const Laser = preload("res://scripts/enemies/laser_enemy.gd")
const Teleport = preload("res://scripts/enemies/teleport_enemy.gd")
const Spider = preload("res://scripts/enemies/spider_enemy.gd")
const Poison = preload("res://scripts/enemies/poison_enemy.gd")
const ElectricBeetle = preload("res://scripts/enemies/electric_beetle_enemy.gd")
const ProjectileHunter = preload("res://scripts/enemies/projectile_hunter_enemy.gd")
const Rammer = preload("res://scripts/enemies/rammer_enemy.gd")
const ShadowSnake = preload("res://scripts/enemies/shadow_snake_enemy.gd")
const Illusionist = preload("res://scripts/enemies/illusionist_enemy.gd")
const Arsonist = preload("res://scripts/enemies/arsonist_enemy.gd")
const GravityCore = preload("res://scripts/enemies/gravity_core_enemy.gd")
const Summoner = preload("res://scripts/enemies/summoner_enemy.gd")
const MachineWorm = preload("res://scripts/enemies/machine_worm_boss.gd")
const ChaosHydra = preload("res://scripts/enemies/chaos_hydra_boss.gd")
var enemy: RefCounted = null
var actors: Array[RefCounted] = []
var player_step_seconds: float = 0.12
var _random := RandomNumberGenerator.new()
var _round: int = 0
var _round_elapsed: float = 0.0
var _reinforced: bool = false

func _init(random_seed: int = -1) -> void:
	if random_seed < 0:
		_random.randomize()
	else:
		_random.seed = random_seed

func _create_actor(id: String):
	var seed_value: int = _random.randi()
	match id:
		"mine": return Mine.new(seed_value)
		"beetle": return Beetle.new(seed_value)
		"chaser": return Chaser.new(seed_value)
		"bomb": return Bomb.new(seed_value)
		"thief": return Thief.new(seed_value)
		"frost": return Frost.new(seed_value)
		"laser": return Laser.new(seed_value)
		"teleport": return Teleport.new(seed_value)
		"spider": return Spider.new(seed_value)
		"poison": return Poison.new(seed_value)
		"electric_beetle": return ElectricBeetle.new(seed_value)
		"projectile_hunter": return ProjectileHunter.new(seed_value)
		"rammer": return Rammer.new(seed_value)
		"shadow_snake": return ShadowSnake.new(seed_value)
		"illusionist": return Illusionist.new(seed_value)
		"arsonist": return Arsonist.new(seed_value)
		"gravity_core": return GravityCore.new(seed_value)
		"summoner": return Summoner.new(seed_value)
		"machine_worm": return MachineWorm.new(seed_value)
		"chaos_hydra": return ChaosHydra.new(seed_value)
	return null

func start_round(number: int, rules) -> void:
	clear()
	_round = number
	enemy = _create_actor(Balance.enemy_id_for_round(number))
	if enemy != null:
		actors.append(enemy)
		_configure_actor(enemy)
		enemy.start(rules)

func _configure_actor(actor) -> void:
	if actor.has_method("set_player_step_seconds"):
		actor.set_player_step_seconds(player_step_seconds)

func clear() -> void:
	for actor in actors:
		if actor.has_method("clear"):
			actor.clear()
	actors.clear()
	enemy = null
	_round = 0
	_round_elapsed = 0.0
	_reinforced = false

func begin_boss_fight(rules) -> bool:
	if _round not in [10, 20] or enemy == null or not enemy.has_method("begin_fight"):
		return false
	_configure_actor(enemy)
	return enemy.begin_fight(rules)

func _other_cells(actor, danger_only: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for other in actors:
		if other == actor:
			continue
		var cells: Array[Vector2i] = other.danger_cells() if danger_only else other.reserved_cells()
		for spot in cells:
			if spot not in result:
				result.append(spot)
	return result

func _set_other_occupancy(actor) -> void:
	actor.external_reserved = _other_cells(actor)
	actor.external_danger = _other_cells(actor, true)

func synchronize_round_time(seconds: float, rules) -> void:
	if not is_finite(seconds) or seconds < 0.0:
		return
	_round_elapsed = maxf(_round_elapsed, seconds)
	for actor in actors:
		if actor.has_method("set_round_elapsed_seconds"):
			actor.set_round_elapsed_seconds(_round_elapsed)
	if _round not in [7, 11] or _reinforced or _round_elapsed + 0.000000001 < Balance.SECOND_ACTOR_AFTER_SECONDS:
		return
	_reinforced = true
	var second = _create_actor(Balance.enemy_id_for_round(_round))
	_set_other_occupancy(second)
	actors.append(second)
	second.start(rules)

func advance_time(delta: float, rules, round_elapsed_seconds: float = -1.0,
		snake_stopped: bool = false, protected_contact: bool = false) -> Dictionary:
	var result: Dictionary = {"lethal": false, "food_stolen": false}
	if enemy == null or not is_finite(delta) or delta <= 0.0:
		return result
	if hits_snake(rules.enemy_contact_cells()):
		result["lethal"] = true
		if not protected_contact: return result
	for actor in actors:
		_set_other_occupancy(actor)
		_configure_actor(actor)
		if actor.has_method("set_round_elapsed_seconds"):
			var slice_start: float = round_elapsed_seconds - delta if round_elapsed_seconds >= 0.0 else _round_elapsed
			actor.set_round_elapsed_seconds(maxf(_round_elapsed, slice_start))
		if actor.has_method("set_snake_stopped"):
			actor.set_snake_stopped(snake_stopped)
		# Only the two bosses have contact-first aborts inside their tick. Their
		# optional shield flag preserves clocks/attacks without altering any phase.
		var events: Dictionary = actor.advance_time(delta, rules, true) if protected_contact and actor.has_method("begin_fight") else actor.advance_time(delta, rules)
		result["lethal"] = bool(result["lethal"]) or bool(events.get("lethal", false))
		result["food_stolen"] = bool(result["food_stolen"]) or bool(events.get("food_stolen", false))
		if bool(result["lethal"]) and not protected_contact:
			return result
	# A newly appearing actor receives its complete warning after this slice.
	synchronize_round_time(round_elapsed_seconds if round_elapsed_seconds >= 0.0 else _round_elapsed + delta, rules)
	return result

func hits_snake(cells: Array[Vector2i]) -> bool:
	for actor in actors:
		if actor.hits_snake(cells):
			return true
	return false

func status_at(head: Vector2i) -> Dictionary:
	var result: Dictionary = {"frost": false, "web": false}
	for actor in actors:
		if actor.has_method("status_at"):
			var contact: Dictionary = actor.status_at(head)
			result["frost"] = bool(result["frost"]) or bool(contact.get("frost", false))
			result["web"] = bool(result["web"]) or bool(contact.get("web", false))
			if contact.has("gravity"):
				result["gravity"] = bool(result.get("gravity", false)) or bool(contact["gravity"])
	return result

func resolve_head_contact(rules) -> Dictionary:
	# Fake apples are head pickups, never hazards for trailing body segments.
	# Consumption belongs to one explicit boundary, including after a Snake step.
	var result: Dictionary = {"apple_penalty": 0}
	for actor in actors:
		if actor.has_method("consume_head_contact"):
			result["apple_penalty"] += actor.consume_head_contact(rules.snake.head)
	return result

func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for actor in actors:
		for spot in actor.reserved_cells():
			if spot not in result:
				result.append(spot)
	return result

func snapshot() -> Dictionary:
	var snapshots: Array[Dictionary] = []
	for actor in actors:
		snapshots.append(actor.snapshot())
	var empty_cells: Array[Vector2i] = []
	var result: Dictionary = {"enemy_id": "", "phase": "waiting", "cell": Vector2i(-1,-1),
		"next_cell": Vector2i(-1,-1), "heading": Vector2i.ZERO, "phase_left": 0.0,
		"time": 0.0, "body_lethal": false, "effect_cells": [], "teleport_target": Vector2i(-1,-1), "attack_axis": Vector2i.ZERO}
	if not snapshots.is_empty():
		result = snapshots[0].duplicate(true)
	result["actors"] = snapshots
	result["warning_cells"] = empty_cells.duplicate()
	result["danger_cells"] = empty_cells.duplicate()
	result["effect_cells"] = []
	var boundary: float = INF
	for state in snapshots:
		boundary = minf(boundary, float(state["phase_left"]))
		for key in ["warning_cells", "danger_cells"]:
			for spot in state.get(key, []):
				if spot not in result[key]:
					result[key].append(spot)
		result["effect_cells"].append_array(state.get("effect_cells", []).duplicate(true))
	if _round in [7, 11] and not _reinforced:
		boundary = minf(boundary, maxf(0.000000001, Balance.SECOND_ACTOR_AFTER_SECONDS - _round_elapsed))
	result["phase_left"] = boundary if is_finite(boundary) else 0.0
	return result
