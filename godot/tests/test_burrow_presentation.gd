extends RefCounted
const BurrowArt = preload("res://scripts/presentation/burrow_art.gd")
const Board = preload("res://scripts/presentation/board_view.gd")
const HUD = preload("res://scripts/ui/ability_status_view.gd")
const Router = preload("res://scripts/input/input_router.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
var _passed := 0
var _failures: Array[String] = []
var _case: String
var _shift_count := 0

func run(tree: SceneTree) -> Dictionary:
	for method in ["test_segment_transition_is_smooth_and_local", "test_stationary_head_uses_hole_age",
		"test_surface_default_and_detached_snapshot", "test_spatial_sampling_keeps_neighboring_rows_separate",
		"test_detailed_path_preserves_endpoints_and_portal_splits"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if _failures.size() == before: _passed += 1
	_case = "test_hud_levels_charge_countdown_and_compact_layout"
	var before: int = _failures.size()
	await test_hud_levels_charge_countdown_and_compact_layout(tree)
	if _failures.size() == before: _passed += 1
	_case = "test_shift_handling_keycodes_echo_and_gameplay_gate"
	before = _failures.size()
	await test_shift_handling_keycodes_echo_and_gameplay_gate(tree)
	if _failures.size() == before: _passed += 1
	return {"passed": _passed, "failures": _failures}

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Burrow presentation / %s: %s" % [_case, message])

func test_segment_transition_is_smooth_and_local() -> void:
	var state := {"depths": [true, true, false], "previous_depths": [true, false, false]}
	var depths: PackedFloat32Array = BurrowArt.segment_depths(state, 3, 0.5)
	_expect(depths[0] == 1.0 and is_equal_approx(depths[1], 0.5) and depths[2] == 0.0, "head stays dark, only crossing segment fades, surface tail keeps original skin")
	_expect(BurrowArt.segment_depths(state, 3, 0.0)[1] == 0.0 and BurrowArt.segment_depths(state, 3, 1.0)[1] == 1.0, "depth transition has exact interpolation endpoints")

func test_stationary_head_uses_hole_age() -> void:
	var state := {"depths": [true], "previous_depths": [false], "holes": [{"entering": true, "age": 0.07}]}
	_expect(is_equal_approx(BurrowArt.segment_depths(state, 1, 1.0)[0], 0.5), "Shift between steps does not instantly disappear the head")
	state.depths = [false]
	state.previous_depths = [true]
	state.holes[0].entering = false
	_expect(is_equal_approx(BurrowArt.segment_depths(state, 1, 1.0)[0], 0.5), "timed stationary emergence dissolves smoothly too")

func test_surface_default_and_detached_snapshot() -> void:
	var board = Board.new()
	var state := {"depths": [true, false], "previous_depths": [false, false], "holes": []}
	board.set_burrow_state(state)
	state.depths[0] = false
	_expect(board._burrow_state.depths[0], "presentation snapshot does not share live arrays")
	var rules = Rules.new(9)
	rules.start_round()
	board.reset_visuals(rules)
	_expect(board._burrow_state.is_empty() and board._burrow_depths.is_empty(), "round/new-run visual reset clears old underground state")
	_expect(not BurrowArt.has_depth({}) and not BurrowArt.has_depth({"depths": [false, false]}), "normal rendering takes the unchanged surface path")
	board.free()

func test_spatial_sampling_keeps_neighboring_rows_separate() -> void:
	var straight := PackedVector2Array([Vector2(0, 0), Vector2(28, 0), Vector2(56, 0), Vector2(84, 0), Vector2(112, 0)])
	var coarse: Array[PackedVector2Array] = [PackedVector2Array([straight[0], straight[-1]])]
	# Match Board._draw_snake: only the colour lookup is densely sampled;
	# geometry keeps its LOD and inserts the resulting transition knots.
	var sampled: Array[PackedVector2Array] = [BurrowArt.detailed_path(coarse[0])]
	var middle_depths := PackedFloat32Array([0, 1, 1, 0, 0])
	var interior: PackedVector2Array = BurrowArt.depth_profile(sampled, straight, middle_depths)
	_expect(Art._depth_at_distance(interior, 28) == 1.0 and Art._depth_at_distance(interior, 56) == 1.0, "short tunnel interior remains underground when rendered straight path has only surface endpoints")
	_expect(is_equal_approx(Art._depth_at_distance(interior, 14), 0.5) and is_equal_approx(Art._depth_at_distance(interior, 70), 0.5), "short tunnel transitions remain local to their neighboring segment anchors")
	_expect(Art._depth_at_distance(interior, 0) == 0.0 and Art._depth_at_distance(interior, 100) == 0.0, "surface head and tail retain surface color around an underground interior")
	var positions := PackedVector2Array([Vector2(60, 60), Vector2(88, 60), Vector2(116, 60), Vector2(116, 88), Vector2(88, 88), Vector2(60, 88)])
	var paths: Array[PackedVector2Array] = [BurrowArt.detailed_path(positions)]
	var profile: PackedVector2Array = BurrowArt.depth_profile(paths, positions, PackedFloat32Array([1, 1, 1, 0, 0, 0]))
	_expect(Art._depth_at_distance(profile, 20.0) == 1.0, "underground coil remains underground")
	_expect(Art._depth_at_distance(profile, 120.0) == 0.0, "adjacent surface coil keeps its skin")
	_expect(is_equal_approx(Art._depth_at_distance(profile, 70.0), 0.5), "one connected bend transitions gradually")
	paths = [PackedVector2Array([Vector2(46, 100), Vector2(32, 100)]), PackedVector2Array([Vector2(704, 100), Vector2(690, 100)])]
	profile = BurrowArt.depth_profile(paths, PackedVector2Array([Vector2(46, 100), Vector2(690, 100)]), PackedFloat32Array([1, 0]))
	_expect(profile[-1].x <= 28.0 and profile[-1].y == 0.0, "portal seam never interpolates depth across the whole board")

func test_detailed_path_preserves_endpoints_and_portal_splits() -> void:
	var source := PackedVector2Array([Vector2(0, 0), Vector2(140, 0), Vector2(140, 28)])
	var path: PackedVector2Array = BurrowArt.detailed_path(source)
	_expect(path[0] == source[0] and path[-1] == source[-1], "depth tessellation retains existing position and shape")
	for i in range(1, path.size()):
		_expect(path[i - 1].distance_to(path[i]) <= BurrowArt.PATH_SPACING + 0.001, "depth-color interpolation has bounded edge size")
	_expect(path.size() <= 14, "straight paths add a bounded number of vertices")
	var positions := PackedVector2Array()
	var depths := PackedFloat32Array()
	for i in range(240):
		positions.append(Vector2(i * 28.0, 0))
		depths.append(1.0 if i < 120 else 0.0)
	var dense: Array[PackedVector2Array] = [BurrowArt.detailed_path(PackedVector2Array([positions[0], positions[-1]]))]
	var profile: PackedVector2Array = BurrowArt.depth_profile(dense, positions, depths)
	var original: Array[PackedVector2Array] = [PackedVector2Array([positions[0], positions[-1]])]
	var geometry: Array[PackedVector2Array] = BurrowArt.geometry_paths(original, profile)
	_expect(profile.size() <= 4, "240 segments compress to only the actual depth-boundary knots")
	_expect(geometry[0].size() <= 6, "straight-body LOD is retained outside the transition")
	_expect(is_equal_approx(Art._depth_at_distance(profile, 119.5 * 28.0), 0.5), "compressed LOD retains the exact one-cell depth gradient")

func test_hud_levels_charge_countdown_and_compact_layout(tree: SceneTree) -> void:
	var hud = HUD.new()
	hud.size = Vector2(208, 75)
	tree.root.add_child(hud)
	await tree.process_frame
	for level in range(1, 5):
		var uses: int = 2 if level < 3 else 3
		hud.present({"burrow_level": level, "burrow_available": true, "burrow_remaining_uses": uses, "burrow_max_uses": uses})
		_expect(hud.visible and "Shift" in hud._burrow.text and "bereit" in hud._burrow.text and "%d/%d" % [uses, uses] in hud._burrow.text, "HUD shows ready key, level and full round uses on every upgrade")
		for remaining in range(uses - 1, -1, -1):
			hud.present({"burrow_level": level, "burrow_active": true, "burrow_remaining_cells": 4, "burrow_remaining_seconds": 3.2, "burrow_remaining_uses": remaining, "burrow_max_uses": uses})
			_expect("%d/%d" % [remaining, uses] in hud._burrow.text and "Shift" in hud._burrow.text, "each active use remains visible, including the last already spent charge")
		hud.present({"burrow_level": level, "burrow_active": true, "burrow_remaining_cells": 4, "burrow_remaining_seconds": 3.2, "burrow_remaining_uses": uses - 1, "burrow_max_uses": uses})
		_expect(("3.2 s" if level == 4 else "4 Felder") in hud._burrow.text, "active HUD uses correct time/range unit")
		hud.present({"burrow_level": level, "burrow_active": false, "burrow_available": true, "burrow_remaining_uses": 1, "burrow_max_uses": uses})
		_expect("bereit" in hud._burrow.text and "1/%d" % uses in hud._burrow.text, "safe emergence restores ready status while preserving the remaining-use count")
		hud.present({"burrow_level": level, "burrow_active": false, "burrow_available": false, "burrow_remaining_uses": 0, "burrow_max_uses": uses})
		_expect("verbraucht" in hud._burrow.text and "0/%d" % uses in hud._burrow.text and hud._burrow.get_theme_color("font_color") == Color("788596"), "exhausted ability count, text and symbol are subdued")
		hud.compact = true
		hud.size = Vector2(656, 32)
		hud._layout()
		_expect(not hud._burrow.get_rect().intersects(hud._portal.get_rect()), "compact burrow and portal labels never overlap")
		_expect("0/%d" % uses in hud._burrow.text, "compact layout retains the remaining-use counter")
		hud.compact = false
		hud.size = Vector2(208, 75)
		hud._layout()
		_expect(hud._burrow.get_rect().end.y <= hud.size.y and not hud._burrow.get_rect().intersects(hud._portal.get_rect()), "sidebar third row stays in its own panel")
	hud.present({"shield_level": 2, "shield_charges": 1, "portal_level": 2, "portal_charges": 2})
	_expect(not hud._burrow.visible, "existing two-power HUD has no empty third column")
	hud.queue_free()
	await tree.process_frame

func test_shift_handling_keycodes_echo_and_gameplay_gate(tree: SceneTree) -> void:
	var router = Router.new()
	tree.root.add_child(router)
	router.burrow_requested.connect(func(): _shift_count += 1)
	router.playing = true
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SHIFT
	key.physical_keycode = KEY_SHIFT
	for location in [KEY_LOCATION_LEFT, KEY_LOCATION_RIGHT]:
		key.location = location
		router._unhandled_key_input(key)
	_expect(_shift_count == 2, "left and right Shift both emit one activation")
	key.echo = true
	router._unhandled_key_input(key)
	_expect(_shift_count == 2, "held Shift auto-repeat is ignored")
	key.echo = false
	key.keycode = 0
	router._unhandled_key_input(key)
	_expect(_shift_count == 3, "physical Shift works if layout has no logical keycode")
	router.playing = false
	for paused in [true, false]:
		router.paused = paused
		router._unhandled_key_input(key)
	_expect(_shift_count == 3, "pause and menus/shop cannot activate Graben")
	router.queue_free()
	await tree.process_frame
