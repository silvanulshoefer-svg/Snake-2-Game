extends RefCounted
## Sandbox contracts through the real Main scene and isolated SQLite/settings.
## Synthetic collisions/time boundaries exercise the normal gameplay systems;
## these checks do not claim human playtesting or native visual acceptance.
const Main = preload("res://scenes/main.tscn")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Hunter = preload("res://scripts/enemies/projectile_hunter_enemy.gd")
const Poison = preload("res://scripts/enemies/poison_enemy.gd")
const Appearance = preload("res://scripts/data/appearance_catalog.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var controller = load("res://scripts/game_controller.gd")
	if controller == null or not controller.can_instantiate():
		return {"passed": 0, "failures": ["Sandbox Main: Main controller could not be loaded."]}
	for method in ["test_main_entry_opens_without_starting_or_saving", "test_twenty_rounds_use_real_schedule_and_enemies",
		"test_both_bosses_use_real_intro_and_fight", "test_invalid_and_normal_stale_actions_are_rejected",
		"test_complete_catalog_and_unlimited_purchase", "test_every_product_levels_caps_and_reset",
		"test_all_max_reset_and_round_preservation", "test_charge_refill_uses_actual_ability",
		"test_burrow_level_refill_and_end", "test_burrow_catalog_uses_real_runtime_charges", "test_cooldown_reset_and_effect_end",
		"test_multiple_effects_activate_and_end_together", "test_f1_freezes_all_clocks_and_input",
		"test_f1_boss_intro_and_regular_pause_return", "test_f1_toggles_end_screens_and_pauses_death_animation",
		"test_timer_pause_does_not_pause_gameplay",
		"test_timer_reset_restores_real_duration", "test_boss_timer_reset_keeps_actual_attack_phase",
		"test_full_board_completes_even_with_disabled_timer", "test_global_speed_scales_round_and_effect_together",
		"test_player_speed_does_not_scale_enemy_or_round", "test_slow_and_global_speed_have_distinct_scopes",
		"test_enemy_pause_keeps_player_and_round_running", "test_enemy_clear_respawn_uses_current_round",
		"test_normal_and_golden_apple_spawn_validly", "test_length_change_keeps_valid_contiguous_body",
		"test_immortality_body_preserves_shield_and_phoenix", "test_immortality_projectile_and_field_contacts",
		"test_immortality_wall_keeps_moving_inside_board", "test_immortality_self_keeps_unique_body",
		"test_immortality_covers_underground_emergence", "test_disabling_immortality_restores_death_screen",
		"test_sandbox_death_actions_do_not_restart_normal_run", "test_round_end_uses_sandbox_completion_and_preserves_inventory",
		"test_boss_round_end_never_opens_normal_shop_or_victory", "test_first_and_last_round_navigation_is_bounded",
		"test_exit_clears_transient_state_and_preserves_preferences_scores", "test_normal_roguelike_after_sandbox_keeps_real_wallet_and_shop",
		"test_classic_after_sandbox_keeps_normal_rules_and_highscore", "test_all_six_worlds_keep_sandbox_and_ability_contracts"]:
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
	if not ok: _failures.append("Sandbox Main / %s: %s" % [_case, detail])


func _app():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var app = Main.instantiate()
	var stem: String = "user://tests/sandbox_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([app.database_path, app.preferences_path, app.display_preferences_path])
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.death_duration = 0.03
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	app.set_process(false)
	_expect(app.database_error.is_empty(), "isolated SQLite store opens")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _key(app, key: int, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	app._input(event)
	app.router._unhandled_key_input(event)


func _panel(app) -> void:
	if app.screen != "sandbox_menu": _key(app, KEY_F1)
	_expect(app.screen == "sandbox_menu", "F1 opens the sandbox control panel")


func _start(app, number: int = 17, skip_intro: bool = true) -> void:
	if not app.sandbox.active: app.activate("sandbox:open")
	elif app.screen != "sandbox_menu": _panel(app)
	app.activate("sandbox:round:%d" % number)
	if skip_intro and app.screen == "boss_intro": app.activate("skip_boss_intro")


func _command(app, command: String) -> void:
	_panel(app)
	app.activate("sandbox:" + command)


func _set_level(app, id: String, level: int) -> void:
	_command(app, "level:%s:%d" % [id, level])


func _owned(app, id: String) -> Dictionary:
	for entry: Dictionary in app.power_up_manager.owned_snapshot():
		if String(entry.id) == id: return entry
	return {}


func _catalog_row(app, id: String) -> Dictionary:
	for entry: Dictionary in app.power_up_manager.sandbox_catalog(maxi(1, app.round_manager.round_number)):
		if String(entry.id) == id: return entry
	return {}


func _panel_row(app, id: String) -> Dictionary:
	for entry: Dictionary in app.context().sandbox.powerups:
		if String(entry.id) == id: return entry
	return {}


func _resume(app) -> void:
	app.activate("sandbox:resume")


func _safe_pose(app, head: Vector2i = Vector2i(10, 10)) -> void:
	app.rules.snake.cells.assign([head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.clear_turns()
	app.rules.food = Vector2i(app.rules.board.columns - 2, app.rules.board.rows - 2)
	app.elapsed = 0.0
	app.burrow.reset(app.power_up_manager.burrow_level(), 3)
	app._sync_burrow_rules()
	app.movement_history.reset(app.rules, app.burrow)
	app.board_view.reset_visuals(app.rules)


func _mine(app, cell: Vector2i):
	var actor = Mine.new(241)
	actor.cell = cell
	actor.next_cell = cell
	actor.phase = "active"
	actor.phase_left = 10.0
	app.enemy_director.actors.assign([actor])
	app.enemy_director.enemy = actor
	return actor


func _hunter(app, shot: Vector2i):
	var actor = Hunter.new(242)
	actor.cell = Vector2i(18, 16)
	actor.next_cell = actor.cell
	actor.phase = "active"
	actor.phase_left = 10.0
	actor._attack_left = 10.0
	actor.projectiles.append({"cell": shot, "direction": Vector2i.RIGHT, "remaining": 0.10})
	app.enemy_director.actors.assign([actor])
	app.enemy_director.enemy = actor
	return actor


func _valid_body(app) -> bool:
	var occupied: Dictionary = {}
	for cell: Vector2i in app.rules.snake.cells:
		if not app.rules.board.contains(cell) or occupied.has(cell): return false
		occupied[cell] = true
	return not occupied.is_empty()


func _set_remaining(app, seconds: float) -> void:
	# Only a deadline fixture. Production round durations remain unmodified.
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - seconds
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = seconds


func _finish(app) -> void:
	if app.screen == "boss_intro": app.activate("skip_boss_intro")
	_set_remaining(app, 0.01)
	app.advance(0.01)
	if app.screen in ["boss_finish", "final_boss_finish"]: app.advance(10.0)


func test_main_entry_opens_without_starting_or_saving() -> void:
	var app = await _app()
	app.preferences.save_game_mode("roguelike")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(app.preferences_path)
	_expect(app.menus.action_buttons.has("sandbox:open"), "main menu exposes a real Sandbox button")
	app.activate("sandbox:open")
	_expect(app.screen == "sandbox_menu" and app.mode == "sandbox" and app.sandbox.active, "Sandbox opens its own menu")
	_expect(app.round_manager.round_number == 0 and not app.router.playing, "opening the menu starts no hidden round")
	_expect(app.sandbox.immortal and is_equal_approx(app.sandbox.game_speed, 1.0), "safe defaults are explicit")
	_expect(FileAccess.get_file_as_bytes(app.preferences_path) == bytes, "entering Sandbox does not save a normal mode")
	await _dispose(app)


func test_twenty_rounds_use_real_schedule_and_enemies() -> void:
	var app = await _app()
	for number in range(1, 21):
		_start(app, number, false)
		_expect(app.mode == "sandbox" and app.round_manager.round_number == number, "select exact round %d" % number)
		_expect(app.round_manager.remaining_seconds == Schedule.duration_for(number), "unchanged duration for round %d" % number)
		_expect(app.enemy_director.snapshot().enemy_id == Balance.enemy_id_for_round(number), "existing enemy assignment for round %d" % number)
		_expect(app.screen == ("boss_intro" if number in [10, 20] else "playing"), "round uses its real entry state")
		_expect(app.rules.snake.cells.size() == 3 and app.rules.queued_turns().is_empty(), "round switch resets the normal Snake and input")
	await _dispose(app)


func test_both_bosses_use_real_intro_and_fight() -> void:
	var app = await _app()
	for number in [10, 20]:
		_start(app, number, false)
		var before: float = app.round_manager.remaining_seconds
		app.advance(0.1)
		_expect(app.screen == "boss_intro" and app.round_manager.remaining_seconds == before, "boss intro leaves the full sixty-second fight")
		app.activate("skip_boss_intro")
		_expect(app.screen == "playing" and app.enemy_director.enemy != null, "normal boss intro action starts the actual boss")
		app.advance(0.05)
		_expect(is_equal_approx(app.round_manager.remaining_seconds, before - 0.05), "boss uses the shared round clock")
	await _dispose(app)


func test_invalid_and_normal_stale_actions_are_rejected() -> void:
	var app = await _app()
	for command in ["round:10", "max_all", "immortal", "speed:2", "length:40", "enemies_clear"]:
		app.activate("sandbox:" + command)
	_expect(app.screen == "main" and not app.sandbox.active and app.power_up_manager.owned_snapshot().is_empty(), "Sandbox commands cannot mutate normal Main")
	app.activate("sandbox:open")
	for value in ["0", "21", "-1", "oops", "1.5", ""]: app.activate("sandbox:round:" + value)
	_expect(app.screen == "sandbox_menu" and app.round_manager.round_number == 0, "invalid round actions cannot start gameplay")
	_start(app, 3)
	app.activate("sandbox:level:frost_wave:3")
	app.activate("sandbox:speed:2")
	_expect(app.power_up_manager.ability_level(Manager.FROST) == 0 and app.sandbox.game_speed == 1.0, "stale option actions during play cannot mutate options")
	_command(app, "speed:NaN")
	app.activate("sandbox:player_speed:0")
	app.activate("sandbox:length:-2")
	_expect(app.sandbox.game_speed == 1.0 and app.sandbox.player_speed == 1.0 and _valid_body(app), "malformed values leave valid state")
	await _dispose(app)


func test_complete_catalog_and_unlimited_purchase() -> void:
	var app = await _app()
	app.activate("sandbox:open")
	var rows: Array[Dictionary] = app.power_up_manager.sandbox_catalog(1)
	_expect(rows.size() == app.power_up_manager.registered_ids().size() and rows.size() >= 12, "all real definitions appear together")
	_expect(app.round_manager.wallet.balance == 0 and bool(app.context().sandbox.unlimited_balance), "unlimited mode is a flag with zero real wallet")
	for row: Dictionary in rows:
		app.activate("sandbox:buy:" + String(row.id))
		_expect(app.power_up_manager.ability_level(String(row.id)) == 1, "buy every real product without funds")
		_expect(app.round_manager.wallet.balance == 0, "buy does not deduct or fake an enormous balance")
	await _dispose(app)


func test_every_product_levels_caps_and_reset() -> void:
	var app = await _app()
	app.activate("sandbox:open")
	for row: Dictionary in app.power_up_manager.sandbox_catalog(1):
		var id: String = row.id
		for level in range(1, int(row.max_level) + 1):
			app.activate("sandbox:level:%s:%d" % [id, level])
			_expect(app.power_up_manager.ability_level(id) == level, "directly select every legal level")
		app.activate("sandbox:buy:" + id)
		app.activate("sandbox:level:%s:%d" % [id, int(row.max_level) + 1])
		_expect(app.power_up_manager.ability_level(id) == int(row.max_level), "purchases and invalid selection cannot exceed the real maximum")
		app.activate("sandbox:reset:" + id)
		_expect(app.power_up_manager.ability_level(id) == 0, "individual reset disables the real product")
	await _dispose(app)


func test_all_max_reset_and_round_preservation() -> void:
	var app = await _app()
	app.activate("sandbox:open")
	app.activate("sandbox:max_all")
	var levels: Dictionary = {}
	for row: Dictionary in app.power_up_manager.sandbox_catalog(1):
		levels[row.id] = row.level
		_expect(int(row.level) == int(row.max_level), "Max all uses each actual maximum")
	for number in [18, 3, 20, 10, 1, 1]:
		_start(app, number)
		for id: String in levels: _expect(app.power_up_manager.ability_level(id) == int(levels[id]), "arbitrary/backward/repeated round changes retain ownership")
	_command(app, "reset_all")
	_expect(app.power_up_manager.owned_snapshot().is_empty() and not app.ghost_snake.active and not app.burrow.active, "Reset all removes inventory and live effects")
	await _dispose(app)


func test_charge_refill_uses_actual_ability() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.FROST, 1)
	_resume(app)
	_key(app, KEY_1)
	_key(app, KEY_1)
	_expect(int(_owned(app, Manager.FROST).charges) == 0, "actual activations consume both charges")
	_command(app, "refill:" + Manager.FROST)
	_expect(int(_owned(app, Manager.FROST).charges) == 2, "individual refill restores the real charge limit")
	_resume(app)
	_key(app, KEY_1)
	_command(app, "refill_all")
	_expect(int(_owned(app, Manager.FROST).charges) == 2, "Refill all restores charges without repurchasing")
	await _dispose(app)


func test_burrow_level_refill_and_end() -> void:
	var app = await _app()
	_start(app)
	for level in range(1, 5):
		_set_level(app, Manager.BURROW, level)
		_resume(app)
		_key(app, KEY_SHIFT)
		_expect(app.burrow.active and app.burrow.level == level, "every actual Graben level can activate")
		var used: int = app.burrow.remaining_uses
		_command(app, "refill:" + Manager.BURROW)
		_expect(app.burrow.remaining_uses == used + 1, "Graben refill updates its actual runtime owner")
		app.activate("sandbox:end:" + Manager.BURROW)
		_expect(not app.burrow.active and not app.rules.segment_underground.has(true), "ending Graben safely surfaces the whole visual/body depth state")
	await _dispose(app)


func test_cooldown_reset_and_effect_end() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SLOW, 1)
	_resume(app)
	_key(app, KEY_2)
	_command(app, "end:" + Manager.SLOW)
	_expect(not app.power_up_manager.ability_active(Manager.SLOW), "individual End stops the actual effect")
	var row: Dictionary = _catalog_row(app, Manager.SLOW)
	_expect(float(row.get("cooldown_remaining", 0.0)) > 0.0, "ending Slow preserves its normal cooldown")
	app.activate("sandbox:cooldown:" + Manager.SLOW)
	_resume(app)
	_key(app, KEY_2)
	_expect(app.power_up_manager.ability_active(Manager.SLOW), "resetting cooldown permits a fresh normal activation")
	await _dispose(app)


func test_burrow_catalog_uses_real_runtime_charges() -> void:
	var app = await _app()
	_start(app, 1)
	for level in range(1, 5):
		_set_level(app, Manager.BURROW, level)
		var maximum: int = 2 if level < 3 else 3
		var row: Dictionary = _panel_row(app, Manager.BURROW)
		_expect(int(row.charges) == maximum and int(row.max_charges) == maximum, "Graben shop row shows its actual per-level uses, not passive inventory charge metadata")
		app.activate("sandbox:activate:" + Manager.BURROW)
		row = _panel_row(app, Manager.BURROW)
		_expect(app.burrow.active and int(row.charges) == maximum - 1 and int(row.max_charges) == maximum, "panel activation immediately projects the real spent Graben use")
		app.activate("sandbox:refill:" + Manager.BURROW)
		row = _panel_row(app, Manager.BURROW)
		_expect(int(row.charges) == maximum and int(row.max_charges) == maximum and not app.burrow.active, "manual Graben refill restores its real uses and ends the prior dig")
	await _dispose(app)


func test_multiple_effects_activate_and_end_together() -> void:
	var app = await _app()
	_start(app)
	_command(app, "max_all")
	for id in [Manager.FROST, Manager.SLOW, Manager.PREDATOR, Manager.DOUBLE]: app.activate("sandbox:activate:" + id)
	_expect(app.power_up_manager.ability_active(Manager.FROST) and app.power_up_manager.ability_active(Manager.SLOW) and app.power_up_manager.ability_active(Manager.PREDATOR) and app.ghost_snake.active, "panel activates several existing abilities together")
	app.activate("sandbox:end_all")
	_expect(not app.power_up_manager.ability_active(Manager.FROST) and not app.power_up_manager.ability_active(Manager.SLOW) and not app.power_up_manager.ability_active(Manager.PREDATOR) and not app.ghost_snake.active, "End all also clears the actual helper")
	app.activate("sandbox:cooldown_all")
	_expect(app.power_up_manager.can_activate_ability(Manager.SLOW), "Cooldown all removes the normal Slow lock")
	await _dispose(app)


func test_f1_freezes_all_clocks_and_input() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SLOW, 1)
	_set_level(app, Manager.BURROW, 4)
	_resume(app)
	_safe_pose(app)
	_hunter(app, Vector2i(2, 2))
	_key(app, KEY_2)
	_key(app, KEY_SHIFT)
	app.advance(0.04)
	_panel(app)
	var timer: float = app.round_manager.remaining_seconds
	var own: Array[Dictionary] = app.power_up_manager.sandbox_catalog(17)
	var enemy: Dictionary = app.enemy_director.snapshot().duplicate(true)
	var dig: Dictionary = app.burrow.snapshot()
	var body: Array = app.rules.snake.cells.duplicate()
	_key(app, KEY_UP)
	_key(app, KEY_1)
	app.advance(15.0)
	_expect(app.round_manager.remaining_seconds == timer and app.power_up_manager.sandbox_catalog(17) == own, "panel pauses round and ability clocks")
	_expect(app.enemy_director.snapshot() == enemy and app.burrow.snapshot() == dig and app.rules.snake.cells == body, "panel pauses enemies/projectiles, dig and body")
	_expect(app.rules.queued_turns().is_empty(), "panel movement input cannot escape into the future queue")
	_key(app, KEY_F1, true)
	_expect(app.screen == "sandbox_menu", "held F1 echo does not close the panel")
	_key(app, KEY_F1)
	app.advance(0.04)
	_expect(app.screen == "playing" and app.round_manager.remaining_seconds < timer, "F1 resumes actual play")
	await _dispose(app)


func test_f1_boss_intro_and_regular_pause_return() -> void:
	var app = await _app()
	_start(app, 10, false)
	var intro: float = app.boss_intro_remaining
	_panel(app)
	app.advance(100.0)
	_expect(app.boss_intro_remaining == intro, "F1 panel also pauses boss introduction")
	_key(app, KEY_F1)
	_expect(app.screen == "boss_intro", "closing returns to the interrupted boss introduction")
	app.activate("skip_boss_intro")
	app._on_pause()
	_expect(app.screen == "pause", "normal pause remains available inside Sandbox")
	_panel(app)
	_key(app, KEY_F1)
	_expect(app.screen == "pause", "F1 does not accidentally resume an already paused game")
	app.activate("resume")
	_expect(app.screen == "playing", "ordinary resume still works")
	await _dispose(app)


func test_timer_pause_does_not_pause_gameplay() -> void:
	var app = await _app()
	_start(app)
	_command(app, "timer_pause")
	_resume(app)
	_safe_pose(app)
	var actor = _mine(app, Vector2i(18, 16))
	var timer: float = app.round_manager.remaining_seconds
	app.advance(app.movement_step_seconds())
	_expect(app.round_manager.remaining_seconds == timer and app.rules.snake.head == Vector2i(11, 10), "timer pause leaves normal Snake motion running")
	_expect(actor.phase_left < 10.0, "timer pause leaves enemy clocks running")
	_command(app, "timer_pause")
	_resume(app)
	app.advance(0.01)
	_expect(app.round_manager.remaining_seconds < timer, "timer can resume without restarting the round")
	await _dispose(app)


func test_f1_toggles_end_screens_and_pauses_death_animation() -> void:
	var app = await _app()
	_start(app, 2)
	_finish(app)
	_panel(app)
	_key(app, KEY_F1)
	_expect(app.screen == "sandbox_complete", "F1 closes a panel opened from round completion")
	_start(app, 2)
	_command(app, "enemies_clear")
	app.activate("sandbox:immortal")
	_resume(app)
	_safe_pose(app, Vector2i(app.rules.board.columns - 1, 10))
	app.advance(app.movement_step_seconds())
	_expect(app.screen == "dying" and app.board_view.is_dying(), "fixture starts the real lethal animation")
	_panel(app)
	await _tree.create_timer(app.death_duration + 0.08).timeout
	_expect(app.screen == "sandbox_menu" and app.board_view.is_dying(), "open panel pauses even a pending death tween")
	_key(app, KEY_F1)
	_expect(app.screen == "dying", "closing resumes the interrupted death animation without reviving")
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "sandbox_death", "resumed animation reaches the normal Sandbox death outcome")
	_panel(app)
	_key(app, KEY_F1)
	_expect(app.screen == "sandbox_death" and not app.router.playing, "F1 closes a panel opened from death without accidentally resuming a dead game")
	await _dispose(app)


