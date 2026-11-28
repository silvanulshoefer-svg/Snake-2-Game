extends RefCounted
## Each family is one row in tools/bake_arcade_vfx.gd. One textured quad per motif.
const ATLAS = preload("res://assets/arcade_vfx.png")
enum { GUIDE, BEAM, BOSS_BEAM, SIGHT, BLAST, VOLTAGE, GATE, SPORES, FLAME, ICE, SILK, COMET, VORTEX, LAVA, FRACTURE, GLINT, DUST, SIGIL }
const FRAME := 84
const COUNT := 24

static func tile(v, rect: Rect2, row: int, cycle: float, tint := Color.WHITE, transpose := false) -> void:
	var frame := floori(fposmod(cycle, 1.0) * COUNT) % COUNT
	v.draw_texture_rect_region(ATLAS, rect, Rect2(frame * FRAME, row * FRAME, FRAME, FRAME), tint, transpose)

static func stamp(v, at: Vector2, diameter: float, row: int, cycle: float, tint := Color.WHITE) -> void:
	if diameter < 1.0 or tint.a < 0.012: return
	var extent := Vector2.ONE * diameter
	tile(v, Rect2(at - extent * 0.5, extent), row, cycle, tint)

static func wake(v, at: Vector2, heading: Vector2, size: float, cycle: float, tint: Color) -> void:
	if heading == Vector2.ZERO: return
	v.draw_set_transform(at - heading.normalized() * size * 0.28, heading.angle())
	stamp(v, Vector2.ZERO, size, COMET, cycle, tint)
	v.draw_set_transform(Vector2.ZERO)
