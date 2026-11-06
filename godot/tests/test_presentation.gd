extends RefCounted
## Headless geometry/effect tests. These do not replace visible human play tests.

const View = preload("res://scripts/presentation/board_view.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_passed = 0
	_failures.clear()
	for case_name in [
		"test_interpolation_endpoints_and_clamp",
		"test_each_segment_stays_on_its_grid_edge",
		"test_corner_path_has_no_diagonal_shortcuts",
		"test_consecutive_steps_share_visual_endpoints",
		"test_head_rotation_uses_short_quarter_turn",
		"test_head_rotation_is_smooth_and_bounded",
		"test_grown_tail_starts_at_old_tail",
		"test_growth_scale_appears_softly_and_expires",
		"test_food_ghost_marks_eaten_cell",
		"test_repeated_eating_keeps_effects_bounded",
		"test_particles_expire_and_stay_bounded",
		"test_effects_do_not_change_rules_or_points",
		"test_pause_freezes_interpolation_and_all_effects",
		"test_animate_effects_also_pauses_native_tween",
		"test_death_finishes_once_and_stops_motion",
		"test_death_duration_is_adjustable",
		"test_death_tween_pauses_and_resumes",
		"test_reset_cancels_pending_death_signal",
		"test_restart_clears_every_visual_state",
		"test_skins_share_chosen_color_and_distinct_patterns",
		"test_all_backgrounds_are_distinct_and_cached",
		"test_unknown_appearance_falls_back_safely",
		"test_appearance_never_changes_game_rules",
		"test_full_board_geometry_remains_bounded",
		"test_rounded_path_preserves_endpoints_and_smooths_corners",
		"test_tail_tapers_smoothly_to_a_point",
		"test_ribbon_has_one_connected_triangle_surface",
		"test_digestion_wave_is_bounded_and_purely_visual",
		"test_gameplay_motifs_reuse_a_bounded_native_batch",
	]:
		_case_name = case_name
		var previous_count: int = _failures.size()
		await call(case_name)
		if _failures.size() == previous_count:
			_passed += 1
		# Bound tweens of freed fixtures are discarded on the following frame.
		await _tree.process_frame
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_case_name, detail])


func _rules():
	var rules = Rules.new(Layout.COLUMNS, Layout.ROWS, 127)
	rules.start_round()
	rules.food = Vector2i.ZERO
	return rules


func _view(rules):
	var view = View.new()
	_tree.root.add_child(view)
	view.set_process(false) # Tick manual particles deterministically; tweens stay native.
	view.reset_visuals(rules)
	return view


func _step(view, rules) -> void:
	var previous: Array[Vector2i] = rules.snake.cells.duplicate()
	rules.step()
	view.advance_step(previous, rules)


func _eat(view, rules) -> void:
	rules.food = rules.snake.head + rules.snake.direction
	view.present(rules, 1.0)
	_step(view, rules)


func _center(cell: Vector2i) -> Vector2:
	return View.BOARD_RECT.position + (Vector2(cell) + Vector2.ONE * 0.5) * Layout.CELL_SIZE


func test_interpolation_endpoints_and_clamp() -> void:
	var rules = _rules()
	var view = _view(rules)
	var old: Array[Vector2i] = rules.snake.cells.duplicate()
	_step(view, rules)
	for index in range(old.size()):
		_expect(view.visual_positions(0.0)[index] == _center(old[index]), "Alpha zero must match the old cell.")
		_expect(view.visual_positions(1.0)[index] == _center(rules.snake.cells[index]), "Alpha one must match the new cell.")
	_expect(view.visual_positions(-4.0) == view.visual_positions(), "Negative alpha requests the current presentation.")
	_expect(view.visual_positions(4.0) == view.visual_positions(1.0), "Explicit alpha must clamp at one.")
	view.free()


func test_each_segment_stays_on_its_grid_edge() -> void:
	var rules = _rules()
	var view = _view(rules)
	for direction in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		rules.request_turn(direction)
		_step(view, rules)
		var start: PackedVector2Array = view.visual_positions(0.0)
		var finish: PackedVector2Array = view.visual_positions(1.0)
		for fraction in [0.125, 0.33, 0.5, 0.875]:
			var positions: PackedVector2Array = view.visual_positions(fraction)
			for index in range(positions.size()):
				_expect(positions[index].is_equal_approx(start[index].lerp(finish[index], fraction)), "Every position must interpolate its own grid edge.")
				var edge: Vector2 = finish[index] - start[index]
				_expect(is_zero_approx(edge.x) or is_zero_approx(edge.y), "A segment must not move diagonally.")
	view.free()


