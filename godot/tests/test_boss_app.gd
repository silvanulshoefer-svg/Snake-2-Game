extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main scene, synthetic native keys and isolated writable test databases.
## Boss intro is observed explicitly before any test chooses to skip it.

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
		"test_tenth_round_enters_its_own_fresh_intro",
		"test_intro_freezes_player_boss_collisions_queue_and_full_deadline",
		"test_intro_finishes_after_its_duration_with_no_clock_overshoot",
		"test_skip_action_and_native_enter_begin_a_full_sixty_second_fight",
		"test_intro_pause_retains_its_exact_remaining_time",
		"test_native_intro_directions_do_not_leak_into_the_fight",
		"test_active_clock_and_phase_boundaries_use_real_round_time",
		"test_boss_hud_is_a_depleting_survival_clock",
		"test_active_pause_freezes_body_attacks_visuals_and_round_clock",
		"test_actual_apple_growth_wallet_and_fifo_remain_available",
		"test_head_middle_and_tail_contacts_use_existing_death_animation",
		"test_active_laser_and_block_contact_clear_every_owned_attack",
		"test_exact_deadline_completes_and_round_eleven_starts_normally",
		"test_deadline_wins_over_a_simultaneous_future_collision",
		"test_all_six_worlds_change_only_presentation",
		"test_restart_and_main_remove_intro_and_every_old_attack",
		"test_classic_after_the_boss_retains_original_rules_and_wallet",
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
		_failures.append("Boss app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/boss_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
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
	_expect(app.database_error.is_empty(), "Only a dedicated temporary SQLite database is opened.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _intro(app) -> void:
	RoundFixture.start(app, 10)
	app.rules.food = Vector2i(21, 17)


func _fight(app) -> void:
	_intro(app)
	_expect(app.screen == "boss_intro", "The round picker must really enter the intro before an explicit skip.")
	app.activate("skip_boss_intro")
	_expect(app.screen == "playing" and app.enemy_director.snapshot().phase == "active", "Explicit skip begins the active boss.")


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _attack(spot: Vector2i, kind: String, phase: String = "active") -> Dictionary:
	return {"id": 7001, "kind": kind, "cells": [spot], "phase": phase,
		"remaining": 1.0, "duration": 1.0, "warning_duration": 1.0,
		"origin": Vector2i(3, 3), "axis": Vector2i.RIGHT}


func _empty(app, detail: String) -> void:
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.reserved_cells().is_empty()
		and app.enemy_director.snapshot().effect_cells.is_empty() and app.enemy_view.geometry_snapshot().is_empty(), detail)


func _set_remaining(app, remaining: float) -> void:
	app.round_manager._elapsed_seconds = 60.0 - remaining
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = remaining
	app.elapsed = 0.0


func test_tenth_round_enters_its_own_fresh_intro() -> void:
	var app = await _new_app()
	_intro(app)
	_expect(app.screen == "boss_intro" and app.mode == "roguelike" and app.round_manager.round_number == 10,
		"Only the first requested boss round receives its dedicated intro.")
	_expect(app.enemy_director.actors.size() == 1 and app.enemy_director.snapshot().enemy_id == "machine_worm",
		"The boss replaces the normal enemy rather than adding another opponent.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.score == 0 and app.rules.queued_turns().is_empty()
		and app.round_manager.wallet.balance == 0 and app.round_manager.remaining_seconds == 60.0,
		"A test start keeps normal initial length, empty queue, no rewards and the full deadline.")
	app._main_menu()
	RoundFixture.start(app, 20)
	_expect(app.screen == "boss_intro" and app.round_manager.remaining_seconds == 60.0
		and app.enemy_director.snapshot().enemy_id == "chaos_hydra", "The separate final boss gets its own harmless intro and complete duration.")
	await _dispose(app)


func test_intro_freezes_player_boss_collisions_queue_and_full_deadline() -> void:
	var app = await _new_app()
	_intro(app)
	var cells: Array = app.rules.snake.cells.duplicate()
	var body: Array = app.enemy_director.snapshot().body_cells.duplicate()
	app._on_direction(Vector2i.UP)
	app.advance(1.0)
	_expect(app.screen == "boss_intro" and app.rules.snake.cells == cells and app.rules.queued_turns().is_empty(),
		"Intro time permits neither player steps nor buffered direction changes.")
	_expect(app.round_manager.remaining_seconds == 60.0 and app.elapsed == 0.0 and app.enemy_director.snapshot().body_cells == body,
		"The fight clock and actual raster bodies do not advance during the intro.")
	var probe: Array[Vector2i] = []
	probe.assign(body)
	_expect(not app.enemy_director.hits_snake(probe), "Even a collision query against every intro section remains harmless.")
	await _dispose(app)


func test_intro_finishes_after_its_duration_with_no_clock_overshoot() -> void:
	var app = await _new_app()
	_intro(app)
	var duration: float = app.boss_intro_remaining
	_expect(duration >= 2.0 and duration <= 3.0, "The configured intro lasts the requested two to three seconds.")
	app.advance(duration - 0.01)
	_expect(app.screen == "boss_intro" and app.round_manager.remaining_seconds == 60.0, "The complete intro occurs before any survival time.")
	app.advance(0.02)
	_expect(app.screen == "playing" and app.round_manager.remaining_seconds == 60.0,
		"The intro boundary begins a fresh sixty-second fight without consuming frame remainder.")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 59.99), "Only subsequent active time decrements the clock.")
	await _dispose(app)


