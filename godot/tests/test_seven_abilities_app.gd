extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Main-scene contracts: real clocks, collision priority and shared food owner.
const Main = preload("res://scenes/main.tscn")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Hunter = preload("res://scripts/enemies/projectile_hunter_enemy.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String
var _paths: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_timed_forecast", "test_auto_abilities", "test_auto_rewind_before_wall", "test_auto_rewind_before_shield", "test_only_owned_digits_and_shift_activate", "test_menu_pause_echo_and_reserved_seven",
		"test_frost_all_levels_and_exact_expiry", "test_frost_keeps_body_lethal_and_projectiles_live",
		"test_slow_half_enemy_clock_normal_player_and_round", "test_slow_duration_cooldown_and_pause",
		"test_frost_slow_combination_does_not_stack_twice", "test_shock_is_immediate_and_preserves_active_fields",
		"test_rewind_all_three_distances_continuous_body_and_no_rewards", "test_rewind_no_history_no_charge",
		"test_rewind_unsafe_target_uses_nearest_saved_safe_pose", "test_rewind_no_safe_route_no_charge",
		"test_rewind_growth_preserves_present_length", "test_rewind_portal_has_no_cross_board_line",
		"test_rewind_burrow_preserves_spent_uses_and_budget", "test_rewind_protection_ends_immediately",
		"test_rewind_predicts_timed_emergence_before_accepting_target",
		"test_phoenix_recovers_wall_and_self_collision", "test_phoenix_enemy_priority_after_shield",
		"test_phoenix_all_levels_grace_and_no_duplicate_debit", "test_phoenix_full_body_safe_fallback",
		"test_phoenix_no_safe_position_keeps_charge", "test_predator_all_durations_and_normal_body_kills",
		"test_phoenix_allows_legal_vacating_tail_escape",
		"test_phoenix_grace_blocks_wall_and_underground_self_without_shield",
		"test_predator_projectiles_remain_fatal", "test_predator_underground_does_not_hit_surface_body",
		"test_double_all_lifetimes_and_speed", "test_double_normal_and_gold_reward_without_growth",
		"test_double_magnet_reservation_prevents_duplicate", "test_double_enemy_contact_destroys_only_helper",
		"test_double_cannot_collect_at_completed_round_boundary",
		"test_round_transition_refills_and_clears_temporary_effects", "test_all_six_worlds_have_same_slots_and_rules",
		"test_both_bosses_slow_but_cannot_be_predated_or_stunned", "test_new_run_and_classic_reset_everything"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if _failures.size() == before: _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Seven Main / %s: %s" % [_case, detail])


func _app(number: int = 17):
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var app = Main.instantiate()
	var stem: String = "user://tests/seven_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([app.database_path, app.preferences_path, app.display_preferences_path])
	app.automatic_ticks = false
	app.import_legacy_scores = false
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _tree.process_frame
	app.set_process(false)
	_expect(app.database_error.is_empty(), "isolated SQLite store opens")
	RoundFixture.start(app, number)
	if app.screen == "boss_intro": app.activate("skip_boss_intro")
	app.enemy_director.clear()
	_pose(app)
	for id in Manager.Abilities.AUTO_IDS: app.preferences.auto_abilities[id] = false
	return app


func _dispose(app) -> void:
	await app.audio_manager.finish_playback()
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame


func _pose(app, head: Vector2i = Vector2i(10, 10)) -> void:
	app.rules.start_round()
	app.rules.snake.cells.assign([head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i(22, 18)
	app.elapsed = 0.0
	app.burrow.reset(app.power_up_manager.burrow_level(), 3)
	app._sync_burrow_rules()
	app.movement_history.reset(app.rules, app.burrow)
	app.board_view.reset_visuals(app.rules)
	app.round_manager.wallet.reset()
	app.round_manager.round_apples = 0
	app._present_power_ups()


func _grant(app, id: String, level: int) -> void:
	var definition = app.power_up_manager._definitions[id]
	app.power_up_manager._owned[id] = {"level": level, "charges": definition.charges_after_purchase(level, 0),
		"active": false, "effect_remaining": 0.0, "cooldown_remaining": 0.0, "spent": 0}
	app._present_power_ups()
	app._update_round_hud()


func _mine(app, cell: Vector2i):
	var actor = Mine.new(31)
	actor.cell = cell
	actor.next_cell = cell
	actor.phase = "active"
	actor.phase_left = 10.0
	app.enemy_director.actors.assign([actor])
	app.enemy_director.enemy = actor
	return actor


func _hunter(app, body: Vector2i = Vector2i(17, 16), shot: Vector2i = Vector2i(4, 3)):
	var actor = Hunter.new(32)
	actor.cell = body
	actor.next_cell = body
	actor.phase = "active"
	actor.phase_left = 10.0
	actor._attack_left = 10.0
	actor.projectiles.append({"cell": shot, "direction": Vector2i.RIGHT, "remaining": 0.10})
	app.enemy_director.actors.assign([actor])
	app.enemy_director.enemy = actor
	return actor


func _move(app, steps: int) -> void:
	for index in range(steps): app.advance(app.step_seconds())


func _key(app, key: int, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	app.router._unhandled_key_input(event)


func test_timed_forecast() -> void:
	var app = await _app()
	var forecast = app.AutoAbilities
	var ready := {Manager.SLOW: {"duration": 3.0}}
	var normal: Array[Dictionary] = forecast.player_path(app.rules, 0.12, 0.12, [], false, false)
	var sprint: Array[Dictionary] = forecast.player_path(app.rules, 0.08, 0.08, [], false, false)
	var target := Vector2i(22, 10)
	var boss := {"enemy_id": "machine_worm", "cell": Vector2i(30, 4),
		"effect_cells": [{"kind": "boss_laser", "phase": "warning", "cell": target, "remaining": 0.9, "duration": 0.3}]}
	var state := {"actors": [boss]}
	_expect(forecast.choose(state, normal, app.rules.snake.head, ready, false, 0.0, false).is_empty(), "normal movement cannot reach warned cell within horizon")
	_expect(forecast.choose(state, sprint, app.rules.snake.head, ready, false, 0.0, false) == Manager.SLOW, "sprint reaches laser at about one second")
	_expect(forecast.choose(state, sprint, app.rules.snake.head, ready, false, 0.0, true).is_empty(), "active slow is not duplicated")
	var frost_ready := {Manager.FROST: {"radius": 8.0, "duration": 4.0}}
	var enemy := {"enemy_id": "beetle", "cell": Vector2i(17, 10), "next_cell": Vector2i(16, 10),
		"body_lethal": true, "body_cells": [Vector2i(17, 10)], "next_body_cells": [Vector2i(16, 10)],
		"body_phase_left": 0.65, "forecast_step_seconds": 0.22}
	var enemy_state := {"actors": [enemy]}
	_expect(forecast.choose(enemy_state, normal, app.rules.snake.head, frost_ready, false, 0.0, false) == Manager.FROST,
		"an approaching enemy triggers frost over half a second early")
	enemy.ability_frozen = true
	_expect(forecast.choose(enemy_state, normal, app.rules.snake.head, frost_ready, false, 0.0, false).is_empty(),
		"an already frozen opponent does not consume another charge")
	app.rules.request_turn(Vector2i.UP)
	var turning: Array[Dictionary] = forecast.player_path(app.rules, 0.08, 0.08, [], false, false)
	_expect(forecast.choose(state, turning, app.rules.snake.head, ready, false, 0.0, false).is_empty(), "queued turn removes obsolete laser prediction")
	boss.effect_cells = []
	boss.projectiles = [{"cell": Vector2i(6, 10), "direction": Vector2i.RIGHT, "duration": 0.08, "remaining": 0.08}]
	# A fast shot from behind catches a slower snake after several grid moves.
	var slow_path: Array[Dictionary] = forecast.player_path(app.rules, 0.21, 0.21, [2.0], false, false)
	_expect(forecast.choose(state, slow_path, app.rules.snake.head, ready, false, 0.0, false) == Manager.SLOW, "projectile is predicted beyond the next two cells")
	await _dispose(app)


func test_auto_abilities() -> void:
	for id: String in [Manager.FROST, Manager.SHOCK, Manager.SLOW, Manager.PREDATOR, Manager.DOUBLE]:
		var app = await _app()
		_grant(app, id, 1)
		if id in [Manager.FROST, Manager.SHOCK, Manager.PREDATOR]:
			var actor = _hunter(app, Vector2i(13, 10))
			actor.next_cell = Vector2i(12, 10)
			actor.phase_left = 0.12
		elif id == Manager.SLOW:
			var actor = _hunter(app, Vector2i(17, 16), Vector2i(10, 8))
			actor.projectiles[0].direction = Vector2i.DOWN
		app.advance(0.01)
		_expect(not app.power_up_manager.ability_active(id), "%s stays off" % id)
		_expect(app.preferences.toggle_auto(id), "%s setting saves" % id)
		var reloaded = app.preferences.get_script().new()
		reloaded.load_preferences(app.preferences_path)
		_expect(reloaded.auto_enabled(id), "%s persists" % id)
		app._auto_elapsed = 0.0
		app.advance(0.01)
		_expect(app.power_up_manager.ability_active(id), "%s activates automatically" % id)
		await _dispose(app)


func test_auto_rewind_before_wall() -> void:
	var app = await _app()
	_pose(app, Vector2i(app.rules.board.columns - 3, 10))
	_grant(app, Manager.REWIND, 1)
	_grant(app, Manager.PHOENIX, 1)
	app.preferences.auto_abilities[Manager.REWIND] = true
	_move(app, 3)
	_expect(app.movement_history.rewinding, "wall impact starts a rewind before death")
	_expect(app.power_up_manager.can_activate_ability(Manager.PHOENIX) == false
		and int(app.power_up_manager._owned[Manager.PHOENIX].charges) == 1, "Phönix stays unused")
	app.advance(0.21)
	_expect(not app.movement_history.rewinding and app.screen == "playing", "rewind completes")
	_expect(not app.power_up_manager.can_activate_ability(Manager.REWIND), "single round charge prevents a loop")
	var manager = app.power_up_manager
	manager._owned[Manager.REWIND].charges = 1
	_expect(not manager.activate_ability(Manager.REWIND, true), "even a refilled charge cannot auto-rewind twice")
	_expect(manager.activate_ability(Manager.REWIND), "the same charge can still be used manually")
	manager.on_round_ended(app.round_manager.round_number)
	manager.open_shop(app.round_manager.round_number, app.round_manager.wallet)
	var saved_state: Dictionary = JSON.parse_string(JSON.stringify(manager.checkpoint_state()))
	var restored := Manager.new()
	restored.register_run_power_ups()
	_expect(restored.restore_checkpoint(saved_state, Manager.Wallet.new()) and restored.auto_rewind_used,
		"checkpoint round-trip preserves spent auto rescue marker")
	restored.close_shop(restored._session_id)
	restored.on_round_started(app.round_manager.round_number + 1)
	_expect(not restored.auto_rewind_used, "a new round resets the auto limit")

	await _dispose(app)


func test_auto_rewind_before_shield() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 1)
	_grant(app, Manager.SHIELD, 1)
	app.preferences.auto_abilities[Manager.REWIND] = true
	_move(app, 3)
	_mine(app, app.rules.snake.head)
	app.advance(0.01)
	_expect(app.movement_history.rewinding, "enemy contact starts an automatic rewind")
	_expect(app.power_up_manager.can_absorb("enemy"), "enemy impact leaves shield available")
	await _dispose(app)


func test_only_owned_digits_and_shift_activate() -> void:
	var app = await _app()
	_key(app, KEY_1)
	_expect(not app.power_up_manager.ability_active(Manager.FROST), "unowned digit does nothing")
	_grant(app, Manager.FROST, 1)
	_key(app, KEY_1)
	_expect(app.power_up_manager.ability_active(Manager.FROST) and app.power_up_manager._owned[Manager.FROST].charges == 1, "digit activates directly once")
	_grant(app, Manager.SLOW, 1)
	_key(app, KEY_KP_2)
	_expect(app.power_up_manager.ability_active(Manager.SLOW), "numpad uses the same binding")
	_grant(app, Manager.BURROW, 1)
	_key(app, KEY_SHIFT)
	_expect(app.burrow.active and app.burrow.remaining_uses == 1, "Shift remains exclusively Graben")
	await _dispose(app)


func test_menu_pause_echo_and_reserved_seven() -> void:
	var app = await _app()
	_grant(app, Manager.FROST, 1)
	_key(app, KEY_1, true)
	_key(app, KEY_7)
	_expect(app.power_up_manager._owned[Manager.FROST].charges == 2, "echo/reserved7 do not activate")
	app._on_pause()
	_key(app, KEY_1)
	app._on_ability(Manager.FROST)
	app.advance(20.0)
	_expect(app.power_up_manager._owned[Manager.FROST].charges == 2, "pause rejects native and stale direct activation")
	app._on_pause()
	app._open_screen("shop")
	app._on_ability(Manager.FROST)
	_expect(app.power_up_manager._owned[Manager.FROST].charges == 2, "shop rejects activation")
	await _dispose(app)


func test_frost_all_levels_and_exact_expiry() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.FROST, level)
		var actor = _mine(app, Vector2i(13, 10))
		app._on_ability(Manager.FROST)
		var left: float = actor.phase_left
		app.advance(0.05)
		_expect(is_equal_approx(actor.phase_left, left), "normal actor clock freezes at every level")
		app.advance(float(level + 1) - 0.05)
		_expect(not app.power_up_manager.ability_active(Manager.FROST), "duration expires in active real time")
		_expect(not app.enemy_director.snapshot().actors[0].ability_frozen, "frozen status ends despite hitch cap")
		await _dispose(app)


func test_frost_keeps_body_lethal_and_projectiles_live() -> void:
	var app = await _app()
	_grant(app, Manager.FROST, 3)
	var hunter = _hunter(app, Vector2i(13, 10))
	app._on_ability(Manager.FROST)
	app.advance(0.10)
	_expect(hunter.projectiles[0].cell == Vector2i(5, 3), "already active projectile advances during frost")
	app.rules.snake.cells[0] = Vector2i(13, 10)
	_expect(app._fail_from_enemy() and app.screen == "dying", "frozen body remains lethal")
	await _dispose(app)


func test_slow_half_enemy_clock_normal_player_and_round() -> void:
	var app = await _app()
	_grant(app, Manager.SLOW, 1)
	var actor = _mine(app, Vector2i(18, 16))
	app._on_ability(Manager.SLOW)
	var before: float = app.round_manager.remaining_seconds
	app.advance(0.12)
	_expect(is_equal_approx(actor.phase_left, 9.94), "enemy advances exactly half a player step")
	_expect(app.rules.snake.head == Vector2i(11, 10), "player step speed unchanged")
	_expect(is_equal_approx(before - app.round_manager.remaining_seconds, 0.12), "round clock unchanged")
	await _dispose(app)


func test_slow_duration_cooldown_and_pause() -> void:
	var app = await _app()
	_grant(app, Manager.SLOW, 1)
	app._on_ability(Manager.SLOW)
	app._on_pause()
	app.advance(10.0)
	_expect(is_equal_approx(app.power_up_manager.ability_effect_remaining(Manager.SLOW), 3.0), "effect pauses")
	app._on_pause()
	app.advance(3.0)
	_expect(is_equal_approx(app.power_up_manager._owned[Manager.SLOW].cooldown_remaining, 20.0), "20 second cooldown starts after effect")
	app._on_ability(Manager.SLOW)
	_expect(not app.power_up_manager.ability_active(Manager.SLOW), "cooldown rejects activation")
	app.advance(20.0)
	app._on_ability(Manager.SLOW)
	_expect(app.power_up_manager.ability_active(Manager.SLOW), "ready after20 active seconds")
	await _dispose(app)


func test_frost_slow_combination_does_not_stack_twice() -> void:
	var app = await _app()
	_grant(app, Manager.FROST, 1)
	_grant(app, Manager.SLOW, 3)
	var actor = _mine(app, Vector2i(13, 10))
	app._on_ability(Manager.FROST)
	app._on_ability(Manager.SLOW)
	app.advance(2.0)
	_expect(is_equal_approx(actor.phase_left, 10.0), "frost wins while slow remains active")
	app.advance(0.10)
	_expect(is_equal_approx(actor.phase_left, 9.95), "after thaw exactly0.5 multiplier resumes")
	await _dispose(app)


func test_shock_is_immediate_and_preserves_active_fields() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.SHOCK, level)
		var hunter = _hunter(app, Vector2i(13, 10), Vector2i(11, 10))
		hunter.phase = "attack_warning"
		hunter.attack_cells.assign([Vector2i(11, 10)])
		app._on_ability(Manager.SHOCK)
		_expect(hunter.projectiles.is_empty() and hunter.attack_cells.is_empty(), "shots and untriggered warning cancel immediately")
		_expect(app.enemy_director.snapshot().actors[0].ability_stunned, "normal attacker stuns")
		_expect(app.rules.food == Vector2i(22, 18), "apples unchanged")
		await _dispose(app)


func test_rewind_all_three_distances_continuous_body_and_no_rewards() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.REWIND, level)
		_move(app, 8)
		var from: Vector2i = app.rules.snake.head
		var count: int = app.rules.snake.cells.size()
		app.round_manager.wallet.collect_apple(11)
		var before: float = app.round_manager.remaining_seconds
		app._on_ability(Manager.REWIND)
		_expect(app.movement_history.rewinding, "rewind begins with valid history")
		app.advance(0.035)
		app._present_rewind()
		var visual: Vector2 = app.board_view.visual_positions()[0]
		_expect(visual.x < app.board_view._center(from).x and visual.x > app.board_view._center(from + Vector2i.LEFT).x, "continuous halfway reverse edge")
		var distance: int = [3, 5, 8][level - 1]
		for index in range(distance * 2 - 1): app.advance(0.035)
		_expect(app.rules.snake.head == from + Vector2i.LEFT * distance and not app.movement_history.rewinding, "exact configured reverse distance")
		_expect(app.rules.snake.cells.size() == count and app.round_manager.wallet.balance == 11 and app.rules.score == 0, "length and currency unchanged")
		_expect(is_equal_approx(before - app.round_manager.remaining_seconds, distance * 0.07), "round runs through playback")
		_expect(app.power_up_manager._owned[Manager.REWIND].charges == 0, "one charge remains spent")
		await _dispose(app)


