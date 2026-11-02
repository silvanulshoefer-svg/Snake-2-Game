extends RefCounted
## Actual imported streams/players and isolated ConfigFile persistence.
const Audio = preload("res://scripts/audio/audio_manager.gd")
var _tree: SceneTree
var _passed: int = 0
var failures: Array[String] = []
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var original_buses: Dictionary = {}
	for name in ["Master", "Music", "SFX"]:
		var index: int = AudioServer.get_bus_index(name)
		if index >= 0: original_buses[name] = [AudioServer.get_bus_volume_db(index), AudioServer.is_bus_mute(index)]
	for method in ["test_imported_assets", "test_all_music_routes", "test_interrupted_crossfades", "test_bounded_collection_and_pool", "test_settings_apply_and_validate", "test_settings_survive_new_instance", "test_no_asset_loads_during_play"]:
		await call(method)
	for path in _paths:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for name in original_buses:
		var index: int = AudioServer.get_bus_index(name)
		AudioServer.set_bus_volume_db(index, original_buses[name][0])
		AudioServer.set_bus_mute(index, original_buses[name][1])
	return {"passed": _passed, "failures": failures}

func expect(ok: bool, message: String) -> void:
	if ok: _passed += 1
	else: failures.append("AudioManager: " + message)

func manager(path: String = ""):
	var value = Audio.new()
	value.automatic_processing = false
	_tree.root.add_child(value)
	if path.is_empty():
		path = "user://tests/audio_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
		_paths.append(path)
	value.configure(path)
	return value

func dispose(value) -> void:
	value.queue_free()
	await _tree.process_frame

func test_imported_assets() -> void:
	var value = manager()
	var data: Dictionary = value.snapshot()
	expect(data.asset_errors.is_empty() and data.music_count == 10 and data.sfx_count == 35, "all ten music and thirty-five SFX resources import successfully")
	for id in Audio.MUSIC_IDS:
		var stream = value._music_streams.get(id)
		expect(stream is AudioStreamOggVorbis and stream.loop and stream.get_length() >= 59.0, "distinct loopable music >=59 seconds: " + id)
	for id in Audio.SFX_IDS:
		var stream = value._sfx_streams.get(id)
		expect(stream is AudioStream and stream.get_length() > 0.0 and stream.get_length() < 5.0, "audible-length SFX resource: " + id)
	expect(value.get_child_count() == 10 and value.process_mode == Node.PROCESS_MODE_ALWAYS, "fixed two music/eight SFX nodes independent of gameplay pause")
	await dispose(value)

func test_all_music_routes() -> void:
	var value = manager()
	for id in Audio.MUSIC_IDS:
		value.set_music(id)
		value.advance(Audio.FADE_SECONDS)
		expect(value.snapshot().music_id == id and value.snapshot().music_voices == 1, "music route ends with precisely one running voice: " + id)
	value.set_music("not_a_track")
	expect(value.snapshot().music_id == "boss20", "unknown tracks never disturb valid playback")
	value.set_music("")
	value.advance(Audio.FADE_SECONDS)
	expect(value.snapshot().music_voices == 0, "fade to silence releases both music voices")
	await dispose(value)

func test_interrupted_crossfades() -> void:
	var value = manager()
	value.set_music("menu")
	value.advance(1.0)
	value.set_music("cyber")
	value.advance(0.3)
	var halfway: Dictionary = value.snapshot()
	expect(halfway.music_voices == 2 and halfway.gains[0] > 0.0 and halfway.gains[1] > 0.0, "both tracks overlap at reduced gain during smooth transition")
	value.set_music("menu")
	value.advance(0.2)
	value.set_music("boss10")
	value.advance(0.1)
	value.set_music("shop")
	value.advance(1.0)
	expect(value.snapshot().music_id == "shop" and value.snapshot().music_voices == 1, "rapid reversed/third transitions end with only the newest track")
	expect(value.get_child_count() == 10 and value.snapshot().gains[0] + value.snapshot().gains[1] <= 1.001, "rapid transitions keep a fixed player pool")
	value.set_music("shop")
	expect(value.snapshot().music_voices == 1, "same route does not restart or duplicate the track")
	await dispose(value)

