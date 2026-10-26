class_name SnakeEnemyBalance
extends RefCounted
## Central first-five-round balance. No bosses or combinations.

const ROUND_ENEMIES: Dictionary = {1: "mine", 2: "beetle", 3: "chaser", 4: "bomb", 5: "thief"}
const VISUAL_SCALE: float = 1.35
const MOBILE_SPEED_FACTOR: float = 1.5
const MIN_MOVE_WARNING_SECONDS: float = 0.45
const SPAWN_WARNING_SECONDS: float = 1.1
const SPAWN_RETRY_SECONDS: float = 0.5
const SAFE_HEAD_DISTANCE: int = 4
const SAFE_FORWARD_CELLS: int = 3
const MINE_ACTIVE_SECONDS: float = 2.1
const MINE_COOLDOWN_SECONDS: float = 0.35
const BEETLE_STEP_SECONDS: float = 0.8 / MOBILE_SPEED_FACTOR
const BEETLE_TURN_STEPS: int = 3
const CHASER_STEP_SECONDS: float = 0.85 / MOBILE_SPEED_FACTOR
const CHASER_LOOKAHEAD_CELLS: int = 2
const THIEF_STEP_SECONDS: float = 0.75 / MOBILE_SPEED_FACTOR
const BOMB_COUNTDOWN_SECONDS: float = 3.0
const BOMB_URGENT_SECONDS: float = 1.3
const BOMB_EXPLOSION_SECONDS: float = 0.7
const BOMB_COOLDOWN_SECONDS: float = 0.5
const BOMB_BLAST_RADIUS: int = 2


static func enemy_id_for_round(number: int) -> String:
	return str(ROUND_ENEMIES.get(number, ""))


static func parameters_for(enemy_id: String) -> Dictionary:
	var result: Dictionary = {
		"warning_seconds": SPAWN_WARNING_SECONDS,
		"retry_seconds": SPAWN_RETRY_SECONDS,
		"safe_head_distance": SAFE_HEAD_DISTANCE,
		"safe_forward_cells": SAFE_FORWARD_CELLS,
		"visual_scale": VISUAL_SCALE,
		"minimum_move_warning_seconds": MIN_MOVE_WARNING_SECONDS,
	}
	match enemy_id:
		"mine":
			result.merge({"active_seconds": MINE_ACTIVE_SECONDS, "cooldown_seconds": MINE_COOLDOWN_SECONDS})
		"beetle":
			result["step_seconds"] = BEETLE_STEP_SECONDS
			result["turn_steps"] = BEETLE_TURN_STEPS
		"chaser":
			result["step_seconds"] = CHASER_STEP_SECONDS
			result["lookahead_cells"] = CHASER_LOOKAHEAD_CELLS
		"thief":
			result["step_seconds"] = THIEF_STEP_SECONDS
		"bomb":
			result.merge({"countdown_seconds": BOMB_COUNTDOWN_SECONDS,
				"urgent_seconds": BOMB_URGENT_SECONDS, "explosion_seconds": BOMB_EXPLOSION_SECONDS,
				"cooldown_seconds": BOMB_COOLDOWN_SECONDS, "blast_radius": BOMB_BLAST_RADIUS})
	return result
