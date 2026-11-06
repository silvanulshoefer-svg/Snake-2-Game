extends RefCounted
## Actual controller/scene integration. Enemy positions are explicit fixtures;
## native inputs are synthetic and are not a human playtest or balance review.

const MainScene = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case_name: String = ""
var _paths: Array[String] = []
var _sequence: int = 0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var cases: Array[String] = [
		"test_classic_starts_without_enemy_or_round_clock",
		"test_each_early_round_starts_its_one_actor",
		"test_later_rounds_keep_configured_actors_and_reserved_bosses",
		"test_pause_freezes_actor_and_warning_timer",
		"test_pause_freezes_bomb_countdown_and_explosion",
		"test_long_frame_caps_enemy_simulation_but_not_round_clock",
		"test_mine_contact_uses_existing_death_animation",
		"test_body_contact_also_ends_the_run",
		"test_warning_contact_is_nonlethal",
		"test_beetle_and_chaser_contacts_end_run",
		"test_bomb_only_its_explosion_is_lethal",
		"test_thief_contact_is_nonlethal",
		"test_theft_respawns_free_food_without_credit_or_growth",
		"test_real_food_still_grows_and_credits_once",
		"test_round_completion_removes_actor_and_effects",
		"test_next_round_resets_snake_but_preserves_wallet",
		"test_restart_clears_prior_attack_and_run_currency",
		"test_main_clears_actor_and_restarting_classic_is_clean",
		"test_deadline_wins_over_enemy_contact_at_same_step",
		"test_enemy_death_does_not_write_classic_database",
		"test_appearance_changes_do_not_change_enemy_mechanism",
		"test_enemy_view_shares_existing_board_transform",
		"test_rendered_danger_matches_collision_on_every_world",
		"test_rendered_bomb_countdown_announces_complete_square",
		"test_enemy_move_can_kill_between_snake_steps",
		"test_countdown_transition_activates_visible_blast_collision",
		"test_enemy_blocked_food_waits_without_false_full_board_win",
		"test_bomb_before_deadline_keeps_the_earlier_death",
		"test_chaser_before_deadline_keeps_the_earlier_death",
		"test_existing_contact_consumes_no_round_time",
		"test_bomb_exactly_at_deadline_completes_round_first",
		"test_scaled_actor_bounds_stay_inside_board_for_all_designs",
		"test_actor_art_keeps_exact_full_footprint_collision",
		"test_enlarged_bomb_draws_all_sixteen_tiles_without_extra_hazards",
	]
	for case_name in cases:
		_case_name = case_name
		var before: int = _failures.size()
		await call(case_name)
		if _failures.size() == before:
			_passed += 1
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal"]:
			var absolute: String = ProjectSettings.globalize_path(path + suffix)
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Enemy app / %s: %s" % [_case_name, detail])


func _path(extension: String) -> String:
	_sequence += 1
	var path: String = "user://tests/enemy_app_%d_%d_%d.%s" % [OS.get_process_id(), Time.get_ticks_usec(), _sequence, extension]
	_paths.append(path)
	return path


func _new_app():
	var app = MainScene.instantiate()
	app.database_path = _path("sqlite3")
	app.preferences_path = _path("cfg")
	app.import_legacy_scores = false
	app.automatic_ticks = false
	app.death_duration = 0.05
	_tree.root.add_child(app)
	await _settle()
	_expect(app.database_error.is_empty(), "An isolated SQLite fixture must open.")
	return app


func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame


func _dispose(app) -> void:
	app.queue_free()
	await _settle()


func _start(app, target_round: int = 1) -> void:
	app.activate("modes")
	app.activate("mode:roguelike")
	app.activate("play")
	for number in range(1, target_round):
		_complete(app)
		await _next_round(app)


func _set_remaining(app, seconds: float) -> void:
	app.round_manager._elapsed_seconds = Schedule.duration_for(app.round_manager.round_number) - seconds
	app.round_manager._elapsed_compensation = 0.0
	app.round_manager.remaining_seconds = seconds


