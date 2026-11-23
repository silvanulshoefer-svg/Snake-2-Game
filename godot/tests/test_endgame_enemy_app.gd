extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Actual controller, queue, round clock, rendering and isolated SQLite fixtures.
## Synthetic keys exercise the unchanged input router; no human play is claimed.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const IDS := {17: "arsonist", 18: "gravity_core", 19: "summoner"}

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var cases: Array[String] = [
		"test_endgame_test_starts_preserve_fresh_snake_wallet_and_deadline",
		"test_pause_freezes_every_endgame_actor_and_owned_timer",
		"test_deadline_cleans_all_effects_and_progresses_through_reserved_boss",
		"test_every_body_uses_the_existing_death_and_game_over_path",
		"test_active_fire_body_contact_uses_shared_death_path",
		"test_active_creature_body_contact_uses_shared_death_path",
		"test_real_apples_keep_growth_score_wallet_and_fifo",
		"test_all_eighteen_world_variants_preserve_exact_mechanics",
		"test_gravity_head_contact_changes_only_effective_speed_in_each_difficulty",
		"test_gravity_warning_and_body_only_contact_never_accelerate",
		"test_overlapping_gravity_fields_never_stack_or_mutate_fifo",
		"test_gravity_entry_and_exit_on_steps_keep_native_turn_order",
		"test_midstep_gravity_entry_and_exit_preserve_progress_and_visual_pose",
		"test_midstep_field_expiry_restores_speed_at_its_real_boundary",
		"test_gravity_activation_midstep_rescales_without_an_extra_move",
		"test_gravity_hitch_moves_at_most_once_and_round_clock_consumes_real_time",
		"test_pause_retains_gravity_fraction_and_resumes_without_catchup",
		"test_summon_ramp_uses_real_round_time_even_after_a_hitch",
		"test_restart_main_and_classic_clear_gravity_and_all_owned_effects",
	]
	for case_name in cases:
		_case_name = case_name
		var before: int = _failures.size()
		await call(case_name)
		if _failures.size() == before:
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Endgame enemy app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/endgame_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app():
	var app = MainScene.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	_expect(app.database_error.is_empty(), "A dedicated temporary SQLite database must open.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _start(app, number: int) -> void:
	RoundFixture.start(app, number)
	app.rules.food = Vector2i(21, 17)


func _safe_fixture(app) -> void:
	var actor = app.enemy_director.enemy
	actor.cell = Vector2i(2, 2)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	actor._activate(app.rules)
	actor.next_cell = actor.cell
	actor.phase_left = 100.0
	if actor.enemy_id == "arsonist":
		actor._attack_left = 100.0
	elif actor.enemy_id == "gravity_core":
		actor._field_left = 100.0
		actor._relocate_left = 100.0
	else:
		actor._summon_left = 100.0
	app._present_enemies()


func _gravity(app, spot: Vector2i, phase: String = "active", remaining: float = 10.0) -> void:
	app.enemy_director.enemy.effects.append({"cell": spot, "kind": "gravity", "phase": phase,
		"remaining": remaining, "duration": 10.0})


func _creature(app, spot: Vector2i) -> void:
	app.enemy_director.enemy.creatures.append({"id": 99, "cell": spot, "next_cell": spot,
		"heading": Vector2i.RIGHT, "phase": "active", "remaining": 5.0,
		"duration": 5.0, "move_left": 1.0})


func _complete(app) -> void:
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.elapsed = 0.0
	app.advance(0.002)


func _empty(app, detail: String) -> void:
	_expect(app.enemy_director.actors.is_empty() and app.enemy_director.snapshot().effect_cells.is_empty()
		and app.enemy_director.reserved_cells().is_empty() and app.enemy_view.geometry_snapshot().is_empty(), detail)
	_expect(not app.gravity_active and is_equal_approx(app.movement_step_seconds(), app.step_seconds()),
		"Cleanup restores the unchanged base movement interval.")


func _key(app, keycode: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		app.get_viewport().push_input(event, true)
		await _tree.process_frame


func _queue(app) -> void:
	await _key(app, KEY_UP)
	await _key(app, KEY_LEFT)
	await _key(app, KEY_DOWN)
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN], "Three synthetic native turns enter the original FIFO.")


