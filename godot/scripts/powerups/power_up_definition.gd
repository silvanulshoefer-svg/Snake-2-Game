class_name SnakePowerUpDefinition
extends Resource
## Future power-ups are data Resources or subclasses of this Resource.
## This base class deliberately has no gameplay effect or built-in product.

const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export_enum("common", "rare", "epic", "legendary", "galactic") var rarity: String = "common"
@export_range(0, 1000000, 1) var price: int = 0
@export_range(1, 1000000, 1) var max_level: int = 1
@export var permanent: bool = true
@export var consumable: bool = false
# -1 means this definition does not use a charge counter.
@export_range(-1, 1000000, 1) var charges_per_purchase: int = -1
@export var allow_at_max_level: bool = false
# Required power-up IDs mapped to their minimum owned levels.
@export var prerequisites: Dictionary = {}


func validation_error() -> String:
	if String(id).strip_edges().is_empty() or display_name.strip_edges().is_empty():
		return "missing_identity"
	if not Rarities.is_valid(rarity):
		return "invalid_rarity"
	if price < 0 or max_level < 1 or charges_per_purchase < -1:
		return "invalid_values"
	for required_id in prerequisites:
		var level: Variant = prerequisites[required_id]
		if String(required_id).strip_edges().is_empty() or typeof(level) != TYPE_INT or int(level) < 1:
			return "invalid_prerequisite"
	return ""


func purchase_requirement(_context: Dictionary) -> bool:
	return true


func round_started(_context: Dictionary) -> void:
	pass


func round_ended(_context: Dictionary) -> void:
	pass


func charge_consumed(_context: Dictionary) -> void:
	pass
