extends RefCounted
## Extreme-only parameters. Ordinary balance constants remain immutable.
const NORMAL_MOVEMENT: float = 1.30
const PROJECTILES: float = 1.20
const BOSS_MOVEMENT: float = 1.20
const ATTACKS: float = 1.15

static func movement(seconds: float, extreme: bool, boss: bool = false) -> float:
	return seconds / (BOSS_MOVEMENT if boss else NORMAL_MOVEMENT) if extreme else seconds

static func projectile(seconds: float, extreme: bool) -> float:
	return seconds / PROJECTILES if extreme else seconds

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
