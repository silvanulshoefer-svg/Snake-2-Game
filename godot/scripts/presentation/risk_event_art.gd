extends RefCounted
const Layout = preload("res://scripts/presentation/board_layout.gd")


static func draw(canvas: CanvasItem, event) -> void:
	var time: float = event.age
	var board := Layout.BOARD_RECT
	match event.event_id:
		"inverted":
			var pulse := maxf(0.0, 1.0 - time / 0.6)
			for index in range(6):
				var y := board.position.y + board.size.y * (index + 1) / 7.0
				var shift := sin(time * 14.0 + index) * (5.0 + pulse * 18.0)
				canvas.draw_line(Vector2(board.position.x + absf(shift), y),
					Vector2(board.end.x - absf(shift), y + shift), Color(0.72, 0.39, 1.0, 0.06 + pulse * 0.20), 2.0)
		"speed":
			var progress: float = time - event.speed_changed_at
			if progress < 0.34:
				var tint := Color("ffad4d") if event.accelerating else Color("7dd8ff")
				tint.a = (1.0 - progress / 0.34) * 0.65
				canvas.draw_rect(board.grow(-3.0), tint, false, 4.0)
		"ice":
			canvas.draw_rect(board, Color(0.38, 0.76, 1.0, 0.10))
			for i in range(36):
				var at := board.position + Vector2(fposmod(i * 223.3 + time * 118, board.size.x),
					fposmod(i * 171.7 + time * 51, board.size.y))
				canvas.draw_line(at, at + Vector2(5.0 + i % 5 * 4.0, 3.0), Color(0.75, 0.92, 1.0, 0.30), 1.6, true)
			for i in range(4):
				var y := fposmod(time * 30 + i * 207, board.size.y)
				var wind_y := board.position.y + y
				canvas.draw_line(Vector2(board.position.x, wind_y), Vector2(board.end.x, wind_y + 5.0),
					Color(0.58, 0.85, 1.0, 0.12 + 0.06 * sin(time * 2 + i)), 5.0)
		"holes":
			for cell: Vector2i in event.cracking:
				var at := Layout.cell_center(cell)
				canvas.draw_polyline(PackedVector2Array([at + Vector2(-14, -13), at + Vector2(2, -1),
					at + Vector2(-5, 6), at + Vector2(15, 14)]), Color("d99a65"), 2.0, true)
			for cell: Vector2i in event.holes:
				var at := Layout.cell_center(cell)
				_tile(canvas, at, Color("12101c"), Color("e28c5d"))
				canvas.draw_circle(at, 12, Color("08070e"), true, -1, true)
				var progress: float = (time + 4.0 - event.holes[cell]) / 0.26
				if progress < 1.0:
					for edge in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2.ONE]:
						var fragment: Vector2 = at + edge * (6.0 + progress * 11.0)
						canvas.draw_rect(Rect2(fragment, Vector2(5, 3)), Color(0.87, 0.62, 0.44, 1.0 - progress))
			for cell: Vector2i in event.rebuilt:
				var alpha: float = clampf((event.rebuilt[cell] - time) / 0.24, 0.0, 1.0)
				_tile(canvas, Layout.cell_center(cell), Color(0.48, 0.83, 0.75, alpha * 0.35), Color(0.5, 1, 0.8, alpha))
		"psyche":
			for band in range(8):
				var tint := Color.from_hsv(fposmod(time * 0.12 + band / 8.0, 1.0), 0.83, 1.0, 0.24)
				var points := PackedVector2Array()
				for step in range(21):
					var y := (band + 0.5) * board.size.y / 8.0 + sin(step * 0.58 + time * 1.7 + band) * 32.0
					points.append(board.position + Vector2(step * board.size.x / 20.0, y))
				canvas.draw_polyline(points, tint, 12.0, true)
			for i in range(6):
				var at := board.position + Vector2(board.size.x * (i + 0.5) / 6.0,
					board.size.y * (0.5 + 0.24 * sin(time * 0.46 + i)))
				var tint := Color.from_hsv(fposmod(time * 0.14 + i / 6.0, 1.0), 0.86, 1.0, 0.22)
				canvas.draw_arc(at, 35 + 17 * sin(time * 1.2 + i), time * 0.8, time * 0.8 + 5.2, 23, tint, 5.0, true)
		"lava":
			_draw_lava(canvas, event, time)


static func _draw_lava(canvas: CanvasItem, event, time: float) -> void:
	var tremor := Vector2(sin(time * 19.0), cos(time * 17.0)) * minf(time * 0.23, 2.3)
	var glow := 0.65 + 0.35 * sin(time * 5.0)
	for cell: Vector2i in event.fault:
		var at := Layout.cell_center(cell)
		if event.lava.has(cell):
			_tile(canvas, at, Color("a62b15").lerp(Color("ed5a22"), 0.32 + 0.26 * sin(time * 5.0 + cell.x + cell.y)), Color("ff9e43"))
			canvas.draw_line(at + Vector2(-15, sin(time * 4 + cell.x) * 6),
				at + Vector2(14, sin(time * 4 + cell.y) * 5), Color("ffc16c"), 2.0, true)
		else:
			var axis := Vector2.RIGHT if event.horizontal else Vector2.DOWN
			var start := at - axis * 20.0 + tremor
			var end := at + axis * 20.0 + tremor
			canvas.draw_polyline(PackedVector2Array([start, at + tremor + axis.orthogonal() * 5.0,
				at + tremor - axis.orthogonal() * 4.0, end]), Color(1.0, 0.66, 0.23, glow), 2.0, true)
	if event.lava.size() >= event.fault.size() or event.fault.is_empty(): return
	var front := Layout.cell_center(event.fault[event.lava.size()])
	var count := 11 if time >= event.lava_start else 5
	for i in range(count):
		var travel := fposmod(time * 1.35 + i / float(count), 1.0)
		var offset := Vector2(sin(i * 2.8 + travel) * 25.0, -travel * 34.0)
		canvas.draw_circle(front + offset, (2.0 + travel * 4.0) if time < event.lava_start else 3.0,
			Color(1.0, 0.63, 0.32, (1.0 - travel) * 0.66), true, -1, true)


static func _tile(canvas: CanvasItem, at: Vector2, fill: Color, edge: Color) -> void:
	var rect := Rect2(at - Vector2.ONE * 20, Vector2.ONE * 40)
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, edge, false, 2.0)