func _complete(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	_set_remaining(app, 0.001)
	app.elapsed = 0.0
	app.advance(0.002)
	if app.screen == "boss_finish":
		app.advance(preload("res://scripts/enemies/boss_balance.gd").FINISH_SECONDS)
	if app.screen == "final_boss_finish":
		app.advance(preload("res://scripts/enemies/hydra_balance.gd").FINISH_SECONDS)


func _actor_fixture(app, phase: String, cell: Vector2i, phase_left: float = 5.0) -> void:
	# Only a test fixture: public state of the actual configured actor is used.
	app.enemy_director.enemy.phase = phase
	app.enemy_director.enemy.cell = cell
	app.enemy_director.enemy.next_cell = cell
	app.enemy_director.enemy.phase_left = phase_left


func _expect_empty(app, detail: String) -> void:
	var data: Dictionary = app.enemy_director.snapshot()
	_expect(data.enemy_id == "" and data.danger_cells.is_empty() and data.warning_cells.is_empty(), detail)
	_expect(app.enemy_view.geometry_snapshot().is_empty(), "Clearing live actors must also clear their visible warnings and attacks.")


func _eat_next(app) -> void:
	if app.screen == "boss_intro":
		app.activate("skip_boss_intro")
	app.rules.food = app.rules.snake.head + app.rules.snake.direction
	app.advance(app.step_seconds())


func test_classic_starts_without_enemy_or_round_clock() -> void:
	var app = await _new_app()
	app.activate("play")
	app.rules.food = Vector2i.ZERO
	var head: Vector2i = app.rules.snake.head
	app.advance(2.0)
	_expect(app.mode == "classic" and app.rules.snake.head == head + Vector2i.RIGHT, "Classic must preserve its original capped automatic step.")
	_expect(app.round_manager.state == Manager.State.IDLE and app.round_manager.remaining_seconds == 0.0, "Classic must have no survival timer.")
	_expect_empty(app, "Classic must not create or advance enemies.")
	await _dispose(app)


func test_each_early_round_starts_its_one_actor() -> void:
	var app = await _new_app()
	await _start(app)
	var ids: Array[String] = ["mine", "beetle", "chaser", "bomb", "thief"]
	for number in range(1, 6):
		var data: Dictionary = app.enemy_director.snapshot()
		_expect(data.enemy_id == ids[number - 1] and data.phase == "warning", "Round %d must start just its own announced actor." % number)
		_expect(app.round_manager.remaining_seconds == 20.0, "All five introductory rounds must start with twenty seconds.")
		_expect(not app.rules.snake.cells.has(data.cell) and data.cell != app.rules.food, "The real round spawn must be free of Snake and food.")
		_complete(app)
		if number < 5:
			await _next_round(app)
	await _dispose(app)


func test_later_rounds_keep_configured_actors_and_reserved_bosses() -> void:
	var app = await _new_app()
	await _start(app, 6)
	var ids: Dictionary = {6: "frost", 7: "laser", 8: "teleport", 9: "spider", 10: "machine_worm", 11: "poison",
		12: "electric_beetle", 13: "projectile_hunter", 14: "rammer", 15: "shadow_snake", 16: "illusionist",
		17: "arsonist", 18: "gravity_core", 19: "summoner", 20: "chaos_hydra"}
	for number in range(6, 21):
		_expect(app.screen == ("boss_intro" if number in [10, 20] else "playing"), "Both implemented bosses begin with their nonlethal intro.")
		if ids.has(number):
			_expect(app.enemy_director.snapshot().enemy_id == ids[number], "Round %d must select just its configured actor." % number)
		else:
			_expect_empty(app, "Round %d must not implement an unrequested enemy or boss." % number)
		_expect(app.round_manager.remaining_seconds == (60.0 if number in [10, 20] else 40.0), "Later round durations must retain the new central schedule.")
		_complete(app)
		if number < 20:
			await _next_round(app)
	_expect(app.screen == "victory" and app.round_manager.round_number == 20, "The same twenty-round sequence must still end in victory without round twenty-one.")
	await _dispose(app)


func test_pause_freezes_actor_and_warning_timer() -> void:
	var app = await _new_app()
	await _start(app)
	app.advance(0.04)
	app._on_pause()
	var actor: Dictionary = app.enemy_director.snapshot()
	var remaining: float = app.round_manager.remaining_seconds
	app.advance(99.0)
	await _settle()
	_expect(app.enemy_director.snapshot() == actor and app.round_manager.remaining_seconds == remaining, "Paused frames and process calls cannot advance an enemy warning.")
	app.activate("resume")
	app.advance(0.01)
	_expect(app.enemy_director.snapshot().time > actor.time, "Resuming must continue the same actor rather than respawn it.")
	await _dispose(app)


func test_pause_freezes_bomb_countdown_and_explosion() -> void:
	var app = await _new_app()
	await _start(app, 4)
	for phase in ["countdown", "explosion"]:
		_actor_fixture(app, phase, Vector2i(2, 2), 0.5)
		app._on_pause()
		var actor: Dictionary = app.enemy_director.snapshot()
		app.advance(1000.0)
		await _settle()
		_expect(app.enemy_director.snapshot() == actor, "Pause must freeze the bomb's " + phase + " and every warning/danger cell.")
		app.activate("resume")
	await _dispose(app)


func test_long_frame_caps_enemy_simulation_but_not_round_clock() -> void:
	var app = await _new_app()
	await _start(app)
	app.rules.food = Vector2i.ZERO
	var before: Dictionary = app.enemy_director.snapshot()
	app.advance(5.0)
	var after: Dictionary = app.enemy_director.snapshot()
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 15.0), "The actual round clock must consume the full five seconds.")
	_expect(is_equal_approx(after.time - before.time, app.step_seconds()), "Enemy simulation must share the existing single-step hitch cap for fairness.")
	_expect(after.phase == "warning", "A render hitch cannot turn an unseen warning into a lethal attack.")
	await _dispose(app)


