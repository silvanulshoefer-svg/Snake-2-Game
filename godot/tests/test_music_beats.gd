extends RefCounted
const Clock = preload("res://scripts/audio/music_beat_clock.gd")
const Audio = preload("res://scripts/audio/audio_manager.gd")
var _tree: SceneTree
var _passed: int = 0
var failures: Array[String] = []

func check(ok: bool, text: String) -> void:
	if ok: _passed += 1
	else: failures.append("Music beats: "+text)

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	test_catalog_and_absolute_grid()
	test_loop_seams_and_long_playback()
	test_levels()
	await test_actual_manager_contract()
	return {"passed":_passed,"failures":failures}

func test_catalog_and_absolute_grid() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/manifest.json"))
	var tracks: int = 0
	for item in manifest.assets:
		if item.type != "music": continue
		tracks += 1
		var metadata: Dictionary = Clock.TRACKS[item.id]
		check(float(metadata.bpm)==float(item.bpm) and int(metadata.bars)==int(item.bars) and int(metadata.beats_per_bar)==int(item.beats_per_bar),"tempo/meter match original composition "+item.id)
		var beat_seconds: float = 60.0/float(item.bpm)
		var duration: float = float(item.frames)/float(item.sample_rate)
		for beat in [0,1,3,4,7,16,31,64]:
			if float(beat)*beat_seconds >= duration: continue
			var state: Dictionary = Clock.position_snapshot(item.id,float(beat)*beat_seconds,duration)
			check(state.active and state.pulse>.99999,"accent peaks on exact composed beat "+item.id+" "+str(beat))
			check(state.downbeat>.99999 if beat%4==0 else state.downbeat<.001,"only bar onsets receive stronger accent "+item.id+" "+str(beat))
			var between: Dictionary = Clock.position_snapshot(item.id,(float(beat)+.5)*beat_seconds,duration)
			check(between.pulse<.001 and between.half_pulse>.99999,"offbeat accent is separate from quarter pulse "+item.id)
	check(tracks==10 and Clock.TRACKS.size()==10,"all ten music styles have an explicit grid")
	check(not Clock.position_snapshot("unknown",2,60).active,"unknown track has no decorative fake clock")
	check(not Clock.position_snapshot("cyber",NAN,60).active and not Clock.position_snapshot("cyber",0,0).active,"invalid clocks remain inactive")

func test_loop_seams_and_long_playback() -> void:
	for id in Clock.TRACKS:
		var metadata: Dictionary = Clock.TRACKS[id]
		var duration: float = float(metadata.bars)*float(metadata.beats_per_bar)*60.0/float(metadata.bpm)
		var before: Dictionary = Clock.position_snapshot(id,duration-.00001,duration)
		var after: Dictionary = Clock.position_snapshot(id,.00001,duration)
		check(absf(float(before.pulse)-float(after.pulse))<.00001 and absf(float(before.downbeat)-float(after.downbeat))<.00001,"loop envelopes join continuously "+id)
		check(absf(float(before.bass_pulse)-float(after.bass_pulse))<.00001,"bass accent joins continuously "+id)
		for loops in [1,10,1000,100000]:
			var current: Dictionary = Clock.position_snapshot(id,duration*float(loops)+.125,duration)
			var origin: Dictionary = Clock.position_snapshot(id,.125,duration)
			check(absf(float(current.pulse)-float(origin.pulse))<.000001 and absf(float(current.position_seconds)-.125)<.000001,"absolute position never accumulates loop drift "+id+" loops="+str(loops))

func test_levels() -> void:
	check(Audio.sound_gain_db("apple")==3.0 and Audio.sound_gain_db("apple_gold")==3.0,"same normal/gold crunch gains three dB")
	check(Audio.sound_gain_db("ui_select")==-6.0 and Audio.sound_gain_db("ui_confirm")==-6.0,"ordinary menu cues lose six dB")
	for id in Audio.SFX_IDS:
		if id in ["apple","apple_gold","ui_select","ui_confirm"]: continue
		check(Audio.sound_gain_db(id)==0.0,"all other cue levels unchanged "+id)

func test_actual_manager_contract() -> void:
	var manager = Audio.new()
	manager.automatic_processing = false
	_tree.root.add_child(manager)
	manager.configure("user://tests/beat_%d.cfg"%OS.get_process_id())
	check(manager.asset_errors.is_empty(),"existing unchanged audio resources load")
	manager.set_music("cyber")
	manager.advance(1.0)
	await _tree.process_frame
	await _tree.process_frame
	var voice: AudioStreamPlayer
	for player in manager._music_players:
		if player.playing: voice = player
	check(voice != null,"a real playback voice exists")
	if voice != null:
		voice.seek(12.0)
		await _tree.process_frame
		await _tree.process_frame
		var state: Dictionary = manager.rhythm_snapshot()
		check(state.active and state.track_id=="cyber" and state.bpm==112.0,"rhythm selects actual playing track")
		manager.set_setting("music_muted",true,false)
		check(manager.rhythm_snapshot().active,"music mute does not disable internal timing")
		voice.stream_paused = true
		check(not manager.rhythm_snapshot().active,"paused audio cannot advance an independent visual timer")
		voice.stream_paused = false
	manager.set_setting("music_muted",false,false)
	for id in ["apple","apple_gold","purchase","ui_select","ui_confirm"]:
		manager.advance(.3)
		for player in manager._sfx_players: player.stop()
		check(manager.play_sfx(id),"cue remains immediately available "+id)
		var found: bool = false
		for player in manager._sfx_players:
			if player.playing and player.get_meta("cue","")==id:
				found = is_equal_approx(player.volume_db,linear_to_db(Audio.SFX_GAIN)+Audio.sound_gain_db(id))
		check(found,"actual player receives category gain "+id)
	var nodes: int = manager.get_child_count()
	var started: int = Time.get_ticks_usec()
	for i in range(10000): manager.rhythm_snapshot()
	print("BEAT PERFORMANCE snapshot mean %.3f us; hardware query, no audio analysis" % ((Time.get_ticks_usec()-started)/10000.0))
	check(manager.get_child_count()==nodes and manager.snapshot().asset_loads==45,"rhythm queries do not create nodes or load files")
	manager.set_music("")
	manager.advance(1.0)
	check(not manager.rhythm_snapshot().active,"stopped music has no fake beat")
	manager.queue_free()
	await _tree.process_frame
	await _tree.process_frame
	await _tree.create_timer(.05).timeout