func test_timer_reset_restores_real_duration() -> void:
	var app = await _app()
	for number in [1, 6, 10, 11, 20]:
		_start(app, number)
		app.advance(0.1)
		_command(app, "timer_reset")
		_expect(app.round_manager.remaining_seconds == Schedule.duration_for(number), "Reset restores the shared schedule duration")
		_resume(app)
		app.advance(0.01)
		_expect(is_equal_approx(app.round_manager.remaining_seconds, Schedule.duration_for(number) - 0.01), "reset also resets the authoritative accumulated elapsed time")
	await _dispose(app)


func test_boss_timer_reset_keeps_actual_attack_phase() -> void:
	var app = await _app()
	for number in [10, 20]:
		_start(app, number)
		var boss = app.enemy_director.enemy
		# Established phase-two fixture through the real boss phase transition.
		boss.set_round_elapsed_seconds(21.0)
		_command(app, "timer_reset")
		_expect(app.round_manager.remaining_seconds == 60.0 and int(app.context().boss_phase) == int(boss.boss_phase) and int(boss.boss_phase) == 2, "countdown reset cannot display a fictitious earlier boss phase")
		if not app.sandbox.timer_paused: app.activate("sandbox:timer_pause")
		_resume(app)
		var before: float = boss.time
		app.advance(0.05)
		_expect(app.round_manager.remaining_seconds == 60.0 and boss.time > before, "pausing only the countdown leaves actual boss clocks running")
	await _dispose(app)


