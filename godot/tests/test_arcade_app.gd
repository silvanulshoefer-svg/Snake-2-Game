extends RefCounted
## Scene integration: display intentions never change the Snake simulation.

const Main = preload("res://scenes/main.tscn")
const DisplayTests = preload("res://tests/test_display.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
var _tree: SceneTree
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var passed: int = 0
	for name in ["test_graphics_navigation_and_context", "test_graphics_choices_and_reload",
		"test_ability_keybind_screen_and_capture",
		"test_f11_restores_size_and_ignores_echo", "test_display_actions_reject_stale_screens",
		"test_resize_preserves_game_and_queue", "test_all_worlds_use_exact_responsive_geometry",
		"test_hud_controls_do_not_overlap_board", "test_pause_resize_preserves_timer",
		"test_real_thief_arrival_animates_food", "test_enemy_collision_feedback_uses_hit_segments",
		"test_world_transition_freezes_and_resumes"]:
		_case = name
		var before: int = _failures.size()
		await call(name)
		if before == _failures.size():
			passed += 1
	for path in _paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return {"passed": passed, "failures": _failures.duplicate()}

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(_case + ": " + message)

func _path(extension: String) -> String:
	var path: String = "user://tests/arcade_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), extension]
	_paths.append(path)
	return path

func _new_app():
	var app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.display_preferences_path = _path("display.cfg")
	_tree.root.add_child(app)
	await _settle()
	return app

func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func _dispose(app) -> void:
	app.queue_free()
	await _settle()

func _mock(app):
	var backend = DisplayTests.FakeBackend.new()
	app.display_manager.initialize(null, app.display_preferences_path, backend)
	return backend

func test_graphics_navigation_and_context() -> void:
	var app = await _new_app()
	_mock(app)
	app.activate("settings")
	_expect(app.menus.action_buttons.has("graphics"), "Settings must expose Graphics.")
	app.activate("graphics")
	await _settle()
	_expect(app.screen == "graphics", "Graphics has a dedicated screen.")
	for action in ["display_mode:windowed", "display_mode:borderless", "display_mode:exclusive", "vsync:on", "vsync:off", "settings"]:
		_expect(app.menus.action_buttons.has(action), "Graphics action missing: " + action)
	app._on_back()
	_expect(app.screen == "settings", "Escape returns to Settings.")
	await _dispose(app)


func test_ability_keybind_screen_and_capture() -> void:
	var app = await _new_app()
	app.activate("settings")
	_expect(app.menus.action_buttons.has("ability_keys"), "Settings expose ability key bindings.")
	app.activate("ability_keys")
	_expect(app.screen == "ability_keys" and app.menus.action_buttons.has("bind_reset"), "Key bindings use a dedicated native settings screen.")
	_expect(app.menus.action_buttons.size() == AbilityCatalog.BINDABLE_IDS.size() + AbilityCatalog.AUTO_IDS.size() + 2, "Bindings, automation toggles and navigation are displayed.")
	app.activate("bind_select:frost_wave")
	var event := InputEventKey.new()
	event.keycode = KEY_F
	event.pressed = true
	app.menus._input(event)
	await _settle()
	_expect(int(app.preferences.ability_keys.frost_wave) == KEY_F, "Selecting a key captures and saves the pressed key.")
	var routed: Array[String] = [""]
	app.router.playing = true
	app.router.ability_requested.connect(func(id: StringName) -> void: routed[0] = String(id))
	_expect(AbilityCatalog.id_for_event(event) == "frost_wave", "Captured key resolves through InputMap: " + str(InputMap.action_get_events(AbilityCatalog.action_for_id("frost_wave"))))
	app.router._unhandled_key_input(event)
	_expect(routed[0] == "frost_wave", "The remapped key reaches the active ability router.")
	app.activate("bind_select:time_slow")
	event.keycode = KEY_F
	event.physical_keycode = KEY_NONE
	app.menus._input(event)
	await _settle()
	_expect(int(app.preferences.ability_keys.time_slow) == KEY_2 and app.keybind_message.contains("bereits"),
		"Duplicate assignment is rejected with a visible message and unchanged key.")
	app.activate("bind_select:time_slow")
	event.keycode = KEY_Z
	event.physical_keycode = KEY_W
	app.menus._input(event)
	await _settle()
	_expect(int(app.preferences.ability_keys.time_slow) == KEY_2 and app.menus._keybind_status.text.contains("geschützt"),
		"Protected movement key is rejected with a visible message.")
	app.activate("bind_select:time_slow")
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	app.menus._input(event)
	_expect(int(app.preferences.ability_keys.time_slow) == KEY_2, "Escape cancels capture without changing the existing key.")
	app.activate("bind_reset")
	_expect(app.preferences.ability_keys == AbilityCatalog.default_bindings(), "The reset button restores all standard keys.")
	await _dispose(app)

func test_graphics_choices_and_reload() -> void:
	var app = await _new_app()
	var backend = _mock(app)
	app.activate("settings")
	app.activate("graphics")
	app.activate("resolution:1440x900")
	app.activate("vsync:off")
	app.activate("display_mode:exclusive")
	_expect(backend.mode == "exclusive" and not backend.vsync, "Graphics choices must reach the display backend.")
	var path: String = app.display_preferences_path
	await _dispose(app)
	app = await _new_app()
	app.display_preferences_path = path
	backend = _mock(app)
	_expect(backend.mode == "exclusive" and not backend.vsync and app.context()["display_resolution"] == "1440x900", "Display choices must restore independently of appearance/score.")
	await _dispose(app)

func test_f11_restores_size_and_ignores_echo() -> void:
	var app = await _new_app()
	var backend = _mock(app)
	app.display_manager.set_resolution(Vector2i(1440, 900))
	app.activate("play")
	app.rules.request_turn(Vector2i.UP)
	var queue: Array[Vector2i] = app.rules.queued_turns()
	var cells: Array = app.rules.snake.cells.duplicate()
	var event := InputEventKey.new()
	event.keycode = KEY_F11
	event.pressed = true
	app._input(event)
	_expect(backend.mode == "borderless", "F11 enters fullscreen while playing.")
	event.echo = true
	app._input(event)
	_expect(backend.mode == "borderless", "Key repeat must not oscillate the display mode.")
	event.echo = false
	app._input(event)
	_expect(backend.mode == "windowed" and backend.size == Vector2i(1440, 900), "F11 restores the selected window size.")
	_expect(app.rules.snake.cells == cells and app.rules.queued_turns() == queue and app.screen == "playing", "Display toggles must preserve cells and input queue.")
	await _dispose(app)

func test_display_actions_reject_stale_screens() -> void:
	var app = await _new_app()
	var backend = _mock(app)
	app.activate("resolution:1440x900")
	app.activate("display_mode:exclusive")
	app.activate("vsync:off")
	_expect(backend.mode == "windowed" and backend.vsync, "Stale graphics actions from Main must be ignored.")
	app.activate("settings")
	app.activate("graphics")
	app.activate("resolution:badxNaN")
	_expect(backend.mode == "windowed", "Malformed actions must be harmless.")
	await _dispose(app)

func test_resize_preserves_game_and_queue() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.request_turn(Vector2i.UP)
	app.rules.request_turn(Vector2i.LEFT)
	var cells: Array = app.rules.snake.cells.duplicate()
	var window: Window = app.get_window()
	var original_size: Vector2i = window.size
	for dimensions in [Vector2i(640, 576), Vector2i(1920, 1080), Vector2i(1440, 900), Vector2i(2560, 1080), Vector2i(768, 1024)]:
		window.size = dimensions
		await _settle()
		app._apply_display_layout()
		_expect(app.rules.snake.cells == cells and app.rules.queued_turns().size() == 2, "Resize must preserve all cells and buffered turns.")
		var transform: Transform2D = app.board_view.transform
		_expect(is_equal_approx(transform.x.length(), transform.y.length()), "Board must use one scale after resize.")
	window.size = original_size
	await _dispose(app)

func test_all_worlds_use_exact_responsive_geometry() -> void:
	var app = await _new_app()
	app.activate("play")
	for identifier in Catalog.BACKGROUND_IDS:
		app.background_id = identifier
		app.world_environment.set_design(identifier, true)
		app._apply_display_layout()
		var board_rect: Rect2 = app.world_environment.playfield_rect
		var physical: Vector2 = app.display_transform * board_rect.position
		var expected: Vector2 = app.board_view.transform * Layout.BOARD_ORIGIN
		_expect(physical.distance_to(expected) < 0.001, "Dynamic world hole must exactly match the rendered board in " + identifier)
		_expect(app.enemy_view.transform == Transform2D.IDENTITY, "Enemies must inherit the exact board transform.")
	await _dispose(app)

func test_hud_controls_do_not_overlap_board() -> void:
	var app = await _new_app()
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	var window: Window = app.get_window()
	var original_size: Vector2i = window.size
	for dimensions in [Vector2i(640, 576), Vector2i(1280, 720), Vector2i(1440, 900), Vector2i(2560, 1080)]:
		window.size = dimensions
		await _settle()
		app._apply_display_layout()
		var canvas: Rect2 = app.menus._canvas_rect
		var board: Rect2 = app.menus._board_rect
		for backing in app.menus._hud_backings:
			_expect(canvas.encloses(backing), "Entire HUD panel must fit the canvas at " + str(dimensions))
			_expect(not board.intersects(backing), "HUD cards must stay outside playable cells.")
		for metric in app.menus._hud_metrics:
			_expect(metric.size.x >= 85.0, "Compact HUD cards must remain readable.")
	window.size = original_size
	await _dispose(app)

func test_pause_resize_preserves_timer() -> void:
	var app = await _new_app()
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	app._on_pause()
	var remaining: float = app.round_manager.remaining_seconds
	var cells: Array = app.rules.snake.cells.duplicate()
	app._apply_display_layout()
	app.advance(5.0)
	_expect(app.screen == "pause" and app.round_manager.remaining_seconds == remaining and app.rules.snake.cells == cells, "Layout updates must not resume the paused run.")
	await _dispose(app)

func _start_at(app, number: int) -> void:
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	app.round_manager.round_number = number
	app._start_roguelike_round()

func test_real_thief_arrival_animates_food() -> void:
	var app = await _new_app()
	_start_at(app, 5)
	app.rules.food = Vector2i(2, 2)
	var thief = app.enemy_director.enemy
	thief.phase = "active"
	thief.cell = Vector2i(1, 2)
	thief.next_cell = app.rules.food
	thief.phase_left = 0.001
	app._present_enemies()
	app.advance(0.002)
	var animation: Dictionary = app.enemy_view.animation_snapshot()
	var feeding: bool = false
	for track in animation.tracks.values():
		feeding = feeding or (track.cell == Vector2i(2, 2) and float(track.food_age) < 0.01)
	_expect(feeding and app.rules.food != Vector2i(2, 2), "An actual thief arrival and theft must animate feeding at its new cell.")
	_expect(app.round_manager.wallet.balance == 0 and app.rules.score == 0, "Feeding animation must not alter player credit.")
	await _dispose(app)

func test_enemy_collision_feedback_uses_hit_segments() -> void:
	var app = await _new_app()
	_start_at(app, 1)
	var actor = app.enemy_director.enemy
	actor.phase = "active"
	actor.cell = app.rules.snake.cells.back()
	actor.next_cell = actor.cell
	actor.phase_left = 5.0
	var tail: Vector2i = app.rules.snake.cells.back()
	app._fail_from_enemy()
	var events: Array = app.enemy_view.animation_snapshot().events
	var impact_seen: bool = false
	for event in events:
		if event.kind == "collision" and tail in event.cells:
			impact_seen = true
	_expect(app.screen == "dying" and impact_seen, "Existing death must show feedback on an actual contacted body segment.")
	_expect(app.enemy_director.enemy == null and app.enemy_view.geometry_snapshot().is_empty(), "Collision particles cannot preserve any live hazard after death.")
	app._present_enemies()
	_expect(not app.enemy_view.animation_snapshot().events.is_empty(), "Dying-frame presentation must allow the finite impact cue to finish.")
	await _dispose(app)

func test_world_transition_freezes_and_resumes() -> void:
	var app = await _new_app()
	app.world_environment.set_design("garden")
	await _tree.create_timer(0.06).timeout
	app.world_environment.set_suspended(true)
	var before: Dictionary = app.world_environment.state_snapshot()
	await _tree.create_timer(0.1).timeout
	var held: Dictionary = app.world_environment.state_snapshot()
	_expect(before.weights == held.weights and before.time == held.time, "Pause must freeze both world particles and an unfinished theme fade.")
	app.world_environment.set_suspended(false)
	await _tree.create_timer(0.5).timeout
	_expect(app.world_environment.state_snapshot().weights == {"garden": 1.0}, "The world fade must finish after resuming.")
	app.world_environment.set_suspended(true)
	app.world_environment.set_suspended(false)
	_expect(not app.world_environment.state_snapshot().transitioning, "A completed fade must not restart when suspension changes.")
	await _dispose(app)
