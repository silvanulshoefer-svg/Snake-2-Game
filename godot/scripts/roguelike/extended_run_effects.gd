extends RefCounted
## Round-local state, with no menus, storage, input polling or rendering calls.
const Flight = preload("res://scripts/roguelike/apple_flight.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
var stamina: float = 0.0
var sprint_capacity: float = 0.0
var sprint_unlimited: bool = false
var sprint_held: bool = false
var exhausted: bool = false
var breed_elapsed: float = 0.0
var apple_count: int = 0
var flames: Array[Dictionary] = []
var decoys: Array[Dictionary] = []
var flights: Dictionary = {}
var _serial: int = 0
var _random := RandomNumberGenerator.new()

func configure(manager) -> void:
	var sprint: Dictionary = manager.more_config("sprint")
	sprint_unlimited = bool(sprint.get("unlimited", false))
	var capacity: float = float(sprint.get("duration", 0.0))
	if capacity != sprint_capacity:
		stamina = capacity if sprint_capacity <= 0 else minf(capacity, stamina + maxf(0, capacity - sprint_capacity))
		sprint_capacity = capacity
	if manager.ability_level("snake_king") == 0:
		decoys.clear()
		apple_count = 0
	if manager.ability_level("fire_tail") == 0: flames.clear()
	if manager.ability_level("apple_breeder") == 0: breed_elapsed = 0

func reset() -> void:
	stamina = 0
	sprint_capacity = 0
	sprint_unlimited = false
	sprint_held = false
	exhausted = false
	breed_elapsed = 0
	apple_count = 0
	flames.clear()
	decoys.clear()
	flights.clear()

func begin_round() -> void:
	# Shop neither restores nor spends stamina. Only round-owned fields reset.
	sprint_held = false
	exhausted = false
	breed_elapsed = 0
	flames.clear()
	decoys.clear()
	flights.clear()

func sprinting() -> bool:
	return sprint_held and (sprint_unlimited or (stamina > 0.000000001 and not exhausted))


func active_sprint_seconds(seconds: float) -> float:
	if not sprinting(): return 0.0
	return seconds if sprint_unlimited else minf(seconds, stamina)

func hold(pressed: bool) -> void:
	sprint_held = pressed
	if not pressed: exhausted = false

func boundary(manager) -> float:
	configure(manager)
	var result: float = stamina if sprinting() and not sprint_unlimited else INF
	var interval: float = float(manager.more_config("apple_breeder").get("interval", 0.0))
	if interval > 0: result = minf(result, maxf(0.000000001, interval - breed_elapsed))
	return result

func leave_cell(cell: Vector2i, manager) -> void:
	if manager.ability_level("fire_tail") <= 0: return
	var duration: float = 2.0 * float(manager.character.get("flame_duration", 1.0))
	for flame in flames:
		if flame.cell == cell:
			flame.remaining = duration
			return
	flames.append({"cell": cell, "remaining": duration})

func collected(manager, rules, director) -> Dictionary:
	var every: int = int(manager.more_config("snake_king").get("every", 0))
	if every > 0: apple_count += 1
	if every > 0 and apple_count % every == 0:
		_summon(rules, director, 5.0 * float(manager.character.get("decoy_duration", 1.0)))
	return {"time_cut": float(manager.more_config("time_thief").get("seconds", 0.0))}

func _summon(rules, director, duration: float = 5.0) -> void:
	var blocked: Dictionary = {}
	for at in rules.snake.cells + director.reserved_cells() + director.danger_cells(): blocked[at] = true
	for decoy in decoys:
		for at in decoy.cells: blocked[at] = true
	for radius in range(1, 5):
		for offset in [Vector2i(radius, 0), Vector2i(0, radius), Vector2i(-radius, 0), Vector2i(0, -radius)]:
			var cells: Array[Vector2i] = []
			var head: Vector2i = rules.snake.head + offset
			for index in range(3): cells.append(head + Vector2i.LEFT * index)
			var valid: bool = true
			for at in cells:
				if not rules.board.contains(at) or blocked.has(at): valid = false
			if not valid: continue
			_serial += 1
			decoys.append({"id": _serial, "cells": cells, "remaining": duration, "elapsed": 0.0})
			return

func advance(seconds: float, manager, rules, director) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not is_finite(seconds) or seconds <= 0: return events
	configure(manager)
	if sprinting() and not sprint_unlimited:
		stamina = maxf(0, stamina - seconds)
		if stamina <= 0.000000001: exhausted = true
	else:
		stamina = minf(sprint_capacity, stamina + sprint_capacity * seconds / 8.0)
	# Clocks consume full active time; spawning is bounded by real board capacity.
	var interval: float = float(manager.more_config("apple_breeder").get("interval", 0.0))
	if interval > 0:
		breed_elapsed += seconds
		var count: int = mini(rules.board.columns * rules.board.rows, floori((breed_elapsed + 0.000000001) / interval))
		if count > 0: breed_elapsed = maxf(0, fmod(breed_elapsed + 0.000000001, interval))
		for index in range(count):
			var occupied: Array[Vector2i] = director.reserved_cells()
			occupied.append_array(director.danger_cells())
			var apple: Dictionary = rules.spawn_extra(occupied)
			if apple.is_empty(): break
			events.append({"kind": "apple_grow", "cell": apple.cell})
	for index in range(flames.size()-1, -1, -1):
		flames[index].remaining -= seconds
		if flames[index].remaining <= 0.000000001:
			events.append({"kind": "fire_smoke", "cell": flames[index].cell})
			flames.remove_at(index)
	var danger: Dictionary = {}
	var player_cells: Dictionary = {}
	if not decoys.is_empty():
		for at in director.danger_cells(): danger[at] = true
		for at in rules.snake.cells: player_cells[at] = true
	for index in range(decoys.size()-1, -1, -1):
		var decoy: Dictionary = decoys[index]
		decoy.remaining -= seconds
		decoy.elapsed += seconds
		var hit: bool = false
		for at in decoy.cells:
			if at in danger: hit = true
		if hit or decoy.remaining <= 0.000000001:
			events.append({"kind": "king_fade", "cell": decoy.cells[0]})
			decoys.remove_at(index)
			continue
		if decoy.elapsed >= 0.18:
			decoy.elapsed = fmod(decoy.elapsed, 0.18)
			var choices: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
			choices.sort_custom(func(a, b): return Vector2(decoy.cells[0]+a-rules.snake.head).length_squared() > Vector2(decoy.cells[0]+b-rules.snake.head).length_squared())
			for direction in choices:
				var next: Vector2i = decoy.cells[0] + direction
				if not rules.board.contains(next) or player_cells.has(next) or next in decoy.cells: continue
				decoy.cells.push_front(next)
				decoy.cells.pop_back()
				break
	return events

func advance_extra_apples(seconds: float, manager, rules, head: Vector2, disabled: bool) -> Array[Dictionary]:
	var collected_apples: Array[Dictionary] = []
	var cosmic: bool = manager.passive_owned(manager.COSMIC)
	var radius: float = manager.magnet_radius()
	var segment_radius: float = manager.segment_magnet_radius()
	for apple in rules.extra_food:
		if apple.claimed or (disabled and not cosmic): continue
		var segment: int = 0
		if not cosmic and (radius <= 0 or Vector2(apple.cell-rules.snake.head).length() > radius):
			segment = Flight.segment_magnet_target(rules, segment_radius, apple.cell)
			if segment <= 0: continue
		var flight = Flight.new()
		flight.start(Layout.cell_center(apple.cell), bool(apple.golden), cosmic)
		flight.segment = segment
		flights[int(apple.id)] = flight
		apple.claimed = true
	for id in flights.keys():
		var flight = flights[id]
		if disabled and not cosmic: continue
		flight.cosmic = cosmic
		if flight.advance(seconds, Flight.magnet_target_position(rules, flight.segment, head), Layout.CELL_SIZE, 0.12):
			var value: int = rules.collect_extra(int(id), true, manager.COSMIC_MAX_LENGTH if cosmic else 0)
			if value > 0: collected_apples.append({"value": value, "golden": value == 5, "duplicate": rules.last_apple_duplicate})
			flights.erase(id)
	return collected_apples

func hud_snapshot(manager) -> Dictionary:
	configure(manager)
	return {"stamina": stamina, "sprint_capacity": sprint_capacity, "sprint_unlimited": sprint_unlimited, "sprinting": sprinting(), "products": _products(manager)}

func _products(manager) -> Array:
	var products: Array = []
	for id in manager.MORE_IDS + manager.NEW_PASSIVES:
		if manager.ability_level(id) > 0:
			var definition = manager._definitions[id]
			products.append({"id": id, "icon": definition.icon, "name": definition.display_name, "level": manager.ability_level(id), "rarity": definition.rarity})
	return products

func snapshot(manager, rules, include_products: bool = true) -> Dictionary:
	configure(manager)
	var result := {"stamina": stamina, "sprint_capacity": sprint_capacity, "sprint_unlimited": sprint_unlimited, "sprinting": sprinting(), "extra_food": rules.extra_food.duplicate(true), "flames": flames.duplicate(true), "decoys": decoys.duplicate(true), "static_radius": float(manager.more_config("static_field").get("radius", 0)), "black_hole": manager.passive_owned("black_hole"), "extra_flights": [], "products": []}
	for flight in flights.values(): result.extra_flights.append(flight.snapshot())
	if include_products: result.products = _products(manager)
	return result
