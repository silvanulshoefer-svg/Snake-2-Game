extends SceneTree
## Native, deterministic fixed-tick Main scenarios; a CPU/GPU/memory probe,
## not an assertion of achievable FPS on other machines. No real user saves.
const Main=preload("res://scenes/main.tscn")
const Probe=preload("res://tests/benchmark_controller_probe.gd")
const CASES: Array[String]=["normal","snake100","snake200","enemies","projectiles","flames","black_hole","cosmic","ghosts","boss10","boss20","gravity","passives","extreme","beat"]
# Realistic matrix: -- case=rounds frames=100 or -- case=attacks frames=170.
# Opt-in controlled rows. Use -- case=laser1, case=laser2 or case=active2.
const LASER_CASES := ["laser1", "laser2", "active2"]
const STEP: float=1.0/120.0
var viewport: SubViewport
var app
var samples: int=120
var results: Array[Dictionary]=[]
var failures: Array[String]=[]
var checks: int=0
var profile_draw: bool=false
var difficulty_override: String=""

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
	var selected: Array[String]=CASES.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument=="profile_draw": profile_draw=true
		if argument.begins_with("frames="): samples=maxi(20,int(argument.trim_prefix("frames=")))
		if argument.begins_with("case="): selected.assign([argument.trim_prefix("case=")])
		if argument.begins_with("difficulty="): difficulty_override=argument.trim_prefix("difficulty=")
	if not difficulty_override.is_empty() and difficulty_override not in ["normal","hard","extreme"]:
		failures.append("unsupported difficulty override: "+difficulty_override)
	if selected == ["rounds"]:
		selected.clear()
		for number in range(1, 21): selected.append("round_%d" % number)
	elif selected == ["attacks"]:
		selected.assign(["attack_4", "attack_7", "attack_10", "attack_20"])
	viewport=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.gui_embed_subwindows=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(),true)
	print("PERF3 ENV ",JSON.stringify({"godot":Engine.get_version_info().string,"display":DisplayServer.get_name(),"audio":AudioServer.get_driver_name(),"resolution":"1280x720","samples":samples,"gpu":RenderingServer.get_video_adapter_name()}))
	for name: String in selected:
		await _scenario(name)
	check(results.size()==selected.size(),"all requested scenarios completed")
	for failure in failures: printerr("FAILED: ",failure)
	print("PERF3_RESULT ",JSON.stringify({"results":results,"checks":checks,"failures":failures}))
	print("PERF3 ",checks," checks, ",failures.size()," failed")
	load("res://scripts/presentation/world_environment.gd")._texture_cache.clear()
	load("res://scripts/presentation/board_background.gd")._floor_texture_cache.clear()
	viewport.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _scenario(name: String) -> void:
	print("PERF3 START ",name)
	app=Main.instantiate()
	app.set_script(Probe)
	app.automatic_ticks=false
	app.import_legacy_scores=false
	var fixture: String="user://tests/perf3_%d_%s"%[OS.get_process_id(),name]
	app.database_path=fixture+".sqlite3"
	app.preferences_path=fixture+".cfg"
	app.display_preferences_path=fixture+".display.cfg"
	viewport.add_child(app)
	app.activate("profile:unlocked")
	await settle()
	app.set_process(false)
	if profile_draw: app.enemy_view.set_script(load("res://tests/enemy_draw_probe.gd"))
	if app.get_window().focus_exited.is_connected(app._on_focus_exited): app.get_window().focus_exited.disconnect(app._on_focus_exited)
	app.rules._random.seed=24680
	app.enemy_director._random.seed=13579
	app.extended._random.seed=11223
	app._enemy_food_random.seed=42424
	app.board_view._random.seed=9876
	app.activate("sandbox:open")
	if not app.sandbox.immortal: app.activate("sandbox:immortal")
	var realistic := name.begins_with("round_") or name.begins_with("attack_")
	var step := 1.0 / 30.0 if realistic else STEP
	if realistic:
		_prepare_round_sample(name)
	else:
		_prepare_legacy_sample(name)
	app._configure_extended_enemies()
	app._present_enemies()
	app._present_power_ups()
	app.automatic_ticks=true
	app.audio_manager.automatic_processing=true
	app.audio_manager.set_process(true)
	app._ignore_frame_time=false
	check(app.screen=="playing" and app.database_error.is_empty(),name+" initializes actual Main")
	print("PERF3 READY ",name)
	for frame in range(75 if realistic else 20):
		app._process(step)
		await settle_frame()
	app.profile_us.clear()
	app.profile_calls.clear()
	if profile_draw: app.enemy_view.draw_costs.clear()
	print("PERF3 SAMPLE ",name)
	var node_start: int=get_node_count()
	var audio_nodes: int = app.audio_manager.get_child_count()
	var audio_loads: int = app.audio_manager._asset_loads
	var memory_start: float=Performance.get_monitor(Performance.MEMORY_STATIC)
	var times: Array[float]=[]
	var logic: Array[float]=[]
	var render_cpu: Array[float]=[]
	var render_gpu: Array[float]=[]
	var traces: Array[String]=[]
	for frame in range(samples):
		var begin: int=Time.get_ticks_usec()
		app._process(step)
		logic.append((Time.get_ticks_usec()-begin)/1000.0)
		if frame%20==0: traces.append(str(hash(model_state())) if realistic else JSON.stringify(model_state()))
		await settle_frame()
		times.append((Time.get_ticks_usec()-begin)/1000.0)
		render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid()))
		render_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid()))
	check(app.screen=="playing",name+" remains active")
	if not realistic: check(get_node_count()==node_start,name+" fixed nodes")
	check(app.audio_manager.get_child_count()==audio_nodes and app.audio_manager._asset_loads==audio_loads,name+" stable audio pool/cache")
	if not realistic: check(audio_nodes==10 and audio_loads==45,name+" configured audio pool/cache")
	var profile: Dictionary={}
	for key: String in app.profile_us: profile[key]={"ms_per_frame":float(app.profile_us[key])/1000.0/samples,"calls":app.profile_calls[key]}
	var row: Dictionary={"case":name,"frames":samples,"frame":stats(times),"logic":stats(logic),"render_cpu":stats(render_cpu),"render_gpu":stats(render_gpu),"static_start":memory_start,"static_end":Performance.get_monitor(Performance.MEMORY_STATIC),"nodes":get_node_count(),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"video_memory":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"profile":profile,"trace":traces,"model":model_state()}
	row["node_delta"] = get_node_count() - node_start
	row["physics_sample_ms"] = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	if realistic: row.erase("model")
	results.append(row)
	if profile_draw and not app.enemy_view.draw_costs.is_empty():
		row["enemy_draw"]=stats(app.enemy_view.draw_costs)
		print("PROFILE enemy_draw_ms ",JSON.stringify(row.enemy_draw))
	print("PERF3 CASE ",name," ",JSON.stringify({"frame":row.frame,"logic":row.logic,"profile":profile,"nodes":row.nodes}))
	app.queue_free()
	await settle()
	app=null

