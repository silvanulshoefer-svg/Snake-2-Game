extends SceneTree

const Main = preload("res://scenes/main.tscn")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
var failures: Array[String] = []
var app
var base := "user://stats_test_%s_%d" % [Time.get_ticks_usec(), OS.get_process_id()]

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, key: String) -> void:
	if not ok: failures.append(key)

func instance() -> void:
	app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame

func grant(id: String) -> void:
	var definition = app.power_up_manager._definitions[id]
	app.power_up_manager._owned[id] = {"level": 1, "charges": definition.charges_after_purchase(1, -1),
		"active": false, "effect_remaining": 0.0, "cooldown_remaining": 0.0, "spent": 0}

func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless" or "--capture" not in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/" + file)) == OK, file)

func run() -> void:
	await instance()
	app._start_roguelike_run()
	app.advance(0.035)
	var stats: Dictionary = app.run_statistics.data
	app._credit_real_apple(1)
	app._credit_real_apple(5)
	check(stats.normal_apples == 1 and stats.gold_apples == 1 and stats.earned == 6, "apple values")
	check(is_equal_approx(stats.seconds, 0.035), "actual active time")
	grant(app.PowerUpManager.FROST)
	grant(app.PowerUpManager.SLOW)
	check(app._activate_ability(app.PowerUpManager.FROST), "manual frost")
	check(app._activate_ability(app.PowerUpManager.SLOW, true), "automatic slow")
	check(not app._activate_ability(app.PowerUpManager.SLOW, true), "rejected duplicate activation")
	var mine = Mine.new(31)
	mine.cell = Vector2i(10, 10)
	mine.phase = "active"
	app.enemy_director.actors.append(mine)
	var contact: Array[Vector2i] = [Vector2i(10, 10)]
	app.enemy_director.resolve_predator_contact(contact)
	app.enemy_director.resolve_predator_contact(contact)
	check(stats.enemies == 1 and stats.manual == 1 and stats.automatic == 1, "kill and activation counts")
	grant(app.PowerUpManager.PHOENIX)
	app.rules.snake.cells.assign([Vector2i(39, 10), Vector2i(38, 10), Vector2i(37, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.movement_history.reset(app.rules, app.burrow)
	app.advance(0.2)
	check(app.screen == "playing" and stats.hits == 1 and stats.abilities.get("phoenix", 0) == 1, "phoenix preserves run")
	check(app.lifetime_statistics().runs == 0, "no premature aggregate")
	app.round_manager.advance_time(app.round_manager.remaining_seconds)
	app._finish_timed_round()
	check(app.screen == "shop", "save at shop")
	var saved: Dictionary = app.run_checkpoint.load_checkpoint()
	check(saved.get("statistics", {}).get("gold_apples", 0) == 1, "checkpoint storage")
	app.queue_free()
	await process_frame
	await instance()
	app._continue_saved_run()
	check(app.screen == "shop", "resumes in the saved shop")
	if app.screen != "shop":
		print(app._checkpoint_error, failures)
		quit(1)
		return
	var restored: Dictionary = app.run_statistics.data
	var original: Dictionary = saved.statistics
	check(restored.id == original.id and is_equal_approx(restored.seconds, float(original.seconds)), "resume keeps ID and time")
	for key in ["normal_apples", "gold_apples", "earned", "enemies", "bosses", "manual", "automatic", "hits"]:
		check(restored[key] == int(original[key]), "resume keeps " + key)
	check(restored.abilities.get("phoenix", 0) == 1, "resume keeps ability usage")
	app.round_manager.start_test_round(10)
	app._start_roguelike_round()
	app._begin_boss_fight()
	var boss = app.enemy_director.enemy
	app.enemy_director.set_unstoppable(true)
	app.enemy_director.resolve_unstoppable_contact(boss.body_cells_at(boss.cell))
	check(boss.phase == "galactic_respawn" and app.run_statistics.data.bosses == 0, "temporary boss destruction excluded")
	app.enemy_director.advance_effect_time(2.01)
	check(boss.phase != "galactic_respawn" and app.run_statistics.data.bosses == 0, "respawn is not a boss win")
	app.round_manager.advance_time(60)
	app._finish_timed_round()
	check(app.run_statistics.data.bosses == 1, "completed boss counted once")
	app.round_manager.start_test_round(20)
	app._start_roguelike_round()
	app._begin_boss_fight()
	app.round_manager.advance_time(60)
	app._finish_timed_round()
	app.advance(60)
	check(app.screen == "victory" and app.lifetime_statistics().wins == 1 and app.lifetime_statistics().bosses == 2, "victory and totals")
	check(app.menus.action_buttons.has("restart") and app.menus.action_buttons.has("main"), "victory actions retained")
	check(app.store.save_run_statistics(app.run_statistics.data) and app.lifetime_statistics().runs == 1, "idempotent durable insert")
	await capture("run-stats-victory.png")
	app._main_menu()
	app.run_checkpoint.save(saved)
	app._refresh_checkpoint()
	check(app._checkpoint_preview.is_empty(), "already completed checkpoint cannot resume")
	saved.erase("statistics")
	app.run_checkpoint.save(saved)
	app._continue_saved_run()
	check(app.screen == "shop" and app.run_statistics.data.partial and app.run_statistics.data.earned == 0 and app.run_statistics.data.gold_apples == 0, "legacy checkpoint safely defaults")
	app._main_menu()
	app._start_roguelike_run()
	app.rules.snake.cells.assign([Vector2i(39, 10), Vector2i(38, 10), Vector2i(37, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.advance(0.2)
	app._on_death_finished()
	check(app.screen == "game_over" and app.run_statistics.data.cause == "wall", "actual wall death")
	check(app.menus.action_buttons.has("restart") and app.menus.action_buttons.has("main"), "game over actions retained")
	check(app.lifetime_statistics().runs == 2 and app.lifetime_statistics().death_causes.get("wall", 0) == 1, "death persisted once")
	await capture("run-stats-death.png")
	app._main_menu()
	app._start_round()
	check(not app.run_statistics.active and app.lifetime_statistics().runs == 2, "classic excluded")
	app._main_menu()
	app.activate("profile:unlocked")
	app.activate("sandbox:open")
	app._start_sandbox_round(1)
	app._credit_real_apple(5)
	check(app.sandbox.active and not app.run_statistics.active and app.lifetime_statistics().runs == 0, "sandbox excluded")
	app.queue_free()
	await process_frame
	print("RUN_STATISTICS_TEST ", failures)
	quit(0 if failures.is_empty() else 1)
