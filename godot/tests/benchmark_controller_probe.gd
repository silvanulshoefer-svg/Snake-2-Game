extends "res://scripts/game_controller.gd"
## Benchmark-only observer. Never installed in a normal game scene.
var profile_us: Dictionary = {}
var profile_calls: Dictionary = {}

func _record_cost(key: String, begin: int) -> void:
	profile_us[key] = int(profile_us.get(key,0)) + Time.get_ticks_usec()-begin
	profile_calls[key] = int(profile_calls.get(key,0))+1

func _present_enemies() -> void:
	var begin: int=Time.get_ticks_usec()
	super._present_enemies()
	_record_cost("enemy_present",begin)

func _present_power_ups() -> void:
	var begin: int=Time.get_ticks_usec()
	super._present_power_ups()
	_record_cost("power_present",begin)

func _update_round_hud() -> void:
	var begin: int=Time.get_ticks_usec()
	super._update_round_hud()
	_record_cost("hud",begin)

func _configure_extended_enemies() -> void:
	var begin: int=Time.get_ticks_usec()
	super._configure_extended_enemies()
	_record_cost("passive_status",begin)

func _advance_magnet(seconds: float) -> void:
	var begin: int=Time.get_ticks_usec()
	super._advance_magnet(seconds)
	_record_cost("magnet",begin)

func _ensure_enemy_safe_food() -> void:
	var begin: int=Time.get_ticks_usec()
	super._ensure_enemy_safe_food()
	_record_cost("food_safety",begin)

func _update_music_visuals() -> void:
	var begin: int=Time.get_ticks_usec()
	super._update_music_visuals()
	_record_cost("beat",begin)