func test_rewind_no_history_no_charge() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 3)
	app._on_ability(Manager.REWIND)
	_expect(not app.movement_history.rewinding and app.power_up_manager._owned[Manager.REWIND].charges == 1, "no actual route rejects without spend")
	await _dispose(app)


func test_rewind_unsafe_target_uses_nearest_saved_safe_pose() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 1)
	_move(app, 6)
	_mine(app, Vector2i(11, 10))
	app._on_ability(Manager.REWIND)
	for index in range(8):
		if not app.movement_history.rewinding: break
		app.advance(0.07)
	_expect(app.rules.snake.head == Vector2i(15, 10), "blocked older full body selects nearest safe newer saved pose")
	await _dispose(app)


func test_rewind_no_safe_route_no_charge() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 1)
	_move(app, 3)
	var mine = _mine(app, Vector2i(8, 10))
	mine.body_size = Vector2i(5, 2)
	app._on_ability(Manager.REWIND)
	_expect(not app.movement_history.rewinding and app.power_up_manager._owned[Manager.REWIND].charges == 1, "unsafe full route never consumes")
	await _dispose(app)


func test_rewind_growth_preserves_present_length() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 1)
	_move(app, 5)
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	_move(app, 1)
	var length: int = app.rules.snake.cells.size()
	var balance: int = app.round_manager.wallet.balance
	app._on_ability(Manager.REWIND)
	for index in range(3): app.advance(0.07)
	_expect(length == 4 and app.rules.snake.cells.size() == 4, "recorded tail route retains new segment")
	_expect(app.round_manager.wallet.balance == balance and app.rules.score == 1, "eaten apple is never refunded or eaten twice")
	await _dispose(app)


