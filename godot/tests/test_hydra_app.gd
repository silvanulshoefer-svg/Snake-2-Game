extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Final-boss integration through the real Main scene and isolated stores.
## Synthetic time and keys test transitions; they do not claim a human playthrough.

const Main = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Worlds = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Balance = preload("res://scripts/enemies/hydra_balance.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for case_name in [
		"test_only_twentieth_round_enters_the_final_intro",
		"test_intro_freezes_player_collisions_input_and_full_clock",
		"test_three_second_intro_discards_overshoot_before_the_full_fight",
		"test_button_enter_and_space_skip_to_the_full_deadline",
		"test_native_intro_pause_retains_every_timer_and_resumes_intro",
		"test_native_intro_directions_leave_no_delayed_turns",
		"test_nineteenth_round_transition_resets_length_but_preserves_apples",
		"test_phase_boundaries_follow_the_independent_round_clock",
		"test_final_hud_depletes_with_time_and_exposes_real_currency",
		"test_active_pause_freezes_model_visuals_snake_and_clock",
		"test_actual_apple_growth_wallet_and_fifo_are_preserved",
		"test_core_and_each_head_contact_use_the_existing_death_path",
		"test_every_active_attack_type_uses_existing_death_and_cleans_all",
		"test_surviving_exactly_sixty_seconds_clears_attacks_then_dissolves",
		"test_final_deadline_precedes_a_simultaneous_future_wall_collision",
		"test_closing_sequence_ignores_turns_and_stale_next_round_actions",
		"test_pause_freezes_the_closing_sequence_and_resumes_it",
		"test_victory_has_exact_final_copy_statistics_and_two_run_actions",
		"test_victory_cannot_advance_to_round_twenty_one",
		"test_victory_restart_starts_a_clean_first_round",
		"test_main_menu_removes_intro_attacks_and_closing_residue",
		"test_all_six_worlds_leave_collision_and_actor_state_unchanged",
		"test_machine_worm_intro_and_normal_eleventh_round_are_retained",
		"test_classic_after_hydra_keeps_original_movement_food_and_wallet",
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
		_failures.append("Hydra app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/hydra_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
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
	_expect(app.database_error.is_empty(), "Only a temporary isolated SQLite file is opened.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _intro(app) -> void:
	RoundFixture.start(app, 20)


func _fight(app) -> void:
	_intro(app)
	_expect(app.screen == "boss_intro", "The test picker must really enter the final intro before its explicit skip.")
	app.activate("skip_boss_intro")
	_expect(app.screen == "playing" and app.enemy_director.snapshot().phase == "active", "An explicit skip begins the active Hydra.")


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _empty_model(app, detail: String) -> void:
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.reserved_cells().is_empty()
		and app.enemy_director.snapshot().effect_cells.is_empty(), detail)


func _empty(app, detail: String) -> void:
	_empty_model(app, detail)
	_expect(app.enemy_view.geometry_snapshot().is_empty(), "No old boss geometry remains: " + detail)


func _set_remaining(app, remaining: float) -> void:
	app.round_manager._elapsed_seconds = 60.0 - remaining
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = remaining
	app.elapsed = 0.0


func _attack(spot: Vector2i, kind: String, phase: String = "active") -> Dictionary:
	return {"id": 8001, "head_id": 1 if kind == "hydra_area" else 3,
		"kind": kind, "cells": [spot], "future_cells": [spot], "blocks": [], "phase": phase,
		"remaining": 1.0, "duration": 1.0, "warning_duration": 1.0,
		"origin": Vector2i(3, 3), "axis": Vector2.RIGHT}


func _finish(app) -> void:
	app.advance(app.round_manager.remaining_seconds)
	_expect(app.screen == "final_boss_finish", "The final timer opens its own harmless closing sequence before victory.")
	app.advance(Balance.FINISH_SECONDS + 0.01)
	await _settle()
	_expect(app.screen == "victory", "The bounded Hydra dissolution opens the final victory screen.")


func _label_texts(node: Node) -> Array[String]:
	var result: Array[String] = []
	if node is Label:
		result.append(node.text)
	for child in node.get_children():
		result.append_array(_label_texts(child))
	return result


func test_only_twentieth_round_enters_the_final_intro() -> void:
	var app = await _new_app()
	_intro(app)
	_expect(app.screen == "boss_intro" and app.mode == "roguelike" and app.round_manager.round_number == 20,
		"Only the final requested boss round enters this final intro.")
	_expect(app.enemy_director.actors.size() == 1 and app.enemy_director.snapshot().enemy_id == "chaos_hydra",
		"The final boss replaces the twentieth normal actor, with no extra boss.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.score == 0 and app.rules.queued_turns().is_empty()
		and app.round_manager.wallet.balance == 0 and app.round_manager.remaining_seconds == 60.0,
		"A test start has ordinary initial Snake length, zero currency and sixty future active seconds.")
	app._main_menu()
	RoundFixture.start(app, 19)
	_expect(app.screen == "playing" and app.enemy_director.snapshot().enemy_id == "summoner",
		"The existing nineteenth opponent receives no Hydra intro.")
	await _dispose(app)


func test_intro_freezes_player_collisions_input_and_full_clock() -> void:
	var app = await _new_app()
	_intro(app)
	var state: Dictionary = app.enemy_director.snapshot()
	var cells: Array = app.rules.snake.cells.duplicate()
	app._on_direction(Vector2i.UP)
	app.advance(1.0)
	_expect(app.screen == "boss_intro" and app.rules.snake.cells == cells and app.rules.queued_turns().is_empty(),
		"The player cannot move or buffer directions during the staged intro.")
	_expect(app.round_manager.remaining_seconds == 60.0 and app.elapsed == 0.0
		and app.enemy_director.snapshot().body_cells == state.body_cells,
		"The fight clock and real collision geometry remain frozen throughout materialization.")
	var probes: Array[Vector2i] = []
	probes.assign(state.body_cells)
	_expect(not app.enemy_director.hits_snake(probes), "Every intro body/head collision query is harmless.")
	await _dispose(app)


func test_three_second_intro_discards_overshoot_before_the_full_fight() -> void:
	var app = await _new_app()
	_intro(app)
	var duration: float = app.boss_intro_remaining
	_expect(is_equal_approx(duration, 3.0), "The final intro uses its configured three seconds.")
	app.advance(duration - 0.01)
	_expect(app.screen == "boss_intro" and app.round_manager.remaining_seconds == 60.0, "No active time is consumed before the intro ends.")
	app.advance(0.02)
	_expect(app.screen == "playing" and app.round_manager.remaining_seconds == 60.0,
		"Crossing the intro boundary discards frame overshoot instead of shortening the fight.")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 59.99), "The clock begins only on subsequent active time.")
	await _dispose(app)