func _prepare_round_sample(name: String) -> void:
	var number := int(name.get_slice("_", 1))
	var tier := (number - 1) % 3
	app.difficulty = difficulty_override if not difficulty_override.is_empty() else ["normal", "hard", "extreme"][tier]
	if not difficulty_override.is_empty(): check(app.difficulty == difficulty_override, name+" difficulty override")
	app.ability_pack.rng.seed = 15673
	var ids: PackedStringArray = app.power_up_manager.registered_ids()
	for index in range(ids.size()):
		if index % 8 == (number - 1) % 8:
			app._sandbox_set_level(ids[index], 1)
	app._start_sandbox_round(number)
	if app.screen == "boss_intro": app._begin_boss_fight()
	var length: int = [6, 16, 32][tier]
	app._sandbox_set_length(length)
	if name.begins_with("attack_") and number in [7, 10, 20]:
		app.round_manager.remaining_seconds = 14.0
		app.enemy_director.synchronize_round_time(app._round_elapsed_seconds(), app.rules)
	check(app.rules.snake.cells.size() == length and app.enemy_director.enemy != null, name + " live fixture")


func _prepare_legacy_sample(name: String) -> void:
	if name=="extreme":
		app.activate("sandbox:difficulty:extreme")
		app.activate("sandbox:saved_apples:197")
	var powers: Dictionary={}
	match name:
		"flames": powers={"fire_tail":3}
		"black_hole": powers={"black_hole":1}
		"cosmic": powers={"cosmic_suction":1,"apple_breeder":3}
		"ghosts": powers={"snake_king":3,"doppelganger":3}
		"passives","beat": powers={"sprint":3,"static_field":3,"apple_breeder":3,"fire_tail":3,"snake_king":3,"black_hole":1,"cosmic_suction":1,"shield":3,"apple_magnet":3,"wall_portal":4,"rewind":3,"phoenix":3,"burrow":4}
	for id: String in powers: app.activate("sandbox:level:%s:%d"%[id,int(powers[id])])
	var round_number: int=10 if name=="boss10" else 20 if name=="boss20" else 18 if name=="gravity" else 2
	if name in LASER_CASES: round_number = 7
	app.activate("sandbox:round:%d"%round_number)
	if app.screen=="boss_intro": app._begin_boss_fight()
	app.activate("sandbox:open")
	if name in ["snake100","snake200","passives","beat"]: app.activate("sandbox:length:%d"%(100 if name=="snake100" else 200))
	app.activate("sandbox:resume")
	if round_number==2:
		app.enemy_director.clear()
		if name in ["enemies","projectiles","black_hole","passives","beat"]:
			app.enemy_director.spawn_existing("projectile_hunter" if name=="projectiles" else "beetle",8,app.rules)
			for actor in app.enemy_director.actors: actor._activate(app.rules)
	if name in LASER_CASES:
		# Fix the model phase for the sample window. Real attack transition
		# and safety tests run separately from this rendering comparison.
		app.enemy_director.clear()
		var count := 1 if name == "laser1" else 2
		app.enemy_director.spawn_existing("laser", count, app.rules)
		check(app.enemy_director.actors.size() == count, "laser fixture count")
		var row_index := 2
		for turret in app.enemy_director.actors:
			turret.cell = Vector2i(6, row_index)
			row_index += 4
			turret._activate(app.rules)
			turret.attack_cells = turret._line(app.rules)
			turret.phase = "attack_active" if name == "active2" else "attack_warning"
			turret.phase_left = maxf(20.0, (samples + 21) * STEP)
	if name=="projectiles":
		for actor in app.enemy_director.actors:
			for index in range(6): actor.projectiles.append({"cell":Vector2i(index*3+1,8),"direction":Vector2i.DOWN,"remaining":actor.projectile_seconds(actor.Balance.PROJECTILE_STEP_SECONDS)})
	if name=="gravity":
		app.enemy_director.enemy._activate(app.rules)
		app.enemy_director.enemy._warn_field(app.rules)
	if name in ["flames","passives","beat"]:
		for index in range(240 if name=="flames" else 120): app.extended.leave_cell(Vector2i(index%24,index/24),app.power_up_manager)
	if name in ["cosmic","passives","beat"]:
		for index in range(30): app.rules.spawn_extra(app.enemy_director.reserved_cells())
	if name in ["ghosts","passives","beat"]:
		for index in range(30): app.extended.collected(app.power_up_manager,app.rules,app.enemy_director)
	if name=="ghosts": app._on_ability(&"doppelganger")
	if name in ["passives","beat"]: app.extended.hold(true)

