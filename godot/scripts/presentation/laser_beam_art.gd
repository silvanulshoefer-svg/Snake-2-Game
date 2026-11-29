extends RefCounted
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const TURRET_ACTIVE := 0
const WORM_ACTIVE := 1
const WARNING := 2

static func draw(canvas: CanvasItem, rect: Rect2, axis: Vector2i, style: int, tint: Color,
		seconds: float, strength := 1.0) -> void:
	var warning := style == WARNING
	var row := Ink.GUIDE if warning else (Ink.BOSS_BEAM if style == WORM_ACTIVE else Ink.BEAM)
	var direction := -1.0 if axis.x < 0 or axis.y < 0 else 1.0
	# Each period ends exactly at the next tile. Only thickness changes at ignition.
	var charge := smoothstep(0.0, 1.0, strength)
	var cross := rect.size.y * lerpf(.48, 1.0, charge)
	if warning and charge > 0.62:
		# The sight closes on the centreline only at the end of the actual windup.
		var normal := Vector2(axis).orthogonal()
		var offset := normal * (6.0 - charge * 4.5)
		var tip := rect.get_center() + offset
		canvas.draw_line(tip - Vector2(axis) * 2.5, tip + Vector2(axis) * 2.5, Color(tint, charge * 0.8), 1.3, true)
	var size := Vector2(cross, rect.size.y) if axis.y != 0 else Vector2(rect.size.x,cross)
	var target := Rect2(rect.get_center()-size*.5,size)
	Ink.tile(canvas,target,row,seconds*(1.15 if warning else 1.85)*direction,
		tint if warning else Color.WHITE.lerp(tint, .18),axis.y!=0)
