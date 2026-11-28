extends RefCounted
## Extrem UI and artwork consume the same authoritative footprints and clocks.
const Menus = preload("res://scripts/ui/snake_menus.gd")
const View = preload("res://scripts/presentation/enemy_view.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const PowerUps = preload("res://scripts/powerups/power_up_manager.gd")
const Worlds = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Motion = preload("res://scripts/presentation/enemy_motion.gd")
const AnimationArt = preload("res://scripts/presentation/enemy_animation_art.gd")

class SparkPainter extends RefCounted:
	var polygons: Array[PackedVector2Array] = []
	func draw_primitive(points: PackedVector2Array, colors: PackedColorArray, _uv: PackedVector2Array) -> void:
		polygons.append(points)
		assert(colors.size() == 1)
var _tree: SceneTree
var _passed := 0
var _failures: Array[String] = []
var _case: String
var _actions: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_settings_keeps_old_choices_and_adds_extreme", "test_sandbox_difficulty_and_saved_apples_intentions", "test_sandbox_start_length_preview", "test_regular_hud_in_three_formats_and_both_bosses", "test_old_hud_and_layout_unchanged", "test_actual_enlarged_bodies_match_presentation_in_six_worlds", "test_extreme_chaser_turns_keep_rigid_dimensions", "test_extreme_boss_geometry_consumes_extra_segment_and_core_column", "test_large_summons_have_body_art_without_motion_warnings", "test_projectile_motion_uses_actual_difficulty_clock", "test_invisible_final_lifecycle_sparks_cannot_submit_degenerate_polygons"]:
		_case = method
		var before := _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}

func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Extrem presentation / %s: %s" % [_case, detail])

func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func _dispose(node: Node) -> void:
	node.queue_free()
	await _settle()

func _menu(screen: String, data: Dictionary):
	var menus = Menus.new()
	menus.size = Vector2(736, 720)
	_tree.root.add_child(menus)
	menus.show_screen(screen, data)
	menus.action_requested.connect(func(action: String) -> void: _actions.append(action))
	await _settle()
	return menus

func _sandbox() -> Dictionary:
	return {"active": true, "difficulty": "extreme", "saved_apple_test_balance": -1,
		"extra_start_segments": 0, "rounds": [], "powerups": [], "round_number": 3}

func test_settings_keeps_old_choices_and_adds_extreme() -> void:
	var menus = await _menu("settings", {"difficulty": "extreme"})
	for entry in [["easy", "Einfach", "180"], ["normal", "Normal", "120"], ["hard", "Schwer", "75"], ["extreme", "Extrem", "70"]]:
		var button: Button = menus.action_buttons[entry[0]]
		_expect(button.tooltip_text.contains(entry[1]) and button.tooltip_text.contains(entry[2]), "existing label and interval, plus Extrem")
		for child in button.get_children():
			if child is Label:
				_expect(Rect2(Vector2.ZERO, button.size).encloses(child.get_rect()), "all four difficulty texts fit their buttons")
	_actions.clear()
	menus.action_buttons.extreme.pressed.emit()
	_expect(_actions == ["extreme"], "Extrem uses a distinct controller intention")
	await _dispose(menus)

func test_sandbox_difficulty_and_saved_apples_intentions() -> void:
	var menus = await _menu("sandbox_menu", {"mode": "sandbox", "sandbox": _sandbox()})
	var view = menus.sandbox_view
	_expect(view._difficulty.item_count == 4 and view._difficulty.selected == 3, "all difficulties selectable and Extrem selected")
	_actions.clear()
	view._difficulty.item_selected.emit(3)
	view._saved_balance.value = 50
	view.action_buttons["sandbox:saved_apples_apply"].pressed.emit()
	view.action_buttons["sandbox:saved_apples_clear"].pressed.emit()
	_expect(_actions == ["sandbox:difficulty:extreme", "sandbox:saved_apples:50", "sandbox:saved_apples_clear"], "difficulty, separate balance, and unset have exact intentions")
	_expect(view.data.saved_apple_test_balance == -1, "view does not mutate the model or finite test balance")
	await _dispose(menus)

func test_sandbox_start_length_preview() -> void:
	var data := _sandbox()
	var menus = await _menu("sandbox_menu", {"mode": "sandbox", "sandbox": data})
	var view = menus.sandbox_view
	_expect(view._length_preview.text.contains("Kein Testwert"), "unset means no extra segments despite infinite wallet")
	for balance in [0, 10, 25, 50, 1000000]:
		data.saved_apple_test_balance = balance
		data.extra_start_segments = mini(balance, 477)
		menus.update_sandbox_context({"sandbox": data})
		_expect(view._length_preview.text.contains("+%d Körpersegmente" % mini(balance, 477)), "next-start preview has no obsolete 30 limit")
	await _dispose(menus)

