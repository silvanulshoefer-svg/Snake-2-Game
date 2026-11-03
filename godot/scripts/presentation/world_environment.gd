class_name SnakeWorldEnvironment
extends Node2D
## Cosmetic world layer. Four exterior rectangles exclude every gameplay pixel.

signal theme_weights_changed(weights: Dictionary)

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const TRANSITION_SECONDS := 0.45
const MAX_EFFECTS := 32
const ASSET_NAMES := {"classic": "cyber_neon", "garden": "jungle", "starlight": "space",
	"paper": "retro_pixel", "dusk": "volcano", "lagoon": "underwater"}
const EFFECT_KINDS := {"classic": "neon_pulse", "garden": "leaf_sway", "starlight": "star_parallax",
	"paper": "pixel_foliage", "dusk": "lava_embers", "lagoon": "bubble_rays"}

static var _texture_cache: Dictionary = {}
var design_id: String = "classic"
var animations_enabled: bool = true
var suspended: bool = false
var animation_speed: float = 1.0
var canvas_rect := Rect2(0, 0, 960, 864)
var playfield_rect := Rect2(144, 178, 672, 560)
var _weights: Dictionary = {"classic": 1.0}
var _from_weights: Dictionary = {}
var _transition: Tween
var _elapsed: float = 0.0
var _rhythm_strength: float = 0.0


func _init() -> void:
	z_index = -10
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)


func _ready() -> void:
	_update_processing()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		_update_processing()
		if is_instance_valid(_transition) and _transition.is_valid():
			if is_visible_in_tree() and not suspended:
				_transition.play()
			else:
				_transition.pause()


func set_geometry(new_canvas: Rect2, new_playfield: Rect2) -> void:
	if new_canvas.size.x <= 0 or new_canvas.size.y <= 0 or new_playfield.size.x <= 0 or new_playfield.size.y <= 0:
		return
	if not new_canvas.encloses(new_playfield):
		return
	canvas_rect = new_canvas
	playfield_rect = new_playfield
	queue_redraw()


func set_design(identifier: String, immediate: bool = false) -> void:
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	if selected == design_id and not immediate:
		return
	design_id = selected
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if selected == "paper" else CanvasItem.TEXTURE_FILTER_LINEAR
	if is_instance_valid(_transition):
		_transition.kill()
	if immediate or not is_inside_tree():
		_weights = {design_id: 1.0}
		theme_weights_changed.emit(_weights.duplicate())
		queue_redraw()
		return
	# Snapshot only six scalar weights, never a viewport screenshot or extra texture.
	_from_weights = _weights.duplicate()
	_transition = create_tween()
	_transition.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition.tween_method(_blend_to_selected, 0.0, 1.0, TRANSITION_SECONDS)
	_transition.tween_callback(_finish_transition)
	if not is_visible_in_tree() or suspended:
		_transition.pause()


func set_animations_enabled(enabled: bool) -> void:
	animations_enabled = enabled
	_update_processing()
	queue_redraw()


func set_suspended(value: bool) -> void:
	suspended = value
	if is_instance_valid(_transition) and _transition.is_valid():
		if suspended or not is_visible_in_tree():
			_transition.pause()
		else:
			_transition.play()
	_update_processing()
	queue_redraw()


func _update_processing() -> void:
	set_process(animations_enabled and not suspended and is_inside_tree() and is_visible_in_tree())


func _process(delta: float) -> void:
	_elapsed = fmod(_elapsed + maxf(delta, 0.0) * animation_speed, 4096.0)
	queue_redraw()


func _blend_to_selected(amount: float) -> void:
	_weights = blended_weights(_from_weights, design_id, amount)
	theme_weights_changed.emit(_weights.duplicate())
	queue_redraw()


func _finish_transition() -> void:
	_weights = {design_id: 1.0}
	_from_weights.clear()
	_transition = null
	theme_weights_changed.emit(_weights.duplicate())
	queue_redraw()


func state_snapshot() -> Dictionary:
	return {"id": design_id, "weights": _weights.duplicate(), "time": _elapsed,
		"animations": animations_enabled, "suspended": suspended,
		"canvas": canvas_rect, "playfield": playfield_rect,
		"transitioning": is_instance_valid(_transition) and _transition.is_running()}


func effect_geometry_snapshot() -> Array[Dictionary]:
	if not animations_enabled:
		return []
	return effect_geometry(canvas_rect, playfield_rect, design_id, _elapsed)