func _pose(app) -> PackedVector2Array:
	app._process(0.0)
	return app.board_view.visual_positions()


func _same_pose(first: PackedVector2Array, second: PackedVector2Array) -> bool:
	if first.size() != second.size():
		return false
	for index in range(first.size()):
		if not first[index].is_equal_approx(second[index]):
			return false
	return true


func test_endgame_test_starts_preserve_fresh_snake_wallet_and_deadline() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_expect(app.screen == "playing" and app.mode == "roguelike" and app.round_manager.round_number == number,
			"The removable existing round picker starts each requested round.")
		_expect(app.enemy_director.snapshot().enemy_id == IDS[number] and app.enemy_director.actors.size() == 1,
			"Exactly the round's requested enemy must be present.")
		_expect(app.rules.snake.cells.size() == 3 and app.rules.score == 0 and app.round_manager.wallet.balance == 0
			and app.round_manager.round_apples == 0 and app.round_manager.remaining_seconds == 40.0,
			"Skipped rounds award no growth/apples/wallet and retain the forty-second deadline.")
		_safe_fixture(app)
		app.advance(0.01)
		_expect(is_equal_approx(app.round_manager.remaining_seconds, 39.99), "Endgame actors cannot change the central round deadline.")
		await _dispose(app)


func test_pause_freezes_every_endgame_actor_and_owned_timer() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		if number == 19:
			_creature(app, Vector2i(8, 6))
		else:
			app.enemy_director.enemy.effects.append({"cell": Vector2i(8, 6), "kind": "fire" if number == 17 else "gravity",
				"phase": "warning", "remaining": 0.1, "duration": 1.0, "group_id": 99})
		app._on_pause()
		var before: Dictionary = app.enemy_director.snapshot()
		var clock: float = app.round_manager.remaining_seconds
		var cells: Array = app.rules.snake.cells.duplicate()
		app.advance(20.0)
		_expect(app.enemy_director.snapshot() == before and app.round_manager.remaining_seconds == clock and app.rules.snake.cells == cells,
			"Pause freezes owners, attacks, warnings, field/creature lifetimes, Snake and round clock.")
		app.activate("resume")
		app.advance(0.01)
		_expect(app.enemy_director.snapshot() != before and is_equal_approx(app.round_manager.remaining_seconds, clock - 0.01),
			"Resume advances every retained independent timer normally.")
		await _dispose(app)


func test_deadline_cleans_all_effects_and_progresses_through_reserved_boss() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		if number == 19:
			_creature(app, Vector2i(8, 6))
		elif number == 18:
			_gravity(app, app.rules.snake.head)
			app._apply_enemy_status()
		else:
			app.enemy_director.enemy.effects.append({"cell": Vector2i(8, 6), "kind": "fire", "phase": "active",
				"remaining": 1.0, "duration": 1.0, "group_id": 99})
		_complete(app)
		_expect(app.screen == "shop", "The deadline still completes each ordinary endgame round.")
		_empty(app, "Completion removes every old body, field and summoned creature.")
		await _next_round(app)
		_expect(app.round_manager.round_number == number + 1 and app.rules.snake.cells.size() == 3,
			"The next round begins with a fresh Snake.")
		_expect(app.enemy_director.snapshot().enemy_id == IDS.get(number + 1, "chaos_hydra"), "Progression selects the next normal enemy or the final Chaos-Hydra.")
		_expect(app.screen == ("boss_intro" if number == 19 else "playing"), "Only progression into round twenty begins the final boss intro.")
		await _dispose(app)


