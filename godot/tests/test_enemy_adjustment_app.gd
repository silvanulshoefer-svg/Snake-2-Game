extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Fake-apple regressions through the real controller, existing wallet and shop.
## Temporary resources/configs belong only to this suite; no gameplay effects.

const Main = preload("res://scenes/main.tscn")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const PowerUps = preload("res://scripts/powerups/power_up_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_fake_ten_apples_become_nine", "test_fake_three_apples_become_two",
		"test_fake_one_apple_becomes_zero", "test_fake_zero_apples_stay_zero",
		"test_repeated_contact_checks_cannot_debit_one_fake_twice",
		"test_existing_head_contact_updates_hud_before_any_step",
		"test_body_contact_cannot_consume_or_debit_a_fake",
		"test_expired_fake_cannot_debit_an_incoming_head",
		"test_fake_produces_no_normal_apple_effects_or_length_change",
		"test_normal_apple_after_fake_still_grows_and_credits_once",
		"test_shop_displays_and_spends_the_reduced_existing_wallet",
		"test_shop_affordability_uses_balance_after_fake",
		"test_pause_cannot_consume_a_touching_fake",
		"test_all_six_worlds_share_the_same_one_apple_penalty",
		"test_director_reports_one_wallet_penalty_and_no_shrink_request"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size():
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value:
		_failures.append("Enemy adjustment app / %s: %s" % [_case, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/enemy_adjustment_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _new_app(balance: int = 3):
	var app = Main.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.display_preferences_path = _path("display.cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	_expect(app.database_error.is_empty(), "Only an isolated temporary SQLite store opens.")
	RoundFixture.start(app, 16)
	var actor = app.enemy_director.enemy
	actor.cell = Vector2i(2, 2)
	actor.next_cell = actor.cell
	actor.heading = Vector2i.RIGHT
	actor._activate(app.rules)
	actor.next_cell = actor.cell
	actor.phase_left = 100.0
	app.rules.food = Vector2i(21, 17)
	app.rules.snake.cells.clear()
	for index in range(8):
		app.rules.snake.cells.append(Vector2i(14 - index, 10))
	app.rules.snake.direction = Vector2i.RIGHT
	app.rules.clear_turns()
	app.board_view.reset_visuals(app.rules)
	for index in range(balance):
		app.round_manager.collect_apple()
	app._update_round_hud()
	app._present_enemies()
	return app


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _fake(app, spot: Vector2i, lifetime: float = 1.0) -> void:
	app.enemy_director.enemy.fake_apples.append({"cell": spot, "remaining": lifetime, "duration": lifetime})


func _balance_label(app) -> Label:
	return app.menus.find_child("AppleBalanceValue", true, false) as Label


func _matrix(before: int, after: int) -> void:
	var app = await _new_app(before)
	var target: Vector2i = app.rules.snake.head + Vector2i.RIGHT
	_fake(app, target)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == target and app.rules.snake.cells.size() == 8, "A pickup uses the ordinary grid step and preserves all eight segments.")
	_expect(app.round_manager.wallet.balance == after and app.context().balance == after, "The current run wallet must change from %d to %d exactly." % [before, after])
	_expect(app.round_manager.wallet.total_collected == before and app.round_manager.round_apples == before and app.rules.score == 0, "A fake cannot count as a collected real apple, credit the wallet or alter score.")
	_expect(app.enemy_director.enemy.fake_apples.is_empty(), "The collected fake disappears even when no balance can be debited.")
	var label: Label = _balance_label(app)
	_expect(label != null and label.text == str(after), "The existing native balance HUD must immediately show the result.")
	await _dispose(app)


func test_fake_ten_apples_become_nine() -> void:
	await _matrix(10, 9)


func test_fake_three_apples_become_two() -> void:
	await _matrix(3, 2)


func test_fake_one_apple_becomes_zero() -> void:
	await _matrix(1, 0)


func test_fake_zero_apples_stay_zero() -> void:
	await _matrix(0, 0)


func test_repeated_contact_checks_cannot_debit_one_fake_twice() -> void:
	var app = await _new_app(10)
	_fake(app, app.rules.snake.head)
	for index in range(10):
		app._apply_enemy_pickups()
		app.advance(0.001)
	_expect(app.round_manager.wallet.balance == 9 and app.enemy_director.enemy.fake_apples.is_empty(), "Repeated collision checks and frame slices may debit this consumed fake only once.")
	_expect(app.rules.snake.cells.size() == 8 and app.round_manager.wallet.total_collected == 10, "Deduplication preserves Snake length and lifetime collection statistics.")
	await _dispose(app)


func test_existing_head_contact_updates_hud_before_any_step() -> void:
	var app = await _new_app(3)
	var before: Array = app.rules.snake.cells.duplicate()
	_fake(app, app.rules.snake.head)
	app._apply_enemy_pickups()
	var label: Label = _balance_label(app)
	_expect(app.round_manager.wallet.balance == 2 and label != null and label.text == "2", "Contact itself updates the wallet and HUD without waiting for movement or a later frame.")
	_expect(app.rules.snake.cells == before, "A direct pickup does not move, grow or shorten any segment.")
	await _dispose(app)


func test_body_contact_cannot_consume_or_debit_a_fake() -> void:
	var app = await _new_app(3)
	_fake(app, app.rules.snake.cells[3])
	app.advance(0.001)
	_expect(app.round_manager.wallet.balance == 3 and app.enemy_director.enemy.fake_apples.size() == 1, "A middle-body overlap is not a head pickup and cannot debit anything.")
	_expect(app.rules.snake.cells.size() == 8 and app.rules.score == 0, "Body-only fake contact keeps length and score unchanged.")
	await _dispose(app)


func test_expired_fake_cannot_debit_an_incoming_head() -> void:
	var app = await _new_app(3)
	_fake(app, app.rules.snake.head + Vector2i.RIGHT, 0.02)
	app.advance(app.step_seconds())
	_expect(app.round_manager.wallet.balance == 3 and app.enemy_director.enemy.fake_apples.is_empty(), "A fake that expires before the incoming step cannot charge an expired pickup.")
	_expect(app.rules.snake.cells.size() == 8 and app.rules.score == 0, "Expired fake contacts neither change length nor count as a real apple.")
	await _dispose(app)


func test_fake_produces_no_normal_apple_effects_or_length_change() -> void:
	var app = await _new_app(3)
	var real_food: Vector2i = app.rules.food
	_fake(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells.size() == 8 and app.board_view.visual_positions().size() == 8, "Both logical and animated Snake retain every segment.")
	_expect(app.board_view.particles.is_empty() and app.board_view.food_ghosts.is_empty()
		and app.board_view.growth_effects.is_empty() and app.board_view.digestion_effects.is_empty(), "A fake cannot emit any ordinary eating, digestion, growth or food-ghost effect.")
	_expect(app.menus.score_feedback == 0.0 and app.rules.score == 0 and app.rules.food == real_food, "A fake cannot pulse the score, award points or replace the real apple.")
	_expect(app.round_manager.wallet.balance == 2, "The one-apple debit remains the only collected-fake effect.")
	await _dispose(app)


func test_normal_apple_after_fake_still_grows_and_credits_once() -> void:
	var app = await _new_app(3)
	_fake(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	var real_target: Vector2i = app.rules.snake.head + Vector2i.RIGHT
	app.rules.food = real_target
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == real_target and app.rules.snake.cells.size() == 9 and app.rules.score == 1, "The following genuine apple still grows once and awards one point.")
	_expect(app.round_manager.wallet.balance == 3 and app.round_manager.wallet.total_collected == 4 and app.round_manager.round_apples == 4, "A genuine apple credits the same existing wallet and collection counters once after a fake debit.")
	_expect(not app.board_view.growth_effects.is_empty() and not app.board_view.food_ghosts.is_empty(), "Genuine eating still produces its original growth and fading-apple effects.")
	app.advance(0.001)
	_expect(app.round_manager.wallet.balance == 3 and app.round_manager.wallet.total_collected == 4, "A later contact check cannot duplicate a real apple credit.")
	await _dispose(app)


func _register_shop_fixture(app, price: int) -> void:
	# This isolated price fixture owns slot zero; production products are tested
	# separately and must not change the intended wallet-affordability boundary.
	app.power_up_manager = PowerUps.new(13)
	var definition = Definition.new()
	definition.id = &"fake_penalty_shop_fixture"
	definition.display_name = "Isolierter Wallet-Test"
	definition.description = "Testdatensatz ohne Spieleffekt."
	definition.rarity = "common"
	definition.price = price
	definition.max_level = 1
	_expect(app.power_up_manager.register_definition(definition), "A test-only definition can exercise existing shop affordability without adding production content.")


func _finish_round(app) -> void:
	app.round_manager._elapsed_seconds = Schedule.duration_for(16) - 0.001
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = 0.001
	app.elapsed = 0.0
	app.advance(0.002)


func _shop_balance(app) -> Label:
	return app.menus.find_child("ShopAppleBalance", true, false) as Label


func test_shop_displays_and_spends_the_reduced_existing_wallet() -> void:
	var app = await _new_app(3)
	# At the shop for round 17, base one costs ceil(1 * 1.64) = two.
	_register_shop_fixture(app, 1)
	var wallet = app.round_manager.wallet
	_fake(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_finish_round(app)
	var label: Label = _shop_balance(app)
	_expect(app.screen == "shop" and app.context().shop.balance == 2 and label != null and label.text == "2", "The next actual shop context and native label show the already reduced two-apple balance.")
	_expect(app.round_manager.wallet == wallet and app.power_up_manager.shop_snapshot().balance == 2, "The shop reads the original run wallet rather than a separate currency or stale copy.")
	_expect(app.context().shop.offers[0].can_buy and not app.menus.shop_view.cards[0].buy_button.disabled, "An offer priced at the exact remaining balance is affordable.")
	var action: String = "shop_buy:%d:0" % int(app.context().shop.session_id)
	app.activate(action)
	label = _shop_balance(app)
	_expect(wallet.balance == 0 and app.context().shop.balance == 0 and label != null and label.text == "0", "The unchanged shop purchase spends exactly the remaining original wallet and immediately updates its label.")
	app.activate(action)
	_expect(wallet.balance == 0 and wallet.total_collected == 3, "A duplicate shop action cannot overdraw or rewrite real collection history.")
	await _dispose(app)


func test_shop_affordability_uses_balance_after_fake() -> void:
	var app = await _new_app(5)
	# Base two costs four for round 17; the fake makes it unaffordable.
	_register_shop_fixture(app, 3)
	_fake(app, app.rules.snake.head + Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_finish_round(app)
	_expect(app.screen == "shop" and app.context().shop.balance == 4, "The shop receives the four apples left by the fake.")
	_expect(not app.context().shop.offers[0].can_buy and app.menus.shop_view.cards[0].buy_button.disabled, "An offer formerly affordable at five apples becomes disabled after the one-apple penalty.")
	app.activate("shop_buy:%d:0" % int(app.context().shop.session_id))
	_expect(app.round_manager.wallet.balance == 4 and app.power_up_manager.owned_snapshot().is_empty(), "A stale purchase intention cannot spend the pre-penalty balance or grant an unaffordable power-up.")
	await _dispose(app)


func test_pause_cannot_consume_a_touching_fake() -> void:
	var app = await _new_app(3)
	_fake(app, app.rules.snake.head)
	app._on_pause()
	app._apply_enemy_pickups()
	app.advance(10.0)
	_expect(app.round_manager.wallet.balance == 3 and app.enemy_director.enemy.fake_apples.size() == 1, "Pause preserves both the touching fake and current balance.")
	app.activate("resume")
	app.advance(0.001)
	_expect(app.round_manager.wallet.balance == 2 and app.enemy_director.enemy.fake_apples.is_empty(), "Resume consumes the same touching fake exactly once.")
	await _dispose(app)


func test_all_six_worlds_share_the_same_one_apple_penalty() -> void:
	var app = await _new_app(6)
	var expected_balance: int = 6
	for world in Catalog.BACKGROUND_IDS:
		app.background_id = world
		_fake(app, app.rules.snake.head)
		app._present_enemies()
		_expect(app.enemy_director.snapshot().effect_cells.any(func(effect): return effect.kind == "fake_apple"), "Every world retains the existing distinct fake-apple visual effect data.")
		app._apply_enemy_pickups()
		expected_balance -= 1
		var label: Label = _balance_label(app)
		_expect(app.round_manager.wallet.balance == expected_balance and label != null and label.text == str(expected_balance), "World %s uses the same wallet debit and immediate HUD." % world)
		_expect(app.rules.snake.cells.size() == 8 and app.rules.score == 0, "A world selection cannot restore fake shrinking or real-apple scoring.")
	await _dispose(app)


func test_director_reports_one_wallet_penalty_and_no_shrink_request() -> void:
	var app = await _new_app(3)
	_fake(app, app.rules.snake.head)
	var contact: Dictionary = app.enemy_director.resolve_head_contact(app.rules)
	_expect(int(contact.get("apple_penalty", 0)) == 1 and not contact.has("shrink_segments"), "The Director reports a wallet penalty instead of the removed Snake-shrink instruction.")
	_expect(app.round_manager.wallet.balance == 3 and app.rules.snake.cells.size() == 8, "The Director does not mutate controller-owned wallet or Snake state itself.")
	contact = app.enemy_director.resolve_head_contact(app.rules)
	_expect(int(contact.get("apple_penalty", 0)) == 0 and app.enemy_director.enemy.fake_apples.is_empty(), "The next Director check cannot report the already consumed fake again.")
	await _dispose(app)
