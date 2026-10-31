class_name SnakeInputRouter
extends Node
## Unhandled input lets native text fields consume letters such as P and WASD.

signal direction_requested(direction: Vector2i)
signal pause_requested
signal back_requested
signal burrow_requested
signal ability_requested(id: StringName)
signal sandbox_requested

const Abilities = preload("res://scripts/powerups/active_ability_catalog.gd")

var playing: bool = false
var paused: bool = false
var sandbox_enabled: bool = false

static func direction_for_key(keycode: int) -> Vector2i:
	match keycode:
		KEY_UP, KEY_W: return Vector2i.UP
		KEY_RIGHT, KEY_D: return Vector2i.RIGHT
		KEY_DOWN, KEY_S: return Vector2i.DOWN
		KEY_LEFT, KEY_A: return Vector2i.LEFT
	return Vector2i.ZERO

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.keycode
	if sandbox_enabled and (key == KEY_F1 or event.physical_keycode == KEY_F1):
		sandbox_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if playing:
		var ability: String = Abilities.for_key(key)
		if ability.is_empty(): ability = Abilities.for_key(event.physical_keycode)
		if not ability.is_empty():
			ability_requested.emit(StringName(ability))
			get_viewport().set_input_as_handled()
			return
		if key == KEY_SHIFT or event.physical_keycode == KEY_SHIFT:
			burrow_requested.emit()
			get_viewport().set_input_as_handled()
			return
		var direction := direction_for_key(key)
		if direction != Vector2i.ZERO:
			direction_requested.emit(direction)
			get_viewport().set_input_as_handled()
		elif key == KEY_ESCAPE or key == KEY_P:
			pause_requested.emit()
			get_viewport().set_input_as_handled()
	elif paused and (key == KEY_ESCAPE or key == KEY_P):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
	elif key == KEY_ESCAPE:
		back_requested.emit()
		get_viewport().set_input_as_handled()
