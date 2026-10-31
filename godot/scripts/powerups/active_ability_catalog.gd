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
const ACTIVE_BINDINGS := {1: FROST, 2: SLOW, 3: SHOCK, 4: REWIND, 5: PREDATOR, 6: DOUBLE}
const ALL_IDS := [FROST, SLOW, SHOCK, REWIND, PHOENIX, PREDATOR, DOUBLE]


static func for_key(keycode: int) -> String:
	if keycode >= KEY_1 and keycode <= KEY_6:
		return String(ACTIVE_BINDINGS.get(keycode - KEY_0, ""))
	if keycode >= KEY_KP_1 and keycode <= KEY_KP_6:
		return String(ACTIVE_BINDINGS.get(keycode - KEY_KP_0, ""))
	return ""


static func ability_for_key(keycode: int) -> String:
	return for_key(keycode)


static func slot_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for number in range(1, 8):
		result.append(String(ACTIVE_BINDINGS.get(number, "")))
	return result
