class_name SnakePowerUpPrices
extends RefCounted
## One shared round multiplier for every upgrade. Integer percentages avoid
## floating-point ceil errors at exact whole-apple boundaries.

const ROUND_INCREASE_PERCENT: int = 4
const PERCENT_DENOMINATOR: int = 100
const SHOP_PRICE_PERCENT: int = 85


static func for_round(base_price: int, upcoming_round: int) -> int:
	var factor: int = PERCENT_DENOMINATOR + ROUND_INCREASE_PERCENT * maxi(0, upcoming_round - 1)
	var numerator: int = maxi(0, base_price) * factor * SHOP_PRICE_PERCENT
	@warning_ignore("integer_division")
	return maxi(1, (numerator + 9999) / 10000)
