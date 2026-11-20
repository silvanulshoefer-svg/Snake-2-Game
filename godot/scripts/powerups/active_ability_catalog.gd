class_name SnakeActiveAbilityCatalog
extends RefCounted
## One binding table for the input router, inventory snapshots and fixed HUD slots.
## Gameplay data belongs to the existing PowerUpDefinition Resources, never here.

const FROST := "frost_wave"
const SLOW := "time_slow"
const SHOCK := "shock_wave"
const REWIND := "rewind"
const PHOENIX := "phoenix"
const PREDATOR := "predator"
const DOUBLE := "doppelganger"
const BURROW := "burrow"
const SPRINT := "sprint"
const ACTIVE_BINDINGS := {1: FROST, 2: SLOW, 3: SHOCK, 4: REWIND, 5: PREDATOR, 6: DOUBLE}
const AUTO_IDS := [FROST, SLOW, SHOCK, REWIND, PREDATOR, DOUBLE]
const ALL_IDS := [FROST, SLOW, SHOCK, REWIND, PHOENIX, PREDATOR, DOUBLE]
const BINDABLE_IDS := [FROST, SLOW, SHOCK, REWIND, PREDATOR, DOUBLE, BURROW, SPRINT]
const DEFAULT_KEYS := {
	FROST: KEY_1, SLOW: KEY_2, SHOCK: KEY_3, REWIND: KEY_4,
	PREDATOR: KEY_5, DOUBLE: KEY_6, BURROW: KEY_SHIFT, SPRINT: KEY_SPACE,
}
const DEFAULT_KEYPAD_KEYS := {
	FROST: KEY_KP_1, SLOW: KEY_KP_2, SHOCK: KEY_KP_3,
	REWIND: KEY_KP_4, PREDATOR: KEY_KP_5, DOUBLE: KEY_KP_6,
}
const LABELS := {
	FROST: "Frostwelle", SLOW: "Zeitlupe", SHOCK: "Schockwelle",
	REWIND: "Rückspulung", PREDATOR: "Jägerinstinkt",
	DOUBLE: "Doppelgänger", BURROW: "Graben", SPRINT: "Sprint",
}
const PROTECTED_KEYS := [
	KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
	KEY_ESCAPE, KEY_P, KEY_F1, KEY_F11, KEY_ENTER, KEY_KP_ENTER,
]


static func for_key(keycode: int) -> String:
	for id in BINDABLE_IDS:
		if keycode == int(DEFAULT_KEYS[id]) or keycode == int(DEFAULT_KEYPAD_KEYS.get(id, -1)):
			return id
	return ""


static func ability_for_key(keycode: int) -> String:
	return for_key(keycode)


static func action_for_id(id: String) -> String:
	return "snake_ability_" + id


static func default_bindings() -> Dictionary:
	return DEFAULT_KEYS.duplicate()


static func install_bindings(bindings: Dictionary) -> void:
	for id in BINDABLE_IDS:
		var action: String = action_for_id(id)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var keycode: int = int(bindings.get(id, DEFAULT_KEYS[id]))
		var event := InputEventKey.new()
		event.keycode = keycode
		InputMap.action_add_event(action, event)
		if keycode == int(DEFAULT_KEYS[id]) and DEFAULT_KEYPAD_KEYS.has(id):
			var keypad_event := InputEventKey.new()
			keypad_event.keycode = int(DEFAULT_KEYPAD_KEYS[id])
			InputMap.action_add_event(action, keypad_event)


static func id_for_event(event: InputEvent) -> String:
	for id in BINDABLE_IDS:
		if matches_event(id, event):
			return id
	return ""


static func matches_event(id: String, event: InputEvent) -> bool:
	if not event is InputEventKey:
		return false
	var action: String = action_for_id(id)
	if not InputMap.has_action(action):
		return false
	for binding in InputMap.action_get_events(action):
		if not binding is InputEventKey:
			continue
		if event.keycode != KEY_NONE and event.keycode == binding.keycode:
			return true
		if event.physical_keycode != KEY_NONE and binding.physical_keycode != KEY_NONE \
				and event.physical_keycode == binding.physical_keycode:
			return true
	return false


static func keycode_for_id(id: String) -> int:
	var action: String = action_for_id(id)
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var keycode: int = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
				if keycode != KEY_NONE:
					return keycode
	return int(DEFAULT_KEYS.get(id, KEY_NONE))


static func key_label(id: String) -> String:
	var keycode: int = keycode_for_id(id)
	match keycode:
		KEY_SPACE: return "Leertaste"
		KEY_SHIFT: return "Shift"
		KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9:
			return "Num " + OS.get_keycode_string(keycode - KEY_KP_0 + KEY_0)
	return OS.get_keycode_string(keycode)


static func binding_error(id: String, keycode: int, bindings: Dictionary) -> String:
	if id not in BINDABLE_IDS or keycode == KEY_NONE:
		return "Diese Taste kann nicht verwendet werden."
	if is_protected_key(keycode):
		return "Bewegungs-, Pause- und Systemtasten sind geschützt."
	for other_id in BINDABLE_IDS:
		if other_id == id:
			continue
		var other_key: int = int(bindings.get(other_id, DEFAULT_KEYS[other_id]))
		if keycode == other_key or (other_key == int(DEFAULT_KEYS[other_id])
				and keycode == int(DEFAULT_KEYPAD_KEYS.get(other_id, KEY_NONE))):
			return "Diese Taste ist bereits einer anderen Fähigkeit zugewiesen."
	return ""


static func is_protected_key(keycode: int) -> bool:
	return keycode in PROTECTED_KEYS


static func bindings_are_valid(bindings: Dictionary) -> bool:
	for id in BINDABLE_IDS:
		var keycode: Variant = bindings.get(id, DEFAULT_KEYS[id])
		if not keycode is int or not binding_error(id, int(keycode), bindings).is_empty():
			return false
	return true


static func slot_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for number in range(1, 8):
		result.append(String(ACTIVE_BINDINGS.get(number, "")))
	return result
