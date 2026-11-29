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

## Tapered strokes travel on curved paths. All strokes share one draw command.
static func spiral(v, at: Vector2, radius: float, phase: float, count: int,
		tint: Color, inward := false, twist := 1.35) -> void:
	if phase <= 0.0 or phase >= 1.0 or radius < 1.0: return
	var travel := 1.0 - pow(1.0 - phase, 2.0)
	var reach := 1.0 - travel if inward else travel
	var ends := PackedVector2Array()
	for i in count:
		var angle := TAU * i / count + twist * travel
		var axis := Vector2.from_angle(angle)
		var tip := at + axis * radius * (0.18 + 0.82 * reach)
		var trail := axis.rotated(-0.63 * twist) * radius * 0.24 * sin(PI * phase)
		ends.append(tip - trail)
		ends.append(tip)
	v.draw_multiline(ends, Color(tint, tint.a * sin(PI * phase)), 1.8, true)


static func wake(v, at: Vector2, heading: Vector2, size: float, cycle: float, tint: Color) -> void:
	if heading == Vector2.ZERO: return
	v.draw_set_transform(at - heading.normalized() * size * 0.28, heading.angle())
	stamp(v, Vector2.ZERO, size, COMET, cycle, tint)
	v.draw_set_transform(Vector2.ZERO)
