extends RefCounted
## Additive round-18 payload. The ordinary shop checkpoint remains the fallback.
## Variant encoding preserves typed grids. Object decoding is disabled.

const CONTROLLER := ["_gravity_phase", "_gravity_clock", "_gravity_turn", "_gravity_target",
	"_gravity_entry", "_gravity_closing_left", "_gravity_retry_left", "elapsed", "gravity_active",
	"_round_initial_extra", "_shrink_apple_count", "_extension_apples", "_combo_left"]
const CORE := ["phase", "cell", "next_cell", "heading", "phase_left", "time", "effects",
	"teleport_target", "_field_left", "_relocate_left", "_last_spawn", "ability_defeated"]
const SECTIONS := {
	"rules": ["score", "food", "food_golden", "food_in_flight", "food_generation", "extra_food",
		"_extra_generation", "apple_drive_count", "apple_drive_round_count", "own_apple_sequence",
		"_pending_growth", "_turn_queue"],
	"round_manager": ["remaining_seconds", "round_apples", "_time_reduction", "_elapsed_seconds", "_elapsed_compensation"],
	"power_up_manager": ["_owned", "_shield_grace", "event_phoenix_grace", "auto_rewind_used"],
	"ability_pack": ["clocks", "harvested", "drone_charges", "bombs", "gates", "gate_retry",
		"gate_layout_level", "gate_used", "gate_cooldown", "shedding_grace", "effects"],
	"extended": ["stamina", "exhausted", "breed_elapsed", "apple_count", "flames", "decoys", "flights", "_serial"],
	"burrow": ["active", "available", "remaining_cells", "remaining_seconds", "remaining_uses",
		"max_uses", "bonus_uses", "depths", "previous_depths", "holes", "_versions", "_version"],
	"control_effects": ["event_turn_delay", "frost_remaining", "web_remaining", "web_immunity_remaining",
		"_ready_in", "_frost_cell", "_web_cell"],
	"risk_events": ["event_id", "age", "speed", "speed_at", "speed_changed_at", "selected_reward",
		"cracking", "rebuilt", "holes", "lava", "fault", "lava_start", "next_lava", "horizontal", "split",
		"accelerating", "extreme_speed", "phoenix_until"],
	"apple_flight": ["cosmic", "active", "position", "age", "golden", "_speed"],
	"ghost_snake": ["active", "remaining", "cells", "previous", "direction", "elapsed", "step_seconds", "fade"],
	"movement_history": ["states", "rewinding", "_route", "_depth_route", "_tick", "_rewind_path",
		"_rewind_elapsed", "_rewind_index"],
}


static func encode(app) -> String:
	var state := {
		"controller": _fields(app, CONTROLLER), "owner": app.enemy_director.actors.find(app._gravity_caster),
		"snake": _fields(app.rules.snake, ["cells", "direction"]),
		"wallet": _fields(app.round_manager.wallet, ["balance", "total_collected"]),
		"rules_rng": app.rules._random.state, "core_rng": app.enemy_director._random.state,
		"apple_rng": app._enemy_food_random.state, "pack_rng": app.ability_pack.rng.state,
		"event_rng": app.risk_events.rng.state, "extended_rng": app.extended._random.state,
		"actors": [],
	}
	for field: String in SECTIONS:
		state[field] = _fields(app.get(field), SECTIONS[field])
	for actor in app.enemy_director.actors:
		if actor is not SnakeGravityCoreEnemy: return ""
		var entry := _fields(actor, CORE)
		entry["rng"] = actor._random.state
		entry["status"] = app.enemy_director.ability_status.records.get(app.enemy_director.ability_status.key_for(actor), {})
		var respawn: Variant = app.enemy_director._galactic_respawns.get(actor.get_instance_id())
		entry["respawn"] = respawn
		state.actors.append(entry)
	return Marshalls.variant_to_base64(state)


