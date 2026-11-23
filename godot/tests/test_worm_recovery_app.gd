extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Recovery is forced as a fixture here; the navigation suite tests detection.
## Main then owns real pause, Snake steps, round clock, rendering and cleanup.

const Main = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Worlds = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Balance = preload("res://scripts/enemies/boss_balance.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for case_name in [
		"test_retreat_keeps_playing_but_stops_every_attack_and_collision",
		"test_pause_freezes_retreat_visuals_and_clock_then_resumes",
		"test_reappearance_uses_a_full_warning_while_round_time_continues",
		"test_withdrawing_body_cannot_kill_a_newly_arrived_segment",
		"test_apples_wallet_growth_and_fifo_work_during_retreat",
		"test_wall_death_during_retreat_cleans_every_future_respawn",
		"test_paused_restart_and_main_clear_all_recovery_state",
		"test_exact_round_deadline_supersedes_recovery_and_never_respawns",
		"test_all_six_worlds_render_the_same_harmless_retreat_state",
	]:
		_case_name = case_name
		var before: int = _failures.size()
		await call(case_name)
		if before == _failures.size():
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Worm recovery app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/worm_recovery_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app():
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
	_expect(app.database_error.is_empty(), "Only a dedicated isolated temporary SQLite store is opened.")
	RoundFixture.start(app, 10)
	_expect(app.screen == "boss_intro", "The first boss still begins with its real intro.")
	app.activate("skip_boss_intro")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _retreat(app) -> void:
	app.enemy_director.enemy._begin_recovery()
	app._present_enemies()
	_expect(app.enemy_director.enemy.phase == "retreating", "The fixture enters the real new actor recovery state.")


func _empty(app, detail: String) -> void:
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.reserved_cells().is_empty()
		and app.enemy_director.snapshot().effect_cells.is_empty() and app.enemy_view.geometry_snapshot().is_empty(), detail)


func _advance_normal(app, duration: float) -> void:
	# Existing Main intentionally caps one hitch to one Snake/enemy step.
	# Use small frames and an explicit safe player route for timer boundaries.
	var remaining: float = duration
	while remaining > 0.000000001 and app.screen == "playing":
		var head: Vector2i = app.rules.snake.head
		var direction: Vector2i = app.rules.snake.direction
		if direction == Vector2i.RIGHT and head.x >= 18:
			app._on_direction(Vector2i.DOWN)
		elif direction == Vector2i.DOWN and head.y >= 13:
			app._on_direction(Vector2i.LEFT)
		elif direction == Vector2i.LEFT and head.x <= 12:
			app._on_direction(Vector2i.UP)
		elif direction == Vector2i.UP and head.y <= 10:
			app._on_direction(Vector2i.RIGHT)
		var delta: float = minf(remaining, 0.01)
		app.advance(delta)
		remaining -= delta


func test_retreat_keeps_playing_but_stops_every_attack_and_collision() -> void:
	var app = await _new_app()
	app.enemy_director.enemy.attacks.append({"id": 920, "kind": "boss_laser", "cells": [Vector2i(8, 5)], "phase": "active",
		"remaining": 1.0, "duration": 1.0, "warning_duration": 1.25, "origin": Vector2i(3, 3), "axis": Vector2i.RIGHT})
	_retreat(app)
	var state: Dictionary = app.enemy_director.snapshot()
	_expect(app.screen == "playing" and state.phase == "finished" and bool(state.recovery_active)
		and not state.body_lethal and state.danger_cells.is_empty() and state.effect_cells.is_empty(),
		"Recovery is harmless presentation inside the running fight, with every old attack already removed.")
	_expect(not app.enemy_view.geometry_snapshot().is_empty(), "The withdrawing seven-part body remains visible for its bounded fade.")
	app.advance(0.2)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 59.8)
		and float(app.enemy_director.snapshot().finish_progress) > 0.0, "Fight time and visible withdrawal progress continue normally.")
	await _dispose(app)


