extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
## Real Main integration; all storage is scoped to fresh test paths.
const Main = preload("res://scenes/main.tscn")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	for method in ["test_all_worlds_modes_and_boss_music", "test_live_settings_pause_and_persistence", "test_shop_success_failure_and_reroll_sounds", "test_effect_signal_and_apple_burst"]:
		await call(method)
	for path in _paths:
		for suffix in ["", "-wal", "-shm", "-journal", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	return {"passed": _passed, "failures": _failures}

func _new(stem: String = ""):
	if stem.is_empty(): stem = "user://tests/audio_main_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".appearance.cfg"
	app.display_preferences_path = stem + ".display.cfg"
	app.audio_preferences_path = stem + ".audio.cfg"
	app.run_checkpoint_path = stem + ".run.json"
	for path in [app.database_path, app.preferences_path, app.display_preferences_path, app.audio_preferences_path, app.run_checkpoint_path]:
		if path not in _paths: _paths.append(path)
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _settle()
	app.set_process(false)
	_expect(app.screen == "main" and app.database_error.is_empty(), "actual Main starts with isolated storage")
	_expect(app.audio_manager.asset_errors.is_empty(), "actual Main loads every music and sound resource")
	return app

func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func _dispose(app) -> void:
	app.queue_free()
	await _settle()

func _expect(ok: bool, detail: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Audio Main: " + detail)

func _attempts(app, id: String) -> int:
	return int(app.audio_manager.snapshot().attempted.get(id, 0))

func test_all_worlds_modes_and_boss_music() -> void:
	var app = await _new()
	_expect(app.audio_manager.snapshot().music_id == "menu", "main menu selects the original title track")
	for world in app.AUDIO_WORLDS:
		app.background_id = world
		app._start_round()
		_expect(app.mode == "classic" and app.screen == "playing" and app.audio_manager.snapshot().music_id == app.AUDIO_WORLDS[world], "each selected world maps to its own classic gameplay music")
		app._main_menu()
	RoundFixture.start(app, 2)
	_expect(app.mode == "roguelike" and app.audio_manager.snapshot().music_id == "underwater", "normal Roguelike uses selected-world music")
	app._main_menu()
	app.activate("sandbox:open")
	app.activate("sandbox:round:10")
	_expect(app.mode == "sandbox" and app.audio_manager.snapshot().music_id == "boss10", "sandbox machine worm automatically selects its own boss track")
	app.activate("skip_boss_intro")
	app.activate("sandbox:open")
	app.activate("sandbox:round:20")
	_expect(app.mode == "sandbox" and app.audio_manager.snapshot().music_id == "boss20", "sandbox Hydra automatically selects its own boss track")
	app.activate("sandbox:exit")
	app._main_menu()
	for number in [10, 20]:
		RoundFixture.start(app, number)
		app.activate("skip_boss_intro")
		app.round_manager.advance_time(100)
		app._finish_timed_round()
		_expect(app.audio_manager.snapshot().music_id == "shop", "boss completion crossfades away from the combat track")
		app.advance(5.0)
		app.audio_manager.advance(1.0)
		_expect(app.audio_manager.snapshot().music_voices <= 1, "boss exit retires its previous music voice")
		app._main_menu()
	app._start_round()
	app.rules.phase = app.RulesScript.Phase.GAME_OVER
	app._open_screen("dying")
	_expect(app.audio_manager.snapshot().music_id == "menu" and _attempts(app, "death") > 0, "death selects menu music and one-shot death cue")
	await _dispose(app)

func test_live_settings_pause_and_persistence() -> void:
	var app = await _new()
	var stem: String = app.audio_preferences_path.trim_suffix(".audio.cfg")
	RoundFixture.start(app, 9)
	app.power_up_manager._owned[Manager.COSMIC] = {"level": 1, "charges": -1, "active": true}
	app.rules.food = Vector2i(0, 0)
	app._try_claim_magnet_food()
	app._on_pause()
	var cells: Array = app.rules.snake.cells.duplicate()
	var turns: Array = app.rules.queued_turns()
	var remaining: float = app.round_manager.remaining_seconds
	var wallet: int = app.round_manager.wallet.balance
	var actor = app.enemy_director.enemy
	var actor_id: int = actor.get_instance_id()
	var phase_left: float = actor.phase_left
	var flight: Dictionary = app.apple_flight.snapshot()
	var music: String = app.audio_manager.snapshot().music_id
	app.activate("audio")
	await _settle()
	_expect(app.screen == "audio" and is_instance_valid(app.menus.audio_view), "actual pause menu opens the live audio panel")
	var slider_id: int = app.menus.audio_view.sliders.music.get_instance_id()
	app.menus.audio_view.sliders.music.value = 37
	app.menus.audio_view.sliders.master.value = 71
	app.menus.audio_view.sliders.sfx.value = 49
	app.menus.audio_view.mute_buttons.music.button_pressed = true
	app.menus.audio_view.mute_buttons.sfx.button_pressed = true
	_expect(app.audio_manager.settings_snapshot().music == 37 and app.audio_manager.settings_snapshot().master == 71 and app.audio_manager.settings_snapshot().sfx == 49, "native control signals immediately update central bus settings")
	_expect(app.menus.audio_view.sliders.music.get_instance_id() == slider_id, "controller echoes never rebuild the dragged slider")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "separate mute switches affect real audio buses immediately")
	app.advance(4.0)
	_expect(app.rules.snake.cells == cells and app.rules.queued_turns() == turns and app.round_manager.remaining_seconds == remaining and app.round_manager.wallet.balance == wallet, "settings do not advance snake, queue, round timer or wallet")
	_expect(app.enemy_director.enemy.get_instance_id() == actor_id and app.enemy_director.enemy.phase_left == phase_left and app.apple_flight.snapshot() == flight, "settings preserve actor identity, movement clock and reserved apple flight")
	_expect(app.audio_manager.snapshot().music_id == music, "in-game settings preserve the current gameplay track")
	app.activate("audio_back")
	_expect(app.screen == "pause" and app.rules.phase == app.rules.Phase.PAUSED, "back from in-game audio remains paused")
	app.activate("resume")
	_expect(app.screen == "playing" and app.rules.phase == app.rules.Phase.RUNNING and app.round_manager.remaining_seconds == remaining, "explicit resume returns to the same live round")
	var expected: Dictionary = app.audio_manager.settings_snapshot()
	await _dispose(app)
	app = await _new(stem)
	_expect(app.audio_manager.settings_snapshot() == expected, "all volumes and both mute states survive a new actual Main instance")
	app.activate("settings")
	app.activate("audio")
	app.activate("audio_back")
	_expect(app.screen == "settings", "main-menu audio returns to appearance settings")
	await _dispose(app)

func test_shop_success_failure_and_reroll_sounds() -> void:
	var app = await _new()
	app.power_up_manager._definitions.clear()
	app.power_up_manager.register_definition(load("res://resources/powerups/fate_dice.tres"))
	RoundFixture.start(app, 1)
	app.round_manager.wallet.balance = 200
	app.round_manager.advance_time(100)
	app._finish_timed_round()
	_expect(app.screen == "shop" and app.audio_manager.snapshot().music_id == "shop" and _attempts(app, "shop_open") == 1, "real round completion enters shop track with transition cue")
	var state: Dictionary = app.power_up_manager.shop_snapshot()
	var session: int = state.session_id
	app._buy_shop_offer(session - 1, 0)
	_expect(_attempts(app, "purchase") == 0, "stale rejected purchase emits no success cue")
	app._buy_shop_offer(session, 0)
	_expect(_attempts(app, "purchase") == 1 and app.power_up_manager.ability_level("fate_dice") == 1, "successful actual purchase emits purchase cue once")
	state = app.power_up_manager.shop_snapshot()
	app._buy_shop_offer(int(state.session_id), 0)
	_expect(_attempts(app, "upgrade") == 1 and app.power_up_manager.ability_level("fate_dice") == 2, "actual next-level purchase emits stronger upgrade cue")
	state = app.power_up_manager.shop_snapshot()
	var before: int = _attempts(app, "reroll")
	app._reroll_shop(int(state.session_id))
	_expect(_attempts(app, "reroll") == before + 1 and app.screen == "shop", "successful reroll emits its cue without leaving shop")
	app._reroll_shop(int(state.session_id))
	_expect(_attempts(app, "reroll") == before + 1, "stale reroll emits no extra cue")
	await _dispose(app)

func test_effect_signal_and_apple_burst() -> void:
	var app = await _new()
	RoundFixture.start(app, 2)
	for kind in app.AUDIO_EFFECTS:
		var sound: String = app.AUDIO_EFFECTS[kind]
		var before: int = _attempts(app, sound)
		app.board_view.play_ability_effect(kind, app.rules.snake.head)
		_expect(_attempts(app, sound) == before + 1, "actual visual effect signal maps to its corresponding audio cue: " + kind)
	var collected: int = app.round_manager.wallet.total_collected
	var balance: int = app.round_manager.wallet.balance
	var played: int = int(app.audio_manager.snapshot().played.get("apple", 0))
	for index in range(15): app._credit_real_apple(1)
	app._credit_real_apple(5)
	_expect(app.round_manager.wallet.balance == balance + 20 and app.round_manager.wallet.total_collected == collected + 16, "apple audio burst cannot alter or duplicate real wallet credits")
	_expect(int(app.audio_manager.snapshot().played.get("apple", 0)) <= played + 1 and app.audio_manager.snapshot().sfx_voices <= 8, "fifteen simultaneous apples are rate limited inside the fixed voice pool")
	_expect(app.audio_manager.snapshot().asset_loads == 45, "effect bursts never reload audio files")
	await _dispose(app)
