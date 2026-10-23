extends Control
## Small native-drawn previews share palettes with the board, never game objects.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SnakeArt = preload("res://scripts/presentation/snake_art.gd")
const Background = preload("res://scripts/presentation/board_background.gd")
var skin_id: String = "classic"
var background_id: String = "classic"
var snake_color: Color = Catalog.DEFAULT_SNAKE_COLOR
var _ribbon_mesh: ArrayMesh


func _draw() -> void:
	Background.draw_design(self, Rect2(Vector2.ZERO, size), background_id)
	var points := PackedVector2Array([
		size * Vector2(0.72, 0.36), size * Vector2(0.54, 0.36),
		size * Vector2(0.54, 0.72), size * Vector2(0.26, 0.72),
		size * Vector2(0.18, 0.49), size * Vector2(0.1, 0.49),
	])
	var path: PackedVector2Array = SnakeArt.rounded_path(points, 5.0)
	var width: float = minf(4.0, size.y * 0.11)
	# Canvas draw commands retain the RID, not the local RefCounted resource.
	_ribbon_mesh = SnakeArt.build_ribbon(path, width, size.x * 0.3, snake_color, str(Catalog.skin(skin_id)["pattern"]))
	draw_mesh(_ribbon_mesh, null)
	SnakeArt.draw_head(self, points[0], 0.0, snake_color, width)
	draw_circle(size * Vector2(0.88, 0.63), 2.5, Color("ff7785"), true, -1.0, true)
