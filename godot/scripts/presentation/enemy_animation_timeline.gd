extends RefCounted
## Presentation only. Model snapshots remain authoritative for every occupied
## cell and phase. Nothing here advances an enemy, a warning or a collision.

const MAX_EVENTS := 32
const MAX_TRACKS := 24
const EVENT_SECONDS := 0.38
const MOVE_SECONDS := 0.16
const NO_CELL := Vector2i(-1, -1)

var seconds: float = 0.0
var paused: bool = false
var tracks: Dictionary = {}
var events: Array[Dictionary] = []


func clear() -> void:
	seconds = 0.0
	tracks.clear()
	events.clear()


func advance(delta: float) -> void:
	if paused or not is_finite(delta) or delta <= 0.0:
		return
	seconds = fmod(seconds + delta, 4096.0)
	for record in tracks.values():
		var state: Dictionary = record.get("state", {})
		var factor: float = 0.0 if bool(state.get("ability_frozen", false)) or bool(state.get("ability_stunned", false)) else float(state.get("ability_speed", 1.0))
		for field in ["age", "phase_age", "move_age", "attack_age", "food_age"]:
			record[field] = minf(60.0, float(record[field]) + delta * factor)
	for index in range(events.size() - 1, -1, -1):
		events[index].age += delta
		if float(events[index].age) >= float(events[index].duration):
			events.remove_at(index)


func synchronize(actors: Array[Dictionary]) -> void:
	var seen: Dictionary = {}
	for index in range(actors.size()):
		var state: Dictionary = actors[index]
		var key: String = actor_key(state, index)
		_update(key, state, seen)
		if String(state.get("enemy_id", "")) == "summoner":
			for creature in state.get("creatures", []):
				if creature is Dictionary:
					_update(creature_key(key, creature), creature, seen, true)
	for key in tracks.keys():
		if not seen.has(key):
			_depart(tracks[key])
			tracks.erase(key)


func _update(key: String, state: Dictionary, seen: Dictionary, creature: bool = false) -> void:
	var cell: Vector2i = state.get("cell", NO_CELL)
	var phase: String = String(state.get("phase", "waiting"))
	var visible: bool = cell.x >= 0 and cell.y >= 0 and (phase in ["active", "countdown"] or bool(state.get("body_lethal", false)))
	if not visible:
		if phase == "explosion" and tracks.has(key) and String(tracks[key].phase) != "explosion":
			_event("burst", state, creature)
		return
	seen[key] = true
	if not tracks.has(key):
		if tracks.size() >= MAX_TRACKS:
			return
		tracks[key] = {"age": 0.0, "phase_age": 0.0, "move_age": 60.0,
			"attack_age": 60.0, "food_age": 60.0, "cell": cell, "phase": phase,
			"state": state.duplicate(true), "motion": Vector2.ZERO, "creature": creature,
			"effects": _effect_signatures(state)}
		_event("arrival", state, creature)
		return
	var record: Dictionary = tracks[key]
	var previous_cell: Vector2i = record.cell
	if cell != previous_cell:
		var distance: int = absi(cell.x - previous_cell.x) + absi(cell.y - previous_cell.y)
		if distance == 1 and String(state.get("enemy_id", "")) not in ["teleport", "gravity_core"]:
			record.motion = Vector2(cell - previous_cell)
			record.move_age = 0.0
		else:
			# Teleporting keeps the complete old body until the model commits.
			# Only then do separate particles depart and arrive, never a ghost hitbox.
			_depart(record)
			_event("arrival", state, creature)
			record.motion = Vector2.ZERO
			record.move_age = 60.0
		record.cell = cell
	if phase != String(record.phase):
		record.phase_age = 0.0
		if phase in ["attack_active", "explosion", "charging", "spreading"]:
			record.attack_age = 0.0
			_event("burst" if phase == "explosion" else "cast", state, creature)
		if phase == "cooldown" and record.phase == "charging" and state.get("enemy_id") == "rammer":
			_event("burst", state, creature)
		record.phase = phase
	var effects: Dictionary = _effect_signatures(state)
	for signature in effects:
		if not record.effects.has(signature):
			record.attack_age = 0.0
			break
	record.effects = effects
	record.state = state.duplicate(true)


