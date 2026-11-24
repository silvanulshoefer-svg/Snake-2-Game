extends SceneTree

const Main := preload("res://scenes/main.tscn")
const States := preload("res://scripts/roguelike/ability_pack_state.gd")
const Art := preload("res://scripts/presentation/ability_pack_art.gd")
const Store := preload("res://scripts/powerups/power_up_manager.gd")
const Wallet := preload("res://scripts/roguelike/apple_wallet.gd")
const Mine := preload("res://scripts/enemies/mine_enemy.gd")
const Hunter := preload("res://scripts/enemies/projectile_hunter_enemy.gd")
const Rules := preload("res://scripts/core/snake_rules.gd")
const Prices := preload("res://scripts/powerups/power_up_prices.gd")
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)

func own(app, id: String, level: int) -> void:
	app.power_up_manager._owned[id] = {"level": level, "charges": -1}
	app._sync_ability_pack()

func run() -> void:
	var app = Main.instantiate()
	var base := "user://pack8_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame
	check(app.screen == "main", "main scene loads")
	for id in States.IDS:
		var manager := Store.new(15)
		manager._definitions[id] = app.power_up_manager._definitions[id]
		check(manager._definitions[id].icon != null, "icon " + id)
		var wallet := Wallet.new()
		wallet.balance = 100
		manager.open_shop(1, wallet)
		for level in range(1, 4):
			check(manager.purchase(manager._session_id, 0).ok and manager.ability_level(id) == level, "shop level %s %d" % [id, level])
		check(not manager._offers[0].has("id"), "max level " + id)
	check(Prices.for_round(20, 2, 120, 25) == 16, "stacked rounding")
	app._start_roguelike_run()
	app.enemy_director.clear()
	own(app, "chain_lightning", 3)
	own(app, "bomb_tail", 3)
	own(app, "shield_drone", 1)
	own(app, "golden_harvest", 3)
	own(app, "apple_duplicator", 3)
	own(app, "wormhole", 1)
	own(app, "discount_hunter", 2)
	own(app, "shedding", 3)
	var state = app.ability_pack
	var rules: SnakeRules = app.rules
	var mine := Mine.new(1)
	mine.cell = rules.snake.head + Vector2i(2, 0)
	mine.phase = "active"
	state.clocks.chain_lightning = 0.0
	state.advance(0.01, rules, app.enemy_director)
	check(state.clocks.chain_lightning == 0.0, "ready lightning waits for a target")
	state.chain_checked = false
	app.enemy_director.actors.append(mine)
	state.advance(0.01, rules, app.enemy_director)
	check(app.enemy_director.ability_status.flags(mine).ability_stunned and state.clocks.chain_lightning == 8.0, "chain stuns and starts cooldown")
	var decoy_director = app.enemy_director.get_script().new()
	var illusionist = preload("res://scripts/enemies/illusionist_enemy.gd").new(4)
	illusionist.cell = Vector2i(2, 2)
	illusionist.phase = "active"
	illusionist.fake_apples.append({"cell": Vector2i(7, 7), "remaining": 0.1, "duration": 0.1})
	decoy_director.enemy = illusionist
	decoy_director.actors.append(illusionist)
	var impact: Array[Vector2i] = [illusionist.cell]
	decoy_director.resolve_predator_contact(impact, "bomb_tail")
	check(illusionist.ability_defeated and is_equal_approx(decoy_director.next_update_boundary(), 0.1),
		"defeated illusionist schedules surviving decoy expiry without nanosecond ticks")
	decoy_director.advance_time(0.1, rules)
	check(decoy_director.enemy == null and illusionist.fake_apples.is_empty(), "decoy expires and its defeated owner is retired")
	var hunter := Hunter.new(3)
	hunter.phase = "active"
	hunter.cell = Vector2i(2, 2)
	hunter.projectiles.append({"cell": rules.snake.head, "direction": Vector2i.LEFT, "remaining": 0.3})
	app.enemy_director.actors.append(hunter)
	check(not app._actual_enemy_contact() and hunter.projectiles.is_empty() and state.drone_charges == 0, "projectile removed before damage")
	state.clocks.bomb_tail = 0.0
	state.leave_tail(mine.cell)
	state.advance(0.901, rules, app.enemy_director)
	check(mine.ability_defeated and app.run_statistics.data.enemies == 1, "bomb kills once through director")
	state.advance(15.0, rules, app.enemy_director)
	check(state.drone_charges == 1, "drone recharge")
	hunter.projectiles.append({"cell": rules.snake.head + Vector2i.RIGHT, "direction": Vector2i.LEFT, "remaining": 0.01})
	check(not hunter._tick_projectiles(0.02, rules) and hunter.projectiles.is_empty(), "swept projectile intercepted")
	app.enemy_director.clear()
	state.harvested = 5
	check(not rules.claim_food().is_empty() and rules.collect_claimed_food() == 5, "magnet arrival receives golden harvest")
	state.harvested = 5
	rules.food = rules.snake.head + rules.snake.direction
	rules.food_golden = false
	var purchase: Dictionary = rules.step()
	check(purchase.apple_value == 5 and state.harvested == 0, "harvest upgrades real collection")
	app._credit_real_apple(purchase.apple_value)
	check(app.round_manager.wallet.balance == 5 and app.run_statistics.data.gold_apples == 1, "gold credited once")
	state.rng.seed = 7
	for i in range(18): state.duplicate_apple(rules, app.enemy_director)
	check(rules.extra_food.size() == States.MAX_DUPLICATES and rules.extra_food.all(func(apple): return apple.duplicate), "duplicate provenance and cap")
	var id: int = rules.extra_food[0].id
	var count: int = rules.extra_food.size()
	app._credit_real_apple(rules.collect_extra(id), false, rules.last_apple_duplicate)
	check(rules.extra_food.size() == count - 1, "dupes cannot breed")
	state.gates.assign([rules.snake.head + Vector2i.RIGHT, Vector2i(8, 8)])
	var before_direction: Vector2i = rules.snake.direction
	rules._pending_growth = 0
	var before_size: int = rules.snake.cells.size()
	rules.food = Vector2i(1, 1)
	var entrance: Vector2i = state.gates[0]
	state.gates[1] = rules.snake.cells[1]
	check(app._wormhole_exit(entrance, before_direction) == entrance, "occupied wormhole exit rejected")
	state.gates[1] = Vector2i(8, 8)
	var worm = rules.step(true, {"wormhole": app._wormhole_exit})
	check(worm.has("wormhole_entry") and rules.snake.head == Vector2i(8, 8)
		and rules.snake.direction == before_direction and rules.snake.cells.size() == before_size, "wormhole moves only the head")
	rules.step(true, {"wormhole": app._wormhole_exit})
	check(rules.snake.head == Vector2i(9, 8), "no immediate return")
	var shed := Rules.new()
	shed.start_round()
	var body: Array[Vector2i] = [Vector2i(5,5),Vector2i(5,6),Vector2i(4,6),Vector2i(4,5),Vector2i(4,4),Vector2i(5,4),Vector2i(6,4),Vector2i(6,5),Vector2i(6,6)]
	shed.snake.cells.assign(body)
	shed.snake.direction = Vector2i.RIGHT
	shed.food = Vector2i(30, 16)
	var shedding := shed.step(true, {"shed": 7})
	check(shedding.get("shed_cells", []).size() == 7 and shed.snake.head == Vector2i(6,5), "shedding prevents a lethal tail collision")
	var underground := Rules.new()
	underground.start_round()
	underground.snake.cells.assign(body)
	underground.snake.direction = Vector2i.RIGHT
	underground.food = Vector2i(30, 16)
	var buried_hit := underground.step(true, {"shed": 7, "underground": true})
	check(not buried_hit.has("shed_cells") and underground.phase == Rules.Phase.GAME_OVER,
		"self-collision stays lethal underground even with shedding")
	var death := Rules.new()
	death.start_round()
	death.snake.cells.assign(body)
	death.snake.direction = Vector2i.LEFT
	check(not death.step(true, {"shed": 7, "lethal_self": true}).has("shed_cells") and death.phase == Rules.Phase.GAME_OVER, "unstoppable remains lethal")

	# Render each of the eleven effect PNGs using the actual BoardView.
	state.effects.clear()
	state.gates.assign([Vector2i(4, 4), Vector2i(34, 15)])
	state.bombs.append({"cell": Vector2i(7, 11), "left": 0.4, "radius": 2, "stun": false})
	var sprite_names := ["chain_lightning_bolt", "chain_lightning_impact", "bomb_tail_explosion",
		"shedding_fragment", "shield_drone_impact", "golden_harvest_effect", "apple_duplicator_effect"]
	for index in range(sprite_names.size()):
		state.effect(sprite_names[index], Vector2i(4 + index * 5, 8), 65.0, Vector2i(8, 8))
	app.board_view.reset_visuals(rules)
	app._update_round_hud()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(Art.textures.size() == 11 and not Art.textures.values().has(null), "all effect PNGs drawn")
		if "--capture" in OS.get_cmdline_user_args():
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/pack8.png"))
	state.harvested = 4
	state.drone_charges = 0
	state.clocks.shield_drone = 6.0
	rules.snake.cells.assign([Vector2i(15, 8), Vector2i(14, 8), Vector2i(13, 8)])
	app.round_manager.advance_time(app.round_manager.remaining_seconds)
	app._finish_timed_round()
	check(app.run_checkpoint.load_checkpoint().get("ability_pack", {}).get("harvested") == 4, "pack persisted at shop")
	app._main_menu()
	app._continue_saved_run()
	check(app.screen == "shop" and state.harvested == 4 and state.clocks.get("shield_drone") == 6.0
		and state.gates.is_empty() and state.bombs.is_empty(), "resumption restores counters and clears transients")
	app._main_menu()
	app.activate("profile:unlocked")
	app.activate("sandbox:open")
	app.activate("sandbox:round:2")
	app._on_sandbox_toggle()
	app.activate("sandbox:level:shield_drone:3")
	check(app.sandbox.active and state.drone_charges == 3, "sandbox catalogue and actual effects")
	app.queue_free()
	await process_frame
	print("PACK8_TEST ", failures)
	quit(0 if failures.is_empty() else 1)
