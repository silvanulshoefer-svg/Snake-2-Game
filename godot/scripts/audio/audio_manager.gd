class_name SnakeAudioManager
extends Node
## Pre-authored assets only. This service never synthesizes or streams downloads.
## Two reusable music voices crossfade; a bounded SFX pool rejects noisy bursts.

signal settings_changed(settings: Dictionary)
signal settings_error(message: String)
const BeatClock = preload("res://scripts/audio/music_beat_clock.gd")

const MUSIC_IDS: Array[String] = ["menu", "shop", "cyber", "jungle", "space", "retro", "volcano", "underwater", "boss10", "boss20"]
const SFX_IDS: Array[String] = ["apple", "apple_gold", "purchase", "upgrade", "shop_open", "reroll", "round_complete", "round_start", "death", "enemy_destroyed", "boss_spawn", "boss_destroyed", "shield", "portal", "sprint", "frost", "slow", "shock", "rewind", "phoenix", "predator", "double", "burrow", "apple_breeder", "fire_tail", "snake_king", "cosmic", "unstoppable", "black_hole", "ui_select", "ui_confirm", "luck", "magnet", "static_field", "time_thief"]
const DEFAULTS := {"master": 80.0, "music": 65.0, "sfx": 80.0, "music_muted": false, "sfx_muted": false}
const FADE_SECONDS: float = 0.85
const MAX_SFX_VOICES: int = 8
const MUSIC_GAIN: float = 0.70
const SFX_GAIN: float = 0.85
const APPLE_INTERVAL: float = 0.22
const MAX_CRUNCH_VOICES: int = 2
const DEATH_FADE_OUT: float = 0.12
const DEATH_HOLD_UNTIL: float = 1.45
const DEATH_DUCK_SECONDS: float = 1.95
const GLOBAL_INTERVAL: float = 0.025
const APPLE_GAIN_DB: float = 3.0
const MENU_GAIN_DB: float = -6.0

var automatic_processing: bool = true
var preferences_path: String = "user://audio.cfg"
var last_error: String = ""
var asset_errors: Array[String] = []
var _settings: Dictionary = DEFAULTS.duplicate()
var _music_streams: Dictionary = {}
var _sfx_streams: Dictionary = {}
var _music_players: Array[AudioStreamPlayer] = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _gains: Array[float] = [0.0, 0.0]
var _fade_from: Array[float] = [0.0, 0.0]
var _fade_to: Array[float] = [0.0, 0.0]
var _fade_elapsed: float = FADE_SECONDS
var _music_id: String = ""
var _configured: bool = false
var _clock: float = 0.0
var _next_by_id: Dictionary = {}
var _next_global: float = 0.0
var _next_apple: float = 0.0
var _last_apple: String = ""
var _played: Dictionary = {}
var _attempted: Dictionary = {}
var _suppressed: int = 0
var _asset_loads: int = 0
var _death_duck_elapsed: float = DEATH_DUCK_SECONDS
var _music_duck_gain: float = 1.0
var _output_latency: float = 0.0
var _rhythm_voice: int = -1
var _rhythm_streams: Array = [null,null]
var _rhythm_progress: Array[bool] = [false,false]
var _rhythm_positions: Array[float] = [-1.0,-1.0]

var _stopped := false


func finish_playback() -> void:
	stop_playback()
	# Stopped voices are released by the mixer on subsequent audio callbacks.
	await get_tree().create_timer(maxf(0.12, AudioServer.get_time_to_next_mix() * 3.0), true, false, true).timeout


func stop_playback() -> void:
	_stopped = true
	set_process(false)
	for voice: AudioStreamPlayer in _music_players + _sfx_players:
		voice.stop()
		voice.stream = null
	_rhythm_streams.fill(null)


