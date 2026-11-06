extends RefCounted
## Native tween/lifecycle and Window scaling tests; no human input is implied.

const WorldScript = preload("res://scripts/presentation/world_environment.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
var _tree: SceneTree
var _failures: Array[String] = []
var _case: String = ""


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_failures.clear()
	var passed: int = 0
	for name in ["test_native_transition_and_rapid_reselection", "test_animation_switch_freezes_only_decoration",
			"test_suspension_and_visibility_stop_work", "test_geometry_rejects_invalid_playfield",
			"test_keep_aspect_window_scaling_preserves_coordinates"]:
		_case = name
		var before: int = _failures.size()
		await call(name)
		if before == _failures.size():
			passed += 1
	return {"passed": passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append(_case + ": " + detail)


func _new_world():
	var world = WorldScript.new()
	_tree.root.add_child(world)
	world.set_animations_enabled(false)
	world.set_design("classic", true)
	return world


func test_native_transition_and_rapid_reselection() -> void:
	var world = _new_world()
	_expect(WorldScript.TRANSITION_SECONDS >= 0.3 and WorldScript.TRANSITION_SECONDS <= 0.6,
		"A background change must take the requested 0.3 to 0.6 seconds.")
	world.set_design("garden")
	await _tree.create_timer(0.12).timeout
	var state: Dictionary = world.state_snapshot()
	_expect(state["transitioning"] and state["weights"].size() == 2,
		"The native tween must blend the previous and selected worlds.")
	_expect(float(state["weights"].get("garden", 0)) > 0.0
		and float(state["weights"].get("garden", 0)) < 1.0, "The middle of a transition must be a real blend.")
	for index in range(18):
		world.set_design(Catalog.BACKGROUND_IDS[index % Catalog.BACKGROUND_IDS.size()])
		await _tree.process_frame
		var weights: Dictionary = world.state_snapshot()["weights"]
		var total: float = 0.0
		for id in weights:
			total += float(weights[id])
			_expect(float(weights[id]) >= 0 and float(weights[id]) <= 1, "Interrupted fades must retain valid weights.")
		_expect(is_equal_approx(total, 1.0) and weights.size() <= 6,
			"Rapid changes must remain normalized and bounded to six cached themes.")
	world.set_design("lagoon")
	await _tree.create_timer(0.55).timeout
	state = world.state_snapshot()
	_expect(not state["transitioning"] and state["weights"] == {"lagoon": 1.0},
		"The final selection must fully replace all stale transition layers.")
	world.queue_free()
	await _tree.process_frame


func test_animation_switch_freezes_only_decoration() -> void:
	var world = _new_world()
	world.set_animations_enabled(true)
	await _tree.create_timer(0.06).timeout
	var running: float = float(world.state_snapshot()["time"])
	_expect(running > 0.0 and not world.effect_geometry_snapshot().is_empty(), "Enabled visible worlds should animate.")
	world.set_animations_enabled(false)
	var frozen: float = float(world.state_snapshot()["time"])
	await _tree.create_timer(0.06).timeout
	_expect(not world.is_processing() and is_equal_approx(float(world.state_snapshot()["time"]), frozen),
		"Animation Off must stop decorative processing and time immediately.")
	_expect(world.effect_geometry_snapshot().is_empty(), "Off must suppress every decorative particle/effect.")
	world.set_design("dusk")
	await _tree.create_timer(0.55).timeout
	_expect(world.state_snapshot()["weights"] == {"dusk": 1.0} and not world.is_processing(),
		"Static worlds remain selectable with a finite crossfade while continuous motion stays disabled.")
	world.set_animations_enabled(true)
	await _tree.create_timer(0.06).timeout
	_expect(float(world.state_snapshot()["time"]) > frozen, "Re-enabling should resume decorative time.")
	world.queue_free()
	await _tree.process_frame


func test_suspension_and_visibility_stop_work() -> void:
	var world = _new_world()
	world.set_animations_enabled(true)
	world.set_suspended(true)
	var frozen: Dictionary = world.state_snapshot()
	await _tree.create_timer(0.06).timeout
	_expect(not world.is_processing() and world.state_snapshot()["time"] == frozen["time"],
		"Pausing the game must also freeze the environment.")
	world.set_suspended(false)
	world.hide()
	world.set_design("garden")
	await _tree.create_timer(0.06).timeout
	_expect(not world.is_processing() and world.state_snapshot()["weights"] == {"classic": 1.0},
		"Hidden environments must stop processing and pause their transition tween.")
	world.show()
	await _tree.create_timer(0.55).timeout
	_expect(world.is_processing() and world.state_snapshot()["weights"] == {"garden": 1.0},
		"Showing the environment should resume only its own processing and pending transition.")
	world.queue_free()
	await _tree.process_frame


func test_geometry_rejects_invalid_playfield() -> void:
	var world = _new_world()
	var original: Dictionary = world.state_snapshot()
	for playfield in [Rect2(-1, 0, 672, 560), Rect2(144, 178, 0, 560), Rect2(144, 178, 900, 560)]:
		world.set_geometry(Rect2(0, 0, 960, 864), playfield)
		_expect(world.state_snapshot()["playfield"] == original["playfield"],
			"Invalid visual bounds must never replace the valid gameplay exclusion zone.")
	world.queue_free()
	await _tree.process_frame


func test_keep_aspect_window_scaling_preserves_coordinates() -> void:
	var window: Window = _tree.root
	var previous_size: Vector2i = window.size
	var previous_scale: Vector2i = window.content_scale_size
	var previous_mode: int = window.content_scale_mode
	var previous_aspect: int = window.content_scale_aspect
	window.content_scale_size = Vector2i(1920, 1080)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	for dimensions in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1600, 900),
			Vector2i(3440, 1440), Vector2i(800, 600)]:
		window.size = dimensions
		await _tree.process_frame
		await _tree.process_frame
		var expected_scale: float = minf(float(dimensions.x) / 1920.0, float(dimensions.y) / 1080.0)
		var expected_offset: Vector2 = (Vector2(dimensions) - Vector2(1920, 1080) * expected_scale) * 0.5
		var final_transform: Transform2D = window.get_final_transform()
		_expect(is_equal_approx(final_transform.x.length(), expected_scale)
			and is_equal_approx(final_transform.y.length(), expected_scale),
			"Canvas-item stretch must use one 16:9 scale at " + str(dimensions))
		_expect(final_transform.origin.distance_to(expected_offset) < 1.0,
			"Aspect mismatch must produce centered letterbox bars at " + str(dimensions))
		var transform: Transform2D = Layout.fit_transform(Vector2i(window.get_visible_rect().size))
		_expect(is_equal_approx(transform.x.length(), transform.y.length())
			and is_equal_approx(transform.x.length() * Layout.CELL_SIZE, roundf(transform.x.length() * Layout.CELL_SIZE)),
			"The shared transform must give exactly square, integer-sized physical cells.")
		for point in [Vector2(144, 178), Vector2(816, 738), Vector2(494, 472)]:
			_expect((transform.affine_inverse() * (transform * point)).is_equal_approx(point),
				"Rendering and inverse input transformation must preserve exact logical board coordinates.")
		_expect(window.content_scale_size == Vector2i(1920, 1080)
			and window.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			and window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP,
			"The fixed project reference and keep-aspect canvas mode must remain active.")
	window.size = previous_size
	window.content_scale_size = previous_scale
	window.content_scale_mode = previous_mode
	window.content_scale_aspect = previous_aspect
	await _tree.process_frame
