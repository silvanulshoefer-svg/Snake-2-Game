class_name SnakeBoardView
extends Node2D
## Presentation snapshots only. Neither animation nor appearance changes rules.

signal death_finished
signal audio_effect_requested(kind: String)

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Background = preload("res://scripts/presentation/board_background.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
const ModularArt = preload("res://scripts/presentation/modular_snake_art.gd")
const AbilityArt = preload("res://scripts/presentation/ability_art.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const AppleArt = preload("res://scripts/presentation/collectible_apple_art.gd")
const BurrowArt = preload("res://scripts/presentation/burrow_art.gd")
const ActiveArt = preload("res://scripts/presentation/active_ability_art.gd")
const GalacticArt = preload("res://scripts/presentation/galactic_art.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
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
const DeathShader = preload("res://scripts/presentation/segment_dissolve.gdshader")
const DeathArt = preload("res://scripts/presentation/death_art.gd")
const FloorShader = preload("res://scripts/presentation/event_floor.gdshader")
const FLOOR_STYLES := {"psyche": 0, "ice": 1, "speed": 2, "inverted": 3, "lava": 4}
var _event_floor: ColorRect
var _floor_material: ShaderMaterial
var _floor_style := -1
var event_remaining := INF
var floor_animation_enabled := true
var risk_event:
	set(value):
		risk_event = value
		_sync_event_floor()
var _dissolve_material: ShaderMaterial
var _segment_order: ImageTexture
var _death_cause := ""
var _death_origin := Vector2.ZERO
var _camera_kick := Vector2.ZERO
var _last_bite := -100.0
var _bite_chain := 0
var lightning_runner := false
var _gravity_portals := PackedVector2Array()
var _gravity_portal_opacity := 0.0
var _round_signal_at := Vector2.INF
var bite_strength := 1.0
var _cast_accents: Array[Dictionary] = []
var apple_drive_enabled := false
var background_id: String = "classic"
var skin: Dictionary = {}
var snake_color := Color("47ca91")
var _previous: Array[Vector2i] = []
var _current: Array[Vector2i] = []
var _cells: Array[Vector2i] = []
var _drawing_geometry: bool = false
var _draw_has_portal := false
var _draw_portal_paths: Array[PackedVector2Array] = []
var _draw_positions_cache := PackedVector2Array()
var _draw_path_cache := PackedVector2Array()
var _draw_path_valid: bool = false
var _direction := Vector2i.RIGHT
var _last_step_time := -10.0
var _move_interval := 0.16
var _tail_echoes: Array[Dictionary] = []
var _food_birth := 0.0
var _floor_hit_time := -10.0
var _floor_hit_uv := Vector2(0.5, 0.5)
var _floor_hit_strength := 0.0
var _food := Vector2i(-1, -1):
	set(value):
		if _food != value: _food_birth = _ability_seconds
		_food = value
var _food_golden: bool = false
var _apple_flight: Dictionary = {}
var _apple_collections: Array[Dictionary] = []
var _alpha: float = 1.0
var _heading_from: float = 0.0
var _heading_to: float = 0.0
var _animations_paused: bool = false
var _rhythm_pulse: float = 0.0
var _rhythm_downbeat: float = 0.0
const RHYTHM_WORLD_STRENGTH := {"classic": 1.0, "garden": 0.65, "starlight": 0.55, "paper": 0.8, "dusk": 1.0, "lagoon": 0.55}
var animation_speed: float = 1.0:
	set(value):
		animation_speed = clampf(value, 0.25, 2.0) if is_finite(value) else 1.0
		_update_tween_pause()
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
var _modular_art: RefCounted
var _environment_weights: Dictionary = {}
var _ability_state: Dictionary = {}
var _extended_flame_mesh: ArrayMesh
var _ability_events: Array[Dictionary] = []
var _sprint_strength := 0.0
var _ability_seconds: float = 0.0
var _portal_ribbon_meshes: Array[ArrayMesh] = []
var ability_pack
var _burrow_state: Dictionary = {}
var _burrow_depths := PackedFloat32Array()
var _burrow_profile := PackedVector2Array()
var _burrow_pattern_batch: MultiMesh
var _new_ability_state: Dictionary = {}
var _new_ability_events: Array[Dictionary] = []


func _init() -> void:
	_random.randomize()
	_backdrop = Background.new()
	_backdrop.z_index = -1
	add_child(_backdrop)
	_pattern_batch = MultiMesh.new()
	_pattern_batch.transform_format = MultiMesh.TRANSFORM_2D
	_pattern_batch.instance_count = 800
	_pattern_batch.visible_instance_count = 0
	_burrow_pattern_batch = MultiMesh.new()
	_burrow_pattern_batch.transform_format = MultiMesh.TRANSFORM_2D
	_burrow_pattern_batch.use_colors = true
	_burrow_pattern_batch.instance_count = 800
	_burrow_pattern_batch.visible_instance_count = 0
	set_appearance("classic", "classic")


func _create_event_floor() -> void:
	_floor_material = ShaderMaterial.new()
	_floor_material.shader = FloorShader
	_event_floor = ColorRect.new()
	_event_floor.name = "EventFloor"
	_event_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_floor.position = BOARD_RECT.position
	_event_floor.size = BOARD_RECT.size
	_event_floor.z_index = -1
	_event_floor.material = _floor_material
	_event_floor.hide()
	add_child(_event_floor)

func _sync_event_floor() -> void:
	var id: String = risk_event.event_id if risk_event != null else ""
	if not FLOOR_STYLES.has(id):
		if _event_floor != null: _event_floor.hide()
		return
	if _event_floor == null: _create_event_floor()
	_event_floor.show()
	var t: float = risk_event.age
	var style: int = FLOOR_STYLES[id]
	if _floor_style != style:
		_floor_style = style
		_floor_material.set_shader_parameter("event_style", style)
	_floor_material.set_shader_parameter("age", t if floor_animation_enabled else 0.5)
	var envelope := smoothstep(0.0, 1.35, t) * smoothstep(0.0, 1.25, event_remaining)
	_floor_material.set_shader_parameter("strength", envelope if floor_animation_enabled else 0.42)
	if id == "psyche":
		_floor_material.set_shader_parameter("impact", Vector4(_floor_hit_uv.x, _floor_hit_uv.y,
			clampf(_ability_seconds - _floor_hit_time, 0.0, 2.0), _floor_hit_strength if floor_animation_enabled else 0.0))
	if id == "speed":
		_floor_material.set_shader_parameter("tempo", risk_event.speed)
		_floor_material.set_shader_parameter("change_age", t - risk_event.speed_changed_at)


func set_appearance(selected_skin: String, selected_background: String,
		selected_color: Color = Color("47ca91")) -> void:
	skin_id = Catalog.canonical_skin_id(selected_skin) if Catalog.valid_skin(selected_skin) else "classic"
	background_id = selected_background if selected_background in Catalog.BACKGROUND_IDS else "classic"
	snake_color = Color(selected_color, 1.0)
	skin = Catalog.skin(skin_id, snake_color)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if skin.has("modular_source") else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_refresh_pattern_mesh()
	_backdrop.set_design(background_id)
	if not _environment_weights.is_empty():
		_backdrop.set_theme_weights(_environment_weights)
	queue_redraw()


func _refresh_pattern_mesh() -> void:
	if _pattern_batch == null or skin.is_empty():
		return
	if skin.has("modular_source"):
		_pattern_batch.visible_instance_count = 0
		queue_redraw()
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
	_set_camera_kick(Vector2.ZERO)
	material = null
	_previous.assign(rules.snake.cells)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_direction = rules.snake.direction
	_heading_from = Vector2(_direction).angle()
	_heading_to = _heading_from
	_food = rules.food
	_food_golden = rules.food_golden
	_alpha = 1.0
	_eat_pulse = 0.0
	_skin_phase = 0.0
	_death_progress = 0.0
	_dying = false
	_death_emitted = false
	_animations_paused = false
	self_modulate = Color.WHITE
	_backdrop.modulate = Color.WHITE
	particles.clear()
	food_ghosts.clear()
	growth_effects.clear()
	digestion_effects.clear()
	_ability_state.clear()
	_ability_events.clear()
	_new_ability_state.clear()
	_new_ability_events.clear()
	_portal_ribbon_meshes.clear()
	_sprint_strength = 0.0
	_ability_seconds = 0.0
	_apple_flight.clear()
	_apple_collections.clear()
	_last_bite = -100.0
	_bite_chain = 0
	bite_strength = 1.0
	_round_signal_at = Vector2.INF
	_food_birth = 0.0
	_floor_hit_time = -10.0
	_last_step_time = -10.0
	_tail_echoes.clear()
	_cast_accents.clear()
	_gravity_portals.clear()
	_burrow_state.clear()
	_burrow_depths.clear()
	_burrow_profile.clear()
	_burrow_pattern_batch.visible_instance_count = 0
	queue_redraw()


func advance_step(previous: Array[Vector2i], rules, apple_value: int = 1, interval := 0.16) -> void:
	if _dying:
		return
	_move_interval = maxf(0.015, interval)
	_last_step_time = _ability_seconds
	if rules.snake.cells.size() < previous.size():
		_retire_tail(previous, rules.snake.cells.size())
	_previous.assign(previous)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	_heading_from = _heading_to
	_direction = rules.snake.direction
	_heading_to = Vector2(_direction).angle()
	_food = rules.food
	_food_golden = rules.food_golden
	_alpha = 0.0
	for index in range(mini(_current.size(), previous.size())):
		if _wrap_direction(previous[index], _current[index]) != Vector2i.ZERO:
			play_portal(previous[index], _current[index], _wrap_direction(previous[index], _current[index]))
	if apple_value > 0:
		# Logical food vanishes immediately; its non-colliding ghost fades.
		# The new head is the authoritative eaten cell even when food changed
		# since the last visual snapshot (for example after loading a fixture).
		var eaten_cell: Vector2i = _current[0]
		if apple_value == 5:
			play_apple_collection(true, _center(eaten_cell))
		elif apple_value > 0:
			play_apple_collection(false, _center(eaten_cell))
			_emit_sparks(_center(eaten_cell))
			food_ghosts.append({"center": _center(eaten_cell), "age": 0.0})
			if food_ghosts.size() > MAX_FOOD_GHOSTS:
				food_ghosts.pop_front()
	if _current.size() > previous.size():
		growth_effects.append({"index": _current.size() - 1, "age": 0.0})
		if growth_effects.size() > MAX_GROWTH_EFFECTS:
			growth_effects.pop_front()
		digestion_effects.append({"age": 0.0})
		if digestion_effects.size() > MAX_GROWTH_EFFECTS:
			digestion_effects.pop_front()
		if apple_value <= 0: _pulse_head()
	queue_redraw()


func sync_shrink(rules) -> void:
	# Keep the head's current interpolation and active eating/death animation.
	# Retired tail segments must disappear from both sides of that history.
	var length: int = rules.snake.cells.size()
	_retire_tail(_cells, length)
	if _previous.size() > length:
		_previous.resize(length)
	_current.assign(rules.snake.cells)
	_cells.assign(rules.snake.cells)
	for index in range(growth_effects.size() - 1, -1, -1):
		if int(growth_effects[index]["index"]) >= length:
			growth_effects.remove_at(index)
	queue_redraw()


func _retire_tail(cells: Array[Vector2i], length: int) -> void:
	if not animate_effects: return
	for i in range(length, cells.size(), maxi(1, ceili((cells.size() - length) / 8.0))):
		if _tail_echoes.size() >= 8: _tail_echoes.pop_front()
		_tail_echoes.append({"at": _center(cells[i]), "born": _ability_seconds, "angle": i * 2.4})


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
	_food_golden = rules.food_golden
	_alpha = clampf(alpha, 0.0, 1.0)
	queue_redraw()


func present_rewind(rules, target_pose: Dictionary, alpha: float) -> void:
	if _animations_paused or _dying: return
	_previous.assign(rules.snake.cells)
	_current.assign(target_pose.get("cells", rules.snake.cells))
	_cells.assign(_current)
	_direction = target_pose.get("direction", rules.snake.direction)
	_heading_from = Vector2(rules.snake.direction).angle()
	_heading_to = Vector2(_direction).angle()
	_food = rules.food
	_food_golden = rules.food_golden
	_alpha = clampf(alpha, 0.0, 1.0)
	queue_redraw()


func set_apple_flight(state: Dictionary) -> void:
	_apple_flight = state.duplicate()
	queue_redraw()


func set_burrow_state(state: Dictionary) -> void:
	_burrow_state = state.duplicate(true)
	queue_redraw()


func play_apple_collection(golden: bool, center: Vector2 = Vector2.INF) -> void:
	if center == Vector2.INF:
		var positions: PackedVector2Array = visual_positions()
		if positions.is_empty(): return
		center = positions[0]
	_bite_chain = mini(_bite_chain + 1, 3) if _ability_seconds - _last_bite < 0.65 else 0
	bite_strength = 1.0 + 0.09 * _bite_chain + (0.23 if golden else 0.0)
	_last_bite = _ability_seconds
	floor_impact(center, 1.0 if golden else 0.68)
	_apple_collections.append({"center": center, "age": 0.0, "golden": golden, "chain": _bite_chain})
	if _apple_collections.size() > 4: _apple_collections.pop_front()
	_pulse_head(1.25 if golden else 1.0)
	queue_redraw()


func floor_impact(at: Vector2, strength: float) -> void:
	if risk_event == null or risk_event.event_id != "psyche" or not at.is_finite(): return
	_floor_hit_time = _ability_seconds
	_floor_hit_uv = (at - BOARD_RECT.position) / BOARD_RECT.size
	_floor_hit_strength = strength


func set_animations_paused(paused: bool) -> void:
	_animations_paused = paused
	_update_tween_pause()


func set_rhythm_state(state: Dictionary) -> void:
	# A central audio-position snapshot is the only musical clock. Paused
	# artwork retains its last pulse; resuming samples the current audio beat.
	if not bool(state.get("active", false)):
		_rhythm_pulse = 0.0
		_rhythm_downbeat = 0.0
	elif not _animations_paused:
		var pulse: float = float(state.get("pulse", 0.0))
		var downbeat: float = float(state.get("downbeat", 0.0))
		_rhythm_pulse = clampf(pulse, 0.0, 1.0) if is_finite(pulse) else 0.0
		_rhythm_downbeat = clampf(downbeat, 0.0, 1.0) if is_finite(downbeat) else 0.0
	if visible and not _animations_paused: queue_redraw()


func rhythm_accent() -> Vector2:
	if not skin_effects_enabled: return Vector2.ZERO
	var strength: float = float(RHYTHM_WORLD_STRENGTH.get(background_id, 0.7))
	return Vector2(_rhythm_pulse, _rhythm_downbeat) * strength


func _update_tween_pause() -> void:
	for animation in [_eat_tween, _death_tween]:
		if animation != null and animation.is_valid():
			animation.set_speed_scale(animation_speed)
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


func _pulse_head(strength: float = 1.0) -> void:
	if not is_inside_tree():
		return
	if _eat_tween != null and _eat_tween.is_valid():
		_eat_tween.kill()
	# Replace the current pulse instead of stacking an unbounded tween per apple.
	_eat_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_eat_tween.finished.connect(func(): _eat_tween = null)
	_eat_tween.tween_property(self, "_eat_pulse", strength, 0.055).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_eat_tween.tween_property(self, "_eat_pulse", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_update_tween_pause()


func start_death(duration: float = 1.0, cause: String = "", impact_cell := Vector2i(-1, -1)) -> void:
	if _dying:
		return
	_dying = true
	_death_cause = cause
	_death_origin = _center(impact_cell) if impact_cell.x >= 0 else visual_head_position()
	_prepare_segment_dissolve()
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


func _prepare_segment_dissolve() -> void:
	var order := Image.create_empty(Layout.COLUMNS, Layout.ROWS, false, Image.FORMAT_RGBA8)
	for i in _current.size():
		var cell := _current[i]
		if Rect2i(0, 0, Layout.COLUMNS, Layout.ROWS).has_point(cell):
			order.set_pixelv(cell, Color(float(i) / maxi(1, _current.size() - 1), 0.0, 0.0, 1.0))
	if _dissolve_material == null:
		_dissolve_material = ShaderMaterial.new()
		_dissolve_material.shader = DeathShader
		_segment_order = ImageTexture.create_from_image(order)
		_dissolve_material.set_shader_parameter("segment_order", _segment_order)
	else:
		_segment_order.update(order)
	_dissolve_material.set_shader_parameter("rim", DeathArt.color_for(_death_cause))
	material = _dissolve_material
	_update_dissolve_uniforms(0.0)


func _update_dissolve_uniforms(amount: float) -> void:
	var inv := global_transform.affine_inverse()
	var origin := inv.origin - Layout.BOARD_ORIGIN
	_dissolve_material.set_shader_parameter("grid_x", Vector3(inv.x.x, inv.y.x, origin.x) / CELL_SIZE)
	_dissolve_material.set_shader_parameter("grid_y", Vector3(inv.x.y, inv.y.y, origin.y) / CELL_SIZE)
	_dissolve_material.set_shader_parameter("progress", amount)


func _set_death_progress(amount: float) -> void:
	_death_progress = amount
	_update_dissolve_uniforms(amount)
	var impact := 1.0 - smoothstep(0.0, 0.19, amount)
	var next_kick := Vector2(sin(amount * 90.0), sin(amount * 73.0)) * 3.0 * impact
	if not floor_animation_enabled: next_kick = Vector2.ZERO
	# Use the shared world canvas so every gameplay layer moves together. HUD is independent.
	_set_camera_kick(next_kick)
	_backdrop.modulate = Color.WHITE.lerp(Color("51405b"), smoothstep(0.05, 0.90, amount))
	# self_modulate affects this CanvasItem, not the static background child.
	self_modulate = Color(1, 1, 1, 1.0 - smoothstep(0.50, 1.0, amount))
	queue_redraw()


func _set_camera_kick(offset: Vector2) -> void:
	if offset == _camera_kick or not is_inside_tree(): return
	var viewport := get_viewport()
	var camera := viewport.canvas_transform
	camera.origin += offset - _camera_kick
	viewport.canvas_transform = camera
	_camera_kick = offset


func _exit_tree() -> void:
	_set_camera_kick(Vector2.ZERO)


func _finish_death() -> void:
	if not _dying or _death_emitted:
		return
	_death_emitted = true
	_death_tween = null
	death_finished.emit()


func skip_death() -> void:
	if not is_dying(): return
	if _death_tween != null: _death_tween.kill()
	_set_death_progress(1.0)
	_finish_death()


func is_dying() -> bool:
	return _dying and not _death_emitted


func _process(delta: float) -> void:
	if not animate_effects or _animations_paused:
		return
	if risk_event != null: _sync_event_floor()
	delta *= animation_speed
	_ability_seconds += delta
	while not _cast_accents.is_empty() and _ability_seconds - float(_cast_accents[0].born) >= 0.42:
		_cast_accents.pop_front()
	while not _tail_echoes.is_empty() and _ability_seconds - float(_tail_echoes[0].born) >= 0.4:
		_tail_echoes.pop_front()
	var sprinting := bool(_ability_state.get("extended", {}).get("sprinting", false))
	_sprint_strength = move_toward(_sprint_strength, 1.0 if sprinting else 0.0, delta * (14.0 if sprinting else 6.0))
	for index in range(_new_ability_events.size() - 1, -1, -1):
		_new_ability_events[index].age += delta
		if float(_new_ability_events[index].age) >= float(_new_ability_events[index].duration): _new_ability_events.remove_at(index)
	if not _new_ability_state.is_empty() or not _new_ability_events.is_empty(): queue_redraw()
	for index in range(_apple_collections.size() - 1, -1, -1):
		_apple_collections[index].age += delta
		var lifetime := AppleArt.COLLECTION_SECONDS if _apple_collections[index].golden else AppleArt.NORMAL_COLLECTION_SECONDS
		if float(_apple_collections[index].age) >= lifetime:
			_apple_collections.remove_at(index)
	if _food.x >= 0 or not _tail_echoes.is_empty() or not _apple_collections.is_empty() or bool(_apple_flight.get("active", false)):
		queue_redraw()
	for index in range(_ability_events.size() - 1, -1, -1):
		_ability_events[index].age += delta
		if float(_ability_events[index].age) >= float(_ability_events[index].duration):
			_ability_events.remove_at(index)
	if not _ability_state.is_empty() or not _ability_events.is_empty(): queue_redraw()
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
	if _round_signal_at.is_finite() and animate_effects and _ability_seconds < 0.48:
		var phase := _ability_seconds / 0.48
		Ink.spiral(self, _round_signal_at, 43.0, phase, 4, Color("aaf6d5"), true, 0.7)
	if risk_event != null: preload("res://scripts/presentation/risk_event_art.gd").draw(self, risk_event)
	# All layers in one draw use the same pose. Never cache across frames or
	# explicit-alpha queries, so interpolation and external geometry stay live.
	_draw_positions_cache = visual_positions()
	_draw_has_portal = _scan_portal_history()
	_draw_portal_paths = []
	_draw_path_valid = false
	_drawing_geometry = true
	var rhythm: Vector2 = rhythm_accent()
	for i in _gravity_portals.size():
		var at := _gravity_portals[i]
		var turn := _ability_seconds * (2.3 if i == 0 else -2.3)
		var shade := Color("bd91fa", _gravity_portal_opacity)
		Ink.stamp(self, at, 57.0 * sqrt(_gravity_portal_opacity), Ink.VORTEX, turn * 0.4, shade)
		for side in [0.0, PI]:
			draw_arc(at, 16.0 + 2.0 * sin(turn), turn + side, turn + side + 1.7, 14, shade, 2.3, true)
	BurrowArt.draw_holes(self, _burrow_state, background_id, _ability_seconds)
	ActiveArt.draw_underlay(self, _new_ability_state, _ability_seconds)
	if _food.x >= 0 and _food.y >= 0:
		var at := _center(_food)
		var beat := _ability_seconds * 2.8 + _food.x * 1.3 + _food.y * 0.73
		var birth := clampf((_ability_seconds - _food_birth) / 0.23, 0.0, 1.0)
		var stretch := 1.0 + sin(PI * birth) * (0.24 - 0.42 * birth)
		var bob := sin(beat) * 1.8
		var body_at := at + Vector2(0, bob - sin(PI * birth) * 3.0)
		var squash := Vector2(stretch, 1.0 / stretch)
		if _food_golden:
			draw_set_transform(body_at, 0.0, squash)
			AppleArt.gold(self, Vector2.ZERO, CELL_SIZE, _ability_seconds)
			draw_set_transform(Vector2.ZERO)
		else:
			_draw_apple(body_at, 1.0, 1.0, squash)
		var glint := maxf(0.0, cos(beat * 0.65))
		if glint > 0.7:
			Ink.stamp(self, at + Vector2(-9, bob - 9), 14.0 * glint, Ink.GLINT, beat * 0.16, Color(Color.WHITE, (glint - 0.7) * 2.7))
	for ghost in food_ghosts:
		var fraction: float = clampf(float(ghost["age"]) / FOOD_FADE_SECONDS, 0.0, 1.0)
		_draw_apple(Vector2(ghost["center"]), 1.0 - fraction, 1.0 - fraction)
	if bool(_ability_state.get("unstoppable", false)):
		var glow_paths: Array[PackedVector2Array] = []
		if _has_portal_history(): glow_paths.assign(portal_paths())
		else: glow_paths.append(visual_path())
		GalacticArt.body(self, glow_paths, true, _ability_seconds, rhythm)
	for echo in _tail_echoes:
		var age := clampf((_ability_seconds - float(echo.born)) / 0.4, 0.0, 1.0)
		var drift := Vector2.from_angle(echo.angle) * age * 8.0
		Ink.stamp(self, echo.at + drift, 28.0 * (1.0 - age), Ink.FRACTURE, age, Color(snake_color, 1.0 - age))
		Ink.spiral(self, echo.at, 18.0, age, 3, snake_color)
	_draw_snake()
	if skin_effects_enabled and not _dying and _burrow_depths.is_empty():
		_draw_motion_accents()
	var extended_state: Dictionary = _ability_state.get("extended", {})
	var points: PackedVector2Array = visual_positions()
	if not points.is_empty():
		preload("res://scripts/presentation/extended_ability_art.gd").draw(self, extended_state, points[0], visual_path(), _ability_seconds, _new_ability_events, rhythm, head_angle(), _sprint_strength)
	if animate_effects and not points.is_empty() and _burrow_depths.is_empty():
		for ripple in digestion_effects:
			var phase := clampf(float(ripple.age) / 0.55, 0.0, 1.0)
			var sample_at := phase * (points.size() - 1)
			var i := floori(sample_at)
			var at := points[i]
			var next := points[mini(i + 1, points.size() - 1)]
			if at.distance_squared_to(next) <= CELL_SIZE * CELL_SIZE * 1.1:
				at = at.lerp(next, sample_at - i)
			Ink.stamp(self, at, 24.0 + 9.0 * sin(PI * phase), Ink.GLINT, phase, Color("e7ffc3", sin(PI * phase) * 0.86))
	var head_positions: PackedVector2Array = visual_positions()
	if not head_positions.is_empty():
		if not _burrow_depths.is_empty():
			BurrowArt.draw_trace(self, head_positions, _burrow_depths, head_angle(), _ability_seconds)
		var shown_abilities: Dictionary = _ability_state
		if not _burrow_depths.is_empty() and _burrow_depths[0] > 0.5:
			shown_abilities = _ability_state.duplicate()
			shown_abilities.shield_charges = 0
			shown_abilities.shield_grace = 0.0
		AbilityArt.draw(self, head_positions[0], shown_abilities, _ability_events, _ability_seconds, rhythm)
		ActiveArt.draw(self, head_positions[0], head_angle(), _new_ability_state, _new_ability_events, _ability_seconds)
		_draw_comic_powerup_effects()
		GalacticArt.head(self, head_positions[0], bool(_ability_state.get("cosmic_suction", false)), _apple_flight, _new_ability_events, _ability_seconds, rhythm)
		if _eat_pulse > .02:
			Ink.stamp(self, head_positions[0] + Vector2(3, -6).rotated(head_angle()),
				13.0 * _eat_pulse, Ink.GLINT, _ability_seconds)
		if bool(_apple_flight.get("active", false)):
			var apple: Vector2 = _apple_flight.position
			AppleArt.magnet(self, apple, head_positions[0], CELL_SIZE, _ability_seconds)
			if bool(_apple_flight.get("golden", false)):
				AppleArt.gold(self, apple, CELL_SIZE, _ability_seconds)
			else:
				_draw_apple(apple)
	for collection in _apple_collections:
		if apple_drive_enabled and collection.age < .28:
			Ink.wake(self, visual_head_position(), Vector2.from_angle(head_angle()), 48.0,
				collection.age * 2.0, Color("ffa84c", 1.0 - collection.age / 0.28))
		var head := visual_head_position()
		var origin: Vector2 = collection.center
		var progress := clampf(float(collection.age) / 0.22, 0.0, 1.0)
		if head.is_finite() and progress < 1.0 and head.distance_squared_to(origin) < CELL_SIZE * CELL_SIZE * 4.0:
			var spark := origin.lerp(head, smoothstep(0.0, 1.0, progress)) + Vector2.UP * sin(PI * progress) * 9.0
			Ink.stamp(self, spark, 17.0 * sin(PI * progress), Ink.GLINT, progress, Color("fff2ba"))
		AppleArt.collection(self, collection.center, CELL_SIZE, float(collection.age), bool(collection.golden), collection.chain)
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
	for cast in _cast_accents:
		ActiveArt.activation(self, cast.id, cast.at, (_ability_seconds - float(cast.born)) / 0.42)
	if _dying:
		DeathArt.draw(self, points, _death_origin, _death_cause, _death_progress)
	if ability_pack != null and not ability_pack.levels.is_empty():
		preload("res://scripts/presentation/ability_pack_art.gd").draw(self, ability_pack, visual_head_position(), _ability_seconds)
	_drawing_geometry = false


func visual_positions(alpha: float = -1.0) -> PackedVector2Array:
	## Every segment follows a grid edge. New tails begin at the previous tail.
	if _drawing_geometry and alpha < 0.0: return _draw_positions_cache
	var amount: float = _alpha if alpha < 0.0 else clampf(alpha, 0.0, 1.0)
	var positions := PackedVector2Array()
	var has_history: bool = _current == _cells and not _previous.is_empty()
	for index in range(_cells.size()):
		var target: Vector2 = _center(_cells[index])
		if has_history:
			var previous_cell := _previous[mini(index, _previous.size() - 1)]
			var old: Vector2 = _center(previous_cell)
			if previous_cell.distance_squared_to(_cells[index]) <= 1:
				positions.append(old.lerp(target, amount))
				continue
			var wrap: Vector2i = _wrap_direction(previous_cell, _cells[index])
			if wrap != Vector2i.ZERO:
				var point: Vector2 = old + Vector2(wrap) * CELL_SIZE * amount
				point.x = BOARD_RECT.position.x + fposmod(point.x - BOARD_RECT.position.x, BOARD_RECT.size.x)
				point.y = BOARD_RECT.position.y + fposmod(point.y - BOARD_RECT.position.y, BOARD_RECT.size.y)
				positions.append(point)
			else:
				positions.append(target)
		else:
			positions.append(target)
	return positions


func visual_head_position() -> Vector2:
	# The magnet needs one point, even when the body contains hundreds of cells.
	if _drawing_geometry and not _draw_positions_cache.is_empty(): return _draw_positions_cache[0]
	if _cells.is_empty(): return Vector2.INF
	var target: Vector2 = _center(_cells[0])
	if _current != _cells or _previous.is_empty(): return target
	var old: Vector2 = _center(_previous[0])
	var wrap: Vector2i = _wrap_direction(_previous[0],_cells[0])
	if wrap == Vector2i.ZERO: return target if _is_wormhole_gap(_previous[0], _cells[0]) else old.lerp(target,_alpha)
	var point: Vector2 = old+Vector2(wrap)*CELL_SIZE*_alpha
	point.x=BOARD_RECT.position.x+fposmod(point.x-BOARD_RECT.position.x,BOARD_RECT.size.x)
	point.y=BOARD_RECT.position.y+fposmod(point.y-BOARD_RECT.position.y,BOARD_RECT.size.y)
	return point


func visual_path(alpha: float = -1.0) -> PackedVector2Array:
	## Actual grid corners prevent diagonal shortcuts between moving segments.
	if _drawing_geometry and alpha < 0.0 and _draw_path_valid: return _draw_path_cache
	var positions: PackedVector2Array = visual_positions(alpha)
	var has_history: bool = _current == _cells and not _previous.is_empty()
	var path := PackedVector2Array()
	for index in range(positions.size()):
		path.append(positions[index])
		if index + 1 < positions.size() and has_history:
			var corner: Vector2 = _center(_cells[index + 1])
			if not corner.is_equal_approx(positions[index]) and not corner.is_equal_approx(positions[index + 1]):
				path.append(corner)
	if _drawing_geometry and alpha < 0.0:
		_draw_path_cache = path
		_draw_path_valid = true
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


func _moving_ribbon(path: PackedVector2Array) -> PackedVector2Array:
	if not skin_effects_enabled or _dying or _has_portal_history() or not _burrow_depths.is_empty(): return path
	var motion := 1.0 - smoothstep(_move_interval, _move_interval + 0.14, _ability_seconds - _last_step_time)
	if motion <= 0.0: return path
	# Keep the head fixed and offset at most two reference pixels at the tail.
	var curved := path.duplicate()
	# Limit secondary motion work on exceptionally long bodies.
	var first := maxi(1, path.size() - 32)
	for i in range(first, path.size()):
		var axis := path[mini(i+1,path.size()-1)] - path[i-1]
		var weight := float(i - first + 1) / (path.size() - first)
		curved[i] += axis.normalized().orthogonal() * sin(_ability_seconds * 6.5 - i * 0.65) * weight * 1.9 * motion
	return curved


func _draw_snake() -> void:
	var positions: PackedVector2Array = visual_positions()
	if positions.is_empty():
		return
	var facing := head_angle()
	var elongation := 1.0
	if skin_effects_enabled and not _dying:
		var active_step := 1.0 - smoothstep(_move_interval, _move_interval + 0.14, _ability_seconds - _last_step_time)
		elongation += 0.075 * maxf(_sprint_strength, 1.0 - smoothstep(0.04, 0.12, _move_interval)) * active_step
		facing += angle_difference(_heading_from, _heading_to) * sin(PI * _alpha) * _alpha * 0.17
	_burrow_depths.clear()
	_burrow_profile.clear()
	if BurrowArt.has_depth(_burrow_state):
		_burrow_depths = BurrowArt.segment_depths(_burrow_state, positions.size(), _alpha)
	if skin.has("modular_source"):
		if _modular_art == null: _modular_art = ModularArt.new()
		var chunks: Array[PackedVector2Array] = [_moving_ribbon(visual_path())]
		if _has_portal_history(): chunks = portal_paths()
		var flash: float = maxf(0.0, 1.0 - _death_progress / 0.23) if _dying else 0.0
		_modular_art.draw_pose(self, chunks, skin, CELL_SIZE, facing, _burrow_depths,
			Color(Color.WHITE.lerp(Color("ffb0b7"), flash), 1.0 - smoothstep(0.28, 0.96, _death_progress) if _dying else 1.0),
			_eat_pulse, growth_scale(_cells.size() - 1), elongation)
		return
	var paths: Array[PackedVector2Array] = []
	if _has_portal_history(): paths = portal_paths()
	var path: PackedVector2Array = _moving_ribbon(rendered_path()) if paths.size() <= 1 else PackedVector2Array()
	if not _burrow_depths.is_empty():
		if paths.size() > 1:
			var sampled: Array[PackedVector2Array] = []
			for original in paths: sampled.append(BurrowArt.detailed_path(original))
			_burrow_profile = BurrowArt.depth_profile(sampled, positions, _burrow_depths)
			paths = BurrowArt.geometry_paths(paths, _burrow_profile)
		else:
			var sampled: Array[PackedVector2Array] = [BurrowArt.detailed_path(path)]
			_burrow_profile = BurrowArt.depth_profile(sampled, positions, _burrow_depths)
			var original: Array[PackedVector2Array] = [path]
			path = BurrowArt.geometry_paths(original, _burrow_profile)[0]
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
	var head_skin: Dictionary = drawn_skin if _burrow_depths.is_empty() else BurrowArt.head_skin(drawn_skin, _burrow_depths[0])
	if paths.size() > 1:
		_draw_portal_body(paths, contraction, drawn_skin, effects, shake)
		Art.draw_skin_head(self, positions[0] + shake, facing, head_skin,
			11.0 * contraction, _eat_pulse, effects, _skin_phase, elongation)
		return
	_portal_ribbon_meshes.clear()
	_ribbon_mesh = Art.build_skin_ribbon(path, 10.5 * contraction, 68.0,
		drawn_skin, growth_scale(_cells.size() - 1), digestion_effects, effects, _skin_phase, false, 0.0, -1.0, _burrow_profile)
	if _ribbon_mesh.get_surface_count() > 0:
		draw_mesh(_ribbon_mesh, null)
	var pattern_batch: MultiMesh = _active_pattern_batch()
	Art.update_skin_pattern_batch(pattern_batch, path, 10.5 * contraction, 68.0,
		skin, growth_scale(_cells.size() - 1), digestion_effects, 0.0, -1.0, false, _burrow_profile)
	if pattern_batch.visible_instance_count > 0: draw_multimesh(pattern_batch, null)
	Art.draw_skin_head(self, positions[0] + shake, facing, head_skin,
		11.0 * contraction, _eat_pulse, effects, _skin_phase, elongation)


func _draw_motion_accents() -> void:
	var points := _draw_positions_cache
	if points.size() < 2: return
	var motion := 1.0 - smoothstep(_move_interval, _move_interval + 0.14, _ability_seconds - _last_step_time)
	if motion <= 0.0: return
	var fast := maxf(_sprint_strength, 1.0 - smoothstep(0.04, 0.12, _move_interval))
	if lightning_runner and fast > 0.08:
		Ink.stamp(self, points[-1], 31.0 + fast * 12.0, Ink.VOLTAGE, _ability_seconds * 1.7, Color("ffe188", fast * motion))
	var turn := angle_difference(_heading_from, _heading_to)
	if absf(turn) > 0.2:
		var bend := sin(PI * _alpha) * motion
		var normal := Vector2.from_angle(head_angle()).orthogonal() * signf(turn)
		var at := points[0] - normal * (9.0 + bend * 3.0)
		draw_arc(at, 5.0 + bend * 4.0, normal.angle() + 2.2, normal.angle() + 4.1, 10, Color(snake_color.lightened(0.4), bend * 0.85), 1.65, true)
	var tail_axis := points[-1].direction_to(points[-2])
	if fast > 0.04 and tail_axis != Vector2.ZERO:
		Ink.wake(self, points[-1], tail_axis, 32.0 + fast * 25.0, _ability_seconds * 1.8, Color(snake_color.lightened(0.45), fast * motion))
	var count := mini(5, points.size() - 1)
	for i in count:
		var k := 1 + floori(i * (points.size() - 1.0) / count)
		var axis := points[k] - points[k-1]
		if axis.length_squared() > CELL_SIZE * CELL_SIZE * 1.1 or axis.is_zero_approx(): continue
		var wave := sin(_ability_seconds * (5.0 + fast * 4.0) - k * 0.86)
		var at := points[k].lerp(points[k-1], 0.4) + axis.normalized().orthogonal() * (3.5 + wave * 2.0)
		draw_line(at, at + axis.normalized() * (3.0 + fast * 4.0), Color(snake_color.lightened(0.65), motion * (0.21 + fast * 0.32)), 1.5, true)


func _draw_apple(center: Vector2, size_factor: float = 1.0, opacity: float = 1.0, squash := Vector2.ONE) -> void:
	if size_factor <= 0.01:
		return
	var texture := Comic.scaled_texture("collectibles/apple_red.png", roundi(CELL_SIZE))
	if texture == null:
		return
	draw_set_transform(center, -0.13 * (1.0 - size_factor), squash * size_factor)
	var half_size := float(texture.get_width()) * 0.5
	draw_texture_rect(texture, Rect2(-half_size, -half_size, half_size * 2.0, half_size * 2.0),
		false, Color(1.0, 1.0, 1.0, opacity))
	draw_set_transform(Vector2.ZERO)


func _draw_comic_powerup_effects() -> void:
	if not animate_effects or _animations_paused:
		return
	for event in _new_ability_events:
		if String(event.get("kind", "")) not in Comic.POWERUP_IDS:
			continue
		var age := float(event.get("age", 0.0))
		if age < 0.0 or age >= 0.5:
			continue
		var texture_size := roundi(CELL_SIZE * 2.0)
		var texture := Comic.resized_texture("effects/powerup_activation/frame_%02d.png" % floori(age * 12.0),
			Vector2i(texture_size, texture_size))
		if texture == null:
			continue
		var dimensions := Vector2.ONE * texture_size
		var center := Vector2(event.get("center", Vector2.ZERO))
		draw_texture_rect(texture, Rect2(center - dimensions * 0.5, dimensions), false,
			Color(1.0, 1.0, 1.0, 1.0 - age / 0.5))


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


func set_power_up_state(state: Dictionary) -> void:
	_ability_state = state.duplicate()
	queue_redraw()


func set_new_ability_state(state: Dictionary) -> void:
	_new_ability_state = state.duplicate(true)
	queue_redraw()


func set_gravity_portals(entry: Vector2i, exit: Vector2i, opacity: float) -> void:
	_gravity_portal_opacity = opacity
	_gravity_portals.clear()
	if opacity > 0.0:
		_gravity_portals.append(_center(entry))
		_gravity_portals.append(_center(exit))
	queue_redraw()


func signal_round_start() -> void:
	_round_signal_at = visual_head_position()


func play_activation_accent(id: String, cell: Vector2i) -> void:
	if not animate_effects or not ActiveArt.CAST_STYLES.has(id): return
	if _cast_accents.size() >= 4: _cast_accents.pop_front()
	_cast_accents.append({"id": id, "at": _center(cell), "born": _ability_seconds})
	queue_redraw()


func play_ability_effect(kind: String, cell: Vector2i, radius_cells: float = 0.0, extra: Dictionary = {}) -> void:
	audio_effect_requested.emit(kind)
	var event: Dictionary = extra.duplicate(true)
	if kind == "enemy_destroyed":
		var recent := 0
		for previous in _new_ability_events:
			if previous.kind == kind and previous.age < 0.30:
				recent += 1
		event.chain = mini(recent, 3)
	event.merge({"kind": kind, "center": _center(cell), "radius": radius_cells,
		"age": 0.0, "duration": 0.95 if kind == "phoenix" else 0.60}, true)
	_new_ability_events.append(event)
	while _new_ability_events.size() > ActiveArt.MAX_EVENTS: _new_ability_events.pop_front()
	queue_redraw()


func play_shield_effect(kind: String) -> void:
	if kind == "hit":
		audio_effect_requested.emit("shield")
		floor_impact(visual_head_position(), 1.0)
	_ability_events.append({"kind": kind, "age": 0.0, "duration": 0.45})
	while _ability_events.size() > 8: _ability_events.pop_front()
	queue_redraw()


func play_portal(from: Vector2i, to: Vector2i, direction: Vector2i) -> void:
	audio_effect_requested.emit("portal")
	var entry: Vector2 = _center(from) + Vector2(direction) * CELL_SIZE * 0.5
	var exit: Vector2 = _center(to) - Vector2(direction) * CELL_SIZE * 0.5
	for event in _ability_events:
		if event.kind == "portal" and event.entry == entry and event.exit == exit:
			event.age = 0.0
			return
	_ability_events.append({"kind": "portal", "entry": entry, "exit": exit,
		"direction": direction, "world": background_id, "age": 0.0, "duration": 0.5})
	while _ability_events.size() > 8: _ability_events.pop_front()
	queue_redraw()


func _wrap_direction(from: Vector2i, to: Vector2i) -> Vector2i:
	var difference: Vector2i = to - from
	if difference.y == 0 and absi(difference.x) == Layout.COLUMNS - 1:
		return Vector2i(-signi(difference.x), 0)
	if difference.x == 0 and absi(difference.y) == Layout.ROWS - 1:
		return Vector2i(0, -signi(difference.y))
	return Vector2i.ZERO


func portal_paths(alpha: float = -1.0) -> Array[PackedVector2Array]:
	if _drawing_geometry and alpha < 0.0:
		if _draw_portal_paths.is_empty():
			_draw_portal_paths = _build_portal_paths(alpha)
		return _draw_portal_paths
	return _build_portal_paths(alpha)


func _build_portal_paths(alpha: float) -> Array[PackedVector2Array]:
	for index in range(1, _cells.size()):
		if _is_wormhole_gap(_cells[index - 1], _cells[index]):
			var positions := visual_positions(alpha)
			var chunks: Array[PackedVector2Array] = []
			var start := 0
			for end in range(1, _cells.size()):
				if _is_wormhole_gap(_cells[end - 1], _cells[end]):
					chunks.append(Art.skin_path(positions.slice(start, end), skin, 9.0))
					start = end
			chunks.append(Art.skin_path(positions.slice(start), skin, 9.0))
			return chunks
	# Separate each screen-edge crossing before rounding or ribbon construction.
	var raw: PackedVector2Array = visual_path(alpha)
	var result: Array[PackedVector2Array] = []
	var current := PackedVector2Array()
	for point in raw:
		if not current.is_empty():
			var previous: Vector2 = current[-1]
			var gap: Vector2 = point - previous
			if absf(gap.x) > BOARD_RECT.size.x * 0.5 or absf(gap.y) > BOARD_RECT.size.y * 0.5:
				var end: Vector2 = previous
				var start: Vector2 = point
				if absf(gap.x) > BOARD_RECT.size.x * 0.5:
					end.x = BOARD_RECT.position.x if gap.x > 0 else BOARD_RECT.end.x
					start.x = BOARD_RECT.end.x if gap.x > 0 else BOARD_RECT.position.x
				else:
					end.y = BOARD_RECT.position.y if gap.y > 0 else BOARD_RECT.end.y
					start.y = BOARD_RECT.end.y if gap.y > 0 else BOARD_RECT.position.y
				current.append(end)
				result.append(Art.skin_path(current, skin, 9.0))
				current = PackedVector2Array([start])
		current.append(point)
	if not current.is_empty(): result.append(Art.skin_path(current, skin, 9.0))
	return result


func _has_portal_history() -> bool:
	return _draw_has_portal if _drawing_geometry else _scan_portal_history()


func _scan_portal_history() -> bool:
	for i in range(_cells.size()):
		if i + 1 < _cells.size() and _cells[i].distance_squared_to(_cells[i + 1]) > 1: return true
		if i < _previous.size() and _previous[i].distance_squared_to(_cells[i]) > 1:
			if _wrap_direction(_previous[i], _cells[i]) != Vector2i.ZERO: return true
	return false


func _is_wormhole_gap(from: Vector2i, to: Vector2i) -> bool:
	return (to - from).length_squared() > 1 and _wrap_direction(from, to) == Vector2i.ZERO


func _draw_portal_body(paths: Array[PackedVector2Array], contraction: float,
		drawn_skin: Dictionary, effects: bool, shake: Vector2) -> void:
	_portal_ribbon_meshes.clear()
	var total: float = 0.0
	for path in paths:
		for i in range(1, path.size()): total += path[i - 1].distance_to(path[i])
	# Reserve once before appending instances; resizing mid-batch loses transforms.
	var capacity: int = ceili(total / 12.0) + paths.size() * 2
	var pattern_batch: MultiMesh = _active_pattern_batch()
	if pattern_batch.instance_count < capacity: pattern_batch.instance_count = capacity
	var distance: float = 0.0
	var first: bool = true
	for original in paths:
		var path: PackedVector2Array = original.duplicate()
		for i in range(path.size()): path[i] += shake
		var mesh: ArrayMesh = Art.build_skin_ribbon(path, 10.5 * contraction, 68.0, drawn_skin,
			growth_scale(_cells.size() - 1), digestion_effects, effects, _skin_phase, false, distance, total, _burrow_profile)
		_portal_ribbon_meshes.append(mesh)
		if mesh.get_surface_count() > 0: draw_mesh(mesh, null)
		Art.update_skin_pattern_batch(pattern_batch, path, 10.5 * contraction, 68.0, skin,
			growth_scale(_cells.size() - 1), digestion_effects, distance, total, not first, _burrow_profile)
		first = false
		for i in range(1, path.size()): distance += path[i - 1].distance_to(path[i])
	if pattern_batch.visible_instance_count > 0: draw_multimesh(pattern_batch, null)


func _active_pattern_batch() -> MultiMesh:
	if _burrow_profile.is_empty(): return _pattern_batch
	_burrow_pattern_batch.mesh = _pattern_mesh
	return _burrow_pattern_batch