func test_mine_contact_uses_existing_death_animation() -> void:
	var app = await _new_app()
	await _start(app)
	_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT)
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	_expect(app.screen == "dying" and app.board_view.is_dying() and app.round_manager.state == Manager.State.GAME_OVER, "A mine contact must enter the original death tween and terminal run state.")
	_expect_empty(app, "Enemy collision must remove actors and effects during death.")
	var remaining: float = app.round_manager.remaining_seconds
	app.advance(100.0)
	_expect(app.round_manager.remaining_seconds == remaining, "Death must stop the round timer.")
	await _tree.create_timer(0.15).timeout
	await _settle()
	_expect(app.screen == "game_over", "The existing animation callback must open Game Over.")
	await _dispose(app)


func test_body_contact_also_ends_the_run() -> void:
	var app = await _new_app()
	await _start(app)
	_actor_fixture(app, "active", app.rules.snake.cells[1])
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER, "A body segment, not only the head, must register a mine contact.")
	await _dispose(app)


func test_warning_contact_is_nonlethal() -> void:
	var app = await _new_app()
	await _start(app)
	_actor_fixture(app, "warning", app.rules.snake.head + Vector2i.RIGHT)
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	_expect(app.screen == "playing" and app.round_manager.state == Manager.State.RUNNING, "Entering a warning marker must remain safe.")
	await _dispose(app)


func test_beetle_and_chaser_contacts_end_run() -> void:
	for number in [2, 3]:
		var app = await _new_app()
		await _start(app, number)
		_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT)
		app.rules.food = Vector2i.ZERO
		app.advance(app.step_seconds())
		_expect(app.screen == "dying", "Round %d moving enemy contact must use the shared death path." % number)
		await _dispose(app)


