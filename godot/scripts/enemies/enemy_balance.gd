class_name SnakeEnemyBalance
extends RefCounted
## Central normal-enemy balance. Boss parameters live in boss_balance.gd.

const ROUND_ENEMIES: Dictionary = {1: "mine", 2: "beetle", 3: "chaser", 4: "bomb", 5: "thief",
	6: "frost", 7: "laser", 8: "teleport", 9: "spider", 10: "machine_worm", 11: "poison",
	12: "electric_beetle", 13: "projectile_hunter", 14: "rammer",
	15: "shadow_snake", 16: "illusionist", 17: "arsonist", 18: "gravity_core", 19: "summoner", 20: "chaos_hydra"}
const VISUAL_SCALE: float = 1.35
const MOBILE_SPEED_FACTOR: float = 1.5
const MIN_MOVE_WARNING_SECONDS: float = 0.45
const SPAWN_WARNING_SECONDS: float = 1.1
const SPAWN_RETRY_SECONDS: float = 0.5
const SAFE_HEAD_DISTANCE: int = 4
const SAFE_FORWARD_CELLS: int = 3
const MINE_ACTIVE_SECONDS: float = 2.1
const MINE_COOLDOWN_SECONDS: float = 0.35
const BEETLE_STEP_SECONDS: float = 0.8 / MOBILE_SPEED_FACTOR / 2.0
const BEETLE_TURN_STEPS: int = 3
const CHASER_STEP_SECONDS: float = 0.85 / MOBILE_SPEED_FACTOR
const CHASER_LOOKAHEAD_CELLS: int = 2
const THIEF_STEP_SECONDS: float = 0.75 / MOBILE_SPEED_FACTOR / 2.0
const BOMB_COUNTDOWN_SECONDS: float = 3.0
const BOMB_URGENT_SECONDS: float = 1.3
const BOMB_EXPLOSION_SECONDS: float = 0.7
const BOMB_COOLDOWN_SECONDS: float = 0.5
const BOMB_BLAST_MARGIN: int = 1
const SECOND_ACTOR_AFTER_SECONDS: float = 20.0

# Bounded fields and shared control-effect durations.
const ADVANCED_ESCAPE_STEPS: int = 6
const ADVANCED_ESCAPE_SEARCH_LIMIT: int = 1200
const ADVANCED_MOBILE_SAFE_FORWARD_CELLS: int = 3
const ADVANCED_ATTACK_RETRY_SECONDS: float = 0.4
const ADVANCED_MAX_ATTACK_RETRIES: int = 3
const FROST_STEP_SECONDS: float = 0.32
const FROST_TURN_STEPS: int = 3
const FROST_FIELD_SECONDS: float = 3.2
const FROST_FIELD_WARNING_SECONDS: float = 0.25
const FROST_MAX_FIELDS: int = 7
const FROST_TURN_DELAY_SECONDS: float = 0.30
const FROST_STATUS_SECONDS: float = 1.6
const LASER_COOLDOWN_SECONDS: float = 1.0
const LASER_WARNING_SECONDS: float = 1.15
const LASER_ACTIVE_SECONDS: float = 0.50
const TELEPORT_IDLE_SECONDS: float = 0.85
const TELEPORT_WARNING_SECONDS: float = 0.90
const TELEPORT_PREFERRED_DISTANCE: int = 6
const SPIDER_STEP_SECONDS: float = 0.30
const SPIDER_TURN_STEPS: int = 2
const WEB_FIELD_SECONDS: float = 4.0
const WEB_FIELD_WARNING_SECONDS: float = 0.28
const WEB_MAX_FIELDS: int = 32
const WEB_DROP_STEPS: int = 2
const WEB_STOP_SECONDS: float = 0.75
const WEB_IMMUNITY_SECONDS: float = 0.50
const POISON_COOLDOWN_SECONDS: float = 1.1
const POISON_RING_WARNING_SECONDS: float = 0.90
const POISON_RING_GAP_SECONDS: float = 0.45
const POISON_FIELD_SECONDS: float = 4.4
const POISON_RADIUS: int = 3
const POISON_MAX_FIELDS: int = 24

