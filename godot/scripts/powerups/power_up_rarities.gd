class_name SnakePowerUpRarities
extends RefCounted
## Integer tickets preserve the exact 0.05% Galactic base probability.
## Missing eligible tiers use their original relative weights as a fallback.

const ORDER: Array[String] = ["common", "rare", "epic", "legendary", "galactic"]
const WEIGHTS := {"common": 5495, "rare": 3000, "epic": 1200, "legendary": 300, "galactic": 5}
const LABELS := {"common": "Gewöhnlich", "rare": "Selten", "epic": "Episch", "legendary": "Legendär", "galactic": "Galaktisch"}
const COLORS := {"common": Color("aeb8c7"), "rare": Color("579eff"),
	"epic": Color("bd80ff"), "legendary": Color("ffd36a"), "galactic": Color("57f5ed")}
const TOTAL_WEIGHT: int = 10000


static func is_valid(id: String) -> bool:
	return id in ORDER


static func configuration() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in ORDER:
		result.append({"id": id, "name": LABELS[id], "weight": WEIGHTS[id],
			"total_weight": TOTAL_WEIGHT, "color": COLORS[id]})
	return result


static func rarity_for_ticket(ticket: int) -> String:
	if ticket < 0 or ticket >= TOTAL_WEIGHT:
		return ""
	var boundary: int = 0
	for id in ORDER:
		boundary += int(WEIGHTS[id])
		if ticket < boundary:
			return id
	return ""


static func roll(random: RandomNumberGenerator, available: Array[String]) -> String:
	if available.is_empty():
		return ""
	# Always roll the unchanged base distribution first, independently per slot.
	var rolled: String = rarity_for_ticket(random.randi_range(0, TOTAL_WEIGHT - 1))
	if rolled in available:
		return rolled
	var available_weight: int = 0
	for id in ORDER:
		if id in available:
			available_weight += int(WEIGHTS[id])
	if available_weight <= 0:
		return ""
	var ticket: int = random.randi_range(0, available_weight - 1)
	for id in ORDER:
		if id not in available:
			continue
		ticket -= int(WEIGHTS[id])
		if ticket < 0:
			return id
	return ""