func test_bomb_only_its_explosion_is_lethal() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", app.rules.snake.head + Vector2i.RIGHT)
	app.rules.food = Vector2i.ZERO
	app.advance(0.01)
	_expect(app.screen == "playing", "The bomb's announced square cannot kill during countdown.")
	_actor_fixture(app, "explosion", app.rules.snake.head + Vector2i.UP)
	app.advance(0.01)
	_expect(app.screen == "dying", "An active blast must collide with its adjacent square cell.")
	await _dispose(app)


func test_thief_contact_is_nonlethal() -> void:
	var app = await _new_app()
	await _start(app, 5)
	_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT)
	app.rules.food = Vector2i.ZERO
	app.advance(app.step_seconds())
	_expect(app.screen == "playing" and app.rules.phase == Rules.Phase.RUNNING, "The player must be able to pass through the harmless thief.")
	await _dispose(app)


func test_theft_respawns_free_food_without_credit_or_growth() -> void:
	var app = await _new_app()
	await _start(app, 5)
	_eat_next(app)
	var balance: int = app.round_manager.wallet.balance
	var apples: int = app.round_manager.round_apples
	var score: int = app.rules.score
	var length: int = app.rules.snake.cells.size()
	app.rules.food = Vector2i(2, 2)
	_actor_fixture(app, "active", app.rules.food)
	var stolen: Vector2i = app.rules.food
	app.advance(0.01)
	_expect(app.rules.food != stolen and app.rules.board.contains(app.rules.food), "A real theft must replace the apple with a new valid cell.")
	_expect(not app.rules.snake.cells.has(app.rules.food) and not app.enemy_director.reserved_cells().has(app.rules.food), "Replacement food must avoid every segment and occupied enemy cell.")
	_expect(app.round_manager.wallet.balance == balance and app.round_manager.round_apples == apples and app.rules.score == score and app.rules.snake.cells.size() == length, "Theft cannot increment, reduce or grow any player statistic.")
	app.advance(0.01)
	_expect(app.round_manager.wallet.balance == balance, "A later frame cannot recount an already stolen food event.")
	await _dispose(app)


func test_real_food_still_grows_and_credits_once() -> void:
	var app = await _new_app()
	await _start(app, 5)
	_eat_next(app)
	_expect(app.rules.score == 1 and app.rules.snake.cells.size() == 4 and app.round_manager.round_apples == 1 and app.round_manager.wallet.balance == 1, "A player apple in the thief round must still count exactly once.")
	_expect(not app.board_view.growth_effects.is_empty() and not app.board_view.food_ghosts.is_empty(), "Existing eating and growth feedback must remain active.")
	await _dispose(app)


func test_round_completion_removes_actor_and_effects() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "explosion", Vector2i(2, 2))
	_complete(app)
	_expect(app.screen == "shop", "The deadline must still show the explicit round intermission.")
	_expect_empty(app, "Rounding out a bomb round must remove every attack cell.")
	var before: Dictionary = app.enemy_director.snapshot()
	app.advance(1000.0)
	_expect(app.enemy_director.snapshot() == before, "Waiting at intermission cannot respawn enemies.")
	await _dispose(app)


func test_next_round_resets_snake_but_preserves_wallet() -> void:
	var app = await _new_app()
	await _start(app)
	_eat_next(app)
	app._on_direction(Vector2i.UP)
	_complete(app)
	await _next_round(app)
	_expect(app.enemy_director.snapshot().enemy_id == "beetle" and app.enemy_director.snapshot().phase == "warning", "Next must replace the mine with a freshly announced beetle.")
	_expect(app.rules.snake.cells.size() == 3 and app.rules.queued_turns().is_empty() and app.rules.snake.direction == Vector2i.RIGHT, "The original per-round Snake reset must remain intact.")
	_expect(app.round_manager.round_apples == 0 and app.round_manager.wallet.balance == 1 and app.round_manager.remaining_seconds == 20.0, "The next round must reset only round-local apples and time.")
	await _dispose(app)


