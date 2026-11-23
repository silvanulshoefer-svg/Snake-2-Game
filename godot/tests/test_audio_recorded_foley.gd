extends RefCounted

const RoundFixture = preload("res://tests/round_fixture.gd")
const Main = preload("res://scenes/main.tscn")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []

func check(ok: bool, text: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Recorded foley: " + text)

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var app = Main.instantiate()
	var stem: String = "user://tests/recorded_foley_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = stem+".sqlite3"
	app.preferences_path = stem+".cfg"
	app.display_preferences_path = stem+".display.cfg"
	app.audio_preferences_path = stem+".audio.cfg"
	app.run_checkpoint_path = stem+".run.json"
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _tree.process_frame
	await _tree.process_frame
	app.set_process(false)
	app.power_up_manager._definitions.clear()
	app.power_up_manager.register_definition(load("res://resources/powerups/fate_dice.tres"))
	RoundFixture.start(app, 1)
	app.round_manager.advance_time(100)
	app._finish_timed_round()
	check(app.screen=="shop","actual Main enters a real shop")
	check(app.audio_manager.asset_errors.is_empty(),"all recorded audio resources import")
	for id in ["purchase","upgrade"]:
		check(absf(app.audio_manager._sfx_streams[id].get_length()-.68)<.001,"cash register duration for "+id)
	var state: Dictionary = app.power_up_manager.shop_snapshot()
	var action: String = "shop_buy:%d:0"%state.session_id
	app.round_manager.wallet.balance = 0
	app.activate(action)
	check(app.power_up_manager.ability_level("fate_dice")==0,"unaffordable offer is not purchased")
	check(app.audio_manager.snapshot().attempted.get("purchase",0)==0 and app.audio_manager.snapshot().attempted.get("upgrade",0)==0,"unaffordable offer triggers no cash register")
	app.round_manager.wallet.balance = 200
	app.activate(action)
	check(app.power_up_manager.ability_level("fate_dice")==1 and app.audio_manager.snapshot().played.get("purchase",0)==1,"successful actual purchase plays cash register")
	state = app.power_up_manager.shop_snapshot()
	app.activate("shop_buy:%d:0"%state.session_id)
	check(app.power_up_manager.ability_level("fate_dice")==2 and app.audio_manager.snapshot().played.get("upgrade",0)==1,"successful actual upgrade plays cash register")
	app.activate(action)
	check(app.audio_manager.snapshot().attempted.get("purchase",0)==1 and app.audio_manager.snapshot().attempted.get("upgrade",0)==1,"stale callbacks cannot play an additional success sound")
	check(app.audio_manager.snapshot().asset_loads==45 and app.audio_manager.get_child_count()==10,"transactions keep fixed players and cached streams")
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame
	for path in [stem+".sqlite3",stem+".cfg",stem+".display.cfg",stem+".audio.cfg",stem+".run.json"]:
		for suffix in ["","-wal","-shm",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	return {"passed":_passed,"failures":_failures}
