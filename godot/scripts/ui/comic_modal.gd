extends Window

const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const RARITY := {"common": Color("ced8e9"), "rare": Color("70b8ff"),
	"epic": Color("c797ff"), "legendary": Color("ffd381"), "galactic": Color("80fff0")}

var _panel: PanelContainer
var _body: VBoxContainer
var _closing := false


func show_confirmation(parent: Node, accept: Callable, cancel: Callable) -> void:
	_build(parent, "Neuen Run starten?")
	_body.add_child(_label("Dein gespeicherter Run wird dadurch überschrieben.", 19))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_body.add_child(buttons)
	var back := _button(buttons, "Abbrechen", cancel)
	_button(buttons, "Neuen Run starten", accept)
	close_requested.connect(_dismiss.bind(cancel))
	_open(Vector2i(555, 210))
	back.grab_focus()


func show_ability(parent: Node, item: Dictionary) -> void:
	_build(parent, str(item.name))
	var icon := TextureRect.new()
	icon.texture = item.get("icon") as Texture2D
	icon.custom_minimum_size = Vector2(0, 54)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if icon.texture != null: _body.add_child(icon)
	else: icon.free()
	var rarity := str(item.get("rarity", "common"))
	var names := {"common": "Gewöhnlich", "rare": "Selten", "epic": "Episch", "legendary": "Legendär", "galactic": "Galaktisch"}
	var info := _label("%s · Stufe %d" % [names.get(rarity, rarity), int(item.level)], 18)
	info.add_theme_color_override("font_color", RARITY.get(rarity, Color.WHITE))
	_body.add_child(info)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	_body.add_child(scroll)
	var descriptions: PackedStringArray = item.get("level_details", PackedStringArray())
	var description := str(item.get("description", ""))
	if not descriptions.is_empty():
		description = descriptions[clampi(int(item.level) - 1, 0, descriptions.size() - 1)]
	var id := str(item.id)
	if id in AbilityCatalog.BINDABLE_IDS:
		description += "\n\nTaste: " + str(item.get("binding_label", AbilityCatalog.key_label(id)))
	var detail := _label(description, 18)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(detail)
	var close := _button(_body, "Schliessen", Callable())
	close_requested.connect(_dismiss.bind(Callable()))
	_open(Vector2i(530, 420))
	close.grab_focus()


func _build(parent: Node, heading: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	borderless = true
	unresizable = true
	transient = true
	exclusive = true
	parent.add_child(self)
	_panel = PanelContainer.new()
	if parent is Control: _panel.theme = parent.theme
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("181537")
	frame.border_color = Color("9570eb")
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(18)
	frame.content_margin_left = 24
	frame.content_margin_right = 24
	frame.content_margin_top = 20
	frame.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", frame)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	_panel.add_child(_body)
	var title := _label(heading, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(title)


func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := AnimatedButton.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 44
	parent.add_child(button)
	button.pressed.connect(_dismiss.bind(action))
	return button


func _open(dimensions: Vector2i) -> void:
	_panel.modulate.a = 0.0
	popup_centered(dimensions)
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.16)


func _dismiss(action: Callable) -> void:
	if _closing: return
	_closing = true
	await create_tween().tween_property(_panel, "modulate:a", 0.0, 0.12).finished
	hide()
	if action.is_valid(): action.call()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_input_as_handled()
		close_requested.emit()