func test_button_enter_and_space_skip_to_the_full_deadline() -> void:
	for skip_key in [0, KEY_ENTER, KEY_SPACE]:
		var app = await _new_app()
		_intro(app)
		app.advance(0.5)
		if skip_key == 0:
			app.activate("skip_boss_intro")
		else:
			await _key(app, skip_key)
		_expect(app.screen == "playing" and app.boss_intro_remaining == 0.0 and app.round_manager.remaining_seconds == 60.0,
			"Both visible action and native skip keys start the full active duration.")
		_expect(app.rules.queued_turns().is_empty() and app.enemy_director.snapshot().body_lethal,
			"Skipping creates a lethal boss without leftover directions.")
		await _dispose(app)


func test_native_intro_pause_retains_every_timer_and_resumes_intro() -> void:
	for pause_key in [KEY_ESCAPE, KEY_P]:
		var app = await _new_app()
		_intro(app)
		app.advance(0.7)
		await _key(app, pause_key)
		var remaining: float = app.boss_intro_remaining
		var state: Dictionary = app.enemy_director.snapshot()
		app.advance(100.0)
		_expect(app.screen == "pause" and app.boss_intro_remaining == remaining
			and app.round_manager.remaining_seconds == 60.0 and app.enemy_director.snapshot() == state,
			"Pausing the final intro retains real bodies, full deadline and exact intro remainder.")
		app.activate("resume")
		_expect(app.screen == "boss_intro", "Resume returns to the partially completed final intro.")
		app.advance(0.1)
		_expect(is_equal_approx(app.boss_intro_remaining, remaining - 0.1), "Intro resumes without catching up paused wall time.")
		await _dispose(app)


