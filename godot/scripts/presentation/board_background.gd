class_name SnakeBoardBackground
extends Node2D
## Quiet themed floors below one grid derived from the real board coordinates.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const EnvironmentArt = preload("res://scripts/presentation/world_environment.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const BOARD_RECT := Layout.BOARD_RECT
const CELL_SIZE := Layout.CELL_SIZE
# Compatibility names for existing presentation consumers. Themes may vary colors.
const SURFACE := Catalog.GAMEPLAY_SURFACE
const GRID := Catalog.GAMEPLAY_GRID

static var _floor_texture_cache: Dictionary = {}
var design_id: String = "classic"
var palette: Dictionary = {}
var geometry_revision: int = 0
var display_scale: float = 1.0
var _weights: Dictionary = {"classic": 1.0}
var _commands: Array[Dictionary] = []


func _init() -> void:
	set_design("classic")
	set_process(false)


func set_design(identifier: String) -> void:
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	if selected == design_id and not _commands.is_empty():
		return
	design_id = selected
	palette = Catalog.background(design_id)
	_weights = {design_id: 1.0}
	_rebuild()


func set_display_scale(value: float) -> void:
	if not is_finite(value) or value <= 0.0 or is_equal_approx(value, display_scale):
		return
	display_scale = value
	_rebuild()


func set_theme_weights(weights: Dictionary) -> void:
	var normalized: Dictionary = normalized_weights(weights, design_id)
	if normalized == _weights:
		return
	_weights = normalized
	_rebuild()


func _rebuild() -> void:
	_commands = blended_geometry(BOARD_RECT, _weights, -1.0, 1.0 / display_scale)
	geometry_revision += 1
	queue_redraw()


func geometry_snapshot() -> Array[Dictionary]:
	return _commands.duplicate(true)


func theme_weights_snapshot() -> Dictionary:
	return _weights.duplicate()


func _draw() -> void:
	_draw_commands(self, _commands)


static func preview_playfield(rect: Rect2) -> Rect2:
	var scale: float = minf(rect.size.x * 0.73 / BOARD_RECT.size.x, rect.size.y * 0.72 / BOARD_RECT.size.y)
	var dimensions: Vector2 = BOARD_RECT.size * scale
	return Rect2(rect.get_center() - dimensions * 0.5, dimensions)


static func draw_design(canvas: CanvasItem, rect: Rect2, identifier: String) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var playfield: Rect2 = preview_playfield(rect)
	EnvironmentArt.draw_static(canvas, rect, playfield, identifier)
	_draw_commands(canvas, design_geometry(playfield, identifier))


static func design_geometry(rect: Rect2, identifier: String) -> Array[Dictionary]:
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	var frame_width: float = maxf(0.35, minf(rect.size.x / BOARD_RECT.size.x, 1.0))
	return blended_geometry(rect, {selected: 1.0}, -1.0, frame_width)


static func normalized_weights(weights: Dictionary, fallback: String = "classic") -> Dictionary:
	var result: Dictionary = {}
	var total: float = 0.0
	for identifier in Catalog.BACKGROUND_IDS:
		var value: Variant = weights.get(identifier, 0.0)
		if not (value is float or value is int):
			continue
		var weight: float = float(value)
		if is_finite(weight) and weight > 0.000001:
			result[identifier] = weight
			total += weight
	if total <= 0.0:
		return {fallback if Catalog.valid_background(fallback) else "classic": 1.0}
	for identifier in result:
		result[identifier] /= total
	return result


