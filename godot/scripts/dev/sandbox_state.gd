class_name SnakeSandboxState
extends RefCounted
## Session-only test options. No preferences, persistence or gameplay copies.

const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const EnemyBalance = preload("res://scripts/enemies/enemy_balance.gd")
const EnemyAppearance = preload("res://scripts/data/enemy_appearance_catalog.gd")
const GAME_SPEEDS: Array[float] = [0.25, 0.5, 1.0, 1.5, 2.0]

var active: bool = false
var round_number: int = 1
var immortal: bool = true
var timer_paused: bool = false
var timer_disabled: bool = false
var enemies_paused: bool = false
var game_speed: float = 1.0
var player_speed: float = 1.0
var saved_apple_test_balance: int = -1


func start(number: int = 1) -> bool:
	if number < 1 or number > Schedule.ROUND_COUNT: return false
	reset()
	active = true
	round_number = number
	return true


func reset() -> void:
	active = false
	round_number = 1
	immortal = true
	timer_paused = false
	timer_disabled = false
	enemies_paused = false
	game_speed = 1.0
	player_speed = 1.0
	saved_apple_test_balance = -1


func set_saved_apple_test_balance(value: int) -> bool:
	if not active or value < -1 or value > 1000000: return false
	saved_apple_test_balance = value
	return true


func set_round_number(number: int) -> bool:
	if not active or number < 1 or number > Schedule.ROUND_COUNT: return false
	round_number = number
	return true


func set_immortal(enabled: bool) -> bool:
	if not active: return false
	immortal = enabled
	return true


func set_timer_paused(enabled: bool) -> bool:
	if not active: return false
	timer_paused = enabled
	return true


func set_timer_disabled(enabled: bool) -> bool:
	if not active: return false
	timer_disabled = enabled
	return true


func set_enemies_paused(enabled: bool) -> bool:
	if not active: return false
	enemies_paused = enabled
	return true


func set_game_speed(value: float) -> bool:
	if not active or not is_finite(value) or value not in GAME_SPEEDS: return false
	game_speed = value
	return true


func set_player_speed(value: float) -> bool:
	if not active or not is_finite(value) or value < 0.25 or value > 3.0: return false
	player_speed = value
	return true


func snapshot() -> Dictionary:
	return {"active": active, "round_number": round_number, "immortal": active and immortal,
		"timer_paused": active and timer_paused, "timer_disabled": active and timer_disabled,
		"enemies_paused": active and enemies_paused, "game_speed": game_speed if active else 1.0,
		"player_speed": player_speed if active else 1.0, "unlimited_balance": active,
		"balance_text": "∞" if active else "0", "saved_apple_test_balance": saved_apple_test_balance}


func rounds_snapshot(background_id: String = "classic") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for number in range(1, Schedule.ROUND_COUNT + 1):
		var data: Dictionary = Schedule.round_data(number)
		var id: String = EnemyBalance.enemy_id_for_round(number)
		var appearance: Dictionary = EnemyAppearance.appearance(id, background_id)
		data.merge({"enemy_id": id, "name": appearance.enemy_label,
			"enemy_name": appearance.enemy_label, "world_name": appearance.label,
			"appearance": appearance, "selected": active and number == round_number}, true)
		result.append(data)
	return result