func test_full_board_completes_even_with_disabled_timer() -> void:
	var app = await _app()
	var capacity: int = app.rules.board.columns * app.rules.board.rows
	var last_row: int = app.rules.board.rows - 1
	for setting in ["timer_pause", "timer_disable"]:
		_start(app, 2)
		_command(app, "enemies_clear")
		if app.sandbox.timer_paused: app.activate("sandbox:timer_pause")
		if app.sandbox.timer_disabled: app.activate("sandbox:timer_disable")
		app.activate("sandbox:" + setting)
		app.activate("sandbox:length:%d" % (capacity - 1))
		_expect(app.rules.snake.head == Vector2i(1, last_row) and app.rules.snake.direction == Vector2i.LEFT, "contiguous almost-full fixture approaches the final free cell")
		app.rules.food = Vector2i(0, last_row)
		app.rules.food_golden = false
		var balance: int = app.round_manager.wallet.balance
		_resume(app)
		app.advance(app.movement_step_seconds())
		_expect(app.screen == "sandbox_complete" and app.rules.snake.cells.size() == capacity and _valid_body(app), "a genuinely full board completes Sandbox even without a running countdown")
		_expect(app.rules.score == 1 and app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == balance + 1, "the final real apple is rewarded exactly once before completion")
		app.advance(100.0)
		_expect(app.screen == "sandbox_complete" and app.round_manager.wallet.balance == balance + 1, "full board never gets stuck playing or repeats the reward")
	await _dispose(app)


