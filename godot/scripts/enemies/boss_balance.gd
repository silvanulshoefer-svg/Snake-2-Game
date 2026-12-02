class_name SnakeBossBalance
extends RefCounted
## Only round ten uses these values. Earlier enemy balance stays untouched.

const ROUND_NUMBER: int = 10
const DURATION_SECONDS: float = 60.0
const INTRO_SECONDS: float = 2.4
const FINISH_SECONDS: float = 0.8
const PHASE_TWO_ELAPSED_SECONDS: float = 20.0
const PHASE_THREE_ELAPSED_SECONDS: float = 40.0
const SEGMENT_COUNT: int = 7
const SEGMENT_SIZE: int = 4
const SEGMENT_PATH_SPACING: int = SEGMENT_SIZE
const PHASE_ONE_STEP_SECONDS: float = 0.25
const PHASE_ONE_PLAYER_STEP_FACTOR: float = 1.25
const PHASE_TWO_STEP_SECONDS: float = 0.22
const PHASE_THREE_STEP_SECONDS: float = 0.16
const SPAWN_RETRY_SECONDS: float = 0.5
const SPAWN_WARNING_SECONDS: float = 1.2
const SAFE_HEAD_DISTANCE: int = 5
const SAFE_FORWARD_CELLS: int = 3
const SPAWN_SEARCH_ATTEMPTS: int = 16
const LASER_PHASE_TWO_INTERVAL_SECONDS: float = 3.2
const LASER_PHASE_THREE_INTERVAL_SECONDS: float = 1.9
const FIRST_LASER_DELAY_SECONDS: float = 0.5
const LASER_WARNING_SECONDS: float = 1.25
const LASER_ACTIVE_SECONDS: float = 0.50
const LASER_MAX_COUNT: int = 2
const BLOCK_INTERVAL_SECONDS: float = 3.2
const FIRST_BLOCK_DELAY_SECONDS: float = 0.8
const BLOCK_WARNING_SECONDS: float = 1.2
const BLOCK_ACTIVE_SECONDS: float = 2.2
const BLOCK_PATCH_SIZE: int = 2
const BLOCK_MAX_CELLS: int = 12
const BLOCK_PATTERN_ATTEMPTS: int = 12
const BLOCK_TARGET_RADIUS: int = 5
const ESCAPE_MIN_STEPS: int = 12
const ESCAPE_SEARCH_LIMIT: int = 5000
const MIN_ANCHOR_ROUTE_AREA: int = 22
const NAVIGATION_DEPTH: int = 14
const NAVIGATION_BEAM_WIDTH: int = 6
const NAVIGATION_NODE_LIMIT: int = 260
const NAVIGATION_CACHE_STEPS: int = 4
const NAVIGATION_RECENT_CELLS: int = 48
const NAVIGATION_VISIT_PENALTY: float = 4.0
const STUCK_FAILED_STEPS: int = 3
const STUCK_SECONDS: float = 1.25
const RECOVERY_RETREAT_SECONDS: float = 0.6
# Anti-stuck head turn: the former tail becomes the head in place. Collision
# cells never move; only the end artwork turns during this many seconds.
const HEAD_TURN_SECONDS: float = 0.45
const HEAD_TURN_COOLDOWN_STEPS: int = 8
const OSCILLATION_WINDOW: int = 8
const OSCILLATION_MAX_CELLS: int = 3
# Own block attacks keep this many free cells around the whole body hull.
const BLOCK_BODY_CLEARANCE: int = 1
const ESCAPE_MIN_REGION_CELLS: int = 24
const ESCAPE_LENGTH_MARGIN_CELLS: int = 12
const ESCAPE_TERMINAL_FREE_CELLS: int = 12
const TIME_EPSILON_SECONDS: float = 0.000000001


static func parameters() -> Dictionary:
	return {"round": ROUND_NUMBER, "duration_seconds": DURATION_SECONDS,
		"intro_seconds": INTRO_SECONDS, "phase_two_elapsed_seconds": PHASE_TWO_ELAPSED_SECONDS,
		"phase_three_elapsed_seconds": PHASE_THREE_ELAPSED_SECONDS,
		"segment_count": SEGMENT_COUNT, "segment_size": SEGMENT_SIZE,
		"segment_path_spacing": SEGMENT_PATH_SPACING,
		"phase_one_step_seconds": PHASE_ONE_STEP_SECONDS,
		"phase_one_player_step_factor": PHASE_ONE_PLAYER_STEP_FACTOR,
		"phase_two_step_seconds": PHASE_TWO_STEP_SECONDS,
		"phase_three_step_seconds": PHASE_THREE_STEP_SECONDS,
		"laser_warning_seconds": LASER_WARNING_SECONDS, "laser_active_seconds": LASER_ACTIVE_SECONDS,
		"laser_phase_two_interval_seconds": LASER_PHASE_TWO_INTERVAL_SECONDS,
		"laser_phase_three_interval_seconds": LASER_PHASE_THREE_INTERVAL_SECONDS,
		"laser_max_count": LASER_MAX_COUNT, "block_warning_seconds": BLOCK_WARNING_SECONDS,
		"block_active_seconds": BLOCK_ACTIVE_SECONDS, "block_interval_seconds": BLOCK_INTERVAL_SECONDS,
		"block_max_cells": BLOCK_MAX_CELLS, "escape_search_limit": ESCAPE_SEARCH_LIMIT,
		"escape_min_steps": ESCAPE_MIN_STEPS}