func test_rewind_portal_has_no_cross_board_line() -> void:
	var app = await _app()
	_grant(app, Manager.PORTAL, 1)
	_grant(app, Manager.REWIND, 1)
	_pose(app, Vector2i(app.rules.board.columns - 3, app.rules.board.rows / 2))
	_move(app, 3)
	app._on_ability(Manager.REWIND)
	app.advance(0.035)
	app._present_rewind()
	for path in app.board_view.portal_paths():
		for index in range(1, path.size()):
			_expect(path[index].distance_to(path[index - 1]) <= Layout.CELL_SIZE * (app.board_view._cells.size() + 1), "reverse portal splits edges instead of drawing across board")
	for index in range(5): app.advance(0.035)
	_expect(app.rules.snake.head == Vector2i(app.rules.board.columns - 3, app.rules.board.rows / 2) and app.power_up_manager._owned[Manager.PORTAL].charges == 0, "portal history restored without refund")
	await _dispose(app)


func test_rewind_burrow_preserves_spent_uses_and_budget() -> void:
	var app = await _app()
	_grant(app, Manager.BURROW, 4)
	_grant(app, Manager.REWIND, 1)
	app._on_burrow()
	_move(app, 4)
	var budget: float = app.burrow.remaining_seconds
	var uses: int = app.burrow.remaining_uses
	app._on_ability(Manager.REWIND)
	for index in range(3): app.advance(0.07)
	_expect(app.burrow.active and app.burrow.depths[0], "underhead pose is correctly restored")
	_expect(app.burrow.remaining_uses == uses and is_equal_approx(app.burrow.remaining_seconds, budget - 0.21), "no use or active time is restored")
	await _dispose(app)


