extends Control
## Small native-drawn previews share palettes with the board, never game objects.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const SnakeArt = preload("res://scripts/presentation/snake_art.gd")
const ModularArt = preload("res://scripts/presentation/modular_snake_art.gd")
const World = preload("res://scripts/presentation/world_environment.gd")
const Background = preload("res://scripts/presentation/board_background.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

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
var _modular_art: RefCounted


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
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if background_id == "paper" or skin_id in ["retro", "retro_modular"] else CanvasItem.TEXTURE_FILTER_LINEAR
	var bounds := Rect2(Vector2.ZERO, size)
	_draw_preview_background(canvas, bounds)
	if not show_snake: return
	canvas.draw_rect(bounds, Color(0.02, 0.04, 0.08, 0.42))
	_draw_preview_snake(canvas, bounds.grow(-5.0))


func _draw_preview_background(canvas: CanvasItem, bounds: Rect2) -> void:
	canvas.draw_rect(bounds, Color("101a2a"))
	var world := World.texture_for(background_id)
	var field := bounds
	if world != null:
		var dimensions: Vector2 = world.get_size()
		var art := World.texture_destination(bounds, dimensions)
		if show_snake:
			var scale := maxf(bounds.size.x / dimensions.x, bounds.size.y / dimensions.y)
			var fitted := dimensions * scale
			art = Rect2(bounds.get_center() - fitted * 0.5, fitted)
		canvas.draw_texture_rect(world, art, false)
		# Cover the grid baked into the world art, including its outer line.
		var safe_zone := Layout.WORLD_ART_SAFE_ZONE
		field = Rect2(art.position + art.size * safe_zone.position, art.size * safe_zone.size)
		field = field.grow(art.size.x * 0.003)
	var colors: Dictionary = Catalog.background(background_id)
	canvas.draw_rect(field, colors["floor_color"])
	var floor_texture := Background.floor_texture_for(background_id)
	if floor_texture != null:
		canvas.draw_texture_rect_region(floor_texture, field,
			Background.floor_source_region(field, floor_texture.get_size()),
			Color(colors["floor_tint"], colors["floor_opacity"]))


func _draw_preview_snake(canvas: CanvasItem, field: Rect2) -> void:
	var points := PackedVector2Array([
		field.position + field.size * Vector2(0.72, 0.36), field.position + field.size * Vector2(0.54, 0.36),
		field.position + field.size * Vector2(0.54, 0.72), field.position + field.size * Vector2(0.26, 0.72),
		field.position + field.size * Vector2(0.24, 0.49), field.position + field.size * Vector2(0.19, 0.49),
	])
	var width: float = minf(11.0, minf(field.size.y * 0.12, field.size.x * 0.052))
	var skin: Dictionary = Catalog.skin(skin_id, snake_color)
	var path: PackedVector2Array = SnakeArt.skin_path(points, skin, 5.0)
	if skin.has("modular_source"):
		if _modular_art == null: _modular_art = ModularArt.new()
		var chunks: Array[PackedVector2Array] = [points]
		_modular_art.draw_pose(canvas, chunks, skin, width * 2.7, 0.0)
	else:
		# Canvas draw commands retain the RID, not the local RefCounted resource.
		_ribbon_mesh = SnakeArt.build_skin_ribbon(path, width, field.size.x * 0.3, skin,
			1.0, [], skin_effects_enabled)
		canvas.draw_mesh(_ribbon_mesh, null)
		SnakeArt.draw_skin_head(canvas, points[0], 0.0, skin, width, 0.0, skin_effects_enabled)
	canvas.draw_circle(field.position + field.size * Vector2(0.88, 0.63), minf(2.5, field.size.y * 0.09), Color("ff7785"), true, -1.0, true)