func _exit_tree() -> void:
	stop_playback()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func configure(path: String = "user://audio.cfg") -> void:
	if _configured: return
	preferences_path = path
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_master_limiter()
	_load_settings()
	# This driver query may be costly; it is never repeated by the frame clock.
	_output_latency = maxf(0.0,AudioServer.get_output_latency())
	for id in MUSIC_IDS:
		var stream = _load_asset("res://assets/audio/music/" + id + ".ogg")
		if stream is AudioStreamOggVorbis:
			stream.loop = true
			_music_streams[id] = stream
		elif stream != null:
			asset_errors.append("Music must be loopable Vorbis: " + id)
	for id in SFX_IDS:
		var stream = _load_asset("res://assets/audio/sfx/" + id + ".wav")
		if stream != null: _sfx_streams[id] = stream
	for index in range(2):
		var player := AudioStreamPlayer.new()
		player.name = "MusicVoice%d" % index
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		_music_players.append(player)
	for index in range(MAX_SFX_VOICES):
		var player := AudioStreamPlayer.new()
		player.name = "SFXVoice%d" % index
		player.bus = &"SFX"
		add_child(player)
		_sfx_players.append(player)
	_configured = true
	_apply_settings()
	set_process(automatic_processing)

func _process(seconds: float) -> void:
	if automatic_processing: advance(seconds)

