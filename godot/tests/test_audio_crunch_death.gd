extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
const Main = preload("res://scenes/main.tscn")
const Audio = preload("res://scripts/audio/audio_manager.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Mine = preload("res://scripts/enemies/mine_enemy.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _paths: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	await test_crunches_in_all_modes()
	await test_true_death_in_all_modes()
	await test_shield_and_phoenix_prevent_death()
	await test_shedding_prevents_final_animation()
	await test_duck_and_pool()
	for path in _paths:
		for suffix in ["", "-wal", "-shm", ".bak", ".tmp"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	return {"passed": _passed, "failures": _failures}

func check(ok: bool, text: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Crunch/death: " + text)

func settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func app(mode: String):
	var value = Main.instantiate()
	var stem: String = "user://tests/crunch_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	value.automatic_ticks = false
	value.import_legacy_scores = false
	value.database_path = stem+".sqlite3"
	value.preferences_path = stem+".cfg"
	value.display_preferences_path = stem+".display.cfg"
	value.audio_preferences_path = stem+".audio.cfg"
	value.run_checkpoint_path = stem+".run.json"
	_paths.append_array([value.database_path,value.preferences_path,value.display_preferences_path,value.audio_preferences_path,value.run_checkpoint_path])
	_tree.root.add_child(value)
	value.activate("profile:unlocked")
	await settle()
	value.set_process(false)
	if mode == "classic": value._start_round()
	elif mode == "roguelike": RoundFixture.start(value, 2)
	else:
		value.activate("sandbox:open")
		value.activate("sandbox:round:2")
		value.sandbox.immortal = false
	value.enemy_director.clear()
	check(value.mode == mode and value.screen == "playing", "actual mode starts: " + mode)
	return value

func pose(value, head: Vector2i = Vector2i(10,10)) -> void:
	value.rules.snake.cells.assign([head,head+Vector2i.LEFT,head+Vector2i.LEFT*2])
	value.rules.snake.direction = Vector2i.RIGHT
	value.rules.clear_turns()
	value.rules.food = Vector2i(0,0)
	value.elapsed = 0.0
	value.board_view.reset_visuals(value.rules)
	value.movement_history.reset(value.rules,value.burrow)

func played(value, id: String) -> int:
	return int(value.audio_manager.snapshot().played.get(id,0))

func grant(value, id: String) -> void:
	var definition = value.power_up_manager._definitions[id]
	value.power_up_manager._owned[id] = {"level":1,"charges":definition.charges_after_purchase(1,0),
		"active":false,"effect_remaining":0.0,"cooldown_remaining":0.0,"spent":0}

func test_crunches_in_all_modes() -> void:
	for mode in ["classic","roguelike","sandbox"]:
		var value = await app(mode)
		pose(value)
		value.rules.food = value.rules.snake.head+Vector2i.RIGHT
		value.advance(value.step_seconds())
		check(value.rules.score == 1 and played(value,"apple") == 1, "real head pickup plays normal crunch exactly once: " + mode)
		check(absf(value.audio_manager._sfx_streams.apple.get_length()-.24)<.001, "recorded normal bite is 240ms")
		check(absf(value.audio_manager._sfx_streams.apple_gold.get_length()-.27)<.001, "recorded gold bite is 270ms")
		if mode != "classic":
			value.rules.food = value.rules.snake.head+Vector2i.RIGHT
			value.rules.food_golden = true
			value.advance(value.step_seconds())
			check(value.round_manager.wallet.balance == 6 and played(value,"apple_gold") == 1, "gold credits five and plays its crunch: " + mode)
			value.power_up_manager._owned[Manager.COSMIC] = {"level":1,"charges":-1,"active":true}
			value.rules.food = Vector2i(0,0)
			value.rules.food_golden = false
			var score: int = value.rules.score
			for frame in range(50):
				value._advance_magnet(.01)
				if value.rules.score > score: break
			check(value.rules.score == score+1 and value.round_manager.wallet.balance == 7, "cosmic arrival still collects and credits once: " + mode)
			check(int(value.audio_manager.snapshot().attempted.get("apple",0)) == 2, "cosmic arrival requests same bite cue: " + mode)
		value.queue_free()
		await settle()

func test_true_death_in_all_modes() -> void:
	for mode in ["classic","roguelike","sandbox"]:
		var value = await app(mode)
		pose(value,Vector2i(value.rules.board.columns - 1,10))
		value.advance(value.step_seconds())
		check(value.screen == "dying" and played(value,"death") == 1, "actual wall death plays once: " + mode)
		check(is_equal_approx(value.audio_manager._sfx_streams.death.get_length(),1.62), "death has dramatic 1.62s duration")
		value.audio_manager.advance(.2)
		check(value.audio_manager.snapshot().music_duck_gain < .02, "death fades the background music: " + mode)
		var skip := InputEventKey.new()
		skip.keycode = KEY_SPACE
		skip.pressed = true
		value._input(skip)
		check(value.screen == ("sandbox_death" if mode == "sandbox" else "game_over"), "skip finishes actual death: " + mode)
		value.board_view.skip_death()
		value._open_screen("dying",true)
		value._sync_audio_screen("sandbox_menu")
		check(played(value,"death") == 1 and int(value.audio_manager.snapshot().attempted.death) == 1, "animation/menu re-entry cannot replay same death: " + mode)
		if mode == "classic": value._start_round()
		elif mode == "roguelike": value._start_roguelike_run()
		else: value._start_sandbox_round(2)
		value.enemy_director.clear()
		check(value.audio_manager.snapshot().music_duck_gain == 1.0, "fresh life resets old music duck: " + mode)
		pose(value,Vector2i(value.rules.board.columns - 1,10))
		value.advance(value.step_seconds())
		check(played(value,"death") == 2, "next real death is not suppressed by previous life: " + mode)
		value.queue_free()
		await settle()

func test_shield_and_phoenix_prevent_death() -> void:
	for mode in ["roguelike","sandbox"]:
		var value = await app(mode)
		pose(value)
		grant(value,Manager.SHIELD)
		var mine = Mine.new(31)
		mine.cell = value.rules.snake.head
		mine.next_cell = mine.cell
		mine.phase = "active"
		mine.phase_left = 10.0
		value.enemy_director.enemy = mine
		value.enemy_director.actors.assign([mine])
		check(not value._fail_from_enemy() and played(value,"shield") == 1, "actual enemy contact absorbed by shield: " + mode)
		check(not value.board_view.is_dying() and played(value,"death") == 0 and value.audio_manager.snapshot().music_duck_gain == 1, "shield prevents final animation and sound: " + mode)
		value.enemy_director.clear()
		value.power_up_manager._owned.erase(Manager.SHIELD)
		value.power_up_manager._shield_grace = 0.0
		grant(value,Manager.PHOENIX)
		pose(value,Vector2i(value.rules.board.columns - 1,10))
		value.advance(value.step_seconds())
		check(value.screen == "playing" and played(value,"phoenix") == 1, "actual lethal wall step revives through Phoenix: " + mode)
		check(not value.board_view.is_dying() and played(value,"death") == 0 and value.audio_manager.snapshot().music_duck_gain == 1, "Phoenix prevents final animation and sound: " + mode)
		value.queue_free()
		await settle()

func test_shedding_prevents_final_animation() -> void:
	var value = await app("sandbox")
	value._sandbox_set_level("shedding", 1)
	value._sync_ability_pack()
	value._sandbox_set_length(15)
	var original: int = value.rules.snake.cells.size()
	value._fail_from_enemy()
	check(value.rules.snake.cells.size() < original and value.ability_pack.shedding_grace > 0.0, "an enemy hit sheds real segments")
	check(value.screen == "playing" and not value.board_view.is_dying() and played(value,"death") == 0, "shedding keeps the death transition dormant")
	value.queue_free()
	await settle()


func test_duck_and_pool() -> void:
	var value = await app("classic")
	var manager = value.audio_manager
	manager.advance(1.0)
	var settings: Dictionary = manager.settings_snapshot()
	var nodes: int = manager.get_child_count()
	manager.duck_music_for_death()
	manager.advance(.06)
	check(manager.snapshot().music_duck_gain > .02 and manager.snapshot().music_duck_gain < 1, "music fades rather than cutting abruptly")
	manager.set_music("shop")
	manager.advance(.2)
	check(manager.snapshot().music_duck_gain < .02, "rapid music changes retain death duck")
	manager.advance(1.4)
	check(manager.snapshot().music_duck_gain > .02 and manager.snapshot().music_duck_gain < 1, "music recovers gradually after the dramatic ending")
	manager.advance(1.0)
	check(manager.snapshot().music_duck_gain == 1 and manager.snapshot().music_voices == 1, "music restores with a single settled track")
	check(manager.settings_snapshot() == settings, "temporary duck never changes saved bus volumes or mute settings")
	for step in range(30):
		manager.advance(.04)
		manager.play_sfx("apple")
		manager.play_sfx("apple_gold")
	var crunches: int = 0
	for player in manager._sfx_players:
		if player.playing and player.get_meta("cue","") in ["apple","apple_gold"]: crunches += 1
	check(crunches <= 2 and manager.snapshot().sfx_voices <= 8, "burst has at most two crunches in fixed SFX pool")
	check(manager.get_child_count() == nodes and manager.snapshot().asset_loads == 45, "crunch/death effects never add players or reload streams")
	value.queue_free()
	await settle()