func test_global_speed_scales_round_and_effect_together() -> void:
	var app = await _app()
	for speed in [0.25, 0.5, 1.0, 1.5, 2.0]:
		_start(app)
		_set_level(app, Manager.SLOW, 1)
		_command(app, "speed:%s" % speed)
		app.activate("sandbox:cooldown:" + Manager.SLOW)
		_resume(app)
		_key(app, KEY_2)
		var before: float = app.round_manager.remaining_seconds
		app.advance(0.02)
		_expect(is_equal_approx(before - app.round_manager.remaining_seconds, 0.02 * speed), "global speed scales actual simulation time once")
		_expect(is_equal_approx(app.power_up_manager.ability_effect_remaining(Manager.SLOW), 3.0 - 0.02 * speed), "ability duration shares the same global scale at %s" % speed)
	_expect(is_equal_approx(Engine.time_scale, 1.0), "Sandbox never alters the engine/global menu time scale")
	await _dispose(app)


func test_player_speed_does_not_scale_enemy_or_round() -> void:
	var app = await _app()
	_start(app)
	_command(app, "player_speed:2")
	_resume(app)
	_safe_pose(app)
	var actor = _mine(app, Vector2i(18, 16))
	var before: float = app.round_manager.remaining_seconds
	app.advance(0.06)
	_expect(app.rules.snake.head == Vector2i(11, 10) and is_equal_approx(app.movement_step_seconds(), 0.06), "double player speed changes the existing step interval")
	_expect(is_equal_approx(actor.phase_left, 9.94) and is_equal_approx(before - app.round_manager.remaining_seconds, 0.06), "player speed does not scale enemies or round")
	_command(app, "player_speed:0.5")
	_resume(app)
	_expect(is_equal_approx(app.movement_step_seconds(), 0.24), "half player speed uses the same interval path")
	await _dispose(app)


