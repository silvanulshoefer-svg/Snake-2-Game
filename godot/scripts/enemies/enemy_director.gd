class_name SnakeEnemyDirector
extends RefCounted
## Round actors and real-time reinforcement scheduling. No Snake mutations.
signal enemy_defeated(id: String, source: String)
signal achievement_contact(event: StringName)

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
const AbilityStatus = preload("res://scripts/enemies/enemy_ability_status.gd")
var enemy: RefCounted = null
var actors: Array[RefCounted] = []
var player_step_seconds: float = 0.12
var _random := RandomNumberGenerator.new()
var _round: int = 0
var _round_elapsed: float = 0.0
var _reinforced: bool = false
var ability_status = AbilityStatus.new()
var predator_active: bool = false
var pull_target: Vector2i = Vector2i.ZERO
var black_hole: bool = false
var _static_slow: bool = false # Only a gate for _movement_scale; the multipliers live in ability_status.movement.
var _pull_left: float = 0.0
var _boss_pull_left: float = 0.0
var lure_cells: Array[Vector2i] = []
var unstoppable_active: bool = false
var _galactic_respawns: Dictionary = {}
var _galactic_rules: RefCounted = null
var _projectile_times: Dictionary = {}
var _advancing: bool = false
var _sandbox_enabled: bool = false
var difficulty: String = "normal"


func set_difficulty(id: String) -> bool:
	if id not in ["easy", "normal", "hard", "extreme"] or _advancing: return false
	difficulty = id
	return true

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
	_galactic_rules = rules
	_round = number
	enemy = _create_actor(Balance.enemy_id_for_round(number))
	if enemy != null:
		actors.append(enemy)
		_configure_actor(enemy)
		enemy.start(rules)
		if number in [2, 4] or (difficulty == "extreme" and number in [3, 8, 12, 18]):
			var second = _create_actor(enemy.enemy_id)
			_configure_actor(second)
			_set_other_occupancy(second)
			actors.append(second)
			if number == 12: second.first_pulse_delay = second.attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS) * 0.5 + (Balance.ELECTRIC_BEETLE_WARNING_SECONDS + warning_bonus + Balance.ELECTRIC_BEETLE_ACTIVE_SECONDS) * 0.5
			second.start(rules)

var warning_bonus := 0.0


func set_warning_bonus(seconds: float) -> void:
	if warning_bonus == seconds: return
	warning_bonus = seconds
	for actor in actors:
		actor.warning_bonus = seconds


func _configure_actor(actor) -> void:
	actor.warning_bonus = warning_bonus
	actor.ability_status = ability_status
	actor.configure_difficulty(difficulty)
	if actor.has_method("set_player_step_seconds"):
		actor.set_player_step_seconds(player_step_seconds)


func set_sandbox_enabled(enabled: bool) -> bool:
	if _advancing or _sandbox_enabled == enabled: return false
	_sandbox_enabled = enabled
	return true


func spawn_existing(enemy_id: String, count: int, rules) -> bool:
	# Optional test spawning uses the exact registered actor classes and their
	# regular safe placement. Bosses are tested through their complete rounds;
	# mixing extra bosses would bypass their round-owned phase/intro contract.
	if not _sandbox_enabled or _advancing or count < 1 or count > 8 or actors.size() + count > 8:
		return false
	if enemy_id not in Balance.ROUND_ENEMIES.values() or enemy_id in ["machine_worm", "chaos_hydra"]:
		return false
	if rules == null or rules.snake.cells.is_empty(): return false
	for _index in range(count):
		var actor = _create_actor(enemy_id)
		_configure_actor(actor)
		_set_other_occupancy(actor)
		actors.append(actor)
		actor.start(rules)
		if enemy == null: enemy = actor
	return true


func sandbox_end_effect(id: String = "") -> bool:
	if not _sandbox_enabled or _advancing: return false
	match id:
		"":
			ability_status.clear()
			set_predator(false)
		"frost_wave": ability_status.end_kind("frost")
		"shock_wave": ability_status.end_kind("stun")
		"time_slow": set_time_slow(false)
		"predator": set_predator(false)
		_: return false
	return true


func clear() -> void:
	for actor in actors:
		if actor.has_method("clear"):
			actor.clear()
	actors.clear()
	enemy = null
	_round = 0
	_round_elapsed = 0.0
	_reinforced = false
	ability_status.clear()
	predator_active = false
	unstoppable_active = false
	black_hole = false
	_pull_left = 0
	_boss_pull_left = 0
	lure_cells.clear()
	_galactic_respawns.clear()
	_galactic_rules = null
	_projectile_times.clear()
	_detached_fields.clear()
	_advancing = false

func begin_boss_fight(rules) -> bool:
	if _round not in [10, 20] or enemy == null or not enemy.has_method("begin_fight"):
		return false
	_configure_actor(enemy)
	return enemy.begin_fight(rules)

func _other_cells(actor, danger_only: bool = false, occupancy: Dictionary = {}) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if actors.size() == 2 and actor is SnakeGravityCoreEnemy and actor in actors and occupancy.is_empty():
		var other = actors[1] if actors[0] == actor else actors[0]
		return other.danger_cells() if danger_only else other.reserved_cells()
	var seen: Dictionary = {}
	for other in actors:
		if other == actor:
			continue
		var cells: Array[Vector2i]
		if occupancy.has(other):
			cells = occupancy[other][1 if danger_only else 0]
		else:
			cells = other.danger_cells() if danger_only else other.reserved_cells()
		for spot in cells:
			if not seen.has(spot):
				seen[spot] = true
				result.append(spot)
	return result

