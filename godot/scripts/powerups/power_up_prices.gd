class_name SnakePowerUpPrices
extends RefCounted
## One shared round multiplier for every upgrade. Integer percentages avoid
## floating-point ceil errors at exact whole-apple boundaries.

const ROUND_INCREASE_PERCENT: int = 4
const PERCENT_DENOMINATOR: int = 100
const SHOP_PRICE_PERCENT: int = 85


static func for_round(base_price: int, upcoming_round: int, price_percent: int = 100, discount_percent: int = 0) -> int:
	var factor: int = PERCENT_DENOMINATOR + ROUND_INCREASE_PERCENT * maxi(0, upcoming_round - 1)
	var numerator: int = maxi(0, base_price) * factor * SHOP_PRICE_PERCENT * price_percent * (100 - discount_percent)
	@warning_ignore("integer_division")
	return maxi(1, (numerator + 99999999) / 100000000)