func test_slow_and_global_speed_have_distinct_scopes() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SLOW, 1)
	_command(app, "speed:2")
	_resume(app)
	_safe_pose(app)
	var actor = _mine(app, Vector2i(18, 16))
	_key(app, KEY_2)
	var before: float = app.round_manager.remaining_seconds
	app.advance(0.05)
	_expect(is_equal_approx(before - app.round_manager.remaining_seconds, 0.10), "global scale reaches the round clock")
	_expect(is_equal_approx(actor.phase_left, 9.95), "Slow applies exactly once after global scale, only to enemies")
	_expect(is_equal_approx(app.power_up_manager.ability_effect_remaining(Manager.SLOW), 2.90), "Slow's own duration is not halved")
	await _dispose(app)


func test_enemy_pause_keeps_player_and_round_running() -> void:
	var app = await _app()
	_start(app)
	_command(app, "enemies_pause")
	_resume(app)
	_safe_pose(app)
	var actor = _hunter(app, Vector2i(2, 2))
	var before: float = app.round_manager.remaining_seconds
	app.advance(0.12)
	_expect(is_equal_approx(actor.phase_left, 10.0) and actor.projectiles[0].cell == Vector2i(2, 2), "enemy test pause holds body, attack and projectile clocks")
	_expect(app.rules.snake.head == Vector2i(11, 10) and is_equal_approx(before - app.round_manager.remaining_seconds, 0.12), "enemy pause leaves player and timer running")
	_command(app, "enemies_pause")
	_resume(app)
	app.advance(0.10)
	_expect(actor.projectiles[0].cell == Vector2i(3, 2) and actor.phase_left < 10.0, "resuming continues existing actor and projectile")
	await _dispose(app)