func test_native_intro_directions_leave_no_delayed_turns() -> void:
	var app = await _new_app()
	_intro(app)
	for keycode in [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_W, KEY_A, KEY_S]:
		await _key(app, keycode)
	_expect(app.rules.queued_turns().is_empty() and app.rules.snake.direction == Vector2i.RIGHT,
		"Native direction inputs cannot bank turns during the final intro.")
	app.activate("skip_boss_intro")
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.RIGHT and app.rules.queued_turns().is_empty(), "The first active step uses the normal initial heading.")
	await _dispose(app)


func test_nineteenth_round_transition_resets_length_but_preserves_apples() -> void:
	var app = await _new_app()
	RoundFixture.start(app, 19)
	app.round_manager.collect_apple()
	app.rules.snake.cells.append(Vector2i(8, 10))
	app.advance(app.round_manager.remaining_seconds)
	await _next_round(app)
	_expect(app.screen == "boss_intro" and app.round_manager.round_number == 20
		and app.rules.snake.cells.size() == 3 and app.rules.score == 0 and app.rules.queued_turns().is_empty(),
		"The real nineteenth-to-final transition begins an intro with an ordinary fresh Snake.")
	_expect(app.round_manager.wallet.balance == 1 and app.round_manager.wallet.total_collected == 1
		and app.round_manager.round_apples == 0 and app.round_manager.remaining_seconds == 60.0,
		"Only round-local length/apples reset; actual run currency remains.")
	await _dispose(app)


func test_phase_boundaries_follow_the_independent_round_clock() -> void:
	var app = await _new_app()
	_fight(app)
	app.advance(19.99)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 40.01) and app.enemy_director.snapshot().boss_phase == 1,
		"A hitch consumes full real round time without crossing the phase early.")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 40.0) and app.enemy_director.snapshot().boss_phase == 2,
		"The Chaos phase begins at exactly forty remaining seconds.")
	app.advance(20.0)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 20.0) and app.enemy_director.snapshot().boss_phase == 3,
		"Total Chaos begins at exactly twenty seconds even when movement is hitch-capped.")
	await _dispose(app)


func test_final_hud_depletes_with_time_and_exposes_real_currency() -> void:
	var app = await _new_app()
	_fight(app)
	var data: Dictionary = app.context()
	_expect(data.boss_name == "CHAOS-HYDRA" and data.boss_title == "FINAL BOSS" and data.boss_phase == 1
		and is_equal_approx(float(data.boss_progress), 1.0), "The final HUD identifies the invulnerable opponent and full survival time.")
	app.advance(20.0)
	data = app.context()
	_expect(data.boss_phase == 2 and data.time_text == "00:40" and is_equal_approx(float(data.boss_progress), 2.0 / 3.0),
		"The bar tracks remaining time, without a damage or life mechanic.")
	_expect(data.has("round_apples") and data.has("balance") and data.has("total_apples"), "The existing currency and collection counters stay present.")
	await _dispose(app)


func test_active_pause_freezes_model_visuals_snake_and_clock() -> void:
	var app = await _new_app()
	_fight(app)
	app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "hydra_area", "warning"))
	app.enemy_director.enemy.projectiles.append({"id": 901, "group_id": 900,
		"cell": Vector2i.ZERO, "previous_cell": Vector2i.ZERO, "next_cell": Vector2i.RIGHT,
		"heading": Vector2i.RIGHT, "axis": Vector2.RIGHT, "phase": "active",
		"remaining": 1.0, "duration": 1.0, "move_seconds": 1.0, "move_left": 1.0,
		"path": [Vector2i.ZERO, Vector2i.RIGHT], "path_index": 0})
	app.enemy_director.enemy.summons.append({"id": 902, "group_id": 903,
		"cell": Vector2i(3, 0), "previous_cell": Vector2i(3, 0), "next_cell": Vector2i(4, 0),
		"heading": Vector2i.RIGHT, "phase": "active", "remaining": 3.0, "duration": 3.0,
		"move_seconds": 1.0, "move_left": 1.0})
	app.advance(0.03)
	app._on_pause()
	var actor: Dictionary = app.enemy_director.snapshot()
	var visual: Dictionary = app.enemy_view.animation_snapshot()
	var cells: Array = app.rules.snake.cells.duplicate()
	var clock: float = app.round_manager.remaining_seconds
	_expect(actor.projectiles.size() == 1 and actor.summons.size() == 1,
		"The pause observation includes a real active shot and creature as well as a pending field.")
	app.advance(40.0)
	await _settle()
	_expect(app.enemy_director.snapshot() == actor and app.rules.snake.cells == cells and app.round_manager.remaining_seconds == clock,
		"Paused wall time cannot change attack clocks, bodies, Snake or fight time.")
	_expect(app.enemy_view.animation_snapshot() == visual, "Independent head and attack presentation also freezes.")
	app.activate("resume")
	app.advance(0.01)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, clock - 0.01), "Resume consumes only new active time.")
	await _dispose(app)


