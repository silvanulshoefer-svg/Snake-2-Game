class_name SnakePowerUpRarities
extends RefCounted
## Integer tickets preserve the exact 0.05% Galactic base probability.
## Missing eligible tiers use the chosen profile's relative weights as fallback.

const ORDER: Array[String] = ["common", "rare", "epic", "legendary", "galactic"]
const WEIGHTS := {"common": 5495, "rare": 3000, "epic": 1200, "legendary": 300, "galactic": 5}
const LUCK_ONE_WEIGHTS := {"common": 4795, "rare": 3250, "epic": 1500, "legendary": 450, "galactic": 5}
const LUCK_TWO_WEIGHTS := {"common": 4090, "rare": 3500, "epic": 1800, "legendary": 600, "galactic": 10}
# Each owned level improves shop rarity. Integer tickets preserve exact totals.
const LUCK_THREE_WEIGHTS := {"common": 3080, "rare": 3800, "epic": 2300, "legendary": 800, "galactic": 20}
const LABELS := {"common": "Gewöhnlich", "rare": "Selten", "epic": "Episch", "legendary": "Legendär", "galactic": "Galaktisch"}
const COLORS := {"common": Color("aeb8c7"), "rare": Color("579eff"),
	"epic": Color("bd80ff"), "legendary": Color("ffd36a"), "galactic": Color("57f5ed")}
const TOTAL_WEIGHT: int = 10000


static func is_valid(id: String) -> bool:
	return id in ORDER


static func weights_for_luck(luck_level: int = 0) -> Dictionary:
	if luck_level >= 3:
		return LUCK_THREE_WEIGHTS.duplicate()
	if luck_level == 2: return LUCK_TWO_WEIGHTS.duplicate()
	return (LUCK_ONE_WEIGHTS if luck_level == 1 else WEIGHTS).duplicate()


static func configuration(luck_level: int = 0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var weights: Dictionary = weights_for_luck(luck_level)
	for id in ORDER:
		result.append({"id": id, "name": LABELS[id], "weight": weights[id],
			"total_weight": TOTAL_WEIGHT, "color": COLORS[id]})
	return result


static func rarity_for_ticket(ticket: int, luck_level: int = 0) -> String:
	if ticket < 0 or ticket >= TOTAL_WEIGHT:
		return ""
	var boundary: int = 0
	var weights: Dictionary = weights_for_luck(luck_level)
	for id in ORDER:
		boundary += int(weights[id])
		if ticket < boundary:
			return id
	return ""


static func roll(random: RandomNumberGenerator, available: Array[String], luck_level: int = 0) -> String:
	if available.is_empty():
		return ""
	# One profile applies to the whole shop generation, independently per slot.
	var weights: Dictionary = weights_for_luck(luck_level)
	var rolled: String = rarity_for_ticket(random.randi_range(0, TOTAL_WEIGHT - 1), luck_level)
	if rolled in available:
		return rolled
	var available_weight: int = 0
	for id in ORDER:
		if id in available:
			available_weight += int(weights[id])
	if available_weight <= 0:
		return ""
	var ticket: int = random.randi_range(0, available_weight - 1)
	for id in ORDER:
		if id not in available:
			continue
		ticket -= int(weights[id])
		if ticket < 0:
			return id
	return ""