func test_enemy_clear_respawn_uses_current_round() -> void:
	var app = await _app()
	for number in [3, 10, 18, 20]:
		_start(app, number)
		_command(app, "enemies_clear")
		_expect(app.enemy_director.actors.is_empty(), "clear removes current actors")
		app.activate("sandbox:enemies_respawn")
		_expect(app.enemy_director.snapshot().enemy_id == Balance.enemy_id_for_round(number) and not app.enemy_director.actors.is_empty(), "respawn uses the actual current-round director")
		_expect(app.round_manager.round_number == number and app.round_manager.remaining_seconds == Schedule.duration_for(number), "enemy-only respawn leaves round/timer alone")
	await _dispose(app)


func test_normal_and_golden_apple_spawn_validly() -> void:
	var app = await _app()
	_start(app, 9)
	_panel(app)
	for golden in [false, true, false]:
		app.activate("sandbox:gold_apple" if golden else "sandbox:apple")
		_expect(app.rules.board.contains(app.rules.food) and not app.rules.snake.cells.has(app.rules.food), "manual food is a valid unoccupied grid cell")
		_expect(not app.enemy_director.reserved_cells().has(app.rules.food), "manual food avoids existing enemies and danger")
		_expect(app.rules.food_golden == golden and not app.rules.food_in_flight, "requested apple kind is real and not a fake/in-flight pickup")
	await _dispose(app)


func test_length_change_keeps_valid_contiguous_body() -> void:
	var app = await _app()
	_start(app)
	var capacity: int = app.rules.board.columns * app.rules.board.rows
	for length in [3, 12, 96, capacity - 1, 7, 3]:
		_command(app, "length:%d" % length)
		_expect(app.rules.snake.cells.size() == length and _valid_body(app), "length option creates exactly the requested valid unique segments")
		for index in range(1, app.rules.snake.cells.size()):
			var difference: Vector2i = app.rules.snake.cells[index] - app.rules.snake.cells[index - 1]
			_expect(absi(difference.x) + absi(difference.y) == 1, "length fixture remains one connected cardinal body")
		_expect(app.rules.segment_underground.size() in [0, length], "depth metadata follows the resized body")
	await _dispose(app)


func test_immortality_body_preserves_shield_and_phoenix() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SHIELD, 3)
	_set_level(app, Manager.PHOENIX, 3)
	_resume(app)
	_safe_pose(app)
	var shield: int = _owned(app, Manager.SHIELD).charges
	var lives: int = _owned(app, Manager.PHOENIX).charges
	_mine(app, app.rules.snake.head)
	for index in range(4): app.advance(0.01)
	_expect(app.screen == "playing" and app.rules.phase == app.RulesScript.Phase.RUNNING, "active enemy body cannot kill an immortal player")
	_expect(_owned(app, Manager.SHIELD).charges == shield and _owned(app, Manager.PHOENIX).charges == lives, "immortality precedes shield/Phoenix consumption")
	await _dispose(app)


func test_immortality_projectile_and_field_contacts() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SHIELD, 3)
	_set_level(app, Manager.PHOENIX, 3)
	_resume(app)
	_safe_pose(app)
	var shield: int = _owned(app, Manager.SHIELD).charges
	var lives: int = _owned(app, Manager.PHOENIX).charges
	_hunter(app, app.rules.snake.head)
	app.advance(0.01)
	_expect(app.screen == "playing", "already active projectile cannot kill an immortal player")
	var actor = Poison.new(243)
	actor.cell = Vector2i(18, 16)
	actor.next_cell = actor.cell
	actor.phase = "active"
	actor.phase_left = 10.0
	actor._add_field(app.rules.snake.head, "poison", 0.0, 5.0, 20)
	app.enemy_director.actors.assign([actor])
	app.enemy_director.enemy = actor
	app.advance(0.01)
	_expect(app.screen == "playing" and _valid_body(app), "active hazard field cannot kill or corrupt an immortal player")
	_expect(_owned(app, Manager.SHIELD).charges == shield and _owned(app, Manager.PHOENIX).charges == lives, "shots and fields consume no protective charges")
	await _dispose(app)


