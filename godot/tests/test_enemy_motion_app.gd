extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main/Director boundaries with isolated SQLite/config files. Synthetic
## actor placement makes an earlier projectile/minion deadline reproducible.

const Main = preload("res://scenes/main.tscn")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const DisplayTests = preload("res://tests/test_display.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_render_decoration_leaves_actor_director_and_future_tick_unchanged",
		"test_hunter_body_uses_raw_deadline_before_projectile_boundary",
		"test_summoner_body_uses_raw_deadline_before_minion_boundary",
		"test_pause_resume_freezes_real_model_and_visual_progress",
		"test_actual_committed_body_collision_does_not_wait_for_visual_arrival",
		"test_death_clears_motion_and_retains_the_existing_death_path",
		"test_round_deadline_next_round_and_main_clear_motion_history",
		"test_fullscreen_resize_preserves_inflight_motion_and_input_queue",
		"test_classic_returns_to_the_existing_snake_interpolation"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Enemy motion app / %s: %s" % [_case, detail])


func _near(actual: Vector2, expected: Vector2, detail: String) -> void:
	_expect(actual.distance_to(expected) < 0.002, "%s; actual %s expected %s" % [detail, actual, expected])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/enemy_motion_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _new_app(number: int):
	var app = Main.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.display_preferences_path = _path("display.cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	_expect(app.database_error.is_empty(), "only the dedicated temporary store is opened")
	RoundFixture.start(app, number)
	app.rules.food = Vector2i(21, 17)
	_setup_actor(app.enemy_director.enemy)
	app.enemy_view.clear()
	app._present_enemies()
	return app


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _duration(id: String) -> float:
	return Balance.PROJECTILE_HUNTER_STEP_SECONDS if id == "projectile_hunter" else Balance.SUMMONER_STEP_SECONDS


func _setup_actor(actor) -> void:
	actor.phase = "active"
	actor.cell = Vector2i(2, 2)
	actor.next_cell = Vector2i(3, 2)
	actor.heading = Vector2i.RIGHT
	actor.phase_left = _duration(actor.enemy_id)
	actor.time = 1.0
	actor.effects.clear()
	actor.attack_cells.clear()
	actor._steps = 0
	actor._random.seed = 412
	if actor.enemy_id == "projectile_hunter":
		actor._attack_left = 100.0
		actor.projectiles.clear()
		actor.projectiles.append({"cell": Vector2i(6, 6), "direction": Vector2i.DOWN, "remaining": 0.01})
	else:
		actor._summon_left = 100.0
		actor.creatures.clear()
		actor.creatures.append({"id": 1, "cell": Vector2i(4, 6), "next_cell": Vector2i(4, 7),
			"heading": Vector2i.DOWN, "phase": "active", "remaining": 5.0,
			"duration": Balance.SUMMONER_CREATURE_LIFETIME_SECONDS, "move_left": 0.01})


func _actor_region(app) -> Dictionary:
	for region in app.enemy_view.geometry_snapshot():
		if String(region.kind) == "actor": return region
	_expect(false, "fixture retains its actual active actor region")
	return {}


func _center(region: Dictionary) -> Vector2:
	return region.get("visual_center", region.get("actor_center", Vector2.ZERO))


func _half_edge(app) -> Dictionary:
	var start: Vector2 = _center(_actor_region(app))
	var actor = app.enemy_director.enemy
	actor.cell += Vector2i.RIGHT
	actor.next_cell = actor.cell + Vector2i.RIGHT
	actor.time += _duration(actor.enemy_id)
	actor.phase_left = _duration(actor.enemy_id) * 0.5
	app._present_enemies()
	var actual: Vector2 = _actor_region(app).actor_center
	return {"start": start, "actual": actual, "half": start.lerp(actual, 0.5)}


func test_render_decoration_leaves_actor_director_and_future_tick_unchanged() -> void:
	for number in [13, 19]:
		var app = await _new_app(number)
		var actor = app.enemy_director.enemy
		var control = actor.get_script().new(412)
		control.start(app.rules)
		_setup_actor(control)
		_expect(actor.snapshot() == control.snapshot(), "control starts from the same explicit actor fixture")
		var source: Dictionary = app.enemy_director.snapshot()
		var random_state: int = actor._random.state
		var snake: Array = app.rules.snake.cells.duplicate()
		var remaining: float = app.round_manager.remaining_seconds
		for index in range(8):
			app._present_enemies()
			app.enemy_view._process(0.031)
			app.enemy_view.geometry_snapshot()
		_expect(app.enemy_director.snapshot() == source and actor._random.state == random_state, "decoration cannot add metadata, consume randomness or edit model fields")
		_expect(app.rules.snake.cells == snake and app.round_manager.remaining_seconds == remaining, "rendering does not consume survival time or Snake movement")
		_expect(not source.actors[0].has("_motion") and app.enemy_view._snapshot.actors[0].has("_motion"), "only the renderer-owned copy carries its raw body deadline")
		var expected: Dictionary = control.advance_time(0.005, app.rules)
		var observed: Dictionary = actor.advance_time(0.005, app.rules)
		_expect(expected == observed and control.snapshot() == actor.snapshot(), "subsequent actor transition is unchanged by all presentation work")
		await _dispose(app)


func test_hunter_body_uses_raw_deadline_before_projectile_boundary() -> void:
	var app = await _new_app(13)
	var fixture: Dictionary = _half_edge(app)
	var actor = app.enemy_director.enemy
	_expect(actor.snapshot().phase_left == 0.01 and actor.phase_left == Balance.PROJECTILE_HUNTER_STEP_SECONDS * 0.5, "the fixture has an actual earlier projectile deadline")
	_expect(app.enemy_view._snapshot.actors[0]._motion.left == actor.phase_left, "controller uses the raw actor timer")
	_near(_center(_actor_region(app)), fixture.half, "projectile scheduling cannot prematurely finish the hunter's body edge")
	app.enemy_view._process(5.0)
	_near(_center(_actor_region(app)), fixture.half, "idle process cannot advance an authoritative body clock twice")
	await _dispose(app)


func test_summoner_body_uses_raw_deadline_before_minion_boundary() -> void:
	var app = await _new_app(19)
	var fixture: Dictionary = _half_edge(app)
	var actor = app.enemy_director.enemy
	_expect(actor.snapshot().phase_left == 0.01 and actor.phase_left == Balance.SUMMONER_STEP_SECONDS * 0.5, "the fixture has an actual earlier independent minion deadline")
	_expect(app.enemy_view._snapshot.actors[0]._motion.left == actor.phase_left, "summoner render clock is independent of minion scheduling")
	_near(_center(_actor_region(app)), fixture.half, "minion scheduling cannot shorten the summoner's .75s step")
	await _dispose(app)


func test_pause_resume_freezes_real_model_and_visual_progress() -> void:
	var app = await _new_app(13)
	_half_edge(app)
	app._on_pause()
	var actor: Dictionary = app.enemy_director.snapshot()
	var animation: Dictionary = app.enemy_view.animation_snapshot()
	var geometry: Array = app.enemy_view.geometry_snapshot()
	var center: Vector2 = _center(_actor_region(app))
	var remaining: float = app.round_manager.remaining_seconds
	app.advance(12.0)
	app.enemy_view._process(12.0)
	app._present_enemies()
	_expect(app.enemy_director.snapshot() == actor and app.round_manager.remaining_seconds == remaining, "pause freezes body, shot and round timers")
	_expect(app.enemy_view.animation_snapshot() == animation and app.enemy_view.geometry_snapshot() == geometry, "pause freezes the exact inflight pose and every authored idle clock")
	app.activate("resume")
	_near(_center(_actor_region(app)), center, "resume has no interpolation position jump")
	app.advance(0.005)
	app._present_enemies()
	_expect(app.enemy_director.enemy.time > float(actor.actors[0].time), "resume continues real actor time")
	await _dispose(app)


func test_actual_committed_body_collision_does_not_wait_for_visual_arrival() -> void:
	var app = await _new_app(13)
	var fixture: Dictionary = _half_edge(app)
	var actor = app.enemy_director.enemy
	actor.phase_left = Balance.PROJECTILE_HUNTER_STEP_SECONDS
	app._present_enemies()
	# The new rightmost body column is already occupied in the model even while
	# the artwork is behind it. Contact must use that actual grid footprint.
	app.rules.snake.cells[0] = actor.cell + Vector2i(1, 0)
	_expect(app.enemy_director.hits_snake(app.rules.snake.cells), "new complete model footprint is immediately lethal")
	_expect((fixture.start as Vector2).distance_to(fixture.actual) > 20, "fixture actually includes a whole observed grid edge")
	app.advance(0.001)
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER, "shared death occurs before any later visual arrival")
	await _dispose(app)


func test_death_clears_motion_and_retains_the_existing_death_path() -> void:
	var app = await _new_app(19)
	_half_edge(app)
	_expect(not app.enemy_view.animation_snapshot().motion.tracks.is_empty(), "fixture owns active motion state")
	app._fail_from_enemy()
	_expect(app.screen == "dying" and app.board_view.is_dying(), "existing death animation is used")
	_expect(app.enemy_director.actors.is_empty() and app.enemy_view.geometry_snapshot().is_empty() and app.enemy_view.animation_snapshot().motion.tracks.is_empty(), "death retires every actor, minion, body edge and hazard")
	await _tree.create_timer(0.12).timeout
	await _settle()
	_expect(app.screen == "game_over", "existing game-over transition completes normally")
	await _dispose(app)


func test_round_deadline_next_round_and_main_clear_motion_history() -> void:
	var app = await _new_app(13)
	_half_edge(app)
	app.round_manager._elapsed_seconds = Schedule.duration_for(13) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.advance(0.002)
	_expect(app.screen == "shop" and app.enemy_view.geometry_snapshot().is_empty() and app.enemy_view.animation_snapshot().motion.tracks.is_empty(), "deadline cleans old interpolation at the existing boundary")
	await _next_round(app)
	_expect(app.round_manager.round_number == 14, "normal next-round path remains available")
	app._on_pause()
	app.activate("main")
	_expect(app.screen == "main" and app.enemy_view.animation_snapshot().motion.tracks.is_empty(), "returning to menu cannot retain old movement tracks")
	await _dispose(app)


func test_fullscreen_resize_preserves_inflight_motion_and_input_queue() -> void:
	var app = await _new_app(13)
	var backend = DisplayTests.FakeBackend.new()
	app.display_manager.initialize(null, app.display_preferences_path, backend)
	_half_edge(app)
	app.rules.request_turn(Vector2i.UP)
	var queue: Array = app.rules.queued_turns()
	var source: Dictionary = app.enemy_director.snapshot()
	var pose: Vector2 = _center(_actor_region(app))
	var event := InputEventKey.new()
	event.keycode = KEY_F11
	event.pressed = true
	app._input(event)
	app.display_manager.set_resolution(Vector2i(1440, 900))
	app._apply_display_layout()
	app._present_enemies()
	_expect(backend.mode == "borderless" and app.enemy_director.snapshot() == source and app.rules.queued_turns() == queue, "F11/layout cannot affect AI, collision snapshot or buffered directions")
	_near(_center(_actor_region(app)), pose, "uniform layout transform preserves the same logical presentation pose")
	await _dispose(app)


func test_classic_returns_to_the_existing_snake_interpolation() -> void:
	var app = await _new_app(13)
	_half_edge(app)
	app._on_pause()
	app.activate("main")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_expect(app.mode == "classic" and app.screen == "playing", "existing classic start path remains intact")
	_expect(app.enemy_view.geometry_snapshot().is_empty() and app.enemy_view.animation_snapshot().motion.tracks.is_empty(), "classic owns no enemy motion state")
	app.rules.food = Vector2i(21, 17)
	var old: Array = app.rules.snake.cells.duplicate()
	app.advance(app.step_seconds())
	var actual: Array = app.rules.snake.cells.duplicate()
	var positions: PackedVector2Array = app.board_view.visual_positions(0.5)
	for index in range(positions.size()):
		_near(positions[index], Layout.cell_center(old[index]).lerp(Layout.cell_center(actual[index]), 0.5), "classic still uses its unchanged segment interpolation")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