func test_actual_apple_growth_wallet_and_fifo_are_preserved() -> void:
	var app = await _new_app()
	_fight(app)
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	await _key(app, KEY_DOWN)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1
		and app.round_manager.wallet.balance == 1, "A real final-round apple grows and credits the ordinary score/wallet exactly once.")
	_expect(app.rules.queued_turns() == [Vector2i.LEFT, Vector2i.DOWN], "Eating consumes exactly one of the three ordinary FIFO turns.")
	_expect(not app.enemy_director.reserved_cells().has(app.rules.food), "Replacement food avoids every actual and promised boss cell.")
	await _dispose(app)


func test_core_and_each_head_contact_use_the_existing_death_path() -> void:
	for part in range(4):
		var app = await _new_app()
		_fight(app)
		var state: Dictionary = app.enemy_director.snapshot()
		var region: Dictionary = state.core if part == 0 else state.heads[part - 1]
		app.rules.snake.cells[1] = region.cell + region.size - Vector2i.ONE
		app.advance(0.001)
		_expect(app.screen == "dying" and app.board_view.is_dying() and app.rules.phase == Rules.Phase.GAME_OVER
			and app.round_manager.state == Manager.State.GAME_OVER, "Core and all three head corners kill on a trailing Snake segment.")
		_empty(app, "Body contact clears every model attack and warning immediately.")
		await _tree.create_timer(0.08).timeout
		await _settle()
		_expect(app.screen == "game_over", "The established death animation still opens ordinary Game Over.")
		await _dispose(app)


func test_every_active_attack_type_uses_existing_death_and_cleans_all() -> void:
	for kind in ["hydra_area", "hydra_block", "hydra_projectile", "hydra_summon"]:
		var app = await _new_app()
		_fight(app)
		var actor = app.enemy_director.enemy
		var spot: Vector2i = app.rules.snake.cells[1]
		if kind == "hydra_area":
			actor.attacks.append(_attack(spot, kind))
		elif kind == "hydra_block":
			var attack: Dictionary = _attack(spot, "hydra_summon")
			attack.blocks = [spot]
			attack.spawn_cells = []
			attack.block_left = 1.0
			attack.summon_seconds = 0.8
			actor.attacks.append(attack)
		else:
			var entity: Dictionary = {"id": 8002, "group_id": 8001, "cell": spot, "previous_cell": spot,
				"next_cell": spot + Vector2i.RIGHT, "heading": Vector2i.RIGHT, "phase": "active",
				"remaining": 2.0, "duration": 2.0, "move_seconds": 0.5, "move_left": 0.5, "move_progress": 0.0,
				"axis": Vector2.RIGHT, "path": [spot, spot + Vector2i.RIGHT], "path_index": 0}
			if kind == "hydra_projectile":
				actor.projectiles.append(entity)
			else:
				actor.summons.append(entity)
		app.advance(0.001)
		_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER, "Every active hazard and creature can kill on any segment.")
		_empty(app, "Every death type removes all boss-owned models and effects.")
		await _dispose(app)


