extends RefCounted
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")

const INTRO_MARK := {"speed": Ink.COMET, "ice": Ink.ICE, "holes": Ink.FRACTURE,
	"inverted": Ink.GATE, "lava": Ink.FLAME, "psyche": Ink.VORTEX}


static func draw(canvas, event) -> void:
	var t: float = event.age
	if t < 1.0 and canvas.floor_animation_enabled and INTRO_MARK.has(event.event_id):
		var tint: Color = event.EVENTS[event.event_id][3]
		var sweep := 1.0 - pow(1.0 - t, 3.0)
		for side in [-1.0, 1.0]:
			var at := Layout.BOARD_RECT.get_center() + Vector2(side * Layout.BOARD_RECT.size.x * (0.47 - 0.12 * sweep), -Layout.BOARD_RECT.size.y * 0.44)
			Ink.stamp(canvas, at, 44.0 + 16.0 * sweep, INTRO_MARK[event.event_id], sweep, Color(tint, sin(PI * t)))
	match event.event_id:
		"inverted":
			var onset := maxf(1.0 - smoothstep(0.15,1.3,t), 0.45 * pow(maxf(0.0, cos(t * 2.2)), 6))
			for side: int in [-1,1]:
				var rect := Layout.BOARD_RECT
				var at := rect.get_center()+Vector2(side*(rect.size.x*.5-28.-onset*11.),0.)
				var color := Color("e5a4ff",.33+onset*.44)
				canvas.draw_set_transform(at,PI if side<0 else 0.)
				var bend := PackedVector2Array([Vector2(-9,-10),Vector2(3,-10),Vector2(9,-5),Vector2(9,2),Vector2(5,7),Vector2(-9,7)])
				canvas.draw_polyline(bend,Color("281938",color.a),4.5,true)
				canvas.draw_polyline(bend,color,2.2,true)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(-13,7),Vector2(-5,2),Vector2(-5,12)]),color)
				canvas.draw_set_transform(Vector2.ZERO)
		"speed":
			var hit := 1.0 - smoothstep(0.0, 0.44, t - float(event.speed_changed_at))
			if hit > 0.0:
				var tint := Color("ffae4c") if event.accelerating else Color("8ae3ff")
				var head: Vector2 = canvas.visual_head_position()
				if head.is_finite():
					Ink.wake(canvas, head, Vector2.from_angle(canvas.head_angle()), 49.0,
						t * 2.0, Color(tint, hit * 0.85))
		"holes":
			for cell: Vector2i in event.cracking:
				var at := Layout.cell_center(cell)
				var opening := 1.0 - smoothstep(0.0, 0.24, float(event.cracking[cell]) - t)
				Ink.stamp(canvas, at, Layout.CELL_SIZE, Ink.FRACTURE, t * 0.6)
				for side in [-1.0, 1.0]:
					var seam: Vector2 = Vector2(5, -2) * side
					canvas.draw_line(at + seam, at + seam * (1.0 + opening * 2.1), Color("ffcb9f", 0.38 + opening * 0.48), 1.5, true)
			for cell: Vector2i in event.holes:
				var at := Layout.cell_center(cell)
				var depth := Rect2(at - Vector2.ONE * 20.5, Vector2.ONE * 41)
				canvas.draw_rect(depth, Color("2f1d32"))
				canvas.draw_rect(depth.grow(-3), Color("100c19"))
				canvas.draw_line(depth.position, Vector2(depth.end.x, depth.position.y), Color("e79868"), 1.5)
				var age: float = t + 4.0 - event.holes[cell]
				for i in 4:
					var f := clampf(age * 2.5 - i * .04, 0., 1.)
					if f >= 1.: continue
					var chip := at + Vector2.from_angle(i*1.57+.5)*(15.-7.*f) + Vector2.DOWN*6.*f
					Ink.stamp(canvas,chip,13.*(1.-f),Ink.FRACTURE,f,Color("ffc797",1.-f))
			for cell: Vector2i in event.rebuilt:
				var left := clampf((float(event.rebuilt[cell]) - t) / 0.24, 0., 1.)
				var at := Layout.cell_center(cell)
				for i in 4:
					var axis := Vector2.from_angle(i*PI*.5 + PI*.25)
					var tip := at + axis*(6.+9.*left)
					var side := axis.orthogonal()*5.
					canvas.draw_colored_polygon(PackedVector2Array([tip+side,tip+axis*6.,tip-side,tip-axis*4.]),Color("8ad9bd",left*.68))
				Ink.stamp(canvas,at,42.,Ink.FRACTURE,t,Color("9affd4",left))
		"lava":
			for cell: Vector2i in event.fault:
				var at := Layout.cell_center(cell)
				var hot: bool = event.lava.has(cell)
				var cycle := t * (0.68 if hot else 0.95) + cell.x*.09 + cell.y*.16
				var tile := Rect2(at-Vector2.ONE*Layout.CELL_SIZE*.5,Vector2.ONE*Layout.CELL_SIZE)
				Ink.tile(canvas,tile,Ink.LAVA if hot else Ink.FRACTURE,cycle,Color.WHITE,not event.horizontal)
			if event.lava.size() < event.fault.size():
				var first := Layout.cell_center(event.fault[event.lava.size()])
				var last := Layout.cell_center(event.fault.back())
				var margin := Vector2.ONE * (Layout.CELL_SIZE * 0.5 - 1.0)
				var outline := Rect2(first.min(last) - margin, (last - first).abs() + margin * 2.0)
				canvas.draw_rect(outline, Color("ff8247", 0.60 + 0.27 * sin(t * 6.0)), false, 2.0)
				var erupt: bool = not event.lava.is_empty()
				var tip_index := maxi(0, event.lava.size()-1)
				var front := Layout.cell_center(event.fault[tip_index])
				Ink.stamp(canvas,front-Vector2(0,10),57. if erupt else 34.,Ink.DUST,t*.8)
				if erupt:
					Ink.stamp(canvas,front,46.,Ink.BLAST,t*1.3,Color(Color.WHITE,.8))
					for i in 4:
						var f := fposmod(t * 1.12 + i * 0.25, 1.0)
						var drop := front + Vector2((i - 1.5) * 12.0 * f, -32.0 * sin(PI * f))
						canvas.draw_circle(drop, 1.4 + (1.0 - f) * 1.3, Color("ffdc8a", sin(PI * f)))
