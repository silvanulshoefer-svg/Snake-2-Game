extends Control
## Small native-drawn previews share palettes with the board, never game objects.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SnakeArt = preload("res://scripts/presentation/snake_art.gd")
const Background = preload("res://scripts/presentation/board_background.gd")
var skin_id: String = "classic"
var background_id: String = "classic"
var snake_color: Color = Catalog.DEFAULT_SNAKE_COLOR
var show_snake: bool = true
var _ribbon_mesh: ArrayMesh


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if background_id == "paper" else CanvasItem.TEXTURE_FILTER_LINEAR
	Background.draw_design(self, Rect2(Vector2.ZERO, size), background_id)
	if not show_snake:
		return
	var field: Rect2 = Background.preview_playfield(Rect2(Vector2.ZERO, size))
	var points := PackedVector2Array([
		field.position + field.size * Vector2(0.72, 0.36), field.position + field.size * Vector2(0.54, 0.36),
		field.position + field.size * Vector2(0.54, 0.72), field.position + field.size * Vector2(0.26, 0.72),
		field.position + field.size * Vector2(0.18, 0.49), field.position + field.size * Vector2(0.1, 0.49),
	])
	var path: PackedVector2Array = SnakeArt.rounded_path(points, 5.0)
	var width: float = minf(4.0, field.size.y * 0.11)
	# Canvas draw commands retain the RID, not the local RefCounted resource.
	_ribbon_mesh = SnakeArt.build_ribbon(path, width, field.size.x * 0.3, snake_color, str(Catalog.skin(skin_id)["pattern"]))
	draw_mesh(_ribbon_mesh, null)
	SnakeArt.draw_head(self, points[0], 0.0, snake_color, width)
	draw_circle(field.position + field.size * Vector2(0.88, 0.63), minf(2.5, field.size.y * 0.09), Color("ff7785"), true, -1.0, true)