func test_skip_action_and_native_enter_begin_a_full_sixty_second_fight() -> void:
	for use_native in [false, true]:
		var app = await _new_app()
		_intro(app)
		app.advance(0.3)
		if use_native:
			await _key(app, KEY_ENTER)
		else:
			app.activate("skip_boss_intro")
		_expect(app.screen == "playing" and app.boss_intro_remaining == 0.0 and app.round_manager.remaining_seconds == 60.0,
			"Both a native skip key and visible action preserve the whole survival duration.")
		_expect(app.rules.queued_turns().is_empty() and app.enemy_director.snapshot().body_lethal, "Skipped intro leaves no input residue and activates the actual boss body.")
		await _dispose(app)


func test_intro_pause_retains_its_exact_remaining_time() -> void:
	var app = await _new_app()
	_intro(app)
	app.advance(0.5)
	await _key(app, KEY_ESCAPE)
	var remaining: float = app.boss_intro_remaining
	var state: Dictionary = app.enemy_director.snapshot()
	app.advance(100.0)
	_expect(app.screen == "pause" and app.boss_intro_remaining == remaining and app.round_manager.remaining_seconds == 60.0
		and app.enemy_director.snapshot() == state, "Pause freezes the intro, raster state and full future fight deadline.")
	app.activate("resume")
	_expect(app.screen == "boss_intro", "Resume returns to the intro instead of silently starting the fight.")
	app.advance(0.1)
	_expect(is_equal_approx(app.boss_intro_remaining, remaining - 0.1), "Resume continues the exact retained intro remainder.")
	await _dispose(app)


func test_native_intro_directions_do_not_leak_into_the_fight() -> void:
	var app = await _new_app()
	_intro(app)
	for keycode in [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_W, KEY_A, KEY_S]:
		await _key(app, keycode)
	_expect(app.rules.queued_turns().is_empty() and app.rules.snake.direction == Vector2i.RIGHT, "Native arrows and WASD cannot bank turns during the intro.")
	app.activate("skip_boss_intro")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.RIGHT and app.rules.queued_turns().is_empty(), "The first real movement uses the ordinary initial direction.")
	await _dispose(app)