func test_bounded_collection_and_pool() -> void:
	var value = manager()
	var accepts: int = 0
	for index in range(15):
		if value.play_sfx("apple"): accepts += 1
	expect(accepts == 1 and value.snapshot().suppressed == 14, "fifteen simultaneous cosmic collections produce one normal collection sound")
	expect(value.play_sfx("apple_gold") and not value.play_sfx("apple_gold"), "gold can override a normal burst once but cannot overlap itself")
	for id in Audio.SFX_IDS:
		value.advance(0.13)
		value.play_sfx(id)
	expect(value.snapshot().sfx_voices <= Audio.MAX_SFX_VOICES and value.snapshot().pool_size == 8, "all event kinds respect eight reusable SFX voices")
	value.advance(2.0)
	expect(value.play_sfx("death"), "critical death cue can preempt a lower priority sound")
	await dispose(value)

func test_settings_apply_and_validate() -> void:
	var value = manager()
	for key in ["master", "music", "sfx"]:
		expect(value.set_setting(key, 31.0, false), "valid volume setting accepted: " + key)
		var bus: int = AudioServer.get_bus_index({"master":"Master", "music":"Music", "sfx":"SFX"}[key])
		expect(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.31), "bus level updates immediately: " + key)
	value.set_setting("music_muted", true, false)
	value.set_setting("sfx_muted", true, false)
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "music and SFX mute independently")
	expect(not value.play_sfx("ui_confirm"), "muted SFX requests do not occupy voices")
	value.set_setting("sfx_muted", false, false)
	value.set_setting("sfx", 0.0, false)
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "zero means actual silence")
	expect(not value.set_setting("music", NAN, false) and not value.set_setting("sfx_muted", 1, false) and not value.set_setting("unknown", 10, false), "non-finite, wrongly typed and unknown values rejected")
	value.set_setting("master", 200.0, false)
	expect(value.settings_snapshot().master == 100.0, "volume clamps at 100 percent")
	await dispose(value)

func test_settings_survive_new_instance() -> void:
	var value = manager()
	var path: String = value.preferences_path
	for pair in [["master", 27.0], ["music", 43.0], ["sfx", 61.0], ["music_muted", true], ["sfx_muted", true]]:
		expect(value.set_setting(pair[0], pair[1]), "persist independent audio preference: " + pair[0])
	var saved: Dictionary = value.settings_snapshot()
	await dispose(value)
	var restored = manager(path)
	expect(restored.settings_snapshot() == saved and restored.last_error.is_empty(), "a new manager loads identical preferences from its isolated file")
	await dispose(restored)

func test_no_asset_loads_during_play() -> void:
	var value = manager()
	var loads: int = value.snapshot().asset_loads
	for index in range(100):
		value.set_music(Audio.MUSIC_IDS[index % Audio.MUSIC_IDS.size()])
		value.play_sfx(Audio.SFX_IDS[index % Audio.SFX_IDS.size()])
		value.advance(0.03)
	value.advance(1.0)
	var started: int = Time.get_ticks_usec()
	for index in range(10000): value.advance(0.016)
	var steady_mean: float = float(Time.get_ticks_usec() - started) / 10000.0
	started = Time.get_ticks_usec()
	for index in range(10000):
		if index % 20 == 0: value.set_music(Audio.MUSIC_IDS[(index / 20) % Audio.MUSIC_IDS.size()])
		value.advance(0.016)
	var transition_mean: float = float(Time.get_ticks_usec() - started) / 10000.0
	print("AUDIO PERFORMANCE advance mean %.3f us steady / %.3f us frequent transitions; engine CPU probe, no universal frame-rate claim" % [steady_mean, transition_mean])
	expect(loads == 45 and value.snapshot().asset_loads == loads and value.get_child_count() == 10, "repeated event/music requests do not reload files or create players")
	await dispose(value)
