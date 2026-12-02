class_name SnakeRoundSchedule
extends RefCounted
## The only source of round durations and future boss-round metadata.

const ROUND_COUNT: int = 20
const ROUND_DURATIONS: Array[float] = [
	20.0, 20.0, 20.0, 20.0, 30.0, # Round 5 (apple thief): 30 s in every tier.
	40.0, 40.0, 40.0, 40.0, 60.0,
	40.0, 40.0, 40.0, 40.0, 40.0,
	40.0, 40.0, 40.0, 40.0, 60.0,
]
const BOSS_ROUNDS: Array[int] = [10, 20]


static func duration_for(number: int) -> float:
	if number < 1 or number > ROUND_COUNT:
		return 0.0
	return ROUND_DURATIONS[number - 1]


static func is_boss_round(number: int) -> bool:
	return number in BOSS_ROUNDS


static func round_data(number: int) -> Dictionary:
	if number < 1 or number > ROUND_COUNT:
		return {}
	return {"round_number": number, "duration": duration_for(number),
		"boss_round": is_boss_round(number)}