func test_rewind_protection_ends_immediately() -> void:
	var app = await _app()
	_grant(app, Manager.REWIND, 1)
	_move(app, 5)
	app._on_ability(Manager.REWIND)
	_expect(not app._fail_from_enemy(), "replay protected without shield")
	_key(app, KEY_UP)
	_expect(app.rules.queued_turns().is_empty(), "replay inputs never execute afterwards")
	for index in range(3): app.advance(0.07)
	_mine(app, app.rules.snake.head)
	_expect(app._fail_from_enemy() and app.screen == "dying", "normal collisions resume immediately at end")
	await _dispose(app)


func test_rewind_predicts_timed_emergence_before_accepting_target() -> void:
	var app = await _app()
	_grant(app, Manager.BURROW, 4)
	_grant(app, Manager.REWIND, 1)
	app._on_burrow()
	_move(app, 4)
	app.burrow.remaining_seconds = 0.10
	_mine(app, Vector2i(11, 10))
	app._on_ability(Manager.REWIND)
	for index in range(8):
		if not app.movement_history.rewinding: break
		app.advance(0.07)
	_expect(app.screen == "playing" and app.rules.snake.head == Vector2i(13, 10), "nearest safe saved head is selected when the requested underground destination will emerge")
	_expect(app.burrow.remaining_uses == 2, "time forecast never refunds a dig")
	await _dispose(app)


