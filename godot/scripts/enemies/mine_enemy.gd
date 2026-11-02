class_name SnakeMineEnemy
extends "res://scripts/enemies/enemy_base.gd"
## A stationary, announced hazard. Every relocation gets a fresh warning.


func _init(random_seed: int = -1) -> void:
	super(random_seed)
	enemy_id = "mine"
	body_size = Vector2i(2, 2)


func _activate(_rules) -> void:
	phase = "active"
	phase_left = Balance.MINE_ACTIVE_SECONDS
	next_cell = cell


func _active_tick(delta: float, _rules, _result: Dictionary) -> void:
	if _countdown(delta):
		_hide("cooldown", attack_seconds(Balance.MINE_COOLDOWN_SECONDS))
