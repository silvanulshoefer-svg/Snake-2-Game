extends RefCounted
const Menus = preload("res://scripts/ui/snake_menus.gd")
var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _actions: Array[String] = []

func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	var menu = Menus.new()
	menu.size = Vector2(736, 720)
	_tree.root.add_child(menu)
	await _settle()
	menu.action_requested.connect(func(action: String) -> void: _actions.append(action))
	var data := {"audio": {"master": 78, "music": 43, "sfx": 67, "music_muted": false, "sfx_muted": true}}
	menu.show_screen("audio", data)
	await _settle()
	var panel = menu.audio_view
	_expect(panel.sliders.size() == 3 and panel.mute_buttons.size() == 2, "three volume sliders and two independent mute switches exist")
	_expect(panel.sliders.master.value == 78 and panel.sliders.music.value == 43 and panel.sliders.sfx.value == 67, "initial snapshots show all persisted percentages")
	_expect(panel.mute_buttons.sfx.button_pressed and not panel.mute_buttons.music.button_pressed, "mute state is independent of slider value")
	for key in panel.sliders:
		var slider: HSlider = panel.sliders[key]
		_expect(slider.min_value == 0 and slider.max_value == 100 and slider.step == 1, "volume control range is zero to one hundred")
		_expect(Rect2(Vector2.ZERO, Vector2(736, 720)).encloses(slider.get_global_rect()), "sliders fit logical minimum menu bounds")
	panel.sliders.music.value = 31
	_expect(_actions.back() == "audio:music:31" and panel.value_labels.music.text == "31 %", "volume changes immediately emit precise action and update visible percentage")
	panel.mute_buttons.music.button_pressed = true
	_expect(_actions.back() == "audio:music_muted:true", "music mute emits explicit boolean intention")
	panel.mute_buttons.sfx.button_pressed = false
	_expect(_actions.back() == "audio:sfx_muted:false", "effects mute emits independently")
	var old_id: int = panel.sliders.music.get_instance_id()
	var old_count: int = panel.get_child_count()
	var old_actions: int = _actions.size()
	data.audio.music = 31
	data.audio.music_muted = true
	data.audio.sfx_muted = false
	menu.show_screen("audio", data)
	_expect(menu.audio_view == panel and panel.sliders.music.get_instance_id() == old_id and panel.get_child_count() == old_count, "controller echoes preserve slider drag node and fixed control count")
	_expect(_actions.size() == old_actions, "snapshot updates emit no duplicate audio actions")
	_expect(panel.sliders.music.focus_next != NodePath() and panel.sliders.music.focus_neighbor_top != NodePath(), "sliders participate in keyboard focus order")
	menu.action_buttons.audio_back.pressed.emit()
	_expect(_actions.back() == "audio_back", "back emits distinct audio origin return action")
	menu.show_screen("settings", {})
	await _settle()
	_expect(menu.action_buttons.has("audio") and menu.action_buttons.has("graphics") and menu.action_buttons.has("skins"), "audio entry preserves existing appearance and display routes")
	menu.show_screen("pause", {})
	await _settle()
	_expect(menu.action_buttons.has("audio") and menu.action_buttons.has("resume") and menu.action_buttons.has("main"), "pause exposes audio without removing existing run actions")
	for key in menu.action_buttons:
		_expect(Rect2(Vector2.ZERO, Vector2(736, 720)).encloses(menu.action_buttons[key].get_global_rect()), "pause controls remain inside logical menu")
	menu.queue_free()
	await _settle()
	return {"passed": _passed, "failures": _failures}

func _settle() -> void:
	await _tree.process_frame
	await _tree.process_frame

func _expect(ok: bool, text: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Audio UI: " + text)
