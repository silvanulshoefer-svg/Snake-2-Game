extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Events = preload("res://scripts/roguelike/risk_events.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Controls = preload("res://scripts/roguelike/control_effects.gd")
var errors: Array[String] = []
var checks := 0
var base := "user://tests/risk_events_%d" % OS.get_process_id()

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: errors.append(label)

func run() -> void:
	var event := Events.new()
	event.rng.seed = 7531
	var count := 0
	var distinct := true
	for i in range(5000):
		event.prepare(2 + i % 2)
		if event.offers.is_empty(): continue
		count += 1
		distinct = distinct and event.offers.size() == 2 and event.offers[0].id != event.offers[1].id
	check(distinct, "all offered pairs are distinct")
	check(count > 900 and count < 1100, "20 percent sample %d" % count)
	event.prepare(10, 1.0)
	check(event.offers.size() == 2 and event.offers.all(func(offer): return offer.id in Events.BOSS_EVENTS), "boss compatible offers")
	var rules := Rules.new(40, 20, 19)
	rules.start_round()
	event.start("holes", 0, rules)
	var tail: Vector2i = rules.snake.cells[-1]
	event.departed(tail, rules, false)
	event.advance(0.5, rules, 0.12)
	check(not event.holes.has(tail), "holes wait for tail")
	rules.snake.cells.pop_back()
	event.advance(0.01, rules, 0.12)
	check(event.holes.has(tail), "vacated platform opens")
	event.advance(3.99, rules, 0.12)
	check(event.holes.has(tail), "still open")
	event.advance(0.02, rules, 0.12)
	check(not event.holes.has(tail) and event.rebuilt.has(tail), "rebuild after four seconds")
	event.start("lava", 0, rules)
	event.advance(9.99, rules, 0.12)
	check(event.lava.is_empty(), "no lava in countdown")
	event.advance(0.01, rules, 0.12)
	check(event.lava.size() == 1 and event.hit([rules.snake.head, event.fault[0]]), "front touches tail")
	while event.lava.size() < event.fault.size(): event.advance(0.5, rules, 0.12)
	var side_a := Vector2i.ZERO
	var side_b := Vector2i(39,19)
	check(event.food_allowed(side_a, side_a) and not event.food_allowed(side_b, side_a), "food on reachable side")
	var control := Controls.new()
	control.event_turn_delay = 0.15
	check(control.request_turn(rules, Vector2i.UP) and control.request_turn(rules, Vector2i.LEFT), "two queued turns on ice")
	control.advance_time(0.149, rules)
	control.step(rules)
	check(rules.snake.direction == Vector2i.RIGHT, "delay before 0.15")
	control.advance_time(0.001, rules)
	control.step(rules)
	check(rules.snake.direction == Vector2i.UP, "first turn after 0.15")
	control.step(rules)
	check(rules.snake.direction == Vector2i.LEFT, "second turn in order")

	var app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame
	app._start_roguelike_run()
	check(app.screen == "playing" and app.risk_events.offers.is_empty(), "round one has no event")
	app.round_manager.advance_time(100.0)
	app._finish_timed_round()
	app.risk_events.planned_round = 0
	app.risk_events.prepare(2, 1.0)
	app.risk_events.presented = true
	app._open_screen("event_selection")
	check(app._save_shop_checkpoint(), "save pending selection")
	var original: Array = app.risk_events.offers.duplicate(true)
	app._main_menu()
	app._continue_saved_run()
	check(app.screen == "event_selection" and app.risk_events.offers == original, "round two offers persist")
	app.activate("event:-1")
	check(app.screen == "playing" and app.risk_events.event_id.is_empty(), "skip starts normal round")
	app.power_up_manager._owned.sprint = {"level": 1, "charges": -1, "active": true}
	app.risk_events.start("speed", 0, app.rules)
	var before: float = app.movement_step_seconds()
	var speed: float = app.risk_events.speed
	app._advance_risk_event(4.0)
	check(app.risk_events.speed != speed and app.movement_step_seconds() != before, "speed factor changes actual interval")
	app._hold_sprint(true)
	check(is_equal_approx(app.movement_step_seconds(), app.step_seconds() / app.risk_events.speed / 1.5), "speed and sprint combine")
	app._hold_sprint(false)

	app.risk_events.start("ice", 0, app.rules)
	app.round_manager.advance_time(100.0)
	app._finish_timed_round()
	check(app.screen == "shop" and app.round_manager.wallet.balance == 20 and app.round_manager.wallet.total_collected == 0, "reward adds currency once")
	app._finish_timed_round()
	check(app.round_manager.wallet.balance == 20, "second round finish does not pay")
	app.risk_events.planned_round = 3
	app.risk_events.offers.assign([{"id":"inverted", "reward":Events.NONE},{"id":"lava", "reward":1}])
	app.risk_events.choice = -2
	app._shop_unlock_at_usec = 0
	app._shop_closing = true
	app._shop_exit_session = app.power_up_manager.shop_snapshot().session_id
	app._finish_shop_exit(app._shop_exit_session)
	check(app.screen == "event_selection", "offer after shop")
	app._main_menu()
	app._continue_saved_run()
	check(app.screen == "event_selection" and app.risk_events.offers[0].id == "inverted", "reopen pending selection")
	app.activate("event:0")
	check(app.risk_events.event_id == "inverted" and app.round_manager.round_number == 3, "selected event starts")
	app._main_menu()
	app._continue_saved_run()
	check(app.screen == "playing" and app.risk_events.event_id == "inverted", "selected event survives reload")
	app.round_manager.advance_time(100.0)
	app._finish_timed_round()
	check(app.achievements.is_unlocked("thrill_only"), "thrill achievement")
	check(app.round_manager.wallet.balance == 20, "thrill pays no apples")
	var manager = app.power_up_manager
	manager.close_shop(manager.shop_snapshot().session_id)
	app.risk_events.start("ice", 2, app.rules)
	var level: int = manager.ability_level("sprint")
	app._complete_risk_event()
	check(manager.ability_level("sprint") == level + 1, "owned upgrade reward")
	app.risk_events.start("ice", 3, app.rules)
	var owned_count: int = manager.owned_snapshot().size()
	app._complete_risk_event()
	check(manager.owned_snapshot().size() >= owned_count and app.risk_events.reward_notice.contains("Stufe"), "weighted reward")
	app.risk_events.start("ice", 4, app.rules)
	app._complete_risk_event()
	check(app.risk_events.phoenix_until == 5 and manager.ability_level("phoenix") == 0, "two-round temporary phoenix")
	app.risk_events.start("ice", 1, app.rules)
	app._complete_risk_event()
	var shop: Dictionary = manager.open_shop(4, app.round_manager.wallet)
	check(shop.offers[0].event_free and shop.offers[0].price == 0, "free shop offer")
	var reloaded = load("res://scripts/powerups/power_up_manager.gd").new()
	reloaded._definitions = manager._definitions
	check(reloaded.restore_checkpoint(manager.checkpoint_state(), app.round_manager.wallet), "voucher checkpoint restored")
	check(reloaded.reroll(reloaded.shop_snapshot().session_id).success and reloaded.shop_snapshot().offers[0].event_free, "reroll retains voucher")
	var balance: int = app.round_manager.wallet.balance
	check(reloaded.purchase(reloaded.shop_snapshot().session_id, 0).ok and not reloaded.event_voucher and app.round_manager.wallet.balance == balance, "claim costs zero and consumes voucher")
	app.round_manager.round_number = 3
	app.round_manager.state = app.round_manager.State.RUNNING
	app._open_screen("playing")
	app.risk_events.start("lava", -1, app.rules)
	var actual_tail: Vector2i = app.rules.snake.cells[-1]
	app.risk_events.lava[actual_tail] = true
	app._check_event_contact()
	check(app.screen == "playing" and app.risk_events.phoenix_until == 0 and manager.phoenix_protected(),
		"lava tail contact consumes temporary revival")
	check(manager.ability_level("phoenix") == 0, "revival creates no ownership")
	app.risk_events.phoenix_until = 4
	app.round_manager.round_number = 4
	app.risk_events.clear_active()
	app._complete_risk_event()
	check(app.risk_events.phoenix_until == 0, "unused phoenix expires after second round")
	manager._owned.erase("shield")
	manager._owned.erase("phoenix")
	manager._owned.erase("rewind")
	manager._owned.erase("shedding")
	manager.event_phoenix_grace = 0.0
	app._sync_ability_pack()
	app._open_screen("playing")
	app.risk_events.start("lava", 0, app.rules)
	app.risk_events.lava[app.rules.snake.head] = true
	var death_balance: int = app.round_manager.wallet.balance
	check(app._check_event_contact() and app.screen == "dying", "unprotected lava head contact kills")
	check(app.round_manager.wallet.balance == death_balance and app.risk_events.lava.is_empty(), "death clears hazards and pays nothing")
	app._main_menu()
	app.activate("profile:unlocked")
	check(app.achievements.is_unlocked("thrill_only"), "unlocked profile includes new achievement")
	app.activate("sandbox:open")
	for id in Events.EVENTS:
		var button: Button = app.menus.action_buttons.get("sandbox:event:" + id)
		check(button != null, "sandbox exposes event button " + id)
		if button == null: continue
		button.pressed.emit()
		check(app.screen == "playing" and app.risk_events.event_id == id and app.risk_events.selected_reward == -1, "sandbox event " + id)
		if id == "psyche":
			var board = app.board_view
			app._advance_risk_event(0.4)
			board._process(0.01)
			check(board._event_floor.visible and board._event_floor.z_index < 0, "mandala stays below the actors")
			var age: float = board._floor_material.get_shader_parameter("age")
			board.set_animations_paused(true)
			board._process(1.0)
			check(is_equal_approx(age,board._floor_material.get_shader_parameter("age")), "pause holds the shader clock")
			board.set_animations_paused(false)
		if DisplayServer.get_name() != "headless":
			app._advance_risk_event(0.05)
			await RenderingServer.frame_post_draw
		app._open_sandbox_panel()
	app.queue_free()
	await process_frame
	for suffix in [".sqlite3", ".sqlite3-wal", ".sqlite3-shm", ".cfg", ".json", ".json.bak", ".json.tmp"]:
		if FileAccess.file_exists(base + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(base + suffix))
	print("RISK FOCUS ", checks, " checks, offer count ", count, ", failures ", errors)
	quit(int(not errors.is_empty()))