func test_every_body_uses_the_existing_death_and_game_over_path() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		app.rules.snake.cells[1] = app.enemy_director.snapshot().body_cells.back()
		app.advance(0.001)
		_expect(app.screen == "dying" and app.board_view.is_dying() and app.rules.phase == Rules.Phase.GAME_OVER
			and app.round_manager.state == Manager.State.GAME_OVER, "Every occupied body corner uses the existing shared body-contact death path.")
		_empty(app, "Death clears the owning actor and every effect.")
		await _tree.create_timer(0.08).timeout
		await _settle()
		_expect(app.screen == "game_over", "The existing death animation completes into the original Game Over screen.")
		await _dispose(app)


func test_active_fire_body_contact_uses_shared_death_path() -> void:
	var app = await _new_app()
	_start(app, 17)
	_safe_fixture(app)
	app.enemy_director.enemy.effects.append({"cell": app.rules.snake.cells[1], "kind": "fire", "phase": "active",
		"remaining": 1.0, "duration": 1.0, "group_id": 99})
	app.advance(0.001)
	_expect(app.screen == "dying" and app.board_view.is_dying() and app.round_manager.state == Manager.State.GAME_OVER,
		"Existing active fire touching a middle segment enters the shared death path.")
	_empty(app, "Fire death also clears the rest of the fire areas.")
	await _dispose(app)


func test_active_creature_body_contact_uses_shared_death_path() -> void:
	var app = await _new_app()
	_start(app, 19)
	_safe_fixture(app)
	_creature(app, app.rules.snake.cells[1])
	app.advance(0.001)
	_expect(app.screen == "dying" and app.board_view.is_dying() and app.round_manager.state == Manager.State.GAME_OVER,
		"A summoned creature touching a middle segment enters the shared death path.")
	_empty(app, "Creature death clears the owner and all its other creatures.")
	await _dispose(app)


func test_real_apples_keep_growth_score_wallet_and_fifo() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		await _queue(app)
		app.rules.food = app.rules.snake.head + Vector2i.UP
		app.advance(app.step_seconds())
		_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1
			and app.round_manager.wallet.balance == 1, "Real apples keep the original one-time growth, score and wallet credit in every new round.")
		_expect(app.rules.queued_turns() == [Vector2i.LEFT, Vector2i.DOWN], "Eating consumes exactly the current native FIFO turn.")
		_expect(not app.enemy_director.reserved_cells().has(app.rules.food), "Replacement apples avoid full bodies, fields and creatures.")
		await _dispose(app)


func test_all_eighteen_world_variants_preserve_exact_mechanics() -> void:
	for number in IDS:
		var app = await _new_app()
		_start(app, number)
		_safe_fixture(app)
		var before: Dictionary = app.enemy_director.snapshot()
		for background in Catalog.BACKGROUND_IDS:
			app.background_id = background
			app._present_enemies()
			_expect(app.enemy_director.snapshot() == before and not app.enemy_view.geometry_snapshot().is_empty(),
				"Every world renders the actor without changing grid, warning, effect or timer state.")
			for spot: Vector2i in before.body_cells:
				var probe: Array[Vector2i] = [spot]
				_expect(app.enemy_director.hits_snake(probe), "Every world's appearance preserves each exact body collision cell.")
		await _dispose(app)


func test_gravity_head_contact_changes_only_effective_speed_in_each_difficulty() -> void:
	for entry: Array in [["easy", 0.18], ["normal", 0.12], ["hard", 0.075]]:
		var app = await _new_app()
		app.difficulty = entry[0]
		_start(app, 18)
		_safe_fixture(app)
		var base: float = entry[1]
		_expect(is_equal_approx(app.step_seconds(), base) and is_equal_approx(app.movement_step_seconds(), base),
			"Each difficulty retains its original base grid interval before contact.")
		_gravity(app, app.rules.snake.head)
		app._apply_enemy_status()
		_expect(app.gravity_active and is_equal_approx(app.movement_step_seconds(), base / Balance.GRAVITY_SPEED_FACTOR)
			and is_equal_approx(app.step_seconds(), base), "Active head contact changes the effective interval by exactly one configured multiplier.")
		await _dispose(app)