func test_restart_clears_prior_attack_and_run_currency() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_eat_next(app)
	_actor_fixture(app, "explosion", Vector2i(2, 2))
	app._on_pause()
	app.activate("restart")
	if app._new_run_confirmation_pending: app.activate("confirm_new_run")
	_expect(app.round_manager.round_number == 1 and app.round_manager.wallet.balance == 0, "Restart must create a new run rather than retain old currency.")
	_expect(app.enemy_director.snapshot().enemy_id == "mine" and app.enemy_director.snapshot().danger_cells.is_empty(), "Restart must remove an old explosion and announce the round-one actor.")
	await _dispose(app)


func test_main_clears_actor_and_restarting_classic_is_clean() -> void:
	var app = await _new_app()
	await _start(app, 3)
	app._on_pause()
	app.activate("main")
	_expect_empty(app, "Main must fully remove the aborted round's actor.")
	app.activate("modes")
	app.activate("mode:classic")
	app.activate("play")
	app.advance(0.01)
	_expect_empty(app, "Switching to classic cannot retain a pursuing enemy.")
	_expect(app.round_manager.state == Manager.State.IDLE and app.mode == "classic", "Classic starts with no run state.")
	await _dispose(app)


func test_deadline_wins_over_enemy_contact_at_same_step() -> void:
	var app = await _new_app()
	await _start(app)
	_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT)
	_set_remaining(app, app.step_seconds())
	app.advance(app.step_seconds())
	_expect(app.screen == "shop" and not app.board_view.is_dying(), "A deadline simultaneous with the next dangerous Snake step must complete first.")
	_expect_empty(app, "The simultaneous deadline must remove the would-be contact.")
	await _dispose(app)


func test_enemy_death_does_not_write_classic_database() -> void:
	var app = await _new_app()
	_expect(app.store.save_score("Enemy fixture", 19), "The isolated classic score fixture must save.")
	var before: Array[Dictionary] = app.store.top_scores()
	await _start(app)
	_actor_fixture(app, "active", app.rules.snake.head)
	app.advance(0.01)
	await _tree.create_timer(0.15).timeout
	await _settle()
	_expect(app.screen == "game_over", "Enemy defeat must reach the existing scoreless run-over screen.")
	app.activate("save")
	app._save_score()
	_expect(app.store.top_scores() == before and not app.saved, "An enemy death cannot modify classic SQLite highscores.")
	await _dispose(app)


func test_appearance_changes_do_not_change_enemy_mechanism() -> void:
	var app = await _new_app()
	await _start(app, 2)
	var before: Dictionary = app.enemy_director.snapshot()
	var skin: Dictionary = app.board_view.skin.duplicate(true)
	for theme_id in Catalog.BACKGROUND_IDS:
		app.background_id = theme_id
		app.board_view.set_appearance(app.skin_id, theme_id, app.snake_color)
		app._process(0.0)
		_expect(app.enemy_director.snapshot() == before, "A background presentation change cannot alter actor position, timer, heading or hitbox.")
		_expect(app.board_view.skin == skin, "An enemy theme cannot replace the selected snake skin.")
	await _dispose(app)


func test_enemy_view_shares_existing_board_transform() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_expect(app.enemy_view.get_parent() == app.board_view, "Enemy rendering must inherit the board's exact physical scale and origin.")
	_expect(app.enemy_view.transform == Transform2D.IDENTITY, "Enemy nodes cannot add a second grid offset or nonuniform scale.")
	_expect(app.board_view.BOARD_RECT == Layout.BOARD_RECT and app.rules.board.columns == Layout.COLUMNS
		and app.rules.board.rows == Layout.ROWS, "Enemy systems use the central 28 by 14 source-image grid.")
	await _dispose(app)