func test_immortality_wall_keeps_moving_inside_board() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SHIELD, 3)
	_set_level(app, Manager.PHOENIX, 3)
	_command(app, "enemies_clear")
	_resume(app)
	_safe_pose(app, Vector2i(app.rules.board.columns - 1, 10))
	var shield: int = _owned(app, Manager.SHIELD).charges
	var lives: int = _owned(app, Manager.PHOENIX).charges
	var changed: bool = false
	var initial: Vector2i = app.rules.snake.head
	for index in range(8):
		app.advance(app.movement_step_seconds())
		changed = changed or app.rules.snake.head != initial
		_expect(app.screen == "playing" and _valid_body(app), "wall immortality never moves outside or overlaps the body")
	_expect(changed, "automatic recovery cannot stay permanently stuck at a wall")
	_expect(_owned(app, Manager.SHIELD).charges == shield and _owned(app, Manager.PHOENIX).charges == lives, "wall recovery consumes no protective charges")
	await _dispose(app)


func test_immortality_self_keeps_unique_body() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.SHIELD, 3)
	_set_level(app, Manager.PHOENIX, 3)
	_command(app, "enemies_clear")
	_resume(app)
	app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(11, 10), Vector2i(11, 11), Vector2i(10, 11)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i.ZERO
	app.elapsed = 0.0
	var initial: Vector2i = app.rules.snake.head
	var shield: int = _owned(app, Manager.SHIELD).charges
	var lives: int = _owned(app, Manager.PHOENIX).charges
	app.advance(app.movement_step_seconds())
	_expect(app.screen == "playing" and _valid_body(app) and app.rules.snake.cells.size() == 4, "self immortality never overlaps, shrinks or kills")
	_expect(app.rules.snake.head != initial, "self collision chooses a sensible legal continuation")
	_expect(_owned(app, Manager.SHIELD).charges == shield and _owned(app, Manager.PHOENIX).charges == lives, "self recovery consumes no protective charges")
	await _dispose(app)


func test_immortality_covers_underground_emergence() -> void:
	var app = await _app()
	_start(app)
	_set_level(app, Manager.BURROW, 4)
	_set_level(app, Manager.SHIELD, 1)
	_set_level(app, Manager.PHOENIX, 1)
	_resume(app)
	_safe_pose(app)
	_key(app, KEY_SHIFT)
	_mine(app, app.rules.snake.head)
	var shield: int = _owned(app, Manager.SHIELD).charges
	var lives: int = _owned(app, Manager.PHOENIX).charges
	app.burrow.remaining_seconds = 0.01
	app.advance(0.01)
	_expect(not app.burrow.active and app.screen == "playing", "emergence into an actual enemy honors immortality")
	_expect(_owned(app, Manager.SHIELD).charges == shield and _owned(app, Manager.PHOENIX).charges == lives, "forced emergence consumes no protective charges")
	await _dispose(app)


func test_disabling_immortality_restores_death_screen() -> void:
	var app = await _app()
	_start(app)
	_command(app, "enemies_clear")
	app.activate("sandbox:immortal")
	_resume(app)
	_safe_pose(app, Vector2i(app.rules.board.columns - 1, 10))
	app.advance(app.movement_step_seconds())
	_expect(app.screen == "dying" and app.board_view.is_dying(), "disabling immortality immediately restores normal lethal wall animation")
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "sandbox_death" and app.menus.name_input == null, "death uses a distinct Sandbox screen with no highscore input")
	_expect(app.menus.action_buttons.has("sandbox:restart") and app.menus.action_buttons.has("sandbox:open"), "death exposes restart and Sandbox controls")
	await _dispose(app)


func test_sandbox_death_actions_do_not_restart_normal_run() -> void:
	var app = await _app()
	_start(app, 11)
	_set_level(app, Manager.FROST, 2)
	app.activate("sandbox:immortal")
	_resume(app)
	_safe_pose(app)
	_mine(app, app.rules.snake.head)
	app.advance(0.01)
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "sandbox_death", "enemy death also resolves to the Sandbox screen")
	app.activate("sandbox:restart")
	_expect(app.mode == "sandbox" and app.round_manager.round_number == 11 and app.screen == "playing", "restart repeats the selected round, not Roguelike round one")
	_expect(app.power_up_manager.ability_level(Manager.FROST) == 2, "death restart preserves Sandbox ownership")
	await _dispose(app)


func test_round_end_uses_sandbox_completion_and_preserves_inventory() -> void:
	var app = await _app()
	_start(app, 9)
	_set_level(app, Manager.FROST, 2)
	_resume(app)
	_finish(app)
	_expect(app.screen == "sandbox_complete" and not app.power_up_manager.shop_snapshot().active, "round completion bypasses the regular three-offer shop")
	_expect(app.menus.action_buttons.has("sandbox:next") and app.menus.action_buttons.has("sandbox:restart"), "Sandbox completion exposes explicit next and repeat actions")
	app.activate("sandbox:next")
	_expect(app.round_manager.round_number == 10 and app.screen == "boss_intro" and app.power_up_manager.ability_level(Manager.FROST) == 2, "next starts the normal boss with retained abilities")
	await _dispose(app)


func test_boss_round_end_never_opens_normal_shop_or_victory() -> void:
	var app = await _app()
	for number in [10, 20]:
		_start(app, number)
		_finish(app)
		_expect(app.screen == "sandbox_complete" and app.mode == "sandbox", "each boss ends at Sandbox completion")
		_expect(not app.power_up_manager.shop_snapshot().active and app.menus.name_input == null, "neither normal shop nor classic score entry appears")
	await _dispose(app)


