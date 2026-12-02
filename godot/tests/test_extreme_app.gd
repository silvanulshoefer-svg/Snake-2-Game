extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main, isolated SQLite/preferences, actual shop purchases and round starts.
const Main = preload("res://scenes/main.tscn")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_run_difficulty_cards_and_checkpoint", "test_settings_exposes_and_selects_extreme", "test_extreme_uses_70_ms_in_all_modes", "test_previous_difficulty_intervals_are_unchanged", "test_classic_extreme_does_not_start_round_mechanics", "test_direct_round_entries_install_larger_enemies", "test_wallet_start_examples", "test_recalculation_never_accumulates", "test_shop_preview_and_purchase", "test_no_extra_time_even_for_bosses", "test_other_modes_keep_base_body", "test_sandbox_finite_values", "test_sandbox_value_waits_for_restart", "test_full_capacity_first_step", "test_normal_gold_reward", "test_sandbox_isolation", "test_extreme_frame_budgets"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures}

func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Extrem Main / %s: %s" % [_case, detail])

func _app():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var app = Main.instantiate()
	var stem: String = "user://tests/extreme_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([app.database_path, app.preferences_path, app.display_preferences_path])
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.death_duration = 0.02
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	app.set_process(false)
	_expect(app.database_error.is_empty(), "isolated SQLite opens")
	_expect(app.menus.has_signal("action_requested"), "real menu script loads")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _key(app, key: int) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	app._input(event)
	app.router._unhandled_key_input(event)


func _choose(app, difficulty: String) -> void:
	if app.screen != "main": app._main_menu()
	app.activate("settings")
	app.activate(difficulty)
	app.activate("main")


func _rogue(app, difficulty: String = "extreme", number: int = 1) -> void:
	_choose(app, difficulty)
	RoundFixture.start(app, number)
	if app.screen == "boss_intro": app.activate("skip_boss_intro")
	_expect(app.mode == "roguelike" and app.screen == "playing", "actual regular round starts")


func _panel(app) -> void:
	if app.screen != "sandbox_menu": _key(app, KEY_F1)
	_expect(app.screen == "sandbox_menu", "F1 opens real sandbox menu")


func _command(app, command: String) -> void:
	_panel(app)
	app.activate("sandbox:" + command)


func _sandbox(app, number: int = 1, value: int = -1, difficulty: String = "extreme") -> void:
	if not app.sandbox.active:
		if app.screen != "main": app._main_menu()
		app.activate("sandbox:open")
	else: _panel(app)
	app.activate("sandbox:difficulty:" + difficulty)
	# Changing difficulty while a test is running deliberately restarts its
	# current round. Return to the panel before issuing the next UI command.
	_panel(app)
	app.activate("sandbox:saved_apples_clear" if value < 0 else "sandbox:saved_apples:%d" % value)
	app.activate("sandbox:round:%d" % number)
	if app.screen == "boss_intro": app.activate("skip_boss_intro")
	_expect(app.mode == "sandbox" and app.screen == "playing", "actual sandbox round starts")


