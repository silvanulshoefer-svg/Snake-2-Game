extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
const Main = preload("res://scenes/main.tscn")
const World = preload("res://scripts/presentation/world_environment.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _paths: Array[String] = []

class CountingClock extends Node:
	var reads: int = 0
	var state: Dictionary = {"active":true,"pulse":1.0,"downbeat":1.0,"bass_pulse":1.0,"half_pulse":1.0,"beat_phase":0.0,"track_id":"cyber","bpm":112.0}
	func rhythm_snapshot() -> Dictionary:
		reads += 1
		return state.duplicate()
	func advance(_seconds: float) -> void:
		pass

func check(ok: bool, text: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Beat Main: "+text)

func settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func app(stem: String = ""):
	if stem.is_empty(): stem="user://tests/beat_main_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var value = Main.instantiate()
	value.automatic_ticks=false
	value.import_legacy_scores=false
	value.database_path=stem+".sqlite3"
	value.preferences_path=stem+".cfg"
	value.display_preferences_path=stem+".display.cfg"
	value.audio_preferences_path=stem+".audio.cfg"
	value.run_checkpoint_path=stem+".run.json"
	for path in [value.database_path,value.preferences_path,value.display_preferences_path,value.audio_preferences_path,value.run_checkpoint_path]:
		if path not in _paths: _paths.append(path)
	_tree.root.add_child(value)
	value.activate("profile:unlocked")
	await settle()
	value.set_process(false)
	check(value.screen=="main" and value.database_error.is_empty(),"actual Main initializes")
	return value

func run(tree: SceneTree) -> Dictionary:
	_tree=tree
	await test_shared_clock_and_gameplay_isolation()
	await test_saved_graphics_toggle()
	await test_world_bounds()
	for path in _paths:
		for suffix in ["","-wal","-shm",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	return {"passed":_passed,"failures":_failures}

func test_shared_clock_and_gameplay_isolation() -> void:
	var value = await app()
	RoundFixture.start(value, 8)
	value.power_up_manager._owned["fire_tail"]={"level":1,"charges":-1,"active":false}
	value.extended.leave_cell(Vector2i(3,3),value.power_up_manager)
	value._present_power_ups()
	var snake: Array = value.rules.snake.cells.duplicate()
	var round: Dictionary = value.round_manager.snapshot().duplicate(true)
	var flames: Array = value.extended.flames.duplicate(true)
	var enemies: Dictionary = value.enemy_director.snapshot().duplicate(true)
	var audio = value.audio_manager
	var fake = CountingClock.new()
	value.add_child(fake)
	value.audio_manager=fake
	value._update_music_visuals()
	check(fake.reads==1,"one central audio-position read per dispatched frame")
	check(value.board_view.rhythm_accent().x>0 and value.world_environment._rhythm_strength>0,"same beat reaches power-up and background renderers")
	var nodes: int = _tree.get_node_count()
	for sample in range(500):
		fake.state.pulse=float(sample%7)/7.0
		value._update_music_visuals()
	check(fake.reads==501 and nodes==_tree.get_node_count(),"many dispatches keep one clock query and fixed nodes")
	check(value.rules.snake.cells==snake and value.round_manager.snapshot()==round,"visual beats cannot advance snake, wallet or round clock")
	check(value.extended.flames==flames and value.enemy_director.snapshot()==enemies,"visual beats preserve fire lifetime and enemy hazards/positions")
	value.music_sync_effects=false
	value._update_music_visuals()
	check(not value._last_rhythm.active and value.board_view.rhythm_accent()==Vector2.ZERO and value.world_environment._rhythm_strength==0,"disabled setting clears all shared accents")
	value.music_sync_effects=true
	value.skin_effects=false
	value.board_view.skin_effects_enabled=false
	value.world_environment.set_animations_enabled(false)
	value._update_music_visuals()
	check(value.board_view.rhythm_accent()==Vector2.ZERO and value.world_environment._rhythm_strength==0,"existing skin/background effect switches retain their effect")
	value.audio_manager=audio
	value._on_pause()
	value.audio_manager=fake
	var reads: int = fake.reads
	value.advance(3.0)
	for sample in range(5): value._update_music_visuals()
	check(fake.reads==reads and value.rules.snake.cells==snake and value.extended.flames==flames,"pause freezes beat pose and gameplay without a visual timer")
	value.audio_manager=audio
	value._on_pause()
	value.audio_manager=fake
	fake.state.beat_phase=.63
	value._update_music_visuals()
	check(value._last_rhythm.beat_phase==.63,"resume samples current audio phase rather than resuming an old timer")
	value.world_environment.set_animations_enabled(true)
	value.world_environment.set_suspended(true)
	var held: float = value.world_environment._rhythm_strength
	fake.state.pulse=1.0
	value._update_music_visuals()
	check(value.world_environment._rhythm_strength==held,"covered or suspended world does not redraw behind an independently pulsing shop")
	value.audio_manager=audio
	fake.queue_free()
	value.queue_free()
	await settle()

func test_saved_graphics_toggle() -> void:
	var value = await app()
	var stem: String = value.preferences_path.trim_suffix(".cfg")
	value.activate("settings")
	value.activate("graphics")
	check(value.context().music_sync_effects,"new installation enables synchronization")
	value.activate("music_sync_effects")
	check(not value.music_sync_effects and not value.preferences.music_sync_effects,"real graphics action applies and stores disabled setting")
	check(not value._last_rhythm.active,"graphics toggle immediately disables dispatched accents")
	value.queue_free()
	await settle()
	value=await app(stem)
	check(not value.music_sync_effects,"new Main instance restores saved synchronization preference")
	value.queue_free()
	await settle()

func test_world_bounds() -> void:
	var world=World.new()
	_tree.root.add_child(world)
	for id in ["classic","garden","starlight","paper","dusk","lagoon"]:
		world.set_design(id,true)
		world.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0,"bass_pulse":1.0,"beat_phase":0.0})
		check(world._rhythm_strength>0 and world._rhythm_strength<=.061,"bounded world-specific accent: "+id)
		for region in world.environment_regions(world.canvas_rect,world.playfield_rect):
			check(not region.intersection(world.playfield_rect).has_area(),"rhythm exterior excludes gameplay pixels: "+id)
	world.set_rhythm_state({"active":false})
	check(world._rhythm_strength==0,"inactive/stopped music clears exterior accent")
	world.queue_free()
	await settle()