func set_rhythm_state(state: Dictionary) -> void:
	var strength: float = 0.0
	if animations_enabled and bool(state.get("active", false)):
		var pulse: float = clampf(float(state.get("pulse", 0.0)),0.0,1.0)
		var down: float = clampf(float(state.get("downbeat", 0.0)),0.0,1.0)
		match design_id:
			"classic": strength = .04*pulse+.02*down
			"garden": strength = .015*pulse+.015*down
			"starlight": strength = .01*down+.01*clampf(float(state.get("bass_pulse",pulse)),0.0,1.0)
			"paper": strength = (.035 if down>.5 else 0.0)+.015*pulse
			"dusk": strength = .035*clampf(float(state.get("bass_pulse",pulse)),0.0,1.0)+.02*down
			"lagoon": strength = .025*(.5+.5*cos(TAU*float(state.get("beat_phase",0.0))))
	if not is_equal_approx(strength,_rhythm_strength):
		_rhythm_strength = strength
		queue_redraw()


func _draw() -> void:
	# Recompose opacity so normal source-over blending exactly represents the weights.
	var remaining: float = 1.0
	var layers: Array[Dictionary] = []
	for identifier in Catalog.BACKGROUND_IDS:
		var weight: float = float(_weights.get(identifier, 0.0))
		if weight > 0.00001:
			layers.push_front({"id": identifier, "alpha": weight / maxf(remaining, 0.00001)})
			remaining = maxf(0.0, remaining - weight)
	for layer in layers:
		draw_static(self, canvas_rect, playfield_rect, layer["id"], layer["alpha"])
	# A restrained recessed bezel lives entirely outside the real cell area.
	for command in frame_geometry(canvas_rect, playfield_rect, design_id):
		draw_colored_polygon(command["points"], command["color"])
	if animations_enabled:
		# During a transition all effects use the same strict exclusion geometry.
		var remaining_effects: int = MAX_EFFECTS
		for identifier in Catalog.BACKGROUND_IDS:
			var opacity: float = float(_weights.get(identifier, 0.0))
			if opacity > 0.001:
				var effects: Array[Dictionary] = effect_geometry(canvas_rect, playfield_rect, identifier, _elapsed)
				var count: int = mini(remaining_effects, mini(effects.size(), ceili(MAX_EFFECTS * opacity)))
				draw_effects(self, effects.slice(0, count), opacity)
				remaining_effects -= count
				if remaining_effects == 0:
					break
	if animations_enabled and _rhythm_strength>0.0001:
		var glow: Color = Catalog.background(design_id).get("accent",Color.WHITE)
		glow.a = _rhythm_strength
		# Four exterior rectangles keep every gameplay/grid pixel untouched.
		for region in environment_regions(canvas_rect,playfield_rect): draw_rect(region,glow)


static func blended_weights(previous: Dictionary, identifier: String, amount: float) -> Dictionary:
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	var progress: float = clampf(amount, 0.0, 1.0)
	var result: Dictionary = {}
	var total: float = 0.0
	for candidate in Catalog.BACKGROUND_IDS:
		var weight: float = maxf(float(previous.get(candidate, 0.0)), 0.0) * (1.0 - progress)
		if candidate == selected:
			weight += progress
		if weight > 0.000001:
			result[candidate] = weight
			total += weight
	if total <= 0.0:
		return {selected: 1.0}
	for candidate in result:
		result[candidate] /= total
	return result


static func environment_regions(canvas: Rect2, playfield: Rect2) -> Array[Rect2]:
	var result: Array[Rect2] = []
	if canvas.size.x <= 0 or canvas.size.y <= 0 or not canvas.encloses(playfield):
		return result
	for region in [Rect2(canvas.position, Vector2(canvas.size.x, playfield.position.y - canvas.position.y)),
		Rect2(Vector2(canvas.position.x, playfield.end.y), Vector2(canvas.size.x, canvas.end.y - playfield.end.y)),
		Rect2(Vector2(canvas.position.x, playfield.position.y), Vector2(playfield.position.x - canvas.position.x, playfield.size.y)),
		Rect2(Vector2(playfield.end.x, playfield.position.y), Vector2(canvas.end.x - playfield.end.x, playfield.size.y))]:
		if region.size.x > 0.0 and region.size.y > 0.0:
			result.append(region)
	return result