func test_surviving_exactly_sixty_seconds_clears_attacks_then_dissolves() -> void:
	var app = await _new_app()
	_fight(app)
	app.round_manager.collect_apple()
	app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "hydra_area", "warning"))
	app.advance(60.0)
	_expect(app.screen == "final_boss_finish" and app.round_manager.remaining_seconds == 0.0
		and app.round_manager.completed_rounds == 20 and app.round_manager.state == Manager.State.VICTORY,
		"Exactly sixty active seconds record final victory once and start the special closing sequence.")
	_empty_model(app, "All dangerous attacks and every food reservation stop at the deadline.")
	_expect(not app.enemy_view.geometry_snapshot().is_empty(), "A harmless copied Hydra pose remains for the bounded dissolution.")
	app.advance(Balance.FINISH_SECONDS - 0.01)
	_expect(app.screen == "final_boss_finish" and app.round_manager.wallet.balance == 1, "The final pose lasts its full duration without losing currency.")
	app.advance(0.02)
	await _settle()
	_expect(app.screen == "victory", "The completed dissolution opens the unique final victory screen.")
	_empty(app, "No boss geometry or model survives the final completion.")
	await _dispose(app)


func test_final_deadline_precedes_a_simultaneous_future_wall_collision() -> void:
	var app = await _new_app()
	_fight(app)
	_set_remaining(app, 0.001)
	app.rules.snake.cells.assign([Vector2i(23, 10), Vector2i(22, 10), Vector2i(21, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.elapsed = app.step_seconds() - 0.001
	app.advance(0.001)
	_expect(app.screen == "final_boss_finish" and not app.board_view.is_dying(), "The exact final deadline wins over a future wall arrival at the same boundary.")
	await _dispose(app)


func test_closing_sequence_ignores_turns_and_stale_next_round_actions() -> void:
	var app = await _new_app()
	_fight(app)
	app.advance(60.0)
	var cells: Array = app.rules.snake.cells.duplicate()
	for action in ["next_round", "next_round", "play", "roguelike", "skip_boss_intro"]:
		app.activate(action)
	app._on_direction(Vector2i.UP)
	app.advance(0.1)
	_expect(app.screen == "final_boss_finish" and app.round_manager.round_number == 20
		and app.rules.snake.cells == cells and app.rules.queued_turns().is_empty(), "Closing presentation cannot start a new round or bank player movement.")
	_empty_model(app, "Stale input cannot recreate a defeated final boss or projectile.")
	await _dispose(app)


func test_pause_freezes_the_closing_sequence_and_resumes_it() -> void:
	var app = await _new_app()
	_fight(app)
	app.advance(60.0)
	app.advance(0.2)
	app._on_pause()
	var visual: Dictionary = app.enemy_view.animation_snapshot()
	var remaining: float = app._boss_finish_remaining
	app.advance(100.0)
	await _settle()
	_expect(app.screen == "pause" and app._boss_finish_remaining == remaining
		and app.enemy_view.animation_snapshot() == visual, "Pause also freezes the final dissolution timer and all presentation clocks.")
	app.activate("resume")
	_expect(app.screen == "final_boss_finish", "Resume returns to the incomplete final dissolution.")
	app.advance(remaining + 0.01)
	await _settle()
	_expect(app.screen == "victory", "Only resumed active presentation time completes the final scene.")
	await _dispose(app)


func test_victory_has_exact_final_copy_statistics_and_two_run_actions() -> void:
	var app = await _new_app()
	_fight(app)
	app.round_manager.collect_apple()
	app.round_manager.collect_apple()
	await _finish(app)
	var texts: Array[String] = _label_texts(app.menus)
	_expect(texts.has("ROGUELIKE ABGESCHLOSSEN") and texts.has("ALLE 20 RUNDEN ÜBERLEBT!"), "The final screen uses both requested distinct victory messages.")
	var data: Dictionary = app.context()
	_expect(bool(data.get("final_boss_victory", false)) and data.total_apples == 2 and data.balance == 2
		and data.completed_rounds == 20, "Victory reports only actual recorded collection, wallet and survived rounds.")
	_expect(app.menus.action_buttons.has("restart") and app.menus.action_buttons.has("main")
		and not app.menus.action_buttons.has("next_round"), "Final victory offers a new run and Main, with no next-round control.")
	await _dispose(app)


func test_victory_cannot_advance_to_round_twenty_one() -> void:
	var app = await _new_app()
	_fight(app)
	await _finish(app)
	for action in ["next_round", "next_round", "resume", "play", "roguelike", "skip_boss_intro"]:
		app.activate(action)
	app.advance(9999.0)
	_expect(app.screen == "victory" and app.round_manager.round_number == 20
		and app.round_manager.completed_rounds == 20, "No duplicate action or later frame can produce a twenty-first round.")
	_empty(app, "The final victory remains free of enemies and attack effects.")
	await _dispose(app)


func test_victory_restart_starts_a_clean_first_round() -> void:
	var app = await _new_app()
	_fight(app)
	app.round_manager.collect_apple()
	await _finish(app)
	app.activate("restart")
	_expect(app.screen == "playing" and app.round_manager.round_number == 1 and app.enemy_director.snapshot().enemy_id == "mine",
		"Replay starts the ordinary first round, never a repeated twentieth round.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.queued_turns().is_empty() and app.round_manager.wallet.balance == 0
		and app.round_manager.wallet.total_collected == 0 and app.boss_intro_remaining == 0.0 and app._boss_finish_remaining == 0.0,
		"Replay clears the final boss, old input, presentation clocks and previous run currency.")
	await _dispose(app)


func test_main_menu_removes_intro_attacks_and_closing_residue() -> void:
	for stage in ["intro", "active", "finish", "victory"]:
		var app = await _new_app()
		_intro(app)
		if stage != "intro":
			app.activate("skip_boss_intro")
			app.enemy_director.enemy.attacks.append(_attack(Vector2i(8, 5), "hydra_area", "warning"))
		if stage in ["finish", "victory"]:
			app.advance(60.0)
		if stage == "victory":
			app.advance(Balance.FINISH_SECONDS + 0.01)
		if stage != "victory":
			app._on_pause()
		app.activate("main")
		_expect(app.screen == "main" and app.mode == "classic" and app.round_manager.state == Manager.State.IDLE
			and app.boss_intro_remaining == 0.0 and app._boss_finish_remaining == 0.0, "Main abandons every stage of the final encounter cleanly.")
		_empty(app, "Main removes all final boss models, hazards and closing visuals.")
		await _dispose(app)


func test_all_six_worlds_leave_collision_and_actor_state_unchanged() -> void:
	var app = await _new_app()
	_fight(app)
	var state: Dictionary = app.enemy_director.snapshot()
	for background in Worlds.BACKGROUND_IDS:
		app.background_id = background
		app._present_enemies()
		_expect(app.enemy_director.snapshot() == state and not app.enemy_view.geometry_snapshot().is_empty(), "All six Hydra variants preserve exact gameplay data.")
		for spot: Vector2i in state.body_cells:
			var probes: Array[Vector2i] = [spot]
			_expect(app.enemy_director.hits_snake(probes), "Every world keeps the same complete core and head collision cells.")
	await _dispose(app)


func test_machine_worm_intro_and_normal_eleventh_round_are_retained() -> void:
	var app = await _new_app()
	RoundFixture.start(app, 10)
	_expect(app.screen == "boss_intro" and is_equal_approx(app.boss_intro_remaining, 2.4)
		and app.enemy_director.snapshot().enemy_id == "machine_worm" and app.enemy_director.snapshot().segments.size() == 7,
		"The first boss retains its own intro duration and seven-part body.")
	app.activate("skip_boss_intro")
	app.advance(60.0)
	_expect(app.screen == "boss_finish", "The machine worm retains its harmless closing sequence before the shop, never final victory.")
	app.advance(preload("res://scripts/enemies/boss_balance.gd").FINISH_SECONDS)
	_expect(app.screen == "shop", "The first boss reaches its shop before round eleven.")
	await _next_round(app)
	_expect(app.screen == "playing" and app.round_manager.round_number == 11 and app.enemy_director.snapshot().enemy_id == "poison",
		"Its original eleventh-round follow-up remains intact.")
	await _dispose(app)


func test_classic_after_hydra_keeps_original_movement_food_and_wallet() -> void:
	var app = await _new_app()
	_fight(app)
	app._main_menu()
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_empty(app, "Classic has no final boss or attack residue.")
	await _key(app, KEY_UP)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.mode == "classic" and app.rules.score == 1 and app.rules.snake.cells.size() == 4
		and app.rules.snake.direction == Vector2i.UP and app.round_manager.state == Manager.State.IDLE
		and app.round_manager.wallet.balance == 0, "Classic keeps the original movement, food, growth and separate empty run wallet.")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