func test_phoenix_recovers_wall_and_self_collision() -> void:
	for kind in ["wall", "self"]:
		var app = await _app()
		_grant(app, Manager.PHOENIX, 1)
		if kind == "wall": _pose(app, Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2))
		else:
			app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(11, 10), Vector2i(11, 11), Vector2i(10, 11)])
			app.movement_history.reset(app.rules, app.burrow)
		app.advance(0.12)
		_expect(app.screen == "playing" and app.rules.phase == app.RulesScript.Phase.RUNNING, "lethal %s revives without game over" % kind)
		_expect(app.power_up_manager._owned[Manager.PHOENIX].charges == 0, "exactly one life consumed")
		await _dispose(app)


func test_phoenix_enemy_priority_after_shield() -> void:
	var app = await _app()
	_grant(app, Manager.SHIELD, 1)
	_grant(app, Manager.PHOENIX, 1)
	_mine(app, app.rules.snake.head)
	_expect(not app._fail_from_enemy(), "shield blocks first")
	_expect(app.power_up_manager._owned[Manager.SHIELD].charges == 0 and app.power_up_manager._owned[Manager.PHOENIX].charges == 1, "shield spent but life intact")
	app.power_up_manager._shield_grace = 0.0
	_expect(not app._fail_from_enemy() and app.power_up_manager._owned[Manager.PHOENIX].charges == 0, "only truly lethal second hit revives")
	await _dispose(app)