func test_rendered_danger_matches_collision_on_every_world() -> void:
	var app = await _new_app()
	await _start(app)
	for number in range(1, 6):
		app.enemy_director.start_round(number, app.rules)
		_actor_fixture(app, "explosion" if number == 4 else "active", Vector2i(3, 3))
		var state: Dictionary = app.enemy_director.snapshot()
		for theme_id in Catalog.BACKGROUND_IDS:
			app.enemy_view.present(state, theme_id)
			var visible_danger: Array[Vector2i] = []
			for region in app.enemy_view.geometry_snapshot():
				var cell: Vector2i = region.cell
				_expect(region.rect == Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5, Vector2.ONE * Layout.CELL_SIZE), "Every drawn cell must use the same original grid rectangle.")
				if region.kind == "danger":
					visible_danger.append(cell)
			if number == 4:
				_expect(visible_danger == state.danger_cells, "The active bomb attack must still show its exact lethal area on all six worlds.")
			else:
				_expect(visible_danger.is_empty(), "Ordinary enemy bodies must not paint red collision previews on the grid.")
			for cell in state.danger_cells:
				var one_cell: Array[Vector2i] = [cell]
				_expect(app.enemy_director.hits_snake(one_cell), "Removing body overlays must preserve every authoritative grid collision.")
	app.enemy_view.clear()
	_expect(app.enemy_view.geometry_snapshot().is_empty(), "Clearing the view must remove every warning, actor and danger region.")
	await _dispose(app)


func test_rendered_bomb_countdown_announces_complete_square() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", Vector2i(3, 3), 1.0)
	var state: Dictionary = app.enemy_director.snapshot()
	for theme_id in Catalog.BACKGROUND_IDS:
		app.enemy_view.present(state, theme_id)
		var warnings: Array[Vector2i] = []
		for region in app.enemy_view.geometry_snapshot():
			if region.kind == "warning":
				warnings.append(region.cell)
			_expect(region.kind != "danger", "Countdown geometry must contain no active blast.")
		_expect(warnings == state.warning_cells and warnings.size() == 16, "All sixteen future blast cells must be visibly marked on every background.")
	await _dispose(app)


func test_enemy_move_can_kill_between_snake_steps() -> void:
	var app = await _new_app()
	await _start(app, 3)
	_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT, 0.001)
	app.enemy_director.enemy.next_cell = app.rules.snake.head
	app.advance(0.01)
	_expect(app.screen == "dying" and app.rules.phase == Rules.Phase.GAME_OVER, "An announced chaser move onto the head must collide even without a due Snake step.")
	await _dispose(app)


func test_countdown_transition_activates_visible_blast_collision() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", app.rules.snake.head + Vector2i.UP, 0.001)
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER, "Expiry of the visible countdown must activate its marked square collision immediately.")
	_expect_empty(app, "A lethal blast transition must then clear every attack during the death animation.")
	await _dispose(app)


func test_enemy_blocked_food_waits_without_false_full_board_win() -> void:
	var app = await _new_app()
	await _start(app)
	var enemy_cell := Vector2i(3, 3)
	var cells: Array[Vector2i] = [Vector2i(12, 10)]
	for y in range(20):
		for x in range(24):
			var cell := Vector2i(x, y)
			if cell not in [enemy_cell, Vector2i(12, 10)]:
				cells.append(cell)
	app.rules.snake.cells.assign(cells)
	_actor_fixture(app, "warning", enemy_cell)
	app.rules.food = enemy_cell
	app.advance(0.01)
	_expect(app.rules.food == Vector2i(-1, -1) and app.rules.phase == Rules.Phase.RUNNING, "No safe food cell must mean waiting, not an enemy-created full-board victory.")
	_expect(app.round_manager.wallet.balance == 0 and app.round_manager.round_apples == 0, "Temporary food unavailability cannot award an apple.")
	app.enemy_director.clear()
	app.advance(0.01)
	_expect(app.rules.food == enemy_cell and not app.rules.snake.cells.has(app.rules.food), "Releasing the sole available cell must restore valid food on the next active tick.")
	await _dispose(app)


