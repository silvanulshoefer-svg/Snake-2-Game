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
@export var level_prices: Array[int] = []
@export var level_descriptions: PackedStringArray = []
# Optional exact charge count on each upgrade; -1 denotes unlimited charges.
@export var level_charges: Array[int] = []
# Active abilities share this Resource and the manager's existing owned state.
# Existing passive products leave these optional fields at their defaults.
@export_range(0, 7, 1) var activation_key: int = 0
@export var icon_glyph: String = ""
@export_enum("none", "round", "cooldown", "run") var charge_scope: String = "none"
@export_range(0.0, 1000000.0) var cooldown_seconds: float = 0.0
@export var level_effects: Array[Dictionary] = []


func validation_error() -> String:
	if String(id).strip_edges().is_empty() or display_name.strip_edges().is_empty():
		return "missing_identity"
	if not Rarities.is_valid(rarity):
		return "invalid_rarity"
	if price < 0 or max_level < 1 or charges_per_purchase < -1:
		return "invalid_values"
	if activation_key < 0 or activation_key > 7 or charge_scope not in ["none", "round", "cooldown", "run"]:
		return "invalid_ability_configuration"
	if not is_finite(cooldown_seconds) or cooldown_seconds < 0.0:
		return "invalid_ability_cooldown"
	for values in [level_prices, level_descriptions, level_charges, level_effects]:
		if not values.is_empty() and values.size() != max_level:
			return "invalid_level_data"
	for value in level_prices:
		if value < 0: return "invalid_level_price"
	for value in level_charges:
		if value < -1: return "invalid_level_charges"
	for effect in level_effects:
		for field in effect:
			if typeof(effect[field]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(effect[field])) or float(effect[field]) < 0.0:
				return "invalid_level_effect"
	for required_id in prerequisites:
		var level: Variant = prerequisites[required_id]
		if String(required_id).strip_edges().is_empty() or typeof(level) != TYPE_INT or int(level) < 1:
			return "invalid_prerequisite"
	return ""


func price_for_level(level: int) -> int:
	return level_prices[clampi(level, 1, max_level) - 1] if not level_prices.is_empty() else price


func description_for_level(level: int) -> String:
	return level_descriptions[clampi(level, 1, max_level) - 1] if not level_descriptions.is_empty() else description


func charges_after_purchase(level: int, previous: int) -> int:
	if not level_charges.is_empty():
		return level_charges[clampi(level, 1, max_level) - 1]
	return maxi(0, previous) + charges_per_purchase if charges_per_purchase >= 0 else previous


func effect_for_level(level: int) -> Dictionary:
	return level_effects[clampi(level, 1, max_level) - 1].duplicate(true) if not level_effects.is_empty() else {}


func purchase_requirement(_context: Dictionary) -> bool:
	return true


func round_started(_context: Dictionary) -> void:
	pass


func round_ended(_context: Dictionary) -> void:
	pass


func charge_consumed(_context: Dictionary) -> void:
	pass