static func frame_geometry(canvas: Rect2, playfield: Rect2, identifier: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var colors: Dictionary = Catalog.background(identifier)
	var exterior: Array[Rect2] = environment_regions(canvas, playfield)
	# Nested exterior bands provide depth without covering any edge cells.
	for band in range(3):
		var inner: Rect2 = playfield.grow(1.0 + float(band) * 3.0)
		var outer: Rect2 = inner.grow(2.0)
		var color := Color(colors["accent"], 0.30 if band == 0 else 0.045)
		if band == 1:
			color = Color(0.01, 0.02, 0.04, 0.62)
		for strip in environment_regions(outer, inner):
			_clip_effect(result, _rectangle_points(strip), color, exterior, identifier, "bezel")
	return result


static func asset_path(identifier: String) -> String:
	var colors: Dictionary = Catalog.background(identifier)
	return str(colors.get("asset", "res://assets/backgrounds/%s.png" % ASSET_NAMES.get(identifier, "cyber_neon")))


static func texture_for(identifier: String) -> Texture2D:
	var path: String = asset_path(identifier)
	if _texture_cache.has(path):
		return _texture_cache[path]
	# Assets can be generated after scripts are imported; a missing file is not cached.
	if not ResourceLoader.exists(path):
		return null
	var texture = load(path)
	if texture is Texture2D:
		_texture_cache[path] = texture
		return texture
	return null


static func texture_regions(canvas: Rect2, playfield: Rect2, dimensions: Vector2) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if dimensions.x <= 0 or dimensions.y <= 0:
		return result
	var scale: float = maxf(canvas.size.x / dimensions.x, canvas.size.y / dimensions.y)
	if scale <= 0.0:
		return result
	var destination := Rect2(canvas.get_center() - dimensions * scale * 0.5, dimensions * scale)
	for region in environment_regions(canvas, playfield):
		result.append({"destination": region,
			"source": Rect2((region.position - destination.position) / scale, region.size / scale)})
	return result


static func draw_static(canvas: CanvasItem, rect: Rect2, playfield: Rect2,
		identifier: String, opacity: float = 1.0) -> void:
	var colors: Dictionary = Catalog.background(identifier)
	var regions: Array[Rect2] = environment_regions(rect, playfield)
	var texture: Texture2D = texture_for(identifier)
	if texture == null:
		# Safe while assets are being prepared; no decoration is put on playable cells.
		for region in regions:
			canvas.draw_rect(region, Color(colors["background"], opacity))
		for command in effect_geometry(rect, playfield, identifier, 0.0):
			canvas.draw_colored_polygon(command["points"], Color(command["color"], opacity * 0.8))
		return
	for region in texture_regions(rect, playfield, texture.get_size()):
		canvas.draw_texture_rect_region(texture, region["destination"], region["source"], Color(1, 1, 1, opacity))


static func effect_geometry(canvas: Rect2, playfield: Rect2, identifier: String, time: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not canvas.encloses(playfield) or canvas.size.x < 4 or canvas.size.y < 4:
		return result
	var selected: String = identifier if Catalog.valid_background(identifier) else "classic"
	var colors: Dictionary = Catalog.background(selected)
	var regions: Array[Rect2] = environment_regions(canvas, playfield.grow(7.0))
	if regions.is_empty():
		regions = environment_regions(canvas, playfield)
	if regions.is_empty():
		return result
	var unit: float = minf(canvas.size.x / 960.0, canvas.size.y / 864.0)
	if selected in ["garden", "lagoon"]:
		# Light shafts are explicitly clipped into exterior regions, never a full-screen overlay.
		for index in range(2):
			var origin: Vector2 = canvas.position + Vector2(canvas.size.x * (0.20 + index * 0.48), 0.0)
			var drift: float = sin(time * 0.18 + index * 2.3) * 12.0 * unit
			var ray := PackedVector2Array([origin - Vector2(11, 0) * unit,
				origin + Vector2(11, 0) * unit,
				origin + Vector2(80 + drift, canvas.size.y),
				origin + Vector2(10 + drift, canvas.size.y)])
			_clip_effect(result, ray, Color(colors["accent"], 0.025), regions, selected, EFFECT_KINDS[selected])
	if selected == "dusk":
		# Pulsing short fissures accompany the rising embers, only on the outer rock.
		var intensity: float = 0.06 + (sin(time * 0.55) + 1.0) * 0.035
		for side in range(2):
			var x: float = canvas.position.x + canvas.size.x * (0.07 if side == 0 else 0.93)
			var fissure := PackedVector2Array([Vector2(x, canvas.position.y + canvas.size.y * 0.20),
				Vector2(x + 3 * unit, canvas.position.y + canvas.size.y * 0.36), Vector2(x - 9 * unit, canvas.position.y + canvas.size.y * 0.55),
				Vector2(x - 12 * unit, canvas.position.y + canvas.size.y * 0.55), Vector2(x, canvas.position.y + canvas.size.y * 0.36)])
			_clip_effect(result, fissure, Color(colors["accent"], intensity), regions, selected, EFFECT_KINDS[selected])
	# Deterministic, finite decoration. No particle nodes or physics bodies are created.
	for index in range(20):
		var side: int = index % 4
		var along: float = (float(index / 4) + 0.6) / 5.5
		var region: Rect2 = regions[side % regions.size()]
		var center: Vector2 = region.position + region.size * Vector2(along, 0.5)
		if side >= 2:
			center = region.position + region.size * Vector2(0.5, along)
		var phase: float = time * 0.7 + float(index) * 1.71
		var radius: float = (2.0 + float(index % 3)) * unit
		var color := Color(colors["accent"], 0.20)
		var points := PackedVector2Array()
		match selected:
			"classic":
				color.a = 0.14 + (sin(phase) + 1.0) * 0.12
				points = _rectangle_points(Rect2(center - Vector2(12, 1.4) * unit, Vector2(24, 2.8) * unit))
			"garden":
				center.x += sin(phase * 0.45) * 3.5 * unit
				color = Color(colors["detail"], 0.40)
				points = _leaf(center, Vector2(10, -14) * unit, sin(phase * 0.45) * 0.10)
			"starlight":
				center += Vector2(sin(phase * 0.15) * 5.0, cos(phase * 0.12) * 3.0) * unit
				color.a = 0.13 + (sin(phase) + 1.0) * 0.20
				points = _disk(center, radius * 0.45, 8)
			"paper":
				center.x += roundf(sin(phase * 0.55)) * 2.0 * unit
				color = Color(colors["detail"], 0.35)
				points = _rectangle_points(Rect2(center - Vector2(3, 5) * unit, Vector2(6, 10) * unit))
			"dusk":
				var rise: float = fposmod(time * (4.0 + index % 3) + index * 13.0, maxf(region.size.y, 1.0))
				center.y = region.end.y - rise
				color.a = 0.17 + (sin(phase * 0.6) + 1.0) * 0.14
				points = _disk(center, radius * (0.65 + sin(phase) * 0.10), 8)
			"lagoon":
				var rise: float = fposmod(time * (5.0 + index % 4) + index * 17.0, maxf(region.size.y, 1.0))
				center.y = region.end.y - rise
				center.x += sin(phase * 0.45) * 3.5 * unit
				color.a = 0.14
				points = _bubble(center, radius * 1.8, maxf(0.35, unit * 0.8))
		_clip_effect(result, points, color, regions, selected, EFFECT_KINDS[selected])
		if result.size() >= MAX_EFFECTS:
			break
	return result


static func draw_effects(canvas: CanvasItem, effects: Array[Dictionary], opacity: float = 1.0) -> void:
	for command in effects:
		var color: Color = command["color"]
		color.a *= opacity
		canvas.draw_colored_polygon(command["points"], color)


static func _clip_effect(result: Array[Dictionary], points: PackedVector2Array, color: Color,
		regions: Array[Rect2], identifier: String, kind: String) -> void:
	for region in regions:
		for clipped in Geometry2D.intersect_polygons(points, _rectangle_points(region)):
			var drawable: PackedVector2Array = _drawable_polygon(clipped)
			if not drawable.is_empty() and result.size() < MAX_EFFECTS:
				result.append({"kind": kind, "id": identifier, "points": drawable, "color": color,
					"bounds": _bounds(drawable)})


static func _drawable_polygon(points: PackedVector2Array) -> PackedVector2Array:
	# Clipping at a moving edge can produce nearly flat slivers which Godot's
	# renderer cannot triangulate. They are smaller than a visible pixel.
	var clean := PackedVector2Array()
	for point in points:
		if not point.is_finite():
			return PackedVector2Array()
		if clean.is_empty() or point.distance_squared_to(clean[-1]) > 0.00000001:
			clean.append(point)
	if clean.size() > 1 and clean[0].distance_squared_to(clean[-1]) <= 0.00000001:
		clean.resize(clean.size() - 1)
	if clean.size() < 3:
		return PackedVector2Array()
	var doubled_area: float = 0.0
	var origin: Vector2 = clean[0]
	for index in range(clean.size()):
		doubled_area += (clean[index] - origin).cross(clean[(index + 1) % clean.size()] - origin)
	if absf(doubled_area) < 0.02 or Geometry2D.triangulate_polygon(clean).is_empty():
		return PackedVector2Array()
	return clean


static func _rectangle_points(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)])


static func _disk(center: Vector2, radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count):
		points.append(center + Vector2.from_angle(float(index) * TAU / float(count)) * radius)
	return points


static func _leaf(center: Vector2, axis: Vector2, angle: float) -> PackedVector2Array:
	var direction: Vector2 = axis.rotated(angle)
	var side := Vector2(-direction.y, direction.x) * 0.35
	return PackedVector2Array([center - direction, center + side, center + direction, center - side])


static func _bubble(center: Vector2, radius: float, thickness: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(13):
		points.append(center + Vector2.from_angle(0.12 + float(index) * (TAU - 0.24) / 12.0) * radius)
	for index in range(12, -1, -1):
		points.append(center + Vector2.from_angle(0.12 + float(index) * (TAU - 0.24) / 12.0) * maxf(radius - thickness, radius * 0.65))
	return points


static func _bounds(points: PackedVector2Array) -> Rect2:
	var result := Rect2(points[0], Vector2.ZERO)
	for point in points:
		result = result.expand(point)
	return result
