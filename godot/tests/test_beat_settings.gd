extends RefCounted
## Preference migration/preservation and lightweight native graphics controls.
const Preferences = preload("res://scripts/data/preferences_store.gd")
const Menus = preload("res://scripts/ui/snake_menus.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _paths: Array[String] = []
var _actions: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	test_preference_defaults_and_preservation()
	test_invalid_flag_load_is_read_only()
	await test_graphics_control_and_rhythm()
	for path in _paths:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return {"passed": _passed, "failures": _failures}

func check(ok: bool, message: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Beat settings: " + message)

func path() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var value: String = "user://tests/beat_preferences_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	_paths.append(value)
	return value

func test_preference_defaults_and_preservation() -> void:
	var fixture: String = path()
	var store = Preferences.new()
	check(store.load_preferences(fixture) and store.music_sync_effects, "missing files default music accents on")
	check(not FileAccess.file_exists(fixture), "default load never creates or rewrites settings")
	var config := ConfigFile.new()
	config.set_value("appearance", "skin_id", "classic")
	config.set_value("appearance", "background_id", "lagoon")
	config.set_value("appearance", "background_animations", false)
	config.set_value("appearance", "skin_effects", false)
	config.set_value("game", "mode", "roguelike")
	config.set_value("future", "unrelated", "keep")
	config.save(fixture)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(fixture)
	check(store.load_preferences(fixture) and store.music_sync_effects, "legacy valid config defaults only the absent rhythm flag")
	check(FileAccess.get_file_as_bytes(fixture)==before, "legacy loading remains byte-for-byte read-only")
	check(store.save_music_sync_effects(false), "explicit off choice saves successfully")
	var restored = Preferences.new()
	check(restored.load_preferences(fixture) and not restored.music_sync_effects, "off survives new preferences instance")
	check(restored.background_id=="lagoon" and not restored.background_animations and not restored.skin_effects and restored.game_mode=="roguelike", "world, graphics flags and game mode remain unchanged")
	config.load(fixture)
	check(config.get_value("future", "unrelated")=="keep", "future settings remain preserved")
	check(restored.save_selection("arctic","garden") and restored.save_game_mode("classic"), "existing preference APIs remain usable after rhythm change")
	check(store.load_preferences(fixture) and not store.music_sync_effects, "existing design/mode saves retain the rhythm choice")
	check(store.save_music_sync_effects(true) and restored.load_preferences(fixture) and restored.music_sync_effects, "toggle can persist on again")
	check(store.load_preferences(path()) and store.music_sync_effects, "loading another missing file resets prior disabled state")

func test_invalid_flag_load_is_read_only() -> void:
	var fixture: String = path()
	var config := ConfigFile.new()
	config.set_value("appearance", "music_sync_effects", "false")
	config.save(fixture)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(fixture)
	var store = Preferences.new()
	check(not store.load_preferences(fixture) and store.music_sync_effects and not store.error_message.is_empty(), "invalid nonboolean flag safely defaults on and reports invalid selection")
	check(FileAccess.get_file_as_bytes(fixture)==before, "invalid flag load does not overwrite existing file")
	check(store.save_music_sync_effects(false), "an explicit valid user choice repairs only the invalid field")
	check(store.load_preferences(fixture) and not store.music_sync_effects, "repaired boolean loads correctly")

func test_graphics_control_and_rhythm() -> void:
	var menus = Menus.new()
	menus.size=Vector2(736,720)
	_tree.root.add_child(menus)
	await _tree.process_frame
	menus.action_requested.connect(func(action: String) -> void: _actions.append(action))
	menus.show_screen("graphics", {"music_sync_effects":true})
	await _tree.process_frame
	check(menus.action_buttons.has("music_sync_effects"), "graphics page exposes optional music-synchronized effect toggle")
	var button: Button = menus.action_buttons.music_sync_effects
	check(button.text.contains("Ein") and button.tooltip_text.contains("Kollisionen"), "toggle shows current choice and describes purely visual purpose")
	for key in menus.action_buttons:
		check(Rect2(Vector2.ZERO,Vector2(736,720)).encloses(menus.action_buttons[key].get_global_rect()), "graphics control fits logical minimum bounds: "+key)
	button.pressed.emit()
	check(_actions.back()=="music_sync_effects", "toggle emits intention without mutating gameplay/preferences itself")
	menus.show_screen("main", {"music_sync_effects":true,"background_animations":true})
	var count: int = menus.get_child_count()
	menus.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":.8})
	check(menus._rhythm_pulse==1 and menus._rhythm_downbeat==.8, "menu directly receives central beat accents")
	for index in range(500): menus.set_rhythm_state({"active":true,"pulse":float(index%10)/10,"downbeat":.2})
	check(menus.get_child_count()==count, "beat updates do not allocate menu controls or nodes")
	menus.show_screen("main", {"music_sync_effects":false,"background_animations":true})
	menus.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0})
	check(menus._rhythm_pulse==0 and menus._rhythm_downbeat==0, "disabled sync completely removes menu accents")
	menus.show_screen("main", {"music_sync_effects":true,"background_animations":false})
	menus.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0})
	check(menus._rhythm_pulse==0, "existing background-animation-off setting is respected")
	menus.show_screen("shop", {"music_sync_effects":true,"background_animations":true,"shop":{}})
	await _tree.process_frame
	menus.set_rhythm_state({"active":true,"pulse":.7,"downbeat":.4})
	check(is_equal_approx(menus.shop_view._rhythm_pulse,.7) and is_equal_approx(menus.shop_view._rhythm_downbeat,.4), "shop receives same shared rhythm without its own clock")
	var shop_nodes: int = menus.shop_view.get_child_count()
	for index in range(500): menus.set_rhythm_state({"active":true,"pulse":.2,"downbeat":0.0})
	check(menus.shop_view.get_child_count()==shop_nodes, "shop beat accents preserve persistent native cards and buttons")
	menus.set_rhythm_state({"active":false,"pulse":1.0,"downbeat":1.0})
	check(menus.shop_view._rhythm_pulse==0, "inactive audio snapshot removes shop accent")
	menus.queue_free()
	await _tree.process_frame
	await _tree.process_frame
