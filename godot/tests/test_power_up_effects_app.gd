extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
const Main = preload("res://scenes/main.tscn")
const DomainTests = preload("res://tests/test_power_up_effects.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
const Laser = preload("res://scripts/enemies/laser_enemy.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Board = preload("res://scripts/presentation/board_view.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_real_main_registers_thirty_approved_products", "test_actual_shop_purchase_upgrade_and_hud",
		"test_enemy_body_hit_uses_one_charge_without_freezing_clock", "test_same_contact_survives_next_frame",
		"test_enemy_hit_after_grace_uses_normal_death", "test_laser_contact_is_absorbed",
		"test_shield_one_cannot_save_self_or_wall", "test_shield_two_cancels_self_step_and_input_recovers",
		"test_recharge_pauses_and_resumes_with_real_pause", "test_shop_and_boss_intro_freeze_recharge",
		"test_round_transition_keeps_inventory_and_cooldown", "test_all_four_actual_wall_crossings",
		"test_last_portal_charge_then_wall_death", "test_portal_enemy_destination_is_lethal_without_shield",
		"test_portal_and_shield_resolve_independently_at_destination", "test_high_speed_preserves_queue_and_one_portal_use",
		"test_reset_and_classic_have_no_abilities", "test_both_bosses_accept_shield_without_changing_phases",
		"test_all_worlds_preserve_split_segment_interpolation", "test_corner_double_wrap_has_no_cross_board_edge",
		"test_effects_pause_expire_and_remain_bounded", "test_hud_recharge_and_unlimited_status"]:
		_case = method
		var before: int = _failures.size()
		await call(method)
		if before == _failures.size(): _passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var filename: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(filename): DirAccess.remove_absolute(filename)
	return {"passed": _passed, "failures": _failures}

func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Power-up app / %s: %s" % [_case, message])

func _new_app(round_number: int = 1, production_registry: bool = false):
	var app = Main.instantiate()
	var stem: String = "user://tests/powerups_%d_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec(), _paths.size()]
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	_paths.append_array([app.database_path, app.preferences_path, app.display_preferences_path])
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.02
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _tree.process_frame
	# The original Shield/Portal regressions keep their deterministic two-item
	# fixture; the first case independently checks Main's complete real registry.
	if not production_registry:
		app.power_up_manager = Manager.new(391)
		for id in ["shield", "wall_portal"]:
			app.power_up_manager.register_definition(load("res://resources/powerups/%s.tres" % id))
	RoundFixture.start(app, round_number)
	if app.screen == "boss_intro": app.advance(app._boss_intro_seconds())
	app.enemy_director.clear()
	app._present_enemies()
	_expect(app.database_error.is_empty(), "isolated native SQLite opens")
	return app

func _dispose(app) -> void:
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame

func _grant(app, id: String, level: int) -> void:
	for i in range(100): app.round_manager.wallet.collect_apple()
	var helper = DomainTests.new()
	for i in range(level): _expect(helper.buy(app.power_up_manager, app.round_manager.wallet, id).get("ok", false), "grant fixture goes through actual purchase path")
	app._present_power_ups()
	app._update_round_hud()

func _mine(app, cell: Vector2i):
	var actor = Mine.new(55)
	actor.cell = cell
	actor.next_cell = cell
	actor.phase = "active"
	actor.phase_left = 100.0
	app.enemy_director.enemy = actor
	app.enemy_director.actors.assign([actor])
	return actor

func _edge(app, direction: Vector2i) -> void:
	var helper = DomainTests.new()
	var rules = helper._edge(direction)
	app.rules.snake.cells.assign(rules.snake.cells)
	app.rules.snake.direction = direction
	app.rules.food = rules.food
	app.rules.clear_turns()
	app.elapsed = 0.0
	app.board_view.reset_visuals(app.rules)
	app._present_power_ups()

func _self_pose(app) -> void:
	app.rules.snake.cells.assign([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	app.rules.snake.direction = Vector2i.UP
	app.rules.food = Vector2i(15, 15)
	app.rules.clear_turns()
	app.elapsed = 0.0
	app.board_view.reset_visuals(app.rules)
	app._on_direction(Vector2i.RIGHT)

func test_real_main_registers_thirty_approved_products() -> void:
	var app = await _new_app(1, true)
	_expect(app.power_up_manager.registered_ids() == PackedStringArray(["apple_breeder", "apple_duplicator", "apple_magnet", "black_hole", "bomb_tail", "burrow", "chain_lightning", "cosmic_suction", "discount_hunter", "doppelganger", "fate_dice", "fire_tail", "frost_wave", "golden_harvest", "luck", "phoenix", "predator", "rewind", "shedding", "shield", "shield_drone", "shock_wave", "snake_king", "sprint", "static_field", "time_slow", "time_thief", "unstoppable", "wall_portal", "wormhole"]), "production registry contains exactly the thirty approved items")
	await _dispose(app)

func test_actual_shop_purchase_upgrade_and_hud() -> void:
	var app = await _new_app()
	for i in range(100): app.round_manager.wallet.collect_apple()
	for level in range(1, 4):
		app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.001)
		app.advance(0.001)
		_expect(app.screen == "shop", "normal round completion opens real shop")
		var shop: Dictionary = app.context().shop
		for offer in shop.offers:
			if not offer.has("id"): continue
			var old_balance: int = app.round_manager.wallet.balance
			app.activate("shop_buy:%d:%d" % [shop.session_id, offer.slot])
			_expect(app.round_manager.wallet.balance == old_balance - int(offer.price), "native action spends next-level price")
			var card = app.menus.shop_view.cards[offer.slot]
			_expect(app.power_up_manager.ability_level(String(offer.id)) == level and (not card.offer.has("id") or card.offer.level == level), "card immediately displays new owned level")
		app._shop_closing = true
		app._shop_exit_session = int(app.context().shop.session_id)
		app._finish_shop_exit(app._shop_exit_session)
		app.enemy_director.clear()
		_expect(app.context().abilities.shield_level == level and app.context().abilities.portal_level == level, "upgrades survive next round")
	_expect(app.menus.ability_hud.visible, "abilities are visible in gameplay HUD")
	await _dispose(app)

func test_enemy_body_hit_uses_one_charge_without_freezing_clock() -> void:
	var app = await _new_app()
	_grant(app, "shield", 1)
	var actor = _mine(app, app.rules.snake.head)
	var time_left: float = app.round_manager.remaining_seconds
	app.advance(0.01)
	_expect(app.screen == "playing" and app.context().abilities.shield_charges == 0, "body hit survives using exactly one charge")
	_expect(actor.time > 0.0 and app.round_manager.remaining_seconds < time_left, "enemy and round time continue while contact is protected")
	await _dispose(app)

func test_same_contact_survives_next_frame() -> void:
	var app = await _new_app()
	_grant(app, "shield", 1)
	_mine(app, app.rules.snake.head)
	app.advance(0.01)
	app.advance(0.01)
	_expect(app.screen == "playing" and app.rules.phase == Rules.Phase.RUNNING, "same overlapping danger cannot kill next frame")
	await _dispose(app)

func test_enemy_hit_after_grace_uses_normal_death() -> void:
	var app = await _new_app()
	_grant(app, "shield", 1)
	app.power_up_manager.absorb_collision("enemy")
	app.power_up_manager.advance_gameplay(1.0)
	_mine(app, app.rules.snake.head)
	app.advance(0.01)
	_expect(app.screen == "dying" and app.board_view.is_dying(), "normal existing death path after grace")
	await _dispose(app)

func test_laser_contact_is_absorbed() -> void:
	var app = await _new_app(7)
	_grant(app, "shield", 1)
	var laser = Laser.new(88)
	laser.cell = Vector2i(2, 2)
	laser.next_cell = laser.cell
	laser.phase = "attack_active"
	laser.phase_left = 100
	laser.attack_cells.assign([app.rules.snake.head])
	app.enemy_director.enemy = laser
	app.enemy_director.actors.assign([laser])
	app.advance(0.01)
	_expect(app.screen == "playing" and app.context().abilities.shield_charges == 0, "actual lethal laser cell uses same shield policy")
	await _dispose(app)
	app = await _new_app(12)
	_grant(app, "shield", 1)
	var hunter = load("res://scripts/enemies/projectile_hunter_enemy.gd").new(93)
	hunter.cell = Vector2i(2, 2)
	hunter.next_cell = hunter.cell
	hunter.phase = "active"
	hunter.phase_left = 100.0
	hunter._attack_left = 100.0
	hunter.projectiles.assign([{"cell": app.rules.snake.head, "direction": Vector2i.RIGHT, "remaining": 0.1}])
	app.enemy_director.enemy = hunter
	app.enemy_director.actors.assign([hunter])
	app.advance(0.01)
	_expect(app.screen == "playing" and app.context().abilities.shield_charges == 0, "real projectile contact uses the same single shield charge")
	await _dispose(app)

func test_shield_one_cannot_save_self_or_wall() -> void:
	for collision in ["self", "wall"]:
		var app = await _new_app()
		_grant(app, "shield", 1)
		if collision == "self": _self_pose(app)
		else: _edge(app, Vector2i.RIGHT)
		app.advance(app.step_seconds())
		_expect(app.screen == "dying" and app.context().abilities.shield_charges == 1, "unsupported collision is fatal without wasting shield")
		await _dispose(app)

func test_shield_two_cancels_self_step_and_input_recovers() -> void:
	var app = await _new_app()
	_grant(app, "shield", 2)
	_self_pose(app)
	var body: Array[Vector2i] = app.rules.snake.cells.duplicate()
	app.advance(app.step_seconds())
	_expect(app.rules.snake.cells == body and app.screen == "playing" and app.context().abilities.shield_charges == 0, "self contact keeps valid unchanged body")
	app._on_direction(Vector2i.LEFT)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == Vector2i(4, 5) and app.rules.snake.cells.size() == body.size(), "new direction escapes without duplicate old input")
	await _dispose(app)

func test_recharge_pauses_and_resumes_with_real_pause() -> void:
	var app = await _new_app()
	_grant(app, "shield", 3)
	app.power_up_manager.absorb_collision("enemy")
	app._on_pause()
	app.advance(30.0)
	_expect(app.context().abilities.shield_recharge == 20.0, "real pause freezes countdown")
	app.activate("resume")
	app.advance(19.0)
	_expect(is_equal_approx(app.context().abilities.shield_recharge, 1.0), "active hitch counts real gameplay seconds")
	app.advance(1.0)
	_expect(app.context().abilities.shield_charges == 1 and app.context().abilities.shield_recharge == 0.0, "exact active 20 seconds recharge once")
	await _dispose(app)

func test_shop_and_boss_intro_freeze_recharge() -> void:
	var app = await _new_app()
	_grant(app, "shield", 3)
	app.power_up_manager.absorb_collision("enemy")
	app.round_manager.advance_time(app.round_manager.remaining_seconds - 0.1)
	app.advance(0.1)
	var left: float = app.context().abilities.shield_recharge
	app.advance(50.0)
	_expect(app.screen == "shop" and app.context().abilities.shield_recharge == left, "real shop freezes timer")
	app.power_up_manager.close_shop(app.context().shop.session_id)
	app.round_manager._begin_round(10)
	app._start_roguelike_round()
	app.advance(0.5)
	_expect(app.screen == "boss_intro" and app.context().abilities.shield_recharge == left, "non-gameplay intro freezes cooldown")
	await _dispose(app)

func test_round_transition_keeps_inventory_and_cooldown() -> void:
	var app = await _new_app()
	_grant(app, "shield", 3)
	_grant(app, "wall_portal", 2)
	app.power_up_manager.absorb_collision("enemy")
	app.power_up_manager.use_portal()
	app.round_manager._begin_round(5)
	app._start_roguelike_round()
	_expect(app.context().abilities.shield_recharge == 20.0 and app.context().abilities.portal_charges == 1, "round start does not reset inventory, cooldown or spent portal count")
	await _dispose(app)

func test_all_four_actual_wall_crossings() -> void:
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var app = await _new_app()
		_grant(app, "wall_portal", 1)
		_edge(app, direction)
		var old: Array[Vector2i] = app.rules.snake.cells.duplicate()
		app.advance(app.step_seconds())
		_expect(app.screen == "playing" and app.context().abilities.portal_charges == 0 and app.rules.board.contains(app.rules.snake.head), "one real crossing per boundary")
		_expect(app.rules.snake.cells[1] == old[0] and app.rules.snake.cells[2] == old[1] and app.rules.snake.direction == direction, "body follows unchanged direction and length")
		_expect(app.board_view._ability_events.any(func(event): return event.kind == "portal"), "entry and exit effect emitted immediately")
		await _dispose(app)

func test_last_portal_charge_then_wall_death() -> void:
	var app = await _new_app()
	_grant(app, "wall_portal", 1)
	_edge(app, Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_edge(app, Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_expect(app.screen == "dying" and app.context().abilities.portal_charges == 0, "second wall remains lethal at zero charges")
	await _dispose(app)

func test_portal_enemy_destination_is_lethal_without_shield() -> void:
	var app = await _new_app()
	_grant(app, "wall_portal", 1)
	_edge(app, Vector2i.RIGHT)
	_mine(app, Vector2i(0, app.rules.board.rows / 2))
	app.advance(app.step_seconds())
	_expect(app.rules.snake.head == Vector2i(0, app.rules.board.rows / 2) and app.screen == "dying" and app.context().abilities.portal_charges == 0, "destination hazard wins without portal immunity")
	await _dispose(app)

func test_portal_and_shield_resolve_independently_at_destination() -> void:
	var app = await _new_app()
	_grant(app, "shield", 1)
	_grant(app, "wall_portal", 1)
	_edge(app, Vector2i.RIGHT)
	_mine(app, Vector2i(0, app.rules.board.rows / 2))
	app.advance(app.step_seconds())
	_expect(app.screen == "playing" and app.context().abilities.portal_charges == 0 and app.context().abilities.shield_charges == 0, "portal spends its crossing, shield separately absorbs real enemy destination")
	await _dispose(app)

func test_high_speed_preserves_queue_and_one_portal_use() -> void:
	var app = await _new_app()
	app.difficulty = "hard"
	_grant(app, "wall_portal", 2)
	_edge(app, Vector2i.RIGHT)
	app.advance(app.step_seconds())
	app._on_direction(Vector2i.UP)
	app.advance(app.step_seconds())
	_expect(app.rules.snake.direction == Vector2i.UP and app.context().abilities.portal_charges == 1, "normal queued turn immediately after high-speed wrap, no duplicate crossing")
	await _dispose(app)

func test_reset_and_classic_have_no_abilities() -> void:
	var app = await _new_app()
	_grant(app, "shield", 3)
	_grant(app, "wall_portal", 4)
	app._restart_current_mode()
	_expect(app.context().abilities.shield_level == 0 and app.context().abilities.portal_level == 0 and app.board_view._ability_events.is_empty(), "new run resets all levels, effects and timers")
	app._start_round()
	_edge(app, Vector2i.RIGHT)
	app.advance(app.step_seconds())
	_expect(app.mode == "classic" and app.screen == "dying" and not app.context().has("abilities"), "classic uses original wall collision")
	await _dispose(app)

func test_both_bosses_accept_shield_without_changing_phases() -> void:
	for round_number in [10, 20]:
		var app = await _new_app(round_number)
		_grant(app, "shield", 2)
		app.enemy_director.start_round(round_number, app.rules)
		app.enemy_director.begin_boss_fight(app.rules)
		var boss = app.enemy_director.enemy
		var danger: Array[Vector2i] = boss.danger_cells()
		_expect(not danger.is_empty(), "actual boss body is lethal")
		if danger.is_empty():
			await _dispose(app)
			continue
		var head: Vector2i = danger[0]
		app.rules.snake.cells.assign([head, head + Vector2i.LEFT, head + Vector2i.LEFT * 2])
		var remaining: float = app.round_manager.remaining_seconds
		var boss_time: float = boss.time
		var phase: String = boss.phase
		app.advance(0.01)
		_expect(app.screen == "playing" and app.context().abilities.shield_charges == 0, "actual boss contact consumes shield instead of dying")
		_expect(boss.time > boss_time and app.round_manager.remaining_seconds < remaining, "protected contact does not freeze boss or round clocks")
		_expect(app.round_manager.round_number == round_number and boss.phase == phase, "shield cannot skip a boss phase")
		await _dispose(app)

func _check_split(view, detail: String) -> void:
	for alpha in [0.0, 0.25, 0.49, 0.5, 0.51, 0.75, 1.0]:
		var points: PackedVector2Array = view.visual_positions(alpha)
		for point in points: _expect(point.is_finite(), detail + " finite segment position")
		for path in view.portal_paths(alpha):
			for index in range(1, path.size()):
				# Rounding merges collinear cells into long legal spans. This
				# three-segment fixture can span its body length, not the board.
				_expect(path[index - 1].distance_to(path[index]) <= Layout.CELL_SIZE * (view._cells.size() + 1), detail + " no cross-board ribbon edge")

func test_all_worlds_preserve_split_segment_interpolation() -> void:
	var app = await _new_app()
	_grant(app, "wall_portal", 4)
	for world in Catalog.BACKGROUND_IDS:
		app.board_view.set_appearance("cyber", world)
		for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			_edge(app, direction)
			for step in range(4):
				app.advance(app.step_seconds())
				_check_split(app.board_view, world)
	_expect(app.context().abilities.portal_unlimited, "repeated all-world crossings never exhaust level four")
	await _dispose(app)

func test_corner_double_wrap_has_no_cross_board_edge() -> void:
	var app = await _new_app()
	_grant(app, "wall_portal", 4)
	var last_column: int = app.rules.board.columns - 1
	var last_row: int = app.rules.board.rows - 1
	app.rules.snake.cells.assign([Vector2i(last_column, 0), Vector2i(last_column - 1, 0), Vector2i(last_column - 2, 0)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.board_view.reset_visuals(app.rules)
	app.advance(app.step_seconds())
	app._on_direction(Vector2i.UP)
	app.advance(app.step_seconds())
	_check_split(app.board_view, "double corner wrap")
	_expect(app.rules.snake.head == Vector2i(0, last_row) and app.screen == "playing", "corner wraps both axes on successive steps")
	await _dispose(app)

func test_effects_pause_expire_and_remain_bounded() -> void:
	var view = Board.new()
	_tree.root.add_child(view)
	var rules = Rules.new()
	rules.start_round()
	view.reset_visuals(rules)
	for i in range(50): view.play_shield_effect("hit")
	_expect(view._ability_events.size() == 8, "effects are strictly bounded")
	view.set_animations_paused(true)
	view._process(2.0)
	_expect(view._ability_events[0].age == 0.0, "visual effects pause")
	view.set_animations_paused(false)
	view._process(2.0)
	_expect(view._ability_events.is_empty(), "effects expire without nodes or lingering hazards")
	view.queue_free()
	await _tree.process_frame

func test_hud_recharge_and_unlimited_status() -> void:
	var app = await _new_app()
	_grant(app, "shield", 3)
	_grant(app, "wall_portal", 4)
	app.power_up_manager.absorb_collision("enemy")
	app.power_up_manager.advance_gameplay(5.0)
	app._update_round_hud()
	var hud = app.menus.ability_hud
	_expect(hud._shield.text.contains("15.0") and hud._portal.text.contains("∞") and is_equal_approx(hud._progress.value, 0.25), "HUD shows real countdown, quarter progress and unlimited portal")
	_expect(not hud._progress.get_rect().intersects(hud._portal.get_rect()), "recharge bar must not cover portal charges")
	await _dispose(app)