func test_phoenix_all_levels_grace_and_no_duplicate_debit() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.PHOENIX, level)
		_mine(app, app.rules.snake.head)
		app._fail_from_enemy()
		var remaining: int = 0 if level == 1 else 1
		_expect(app.power_up_manager._owned[Manager.PHOENIX].charges == remaining, "one revive per lethal boundary")
		app._fail_from_enemy()
		_expect(app.power_up_manager._owned[Manager.PHOENIX].charges == remaining, "grace rejects duplicate lethal signals")
		_expect(is_equal_approx(app.power_up_manager.ability_effect_remaining(Manager.PHOENIX), 5.0 if level == 3 else 0.15), "exact per-level grace")
		await _dispose(app)


func test_phoenix_full_body_safe_fallback() -> void:
	var app = await _app()
	_grant(app, Manager.PHOENIX, 1)
	var actor = _mine(app, Vector2i(8, 9))
	actor.body_size = Vector2i(5, 3)
	var length: int = app.rules.snake.cells.size()
	app._fail_from_enemy()
	_expect(app.screen == "playing" and not app.enemy_director.hits_snake(app.rules.snake.cells), "complete revived pose avoids current danger")
	_expect(app.rules.snake.cells.size() == length and app.rules.queued_turns().is_empty(), "length retained and stale turns cleared")
	await _dispose(app)


func test_phoenix_no_safe_position_keeps_charge() -> void:
	var app = await _app()
	_grant(app, Manager.PHOENIX, 1)
	var actor = _mine(app, Vector2i.ZERO)
	actor.body_size = Vector2i(app.rules.board.columns, app.rules.board.rows)
	_expect(not app._try_phoenix() and app.power_up_manager._owned[Manager.PHOENIX].charges == 1, "no valid full-body location cannot spend a life")
	await _dispose(app)


func test_phoenix_allows_legal_vacating_tail_escape() -> void:
	var app = await _app()
	app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(11, 10), Vector2i(11, 11), Vector2i(10, 11)])
	var pose: Dictionary = {"cells": app.rules.snake.cells.duplicate(), "direction": Vector2i.RIGHT}
	var danger: Dictionary = {Vector2i(10, 9): true, Vector2i(9, 10): true}
	_expect(app._revival_direction(pose, danger) == Vector2i.DOWN, "a tail cell that vacates on this non-growing move remains a safe exit")
	app.rules.food = Vector2i(10, 11)
	_expect(app._revival_direction(pose, danger) == Vector2i.ZERO, "growing move cannot vacate the tail")
	await _dispose(app)


func test_phoenix_grace_blocks_wall_and_underground_self_without_shield() -> void:
	var app = await _app()
	_grant(app, Manager.PHOENIX, 3)
	_grant(app, Manager.BURROW, 4)
	_pose(app, Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2))
	app.power_up_manager.consume_phoenix()
	app.advance(0.12)
	_expect(app.screen == "playing" and app.rules.snake.head == Vector2i(app.rules.board.columns - 1, app.rules.board.rows / 2), "grace rejects wall move without another life")
	_pose(app)
	app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(11, 10), Vector2i(11, 11), Vector2i(10, 11)])
	app._on_burrow()
	app.advance(0.12)
	_expect(app.screen == "playing" and app.rules.snake.head == Vector2i(10, 10), "five-second revival protection rejects underground self overlap")
	_expect(app.power_up_manager._owned[Manager.PHOENIX].charges == 1, "neither protected collision consumes second life")
	app.power_up_manager._owned[Manager.PHOENIX].effect_remaining = 0.0
	app.power_up_manager._owned[Manager.PHOENIX].charges = 0
	app.advance(0.12)
	_expect(app.screen == "dying", "normal lethal underground self rules resume after finite grace")
	await _dispose(app)