func test_gravity_warning_and_body_only_contact_never_accelerate() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	_gravity(app, app.rules.snake.cells[1])
	_gravity(app, app.rules.snake.head, "warning")
	app._apply_enemy_status()
	_expect(not app.gravity_active and is_equal_approx(app.movement_step_seconds(), app.step_seconds()),
		"A body-only active field and a head warning cannot accelerate the Snake.")
	await _dispose(app)


func test_overlapping_gravity_fields_never_stack_or_mutate_fifo() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	await _queue(app)
	_gravity(app, app.rules.snake.head)
	_gravity(app, app.rules.snake.head)
	for repeat in range(12):
		app._apply_enemy_status()
	_expect(app.gravity_active and is_equal_approx(app.movement_step_seconds(), app.step_seconds() / Balance.GRAVITY_SPEED_FACTOR),
		"Repeated contacts and overlapping fields cannot compound acceleration.")
	_expect(app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]
		and app.rules.snake.direction == Vector2i.RIGHT, "Applying gravity cannot flush, consume or reorder the existing native FIFO.")
	await _dispose(app)


func test_gravity_entry_and_exit_on_steps_keep_native_turn_order() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	await _queue(app)
	var start: Vector2i = app.rules.snake.head
	_gravity(app, start + Vector2i.UP)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == start + Vector2i.UP and app.gravity_active and app.rules.snake.direction == Vector2i.UP,
		"Head entry at the first movement tick enables gravity immediately.")
	_expect(app.rules.queued_turns() == [Vector2i.LEFT, Vector2i.DOWN], "Entry consumes only the scheduled first turn.")
	app.advance(app.movement_step_seconds())
	_expect(app.rules.snake.head == start + Vector2i.UP + Vector2i.LEFT and not app.gravity_active,
		"The next queued step leaves the single active field and immediately restores normal speed.")
	_expect(app.rules.queued_turns() == [Vector2i.DOWN] and app.rules.snake.direction == Vector2i.LEFT,
		"The second turn executes once and leaves the third turn in order.")
	await _dispose(app)


func test_midstep_gravity_entry_and_exit_preserve_progress_and_visual_pose() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	app.advance(app.step_seconds())
	app.advance(app.step_seconds() * 0.35)
	await _queue(app)
	var head: Vector2i = app.rules.snake.head
	var before: PackedVector2Array = _pose(app)
	var progress: float = app.elapsed / app.movement_step_seconds()
	_gravity(app, head)
	app._apply_enemy_status()
	_expect(is_equal_approx(app.elapsed / app.movement_step_seconds(), progress) and _same_pose(before, _pose(app)),
		"Midstep entry preserves normalized interpolation progress and every segment's visual position.")
	app.enemy_director.enemy.effects.clear()
	app._apply_enemy_status()
	_expect(is_equal_approx(app.elapsed / app.movement_step_seconds(), progress) and _same_pose(before, _pose(app)),
		"Midstep exit also preserves progress without a visual backward jump.")
	_expect(app.rules.snake.head == head and app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN],
		"Changing speed in either direction performs no grid move and alters no queued turn.")
	await _dispose(app)


func test_midstep_field_expiry_restores_speed_at_its_real_boundary() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	await _queue(app)
	app.elapsed = 0.03
	var head: Vector2i = app.rules.snake.head
	_gravity(app, head, "active", 0.015)
	app._apply_enemy_status()
	app.advance(0.02)
	var expected_elapsed: float = 0.03 + 0.015 * Balance.GRAVITY_SPEED_FACTOR + 0.005
	_expect(not app.gravity_active and is_equal_approx(app.elapsed, expected_elapsed),
		"Expiry inside a frame restores the interval at that boundary and preserves elapsed fractional progress.")
	_expect(app.rules.snake.head == head and app.rules.queued_turns() == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN],
		"Expiry before the next step cannot trigger an extra move or consume buffered input.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 39.98), "Round time advances by real seconds independently of gravity speed.")
	await _dispose(app)