# Rounds 12–16. These values do not change any earlier actor's parameters.
const ELECTRIC_BEETLE_STEP_SECONDS: float = 0.22
const ELECTRIC_BEETLE_TURN_STEPS: int = 3
const ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS: float = 1.7
const ELECTRIC_BEETLE_WARNING_SECONDS: float = 0.85
const ELECTRIC_BEETLE_ACTIVE_SECONDS: float = 0.45
const PROJECTILE_HUNTER_STEP_SECONDS: float = 0.34
const PROJECTILE_HUNTER_TURN_STEPS: int = 3
const PROJECTILE_HUNTER_ATTACK_INTERVAL_SECONDS: float = 1.1
const PROJECTILE_HUNTER_WARNING_SECONDS: float = 0.70
const PROJECTILE_STEP_SECONDS: float = 0.10
const PROJECTILE_MAX_COUNT: int = 5
const RAMMER_IDLE_SECONDS: float = 0.55
const RAMMER_WARNING_SECONDS: float = 1.0
const RAMMER_CHARGE_STEP_SECONDS: float = 0.065
const RAMMER_CHARGE_CELLS: int = 9
const RAMMER_RECOVERY_SECONDS: float = 0.80
const SHADOW_START_LENGTH: int = 5
const SHADOW_DEFAULT_STEP_SECONDS: float = 0.12
const SHADOW_STEP_FACTOR: float = 1.0
const ILLUSIONIST_STEP_SECONDS: float = 0.65
const ILLUSIONIST_TURN_STEPS: int = 2
const ILLUSIONIST_CREATE_INTERVAL_SECONDS: float = 1.7
const FAKE_APPLE_LIFETIME_SECONDS: float = 6.5
const FAKE_APPLE_MAX_COUNT: int = 6
const FAKE_APPLE_BATCH_COUNT: int = 2
const FAKE_APPLE_SHRINK_SEGMENTS: int = 3