func advance(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0: return
	_clock += seconds
	if not _configured: return
	var duck_active: bool = _death_duck_elapsed < DEATH_DUCK_SECONDS
	if duck_active:
		_death_duck_elapsed = minf(DEATH_DUCK_SECONDS, _death_duck_elapsed + seconds)
		if _death_duck_elapsed < DEATH_FADE_OUT:
			_music_duck_gain = lerpf(1.0, 0.015, _death_duck_elapsed / DEATH_FADE_OUT)
		elif _death_duck_elapsed <= DEATH_HOLD_UNTIL:
			_music_duck_gain = 0.015
		else:
			var recovery: float = (_death_duck_elapsed-DEATH_HOLD_UNTIL)/(DEATH_DUCK_SECONDS-DEATH_HOLD_UNTIL)
			_music_duck_gain = lerpf(0.015, 1.0, recovery * recovery * (3.0-2.0*recovery))
	if _fade_elapsed >= FADE_SECONDS:
		if duck_active: _apply_music_gains()
		return
	_fade_elapsed = minf(FADE_SECONDS, _fade_elapsed + seconds)
	var progress: float = _fade_elapsed / FADE_SECONDS
	var smooth: float = progress * progress * (3.0 - 2.0 * progress)
	for index in range(2):
		_gains[index] = lerpf(_fade_from[index], _fade_to[index], smooth)
		if _fade_elapsed >= FADE_SECONDS and _fade_to[index] == 0.0:
			_music_players[index].stop()
			_music_players[index].stream = null
	_apply_music_gains()

func duck_music_for_death() -> void:
	_death_duck_elapsed = 0.0

func reset_music_duck() -> void:
	_death_duck_elapsed = DEATH_DUCK_SECONDS
	_music_duck_gain = 1.0
	_apply_music_gains()

func _apply_music_gains() -> void:
	for index in range(_music_players.size()):
		_music_players[index].volume_db = linear_to_db(maxf(0.0001, _gains[index] * MUSIC_GAIN * _music_duck_gain))

func set_music(id: String) -> void:
	if _stopped: return
	if not _configured or id == _music_id: return
	if not id.is_empty() and not _music_streams.has(id): return
	_music_id = id
	var destination: int = -1
	if not id.is_empty():
		# Reversing an in-progress transition reuses its still-running voice.
		for index in range(2):
			if _music_players[index].playing and _music_players[index].stream == _music_streams[id]:
				destination = index
				break
		if destination < 0:
			# A third rapid request replaces only the quieter tail; never allocate
			# a third music player or leave abandoned transition tweens running.
			destination = 0 if _gains[0] <= _gains[1] else 1
			var player: AudioStreamPlayer = _music_players[destination]
			player.stop()
			player.stream = _music_streams[id]
			player.set_meta("music_id",id)
			_rhythm_streams[destination] = null
			_rhythm_progress[destination] = false
			_rhythm_positions[destination] = -1.0
			_gains[destination] = 0.0
			player.volume_db = -80.0
			player.play()
	for index in range(2):
		_fade_from[index] = _gains[index]
		_fade_to[index] = 1.0 if index == destination else 0.0
	_fade_elapsed = 0.0

func play_sfx(id: String) -> bool:
	if _stopped: return false
	_attempted[id] = int(_attempted.get(id, 0)) + 1
	if not _configured or not _sfx_streams.has(id): return false
	if bool(_settings.sfx_muted) or float(_settings.master) <= 0.0 or float(_settings.sfx) <= 0.0: return false
	var priority: int = _priority(id)
	var apple: bool = id == "apple" or id == "apple_gold"
	var golden_override: bool = id == "apple_gold" and _last_apple == "apple"
	if _clock < float(_next_by_id.get(id, 0.0)) or (apple and _clock < _next_apple and not golden_override) or (not apple and priority < 5 and _clock < _next_global):
		_suppressed += 1
		return false
	var voice: AudioStreamPlayer
	var crunch_voices: int = 0
	for player in _sfx_players:
		if player.playing and String(player.get_meta("cue", "")) in ["apple", "apple_gold"]: crunch_voices += 1
		if id == "death" and player.playing and player.get_meta("cue", "") == "death": voice = player
	if apple and crunch_voices >= MAX_CRUNCH_VOICES:
		_suppressed += 1
		return false
	for player in _sfx_players:
		if voice != null: break
		if not player.playing:
			voice = player
			break
	if voice == null and priority >= 5:
		for player in _sfx_players:
			if int(player.get_meta("priority", 0)) < priority:
				voice = player
				break
	if voice == null:
		_suppressed += 1
		return false
	voice.stop()
	voice.stream = _sfx_streams[id]
	voice.volume_db = linear_to_db(SFX_GAIN) + sound_gain_db(id)
	voice.set_meta("priority", priority)
	voice.set_meta("cue", id)
	voice.play()
	_next_by_id[id] = _clock + _cooldown(id)
	_next_global = _clock + GLOBAL_INTERVAL
	if apple:
		_next_apple = _clock + APPLE_INTERVAL
		_last_apple = id
	_played[id] = int(_played.get(id, 0)) + 1
	return true

static func sound_gain_db(id: String) -> float:
	if id in ["apple","apple_gold"]: return APPLE_GAIN_DB
	if id in ["ui_select","ui_confirm"]: return MENU_GAIN_DB
	return 0.0

func rhythm_snapshot() -> Dictionary:
	if not _configured: return BeatClock.inactive()
	var best: int = -1
	for index in range(_music_players.size()):
		var player: AudioStreamPlayer = _music_players[index]
		if not player.playing or player.stream_paused or _gains[index] <= 0.0001: continue
		if best < 0 or _gains[index] > _gains[best]: best = index
	if best < 0: return BeatClock.inactive()
	# Keep the currently dominant audible voice until the other is clearly
	# stronger. Rapid crossfade reversals cannot alternate clocks every frame.
	if _rhythm_voice >= 0 and _rhythm_voice != best:
		var old: AudioStreamPlayer = _music_players[_rhythm_voice]
		if old.playing and not old.stream_paused and _gains[_rhythm_voice] > 0.0001 and _gains[_rhythm_voice]+0.08 >= _gains[best]:
			best = _rhythm_voice
	_rhythm_voice = best
	var current: AudioStreamPlayer = _music_players[best]
	if _rhythm_streams[best] != current.stream:
		_rhythm_streams[best] = current.stream
		_rhythm_progress[best] = false
		_rhythm_positions[best] = -1.0
	var id: String = String(current.get_meta("music_id",""))
	if id.is_empty(): return BeatClock.inactive()
	var raw: float = current.get_playback_position()
	var duration: float = current.stream.get_length()
	if raw > _output_latency: _rhythm_progress[best] = true
	var audible: float = raw + maxf(0.0,AudioServer.get_time_since_last_mix()) - _output_latency
	if audible < 0.0 and not _rhythm_progress[best]: return BeatClock.inactive()
	var position: float = fposmod(audible,duration)
	var previous: float = _rhythm_positions[best]
	# Audio mix and render queries are not atomic. Discard only tiny backwards
	# jitter, while large seeks and legitimate end-to-start wraps stay immediate.
	if previous >= 0.0 and position < previous and position > previous-0.05:
		position = previous
	_rhythm_positions[best] = position
	return BeatClock.position_snapshot(id,position,duration)

func settings_snapshot() -> Dictionary:
	return _settings.duplicate()

func set_setting(key: String, value: Variant, persist: bool = true) -> bool:
	if not DEFAULTS.has(key): return false
	if key.ends_with("_muted"):
		if typeof(value) != TYPE_BOOL: return false
	else:
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT: return false
		if not is_finite(float(value)): return false
		value = clampf(float(value), 0.0, 100.0)
	if _settings[key] == value: return true
	_settings[key] = value
	_apply_settings()
	var saved: bool = true
	if persist: saved = save_settings()
	settings_changed.emit(settings_snapshot())
	return saved

func save_settings() -> bool:
	var config := ConfigFile.new()
	for key in DEFAULTS: config.set_value("audio", key, _settings[key])
	var parent: String = ProjectSettings.globalize_path(preferences_path).get_base_dir()
	var error: Error = DirAccess.make_dir_recursive_absolute(parent)
	if error == OK: error = config.save(preferences_path)
	last_error = "" if error == OK else "Audioeinstellungen konnten nicht gespeichert werden (%s)." % error_string(error)
	if error != OK: settings_error.emit(last_error)
	return error == OK

func snapshot() -> Dictionary:
	var music_voices: int = 0
	var sfx_voices: int = 0
	for player in _music_players:
		if player.playing: music_voices += 1
	for player in _sfx_players:
		if player.playing: sfx_voices += 1
	return {"music_id": _music_id, "music_voices": music_voices, "sfx_voices": sfx_voices, "pool_size": _sfx_players.size(), "gains": _gains.duplicate(), "music_duck_gain": _music_duck_gain, "played": _played.duplicate(), "attempted": _attempted.duplicate(), "suppressed": _suppressed, "asset_loads": _asset_loads, "music_count": _music_streams.size(), "sfx_count": _sfx_streams.size(), "asset_errors": asset_errors.duplicate(), "settings_error": last_error}

func _load_settings() -> void:
	_settings = DEFAULTS.duplicate()
	if not FileAccess.file_exists(preferences_path): return
	var config := ConfigFile.new()
	if config.load(preferences_path) != OK:
		last_error = "Audioeinstellungen konnten nicht gelesen werden; Standardwerte werden verwendet."
		return
	for key in DEFAULTS:
		var value: Variant = config.get_value("audio", key, DEFAULTS[key])
		if key.ends_with("_muted"):
			if typeof(value) == TYPE_BOOL: _settings[key] = value
		elif (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value)):
			_settings[key] = clampf(float(value), 0.0, 100.0)

