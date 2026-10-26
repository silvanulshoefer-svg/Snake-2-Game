class_name AppleCounterIcon
extends Control
## Shared font-independent apple and currency icon for run statistics.

var kind: String = "apple":
	set(value):
		kind = value if value in ["apple", "currency"] else "apple"
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(22, 22)


func _draw() -> void:
	var scale_factor: float = minf(size.x, size.y) / 24.0
	draw_set_transform((size - Vector2.ONE * 24.0 * scale_factor) * 0.5, 0.0,
		Vector2.ONE * scale_factor)
	var currency: bool = kind == "currency"
	var fill := Color("ffd16b") if currency else Color("fb6c7b")
	var shade := Color("bd8638") if currency else Color("be3b55")
	var highlight := Color("fff2bd") if currency else Color("ffd3d1")
	if currency:
		draw_circle(Vector2(12, 12), 11.0, Color("5f4423"), true, -1.0, true)
		draw_arc(Vector2(12, 12), 10.3, 0.0, TAU, 32, Color("e9b553"), 1.0, true)
	var outline := PackedVector2Array([
		Vector2(12, 8), Vector2(8, 6.6), Vector2(4.7, 8), Vector2(3, 10.8),
		Vector2(3.2, 14.5), Vector2(4.7, 18), Vector2(7.6, 20.7),
		Vector2(10, 21.1), Vector2(12, 20), Vector2(14, 21.1),
		Vector2(16.4, 20.7), Vector2(19.3, 18), Vector2(20.8, 14.5),
		Vector2(21, 10.8), Vector2(19.3, 8), Vector2(16, 6.6),
	])
	draw_colored_polygon(outline, fill)
	var edge: PackedVector2Array = outline.duplicate()
	edge.append(edge[0])
	draw_polyline(edge, shade, 1.2, true)
	draw_line(Vector2(11.8, 8.3), Vector2(13.1, 3.2), Color("a37954"), 1.8, true)
	draw_colored_polygon(PackedVector2Array([Vector2(13, 4.8), Vector2(16, 2.4),
		Vector2(20.3, 3), Vector2(17.1, 6.2)]), Color("fff2bd") if currency else Color("8fe0a3"))
	draw_line(Vector2(6.1, 10.5), Vector2(5.8, 13.4), highlight, 2.0, true)
