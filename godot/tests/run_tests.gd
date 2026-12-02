extends SceneTree
## Run with: Godot --headless --path godot --script res://tests/run_tests.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var passed: int = 0
	var failures: Array[String] = []
	for path in ["res://tests/test_rules.gd", "res://tests/test_scores.gd", "res://tests/test_preferences.gd",
			"res://tests/test_music_beats.gd", "res://tests/test_beat_visuals.gd", "res://tests/test_beat_settings.gd", "res://tests/test_beat_app.gd",
			"res://tests/test_comprehensive_performance.gd", "res://tests/test_shop_balance_app.gd",
			"res://tests/test_audio_manager.gd", "res://tests/test_audio_ui.gd", "res://tests/test_audio_app.gd", "res://tests/test_audio_crunch_death.gd", "res://tests/test_audio_recorded_foley.gd",
			"res://tests/test_comic_ui_assets.gd",
			"res://tests/test_backgrounds.gd", "res://tests/test_app.gd", "res://tests/test_presentation.gd",
			"res://tests/test_environment.gd", "res://tests/test_grid_layout.gd", "res://tests/test_themed_skins.gd",
			"res://tests/test_round_manager.gd", "res://tests/test_roguelike_app.gd", "res://tests/test_mode_selection.gd",
			"res://tests/test_enemies.gd", "res://tests/test_enemy_rebalance.gd", "res://tests/test_enemy_app.gd",
			"res://tests/test_advanced_enemies.gd", "res://tests/test_advanced_enemy_app.gd",
			"res://tests/test_late_enemies.gd", "res://tests/test_late_enemy_app.gd",
			"res://tests/test_endgame_enemies.gd", "res://tests/test_endgame_enemy_app.gd",
			"res://tests/test_control_effects.gd",
			"res://tests/test_display.gd", "res://tests/test_responsive_layout.gd",
			"res://tests/test_arcade_app.gd", "res://tests/test_arcade_ui.gd",
			"res://tests/test_enemy_animation.gd", "res://tests/test_machine_worm.gd",
			"res://tests/test_boss_app.gd", "res://tests/test_machine_worm_art.gd",
			"res://tests/test_chaos_hydra.gd", "res://tests/test_hydra_app.gd",
			"res://tests/test_chaos_hydra_art.gd", "res://tests/test_worm_navigation.gd", "res://tests/test_worm_stuck.gd", "res://tests/test_growth_luck_magnet.gd", "res://tests/test_director_boundary.gd",
			"res://tests/test_worm_recovery_app.gd", "res://tests/test_enemy_motion.gd",
			"res://tests/test_enemy_motion_app.gd", "res://tests/test_runtime_performance.gd", "res://tests/test_run_checkpoints.gd", "res://tests/test_fate_dice_app.gd", "res://tests/test_fate_dice.gd", "res://tests/test_power_up_shop.gd",
			"res://tests/test_shop_ui.gd", "res://tests/test_shop_app.gd",
			"res://tests/test_enemy_adjustment_app.gd", "res://tests/test_enemy_warning_visuals.gd",
			"res://tests/test_chaser_turn.gd", "res://tests/test_chaser_movement.gd",
			"res://tests/test_enemy_comic_art.gd",
			"res://tests/test_gravity_performance.gd", "res://tests/test_power_up_effects.gd",
			"res://tests/test_power_up_effects_app.gd", "res://tests/test_luck_powerups.gd",
			"res://tests/test_apple_flight.gd", "res://tests/test_luck_magnet_app.gd",
			"res://tests/test_dynamic_prices.gd", "res://tests/test_burrow_state.gd",
			"res://tests/test_burrow_app.gd", "res://tests/test_burrow_presentation.gd",
			"res://tests/test_active_ability_inventory.gd", "res://tests/test_movement_history.gd",
			"res://tests/test_ghost_snake.gd", "res://tests/test_ability_enemy_effects.gd",
			"res://tests/test_active_ability_presentation.gd", "res://tests/test_seven_abilities_app.gd",
			"res://tests/test_sandbox_domain.gd", "res://tests/test_sandbox_rules.gd",
			"res://tests/test_sandbox_ui.gd", "res://tests/test_sandbox_app.gd",
			"res://tests/test_extreme_rounds.gd", "res://tests/test_extreme_enemies.gd",
			"res://tests/test_extreme_presentation.gd", "res://tests/test_extreme_app.gd", "res://tests/test_galactic_domain.gd", "res://tests/test_galactic_app.gd", "res://tests/test_extended_powerups.gd", "res://tests/test_extended_powerups_app.gd"]:
		var script = load(path)
		if script == null or not script.can_instantiate():
			failures.append("Test suite could not be loaded: " + path)
			continue
		var suite = script.new()
		var result: Dictionary
		if path.get_file() == "test_comic_ui_assets.gd" or path.get_file() == "test_enemy_comic_art.gd" or path.get_file().begins_with("test_beat_") or path.get_file() == "test_music_beats.gd" or path.get_file().begins_with("test_audio_") or path.get_file() in ["test_shop_balance_app.gd", "test_run_checkpoints.gd","test_fate_dice_app.gd","test_extended_powerups_app.gd", "test_galactic_app.gd", "test_extreme_app.gd", "test_extreme_presentation.gd", "test_sandbox_ui.gd", "test_sandbox_app.gd", "test_seven_abilities_app.gd", "test_active_ability_presentation.gd", "test_burrow_app.gd", "test_burrow_presentation.gd", "test_luck_magnet_app.gd", "test_power_up_effects_app.gd", "test_shop_ui.gd", "test_shop_app.gd", "test_enemy_adjustment_app.gd", "test_enemy_warning_visuals.gd", "test_chaser_turn.gd"] or path.get_file().begins_with("test_enemy_motion") or path.ends_with("test_app.gd") or path.ends_with("test_presentation.gd") or path.ends_with("test_environment.gd") or path.ends_with("test_themed_skins.gd") or path.ends_with("test_roguelike_app.gd") or path.ends_with("test_mode_selection.gd") or path.ends_with("test_enemy_app.gd") or path.ends_with("test_advanced_enemy_app.gd") or path.ends_with("test_late_enemy_app.gd") or path.ends_with("test_endgame_enemy_app.gd") or path.ends_with("test_arcade_app.gd") or path.ends_with("test_arcade_ui.gd") or path.ends_with("test_enemy_animation.gd") or path.ends_with("test_boss_app.gd") or path.ends_with("test_machine_worm_art.gd") or path.ends_with("test_hydra_app.gd") or path.ends_with("test_chaos_hydra_art.gd") or path.ends_with("test_worm_recovery_app.gd"):
			result = await suite.run(self)
		else:
			result = suite.run()
		print("SUITE %s: %d passed" % [path.get_file(), int(result.get("passed", 0))])
		passed += int(result.get("passed", 0))
		for failure in result.get("failures", []):
			failures.append(String(failure))
		# Do not retain the final async suite (and its Main/preload graph) in
		# coroutine registers while SceneTree/ResourceLoader are shutting down.
		suite = null
		script = null
	# Release shared test textures before the renderer shuts down. Production keeps
	# these caches for the game session; queued test nodes also get time to leave.
	load("res://scripts/presentation/world_environment.gd")._texture_cache.clear()
	load("res://scripts/presentation/board_background.gd")._floor_texture_cache.clear()
	await process_frame
	await process_frame
	if failures.is_empty():
		print("GODOT TESTS: %d passed, 0 failed" % passed)
		quit(0)
	else:
		for failure in failures:
			printerr("FAILED: ", failure)
		printerr("GODOT TESTS: %d passed, %d failed" % [passed, failures.size()])
		quit(1)