func test_active_clock_and_phase_boundaries_use_real_round_time() -> void:
	var app = await _new_app()
	_fight(app)
	app.advance(19.99)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 40.01) and app.enemy_director.snapshot().boss_phase == 1,
		"A stalled frame consumes full round time while retaining phase one before its exact boundary.")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 40.0) and app.enemy_director.snapshot().boss_phase == 2,
		"Phase two starts at forty seconds remaining.")
	app.advance(20.0)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 20.0) and app.enemy_director.snapshot().boss_phase == 3,
		"Phase three starts at twenty seconds remaining even when movement remains hitch-capped.")
	await _dispose(app)


func test_boss_hud_is_a_depleting_survival_clock() -> void:
	var app = await _new_app()
	_fight(app)
	var data: Dictionary = app.context()
	_expect(data.boss_name == "MASCHINENWURM" and data.boss_phase == 1 and is_equal_approx(float(data.boss_progress), 1.0),
		"The boss HUD names the invulnerable survival opponent and begins completely full.")
	app.advance(20.0)
	data = app.context()
	_expect(data.boss_phase == 2 and is_equal_approx(float(data.boss_progress), 2.0 / 3.0)
		and data.time_text == "00:40", "The progress display depletes with remaining time, not invented boss damage.")
	_expect(data.has("round_apples") and data.has("balance"), "Ordinary apples and wallet stay visible in the boss context.")
	await _dispose(app)


func test_active_pause_freezes_body_attacks_visuals_and_round_clock() -> void:
	var app = await _new_app()
	_fight(app)
	app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "boss_laser", "warning"))
	app.advance(0.03)
	app._on_pause()
	var actor: Dictionary = app.enemy_director.snapshot()
	var visual: Dictionary = app.enemy_view.animation_snapshot()
	var clock: float = app.round_manager.remaining_seconds
	var cells: Array = app.rules.snake.cells.duplicate()
	app.advance(20.0)
	await _settle()
	_expect(app.enemy_director.snapshot() == actor and app.round_manager.remaining_seconds == clock and app.rules.snake.cells == cells,
		"Pause freezes all section movement, warning timers, player movement and the round clock.")
	_expect(app.enemy_view.animation_snapshot() == visual, "Boss presentation time and visual events also freeze during pause.")
	app.activate("resume")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, clock - 0.01), "Resume does not catch up the paused twenty seconds.")
	await _dispose(app)


func test_actual_apple_growth_wallet_and_fifo_remain_available() -> void:
	var app = await _new_app()
	_fight(app)
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	await _key(app, KEY_DOWN)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1
		and app.round_manager.wallet.balance == 1, "A real boss-round apple grants the unchanged point, growth and wallet credit exactly once.")
	_expect(app.rules.queued_turns() == [Vector2i.LEFT, Vector2i.DOWN], "Apple collection consumes only the first existing FIFO turn.")
	_expect(not app.enemy_director.reserved_cells().has(app.rules.food), "New food avoids all actual and promised boss cells.")
	await _dispose(app)


func test_head_middle_and_tail_contacts_use_existing_death_animation() -> void:
	for section_index in [0, 3, 6]:
		var app = await _new_app()
		_fight(app)
		var corner: Vector2i = app.enemy_director.snapshot().segments[section_index].cell + Vector2i(2, 2)
		app.rules.snake.cells[1] = corner
		app.advance(0.001)
		_expect(app.screen == "dying" and app.board_view.is_dying() and app.rules.phase == Rules.Phase.GAME_OVER
			and app.round_manager.state == Manager.State.GAME_OVER, "Head, middle and tail outer corners use the original body-contact death path.")
		_empty(app, "Death immediately clears the boss and every owned warning/hazard.")
		await _tree.create_timer(0.08).timeout
		await _settle()
		_expect(app.screen == "game_over", "The existing death animation completes into the ordinary Game Over screen.")
		await _dispose(app)


func test_active_laser_and_block_contact_clear_every_owned_attack() -> void:
	for kind in ["boss_laser", "boss_block"]:
		var app = await _new_app()
		_fight(app)
		app.enemy_director.enemy.attacks.append(_attack(app.rules.snake.cells[1], kind))
		app.advance(0.001)
		_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER, "Active beam and block contact kill on any player segment.")
		_empty(app, "Hazard death removes the boss and all other attacks too.")
		await _dispose(app)


