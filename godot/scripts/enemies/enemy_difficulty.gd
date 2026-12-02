extends RefCounted
## Shared movement balance applied once, followed by the existing difficulty profile.
const PLAYER_STEP_SECONDS := {"easy": 0.180, "normal": 0.120, "hard": 0.075, "extreme": 0.070}
const NORMAL_SPEED: float = 0.90
const PROJECTILE_SPEED: float = 0.95
const BOSS_SPEED: float = 0.95
const NORMAL_MOVEMENT: float = 1.30
const PROJECTILES: float = 1.20
const BOSS_MOVEMENT: float = 1.20
const ATTACKS: float = 1.15
# Normal only: the spider walks ~10 % slower and its web shot flies 20 % slower.
const NORMAL_SPIDER_MOVEMENT: float = 0.90
const NORMAL_SPIDER_WEB_SPEED: float = 0.80

static func enlarged(id: String) -> bool:
	return id in ["hard", "extreme"]


static func chaser_step(base: float, _fast: bool) -> float:
	return base / 1.50


static func actor_step(enemy_id: String, seconds: float, fast_profile: bool) -> float:
	match enemy_id:
		"thief":
			if fast_profile: return movement(seconds, false) / 1.50
		"spider": return movement(seconds, false) / (1.40 if fast_profile else 1.20)
		"rammer": return movement(seconds, false) / (2.0 if fast_profile else 1.0)
	return movement(seconds, fast_profile)


static func movement(seconds: float, extreme: bool, boss: bool = false) -> float:
	var speed: float = BOSS_SPEED if boss else NORMAL_SPEED
	if extreme: speed *= BOSS_MOVEMENT if boss else NORMAL_MOVEMENT
	return seconds / speed

static func projectile(seconds: float, extreme: bool) -> float:
	return seconds / (PROJECTILE_SPEED * (PROJECTILES if extreme else 1.0))

static func snowball_step(seconds: float, fast: bool) -> float:
	return projectile(seconds, false) / (1.75 if fast else 1.25)


static func attack(seconds: float, extreme: bool) -> float:
	return seconds / ATTACKS if extreme else seconds

static func normal_size(size: Vector2i) -> Vector2i:
	# Small rectangles cannot gain a fractional raster cell. Extend their long
	# axis by one and preserve the existing aspect/orientation convention.
	return size + (Vector2i(1, 0) if size.x >= size.y else Vector2i(0, 1))

static func cells(anchor: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if anchor == Vector2i(-1, -1): return result
	for y in range(size.y):
		for x in range(size.x): result.append(anchor + Vector2i(x, y))
	return result
