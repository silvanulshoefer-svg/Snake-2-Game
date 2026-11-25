class_name SnakeHydraBalance
extends RefCounted
## Only the final survival boss uses these values. Round-ten balance is separate.

const ROUND_NUMBER: int = 20
const DURATION_SECONDS: float = 60.0
const INTRO_SECONDS: float = 3.0
const FINISH_SECONDS: float = 1.2
const PHASE_TWO_ELAPSED_SECONDS: float = 20.0
const PHASE_THREE_ELAPSED_SECONDS: float = 40.0
const CORE_SIZE: int = 7
const EXTREME_CORE_SIZE: Vector2i = Vector2i(CORE_SIZE + 1, CORE_SIZE)
const HEAD_SIZE: int = 3
const HEAD_COUNT: int = 3
const HEAD_OFFSETS: Array[Vector2i] = [Vector2i(-3, -1), Vector2i(2, -5), Vector2i(CORE_SIZE + 2, -1)]
const HEAD_WANDER_RADIUS: int = 2
const CORE_STEP_SECONDS: Array[float] = [2.8, 2.2, 1.7]
const HEAD_STEP_SECONDS: Array[float] = [1.6, 1.3, 1.05]
const FIRST_ATTACK_DELAY_SECONDS: float = 0.7
const ATTACK_INTERVAL_SECONDS: Array[float] = [1.5, 1.05, 0.65]
const ATTACK_RETRY_SECONDS: float = 0.25
const MAJOR_ATTACK_LIMITS: Array[int] = [1, 2, 3]
const SPAWN_RETRY_SECONDS: float = 0.5
const SPAWN_WARNING_SECONDS: float = 1.4
const SPAWN_SEARCH_ATTEMPTS: int = 18
const SAFE_HEAD_DISTANCE: int = 5
const SAFE_FORWARD_CELLS: int = 3
const AREA_WARNING_SECONDS: Array[float] = [1.25, 1.10, 0.95]
const AREA_ACTIVE_SECONDS: Array[float] = [1.4, 1.65, 1.8]
const AREA_RADIUS: Array[int] = [1, 2, 2]
const AREA_TARGET_RADIUS: int = 5
const ATTACK_PLACEMENT_ATTEMPTS: int = 16
const PROJECTILE_WARNING_SECONDS: Array[float] = [1.20, 1.05, 0.90]
const PROJECTILE_STEP_SECONDS: Array[float] = [0.18, 0.15, 0.12]
const PROJECTILE_VOLLEY_COUNTS: Array[int] = [1, 2, 3]
const PROJECTILE_VOLLEY_SECONDS: Array[float] = [0.50, 0.42, 0.34]
const PROJECTILE_MAX_COUNT: int = 5
const SUMMON_WARNING_SECONDS: Array[float] = [1.35, 1.20, 1.05]
const SUMMON_LIFETIME_SECONDS: float = 5.0
const SUMMON_STEP_SECONDS: Array[float] = [0.95, 0.80, 0.65]
const SUMMON_COUNTS: Array[int] = [1, 2, 3]
const SUMMON_MAX_COUNT: int = 4
const SUMMON_SPAWN_DISTANCE: int = 4
const BLOCK_COUNTS: Array[int] = [0, 2, 3]
const BLOCK_ACTIVE_SECONDS: float = 2.2
const BLOCK_MAX_CELLS: int = 6
const MAX_ATTACK_RESERVED_CELLS: int = 64
const MAX_ATTACK_DANGER_CELLS: int = 36
const ESCAPE_MIN_STEPS: int = 16
const ESCAPE_SEARCH_LIMIT: int = 1000
const ESCAPE_FRAME_SEARCH_LIMIT: int = 2000
const TIME_EPSILON_SECONDS: float = 0.000000001


static func parameters() -> Dictionary:
	return {"round": ROUND_NUMBER, "duration_seconds": DURATION_SECONDS,
		"intro_seconds": INTRO_SECONDS, "finish_seconds": FINISH_SECONDS,
		"phase_two_elapsed_seconds": PHASE_TWO_ELAPSED_SECONDS,
		"phase_three_elapsed_seconds": PHASE_THREE_ELAPSED_SECONDS,
		"core_size": CORE_SIZE, "extreme_core_size": EXTREME_CORE_SIZE,
		"head_size": HEAD_SIZE, "head_count": HEAD_COUNT,
		"core_step_seconds": CORE_STEP_SECONDS.duplicate(), "head_step_seconds": HEAD_STEP_SECONDS.duplicate(),
		"major_attack_limits": MAJOR_ATTACK_LIMITS.duplicate(),
		"attack_interval_seconds": ATTACK_INTERVAL_SECONDS.duplicate(),
		"area_warning_seconds": AREA_WARNING_SECONDS.duplicate(), "area_active_seconds": AREA_ACTIVE_SECONDS.duplicate(),
		"projectile_warning_seconds": PROJECTILE_WARNING_SECONDS.duplicate(),
		"projectile_step_seconds": PROJECTILE_STEP_SECONDS.duplicate(),
		"projectile_volley_counts": PROJECTILE_VOLLEY_COUNTS.duplicate(),
		"projectile_max_count": PROJECTILE_MAX_COUNT,
		"summon_warning_seconds": SUMMON_WARNING_SECONDS.duplicate(),
		"summon_lifetime_seconds": SUMMON_LIFETIME_SECONDS, "summon_max_count": SUMMON_MAX_COUNT,
		"summon_step_seconds": SUMMON_STEP_SECONDS.duplicate(),
		"block_active_seconds": BLOCK_ACTIVE_SECONDS, "block_max_cells": BLOCK_MAX_CELLS,
		"max_attack_reserved_cells": MAX_ATTACK_RESERVED_CELLS,
		"max_attack_danger_cells": MAX_ATTACK_DANGER_CELLS,
		"escape_min_steps": ESCAPE_MIN_STEPS, "escape_search_limit": ESCAPE_SEARCH_LIMIT,
		"escape_frame_search_limit": ESCAPE_FRAME_SEARCH_LIMIT}