func test_corner_path_has_no_diagonal_shortcuts() -> void:
	var rules = _rules()
	var view = _view(rules)
	rules.request_turn(Vector2i.UP)
	_step(view, rules)
	for fraction in [0.0, 0.1, 0.5, 0.9, 1.0]:
		var path: PackedVector2Array = view.visual_path(fraction)
		for index in range(path.size() - 1):
			var edge: Vector2 = path[index + 1] - path[index]
			_expect(is_zero_approx(edge.x) or is_zero_approx(edge.y), "The continuous centreline must include the real grid corner.")
			_expect(edge.length() <= Layout.CELL_SIZE + 0.001, "Connected sections must be at most one cell long.")
	var midpoint: PackedVector2Array = view.visual_path(0.5)
	_expect(midpoint.has(_center(Vector2i(Layout.COLUMNS / 2, Layout.ROWS / 2))), "A turn must explicitly retain the old head corner.")
	view.free()


func test_consecutive_steps_share_visual_endpoints() -> void:
	var rules = _rules()
	var view = _view(rules)
	_step(view, rules)
	var endpoint: PackedVector2Array = view.visual_positions(1.0)
	rules.request_turn(Vector2i.UP)
	_step(view, rules)
	_expect(endpoint == view.visual_positions(0.0), "Next movement must begin exactly at the preceding endpoint.")
	endpoint = view.visual_positions(1.0)
	_eat(view, rules)
	var new_start: PackedVector2Array = view.visual_positions(0.0)
	for index in range(endpoint.size()):
		_expect(new_start[index] == endpoint[index], "Eating must keep all existing segments continuous.")
	view.free()


func test_head_rotation_uses_short_quarter_turn() -> void:
	var rules = _rules()
	rules.snake.cells.assign([Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8)])
	rules.snake.direction = Vector2i.LEFT
	var view = _view(rules)
	rules.request_turn(Vector2i.UP)
	_step(view, rules)
	var difference: float = wrapf(view.head_angle(0.5) - view.head_angle(0.0), -PI, PI)
	_expect(is_equal_approx(difference, PI / 4.0), "A left-to-up turn must rotate 90 degrees through its short path.")
	view.free()


func test_head_rotation_is_smooth_and_bounded() -> void:
	var rules = _rules()
	var view = _view(rules)
	rules.request_turn(Vector2i.UP)
	_step(view, rules)
	var previous: float = view.head_angle(0.0)
	for index in range(1, 101):
		var angle: float = view.head_angle(float(index) / 100.0)
		_expect(absf(angle - previous) < 0.04, "Small time increments must not jump head orientation.")
		_expect(angle <= 0.001 and angle >= -PI / 2.0 - 0.001, "Rotation must remain inside its quarter-turn.")
		previous = angle
	view.free()


func test_grown_tail_starts_at_old_tail() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	var start: PackedVector2Array = view.visual_positions(0.0)
	var finish: PackedVector2Array = view.visual_positions(1.0)
	_expect(start.size() == 4 and start[-1] == start[-2], "The added tail must begin overlapped with the old tail.")
	_expect(is_equal_approx(finish[-1].distance_to(finish[-2]), Layout.CELL_SIZE), "At the step end the new tail is exactly one cell behind.")
	view.free()


func test_growth_scale_appears_softly_and_expires() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	var initial: float = view.growth_scale(3)
	view._process(0.09)
	var halfway: float = view.growth_scale(3)
	_expect(initial > 0.0 and initial < halfway and halfway < 1.0, "A new segment must scale smoothly from small to full size.")
	view._process(0.1)
	_expect(view.growth_effects.is_empty() and is_equal_approx(view.growth_scale(3), 1.0), "The finite growth effect must finish and release its state.")
	view.free()