func _hud_data(number: int) -> Dictionary:
	return {"mode": "roguelike", "difficulty": "extreme", "round_number": number,
		"remaining_seconds": 19.2, "time_text": "00:20", "balance": 50}

func test_regular_hud_in_three_formats_and_both_bosses() -> void:
	for dimensions in [Vector2i(640, 576), Vector2i(1280, 720), Vector2i(2560, 1080)]:
		for number in [1, 10, 20]:
			var geometry: Dictionary = Layout.responsive_geometry(dimensions, number in [10, 20], true)
			var menus = await _menu("playing", _hud_data(number))
			menus.set_viewport_layout(geometry.canvas, geometry.board)
			_expect(menus.find_child("ExtremeBonusPanel", true, false) == null and menus._round_hud_labels.time.text == "00:20", "all formats and both bosses use ordinary timer, no bonus strip")
			await _dispose(menus)

func test_old_hud_and_layout_unchanged() -> void:
	var data := _hud_data(1)
	data.difficulty = "hard"
	data.time_text = "00:42"
	var menus = await _menu("playing", data)
	_expect(menus._round_hud_labels.time.text == "00:42", "hard retains ordinary timer")
	var hard_board: Rect2 = menus._board_rect
	data.difficulty = "extreme"
	menus.update_round_hud(data)
	_expect(menus._board_rect == hard_board, "Extrem no longer reserves extra bonus HUD space")
	await _dispose(menus)

func _director(number: int, difficulty: String = "extreme"):
	var rules = Rules.new(Layout.COLUMNS, Layout.ROWS, 710 + number)
	rules.start_round()
	var director = Director.new(710 + number)
	director.set_difficulty(difficulty)
	director.start_round(number, rules)
	return director

func _actors(view) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for region in view.geometry_snapshot():
		if region.kind == "actor": result.append(region)
	return result

func _state(number: int) -> Dictionary:
	var director = _director(number)
	if number not in [10, 20]: director.enemy.phase = "active"
	return director.enemy.snapshot()

func test_actual_enlarged_bodies_match_presentation_in_six_worlds() -> void:
	for number in [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19]:
		var state: Dictionary = _state(number)
		var before := state.duplicate(true)
		for world in Worlds.BACKGROUND_IDS:
			var view = View.new()
			view.present(state, world)
			_expect(not _actors(view).is_empty(), "actual round body is visible in " + world)
			for region in _actors(view):
				_expect((region.body_cells as Array).size() == (state.body_cells as Array).size(), "render uses complete actual body of round %d" % number)
				_expect(Layout.BOARD_RECT.encloses(region.body_rect), "enlarged body stays on the board")
				var pose: Dictionary = view.animated_actor_geometry(region)
				_expect(Layout.BOARD_RECT.grow(0.01).encloses(pose.rect), "full actual artwork remains inside board in " + world)
				if state.enemy_id in view.ComicAssets.IDS:
					var sprite: Sprite2D = view._comic_sprites[region.visual_key]
					var ref: Vector2 = view.ComicAssets.display_size(state.enemy_id)
					var src := sprite.texture.get_size()
					var base := minf(ref.x / src.x, ref.y / src.y)
					var factor := sqrt(region.body_rect.get_area() / (ref.x * ref.y))
					_expect(sprite.scale.x / base >= factor * 0.95 and sprite.scale.x / base <= factor * 1.01
						and is_equal_approx(sprite.scale.x, sprite.scale.y), "PNG follows the occupied area uniformly")
					var bounds := sprite.transform * sprite.get_rect()
					_expect(Layout.BOARD_RECT.grow(0.01).encloses(bounds), "visible PNG lies on board")
			view.free()
		_expect(state == before, "rendering never mutates authoritative collisions or clocks")

func test_extreme_chaser_turns_keep_rigid_dimensions() -> void:
	var state: Dictionary = _state(3)
	state.phase = "active"
	state.cell = Vector2i(8, 8)
	state.heading = Vector2i.RIGHT
	state.body_cells = []
	for y in range(3):
		for x in range(3): state.body_cells.append(state.cell + Vector2i(x, y))
	var view = View.new()
	view.present(state, "classic")
	var scale: float = view.animated_actor_geometry(_actors(view)[0]).scale
	for heading in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
		state.heading = heading
		state.body_cells = []
		var size := Vector2i(3, 3)
		for y in range(size.y):
			for x in range(size.x): state.body_cells.append(state.cell + Vector2i(x, y))
		view.present(state, "classic")
		for _sample in range(9):
			var region: Dictionary = _actors(view)[0]
			var pose: Dictionary = view.animated_actor_geometry(region)
			_expect(is_equal_approx(pose.scale, scale) and region.local_body_bounds == View.COMPACT_CHASER_BOUNDS, "5x2 authored hull turns rigidly without shrinking")
			view._process(Motion.TURN_SECONDS / 8.0)
	view.free()

