extends Control
## Small native-drawn previews share palettes with the board, never game objects.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SnakeArt = preload("res://scripts/presentation/snake_art.gd")
const ComicArtScript = preload("res://scripts/presentation/snake_comic_art.gd")
const Background = preload("res://scripts/presentation/board_background.gd")

class PreviewSurface extends Control:
	func _draw() -> void:
		get_parent()._draw_preview(self)


var skin_id: String = "classic"
var background_id: String = "classic"
var snake_color: Color = Catalog.DEFAULT_SNAKE_COLOR
var show_snake: bool = true
var skin_effects_enabled: bool = true
var _ribbon_mesh: ArrayMesh
var _surface: Control
var _comic_art = ComicArtScript.new()


func _ready() -> void:
	# Godot clips child drawing, not a Control's own canvas commands.
	clip_contents = true
	_surface = PreviewSurface.new()
	_surface.name = "ArtSurface"
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_surface)


func _draw() -> void:
	if _surface != null:
		_surface.queue_redraw()


func _draw_preview(canvas: CanvasItem) -> void:
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if background_id == "paper" or skin_id in ["retro", "retro_comic"] else CanvasItem.TEXTURE_FILTER_LINEAR
	# Skin cards show a closer crop of the selected world. Their drawing stays
	# inside the card, while wider bodies make the small surface details legible.
	var height: float = maxf(size.y, size.x * 0.72) if show_snake else size.y
	var design_rect := Rect2(Vector2(0, (size.y - height) * 0.5), Vector2(size.x, height))
	Background.draw_design(canvas, design_rect, background_id)
	if not show_snake:
		return
	var field: Rect2 = Background.preview_playfield(design_rect)
	var points := PackedVector2Array([
		field.position + field.size * Vector2(0.72, 0.36), field.position + field.size * Vector2(0.54, 0.36),
		field.position + field.size * Vector2(0.54, 0.72), field.position + field.size * Vector2(0.26, 0.72),
		field.position + field.size * Vector2(0.18, 0.49), field.position + field.size * Vector2(0.1, 0.49),
	])
	var width: float = minf(5.5, field.size.y * 0.11)
	var skin: Dictionary = Catalog.skin(skin_id, snake_color)
	var path: PackedVector2Array = SnakeArt.skin_path(points, skin, 5.0)
	if not str(skin.get("comic_source", "")).is_empty():
		_comic_art.configure(skin_id)
		_comic_art.draw_preview(canvas, path, width, 0.0, skin_effects_enabled)
	else:
		# Canvas draw commands retain the RID, not the local RefCounted resource.
		_ribbon_mesh = SnakeArt.build_skin_ribbon(path, width, field.size.x * 0.3, skin,
			1.0, [], skin_effects_enabled)
		canvas.draw_mesh(_ribbon_mesh, null)
		SnakeArt.draw_skin_head(canvas, points[0], 0.0, skin, width, 0.0, skin_effects_enabled)
	canvas.draw_circle(field.position + field.size * Vector2(0.88, 0.63), minf(2.5, field.size.y * 0.09), Color("ff7785"), true, -1.0, true)
