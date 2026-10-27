class_name SnakeBoardView
extends Node2D
## Presentation snapshots only. Neither animation nor appearance changes rules.

signal death_finished

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Background = preload("res://scripts/presentation/board_background.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const BOARD_RECT := Layout.BOARD_RECT
const CELL_SIZE := Layout.CELL_SIZE
const CORAL := Color("ff7785")
const MAX_PARTICLES := 80
const MAX_FOOD_GHOSTS := 4
const MAX_GROWTH_EFFECTS := 4
const FOOD_FADE_SECONDS := 0.18
const GROWTH_SECONDS := 0.18

var animate_effects: bool = true:
	set(value):
		animate_effects = value
		_update_tween_pause()
		_refresh_pattern_mesh()
var skin_effects_enabled: bool = true:
	set(value):
		skin_effects_enabled = value
		_refresh_pattern_mesh()
var _skin_phase: float = 0.0
var particles: Array[Dictionary] = []
var food_ghosts: Array[Dictionary] = []
var growth_effects: Array[Dictionary] = []
var digestion_effects: Array[Dictionary] = []
var skin_id: String = "classic"
var background_id: String = "classic"
var skin: Dictionary = {}
var snake_color := Color("47ca91")
var _previous: Array[Vector2i] = []
var _current: Array[Vector2i] = []
var _cells: Array[Vector2i] = []
var _direction := Vector2i.RIGHT
var _food := Vector2i(-1, -1)
var _alpha: float = 1.0
var _heading_from: float = 0.0
var _heading_to: float = 0.0
var _animations_paused: bool = false
var _eat_pulse: float = 0.0
var _death_progress: float = 0.0
var _dying: bool = false
var _death_emitted: bool = false
var _eat_tween: Tween
var _death_tween: Tween
var _random := RandomNumberGenerator.new()
var _backdrop: Node2D
var _ribbon_mesh: ArrayMesh
var _pattern_batch: MultiMesh
var _pattern_mesh: ArrayMesh
var _environment_weights: Dictionary = {}


func _init() -> void:
	_random.randomize()
	_backdrop = Background.new()
	_backdrop.z_index = -1
	add_child(_backdrop)
	_pattern_batch = MultiMesh.new()
	_pattern_batch.transform_format = MultiMesh.TRANSFORM_2D
	_pattern_batch.instance_count = 600
	_pattern_batch.visible_instance_count = 0
	set_appearance("classic", "classic")


func set_appearance(selected_skin: String, selected_background: String,
		selected_color: Color = Color("47ca91")) -> void:
	skin_id = selected_skin if selected_skin in Catalog.SKIN_IDS else "classic"
	background_id = selected_background if selected_background in Catalog.BACKGROUND_IDS else "classic"
	snake_color = Color(selected_color, 1.0)
	skin = Catalog.skin(skin_id, snake_color)
	_refresh_pattern_mesh()
	_backdrop.set_design(background_id)
	if not _environment_weights.is_empty():
		_backdrop.set_theme_weights(_environment_weights)
	queue_redraw()


func _refresh_pattern_mesh() -> void:
	if _pattern_batch == null or skin.is_empty():
		return
	var pattern: String = String(skin["pattern"])
	_pattern_batch.visible_instance_count = 0
	if pattern != "plain":
		_pattern_mesh = Art.make_skin_pattern_mesh(skin, animate_effects and skin_effects_enabled)
		_pattern_batch.mesh = _pattern_mesh
	# Keep the last valid mesh for plain: earlier canvas draw_multimesh
	# commands can still query its AABB before this frame's redraw replaces
	# them. No instances are visible and no motif is drawn for a solid skin.
	queue_redraw()


func set_environment_weights(weights: Dictionary) -> void:
	_environment_weights = weights.duplicate()
	_backdrop.set_theme_weights(_environment_weights)


func set_display_scale(value: float) -> void:
	_backdrop.set_display_scale(value)


func reset_visuals(rules) -> void:
	# One reset owns every effect. A killed death tween cannot finish a new round.
	_kill_tweens()
	_previous.assign(rules.snake.cells)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_heading_from = Vector2(_direction).angle()
	_heading_to = _heading_from
	_food = rules.food
	_alpha = 1.0
	_eat_pulse = 0.0
	_skin_phase = 0.0
	_death_progress = 0.0
	_dying = false
	_death_emitted = false
	_animations_paused = false
	self_modulate = Color.WHITE
	particles.clear()
	food_ghosts.clear()
	growth_effects.clear()
	digestion_effects.clear()
	queue_redraw()


func advance_step(previous: Array[Vector2i], rules) -> void:
	if _dying:
		return
	_previous.assign(previous)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_heading_from = _heading_to
	_direction = rules.snake.direction
	_heading_to = Vector2(_direction).angle()
	_food = rules.food
	_alpha = 0.0
	if _current.size() > previous.size():
		# Logical food vanishes immediately; its non-colliding ghost fades.
		# The new head is the authoritative eaten cell even when food changed
		# since the last visual snapshot (for example after loading a fixture).
		var eaten_cell: Vector2i = _current[0]
		_emit_sparks(_center(eaten_cell))
		food_ghosts.append({"center": _center(eaten_cell), "age": 0.0})
		if food_ghosts.size() > MAX_FOOD_GHOSTS:
			food_ghosts.pop_front()
		growth_effects.append({"index": _current.size() - 1, "age": 0.0})
		if growth_effects.size() > MAX_GROWTH_EFFECTS:
			growth_effects.pop_front()
		digestion_effects.append({"age": 0.0})
		if digestion_effects.size() > MAX_GROWTH_EFFECTS:
			digestion_effects.pop_front()
		_pulse_head()
	queue_redraw()


func sync_shrink(rules) -> void:
	# Keep the head's current interpolation and active eating/death animation.
	# Retired tail segments must disappear from both sides of that history.
	var length: int = rules.snake.cells.size()
	if _previous.size() > length:
		_previous.resize(length)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	for index in range(growth_effects.size() - 1, -1, -1):
		if int(growth_effects[index]["index"]) >= length:
			growth_effects.remove_at(index)
	queue_redraw()


func hold_grid_pose(rules) -> void:
	# Freeze on the actual contacted grid cells. Retire the last interpolation
	# edge without deleting eating effects or playing back an old edge on resume.
	_previous.assign(rules.snake.cells)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_heading_from = Vector2(_direction).angle()
	_heading_to = _heading_from
	_alpha = 1.0
	queue_redraw()


func present(rules, alpha: float) -> void:
	if _animations_paused or _dying:
		return
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_food = rules.food
	_alpha = clampf(alpha, 0.0, 1.0)
	queue_redraw()


func set_animations_paused(paused: bool) -> void:
	_animations_paused = paused
	_update_tween_pause()


func _update_tween_pause() -> void:
	for animation in [_eat_tween, _death_tween]:
		if animation != null and animation.is_valid():
			if _animations_paused or not animate_effects:
				animation.pause()
			else:
				animation.play()


func _kill_tweens() -> void:
	for animation in [_eat_tween, _death_tween]:
		if animation != null and animation.is_valid():
			animation.kill()
	_eat_tween = null
	_death_tween = null


func _pulse_head() -> void:
	if not is_inside_tree():
		return
	if _eat_tween != null and _eat_tween.is_valid():
		_eat_tween.kill()
	# Replace the current pulse instead of stacking an unbounded tween per apple.
	_eat_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_eat_tween.tween_property(self, "_eat_pulse", 1.0, 0.055).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_eat_tween.tween_property(self, "_eat_pulse", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_update_tween_pause()


func start_death(duration: float = 1.0) -> void:
	if _dying:
		return
	_dying = true
	_death_emitted = false
	_death_progress = 0.0
	_alpha = 1.0
	_previous.assign(_current)
	_heading_from = _heading_to
	if _eat_tween != null and _eat_tween.is_valid():
		_eat_tween.kill()
	_eat_tween = null
	_eat_pulse = 0.0
	if not is_inside_tree():
		return
	_death_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_death_tween.tween_method(_set_death_progress, 0.0, 1.0, maxf(0.01, duration))
	_death_tween.tween_callback(_finish_death)
	_update_tween_pause()
	queue_redraw()


func _set_death_progress(amount: float) -> void:
	_death_progress = amount
	# self_modulate affects this CanvasItem, not the static background child.
	self_modulate = Color(1, 1, 1, 1.0 - smoothstep(0.2, 1.0, amount) * 0.90)
	queue_redraw()


func _finish_death() -> void:
	if not _dying or _death_emitted:
		return
	_death_emitted = true
	death_finished.emit()


func is_dying() -> bool:
	return _dying and not _death_emitted


func _process(delta: float) -> void:
	if not animate_effects or _animations_paused:
		return
	if skin_effects_enabled and bool(skin.get("themed", false)) and not _cells.is_empty():
		_skin_phase = fmod(_skin_phase + delta, TAU * 20.0)
		queue_redraw()
	var had_effects: bool = not particles.is_empty() or not food_ghosts.is_empty() or not growth_effects.is_empty() or not digestion_effects.is_empty()
	for index in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[index]
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			particles.remove_at(index)
			continue
		particle["position"] = Vector2(particle["position"]) + Vector2(particle["velocity"]) * delta
		particle["velocity"] = Vector2(particle["velocity"]) + Vector2(0, 35.0) * delta
	for index in range(food_ghosts.size() - 1, -1, -1):
		food_ghosts[index]["age"] = float(food_ghosts[index]["age"]) + delta
		if float(food_ghosts[index]["age"]) >= FOOD_FADE_SECONDS:
			food_ghosts.remove_at(index)
	for index in range(growth_effects.size() - 1, -1, -1):
		growth_effects[index]["age"] = float(growth_effects[index]["age"]) + delta
		if float(growth_effects[index]["age"]) >= GROWTH_SECONDS:
			growth_effects.remove_at(index)
	for index in range(digestion_effects.size() - 1, -1, -1):
		digestion_effects[index]["age"] = float(digestion_effects[index]["age"]) + delta
		if float(digestion_effects[index]["age"]) >= 0.55:
			digestion_effects.remove_at(index)
	if had_effects or _eat_pulse > 0.0:
		queue_redraw()


func _draw() -> void:
	if _food.x >= 0 and _food.y >= 0:
		_draw_apple(_center(_food))
	for ghost in food_ghosts:
		var fraction: float = clampf(float(ghost["age"]) / FOOD_FADE_SECONDS, 0.0, 1.0)
		_draw_apple(Vector2(ghost["center"]), 1.0 - fraction, 1.0 - fraction)
	_draw_snake()
	for particle in particles:
		var fraction: float = float(particle["life"]) / float(particle["duration"])
		var color := Color(1.0, 0.47 + 0.31 * fraction, 0.54 + 0.21 * fraction, fraction)
		var radius: float = maxf(0.6, float(particle["radius"]) * fraction)
		if String(particle.get("kind", "juice")) == "peel":
			var center: Vector2 = Vector2(particle["position"])
			var along: Vector2 = Vector2(particle["velocity"]).normalized() * radius
			var side := Vector2(-along.y, along.x)
			draw_colored_polygon(PackedVector2Array([center - along, center + along,
				center + side * 0.7]), color)
		else:
			draw_circle(Vector2(particle["position"]), radius, color, true, -1.0, true)
	if _dying and _death_progress < 0.3:
		draw_rect(BOARD_RECT, Color(1.0, 0.35, 0.42, 0.11 * (1.0 - _death_progress / 0.3)))


func visual_positions(alpha: float = -1.0) -> PackedVector2Array:
	## Every segment follows a grid edge. New tails begin at the previous tail.
	var amount: float = _alpha if alpha < 0.0 else clampf(alpha, 0.0, 1.0)
	var positions := PackedVector2Array()
	var has_history: bool = _current == _cells and not _previous.is_empty()
	for index in range(_cells.size()):
		var target: Vector2 = _center(_cells[index])
		if has_history:
			var old: Vector2 = _center(_previous[mini(index, _previous.size() - 1)])
			positions.append(old.lerp(target, amount))
		else:
			positions.append(target)
	return positions


func visual_path(alpha: float = -1.0) -> PackedVector2Array:
	## Actual grid corners prevent diagonal shortcuts between moving segments.
	var positions: PackedVector2Array = visual_positions(alpha)
	var path := PackedVector2Array()
	for index in range(positions.size()):
		path.append(positions[index])
		if index + 1 < positions.size() and _current == _cells and not _previous.is_empty():
			var corner: Vector2 = _center(_cells[index + 1])
			if not corner.is_equal_approx(positions[index]) and not corner.is_equal_approx(positions[index + 1]):
				path.append(corner)
	return path


func head_angle(alpha: float = -1.0) -> float:
	var amount: float = _alpha if alpha < 0.0 else clampf(alpha, 0.0, 1.0)
	return lerp_angle(_heading_from, _heading_to, smoothstep(0.0, 1.0, amount))


func growth_scale(index: int) -> float:
	for effect in growth_effects:
		if int(effect["index"]) == index:
			var fraction: float = clampf(float(effect["age"]) / GROWTH_SECONDS, 0.0, 1.0)
			return lerpf(0.12, 1.0, smoothstep(0.0, 1.0, fraction))
	return 1.0


func rendered_path(alpha: float = -1.0) -> PackedVector2Array:
	return Art.skin_path(visual_path(alpha), skin, 9.0)


func _draw_snake() -> void:
	var positions: PackedVector2Array = visual_positions()
	if positions.is_empty():
		return
	var path: PackedVector2Array = rendered_path()
	var death_amount: float = _death_progress if _dying else 0.0
	var contraction: float = 1.0 - death_amount * death_amount * 0.33
	var flash: float = maxf(0.0, 1.0 - death_amount / 0.23) if _dying else 0.0
	var shake := Vector2(sin(death_amount * 90.0), cos(death_amount * 81.0)) * flash * 2.5
	for index in range(path.size()):
		path[index] += shake
	var drawn_skin: Dictionary = skin
	if flash > 0.0:
		drawn_skin = skin.duplicate()
		for part in ["body", "head", "tail"]:
			drawn_skin[part] = Color(skin[part]).lerp(Color("ffb0b7"), flash)
	var effects: bool = animate_effects and skin_effects_enabled
	_ribbon_mesh = Art.build_skin_ribbon(path, 10.5 * contraction, 68.0,
		drawn_skin, growth_scale(_cells.size() - 1), digestion_effects, effects, _skin_phase, false)
	if _ribbon_mesh.get_surface_count() > 0:
		draw_mesh(_ribbon_mesh, null)
	Art.update_skin_pattern_batch(_pattern_batch, path, 10.5 * contraction, 68.0,
		skin, growth_scale(_cells.size() - 1), digestion_effects)
	if _pattern_batch.visible_instance_count > 0:
		draw_multimesh(_pattern_batch, null)
	Art.draw_skin_head(self, positions[0] + shake, head_angle(), drawn_skin,
		11.0 * contraction, _eat_pulse, effects, _skin_phase)


func _draw_apple(center: Vector2, size_factor: float = 1.0, opacity: float = 1.0) -> void:
	if size_factor <= 0.01:
		return
	draw_set_transform(center, -0.13 * (1.0 - size_factor), Vector2.ONE * size_factor)
	draw_circle(Vector2(0, 3), 8.5, Color(Color("9d334f"), opacity), true, -1.0, true)
	draw_circle(Vector2(-3, 1), 7.5, Color(CORAL, opacity), true, -1.0, true)
	draw_circle(Vector2(3, 1), 7.5, Color(Color("f8687d"), opacity), true, -1.0, true)
	draw_line(Vector2(-5, -3), Vector2(-5, 0), Color(Color("ffcdc9"), opacity), 2.0, true)
	draw_line(Vector2(0, -6), Vector2(1, -12), Color(Color("c49369"), opacity), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -11), Vector2(6, -13), Vector2(11, -11), Vector2(7, -8)]),
		Color(Color("7de5a2"), opacity))
	draw_set_transform(Vector2.ZERO)


func _emit_sparks(center: Vector2) -> void:
	for index in range(12):
		var angle: float = float(index) * TAU / 12.0 + _random.randf_range(-0.15, 0.15)
		var duration: float = _random.randf_range(0.35, 0.62)
		particles.append({
			"position": center,
			"velocity": Vector2.from_angle(angle) * _random.randf_range(26.0, 74.0),
			"life": duration, "duration": duration, "radius": _random.randf_range(2.0, 4.0),
			"kind": "peel" if index < 4 else "juice",
		})
	if particles.size() > MAX_PARTICLES:
		particles = particles.slice(particles.size() - MAX_PARTICLES)


func _center(cell: Vector2i) -> Vector2:
	return Layout.cell_center(cell)