func test_extreme_boss_geometry_consumes_extra_segment_and_core_column() -> void:
	for number in [10, 20]:
		var state: Dictionary = _state(number)
		for world in Worlds.BACKGROUND_IDS:
			var view = View.new()
			view.present(state, world)
			var actors := _actors(view)
			if number == 10:
				_expect(actors.size() == 8, "all eight worm segments are rendered")
				for region in actors:
					var footprint: Vector2i = state.body_size
					_expect(region.body_cells.size() == footprint.x * footprint.y and region.body_rect.size == Vector2(footprint) * Layout.CELL_SIZE, "worm artwork uses the model segment size")
			else:
				_expect(actors.size() == 4, "hydra still has one core and three heads")
				for region in actors:
					var footprint: Vector2i = state.core_size if region.role == "core" else state.head_size
					_expect(region.body_cells.size() == footprint.x * footprint.y and region.body_rect.size == Vector2(footprint) * Layout.CELL_SIZE, "Hydra artwork uses the model part size")
			view.free()

func test_large_summons_have_body_art_without_motion_warnings() -> void:
	var cells := [Vector2i(8, 8), Vector2i(9, 8)]
	var next := [Vector2i(8, 9), Vector2i(9, 9)]
	var state := {"enemy_id": "summoner", "phase": "active", "cell": Vector2i(3, 3), "extreme": true,
		"body_cells": [Vector2i(3, 3), Vector2i(4, 3)], "body_lethal": true,
		"danger_cells": cells.duplicate(), "warning_cells": next.duplicate(),
		"creatures": [{"id": 1, "phase": "active", "cell": cells[0], "next_cell": next[0], "body_cells": cells, "next_body_cells": next, "size": Vector2i(2, 1)}]}
	var view = View.new()
	view.present(state, "classic")
	var count := 0
	for region in view.geometry_snapshot():
		_expect(region.kind not in ["warning", "danger"], "ordinary enlarged servant bodies and movement have no colored collision preview")
		if region.kind == "creature":
			count += 1
			_expect(region.rect.size == Vector2(Layout.CELL_SIZE * 2.0, Layout.CELL_SIZE), "servant actual two-cell body gets matching drawn hull")
	_expect(count == 1, "one servant remains visible")
	view.free()

func test_projectile_motion_uses_actual_difficulty_clock() -> void:
	var state := {"enemy_id": "projectile_hunter", "phase": "active", "cell": Vector2i(4, 4), "projectile_step_seconds": 0.1,
		"body_cells": [Vector2i(4, 4)], "body_lethal": true, "projectiles": [{"id": 7, "cell": Vector2i(8, 8), "next_cell": Vector2i(9, 8), "step_left": 0.05}]}
	var view = View.new()
	view.present(state, "classic")
	var found := false
	var tracks: Dictionary = view.animation_snapshot().motion.tracks
	for key in tracks:
		var track: Dictionary = tracks[key]
		if str(key).contains("/projectile/"):
			found = true
			_expect(is_equal_approx(float(track.duration), 0.1), "render track receives real scaled projectile interval")
	_expect(found, "actual projectile has a motion track")
	view.free()

func test_invisible_final_lifecycle_sparks_cannot_submit_degenerate_polygons() -> void:
	for world in ["garden", "dusk"]:
		for at in [Vector2(32, 106), Vector2(500, 600), Vector2(704, 666)]:
			for radius in [0.0, 0.0101, 0.012, 0.02, 0.03, 0.05, 0.075, 0.1, 0.15, 0.2, 1.0]:
				var painter := SparkPainter.new()
				AnimationArt._spark(painter, at, world, Color.WHITE, 0.1, radius)
				if radius <= 0.01: _expect(painter.polygons.is_empty(), "invisible final lifecycle fragments still retire")
				else:
					_expect(painter.polygons.size() == 1, "visible lifecycle sparkle is preserved")
					for points in painter.polygons:
						_expect(points.size() == (4 if world == "garden" else 3), "convex sparkle keeps its exact original vertices as a direct primitive")
						_expect(absf((points[1] - points[0]).cross(points[2] - points[0])) > 0.0, "direct primitive vertices stay distinct without unstable global area summation")