func settle_frame() -> void:
	if DisplayServer.get_name()=="headless": await process_frame
	else: await RenderingServer.frame_post_draw

func stats(values: Array[float]) -> Dictionary:
	var sorted: Array[float]=values.duplicate()
	sorted.sort()
	var mean: float=0
	for value in sorted: mean+=value/sorted.size()
	return {"mean_ms":mean,"fps":1000.0/mean if mean>0 else 0.0,"median_ms":sorted[sorted.size()/2],"p95_ms":sorted[ceili(sorted.size() * 0.95) - 1],"p99_ms":sorted[mini(sorted.size()-1,ceili(sorted.size()*.99)-1)],"max_ms":sorted[-1]}

func model_state() -> Dictionary:
	var actors: Array=[]
	for actor in app.enemy_director.actors:
		var row: Dictionary={"type":actor.enemy_id,"cell":actor.cell,"heading":actor.heading,"phase":actor.phase,"left":actor.phase_left}
		for property in ["segments","projectiles","effects","boss_phase","attacks"]:
			if property in actor: row[property]=actor.get(property).duplicate(true) if actor.get(property) is Array else actor.get(property)
		actors.append(row)
	return {"cells":app.rules.snake.cells.duplicate(),"direction":app.rules.snake.direction,"food":app.rules.food,"score":app.rules.score,"wallet":app.round_manager.wallet.balance,"clock":app.round_manager.remaining_seconds,"growth":app.rules.pending_growth_count(),"rng":str(app.rules._random.state),"enemy_rng":str(app.enemy_director._random.state),"flames":app.extended.flames.size(),"flights":app.extended.flights.size(),"actors":actors}