func _safe_pose(app) -> void:
	app.rules.snake.cells.assign([Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.food = Vector2i(22, 18)
	app.rules.food_golden = false
	app.rules.food_in_flight = false
	app.rules.clear_turns()
	app.elapsed = 0.0
	app.board_view.reset_visuals(app.rules)


func _regular_remaining(app, seconds: float = 0.01) -> void:
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - seconds
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = seconds


func test_settings_exposes_and_selects_extreme() -> void:
	var app = await _app()
	app.activate("settings")
	for id in ["easy", "normal", "hard", "extreme"]:
		_expect(app.menus.action_buttons.has(id), "difficulty option exists: " + id)
	app.activate("extreme")
	_expect(app.difficulty == "extreme" and app.context().difficulty == "extreme", "selection reaches the existing difficulty owner")
	await _dispose(app)


func test_run_difficulty_cards_and_checkpoint() -> void:
	var app = await _app()
	var expected := {"easy": 0.180, "normal": 0.120, "hard": 0.075, "extreme": 0.070}
	var enemy_pace := {"easy": 0.180, "normal": 0.120, "hard": 0.120, "extreme": 0.075}
	for id: String in expected:
		app._main_menu()
		app.selected_mode = "roguelike"
		app.activate("play")
		if app._new_run_confirmation_pending: app.activate("confirm_new_run")
		_expect(app.screen == "run_difficulty" and app.menus.action_buttons.has("run:" + id), "difficulty card " + id)
		app.menus.action_buttons["run:" + id].pressed.emit()
		app.menus.action_buttons.start_selected_run.pressed.emit()
		_expect(app.screen == "playing" and app.difficulty == id and is_equal_approx(app.step_seconds(), expected[id]), "selection starts the run with its base interval")
		_expect(is_equal_approx(app.enemy_director.player_step_seconds, enemy_pace[id]), "independent enemy interval")
		app.round_manager.advance_time(app.round_manager.remaining_seconds)
		app._finish_timed_round()
		_expect(app.screen == "shop" and app.run_checkpoint.load_checkpoint().get("difficulty") == id, "checkpoint records selection")
		app._main_menu()
		app.difficulty = "normal"
		app.activate("continue_run")
		_expect(app.screen == "shop" and app.difficulty == id, "continued run restores selection")
		app._enter_event_round()
		if app.screen == "event_selection": app.activate("event:0")
		_expect(app.screen == "playing" and app.round_manager.round_number == 2 and app.difficulty == id, "round two keeps difficulty")
	await _dispose(app)


func test_extreme_uses_70_ms_in_all_modes() -> void:
	var app = await _app()
	_choose(app, "hard")
	_expect(app.step_seconds() == 0.075, "Schwer base step")
	# Base stays 70 ms; the Snake moves 30 % faster through its own factor.
	var interval := 0.070 / 1.30
	_choose(app, "extreme")
	_expect(app.step_seconds() == 0.070, "Extrem base step")
	app.activate("play")
	_expect(is_equal_approx(app.movement_step_seconds(), interval), "classic extreme moves 30 % faster")
	_rogue(app)
	_expect(is_equal_approx(app.movement_step_seconds(), interval), "roguelike extreme moves 30 % faster")
	_sandbox(app)
	_expect(is_equal_approx(app.movement_step_seconds(), interval), "sandbox default player multiplier keeps the factor")
	await _dispose(app)


func test_previous_difficulty_intervals_are_unchanged() -> void:
	var app = await _app()
	for id in {"easy": 0.18, "normal": 0.12, "hard": 0.075}:
		_choose(app, id)
		_expect(app.step_seconds() == float({"easy": 0.18, "normal": 0.12, "hard": 0.075}[id]), "old step stays exact: " + id)
	await _dispose(app)


func test_classic_extreme_does_not_start_round_mechanics() -> void:
	var app = await _app()
	_choose(app, "extreme")
	app.activate("play")
	_expect(app.mode == "classic" and app.screen == "playing", "classic is still the normal selected mode")
	app.advance(25.0)
	_expect(app.enemy_director.actors.is_empty() and app.round_manager.round_number == 0, "no enemies or survival rounds added to classic")
	_expect(app.rules.snake.cells.size() == 3, "classic has no wallet-based starting body")
	await _dispose(app)


func test_direct_round_entries_install_larger_enemies() -> void:
	var app = await _app()
	var areas: Dictionary = {}
	for number in range(1, 20):
		if number == 10: continue
		_sandbox(app, number, -1, "hard")
		var actor = app.enemy_director.enemy
		_expect(actor != null, "hard round has its regular enemy")
		if actor != null: areas[number] = actor.body_cells_at(actor.cell).size()
		await _settle()
	for number in range(1, 20):
		if number == 10: continue
		_sandbox(app, number)
		var actor = app.enemy_director.enemy
		_expect(actor != null, "extreme round has its regular enemy")
		if actor != null:
			_expect(actor.body_cells_at(actor.cell).size() > int(areas.get(number, 0)), "direct round applies larger footprint: %d" % number)
			for cell: Vector2i in app.enemy_director.reserved_cells():
				_expect(app.rules.board.contains(cell), "every actual reserved cell remains in bounds")
		await _settle()
	await _dispose(app)



func _restart_with_wallet(app, balance: int, number: int = 2) -> void:
	app.round_manager.wallet.balance = balance
	app.round_manager.start_test_round(number)
	app._start_roguelike_round()
	if app.screen == "boss_intro": app.activate("skip_boss_intro")

func test_wallet_start_examples() -> void:
	var app = await _app()
	_rogue(app)
	for balance in [0, 10, 25, 50]:
		var total: int = app.round_manager.wallet.total_collected
		_restart_with_wallet(app, balance)
		_expect(app.rules.snake.cells.size() == 3 + balance and app.round_manager.wallet.balance == balance, "one extra per saved apple without spending")
		_expect(app.round_manager.wallet.total_collected == total and app.rules.score == 0, "start length synthesizes no collection")
	await _dispose(app)

func test_recalculation_never_accumulates() -> void:
	var app = await _app()
	_rogue(app)
	for balance in [50, 50, 10, 25, 0]:
		_restart_with_wallet(app, balance)
		_expect(app.rules.snake.cells.size() == 3 + balance and app.rules.pending_growth_count() == 0, "new round uses fresh base and new balance")
	await _dispose(app)

func test_shop_preview_and_purchase() -> void:
	var app = await _app()
	_rogue(app)
	app.round_manager.wallet.balance = 50
	_regular_remaining(app)
	app.advance(0.01)
	_expect(app.screen == "shop", "regular deadline immediately reaches shop despite savings")
	var label: Label = app.menus.shop_view.find_child("ShopSavedApplesPreview", true, false)
	_expect(label.text == "Gesparte Äpfel: 50 → +50 Körpersegmente", "shop shows exact next-round consequence")
	var shop: Dictionary = app.power_up_manager.shop_snapshot()
	var cost: int = 0
	for offer in shop.offers:
		if offer.has("id") and bool(offer.get("can_buy", false)):
			cost = int(offer.price)
			app.activate("shop_buy:%d:%d" % [int(shop.session_id), int(offer.slot)])
			break
	var balance: int = 50 - cost
	_expect(cost > 0 and app.round_manager.wallet.balance == balance, "real dynamic-price purchase debits its actual quote")
	_expect(label.text == "Gesparte Äpfel: %d → +%d Körpersegmente" % [balance, balance], "same existing shop label updates immediately after purchase")
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	app._shop_unlock_at_usec = 0; app.menus.update_shop_context(app.context()); app.activate("next_round")
	await _tree.create_timer(0.3).timeout
	await _settle()
	_expect(app.screen == "playing" and app.round_manager.round_number == 2 and app.rules.snake.cells.size() == 3 + balance, "shop close starts one fresh extended body")
	_expect(app.round_manager.wallet.balance == balance, "starting body does not debit retained wallet")
	await _dispose(app)

func test_no_extra_time_even_for_bosses() -> void:
	var app = await _app()
	for number in [1, 9, 10, 20]:
		_rogue(app, "extreme", number)
		app.round_manager.wallet.balance = 1000
		_expect(app.round_manager.remaining_seconds == Schedule.duration_for(number), "full ordinary duration at start")
		_regular_remaining(app)
		app.advance(0.01)
		_expect(app.round_manager.remaining_seconds == 0 and app.screen in ["shop", "boss_finish", "final_boss_finish"], "normal/boss completion at exact original deadline")
		_expect(not app.context().has("bonus_seconds") and app.menus.find_child("ExtremeBonusPanel", true, false) == null, "no retired bonus state or HUD")
		app.advance(2.0)
		_expect(app.screen == ("victory" if number == 20 else "shop"), "existing boss ending/shop transition preserved")
	await _dispose(app)

func test_other_modes_keep_base_body() -> void:
	var app = await _app()
	for difficulty in ["easy", "normal", "hard"]:
		_rogue(app, difficulty)
		_restart_with_wallet(app, 50)
		_expect(app.rules.snake.cells.size() == 3 and app.round_manager.remaining_seconds == 20, "other difficulties ignore wallet for length and time")
	_choose(app, "extreme")
	app.activate("play")
	_expect(app.rules.snake.cells.size() == 3 and app.mode == "classic", "classic retains base body")
	await _dispose(app)

func test_sandbox_finite_values() -> void:
	var app = await _app()
	var capacity: int = app.rules.board.columns * app.rules.board.rows
	for value in [-1, 0, 10, 25, 50, 1000000]:
		_sandbox(app, 3, value)
		_expect(app.rules.snake.cells.size() == 3 + mini(maxi(0, value), capacity - 3), "finite override replaces unlimited buying flag")
		_expect(app.context().unlimited_balance and app.round_manager.remaining_seconds == 20, "unlimited shop and regular clock retained")
	await _dispose(app)

func test_sandbox_value_waits_for_restart() -> void:
	var app = await _app()
	_sandbox(app, 3, 10)
	_command(app, "saved_apples:50")
	_expect(app.rules.snake.cells.size() == 13 and app.context().sandbox.extra_start_segments == 50, "edit previews next start without live body mutation")
	app.activate("sandbox:timer_reset")
	_expect(app.rules.snake.cells.size() == 13, "timer reset never adds segments")
	app.activate("sandbox:restart")
	_expect(app.rules.snake.cells.size() == 53, "restart applies finite test value once")
	_command(app, "saved_apples:-2")
	_expect(app.sandbox.saved_apple_test_balance == 50, "malformed negative amount rejected")
	app.activate("sandbox:saved_apples_clear")
	app.activate("sandbox:restart")
	_expect(app.rules.snake.cells.size() == 3, "clearing override restores base next round")
	await _dispose(app)

func test_full_capacity_first_step() -> void:
	var app = await _app()
	_rogue(app)
	_restart_with_wallet(app, 1000000)
	app.enemy_director.clear()
	var capacity: int = app.rules.board.columns * app.rules.board.rows
	_expect(app.rules.snake.cells.size() == capacity and app.rules.food == Vector2i(-1, -1), "only capacity limits enormous savings")
	app.advance(app.movement_step_seconds())
	_expect(app.screen == "playing" and app.rules.snake.cells.size() == capacity and app.rules.phase == app.rules.Phase.RUNNING, "actual controller safely releases tail on full-board first step")
	_expect(app.board_view._current.size() == capacity, "presentation receives every actual segment")
	await _dispose(app)

func test_normal_gold_reward() -> void:
	var app = await _app()
	_rogue(app)
	_restart_with_wallet(app, 10)
	app.enemy_director.clear()
	app.rules.food = app.rules.snake.head + app.rules.snake.direction
	app.rules.food_golden = true
	app.advance(app.movement_step_seconds())
	_expect(app.rules.snake.cells.size() == 14 and app.round_manager.wallet.balance == 15, "gold gives existing one segment and five currency without retroactive start extension")
	await _dispose(app)

func test_sandbox_isolation() -> void:
	var app = await _app()
	_choose(app, "hard")
	_sandbox(app, 3, 50)
	app.activate("sandbox:open")
	app.activate("sandbox:exit")
	_expect(app.difficulty == "hard" and not app.sandbox.active and app.sandbox.saved_apple_test_balance == -1, "leaving clears finite test value and restores normal difficulty")
	_expect(app.store.top_scores().is_empty(), "sandbox writes no normal score")
	await _dispose(app)


func test_extreme_frame_budgets() -> void:
	var app = await _app()
	_rogue(app)
	app.enemy_director.clear()
	var ghost_pose: Array[Vector2i] = [Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4)]
	app.ghost_snake.start(ghost_pose, 10.0, app.step_seconds())
	app.rules.food_in_flight = true
	app.rules.food = Vector2i(-1, -1)
	app.apple_flight.start(Vector2(10000, 10000), false)
	app.advance(1.0)
	_expect(app.ghost_snake.searches == 2, "Extrem retains its existing maximum two ghost steps across a long frame")
	_expect(is_equal_approx(app.apple_flight.age, 0.10), "Extrem retains existing 0.10-second flight budget across frame slices")
	await _dispose(app)