func _effect_signatures(state: Dictionary) -> Dictionary:
	var signatures: Dictionary = {}
	for effect in state.get("effect_cells", []):
		if effect is Dictionary:
			signatures["%s/%s/%s" % [effect.get("cell", NO_CELL), effect.get("kind", ""), effect.get("phase", "")]] = true
	for creature in state.get("creatures", []):
		if creature is Dictionary:
			signatures["creature/%s/%s" % [creature.get("id", -1), creature.get("phase", "")]] = true
	return signatures


func _depart(record: Dictionary) -> void:
	_event("departure", record.state, bool(record.creature))


func _event(kind: String, state: Dictionary, creature: bool = false) -> void:
	if events.size() >= MAX_EVENTS:
		events.pop_front()
	var cells: Array[Vector2i] = []
	for value in state.get("body_cells", [state.get("cell", NO_CELL)]):
		if value is Vector2i and value.x >= 0 and value.y >= 0:
			cells.append(value)
	if cells.is_empty():
		return
	events.append({"kind": kind, "cells": cells, "age": 0.0,
		"duration": 0.5 if kind == "collision" else EVENT_SECONDS,
		"creature": creature, "enemy_id": String(state.get("enemy_id", ""))})


func collision(cells: Array[Vector2i]) -> void:
	# One bounded cue per supplied impact cell. The caller supplies the actual
	# collided cells; the animation does not query or infer gameplay collisions.
	for cell in cells.slice(0, 6):
		_event("collision", {"cell": cell})


func food(cell: Vector2i) -> void:
	for record in tracks.values():
		if record.cell == cell and String(record.state.get("enemy_id", "")) in ["thief", "shadow_snake"]:
			record.food_age = 0.0


func sample(state: Dictionary, key: String) -> Dictionary:
	var record: Dictionary = tracks.get(key, {})
	var enemy_id: String = String(state.get("enemy_id", ""))
	var phase: String = String(state.get("phase", ""))
	var motion: float = clampf(1.0 - float(record.get("move_age", 60.0)) / MOVE_SECONDS, 0.0, 1.0)
	var attack: float = clampf(1.0 - float(record.get("attack_age", 60.0)) / 0.35, 0.0, 1.0)
	var feeding: float = clampf(1.0 - float(record.get("food_age", 60.0)) / 0.42, 0.0, 1.0)
	var preparing: bool = phase in ["attack_warning", "teleport_warning", "summon_warning"]
	var speed: float = {"mine": 2.6, "beetle": 11.0, "chaser": 8.5, "bomb": 4.0,
		"thief": 13.0, "frost": 2.5, "laser": 3.0, "teleport": 3.3,
		"spider": 12.0, "poison": 2.0, "electric_beetle": 10.0,
		"projectile_hunter": 7.0, "rammer": 15.0 if phase == "charging" else 6.0,
		"shadow_snake": 7.2, "illusionist": 3.8, "arsonist": 13.0,
		"gravity_core": 1.6, "summoner": 4.0}.get(enemy_id, 8.0)
	if enemy_id == "bomb":
		speed = lerpf(6.0, 22.0, 1.0 - clampf(float(state.get("phase_left", 3.0)) / 3.0, 0.0, 1.0))
	var body_seconds: float = float(state.get("time", seconds)) if state.has("ability_speed") else seconds
	return {"seconds": body_seconds, "gait": sin(body_seconds * speed), "speed": speed,
		"motion": motion * motion, "direction": record.get("motion", Vector2.ZERO),
		"attack": attack, "feeding": feeding, "preparing": preparing,
		"charge": 0.55 + 0.45 * sin(body_seconds * 12.0) if preparing else 0.0,
		"age": float(record.get("age", 60.0)), "phase_age": float(record.get("phase_age", 60.0))}


static func actor_key(state: Dictionary, index: int) -> String:
	return "%s/%d" % [state.get("enemy_id", ""), index]


static func creature_key(owner: String, creature: Dictionary) -> String:
	return "%s/creature/%s" % [owner, creature.get("id", -1)]


func diagnostic_snapshot() -> Dictionary:
	return {"seconds": seconds, "paused": paused, "tracks": tracks.duplicate(true), "events": events.duplicate(true)}
