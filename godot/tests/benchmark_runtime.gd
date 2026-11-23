extends SceneTree
## Reproducible native probe, not a hardware-independent FPS assertion.
## Run WITHOUT --headless: Godot --path godot --script res://tests/benchmark_runtime.gd
## Isolated test files, fixed seeds, live Main loop; Time Thief disabled only
## in this probe so successful apple collection cannot end the sampled round.
const Main = preload("res://scenes/main.tscn")
const Worlds = preload("res://scripts/data/appearance_catalog.gd")
var viewport: SubViewport
var app
var output: String
var checks: int = 0
var failures: Array[String] = []
func _initialize() -> void:
	root.hide()
	_run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
func settle() -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
func _run() -> void:
	output = ProjectSettings.globalize_path("user://tests/benchmark_runtime_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(output)
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	var fixture := output.path_join("fixture_%d" % OS.get_process_id())
	app.database_path = fixture + ".sqlite3"
	app.preferences_path = fixture + ".cfg"
	app.display_preferences_path = fixture + ".display.cfg"
	viewport.add_child(app)
	app.activate("profile:unlocked")
	await settle()
	app.set_process(false)
	if app.get_window().focus_exited.is_connected(app._on_focus_exited):app.get_window().focus_exited.disconnect(app._on_focus_exited)
	check(app.database_error.is_empty() and app.screen == "main", "actual isolated Main initializes")



	app.rules._random.seed=24680
	app.enemy_director._random.seed=13579
	app.extended._random.seed=11223
	app._enemy_food_random.seed=42424
	app.activate("sandbox:open")
	if not app.sandbox.immortal:app.activate("sandbox:immortal")
	for id in app.power_up_manager.MORE_IDS:app.activate("sandbox:level:%s:%d"%[id,app.power_up_manager._definitions[id].max_level])
	app.activate("sandbox:level:time_thief:0")
	app.activate("sandbox:level:cosmic_suction:1")
	app.activate("sandbox:round:2")
	for length in [120,400]:
		app.activate("sandbox:open")
		app.activate("sandbox:length:%d"%length)
		app.activate("sandbox:resume")
		app.enemy_director.clear()
		app.enemy_director.set_sandbox_enabled(true)
		app.enemy_director.spawn_existing("beetle",8,app.rules)
		for actor in app.enemy_director.actors:actor._activate(app.rules)
		for i in range(10):
			var occupied:Array[Vector2i]=app.enemy_director.reserved_cells()
			app.rules.spawn_extra(occupied)
		for i in range(60):app.extended.leave_cell(Vector2i(i%24,i/24+10),app.power_up_manager)
		for i in range(15):app.extended.collected(app.power_up_manager,app.rules,app.enemy_director)
		app.extended.hold(true)
		app._configure_extended_enemies()
		app._present_power_ups()
		app._present_enemies()
		var process_frames_before:int=Engine.get_process_frames()
		var initial:int=get_node_count()
		var times:Array[float]=[]
		var contexts:Array[float]=[]
		var presents:Array[float]=[]
		var logic:Array[float]=[]
		for frame in range(60):
			var begin:int=Time.get_ticks_usec()
			app.advance(1.0/120)
			app._process(0)
			logic.append((Time.get_ticks_usec()-begin)/1000.0)
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec()-begin)/1000.0)
		print("RENDER FRAMES sampled=%d"%(Engine.get_process_frames()-process_frames_before))
		times.sort();logic.sort()
		var cpu:int=Time.get_ticks_usec()
		for sample in range(20):app.context()
		contexts.append((Time.get_ticks_usec()-cpu)/20000.0)
		presents.append(0.0)
		print("PROFILE full_context_ms=%.3f"%contexts[0])
		print("MODEL length=%d head=%s wallet=%d rng=%s actors=%d screen=%s"%[app.rules.snake.cells.size(),str(app.rules.snake.head),app.round_manager.wallet.balance,str(app.rules._random.state),app.enemy_director.actors.size(),app.screen])
		check(app.screen=="playing","active full-loop sample "+str(length))
		check(initial==get_node_count(),"bounded scene nodes length "+str(length))
		check(app.extended.flames.size()<=480,"finite unique flames")
		print("CHECKPOINT PERFORMANCE length=%d median_ms=%.3f p95_ms=%.3f logic_median_ms=%.3f logic_p95_ms=%.3f actors_left=%d flames=%d helpers=%d nodes=%d"%[length,times[30],times[57],logic[30],logic[57],app.enemy_director.actors.size(),app.extended.flames.size(),app.extended.decoys.size(),initial])
	for failure in failures: printerr("FAILED: ", failure)
	print("CHECKPOINT PERFORMANCE %d checks, %d failed" % [checks, failures.size()])
	app.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)