func test_food_ghost_marks_eaten_cell() -> void:
	var rules = _rules()
	var view = _view(rules)
	var expected: Vector2 = _center(rules.snake.head + rules.snake.direction)
	_eat(view, rules)
	_expect(view.food_ghosts.size() == 1 and view.food_ghosts[0]["center"] == expected, "Food ghost must use the eaten position, not the next random food.")
	_expect(view.particles.size() == 12, "Eating must emit one bounded particle burst.")
	view._process(0.2)
	_expect(view.food_ghosts.is_empty(), "The old food must disappear after its brief fade.")
	# The visual cache must not determine which cell was actually eaten.
	rules.start_round()
	rules.food = Vector2i.ZERO
	view.reset_visuals(rules)
	rules.food = rules.snake.head + rules.snake.direction
	var authoritative_cell: Vector2i = rules.food
	_step(view, rules)
	_expect(view.food_ghosts[0]["center"] == _center(authoritative_cell), "A changed food snapshot must still animate the actual new head/eaten cell.")
	_expect(view.particles[0]["position"] == _center(authoritative_cell), "Particles must use the authoritative eaten cell instead of a stale visual cache.")
	view.free()


func test_repeated_eating_keeps_effects_bounded() -> void:
	var rules = _rules()
	var view = _view(rules)
	var pulses: Array[Tween] = []
	for _index in range(10):
		_eat(view, rules)
		pulses.append(view._eat_tween)
	_expect(rules.score == 10 and rules.snake.cells.size() == 13, "Rapid eating must preserve the immediate logical score and length.")
	_expect(view.food_ghosts.size() <= 4 and view.growth_effects.size() <= 4 and view.digestion_effects.size() <= 4 and view.particles.size() <= 80, "Every repeated-effect collection must have an explicit cap.")
	var active_tweens: int = 0
	for tween in pulses:
		if tween.is_valid():
			active_tweens += 1
	_expect(active_tweens == 1 and view._eat_tween.is_valid(), "Repeated eating must kill its own older pulses and retain exactly one live pulse tween.")
	view._process(0.7)
	_expect(view.food_ghosts.is_empty() and view.growth_effects.is_empty() and view.digestion_effects.is_empty() and view.particles.is_empty(), "Short effects must expire after rapid successive meals.")
	view.free()


func test_particles_expire_and_stay_bounded() -> void:
	var rules = _rules()
	var view = _view(rules)
	for _index in range(100):
		view._emit_sparks(Vector2(200, 200))
	_expect(view.particles.size() == 80, "Repeated emission must cap allocation at 80 particles.")
	view._process(0.7)
	_expect(view.particles.is_empty(), "All particles must expire in less than 0.7 seconds.")
	view.free()


func test_effects_do_not_change_rules_or_points() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	var cells: Array = rules.snake.cells.duplicate()
	var food: Vector2i = rules.food
	for _index in range(100):
		view.present(rules, 0.8)
		view._process(0.01)
	_expect(rules.snake.cells == cells and rules.food == food and rules.score == 1, "Pure visual animation must not move cells, respawn food or grant points.")
	view.free()


func test_pause_freezes_interpolation_and_all_effects() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	view.present(rules, 0.37)
	await _tree.process_frame
	view.set_animations_paused(true)
	var positions: PackedVector2Array = view.visual_positions()
	var particle_state: Array = view.particles.duplicate(true)
	var ghost_state: Array = view.food_ghosts.duplicate(true)
	var growth_state: Array = view.growth_effects.duplicate(true)
	var digestion_state: Array = view.digestion_effects.duplicate(true)
	var pulse: float = view._eat_pulse
	view.present(rules, 0.98)
	view._process(10.0)
	await _tree.create_timer(0.04).timeout
	_expect(view.visual_positions() == positions and view.particles == particle_state, "Pause must freeze the exact interpolated position and particles.")
	_expect(view.food_ghosts == ghost_state and view.growth_effects == growth_state and is_equal_approx(view._eat_pulse, pulse), "Pause must freeze ghosts, growth and the native pulse tween.")
	_expect(view.digestion_effects == digestion_state, "Pause must also freeze the travelling digestion wave.")
	view.set_animations_paused(false)
	view._process(0.01)
	_expect(view.particles != particle_state, "Effects must advance again after resume.")
	view.free()


func test_animate_effects_also_pauses_native_tween() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	view.animate_effects = false
	var pulse: float = view._eat_pulse
	await _tree.create_timer(0.04).timeout
	_expect(is_equal_approx(view._eat_pulse, pulse), "Disabling effects must pause native tweens as well as particles.")
	view.animate_effects = true
	await _tree.create_timer(0.04).timeout
	_expect(view._eat_pulse > pulse, "Re-enabling effects must resume its native pulse.")
	view.free()