func test_bomb_before_deadline_keeps_the_earlier_death() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", app.rules.snake.head + Vector2i.UP, 0.001)
	_set_remaining(app, 0.005)
	app.elapsed = 0.0
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"An explosion at 1ms must kill before the later 5ms round deadline, even inside one frame.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 0.004),
		"A fatal explosion must consume only its actual 1ms, retaining the unused 4ms.")
	_expect(app.round_manager.completed_rounds == 3, "An earlier fatal blast must not award the current round.")
	await _dispose(app)


func test_chaser_before_deadline_keeps_the_earlier_death() -> void:
	var app = await _new_app()
	await _start(app, 3)
	_actor_fixture(app, "active", app.rules.snake.head + Vector2i.RIGHT, 0.001)
	app.enemy_director.enemy.next_cell = app.rules.snake.head
	_set_remaining(app, 0.005)
	app.elapsed = 0.0
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"A chaser reaching the head at 1ms must kill before the later 5ms round deadline.")
	_expect(is_equal_approx(app.round_manager.remaining_seconds, 0.004),
		"A fatal enemy move must retain all time after its exact collision instant.")
	_expect(app.round_manager.completed_rounds == 2, "A pursuit death cannot count as surviving the reached round.")
	await _dispose(app)


func test_existing_contact_consumes_no_round_time() -> void:
	var app = await _new_app()
	await _start(app)
	_actor_fixture(app, "active", app.rules.snake.head)
	_set_remaining(app, 0.005)
	app.elapsed = 0.0
	app.advance(0.01)
	_expect(app.screen == "dying" and app.round_manager.state == Manager.State.GAME_OVER,
		"An already active mine contact is fatal at the beginning of the frame, before a later deadline.")
	_expect(app.round_manager.remaining_seconds == 0.005 and app.round_manager.completed_rounds == 0,
		"An existing lethal overlap must not consume any future clock time or finish the round.")
	await _dispose(app)


func test_bomb_exactly_at_deadline_completes_round_first() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", app.rules.snake.head + Vector2i.UP, 0.005)
	_set_remaining(app, 0.005)
	app.elapsed = 0.0
	app.advance(0.01)
	_expect(app.screen == "shop" and app.round_manager.state == Manager.State.ROUND_COMPLETE,
		"A bomb explosion exactly at the successful round deadline must yield to completion.")
	_expect(app.round_manager.remaining_seconds == 0.0 and app.round_manager.completed_rounds == 4 and not app.board_view.is_dying(),
		"An exact deadline tie must stop the attack at zero without invoking the death animation.")
	_expect_empty(app, "A tied successful deadline must discard the unused explosion entirely.")
	await _dispose(app)


func test_scaled_actor_bounds_stay_inside_board_for_all_designs() -> void:
	var app = await _new_app()
	await _start(app)
	for number in range(1, 6):
		app.enemy_director.start_round(number, app.rules)
		for heading: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			app.enemy_director.enemy.heading = heading
			var size: Vector2i = app.enemy_director.enemy.footprint_size_for_heading()
			var last_x: int = app.rules.board.columns - size.x
			var last_y: int = app.rules.board.rows - size.y
			var positions: Array[Vector2i] = [Vector2i.ZERO, Vector2i(last_x, 0), Vector2i(0, last_y),
				Vector2i(last_x, last_y), Vector2i(app.rules.board.columns / 2, app.rules.board.rows / 2)]
			for position: Vector2i in positions:
				_actor_fixture(app, "countdown" if number == 4 else "active", position)
				var state: Dictionary = app.enemy_director.snapshot()
				var footprint := Rect2(Layout.cell_center(position) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
					Vector2(size) * Layout.CELL_SIZE)
				for theme_id in Catalog.BACKGROUND_IDS:
					app.enemy_view.present(state, theme_id)
					var actor: Dictionary = {}
					for region in app.enemy_view.geometry_snapshot():
						if region.kind == "actor":
							actor = region
					_expect(not actor.is_empty(), "Every type/world/orientation needs a visible actor geometry record.")
					if actor.is_empty():
						continue
					var bounds: Rect2 = actor.actor_rect
					_expect(bounds == app.enemy_view.actor_visual_bounds() and bounds.has_area(), "Visual bounds must describe the actual nonempty single actor.")
					_expect(Layout.BOARD_RECT.grow(0.001).encloses(bounds), "The complete rotated silhouette must remain inside the board.")
					_expect(actor.body_rect == footprint and actor.body_cells == state.body_cells, "Rendered body geometry must cover precisely its actual grid footprint.")
					_expect(actor.rect == Rect2(Layout.cell_center(position) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
						Vector2.ONE * Layout.CELL_SIZE), "The anchor grid cell must preserve its source-raster rectangle.")
					if size != Vector2i.ONE:
						_expect(footprint.grow(0.001).encloses(bounds), "Enlarged silhouettes must stay within their visible occupied footprint.")
						_expect(actor.actor_rect.get_center().is_equal_approx(footprint.get_center()), "Multi-cell visual envelopes must be centered over their actual footprint.")
	await _dispose(app)