func test_gravity_activation_midstep_rescales_without_an_extra_move() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	app.elapsed = 0.025
	var head: Vector2i = app.rules.snake.head
	_gravity(app, head, "warning", 0.01)
	app.advance(0.015)
	var expected_elapsed: float = (0.025 + 0.01) / Balance.GRAVITY_SPEED_FACTOR + 0.005
	_expect(app.gravity_active and is_equal_approx(app.elapsed, expected_elapsed) and app.rules.snake.head == head,
		"A warning activating midstep applies exactly one interval rescale at its own timer boundary.")
	await _dispose(app)


func test_gravity_hitch_moves_at_most_once_and_round_clock_consumes_real_time() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	await _queue(app)
	_gravity(app, app.rules.snake.head, "active", 0.015)
	var start: Vector2i = app.rules.snake.head
	app.advance(1.0)
	var turns: Array[Vector2i] = app.rules.queued_turns()
	_expect((app.rules.snake.head == start and turns == [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN])
		or (app.rules.snake.head == start + Vector2i.UP and turns == [Vector2i.LEFT, Vector2i.DOWN]),
		"A stalled frame performs at most one scheduled movement and cannot drain buffered turns.")
	_expect(not app.gravity_active and is_equal_approx(app.round_manager.remaining_seconds, 39.0),
		"The field expires and the round consumes the entire real stalled second.")
	await _dispose(app)


func test_pause_retains_gravity_fraction_and_resumes_without_catchup() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	_gravity(app, app.rules.snake.head)
	app._apply_enemy_status()
	app.advance(app.movement_step_seconds() * 0.4)
	var elapsed: float = app.elapsed
	var interval: float = app.movement_step_seconds()
	var state: Dictionary = app.enemy_director.snapshot()
	var head: Vector2i = app.rules.snake.head
	app._on_pause()
	app.advance(10.0)
	_expect(app.gravity_active and app.elapsed == elapsed and app.movement_step_seconds() == interval
		and app.enemy_director.snapshot() == state, "Pause retains active gravity, fractional motion and every field lifetime exactly.")
	app.activate("resume")
	app.advance(interval * 0.2)
	_expect(app.rules.snake.head == head and is_equal_approx(app.elapsed, elapsed + interval * 0.2),
		"Resume continues the remaining fractional step without pause catch-up.")
	await _dispose(app)


func test_summon_ramp_uses_real_round_time_even_after_a_hitch() -> void:
	var app = await _new_app()
	_start(app, 19)
	_safe_fixture(app)
	var initial: float = app.enemy_director.enemy.summon_interval_seconds()
	app.advance(10.0)
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 30.0)
		and app.enemy_director.enemy.summon_interval_seconds() < initial,
		"Summon frequency follows full real round time even when body simulation is hitch-capped.")
	var before: float = app.enemy_director.enemy.summon_interval_seconds()
	app._on_pause()
	app.advance(10.0)
	_expect(app.enemy_director.enemy.summon_interval_seconds() == before, "Paused time cannot advance the difficulty ramp.")
	await _dispose(app)


func test_restart_main_and_classic_clear_gravity_and_all_owned_effects() -> void:
	var app = await _new_app()
	_start(app, 18)
	_safe_fixture(app)
	_gravity(app, app.rules.snake.head)
	app._apply_enemy_status()
	app._on_pause()
	app.activate("restart")
	_expect(app.round_manager.round_number == 1 and app.enemy_director.snapshot().enemy_id == "mine"
		and not app.gravity_active and is_equal_approx(app.movement_step_seconds(), app.step_seconds()),
		"Restart removes old gravity and begins the existing first round.")
	app._on_pause()
	app.activate("main")
	_empty(app, "The main menu clears every endgame actor, field and creature.")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	_empty(app, "Classic mode contains no enemy or gravity residue.")
	await _key(app, KEY_UP)
	app.rules.food = app.rules.snake.head + Vector2i.UP
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP and app.rules.score == 1 and app.rules.snake.cells.size() == 4
		and app.round_manager.wallet.balance == 0 and app.round_manager.state == Manager.State.IDLE,
		"Classic input, base tempo, food/growth and isolated wallet remain unchanged after endgame play.")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