func test_first_and_last_round_navigation_is_bounded() -> void:
	var app = await _app()
	_start(app, 1)
	_command(app, "previous")
	_expect(app.round_manager.round_number == 1, "previous never creates round zero")
	_start(app, 20)
	_command(app, "next")
	_expect(app.round_manager.round_number == 20, "next never creates round twenty-one")
	await _dispose(app)


func test_exit_clears_transient_state_and_preserves_preferences_scores() -> void:
	var app = await _app()
	app.preferences.save_game_mode("roguelike")
	app.preferences.save_selection("coral", "lagoon", Color("123456"), false, true)
	_expect(app.store.save_score("Before Sandbox", 23), "isolated existing score fixture saves")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(app.preferences_path)
	var scores: Array[Dictionary] = app.store.top_scores()
	_start(app)
	_command(app, "max_all")
	app.activate("sandbox:speed:2")
	app.activate("sandbox:player_speed:3")
	app.activate("sandbox:timer_pause")
	app.activate("sandbox:enemies_pause")
	app.activate("sandbox:activate:" + Manager.DOUBLE)
	app.activate("sandbox:activate:" + Manager.SLOW)
	_resume(app)
	app.rules.score = 99
	app.player_name = "Sandbox cannot save"
	app._save_score()
	_panel(app)
	app.activate("sandbox:exit")
	_expect(app.screen == "main" and not app.sandbox.active and app.mode == "classic", "Exit removes the Sandbox session")
	_expect(app.power_up_manager.owned_snapshot().is_empty() and not app.ghost_snake.active and not app.burrow.active, "Exit removes every ability/helper/dig")
	_expect(app.round_manager.round_number == 0 and app.round_manager.wallet.balance == 0 and app.enemy_director.actors.is_empty(), "Exit clears run-local round, wallet and enemies")
	_expect(is_equal_approx(app.sandbox.game_speed, 1.0) and is_equal_approx(app.sandbox.player_speed, 1.0) and not app.sandbox.enemies_paused and not app.sandbox.timer_paused, "all Sandbox test settings reset")
	_expect(FileAccess.get_file_as_bytes(app.preferences_path) == bytes and app.store.top_scores() == scores, "normal preferences and highscores remain byte/content-identical")
	_expect(not app.power_up_manager.sandbox_set_level(Manager.FROST, 3), "the manager gate also rejects stale Sandbox API after Exit")
	await _dispose(app)


func test_normal_roguelike_after_sandbox_keeps_real_wallet_and_shop() -> void:
	var app = await _app()
	_start(app)
	_command(app, "max_all")
	app.activate("sandbox:exit")
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	_expect(app.mode == "roguelike" and not app.sandbox.active and app.power_up_manager.owned_snapshot().is_empty(), "Roguelike starts without Sandbox ownership")
	_expect(app.round_manager.wallet.balance == 0 and app.round_manager.remaining_seconds == 20.0, "normal round one uses its real wallet and timer")
	app.rules.food = app.rules.snake.head + Vector2i.RIGHT
	app.advance(app.step_seconds())
	_expect(app.round_manager.wallet.balance == 1 and app.rules.snake.cells.size() == 4, "normal apples still grow and credit exactly one")
	_finish(app)
	var shop: Dictionary = app.power_up_manager.shop_snapshot()
	_expect(app.screen == "shop" and shop.active and shop.offers.size() == 3, "normal Roguelike still opens exactly three offers")
	for offer: Dictionary in shop.offers:
		_expect(not offer.can_buy and String(offer.reason) == "insufficient_balance", "real normal purchases remain blocked by insufficient currency")
	await _dispose(app)


func test_classic_after_sandbox_keeps_normal_rules_and_highscore() -> void:
	var app = await _app()
	_start(app)
	_command(app, "max_all")
	app.activate("sandbox:speed:2")
	app.activate("sandbox:exit")
	app.activate("play")
	_expect(app.mode == "classic" and not app.sandbox.active and is_equal_approx(app.movement_step_seconds(), 0.12), "classic restores normal mode and movement interval")
	_safe_pose(app, Vector2i(app.rules.board.columns - 1, 10))
	app.rules.score = 7
	app.advance(app.step_seconds())
	await _tree.create_timer(app.death_duration + 0.08).timeout
	await _settle()
	_expect(app.screen == "game_over" and app.menus.name_input != null, "classic wall collision remains lethal with its normal score form")
	app.player_name = "After Sandbox"
	app.activate("save")
	_expect(app.saved and app.record == 7 and app.store.top_scores()[0].name == "After Sandbox", "classic highscore persistence still works after Sandbox")
	await _dispose(app)


func test_all_six_worlds_keep_sandbox_and_ability_contracts() -> void:
	var app = await _app()
	for world: String in Appearance.BACKGROUND_IDS:
		if app.sandbox.active:
			_panel(app)
			app.activate("sandbox:exit")
		app.activate("settings")
		app.activate("background:" + world)
		app.activate("main")
		_start(app, 3)
		_command(app, "max_all")
		_resume(app)
		_expect(app.context().mode == "sandbox" and app._ability_snapshot().slots.size() == 7, "all worlds expose the same real Sandbox abilities")
		_expect(app.board_view.background_id == world and app.power_up_manager.sandbox_catalog(3).size() == app.power_up_manager.registered_ids().size(), "world changes do not alter catalog or gameplay")
	await _dispose(app)