func test_pause_freezes_retreat_visuals_and_clock_then_resumes() -> void:
	var app = await _new_app()
	_retreat(app)
	app.advance(0.2)
	app._on_pause()
	var state: Dictionary = app.enemy_director.snapshot()
	var visual: Dictionary = app.enemy_view.animation_snapshot()
	var cells: Array = app.rules.snake.cells.duplicate()
	var clock: float = app.round_manager.remaining_seconds
	app.advance(100.0)
	await _settle()
	_expect(app.screen == "pause" and app.enemy_director.snapshot() == state and app.enemy_view.animation_snapshot() == visual
		and app.rules.snake.cells == cells and app.round_manager.remaining_seconds == clock,
		"Pause freezes recovery model, fade, player and fight deadline together.")
	app.activate("resume")
	app.advance(0.1)
	_expect(app.screen == "playing" and is_equal_approx(app.round_manager.remaining_seconds, clock - 0.1)
		and float(app.enemy_director.snapshot().finish_progress) > float(state.finish_progress), "Resume advances only fresh recovery time and round time.")
	await _dispose(app)


func test_reappearance_uses_a_full_warning_while_round_time_continues() -> void:
	var app = await _new_app()
	_retreat(app)
	_advance_normal(app, Balance.RECOVERY_RETREAT_SECONDS)
	_expect(app.enemy_director.enemy.phase == "waiting" and app.enemy_director.snapshot().body_cells.is_empty(), "The fade completes before relocation to a new complete body.")
	_advance_normal(app, Balance.SPAWN_RETRY_SECONDS)
	_expect(app.enemy_director.enemy.phase == "spawn_warning"
		and is_equal_approx(app.enemy_director.enemy._spawn_left, Balance.SPAWN_WARNING_SECONDS), "The replacement pose receives a fresh full spawn warning.")
	var visual_start: Dictionary = app.enemy_view._boss_state()
	_expect(visual_start.phase == "intro" and is_zero_approx(float(visual_start.get("intro_progress", -1.0)))
		and app.enemy_director.snapshot().phase == "spawn_warning", "Only the viewer maps the recovered warning to materialization starting at zero progress.")
	_expect(not app.enemy_director.snapshot().body_lethal and app.enemy_director.snapshot().danger_cells.is_empty(), "The warned replacement body cannot damage the Snake.")
	_advance_normal(app, Balance.SPAWN_WARNING_SECONDS - 0.01)
	_expect(app.enemy_director.enemy.phase == "spawn_warning", "The last part of the warning cannot be skipped.")
	var visual_end: Dictionary = app.enemy_view._boss_state()
	_expect(visual_end.phase == "intro" and float(visual_end.get("intro_progress", 0.0)) > 0.95
		and float(visual_end.get("intro_progress", 1.0)) < 1.0 and not app.enemy_director.snapshot().body_lethal
		and app.enemy_director.snapshot().danger_cells.is_empty(), "Materialization progresses visibly while the authoritative recovered hull remains harmless until the full warning ends.")
	_advance_normal(app, 0.01)
	_expect(app.enemy_director.enemy.phase == "active" and app.enemy_director.snapshot().body_lethal, "A safe warned replacement body becomes active at its deadline.")
	_expect(app.enemy_view._boss_state().phase == "active", "Normal active rendering returns only when the model truly activates.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds,
		60.0 - Balance.RECOVERY_RETREAT_SECONDS - Balance.SPAWN_RETRY_SECONDS - Balance.SPAWN_WARNING_SECONDS),
		"Recovery never grants extra survival time or resets the sixty-second round.")
	await _dispose(app)


func test_withdrawing_body_cannot_kill_a_newly_arrived_segment() -> void:
	var app = await _new_app()
	_retreat(app)
	var corner: Vector2i = app.enemy_director.snapshot().segments[0].cell + Vector2i(2, 2)
	app.rules.snake.cells[1] = corner
	app.advance(0.001)
	_expect(app.screen == "playing" and app.rules.phase == Rules.Phase.RUNNING
		and not app.enemy_director.hits_snake(app.rules.snake.cells), "A harmless withdrawing hull cannot create an unfair relocation/contact death.")
	await _dispose(app)