func test_exact_deadline_completes_and_round_eleven_starts_normally() -> void:
	var app = await _new_app()
	_fight(app)
	app.round_manager.collect_apple()
	app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "boss_block", "warning"))
	app.advance(app.round_manager.remaining_seconds)
	_expect(app.screen == "boss_finish" and app.round_manager.remaining_seconds == 0.0
		and app.round_manager.completed_rounds == 10 and app.round_manager.wallet.balance == 1,
		"Surviving exactly sixty active seconds uses the normal manual round completion and retains the wallet.")
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.reserved_cells().is_empty()
		and app.enemy_director.snapshot().effect_cells.is_empty(), "Completion immediately removes the model and every lethal attack.")
	_expect(not app.enemy_view.geometry_snapshot().is_empty(), "The harmless completion pose can finish after the model has been removed.")
	app.advance(Balance.FINISH_SECONDS + 0.01)
	await _settle()
	_empty(app, "The bounded closing animation also disappears without advancing the next round.")
	await _next_round(app)
	_expect(app.screen == "playing" and app.round_manager.round_number == 11 and app.round_manager.remaining_seconds == 40.0
		and app.enemy_director.snapshot().enemy_id == "poison", "Round eleven starts with its existing normal opponent and forty-second duration.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.queued_turns().is_empty() and app.round_manager.wallet.balance == 1,
		"The next round resets the Snake while preserving actual earned wallet balance.")
	await _dispose(app)


func test_deadline_wins_over_a_simultaneous_future_collision() -> void:
	var app = await _new_app()
	_fight(app)
	_set_remaining(app, 0.001)
	app.rules.snake.cells.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.elapsed = app.step_seconds() - 0.001
	app.advance(0.001)
	_expect(app.screen == "boss_finish" and not app.board_view.is_dying(), "The precise survival deadline owns its boundary before a future wall collision.")
	await _dispose(app)


func test_all_six_worlds_change_only_presentation() -> void:
	var app = await _new_app()
	_fight(app)
	var before: Dictionary = app.enemy_director.snapshot()
	for background in Worlds.BACKGROUND_IDS:
		app.background_id = background
		app._present_enemies()
		_expect(app.enemy_director.snapshot() == before and not app.enemy_view.geometry_snapshot().is_empty(),
			"All six world forms render without changing exact movement, timers or collision cells.")
		for spot: Vector2i in before.body_cells:
			var probe: Array[Vector2i] = [spot]
			_expect(app.enemy_director.hits_snake(probe), "World art preserves every actual collision cell.")
	await _dispose(app)


func test_restart_and_main_remove_intro_and_every_old_attack() -> void:
	var app = await _new_app()
	_intro(app)
	app.advance(0.5)
	app._on_pause()
	app.activate("restart")
	_expect(app.screen == "playing" and app.round_manager.round_number == 1 and app.enemy_director.snapshot().enemy_id == "mine"
		and app.boss_intro_remaining == 0.0, "Restart abandons the old intro and begins the established fresh run.")
	app._main_menu()
	_fight(app)
	app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "boss_laser"))
	app._on_pause()
	app.activate("main")
	_empty(app, "Returning to the main menu discards every boss attack and reservation.")
	_expect(app.screen == "main" and app.boss_intro_remaining == 0.0, "Main menu retains no deferred intro clock.")
	await _dispose(app)


func test_classic_after_the_boss_retains_original_rules_and_wallet() -> void:
	var app = await _new_app()
	_fight(app)
	app._main_menu()
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_empty(app, "Classic has no boss, laser, block or spawn residue.")
	await _key(app, KEY_UP)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.mode == "classic" and app.rules.score == 1 and app.rules.snake.cells.size() == 4
		and app.rules.snake.direction == Vector2i.UP and app.round_manager.state == Manager.State.IDLE
		and app.round_manager.wallet.balance == 0, "Classic retains its unchanged base movement, input, food and isolated wallet.")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
