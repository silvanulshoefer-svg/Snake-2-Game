extends SceneTree

const Main = preload("res://scenes/main.tscn")
const Store = preload("res://scripts/data/score_store.gd")
const Prefs = preload("res://scripts/data/preferences_store.gd")
var base := "user://profile_test_%s_%d" % [Time.get_ticks_usec(), OS.get_process_id()]
var app
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, name: String) -> void:
	if not value: failures.append(name)

func instance() -> void:
	app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.run_checkpoint_path = base + ".run.json"
	root.add_child(app)
	await process_frame

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or "--capture" not in OS.get_cmdline_user_args(): return
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/" + name)) == OK, name)

func shop_checkpoint() -> Dictionary:
	app._start_roguelike_run()
	app.round_manager.advance_time(app.round_manager.remaining_seconds)
	app._finish_timed_round()
	return app.run_checkpoint.load_checkpoint()

func run() -> void:
	var old_store := Store.new()
	check(old_store.open(base + ".sqlite3"), "legacy database setup")
	check(old_store.save_score("Alt", 22), "legacy highscore")
	check(old_store.save_run_statistics({"id": "prior", "normal_apples": 7}), "legacy stats")
	check(old_store.save_achievement_profile({"progress": {"apples": 7}, "earned": {"exterminator": "2026-11-23"}, "watermark": {}}), "legacy achievements")
	old_store.close()
	var old := Prefs.new()
	old.load_preferences(base + ".cfg")
	old.save_character("berserker")
	old.save_selection("classic", "lagoon")

	await instance()
	check(app.active_profile == "progress" and app.selected_character_id == "berserker"
		and app.lifetime_statistics().runs == 1 and app.record == 22, "existing progression and selection migrated")
	check(not app.menus.action_buttons.has("sandbox:open") and not app.menus.action_buttons.has("test_round_picker"), "test modes hidden")
	app._start_sandbox()
	app.activate("sandbox:open")
	app.activate("test_round:13")
	app._on_sandbox_toggle()
	check(app.screen == "main" and not app.sandbox.active, "direct, UI, hotkey and round test blocked")
	app.activate("modes")
	check(not app.menus.action_buttons.has("sandbox:open"), "mode menu hides sandbox")
	app.activate("main")
	var legacy := shop_checkpoint()
	legacy.erase("profile_generation")
	legacy.erase("profile_id")
	app._main_menu()
	app.run_checkpoint.save(legacy)
	app._refresh_checkpoint()
	check(not app._checkpoint_preview.is_empty(), "existing checkpoint still loads")
	app._continue_saved_run()
	check(app.screen == "shop" and app.run_character_id == "berserker", "legacy checkpoint continues")
	app.activate("profile:unlocked")
	check(app.active_profile == "progress", "profile switch blocked in run")
	app._main_menu()

	app.menus.action_buttons["profiles"].pressed.emit()
	check(app.menus.action_buttons.has("reset_progress"), "reset shown in progress profile")
	await capture("profiles-progress.png")
	app.menus.action_buttons["profile:unlocked"].pressed.emit()
	check(app.active_profile == "unlocked" and app._checkpoint_preview.is_empty() and app.lifetime_statistics().runs == 0, "empty second profile")
	check(app.achievements.earned.is_empty() and app.achievements.is_unlocked("perfect_run")
		and app._character_choices().all(func(entry): return entry.unlocked), "unlocked view without fabricated achievements")
	check(not app.menus.action_buttons.has("reset_progress"), "reset hidden in second profile")
	app.activate("main")
	check(app.menus.action_buttons.has("sandbox:open"), "sandbox shown")
	check(not app.menus.action_buttons.has("test_round_picker"), "separate test picker removed in unlocked profile")
	app.activate("test_round:13")
	check(app.screen == "main" and not app.sandbox.active, "removed action cannot start a round")
	app.activate("characters")
	app.activate("character:legend")
	app.activate("main")
	var unlocked := shop_checkpoint()
	check(unlocked.get("profile_id") == "unlocked" and unlocked.get("character_id") == "legend"
		and not app.sandbox.active and app.round_manager.wallet.balance == 0, "normal roguelike game in second profile")
	check(app.achievements.earned.is_empty() and app.menus._achievement_queue.is_empty(), "no fictitious unlocks or notifications")
	check(app.store.save_run_statistics({"id": "separate", "normal_apples": 3}), "separate statistics fixture")
	app._main_menu()
	app.activate("sandbox:open")
	app.activate("sandbox:round:18")
	check(app.sandbox.active and app.round_manager.round_number == 18, "sandbox selects round")
	app._on_sandbox_toggle()
	check(app.screen == "sandbox_menu", "F1 opens sandbox UI")
	app.activate("sandbox:exit")
	app._start_round()
	check(app.mode == "classic" and app.screen == "playing", "Classic in unlocked profile")
	app._main_menu()
	app.queue_free()
	await process_frame
	await instance()
	check(app.active_profile == "unlocked" and app.selected_character_id == "legend"
		and app.lifetime_statistics().runs == 1 and app._checkpoint_preview.get("statistics", {}).get("id") == unlocked.statistics.id, "restart restores profile and data")
	app.activate("profiles")
	app.activate("profile:progress")
	check(app.selected_character_id == "berserker" and app.lifetime_statistics().runs == 1
		and app._checkpoint_preview.get("character_id") == "berserker", "returns to independent progress")
	app.activate("confirm_profile_reset")
	check(app.lifetime_statistics().runs == 1, "confirmation without pending reset ignored")
	app.activate("reset_progress")
	var dialog = app.menus.get_node_or_null("ConfirmProfileReset")
	check(dialog != null, "confirmation shown")
	dialog.canceled.emit()
	await process_frame
	await process_frame
	check(app.lifetime_statistics().runs == 1 and app.achievements.is_unlocked("exterminator"), "cancel keeps data")
	app.activate("reset_progress")
	dialog = app.menus.get_node_or_null("ConfirmProfileReset")
	dialog.confirmed.emit()
	await process_frame
	await process_frame
	check(app.lifetime_statistics().runs == 0 and app.achievements.earned.is_empty()
		and app.selected_character_id == "classic" and app.record == 0 and app.background_id == "lagoon", "reset scoped to progress, global skin unchanged")
	check(app._checkpoint_preview.is_empty(), "checkpoint removed")
	app.run_checkpoint.save(legacy)
	app._refresh_checkpoint()
	check(app._checkpoint_preview.is_empty(), "old generation cannot be restored")
	app.activate("main")
	app._start_round()
	check(app.mode == "classic" and app.screen == "playing", "Classic in progress profile")
	app._main_menu()
	app.activate("profile:unlocked")
	check(app.selected_character_id == "legend" and app.lifetime_statistics().runs == 1
		and app._checkpoint_preview.get("character_id") == "legend", "reset preserves unlocked profile and checkpoint")
	app.queue_free()
	await process_frame
	print("PROFILE_TEST ", failures)
	quit(0 if failures.is_empty() else 1)