func test_apples_wallet_growth_and_fifo_work_during_retreat() -> void:
	var app = await _new_app()
	_retreat(app)
	app._on_direction(Vector2i.UP)
	app._on_direction(Vector2i.LEFT)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.screen == "playing" and app.rules.score == 1 and app.rules.snake.cells.size() == 4
		and app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 1,
		"The player keeps ordinary movement, apple growth, score and currency during boss withdrawal.")
	_expect(app.rules.queued_turns() == [Vector2i.LEFT], "The continuing player consumes exactly one ordinary FIFO turn.")
	await _dispose(app)


func test_wall_death_during_retreat_cleans_every_future_respawn() -> void:
	var app = await _new_app()
	_retreat(app)
	app.rules.snake.cells.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.advance(app.step_seconds())
	_expect(app.screen == "dying" and app.board_view.is_dying() and app.round_manager.state == Manager.State.GAME_OVER, "The existing wall death still ends a fight during harmless recovery.")
	_empty(app, "Death removes the old body, recovery and every future warning.")
	await _tree.create_timer(0.08).timeout
	await _settle()
	_expect(app.screen == "game_over", "The unchanged death animation still completes into Game Over.")
	app.activate("restart")
	app.advance(0.01)
	_expect(app.screen == "playing" and app.round_manager.round_number == 1
		and app.enemy_director.snapshot().enemy_id == "mine", "No delayed recovery callback recreates a boss in the fresh first round.")
	await _dispose(app)


func test_paused_restart_and_main_clear_all_recovery_state() -> void:
	for action in ["restart", "main"]:
		var app = await _new_app()
		_retreat(app)
		var previous_actor = app.enemy_director.enemy
		app._on_pause()
		app.activate(action)
		_expect(not bool(previous_actor.snapshot().get("recovery_active", false)) and previous_actor.snapshot().body_cells.is_empty(), "Disposing a run clears the old actor's route, geometry and recovery flag.")
		if action == "restart":
			_expect(app.screen == "playing" and app.round_manager.round_number == 1 and app.enemy_director.snapshot().enemy_id == "mine", "Paused recovery can restart the ordinary first round.")
		else:
			_expect(app.screen == "main" and app.mode == "classic" and app.round_manager.state == Manager.State.IDLE, "Main aborts the recovering fight normally.")
			_empty(app, "Main retains no boss warning, retreat pose or future spawn.")
		await _dispose(app)


func test_exact_round_deadline_supersedes_recovery_and_never_respawns() -> void:
	var app = await _new_app()
	_retreat(app)
	app.round_manager._elapsed_seconds = 59.9
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.1
	app.advance(0.1)
	_expect(app.screen == "boss_finish" and app.round_manager.remaining_seconds == 0.0
		and app.round_manager.completed_rounds == 10, "The original sixty-second survival deadline supersedes unfinished recovery.")
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.reserved_cells().is_empty(), "The completed round owns no future recovery or dangerous model.")
	app.advance(Balance.FINISH_SECONDS + 0.01)
	await _settle()
	_empty(app, "The final harmless closing pose expires without resuming recovery.")
	await _next_round(app)
	_expect(app.screen == "playing" and app.round_manager.round_number == 11 and app.enemy_director.snapshot().enemy_id == "poison", "The next ordinary round is still eleven with its normal opponent.")
	await _dispose(app)


func test_all_six_worlds_render_the_same_harmless_retreat_state() -> void:
	var app = await _new_app()
	_retreat(app)
	var state: Dictionary = app.enemy_director.snapshot()
	for world in Worlds.BACKGROUND_IDS:
		app.background_id = world
		app._present_enemies()
		_expect(app.enemy_director.snapshot() == state and not app.enemy_view.geometry_snapshot().is_empty(), "Each existing world renders recovery without editing body, phases or collision data.")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