# Rounds 17–19. Earlier actors retain their existing values and rules.
const ENDGAME_ESCAPE_STEPS: int = 12
const ENDGAME_ESCAPE_SEARCH_LIMIT: int = 5000
const ENDGAME_PLACEMENT_ATTEMPTS: int = 24
const ARSONIST_STEP_SECONDS: float = 0.22
const ARSONIST_TURN_STEPS: int = 3
const ARSONIST_ATTACK_INTERVAL_SECONDS: float = 1.3
const ARSONIST_WARNING_SECONDS: float = 0.85
const ARSONIST_FIELD_SECONDS: float = 3.3
const ARSONIST_MAX_FIELDS: int = 48
const ARSONIST_PATCHES_PER_ATTACK: int = 2
const ARSONIST_PATTERN_ATTEMPTS: int = 12
const ARSONIST_PATTERN_RADIUS: int = 4
const ARSONIST_LINE_MIN_LENGTH: int = 3
const ARSONIST_LINE_MAX_LENGTH: int = 5
const GRAVITY_FIELD_RADIUS: int = 3
const GRAVITY_FIELD_INTERVAL_SECONDS: float = 4.0
const GRAVITY_WARNING_SECONDS: float = 0.9
const GRAVITY_FIELD_SECONDS: float = 2.8
const GRAVITY_RELOCATE_SECONDS: float = 6.0
const GRAVITY_RELOCATE_WARNING_SECONDS: float = 1.1
const GRAVITY_SPEED_FACTOR: float = 1.45
const SUMMONER_STEP_SECONDS: float = 0.75
const SUMMONER_TURN_STEPS: int = 2
const SUMMONER_INITIAL_INTERVAL_SECONDS: float = 2.8
const SUMMONER_FINAL_INTERVAL_SECONDS: float = 1.25
const SUMMONER_RAMP_SECONDS: float = 32.0
const SUMMONER_WARNING_SECONDS: float = 0.9
const SUMMONER_CREATURE_LIFETIME_SECONDS: float = 8.0
const SUMMONER_CREATURE_STEP_SECONDS: float = 0.55
const SUMMONER_MAX_CREATURES: int = 6
const SUMMONER_INITIAL_MAX_CREATURES: int = 2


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
			result["minimum_move_warning_seconds"] = BEETLE_STEP_SECONDS
			result["step_seconds"] = BEETLE_STEP_SECONDS
			result["turn_steps"] = BEETLE_TURN_STEPS
		"chaser":
			result["step_seconds"] = CHASER_STEP_SECONDS
			result["lookahead_cells"] = CHASER_LOOKAHEAD_CELLS
		"thief":
			result["minimum_move_warning_seconds"] = THIEF_STEP_SECONDS
			result["step_seconds"] = THIEF_STEP_SECONDS
		"bomb":
			result.merge({"countdown_seconds": BOMB_COUNTDOWN_SECONDS,
				"urgent_seconds": BOMB_URGENT_SECONDS, "explosion_seconds": BOMB_EXPLOSION_SECONDS,
				"cooldown_seconds": BOMB_COOLDOWN_SECONDS, "blast_margin": BOMB_BLAST_MARGIN})
		"frost":
			result["minimum_move_warning_seconds"] = FROST_STEP_SECONDS
			result.merge({"step_seconds": FROST_STEP_SECONDS, "turn_steps": FROST_TURN_STEPS,
				"field_seconds": FROST_FIELD_SECONDS, "field_warning_seconds": FROST_FIELD_WARNING_SECONDS,
				"max_fields": FROST_MAX_FIELDS, "turn_delay_seconds": FROST_TURN_DELAY_SECONDS,
				"status_seconds": FROST_STATUS_SECONDS})
		"laser":
			result.merge({"cooldown_seconds": LASER_COOLDOWN_SECONDS,
				"attack_warning_seconds": LASER_WARNING_SECONDS, "active_seconds": LASER_ACTIVE_SECONDS,
				"second_actor_after_seconds": SECOND_ACTOR_AFTER_SECONDS})
		"teleport":
			result.merge({"idle_seconds": TELEPORT_IDLE_SECONDS,
				"teleport_warning_seconds": TELEPORT_WARNING_SECONDS,
				"preferred_distance": TELEPORT_PREFERRED_DISTANCE})
		"spider":
			result["minimum_move_warning_seconds"] = SPIDER_STEP_SECONDS
			result.merge({"step_seconds": SPIDER_STEP_SECONDS, "turn_steps": SPIDER_TURN_STEPS,
				"field_seconds": WEB_FIELD_SECONDS, "field_warning_seconds": WEB_FIELD_WARNING_SECONDS,
				"max_fields": WEB_MAX_FIELDS, "drop_steps": WEB_DROP_STEPS,
				"stop_seconds": WEB_STOP_SECONDS, "immunity_seconds": WEB_IMMUNITY_SECONDS})
		"poison":
			result.merge({"cooldown_seconds": POISON_COOLDOWN_SECONDS,
				"ring_warning_seconds": POISON_RING_WARNING_SECONDS, "ring_gap_seconds": POISON_RING_GAP_SECONDS,
				"field_seconds": POISON_FIELD_SECONDS, "radius": POISON_RADIUS, "max_fields": POISON_MAX_FIELDS,
				"second_actor_after_seconds": SECOND_ACTOR_AFTER_SECONDS})
		"electric_beetle":
			result["minimum_move_warning_seconds"] = ELECTRIC_BEETLE_STEP_SECONDS
			result.merge({"step_seconds": ELECTRIC_BEETLE_STEP_SECONDS,
				"turn_steps": ELECTRIC_BEETLE_TURN_STEPS,
				"attack_interval_seconds": ELECTRIC_BEETLE_ATTACK_INTERVAL_SECONDS,
				"attack_warning_seconds": ELECTRIC_BEETLE_WARNING_SECONDS,
				"active_seconds": ELECTRIC_BEETLE_ACTIVE_SECONDS})
		"projectile_hunter":
			result["minimum_move_warning_seconds"] = PROJECTILE_HUNTER_STEP_SECONDS
			result.merge({"step_seconds": PROJECTILE_HUNTER_STEP_SECONDS,
				"turn_steps": PROJECTILE_HUNTER_TURN_STEPS,
				"attack_interval_seconds": PROJECTILE_HUNTER_ATTACK_INTERVAL_SECONDS,
				"attack_warning_seconds": PROJECTILE_HUNTER_WARNING_SECONDS,
				"projectile_step_seconds": PROJECTILE_STEP_SECONDS,
				"max_projectiles": PROJECTILE_MAX_COUNT})
		"rammer":
			result["minimum_move_warning_seconds"] = RAMMER_CHARGE_STEP_SECONDS
			result.merge({"idle_seconds": RAMMER_IDLE_SECONDS,
				"attack_warning_seconds": RAMMER_WARNING_SECONDS,
				"charge_step_seconds": RAMMER_CHARGE_STEP_SECONDS,
				"charge_cells": RAMMER_CHARGE_CELLS, "recovery_seconds": RAMMER_RECOVERY_SECONDS})
		"shadow_snake":
			result["minimum_move_warning_seconds"] = SHADOW_DEFAULT_STEP_SECONDS * SHADOW_STEP_FACTOR
			result.merge({"start_length": SHADOW_START_LENGTH,
				"default_step_seconds": SHADOW_DEFAULT_STEP_SECONDS, "step_factor": SHADOW_STEP_FACTOR})
		"illusionist":
			result["minimum_move_warning_seconds"] = ILLUSIONIST_STEP_SECONDS
			result.merge({"step_seconds": ILLUSIONIST_STEP_SECONDS,
				"turn_steps": ILLUSIONIST_TURN_STEPS,
				"create_interval_seconds": ILLUSIONIST_CREATE_INTERVAL_SECONDS,
				"fake_lifetime_seconds": FAKE_APPLE_LIFETIME_SECONDS,
				"max_fake_apples": FAKE_APPLE_MAX_COUNT, "batch_count": FAKE_APPLE_BATCH_COUNT,
				"shrink_segments": FAKE_APPLE_SHRINK_SEGMENTS})
		"arsonist":
			result["minimum_move_warning_seconds"] = ARSONIST_STEP_SECONDS
			result.merge({"step_seconds": ARSONIST_STEP_SECONDS, "turn_steps": ARSONIST_TURN_STEPS,
				"attack_interval_seconds": ARSONIST_ATTACK_INTERVAL_SECONDS,
				"attack_warning_seconds": ARSONIST_WARNING_SECONDS, "field_seconds": ARSONIST_FIELD_SECONDS,
				"max_fields": ARSONIST_MAX_FIELDS, "patches_per_attack": ARSONIST_PATCHES_PER_ATTACK,
				"pattern_attempts": ARSONIST_PATTERN_ATTEMPTS, "pattern_radius": ARSONIST_PATTERN_RADIUS,
				"line_min_length": ARSONIST_LINE_MIN_LENGTH, "line_max_length": ARSONIST_LINE_MAX_LENGTH})
		"gravity_core":
			result.merge({"field_radius": GRAVITY_FIELD_RADIUS, "field_interval_seconds": GRAVITY_FIELD_INTERVAL_SECONDS,
				"field_warning_seconds": GRAVITY_WARNING_SECONDS, "field_seconds": GRAVITY_FIELD_SECONDS,
				"relocate_seconds": GRAVITY_RELOCATE_SECONDS, "relocate_warning_seconds": GRAVITY_RELOCATE_WARNING_SECONDS,
				"speed_factor": GRAVITY_SPEED_FACTOR})
		"summoner":
			result["minimum_move_warning_seconds"] = SUMMONER_STEP_SECONDS
			result.merge({"step_seconds": SUMMONER_STEP_SECONDS, "turn_steps": SUMMONER_TURN_STEPS,
				"initial_interval_seconds": SUMMONER_INITIAL_INTERVAL_SECONDS,
				"final_interval_seconds": SUMMONER_FINAL_INTERVAL_SECONDS, "ramp_seconds": SUMMONER_RAMP_SECONDS,
				"summon_warning_seconds": SUMMONER_WARNING_SECONDS, "creature_lifetime_seconds": SUMMONER_CREATURE_LIFETIME_SECONDS,
				"creature_step_seconds": SUMMONER_CREATURE_STEP_SECONDS, "max_creatures": SUMMONER_MAX_CREATURES,
				"initial_max_creatures": SUMMONER_INITIAL_MAX_CREATURES})
	if enemy_id in ["arsonist", "gravity_core", "summoner"]:
		result.merge({"escape_steps": ENDGAME_ESCAPE_STEPS, "escape_search_limit": ENDGAME_ESCAPE_SEARCH_LIMIT,
			"placement_attempts": ENDGAME_PLACEMENT_ATTEMPTS})
	if enemy_id in ["frost", "laser", "teleport", "spider", "poison"]:
		result.merge({"escape_steps": ADVANCED_ESCAPE_STEPS,
			"mobile_safe_forward_cells": ADVANCED_MOBILE_SAFE_FORWARD_CELLS,
			"attack_retry_seconds": ADVANCED_ATTACK_RETRY_SECONDS,
			"max_attack_retries": ADVANCED_MAX_ATTACK_RETRIES})
	return result
