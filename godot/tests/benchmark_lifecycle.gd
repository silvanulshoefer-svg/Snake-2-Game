extends SceneTree
## Native wall-clock soak across100 round transitions; isolated user://tests.
## Default180 seconds. Optional -- seconds=12 for fixture validation only.
const Main=preload("res://scenes/main.tscn")
const Worlds=preload("res://scripts/data/appearance_catalog.gd")
var app
var viewport: SubViewport
var seconds: float=180.0
var checks: int=0
var failures: Array[String]=[]
var samples: Array[Dictionary]=[]
func _initialize() -> void:
	root.hide()
	_run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)
func settle() -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("seconds="): seconds=maxf(1.0,float(argument.trim_prefix("seconds=")))
	viewport=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.gui_embed_subwindows=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var empty_nodes: int=get_node_count()
	app=Main.instantiate()
	app.automatic_ticks=false
	app.import_legacy_scores=false
	var fixture: String="user://tests/perf3_life_%d"%OS.get_process_id()
	app.database_path=fixture+".sqlite3"
	app.preferences_path=fixture+".cfg"
	app.display_preferences_path=fixture+".display.cfg"
	viewport.add_child(app)
	app.activate("profile:unlocked")
	await settle()
	app.set_process(false)
	if app.get_window().focus_exited.is_connected(app._on_focus_exited):app.get_window().focus_exited.disconnect(app._on_focus_exited)
	app.audio_manager.automatic_processing=true
	app.audio_manager.set_process(true)
	app.rules._random.seed=5123
	app.enemy_director._random.seed=66123
	app.extended._random.seed=88123
	app._enemy_food_random.seed=99123
	var begin: int=Time.get_ticks_usec()
	var frames: int=0
	for cycle in range(5):
		app.activate("sandbox:open")
		if not app.sandbox.immortal:app.activate("sandbox:immortal")
		for item in app.power_up_manager.sandbox_catalog(1):
			if item.id not in ["time_thief","unstoppable"]:app._sandbox_set_level(String(item.id),int(item.max_level))
		for round_number in range(1,21):
			app.difficulty="extreme" if cycle%2 else "normal"
			app.sandbox.set_saved_apple_test_balance(197)
			app._start_sandbox_round(round_number)
			if app.screen=="boss_intro":app._begin_boss_fight()
			app.rules.reconfigure_length(200)
			app.board_view.reset_visuals(app.rules)
			var world: int=(cycle*20+round_number-1)%Worlds.BACKGROUND_IDS.size()
			app._select_appearance(Worlds.SKIN_IDS[world%Worlds.SKIN_IDS.size()],Worlds.BACKGROUND_IDS[world])
			app._present_power_ups()
			app._present_enemies()
			app.extended.hold(true)
			app._on_ability(&"doppelganger")
			app._on_ability(&"frost_wave")
			app._on_ability(&"shock_wave")
			if round_number%3==0:app._on_burrow()
			var boundary: float=float(cycle*20+round_number)/100.0*seconds
			var last: int=Time.get_ticks_usec()
			var rewound: bool=false
			while (Time.get_ticks_usec()-begin)/1000000.0<boundary:
				var now: int=Time.get_ticks_usec()
				app.advance(minf(.1,(now-last)/1000000.0))
				app._process(0)
				last=now
				if not rewound and (Time.get_ticks_usec()-begin)/1000000.0>boundary-seconds/200.0:
					app._on_ability(&"rewind")
					rewound=true
				frames+=1
				await process_frame
			if cycle==0 and (round_number<=6 or round_number in [10,20]) and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.artifacts/perf3_soak_%02d.png"%round_number))
			if app.screen=="sandbox_death":
				check(false,"unexpected death in immortal soak")
			check(app.audio_manager._asset_loads==45,"fixed asset cache round%d"%round_number)
			check(app.extended.flames.size()<=480,"bounded unique flames")
		app._main_menu()
		await settle()
		var row: Dictionary={"cycle":cycle,"nodes":get_node_count(),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"flames":app.extended.flames.size(),"flights":app.extended.flights.size(),"decoys":app.extended.decoys.size()}
		print("PROFILE lifecycle ",JSON.stringify(row))
		samples.append(row)
		check(app.extended.flames.is_empty() and app.extended.flights.is_empty() and app.extended.decoys.is_empty(),"retired round products released")
		check(row.nodes==samples[0].nodes,"stable nodes after returning to same menu")
		check(row.orphans==samples[0].orphans,"no new orphan nodes")
	# Exercise real shop persistence separately; all paths belong to this fixture.
	app._start_roguelike_run()
	for round_number in range(1,6):
		app.round_manager.advance_time(100)
		app._finish_timed_round()
		await settle()
		check(app.screen=="shop" and app.round_manager.round_number==round_number,"normal successive round reaches shop")
		if round_number<5:
			app._leave_shop()
			await create_timer(.35).timeout
			check(app.screen=="playing" and app.round_manager.round_number==round_number+1,"shop exit starts the next normal round")
	check(app.screen=="shop" and app._checkpoint_error.is_empty(),"normal Run reaches saved shop")
	var saves: Array[float]=[]
	for index in range(20):
		var save_begin: int=Time.get_ticks_usec()
		app._save_shop_checkpoint()
		saves.append((Time.get_ticks_usec()-save_begin)/1000.0)
		check(app._checkpoint_error.is_empty(),"checkpoint saves successfully")
	check(not app.run_checkpoint.load_checkpoint().is_empty(),"saved shop reloads")
	print("PROFILE checkpoint_save_ms ",JSON.stringify(saves))
	app._main_menu()
	app.activate("mode:classic")
	app._start_round()
	var old_head: Vector2i=app.rules.snake.head
	app._on_direction(Vector2i.DOWN)
	app.advance(app.step_seconds())
	check(app.rules.snake.head==old_head+Vector2i.DOWN,"Classic still accepts queued direction")
	app.queue_free()
	await settle()
	check(get_node_count()==empty_nodes,"Main and all child nodes released")
	print("PERF3 LIFECYCLE ",JSON.stringify({"seconds":(Time.get_ticks_usec()-begin)/1000000.0,"frames":frames,"transitions":100,"samples":samples}))
	for failure in failures:printerr("FAILED: ",failure)
	print("PERF3 ",checks," checks, ",failures.size()," failed")
	viewport.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)