func test_death_finishes_once_and_stops_motion() -> void:
	var rules = _rules()
	var view = _view(rules)
	_step(view, rules)
	view.present(rules, 0.5)
	var completions: Array[int] = [0]
	view.death_finished.connect(func() -> void: completions[0] += 1)
	view.start_death(0.05)
	var tween: Tween = view._death_tween
	var positions: PackedVector2Array = view.visual_positions()
	view.start_death(1.0)
	view.present(rules, 0.0)
	_expect(view._death_tween == tween and view.visual_positions() == positions, "Repeated death events and interpolation must not restart or move a dying snake.")
	await _tree.create_timer(0.09).timeout
	_expect(completions[0] == 1 and not view.is_dying(), "One collision animation must emit exactly one completion.")
	_expect(is_equal_approx(view._death_progress, 1.0) and view.self_modulate.a < 0.2, "Completed death must fade the snake.")
	view.start_death(0.01)
	await _tree.create_timer(0.03).timeout
	_expect(completions[0] == 1, "A completed round must not replay its death animation.")
	view.free()


func test_death_duration_is_adjustable() -> void:
	var rules = _rules()
	var view = _view(rules)
	view.start_death(0.16)
	await _tree.create_timer(0.04).timeout
	_expect(view.is_dying() and view._death_progress < 1.0, "The configurable death interval must not finish immediately.")
	await _tree.create_timer(0.18).timeout
	_expect(not view.is_dying(), "The configured finite interval must complete.")
	view.free()


func test_death_tween_pauses_and_resumes() -> void:
	var rules = _rules()
	var view = _view(rules)
	view.start_death(0.04)
	view.set_animations_paused(true)
	await _tree.create_timer(0.07).timeout
	_expect(view.is_dying() and is_zero_approx(view._death_progress), "A paused death tween must remain at exactly its existing progress.")
	view.set_animations_paused(false)
	await _tree.create_timer(0.07).timeout
	_expect(not view.is_dying(), "Resuming must let the paused death tween complete.")
	view.free()


func test_reset_cancels_pending_death_signal() -> void:
	var rules = _rules()
	var view = _view(rules)
	var completions: Array[int] = [0]
	view.death_finished.connect(func() -> void: completions[0] += 1)
	view.start_death(0.04)
	view.reset_visuals(rules)
	await _tree.create_timer(0.08).timeout
	_expect(completions[0] == 0 and not view.is_dying(), "Reset must kill pending death completion instead of opening a stale menu.")
	_expect(is_zero_approx(view._death_progress) and view.self_modulate == Color.WHITE, "Reset must restore opacity and death progress.")
	view.free()


func test_restart_clears_every_visual_state() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	view.start_death(0.2)
	view.set_animations_paused(true)
	rules.start_round()
	view.reset_visuals(rules)
	_expect(view.particles.is_empty() and view.food_ghosts.is_empty() and view.growth_effects.is_empty() and view.digestion_effects.is_empty(), "Restart must clear every bounded visual collection.")
	_expect(view._eat_tween == null and view._death_tween == null and is_zero_approx(view._eat_pulse), "Restart must kill both native tweens and their pulse state.")
	_expect(view.visual_positions(0.0) == view.visual_positions(1.0), "A reset round must not retain interpolation from its predecessor.")
	view.free()


func test_skins_share_chosen_color_and_distinct_patterns() -> void:
	var rules = _rules()
	var view = _view(rules)
	var patterns: Array = []
	var chosen := Color("d73543")
	for identifier in Catalog.LEGACY_SKIN_IDS:
		view.set_appearance(identifier, "classic", chosen)
		_expect(view.skin_id == identifier and view.snake_color == chosen and view.skin["head"] == chosen
			and view.skin["body"] == chosen and view.skin["tail"] == chosen,
			"Every skin must use the same chosen flat colour for head, body and tail.")
		patterns.append(view.skin["pattern"])
	var unique: Dictionary = {}
	for pattern in patterns:
		unique[pattern] = true
	_expect(unique.size() == 5 and patterns[0] == "plain", "All five skins must provide distinct motifs; classic must remain unpatterned.")
	view.free()