func test_actor_art_keeps_exact_full_footprint_collision() -> void:
	var app = await _new_app()
	await _start(app)
	var center := Vector2i(5, 5)
	for number in [1, 2, 3]:
		app.enemy_director.start_round(number, app.rules)
		_actor_fixture(app, "active", center)
		var state: Dictionary = app.enemy_director.snapshot()
		for theme_id in Catalog.BACKGROUND_IDS:
			app.enemy_view.present(state, theme_id)
			_expect(state.danger_cells == state.body_cells and state.body_cells.size() == 4, "Actual dangerous cells must match the requested four/eight-cell body.")
			for y in range(-1, 5):
				for x in range(-1, 6):
					var sample: Vector2i = center + Vector2i(x, y)
					var occupied: Array[Vector2i] = [sample]
					_expect(app.enemy_director.hits_snake(occupied) == state.body_cells.has(sample), "Every occupied body tile must collide, every outside tile must remain safe.")
			_expect(app.enemy_director.snapshot() == state, "Themed rendering must never mutate grid collision.")
	await _dispose(app)


func test_enlarged_bomb_draws_all_sixteen_tiles_without_extra_hazards() -> void:
	var app = await _new_app()
	await _start(app, 4)
	_actor_fixture(app, "countdown", Vector2i(5, 5), 0.001)
	var before: Dictionary = app.enemy_director.snapshot()
	_expect(before.warning_cells.size() == 16 and before.danger_cells.is_empty(), "The bomb must announce all sixteen future cells while its body stays harmless.")
	app.enemy_director.advance_time(0.001, app.rules)
	var after: Dictionary = app.enemy_director.snapshot()
	_expect(after.phase == "explosion" and after.danger_cells == before.warning_cells, "Explosion must use exactly its announced square.")
	for theme_id in Catalog.BACKGROUND_IDS:
		app.enemy_view.present(after, theme_id)
		var drawn: Array[Vector2i] = []
		for region in app.enemy_view.geometry_snapshot():
			if region.kind == "danger":
				drawn.append(region.cell)
		_expect(drawn == before.warning_cells, "Every world must render exactly the sixteen lethal cells.")
		_expect(not app.enemy_view.actor_visual_bounds().has_area(), "The exploded bomb body must disappear.")
	var outside: Array[Vector2i] = [Vector2i(8, 5)]
	var corner: Array[Vector2i] = [Vector2i(7, 7)]
	_expect(not app.enemy_director.hits_snake(outside) and app.enemy_director.hits_snake(corner), "The outer ring is safe and the announced diagonal corner is lethal.")
	await _dispose(app)


func _next_round(app) -> void:
	# Timing/input of the entry lock is covered separately by BAL-01.
	app._shop_unlock_at_usec = 0
	app.menus.update_shop_context(app.context())
	app.activate("next_round")
	await _tree.create_timer(0.18).timeout
	await _settle()
