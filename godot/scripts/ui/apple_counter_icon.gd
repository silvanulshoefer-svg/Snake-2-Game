class_name AppleCounterIcon
extends Control
## Shared font-independent apple and currency icon for run statistics.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")

var kind: String = "apple":
	set(value):
		kind = value if value in ["apple", "currency"] else "apple"
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(22, 22)


func _draw() -> void:
	var path := "collectibles/apple_gold.png" if kind == "currency" else "collectibles/apple_red.png"
	var icon_size := minf(size.x, size.y)
	var texture := Comic.scaled_texture(path, roundi(icon_size))
	if texture == null:
		return
	draw_texture_rect(texture, Rect2((size - Vector2.ONE * icon_size) * 0.5,
		Vector2.ONE * icon_size), false)