static func decode(blob: Variant, board) -> Dictionary:
	if not blob is String or blob.is_empty() or blob.length() > 190000: return {}
	var state: Variant = Marshalls.base64_to_variant(blob, false)
	if not state is Dictionary or not state.get("snake") is Dictionary or not state.get("controller") is Dictionary:
		return {}
	var body: Variant = state.snake.get("cells")
	if not body is Array or body.is_empty() or body.size() > board.columns * board.rows: return {}
	var seen := {}
	for cell in body:
		if not cell is Vector2i or not board.contains(cell) or seen.has(cell): return {}
		seen[cell] = true
	if not state.snake.get("direction") in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: return {}
	var phase: Variant = state.controller.get("_gravity_phase")
	if not phase is int or phase < 0 or phase > 3: return {}
	if phase >= 1:
		var target: Variant = state.controller.get("_gravity_target")
		if not target is Vector2i or not Rect2i(3, 3, board.columns - 6, board.rows - 6).has_point(target): return {}
	if phase >= 2:
		var entry: Variant = state.controller.get("_gravity_entry")
		if not entry is Vector2i or not board.contains(entry): return {}
	if not state.get("owner") is int or not state.get("actors") is Array or state.actors.size() not in [1, 2]: return {}
	if phase == 1 and (state.owner < 0 or state.owner >= state.actors.size()): return {}
	for key in ["_gravity_clock", "_gravity_closing_left", "_gravity_retry_left"]:
		var timer: Variant = state.controller.get(key)
		if not timer is float or not is_finite(timer) or timer < 0.0 or timer > 5.0: return {}
	if phase == 2:
		var split := false
		for i in range(1, body.size()):
			if body[i - 1] == state.controller._gravity_target and body[i] == state.controller._gravity_entry:
				split = true
				break
		if not split: return {}
	for actor in state.actors:
		if not actor is Dictionary or not actor.get("status") is Dictionary or not actor.get("rng") is int: return {}
	for key in ["rules_rng", "core_rng", "apple_rng", "pack_rng", "event_rng", "extended_rng"]:
		if not state.get(key) is int: return {}
	if not state.get("wallet") is Dictionary: return {}
	for section: String in SECTIONS:
		if not state.get(section) is Dictionary: return {}
	return state


static func apply(app, state: Dictionary) -> void:
	_restore(app, CONTROLLER, state.controller)
	for section: String in SECTIONS:
		_restore(app.get(section), SECTIONS[section], state[section])
	app.rules.snake.cells.assign(state.snake.cells)
	app.rules.snake.direction = state.snake.direction
	_restore(app.round_manager.wallet, ["balance", "total_collected"], state.wallet)
	app.rules._random.state = state.rules_rng
	app.enemy_director._random.state = state.core_rng
	app._enemy_food_random.state = state.apple_rng
	app.ability_pack.rng.state = state.pack_rng
	app.risk_events.rng.state = state.event_rng
	app.extended._random.state = state.extended_rng
	for index in mini(app.enemy_director.actors.size(), state.actors.size()):
		var actor = app.enemy_director.actors[index]
		var entry: Dictionary = state.actors[index]
		_restore(actor, CORE, entry)
		actor._random.state = entry.rng
		if not entry.status.is_empty():
			app.enemy_director.ability_status.records[app.enemy_director.ability_status.key_for(actor)] = entry.status
		if entry.get("respawn") != null:
			app.enemy_director._galactic_respawns[actor.get_instance_id()] = entry.respawn


static func _fields(source: Object, keys: Array) -> Dictionary:
	var result := {}
	for key: String in keys: result[key] = source.get(key)
	return result


static func _restore(destination: Object, keys: Array, state: Dictionary) -> void:
	for key: String in keys:
		if state.has(key) and typeof(state[key]) == typeof(destination.get(key)):
			var current: Variant = destination.get(key)
			if current is Array and current.is_typed():
				current.assign(state[key])
			else:
				destination.set(key, state[key])