func test_predator_all_durations_and_normal_body_kills() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.PREDATOR, level)
		_mine(app, Vector2i(11, 10))
		app._on_ability(Manager.PREDATOR)
		app.advance(0.12)
		_expect(app.screen == "playing" and app.enemy_director.actors.is_empty(), "touching normal body is defeated without death")
		_expect(app.round_manager.wallet.balance == 0, "no apple reward invented")
		_expect(is_equal_approx(app.power_up_manager.ability_effect_remaining(Manager.PREDATOR), float([3, 5, 8][level - 1]) - 0.12), "exact countdown")
		await _dispose(app)


func test_predator_projectiles_remain_fatal() -> void:
	var app = await _app()
	_grant(app, Manager.PREDATOR, 3)
	_hunter(app, Vector2i(17, 16), app.rules.snake.head)
	app._on_ability(Manager.PREDATOR)
	app.advance(0.01)
	_expect(app.screen == "dying", "predator never protects against shots")
	await _dispose(app)


func test_predator_underground_does_not_hit_surface_body() -> void:
	var app = await _app()
	_grant(app, Manager.BURROW, 4)
	_grant(app, Manager.PREDATOR, 1)
	app._on_burrow()
	var actor = _mine(app, app.rules.snake.head)
	app._on_ability(Manager.PREDATOR)
	_expect(not actor.ability_defeated, "underground head cannot destroy above-ground body")
	await _dispose(app)


func test_double_all_lifetimes_and_speed() -> void:
	for level in range(1, 4):
		var app = await _app()
		_grant(app, Manager.DOUBLE, level)
		app._on_ability(Manager.DOUBLE)
		_expect(app.ghost_snake.active and app.ghost_snake.cells.size() == 3, "independent non-growing helper appears")
		_expect(is_equal_approx(app.ghost_snake.remaining, float([8, 12, 18][level - 1])), "requested lifetime")
		_expect(is_equal_approx(app.ghost_snake.step_seconds, 0.12 / (1.25 if level == 3 else 1.0)), "only level3 is25percent faster")
		app.advance(float([8, 12, 18][level - 1]))
		_expect(not app.ghost_snake.active and not app.power_up_manager.ability_active(Manager.DOUBLE), "helper and timer end together")
		await _dispose(app)


func test_double_normal_and_gold_reward_without_growth() -> void:
	for golden in [false, true]:
		var app = await _app()
		_grant(app, Manager.DOUBLE, 1)
		app._on_ability(Manager.DOUBLE)
		var pickup: Vector2i = app.ghost_snake.cells[0] + app.ghost_snake.direction
		app.rules.food = pickup
		app.rules.food_golden = golden
		var generation: int = app.rules.food_generation
		var length: int = app.rules.snake.cells.size()
		app._advance_ghost(0.12)
		_expect(app.round_manager.wallet.balance == (5 if golden else 1) and app.rules.score == 1, "true food grants correct currency and one score")
		_expect(app.rules.snake.cells.size() == length and app.ghost_snake.cells.size() == 3, "neither snake grows")
		app._collect_ghost_food(pickup, generation)
		_expect(app.rules.score == 1, "repeated collision cannot collect new food")
		await _dispose(app)


func test_double_magnet_reservation_prevents_duplicate() -> void:
	var app = await _app()
	_grant(app, Manager.DOUBLE, 1)
	_grant(app, Manager.MAGNET, 3)
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	var spot: Vector2i = app.rules.food
	var serial: int = app.rules.food_generation
	app._try_claim_magnet_food()
	app._on_ability(Manager.DOUBLE)
	app._collect_ghost_food(spot, serial)
	_expect(app.rules.food_in_flight and app.round_manager.wallet.balance == 0, "reserved magnet food unavailable to helper")
	for index in range(30):
		app._advance_magnet(0.05)
		# This fixture tests one claimed apple, not randomly spawned successors.
		if not app.rules.food_in_flight: break
	_expect(app.round_manager.wallet.balance == 1 and app.rules.score == 1, "one arrival one reward")
	await _dispose(app)


func test_double_enemy_contact_destroys_only_helper() -> void:
	var app = await _app()
	_grant(app, Manager.DOUBLE, 1)
	app._on_ability(Manager.DOUBLE)
	var cell: Vector2i = app.ghost_snake.cells.back()
	_mine(app, cell)
	app._check_ghost_contact()
	_expect(not app.ghost_snake.active and app.screen == "playing", "helper dies without killing player")
	_expect(app.power_up_manager._owned[Manager.DOUBLE].charges == 0, "early death never refunds")
	await _dispose(app)