func test_all_backgrounds_are_distinct_and_cached() -> void:
	var rules = _rules()
	var view = _view(rules)
	var backdrop_id: int = view._backdrop.get_instance_id()
	var patterns: Array = []
	for identifier in Catalog.BACKGROUND_IDS:
		view.set_appearance("classic", identifier)
		_expect(view.background_id == identifier and view._backdrop.design_id == identifier, "Selected background must reach the separate backdrop node.")
		patterns.append(view._backdrop.palette["pattern"])
	var unique: Dictionary = {}
	for pattern in patterns:
		unique[pattern] = true
	_expect(unique.size() == 6, "All six worlds must have distinct theme metadata.")
	_expect(view._backdrop.get_instance_id() == backdrop_id and view.get_child_count() == 1, "Changing designs must reuse the same cached background node.")
	view.free()


func test_unknown_appearance_falls_back_safely() -> void:
	var rules = _rules()
	var view = _view(rules)
	view.set_appearance("deleted_skin", "unknown_background")
	_expect(view.skin_id == "classic" and view.background_id == "classic", "Unknown IDs must safely fall back to classic.")
	view.free()


func test_appearance_never_changes_game_rules() -> void:
	var rules = _rules()
	var view = _view(rules)
	var cells: Array = rules.snake.cells.duplicate()
	var food: Vector2i = rules.food
	for skin in Catalog.SKIN_IDS:
		for background in Catalog.BACKGROUND_IDS:
			view.set_appearance(skin, background)
			view.present(rules, 0.6)
	_expect(rules.snake.cells == cells and rules.food == food and rules.score == 0 and rules.phase == Rules.Phase.RUNNING, "Every skin and background combination must leave position, food, score and rule phase untouched.")
	view.free()


func test_rounded_path_preserves_endpoints_and_smooths_corners() -> void:
	var raw := PackedVector2Array([Vector2(100, 100), Vector2(100, 128), Vector2(128, 128), Vector2(156, 128)])
	var rounded: PackedVector2Array = Art.rounded_path(raw)
	_expect(rounded[0] == raw[0] and rounded[-1] == raw[-1], "Smoothing must preserve exact head and tail endpoints.")
	_expect(not rounded.has(Vector2(100, 128)), "The render path must replace a hard corner with a small Bezier bend.")
	for point in rounded:
		_expect(point.x >= 100.0 and point.x <= 156.0 and point.y >= 100.0 and point.y <= 128.0,
			"Rounded geometry must stay within its original corner cell bounds.")
	var duplicates := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2(28, 0), Vector2(56, 0)])
	_expect(Art.rounded_path(duplicates).size() == 2, "Straight grid anchors and duplicates must not create unnecessary mesh vertices.")


func test_tail_tapers_smoothly_to_a_point() -> void:
	var previous: float = 11.0
	for index in range(101):
		var distance: float = float(index) * 3.0
		var radius: float = Art.radius_at(distance, 300.0, 10.5, 68.0)
		_expect(radius <= previous + 0.0001 and radius >= 0.0, "The last two to three cells must taper continuously, without widening again.")
		previous = radius
	_expect(is_zero_approx(Art.radius_at(300.0, 300.0, 10.5, 68.0)), "The tail must end in a point.")
	_expect(is_equal_approx(Art.radius_at(100.0, 300.0, 10.5, 68.0), 10.5), "The main body must keep its full constant width.")
	_expect(Art.radius_at(280.0, 300.0, 10.5, 68.0) < Art.radius_at(240.0, 300.0, 10.5, 68.0), "The tail silhouette must visibly narrow toward its tip.")


func test_ribbon_has_one_connected_triangle_surface() -> void:
	var path: PackedVector2Array = Art.rounded_path(PackedVector2Array([
		Vector2(200, 200), Vector2(200, 256), Vector2(300, 256)]))
	var fill := Color("d73543")
	var mesh: ArrayMesh = Art.build_ribbon(path, 10.5, 68.0, fill, "plain")
	_expect(mesh.get_surface_count() == 1 and mesh.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLES,
		"A snake body must be one triangle ribbon rather than separate segment stamps.")
	var arrays: Array = mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var opaque_fill: int = 0
	var outline: Color = Art.outline_color(fill)
	var colors_are_flat: bool = true
	for color in colors:
		if color.is_equal_approx(fill):
			opaque_fill += 1
		# ArrayMesh stores colours with 8-bit precision; allow that quantisation.
		var opaque := Color(color, 1.0)
		var outline_error: float = absf(opaque.r - outline.r) + absf(opaque.g - outline.g) + absf(opaque.b - outline.b)
		if not opaque.is_equal_approx(fill) and outline_error > 0.012:
			colors_are_flat = false
	_expect(colors_are_flat, "Unpatterned colour must stay flat, apart from its thin matte boundary.")
	_expect(opaque_fill > 10 and arrays[Mesh.ARRAY_INDEX].size() > 30, "The shared ribbon must contain connected coloured body triangles.")
	var floral: ArrayMesh = Art.build_ribbon(path, 10.5, 68.0, fill, "botanical")
	var floral_arrays: Array = floral.surface_get_arrays(0)
	var has_white: bool = false
	for color in floral_arrays[Mesh.ARRAY_COLOR]:
		if color == Color.WHITE:
			has_white = true
	_expect(has_white and floral_arrays[Mesh.ARRAY_VERTEX].size() > arrays[Mesh.ARRAY_VERTEX].size(),
		"The botanical skin must add actual white leaf and vine geometry.")