func _set_other_occupancy(actor, occupancy: Dictionary = {}) -> void:
	actor.external_reserved = _other_cells(actor, false, occupancy)
	actor.external_danger = _other_cells(actor, true, occupancy)
	for field: Dictionary in _detached_fields:
		if not actor.external_reserved.has(field["cell"]): actor.external_reserved.append(field["cell"])
		if not actor.external_danger.has(field["cell"]): actor.external_danger.append(field["cell"])

func synchronize_round_time(seconds: float, rules) -> void:
	if not is_finite(seconds) or seconds < 0.0:
		return
	_round_elapsed = maxf(_round_elapsed, seconds)
	for actor in actors:
		if actor.has_method("set_round_elapsed_seconds"):
			actor.set_round_elapsed_seconds(_round_elapsed)
	if _round != 7 or _reinforced or _round_elapsed + 0.000000001 < Balance.SECOND_ACTOR_AFTER_SECONDS:
		return
	_reinforced = true
	var second = _create_actor(Balance.enemy_id_for_round(_round))
	_set_other_occupancy(second)
	actors.append(second)
	_configure_actor(second)
	second.start(rules)
	if enemy == null: enemy = second

func advance_time(delta: float, rules, round_elapsed_seconds: float = -1.0,
		snake_stopped: bool = false, protected_contact: bool = false) -> Dictionary:
	var result: Dictionary = {"lethal": false, "food_stolen": false}
	if not is_finite(delta) or delta <= 0.0:
		return result
	if black_hole:
		_pull_enemies(delta, rules)
		result["black_destroyed"] = resolve_black_hole_contact(rules.snake.cells)
	if unstoppable_active: result["galactic_destroyed"] = resolve_unstoppable_contact(rules.snake.cells)
	if predator_active:
		result["defeated"] = resolve_predator_contact(rules.enemy_contact_cells())
	intercept_projectiles(rules)
	if hits_snake(rules.enemy_contact_cells()):
		result["lethal"] = true
		if not protected_contact: return result
	_advancing = true
	# Cache only for the ordinary tick. Contact abilities can change several
	# actors during one tick, so those paths keep their live queries.
	var cache_occupancy := actors.size() > 2 and not predator_active and not black_hole and not unstoppable_active
	var occupancy: Dictionary = {}
	if cache_occupancy:
		for actor in actors:
			occupancy[actor] = [actor.reserved_cells(), actor.danger_cells()]
	for actor in actors:
		if _galactic_respawns.has(actor.get_instance_id()):
			continue
		rules.enemy_lure = _lure_for(actor.cell)
		_set_other_occupancy(actor, occupancy)
		_configure_actor(actor)
		if actor is SnakeElectricBeetleEnemy and actor.fast_profile:
			actor.partner_charging = false
			for other in actors:
				if other != actor and other is SnakeElectricBeetleEnemy and other.phase in ["attack_warning", "attack_active"]:
					actor.partner_charging = true
					break
		if actor is SnakePoisonEnemy:
			actor.colony_slots = Balance.POISON_COLONY_LIMIT * (2 if actor.fast_profile else 1)
			for other in actors:
				if other is SnakePoisonEnemy:
					actor.colony_slots -= other.mushrooms.size()
		if actor.has_method("set_round_elapsed_seconds"):
			var slice_start: float = round_elapsed_seconds - delta if round_elapsed_seconds >= 0.0 else _round_elapsed
			actor.set_round_elapsed_seconds(maxf(_round_elapsed, slice_start))
		if actor.has_method("set_snake_stopped"):
			actor.set_snake_stopped(snake_stopped)
		# Only the two bosses have contact-first aborts inside their tick. Their
		# optional shield flag preserves clocks/attacks without altering any phase.
		var is_boss: bool = actor.has_method("begin_fight")
		var actor_factor: float = ability_status.factor(actor, is_boss)
		var independent_factor: float = 0.5 if ability_status.time_slow else 1.0
		var modified: bool = actor_factor != 1.0 or independent_factor != 1.0 or (not is_boss and actor.ability_defeated)
		# Child statuses can outlive their owner's status and must keep their own
		# clocks. A live context is also read by the ordinary child tick path.
		var events: Dictionary
		if modified:
			events = actor.advance_ability_time(delta * actor_factor, delta * independent_factor, rules,
				protected_contact, delta) if is_boss else actor.advance_ability_time(delta * actor_factor, delta * independent_factor, rules)
		else:
			events = actor.advance_time(delta, rules, true) if protected_contact and is_boss else actor.advance_time(delta, rules)
		if cache_occupancy:
			# Later actors must see the earlier actor's committed move.
			occupancy[actor] = [actor.reserved_cells(), actor.danger_cells()]
		_projectile_times[actor.get_instance_id()] = float(_projectile_times.get(actor.get_instance_id(), 0.0)) + delta * independent_factor
		if predator_active:
			result["defeated"].append_array(resolve_predator_contact(rules.enemy_contact_cells()))
			# Ordinary body contact has now been consumed by the predator. Active
			# shots, laser/area hazards and boss bodies still decide lethality.
			events["lethal"] = hits_snake(rules.enemy_contact_cells())
		if black_hole:
			var black_events: Array = result.get("black_destroyed", [])
			black_events.append_array(resolve_black_hole_contact(rules.snake.cells))
			result["black_destroyed"] = black_events
			events["lethal"] = hits_snake(rules.enemy_contact_cells())
		if unstoppable_active:
			var destroyed: Array = result.get("galactic_destroyed", [])
			destroyed.append_array(resolve_unstoppable_contact(rules.snake.cells))
			result["galactic_destroyed"] = destroyed
			events["lethal"] = false
		result["lethal"] = bool(result["lethal"]) or bool(events.get("lethal", false))
		result["food_stolen"] = bool(result["food_stolen"]) or bool(events.get("food_stolen", false))
		if bool(result["lethal"]) and not protected_contact:
			rules.enemy_lure = Vector2i(-1, -1)
			_advancing = false
			_retire_empty_defeated()
			return result
	rules.enemy_lure = Vector2i(-1, -1)
	# A newly appearing actor receives its complete warning after this slice.
	_advancing = false
	advance_effect_time(delta)
	_retire_empty_defeated()
	synchronize_round_time(round_elapsed_seconds if round_elapsed_seconds >= 0.0 else _round_elapsed + delta, rules)
	return result