func test_double_cannot_collect_at_completed_round_boundary() -> void:
	var app = await _app()
	_grant(app, Manager.DOUBLE, 1)
	app._on_ability(Manager.DOUBLE)
	app.rules.food = app.ghost_snake.cells[0] + app.ghost_snake.direction
	app.ghost_snake.elapsed = app.ghost_snake.step_seconds - 0.01
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.01)
	app.advance(0.01)
	_expect(app.screen == "shop" and app.round_manager.wallet.balance == 0, "completed round wins over a simultaneous helper pickup")
	await _dispose(app)


func test_round_transition_refills_and_clears_temporary_effects() -> void:
	var app = await _app()
	for id in [Manager.FROST, Manager.SHOCK, Manager.REWIND, Manager.PREDATOR, Manager.DOUBLE, Manager.SLOW, Manager.PHOENIX]: _grant(app, id, 1)
	app._on_ability(Manager.FROST)
	app._on_ability(Manager.PREDATOR)
	app._on_ability(Manager.DOUBLE)
	app._on_ability(Manager.SLOW)
	app.power_up_manager.consume_phoenix()
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.01)
	app.advance(0.01)
	_expect(app.screen == "shop" and not app.ghost_snake.active, "round ends effects and helper before shop: screen=%s state=%s time=%s helper=%s" % [app.screen, app.round_manager.state, app.round_manager.remaining_seconds, app.ghost_snake.active])
	var cooldown: float = app.power_up_manager._owned[Manager.SLOW].cooldown_remaining
	app.advance(10.0)
	_expect(is_equal_approx(app.power_up_manager._owned[Manager.SLOW].cooldown_remaining, cooldown), "shop pauses cooldown")
	app.power_up_manager.close_shop(app.power_up_manager.shop_snapshot().session_id)
	app.round_manager.start_next_round()
	app._start_roguelike_round()
	_expect(app.power_up_manager._owned[Manager.FROST].charges == 2 and app.power_up_manager._owned[Manager.PREDATOR].charges == 1 and app.power_up_manager._owned[Manager.DOUBLE].charges == 1, "new round refills only round charges")
	_expect(app.power_up_manager._owned[Manager.PHOENIX].charges == 0 and is_equal_approx(app.power_up_manager._owned[Manager.SLOW].cooldown_remaining, cooldown), "Phoenix spent and slow cooldown persist")
	await _dispose(app)


func test_all_six_worlds_have_same_slots_and_rules() -> void:
	var app = await _app()
	_grant(app, Manager.FROST, 1)
	for world in Catalog.BACKGROUND_IDS:
		app.background_id = world
		app._present_power_ups()
		var state: Dictionary = app._ability_snapshot()
		_expect(state.slots.size() == 7 and state.slots[0].level == 1 and state.slots[6].get("reserved", false), "six worlds retain same fixed ownership/bindings")
		_expect(not app.menus.ability_hud.get_global_rect().intersects(app.menus._board_rect), "HUD does not cover grid")
	await _dispose(app)


func test_both_bosses_slow_but_cannot_be_predated_or_stunned() -> void:
	for number in [10, 20]:
		var app = await _app(number)
		app.enemy_director.start_round(number, app.rules)
		app.enemy_director.begin_boss_fight(app.rules)
		var boss = app.enemy_director.enemy
		_grant(app, Manager.FROST, 3)
		_grant(app, Manager.SHOCK, 3)
		_grant(app, Manager.PREDATOR, 3)
		# Use one actual boss body cell as wave center without simulating a hit.
		var center: Vector2i = boss.body_cells_at(boss.cell)[0]
		app.enemy_director.apply_frost(center, 8.0, 4.0)
		app.enemy_director.apply_shockwave(center, 8.0, 4.0)
		app.enemy_director.set_time_slow(true)
		app.enemy_director.resolve_predator_contact(boss.body_cells_at(boss.cell))
		var state: Dictionary = app.enemy_director.snapshot().actors[0]
		_expect(is_equal_approx(float(state.ability_speed), 0.375) and not state.ability_frozen and not state.ability_stunned, "boss slows25percent then50percent without freeze/stun")
		_expect(app.enemy_director.enemy == boss and boss.phase != "defeated", "boss cannot be destroyed")
		await _dispose(app)


func test_new_run_and_classic_reset_everything() -> void:
	var app = await _app()
	for id in [Manager.FROST, Manager.SLOW, Manager.SHOCK, Manager.REWIND, Manager.PHOENIX, Manager.PREDATOR, Manager.DOUBLE]: _grant(app, id, 3)
	app._on_ability(Manager.DOUBLE)
	app._on_ability(Manager.SLOW)
	app._start_roguelike_run()
	_expect(app.power_up_manager.owned_snapshot().is_empty() and not app.ghost_snake.active, "new run clears all inventory and helper")
	app._start_round()
	_key(app, KEY_1)
	_expect(app.mode == "classic" and not app.power_up_manager.ability_active(Manager.FROST) and app.board_view._new_ability_state.is_empty(), "classic has no active abilities or overlay")
	await _dispose(app)