func _apply_settings() -> void:
	for pair in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"]]:
		var bus: int = AudioServer.get_bus_index(pair[0])
		if bus < 0: continue
		var level: float = float(_settings[pair[1]]) / 100.0
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, level)))
		var muted: bool = level == 0.0
		if pair[0] == "Music": muted = muted or bool(_settings.music_muted)
		if pair[0] == "SFX": muted = muted or bool(_settings.sfx_muted)
		AudioServer.set_bus_mute(bus, muted)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0: return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")

func _ensure_master_limiter() -> void:
	var master: int = AudioServer.get_bus_index("Master")
	for index in range(AudioServer.get_bus_effect_count(master)):
		if AudioServer.get_bus_effect(master, index) is AudioEffectHardLimiter: return
	var limiter := AudioEffectHardLimiter.new()
	limiter.resource_name = "SnakePeakLimiter"
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(master, limiter)

func _load_asset(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		asset_errors.append("Missing audio asset: " + path)
		return null
	_asset_loads += 1
	var stream = load(path)
	if not stream is AudioStream:
		asset_errors.append("Invalid audio asset: " + path)
		return null
	return stream

func _priority(id: String) -> int:
	if id == "death": return 10
	if id in ["boss_destroyed", "phoenix"]: return 8
	if id in ["round_complete", "round_start", "boss_spawn", "shield", "portal"]: return 6
	if id in ["ui_select", "apple", "fire_tail"]: return 1
	return 5

func _cooldown(id: String) -> float:
	if id == "death": return 0.0 # The controller owns one-shot-per-life deduplication.
	if id in ["apple", "apple_gold"]: return APPLE_INTERVAL
	if id in ["fire_tail", "cosmic", "unstoppable", "black_hole", "static_field"]: return 1.2
	if id == "ui_select": return 0.075
	if id == "enemy_destroyed": return 0.09
	return 0.12
