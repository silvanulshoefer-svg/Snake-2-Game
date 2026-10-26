class_name SnakeEnemyDirector
extends RefCounted
## One round-specific actor. No scene, theme, Snake mutation or persistence.

const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Beetle = preload("res://scripts/enemies/beetle_enemy.gd")
const Chaser = preload("res://scripts/enemies/chaser_enemy.gd")
const Bomb = preload("res://scripts/enemies/bomb_enemy.gd")
const Thief = preload("res://scripts/enemies/thief_enemy.gd")

var enemy: RefCounted = null
var _random := RandomNumberGenerator.new()


func _init(random_seed: int = -1) -> void:
	if random_seed < 0:
		_random.randomize()
	else:
		_random.seed = random_seed


func start_round(number: int, rules) -> void:
	clear()
	var random_seed: int = _random.randi()
	match Balance.enemy_id_for_round(number):
		"mine":
			enemy = Mine.new(random_seed)
		"beetle":
			enemy = Beetle.new(random_seed)
		"chaser":
			enemy = Chaser.new(random_seed)
		"bomb":
			enemy = Bomb.new(random_seed)
		"thief":
			enemy = Thief.new(random_seed)
	if enemy != null:
		enemy.start(rules)


func clear() -> void:
	enemy = null


func advance_time(delta: float, rules) -> Dictionary:
	var empty: Dictionary = {"lethal": false, "food_stolen": false}
	if enemy == null or not is_finite(delta) or delta <= 0.0:
		return empty
	# Existing contact wins over an expiring hazard. The controller also checks
	# after each Snake step, so crossing an active cell cannot be lost at a tick.
	if enemy.hits_snake(rules.snake.cells):
		empty["lethal"] = true
		return empty
	return enemy.advance_time(delta, rules)


func hits_snake(cells: Array[Vector2i]) -> bool:
	return enemy != null and enemy.hits_snake(cells)


func reserved_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if enemy != null:
		result.assign(enemy.reserved_cells())
	return result


func snapshot() -> Dictionary:
	if enemy != null:
		return enemy.snapshot()
	var cells: Array[Vector2i] = []
	return {"enemy_id": "", "phase": "waiting", "cell": Vector2i(-1, -1),
		"next_cell": Vector2i(-1, -1), "heading": Vector2i.ZERO, "phase_left": 0.0,
		"time": 0.0, "warning_cells": cells.duplicate(), "danger_cells": cells.duplicate()}