func set_time_slow(active: bool) -> void:
	ability_status.time_slow = active


func set_predator(active: bool) -> void:
	predator_active = active and not unstoppable_active


func advance_effect_time(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0: return
	if _galactic_rules != null:
		for actor in actors:
			if _galactic_respawns.has(actor.get_instance_id()):
				_advance_galactic_respawn(actor, seconds, _galactic_rules)
	ability_status.advance(seconds)
	var elapsed: float = seconds * (0.5 if ability_status.time_slow else 1.0)
	for index in range(_detached_fields.size() - 1, -1, -1):
		_detached_fields[index]["remaining"] = maxf(0.0, float(_detached_fields[index]["remaining"]) - elapsed)
		if float(_detached_fields[index]["remaining"]) <= AbilityStatus.EPSILON:
			_detached_fields.remove_at(index)
	if not _advancing: _retire_empty_defeated()


func apply_frost(center: Vector2i, radius: float, duration: float) -> int:
	if not is_finite(duration) or duration <= 0.0: return 0
	var affected: int = 0
	for actor in actors:
		if AbilityStatus.in_radius(_target_body(actor), center, radius):
			ability_status.apply(actor, "frost", duration)
			if not actor.has_method("begin_fight"): _report_achievement_contact(actor, &"enemy_frozen")
			affected += 1
		for unit: Dictionary in _children(actor):
			if unit.get("phase", "") == "active" and AbilityStatus.in_radius(actor.unit_cells(unit), center, radius):
				ability_status.apply(actor, "frost", duration, int(unit["id"]))
				_report_achievement_contact(actor, &"enemy_frozen", int(unit["id"]))
				affected += 1
	return affected


func chain_stun(center: Vector2i, count: int, radius: float, duration: float) -> Array[Vector2i]:
	var candidates: Array[Dictionary] = []
	for actor in actors:
		if not actor.has_method("begin_fight"):
			_add_chain_target(candidates, actor, -1, _target_body(actor), center, radius)
		for unit in _children(actor):
			if unit.get("phase") == "active":
				_add_chain_target(candidates, actor, int(unit.id), actor.unit_cells(unit), center, radius)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	var hits: Array[Vector2i] = []
	for index in range(mini(count, candidates.size())):
		var hit := candidates[index]
		ability_status.apply(hit.actor, "stun", duration, hit.unit)
		if hit.unit == -1: _cancel_pending_attack(hit.actor)
		hits.append(hit.cell)
	return hits


func _add_chain_target(candidates: Array[Dictionary], actor, unit: int, cells: Array[Vector2i], center: Vector2i, radius: float) -> void:
	var distance: float = INF
	var closest := Vector2i.ZERO
	for cell in cells:
		var squared := center.distance_squared_to(cell)
		if squared < distance:
			distance = squared
			closest = cell
	if distance <= radius * radius:
		candidates.append({"actor": actor, "unit": unit, "cell": closest, "distance": distance})


func resolve_bomb_blast(area: Array[Vector2i]) -> Array[Dictionary]:
	var defeated := resolve_predator_contact(area, "bomb_tail")
	for actor in actors:
		if actor.has_method("begin_fight") and actor.phase == "active":
			for at in _target_body(actor):
				if at in area:
					ability_status.apply(actor, "stun", 1.0)
					break
		if actor is SnakePoisonEnemy:
			for i in range(actor.mushrooms.size() - 1, -1, -1):
				if actor.mushrooms[i].cell in area:
					defeated.append({"cell": actor.mushrooms[i].cell, "enemy_id": "mushroom"})
					actor.mushrooms.remove_at(i)
					enemy_defeated.emit("mushroom", "bomb_tail")
	if not _advancing: _retire_empty_defeated()
	return defeated


func stun_survivors(area: Array[Vector2i], duration: float) -> void:
	for actor in actors:
		if actor.has_method("begin_fight"): continue
		for cell in _target_body(actor):
			if area.has(cell):
				ability_status.apply(actor, "stun", duration)
				break


func intercept_projectiles(rules) -> void:
	if not rules.projectile_intercept.is_valid(): return
	var cells: Array[Vector2i] = rules.enemy_contact_cells()
	for actor in actors:
		if not "projectiles" in actor: continue
		for index in range(actor.projectiles.size() - 1, -1, -1):
			var cell: Vector2i = actor.projectiles[index].cell
			if cells.has(cell) and rules.intercept_projectile(cell): actor.projectiles.remove_at(index)


func apply_shockwave(center: Vector2i, radius: float, duration: float) -> Dictionary:
	var result: Dictionary = {"stunned": 0, "projectiles": 0, "destroyed_cells": []}
	if not is_finite(duration) or duration <= 0.0: return result
	for actor in actors:
		if not actor.has_method("begin_fight") and AbilityStatus.in_radius(_target_body(actor), center, radius):
			ability_status.apply(actor, "stun", duration)
			_report_achievement_contact(actor, &"enemy_shocked")
			_cancel_pending_attack(actor)
			result["stunned"] += 1
		for unit: Dictionary in _children(actor):
			if unit.get("phase", "") == "active" and AbilityStatus.in_radius(actor.unit_cells(unit), center, radius):
				ability_status.apply(actor, "stun", duration, int(unit["id"]))
				_report_achievement_contact(actor, &"enemy_shocked", int(unit["id"]))
				result["stunned"] += 1
		if "projectiles" in actor:
			for index in range(actor.projectiles.size() - 1, -1, -1):
				if AbilityStatus.in_radius([Vector2i(actor.projectiles[index]["cell"])], center, radius):
					result["destroyed_cells"].append(actor.projectiles[index]["cell"])
					actor.projectiles.remove_at(index)
					result["projectiles"] += 1
	return result


func _children(actor) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if "creatures" in actor: result.assign(actor.creatures)
	elif "summons" in actor: result.assign(actor.summons)
	return result


func _target_body(actor) -> Array[Vector2i]:
	# A spawn silhouette is not yet an enemy; every actual body field counts,
	# including the far end of a 2x4 chaser or any active boss segment.
	if actor.phase in ["waiting", "warning", "spawn_warning", "finished", "defeated"]: return []
	return actor.body_cells_at(actor.cell)


func _cancel_pending_attack(actor) -> void:
	if "effects" in actor:
		for index in range(actor.effects.size() - 1, -1, -1):
			if actor.effects[index].get("phase", "") == "warning": actor.effects.remove_at(index)
	if "creatures" in actor:
		for index in range(actor.creatures.size() - 1, -1, -1):
			if actor.creatures[index].get("phase", "") == "warning": actor.creatures.remove_at(index)
	if actor.phase == "attack_warning":
		actor.attack_cells.clear()
		if actor.has_method("_finish_attack"): actor._finish_attack()
		elif actor.has_method("_finish_charge"): actor._finish_charge()
		else:
			actor.phase = "active"
			actor.next_cell = actor.cell
			if actor.enemy_id == "electric_beetle":
				actor._attack_left = actor.attack_seconds(Balance.ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS)
				actor.phase_left = actor.movement_seconds(Balance.ELECTRIC_BEETLE_STEP_SECONDS)
			elif actor.enemy_id == "projectile_hunter":
				actor._attack_left = actor.attack_seconds(Balance.PROJECTILE_HUNTER_ATTACK_INTERVAL_SECONDS)
				actor.phase_left = actor.movement_seconds(Balance.PROJECTILE_HUNTER_STEP_SECONDS)
			elif actor.enemy_id == "poison": actor._activate(null)
	elif actor.phase == "countdown":
		# A bomb's fuse is an attack preparation, not an active explosion.
		actor.phase_left = Balance.BOMB_COUNTDOWN_SECONDS
	elif actor.phase == "teleport_warning":
		actor.teleport_target = actor.NO_CELL
		actor._activate(null)


func resolve_predator_contact(surface_cells: Array[Vector2i], source: String = "predator") -> Array[Dictionary]:
	var defeated: Array[Dictionary] = []
	if surface_cells.is_empty(): return defeated
	for actor in actors:
		for index in range(_children(actor).size() - 1, -1, -1):
			var units: Array = actor.creatures if "creatures" in actor else actor.summons
			var unit: Dictionary = units[index]
			var touching_unit: bool = false
			for at in actor.unit_cells(unit):
				if surface_cells.has(at): touching_unit = true
			if unit.get("phase", "") == "active" and touching_unit:
				defeated.append({"cell": unit["cell"], "enemy_id": "summon"})
				var key: String = ability_status.key_for(actor, int(unit.id))
				ability_status.records.erase(key)
				ability_status.movement.erase(key)
				units.remove_at(index)
				enemy_defeated.emit("summon", source)
		if actor.has_method("begin_fight") or actor.ability_defeated: continue
		var body: Array[Vector2i] = _target_body(actor)
		var touching: bool = false
		for spot: Vector2i in body:
			if surface_cells.has(spot): touching = true; break
		if not touching: continue
		# Active laser, electrical and explosion areas survive their owner. Their
		# cells are copied to independent effects before removing the body.
		if actor.phase == "explosion" or (actor.phase == "attack_active" and actor.enemy_id in ["laser", "electric_beetle"]):
			_detach_active_area(actor)
		defeated.append({"cell": actor.cell, "enemy_id": actor.enemy_id})
		_cancel_pending_attack(actor)
		actor.ability_defeated = true
		actor.cell = Vector2i(-1, -1)
		actor.next_cell = actor.cell
		actor.phase = "defeated"
		actor.phase_left = 0.0
		enemy_defeated.emit(actor.enemy_id, source)
	if not _advancing: _retire_empty_defeated()
	return defeated


func _retire_empty_defeated() -> void:
	# Independent attacks keep their owner only for their finite remaining life.
	# No live projectile is discarded and no invisible actor can respawn.
	if not _detached_fields.is_empty(): return
	for index in range(actors.size() - 1, -1, -1):
		var actor = actors[index]
		if actor.has_method("begin_fight") or not actor.ability_defeated: continue
		var occupied: bool = false
		for property in ["effects", "projectiles", "fake_apples", "creatures", "mushrooms"]:
			if property in actor and not actor.get(property).is_empty(): occupied = true; break
		if occupied: continue
		ability_status.forget(actor)
		_projectile_times.erase(actor.get_instance_id())
		actors.remove_at(index)
		if enemy == actor: enemy = actors[0] if not actors.is_empty() else null


func _detach_active_area(actor) -> void:
	# Kept by the director because an ordinary bomb does not own effect fields.
	for spot: Vector2i in actor.danger_cells():
		_detached_fields.append({"cell": spot, "remaining": actor.phase_left,
			"duration": actor.phase_left, "kind": "electric" if actor.enemy_id == "electric_beetle" else "laser" if actor.enemy_id == "laser" else "explosion", "phase": "active"})


var _detached_fields: Array[Dictionary] = []


func danger_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for actor in actors:
		for spot: Vector2i in actor.danger_cells():
			if not seen.has(spot):
				seen[spot] = true
				result.append(spot)
	for field: Dictionary in _detached_fields:
		if not seen.has(field["cell"]):
			seen[field["cell"]] = true
			result.append(field["cell"])
	return result

func hits_snake(cells: Array[Vector2i]) -> bool:
	if unstoppable_active: return false
	for actor in actors:
		if actor.hits_snake(cells):
			return true
	for field: Dictionary in _detached_fields:
		if cells.has(Vector2i(field["cell"])): return true
	return false


func collision_source(cells: Array[Vector2i]) -> String:
	for actor in actors:
		if actor.hits_snake(cells): return str(actor.enemy_id)
	for field: Dictionary in _detached_fields:
		if cells.has(Vector2i(field["cell"])): return "enemy_hazard"
	return "enemy"

func status_at(head: Vector2i, snake_cells: Array[Vector2i] = []) -> Dictionary:
	if unstoppable_active: return {"frost": false, "web": false, "gravity": false}
	var result: Dictionary = {"frost": false, "web": false}
	for actor in actors:
		if actor.has_method("consume_snowball_contact") and not snake_cells.is_empty():
			result["frost"] = actor.consume_snowball_contact(snake_cells) or result["frost"]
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

func is_cell_reserved(cell: Vector2i, hydra_food_clearance: bool = false) -> bool:
	for actor in actors:
		if actor is SnakeGravityCoreEnemy or actor is SnakeArsonistEnemy:
			if actor.field_actor_reserves(cell): return true
			continue
		var reserved: Array[Vector2i] = actor.reserved_cells()
		if hydra_food_clearance and actor is SnakeChaosHydraBoss:
			for hazard in reserved:
				if cell.distance_squared_to(hazard) <= ChaosHydra.HAZARD_FOOD_RADIUS_SQUARED: return true
		elif reserved.has(cell): return true
	for field: Dictionary in _detached_fields:
		if field["cell"] == cell: return true
	return false


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for actor in actors:
		for spot in actor.reserved_cells():
			if not seen.has(spot):
				seen[spot] = true
				result.append(spot)
	for field: Dictionary in _detached_fields:
		if not seen.has(field["cell"]):
			seen[field["cell"]] = true
			result.append(field["cell"])
	return result

func snapshot(for_forecast: bool = false, for_view: bool = false) -> Dictionary:
	var snapshots: Array[Dictionary] = []
	for actor in actors:
		var state: Dictionary = actor.snapshot()
		state.merge(ability_status.flags(actor, actor.has_method("begin_fight")), true)
		state["black_pulled"] = black_hole and actor.phase not in ["waiting", "warning", "spawn_warning", "defeated", "galactic_respawn"]
		state["pull_target"] = pull_target
		state["projectile_time"] = float(_projectile_times.get(actor.get_instance_id(), actor.time))
		state["body_phase_left"] = actor.phase_left
		if for_forecast:
			var base: float = float(Balance.parameters_for(actor.enemy_id).get("step_seconds", INF))
			state["forecast_step_seconds"] = float(state.get("move_seconds", actor.movement_seconds(base) if is_finite(base) else INF))
		for key in ["creatures", "summons"]:
			for unit: Dictionary in state.get(key, []):
				unit.merge(ability_status.flags(actor, false, int(unit["id"])), true)
		if not for_forecast and snapshots.is_empty() and not _detached_fields.is_empty():
			state["effect_cells"] = state.get("effect_cells", []).duplicate(true)
			state["effect_cells"].append_array(_detached_fields.duplicate(true))
			for field: Dictionary in _detached_fields:
				if not state["danger_cells"].has(field["cell"]): state["danger_cells"].append(field["cell"])
		snapshots.append(state)
	# The forecast reads per-actor motion and attack data. Detached fields
	# are already active and cannot be delayed by the forecast abilities.
	if for_forecast: return {"actors": snapshots}
	var empty_cells: Array[Vector2i] = []
	var result: Dictionary = {"enemy_id": "", "phase": "waiting", "cell": Vector2i(-1,-1),
		"next_cell": Vector2i(-1,-1), "heading": Vector2i.ZERO, "phase_left": 0.0,
		"time": 0.0, "body_lethal": false, "effect_cells": [], "teleport_target": Vector2i(-1,-1), "attack_axis": Vector2i.ZERO}
	if not snapshots.is_empty():
		# These three aggregate arrays are replaced below. Omit them before
		# deep-copying the public snapshot, especially long boss laser fields.
		var first := snapshots[0].duplicate(false)
		first.erase("warning_cells")
		first.erase("danger_cells")
		first.erase("effect_cells")
		# The renderer owns this fresh snapshot. Its aggregate and per-actor
		# lists may share nested artwork data, detached from the model.
		result = first if for_view else first.duplicate(true)
	result["actors"] = snapshots
	result["warning_cells"] = empty_cells.duplicate()
	result["danger_cells"] = empty_cells.duplicate()
	result["effect_cells"] = []
	var boundary: float = INF
	var detached: bool = false
	var seen_cells: Dictionary = {"warning_cells": {}, "danger_cells": {}}
	for state in snapshots:
		if state.get("phase", "") == "defeated": detached = true
		else: boundary = minf(boundary, float(state["phase_left"]))
		for key in ["warning_cells", "danger_cells"]:
			for spot in state.get(key, []):
				if not seen_cells[key].has(spot):
					seen_cells[key][spot] = true
					result[key].append(spot)
		var effects: Array = state.get("effect_cells", [])
		result["effect_cells"].append_array(effects if for_view else effects.duplicate(true))
	for field: Dictionary in _detached_fields:
		if not seen_cells.danger_cells.has(field["cell"]):
			seen_cells.danger_cells[field["cell"]] = true
			result["danger_cells"].append(field["cell"])
	if _round == 7 and not _reinforced:
		boundary = minf(boundary, maxf(0.000000001, Balance.SECOND_ACTOR_AFTER_SECONDS - _round_elapsed))
	result["phase_left"] = minf(boundary, next_effect_boundary()) if not detached and not ability_status.time_slow and ability_status.records.is_empty() else next_effect_boundary()
	if not is_finite(float(result["phase_left"])): result["phase_left"] = 0.0
	return result


func next_update_boundary() -> float:
	# Same scheduling minimum as snapshot(), without constructing display
	# bodies, warnings, projectile descriptions and copies of every actor.
	var boundary: float = INF
	var detached: bool = false
	for actor in actors:
		if actor.phase == "defeated": detached = true
		else: boundary = minf(boundary, float(actor.phase_left) / _movement_scale(actor))
	if _round == 7 and not _reinforced:
		boundary = minf(boundary,maxf(0.000000001,Balance.SECOND_ACTOR_AFTER_SECONDS-_round_elapsed))
	var result: float = minf(boundary,next_effect_boundary()) if not detached and not ability_status.time_slow and ability_status.records.is_empty() else next_effect_boundary()
	return result if is_finite(result) else 0.0


# Mirrors EnemyBase._countdown; without it a static-field slow made boundaries
# shrink geometrically and one frame ran ~17 full enemy ticks.
func _movement_scale(actor) -> float:
	if not _static_slow or actor.has_method("begin_fight") or not ((actor.phase == "active" and actor.enemy_id != "rammer") or actor.phase == "charging"): return 1.0
	return maxf(AbilityStatus.EPSILON, float(ability_status.movement.get(ability_status.key_for(actor), 1.0)))


func _deadline(current: float, seconds: float, factor: float) -> float:
	return minf(current, maxf(AbilityStatus.EPSILON, seconds) / factor) if seconds > 0.0 and factor > 0.0 else current


func next_effect_boundary() -> float:
	var boundary: float = ability_status.next_boundary()
	var independent: float = 0.5 if ability_status.time_slow else 1.0
	for actor in actors:
		if _galactic_respawns.has(actor.get_instance_id()):
			boundary = minf(boundary, maxf(AbilityStatus.EPSILON, float(_galactic_respawns[actor.get_instance_id()])))
			continue
		var factor: float = ability_status.factor(actor, actor.has_method("begin_fight"))
		if not actor.has_method("begin_fight") and actor.ability_defeated: factor = 0.0
		if actor.has_method("begin_fight"):
			if actor.phase in ["waiting", "spawn_warning"]:
				boundary = _deadline(boundary, actor._spawn_left, factor)
			elif actor.phase == "retreating":
				boundary = _deadline(boundary, actor._retreat_left, factor)
			elif actor.phase == "active":
				if "_head_left" in actor:
					boundary = _deadline(boundary, actor._core_left, factor)
					for remaining: float in actor._head_left: boundary = _deadline(boundary, remaining, factor)
				else: boundary = _deadline(boundary, actor._move_left, factor)
		else:
			boundary = _deadline(boundary, actor.phase_left, independent if actor.phase in ["attack_active", "explosion"] else factor * _movement_scale(actor))
		for property in ["_attack_left", "_field_left", "_relocate_left", "_summon_left", "_create_left", "_laser_left", "_block_left"]:
			if property in actor and actor.phase == "active": boundary = _deadline(boundary, float(actor.get(property)), factor)
		for effect: Dictionary in actor.get("effects") if "effects" in actor else []:
			boundary = _deadline(boundary, float(effect.get("remaining", 0.0)), factor if effect.get("phase", "") == "warning" else independent)
		# Decoys can outlive the Illusionist and still need a scheduled expiry.
		for fake: Dictionary in actor.get("fake_apples") if "fake_apples" in actor else []:
			boundary = _deadline(boundary, float(fake.get("remaining", 0.0)), independent)
		if actor.has_method("colony_boundary"):
			boundary = _deadline(boundary, actor.colony_boundary(), independent)
		for shot: Dictionary in actor.get("projectiles") if "projectiles" in actor else []:
			boundary = _deadline(boundary, float(shot.get("remaining", 0.0)), independent)
		for unit: Dictionary in _children(actor):
			var unit_factor: float = ability_status.factor(actor, false, int(unit["id"]))
			boundary = _deadline(boundary, float(unit.get("remaining", 0.0)), unit_factor)
			if unit.get("phase", "") == "active": boundary = _deadline(boundary, float(unit.get("move_left", 0.0)), unit_factor)
		for attack: Dictionary in actor.get("attacks") if "attacks" in actor else []:
			boundary = _deadline(boundary, float(attack.get("remaining", 0.0)), factor if attack.get("phase", "") == "warning" else independent)
			if attack.get("phase", "") == "active" and int(attack.get("shots_left", 0)) > 0:
				boundary = _deadline(boundary, float(attack.get("volley_left", 0.0)), factor)
			if attack.get("phase", "") == "active" and not attack.get("blocks", []).is_empty():
				boundary = _deadline(boundary, float(attack.get("block_left", 0.0)), independent)
		if actor.has_method("begin_fight") and actor.boss_phase < 3:
			boundary = _deadline(boundary, (20.0 if actor.boss_phase == 1 else 40.0) - actor.round_elapsed_seconds, 1.0)
	for field: Dictionary in _detached_fields:
		boundary = _deadline(boundary, float(field["remaining"]), independent)
	if _round == 7 and not _reinforced:
		boundary = _deadline(boundary, Balance.SECOND_ACTOR_AFTER_SECONDS - _round_elapsed, 1.0)
	return boundary


func set_unstoppable(active: bool) -> void:
	unstoppable_active = active
	if active: predator_active = false


func resolve_unstoppable_contact(cells: Array[Vector2i]) -> Array[Dictionary]:
	var destroyed: Array[Dictionary] = []
	if not unstoppable_active or cells.is_empty(): return destroyed
	var occupied: Dictionary = {}
	for at in cells: occupied[at] = true
	for actor in actors:
		if _galactic_respawns.has(actor.get_instance_id()): continue
		var children: Array[Dictionary] = _children(actor)
		for index in range(children.size() - 1, -1, -1):
			var unit: Dictionary = children[index]
			if unit.get("phase", "") != "active": continue
			var hit: bool = false
			for at in actor.unit_cells(unit):
				if occupied.has(at): hit = true
			if hit:
				var units: Array = actor.creatures if "creatures" in actor else actor.summons
				units.remove_at(index)
				destroyed.append({"cell": unit.cell, "boss": false})
				enemy_defeated.emit("summon", "unstoppable")
		if "projectiles" in actor:
			for index in range(actor.projectiles.size() - 1, -1, -1):
				if occupied.has(Vector2i(actor.projectiles[index].cell)):
					destroyed.append({"cell": actor.projectiles[index].cell, "projectile": true})
					actor.projectiles.remove_at(index)
		var hit: bool = false
		for at in _target_body(actor):
			if occupied.has(at): hit = true; break
		if not hit: continue
		var at: Vector2i = actor.cell
		var boss: bool = actor.has_method("begin_fight")
		ability_status.forget(actor)
		if boss:
			var round_seconds: float = actor.round_elapsed_seconds
			var phase_number: int = actor.boss_phase
			actor.clear()
			actor.phase = "galactic_respawn"
			actor.round_elapsed_seconds = round_seconds
			actor.boss_phase = phase_number
			actor.phase_left = 2.0
			_galactic_respawns[actor.get_instance_id()] = 2.0
		else:
			for property in ["effects", "projectiles", "fake_apples", "creatures", "mushrooms", "summons", "attacks", "segments", "next_segments"]:
				if property in actor: actor.get(property).clear()
			actor.ability_defeated = true
			actor.cell = Vector2i(-1, -1)
			actor.next_cell = actor.cell
			actor.phase = "defeated"
			actor.phase_left = 0.0
			enemy_defeated.emit(actor.enemy_id, "unstoppable")
			if _round == 7: _reinforced = true
		destroyed.append({"cell": at, "boss": boss})
	if not _advancing: _retire_empty_defeated()
	return destroyed


func _advance_galactic_respawn(actor, seconds: float, rules) -> void:
	var id: int = actor.get_instance_id()
	var left: float = maxf(0.0, float(_galactic_respawns[id]) - seconds)
	actor.round_elapsed_seconds += seconds
	actor.phase_left = left
	_galactic_respawns[id] = left
	if left > AbilityStatus.EPSILON: return
	var elapsed: float = maxf(_round_elapsed, actor.round_elapsed_seconds)
	_galactic_respawns.erase(id)
	actor.start(rules)
	_set_other_occupancy(actor)
	actor.begin_fight(rules)
	actor.set_round_elapsed_seconds(elapsed)
	_projectile_times[id] = 0.0


func configure_extended(rules, radius: float, slow: float, flames: Array[Dictionary], stun: float, decoys: Array[Dictionary], pull: bool) -> void:
	black_hole = pull
	_static_slow = radius > 0 and slow > 0
	pull_target = rules.snake.head
	lure_cells.clear()
	for decoy in decoys: lure_cells.append(decoy.cells[0])
	ability_status.movement.clear()
	var fire_cells: Dictionary = {}
	if stun > 0:
		for flame in flames: fire_cells[flame.cell] = true
	for actor in actors:
		var boss: bool = actor.has_method("begin_fight")
		var body: Array[Vector2i] = []
		if radius > 0 or not fire_cells.is_empty(): body = _target_body(actor)
		var multiplier: float = 1.0 - slow * (0.5 if boss else 1.0) if radius > 0 and AbilityStatus.in_radius(body, rules.snake.head, radius) else 1.0
		if not boss and actor.enemy_id in ["mine", "bomb", "laser", "poison"]: multiplier = 1.0
		ability_status.movement[ability_status.key_for(actor)] = multiplier
		for at in body:
			if fire_cells.has(at):
				ability_status.apply(actor, "heat" if boss else "stun", stun)
				if not boss:
					_report_fire_and_ice(actor)
					_cancel_pending_attack(actor)
				break
		for unit in _children(actor):
			var cells: Array[Vector2i] = actor.unit_cells(unit)
			ability_status.movement[ability_status.key_for(actor, int(unit.id))] = 1.0 - slow if radius > 0 and AbilityStatus.in_radius(cells, rules.snake.head, radius) else 1.0
			for at in cells:
				if fire_cells.has(at):
					ability_status.apply(actor, "stun", stun, int(unit.id))
					_report_fire_and_ice(actor, int(unit.id))
					break


func _report_achievement_contact(actor, event: StringName, unit_id: int = -1) -> void:
	var contacts: Dictionary = actor.get_meta("achievement_contacts", {})
	var key := "%s/%d" % [event, unit_id]
	if contacts.has(key): return
	contacts[key] = true
	actor.set_meta("achievement_contacts", contacts)
	achievement_contact.emit(event)


func _report_fire_and_ice(actor, unit_id: int = -1) -> void:
	if not actor.has_meta("achievement_contacts"): return
	if actor.get_meta("achievement_contacts").has("enemy_frozen/%d" % unit_id):
		_report_achievement_contact(actor, &"fire_and_ice", unit_id)

func _lure_for(at: Vector2i) -> Vector2i:
	var result := Vector2i(-1, -1)
	var distance: float = INF
	for lure in lure_cells:
		var candidate: float = Vector2(lure-at).length_squared()
		if candidate < distance:
			distance = candidate
			result = lure
	return result

func resolve_black_hole_contact(cells: Array[Vector2i]) -> Array[Dictionary]:
	if not black_hole: return []
	var defeated: Array[Dictionary] = resolve_predator_contact(cells, "black_hole")
	if not defeated.is_empty() and _round == 7: _reinforced = true
	return defeated

func _pull_enemies(seconds: float, rules) -> void:
	_pull_left -= seconds
	_boss_pull_left -= seconds
	var ordinary: bool = _pull_left <= 0
	var bosses: bool = _boss_pull_left <= 0
	if ordinary: _pull_left = 0.055
	if bosses: _boss_pull_left = 0.65
	for actor in actors:
		if (not actor.has_method("begin_fight") and actor.ability_defeated) or actor.phase in ["waiting", "warning", "spawn_warning", "galactic_respawn", "finished", "retreating"]: continue
		if ordinary:
			for unit in _children(actor):
				if unit.get("phase", "") != "active": continue
				var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
				directions.sort_custom(func(a, b): return Vector2(unit.cell+a-rules.snake.head).length_squared() < Vector2(unit.cell+b-rules.snake.head).length_squared())
				for direction in directions:
					if Vector2(unit.cell+direction-rules.snake.head).length_squared() >= Vector2(unit.cell-rules.snake.head).length_squared(): continue
					var valid: bool = true
					var proposed_unit: Dictionary = unit.duplicate()
					proposed_unit.cell = unit.cell + direction
					for at in actor.unit_cells(proposed_unit):
						if not rules.board.contains(at): valid = false
					if valid:
						unit.cell += direction
						unit.next_cell = unit.cell
						break
		var boss: bool = actor.has_method("begin_fight")
		if boss:
			if bosses: actor.black_hole_pull(rules)
			continue
		if not ordinary: continue
		var choices: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		choices.sort_custom(func(a, b): return Vector2(actor.cell+a-rules.snake.head).length_squared() < Vector2(actor.cell+b-rules.snake.head).length_squared())
		_set_other_occupancy(actor)
		for direction in choices:
			if Vector2(actor.cell+direction-rules.snake.head).length_squared() >= Vector2(actor.cell-rules.snake.head).length_squared(): continue
			var proposed: Array[Vector2i] = actor.body_cells_at(actor.cell + direction, actor.heading)
			var valid: bool = true
			for at in proposed:
				if not rules.board.contains(at) or at in actor.external_reserved: valid = false
			if not valid: continue
			actor.cell += direction
			actor.next_cell = actor.cell
			for property in ["segments", "next_segments"]:
				if property in actor:
					for segment in actor.get(property):
						if segment is Dictionary: segment.cell += direction
						# Shadow snakes store grid vectors instead of part dictionaries.
					for index in range(actor.get(property).size()):
						if actor.get(property)[index] is Vector2i: actor.get(property)[index] += direction
			break
