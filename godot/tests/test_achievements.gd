extends SceneTree

const Main = preload("res://scenes/main.tscn")
const Catalog = preload("res://scripts/roguelike/achievements.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
var failures: Array[String] = []
var app
var base := "user://achievement_test_%s_%d" % [Time.get_ticks_usec(), OS.get_process_id()]

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)

func instance() -> void:
	app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".json"
	root.add_child(app)
	await process_frame

func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless" or "--capture" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/" + file)) == OK, file)

func run() -> void:
	await instance()
	var achievements = app.achievements
	var ids := {}
	for record in achievements.entries():
		check(not ids.has(record.id), "duplicate ID")
		ids[record.id] = true
		if record.secret: check(record.name == "???" and record.description == "???" and record.goal == 0, "secret stays hidden")
	check(ids.size() == 43, "43 definitions")
	check(app.menus.action_buttons.has("achievements"), "main shortcut")
	app.menus.action_buttons["achievements"].pressed.emit()
	await process_frame
	await process_frame
	var list = app.menus.find_child("AchievementList", true, false)
	check(list != null and list.get_v_scroll_bar().max_value > list.get_v_scroll_bar().page, "achievement page scrolls")
	check(app.menus.action_buttons.has("achievement:apple_collector"), "achievement card available")
	await create_timer(0.25).timeout
	await capture("achievements-menu.png")
	app.activate("main")
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	check(achievements.is_unlocked("first_run"), "normal start unlocks")
	var first_id: String = achievements._run_id
	for index in range(9): app._credit_real_apple(5)
	app.round_manager.advance_time(app.round_manager.remaining_seconds)
	app._finish_timed_round()
	var checkpoint: Dictionary = app.run_checkpoint.load_checkpoint()
	check(checkpoint.get("achievement_run", {}).get("gold", 0) == 9, "run challenge checkpoint")
	app._main_menu()
	app.queue_free()
	await process_frame
	await instance()
	app._continue_saved_run()
	achievements = app.achievements
	check(achievements._run_id == first_id and achievements.run.get("gold") == 9, "restores challenge counters")
	app.round_manager.start_next_round()
	app._start_roguelike_round()
	app._credit_real_apple(5)
	check(achievements.is_unlocked("gold_rush") and achievements.progress.gold == 10, "gold threshold across checkpoint")
	app._main_menu()
	app._continue_saved_run()
	app.round_manager.start_next_round()
	app._start_roguelike_round()
	app._credit_real_apple(5)
	check(achievements.progress.gold == 10, "same checkpoint replay does not add gold twice")
	app._main_menu()
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	app._credit_real_apple(1)
	check(achievements.progress.apples == 11, "lifetime count across different runs")
	for index in range(988): app._run_event(&"apple_collected", {"value": 1})
	check(not achievements.is_unlocked("apple_collector"), "collector threshold not crossed at 999")
	app._credit_real_apple(1)
	check(achievements.is_unlocked("apple_collector"), "cumulative collector unlocks at 1000")

	var mine = Mine.new(7)
	mine.cell = Vector2i(10, 10)
	mine.phase = "active"
	app.enemy_director.actors.append(mine)
	app.enemy_director.apply_frost(mine.cell, 1.0, 3.0)
	app.enemy_director.apply_frost(mine.cell, 1.0, 3.0)
	app.enemy_director.apply_shockwave(mine.cell, 1.0, 3.0)
	app.enemy_director.apply_shockwave(mine.cell, 1.0, 3.0)
	check(achievements.progress.get("frozen", 0) == 1 and achievements.run.get("shocked", 0) == 1, "actor controls deduplicated")
	var flames: Array[Dictionary] = [{"cell": mine.cell}]
	var decoys: Array[Dictionary] = []
	app.enemy_director.configure_extended(app.rules, 0.0, 0.0, flames, 1.0, decoys, true)
	check(achievements.is_unlocked("fire_and_ice"), "frost then fire")
	var spot: Array[Vector2i] = [mine.cell]
	app.enemy_director.resolve_black_hole_contact(spot)
	check(achievements.run.get("black_hole", 0) == 1 and achievements.run.get("predator", 0) == 0, "black hole source")

	app.round_manager.start_test_round(19)
	app._start_roguelike_round()
	app.rules.snake.cells.assign([Vector2i(39, 10), Vector2i(38, 10), Vector2i(37, 10)])
	app.rules.snake.direction = Vector2i.RIGHT
	app.advance(0.2)
	check(achievements.is_unlocked("round_nineteen_death") and achievements.is_unlocked("was_that_intentional"), "actual early final death in round 19")
	check(achievements.progress.runs == 1, "run counted once")
	check(is_instance_valid(app.menus._achievement_toast) and not app.menus._achievement_queue.is_empty(), "multi-unlock toast queue")
	await create_timer(0.25).timeout
	await capture("achievements-popup.png")
	var toast_id: int = app.menus._achievement_toast.get_instance_id()
	await create_timer(2.8).timeout
	check(is_instance_valid(app.menus._achievement_toast) and app.menus._achievement_toast.get_instance_id() != toast_id, "next toast animates")
	app._main_menu()
	app.activate("profile:unlocked")
	app.activate("sandbox:open")
	app._start_sandbox_round(20)
	app._credit_real_apple(5)
	check(app.sandbox.active and achievements.progress.get("gold", 0) == 0 and achievements.earned.is_empty(), "sandbox excluded")
	app._main_menu()
	app.activate("profile:progress")
	app.queue_free()
	await process_frame
	await instance()
	check(app.achievements.is_unlocked("was_that_intentional") and app.achievements.progress.gold == 10, "profile persists")
	check(app.achievements.entries().any(func(entry: Dictionary) -> bool:
		return entry.id == "was_that_intentional" and entry.name == "War das Absicht?"), "unlocked secret reveals title")
	app.difficulty = "extreme"
	app.risk_events.rng.seed = 1
	app._start_roguelike_run()
	app.round_manager.start_test_round(20)
	app._start_roguelike_round()
	app._begin_boss_fight()
	app.round_manager.advance_time(60.0)
	app._finish_timed_round()
	check(app.achievements.is_unlocked("apple_diet") and app.achievements.is_unlocked("perfect_run")
		and app.achievements.is_unlocked("purist"), "zero-apple and clean Extreme win conditions")
	await app.audio_manager.finish_playback()
	app.queue_free()
	await process_frame
	print("ACHIEVEMENT_TEST ", failures)
	quit(0 if failures.is_empty() else 1)
