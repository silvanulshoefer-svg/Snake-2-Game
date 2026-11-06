class_name SnakeAudioSettingsView
extends Control
## A live settings panel; snapshots update controls without rebuilding a drag.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")

signal action_requested(action: String)

var sliders: Dictionary = {}
var mute_buttons: Dictionary = {}
var value_labels: Dictionary = {}
var focus_controls: Array[Control] = []
var _error_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in range(3):
		var key: String = ["master", "music", "sfx"][index]
		var title: String = ["Gesamtlautstärke", "Musiklautstärke", "Soundeffektlautstärke"][index]
		var y: float = index * 96.0
		_label(title, Rect2(0, y, 470, 28), 18, Color("f1f6ff"))
		var amount: Label = _label("", Rect2(570, y, 102, 28), 18, Color("70f3c2"))
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_labels[key] = amount
		var slider := HSlider.new()
		slider.name = "Audio" + key.capitalize() + "Slider"
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.tick_count = 11
		slider.ticks_on_borders = true
		slider.focus_mode = Control.FOCUS_ALL
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slider.tooltip_text = title + " · 0 bis 100 % · Pfeiltasten zum Anpassen"
		add_child(slider)
		slider.position = Vector2(0, y + 35)
		slider.size = Vector2(672 if key == "master" else 466, 38)
		slider.value_changed.connect(_on_volume_changed.bind(key))
		sliders[key] = slider
		focus_controls.append(slider)
		if key != "master":
			var mute := CheckButton.new()
			mute.name = "Audio" + key.capitalize() + "Mute"
			mute.text = "Stumm"
			mute.icon = Comic.navigation_icon("mute")
			mute.add_theme_constant_override("icon_max_width", 24)
			mute.focus_mode = Control.FOCUS_ALL
			mute.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			mute.tooltip_text = ("Musik" if key == "music" else "Soundeffekte") + " unabhängig stummschalten. Die Lautstärke bleibt gespeichert."
			add_child(mute)
			mute.position = Vector2(492, y + 32)
			mute.size = Vector2(180, 44)
			mute.toggled.connect(_on_mute_changed.bind(key))
			mute_buttons[key] = mute
			focus_controls.append(mute)
	_label("Änderungen sind sofort hörbar und werden automatisch gespeichert.", Rect2(0, 294, 672, 24), 13, Color("a2b4cc"))
	_label("0 % ist lautlos. Die Stummschalter behalten deine eingestellten Werte.", Rect2(0, 319, 672, 24), 13, Color("a2b4cc"))
	_error_label = _label("", Rect2(0, 352, 672, 40), 12, Color("ff7785"))
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.clip_text = true
	update_settings({})


func update_settings(data: Dictionary) -> void:
	if not is_node_ready(): return
	for key in sliders:
		var percent: int = clampi(int(data.get(key, 80 if key == "master" else (60 if key == "music" else 85))), 0, 100)
		sliders[key].set_value_no_signal(percent)
		value_labels[key].text = "%d %%" % percent
	for key in mute_buttons:
		mute_buttons[key].set_pressed_no_signal(bool(data.get(key + "_muted", false)))
	_error_label.text = str(data.get("error", ""))
	_error_label.tooltip_text = _error_label.text


func _on_volume_changed(value: float, key: String) -> void:
	var percent: int = roundi(value)
	value_labels[key].text = "%d %%" % percent
	action_requested.emit("audio:%s:%d" % [key, percent])


func _on_mute_changed(value: bool, key: String) -> void:
	action_requested.emit("audio:%s_muted:%s" % [key, "true" if value else "false"])


func _label(text: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label