func test_digestion_wave_is_bounded_and_purely_visual() -> void:
	var rules = _rules()
	var view = _view(rules)
	_eat(view, rules)
	var cells: Array = rules.snake.cells.duplicate()
	view._process(0.15)
	var bulged: float = Art.radius_at(35.0, 200.0, 10.5, 68.0, 1.0, view.digestion_effects)
	_expect(bulged > 10.5 and bulged < 12.5, "Eating must produce a subtle bounded travelling width pulse.")
	var simultaneous: Array = [{"age": 0.275}, {"age": 0.275}, {"age": 0.275}, {"age": 0.275}]
	_expect(Art.radius_at(90.0, 200.0, 10.5, 68.0, 1.0, simultaneous) <= 12.601,
		"Overlapping digestion pulses must stay within a small fixed visual width bound.")
	_expect(rules.snake.cells == cells and rules.score == 1, "The visible food pulse must never change cells or score.")
	view._process(0.5)
	_expect(view.digestion_effects.is_empty(), "The short digestion wave must release its effect state.")
	view.free()


func test_gameplay_motifs_reuse_a_bounded_native_batch() -> void:
	var rules = _rules()
	var view = _view(rules)
	view.set_appearance("floral", "classic", Color("d73543"))
	var source_mesh: ArrayMesh = view._pattern_mesh
	var path: PackedVector2Array = Art.rounded_path(PackedVector2Array([
		Vector2(100, 100), Vector2(100, 200), Vector2(500, 200)]))
	for iteration in range(20):
		Art.update_pattern_batch(view._pattern_batch, path, 10.5, 68.0, "botanical")
	_expect(view._pattern_batch.mesh == source_mesh and source_mesh.surface_get_array_len(0) < 40,
		"Gameplay must reuse one small motif mesh instead of rebuilding every leaf each frame.")
	_expect(view._pattern_batch.visible_instance_count > 5 and view._pattern_batch.visible_instance_count <= 600,
		"The native pattern instance count must remain bounded.")
	Art.update_pattern_batch(view._pattern_batch, path, 10.5, 68.0, "plain")
	_expect(view._pattern_batch.visible_instance_count == 0, "The default solid skin must draw no motif instances.")
	view.set_appearance("classic", "paper", Color.WHITE)
	_expect(view._pattern_batch.mesh == source_mesh and view._pattern_batch.visible_instance_count == 0,
		"Switching from motifs to solid must retain a valid mesh for previously recorded native canvas commands.")
	view.free()


func test_full_board_geometry_remains_bounded() -> void:
	var rules = _rules()
	rules.snake.cells.clear()
	for row in range(Layout.ROWS):
		for index in range(Layout.COLUMNS):
			rules.snake.cells.append(Vector2i(index if row % 2 == 0 else Layout.COLUMNS - 1 - index, row))
	rules.food = Vector2i(-1, -1)
	var view = _view(rules)
	var cells: Array = rules.snake.cells.duplicate()
	for _iteration in range(30):
		var positions: PackedVector2Array = view.visual_positions(0.5)
		var path: PackedVector2Array = view.visual_path(0.5)
		var capacity: int = Layout.COLUMNS * Layout.ROWS
		_expect(positions.size() == capacity and path.size() <= capacity * 2 - 1, "Full-board geometry must stay linear in snake length.")
	_expect(view.get_child_count() == 1 and view.particles.is_empty() and rules.snake.cells == cells, "A long snake must not create segment nodes, particles or change rules.")
	view.free()