static func blended_geometry(rect: Rect2, weights: Dictionary, line_width: float = -1.0,
		frame_width: float = 1.0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return result
	# Invalid aspect ratios must never stretch the grid into rectangular cells.
	var grid: PackedVector2Array = Layout.grid_segments(rect)
	if grid.is_empty():
		return result
	var normalized: Dictionary = normalized_weights(weights)
	var grid_color := Color(0, 0, 0, 0)
	var frame_color := Color(0, 0, 0, 0)
	var remaining: float = 1.0
	var floors: Array[Dictionary] = []
	for identifier in Catalog.BACKGROUND_IDS:
		var weight: float = float(normalized.get(identifier, 0.0))
		if weight <= 0.0:
			continue
		var colors: Dictionary = Catalog.background(identifier)
		# Recompose source-over opacity so interrupted fades preserve all six weights.
		floors.push_front({"kind": "floor", "id": identifier, "rect": rect,
			"color": colors["floor_color"], "tint": colors["floor_tint"],
			"texture_opacity": colors["floor_opacity"],
			"opacity": weight / maxf(remaining, 0.000001), "zone": "gameplay"})
		remaining = maxf(0.0, remaining - weight)
		grid_color += Color(colors["floor_grid"], 1.0) * weight
		frame_color += Color(colors["border"], 1.0) * weight
	result.append_array(floors)
	# The only grid is Godot geometry. Images never select its origin or spacing.
	var grid_alpha: float = 0.56 * clampf(rect.size.x / BOARD_RECT.size.x, 0.30, 1.0)
	result.append({"kind": "lines", "points": grid, "color": Color(grid_color, grid_alpha),
		"width": line_width, "zone": "gameplay"})
	# One quiet outer-only boundary replaces the two heavy colored frame rings.
	var thickness: float = maxf(0.35, frame_width)
	for strip in EnvironmentArt.environment_regions(rect.grow(thickness), rect):
		result.append({"kind": "rect", "rect": strip, "color": Color(frame_color, 0.38), "zone": "frame"})
	return result


static func floor_asset_path(identifier: String) -> String:
	return str(Catalog.background(identifier)["floor_asset"])


static func floor_texture_for(identifier: String) -> Texture2D:
	var path: String = floor_asset_path(identifier)
	if _floor_texture_cache.has(path):
		return _floor_texture_cache[path]
	# Missing work-in-progress assets use a solid themed floor and can load later.
	if not ResourceLoader.exists(path):
		return null
	var resource: Resource = load(path)
	if resource is Texture2D:
		_floor_texture_cache[path] = resource
		return resource
	return null


static func floor_source_region(rect: Rect2, dimensions: Vector2) -> Rect2:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or dimensions.x <= 0.0 or dimensions.y <= 0.0:
		return Rect2()
	var scale: float = maxf(rect.size.x / dimensions.x, rect.size.y / dimensions.y)
	var source_size: Vector2 = rect.size / scale
	return Rect2((dimensions - source_size) * 0.5, source_size)


static func rounded_outline(rect: Rect2, radius: float) -> PackedVector2Array:
	# Kept for existing consumers; actual playable corner cells remain square.
	var outline := PackedVector2Array()
	var r: float = clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [rect.position + Vector2(r, r),
		Vector2(rect.end.x - r, rect.position.y + r), rect.end - Vector2(r, r),
		Vector2(rect.position.x + r, rect.end.y - r)]
	for corner in range(4):
		for step in range(9):
			outline.append(centers[corner] + Vector2.from_angle(PI + corner * PI * 0.5 + step * PI / 16.0) * r)
	return outline


static func _draw_commands(canvas: CanvasItem, commands: Array[Dictionary]) -> void:
	for command in commands:
		match command["kind"]:
			"rect":
				canvas.draw_rect(command["rect"], command["color"])
			"lines":
				canvas.draw_multiline(command["points"], command["color"], command["width"], false)
			"floor":
				_draw_floor(canvas, command)


static func _draw_floor(canvas: CanvasItem, command: Dictionary) -> void:
	var rect: Rect2 = command["rect"]
	var opacity: float = command["opacity"]
	canvas.draw_rect(rect, Color(command["color"], opacity))
	var texture: Texture2D = floor_texture_for(command["id"])
	if texture != null:
		var tint: Color = command["tint"]
		tint.a = float(command["texture_opacity"]) * opacity
		canvas.draw_texture_rect_region(texture, rect, floor_source_region(rect, texture.get_size()), tint)
