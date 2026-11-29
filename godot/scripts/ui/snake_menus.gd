class_name SnakeMenus
extends Control
## Native Godot menus and skin gallery. Emits intentions, never game rules.

signal action_requested(action: String)
signal ui_sound_requested(sound_id: String)
signal name_changed(value: String)
signal snake_color_changed(color: Color)
signal snake_color_committed

const NAVY := Color("080a0d")
const INK := Color("080a0d")
const PANEL := Color("171b20")
const BORDER := Color("090c10")
const TEXT := Color("fff3dc")
const MUTED := Color("b9c2c2")
const MINT := Color("ffd451")
const CYAN := Color("58d9ed")
const CORAL := Color("ff735f")
const VIOLET := Color("c78cff")
const WINDOW_SIZE := Vector2(736, 720)
const Design = preload("res://scripts/ui/arcade_theme.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const EffectLayer = preload("res://scripts/ui/comic_ui_effect_layer.gd")
const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Preview = preload("res://scripts/ui/appearance_preview.gd")
const SnakeArt = preload("res://scripts/presentation/snake_art.gd")
const ModularArt = preload("res://scripts/presentation/modular_snake_art.gd")
const AppleIcon = preload("res://scripts/ui/apple_counter_icon.gd")
const ShopView = preload("res://scripts/ui/power_up_shop_view.gd")
const AbilityStatus = preload("res://scripts/ui/ability_status_view.gd")
const SandboxView = preload("res://scripts/ui/sandbox_menu_view.gd")
const AudioSettingsView = preload("res://scripts/ui/audio_settings_view.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const EnvironmentArt = preload("res://scripts/presentation/world_environment.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const MENU_BACKGROUND_FILES := {
	"main": "01_hauptmenue.png", "highscores": "01_hauptmenue.png",
	"achievements": "01_hauptmenue.png",
	"characters": "01_hauptmenue.png",
	"profiles": "01_hauptmenue.png",
	"settings": "02_einstellungen.png", "ability_keys": "02_einstellungen.png",
	"graphics": "02_einstellungen.png", "audio": "02_einstellungen.png",
	"run_difficulty": "03_spielmodus_auswahl.png",
	"modes": "03_spielmodus_auswahl.png", "sandbox_menu": "03_spielmodus_auswahl.png",
	"skins": "04_skin_auswahl.png", "shop": "05_shop.png", "round_complete": "05_shop.png",
	"pause": "06_pause.png", "game_over": "07_game_over.png", "sandbox_death": "07_game_over.png",
	"sandbox_complete": "07_game_over.png", "victory": "07_game_over.png", "boss_intro": "01_hauptmenue.png",
}
static var _menu_background_cache: Dictionary = {}

var action_buttons: Dictionary = {}
var name_input: LineEdit
var _content: Control
var _focus_controls: Array[Control] = []
var _screen: String = "main"
var _data: Dictionary = {}
var _font: SystemFont
var _bold_font: SystemFont
var _hero_style: StyleBoxFlat
var _time: float = 0.0
var _time_thief_pulse: float = 0.0
var _updating_name: bool = false
var _score_label: Label
var _score_tween: Tween
var _animations_paused: bool = false
var _rhythm_pulse: float = 0.0
var _rhythm_downbeat: float = 0.0
var color_picker: ColorPickerButton
var _color_label: Label
var _custom_color_text: Label
var _preview_controls: Array[Control] = []
var _color_swatches: Dictionary = {}
var _updating_color: bool = false
var _color_pending: bool = false
var _hero_mesh: ArrayMesh
var _modular_hero: RefCounted
var _event_hud_label: Label
var _round_hud_labels: Dictionary = {}
var _boss_progress: ProgressBar
var _boss_survival_caption: Label
var _boss_phase_label: Label
var _boss_intro_bar: ProgressBar
var _boss_phase_tween: Tween
var _boss_phase_number: int = 0
var _canvas_rect := Rect2(Vector2.ZERO, WINDOW_SIZE)
var _board_rect := Rect2(32, 100, 672, 560)
var _hud_root: Control
var _hud_brand: Control
var _hud_metrics: Array[Control] = []
var _footer_label: Label
var _hud_backings: Array[Rect2] = []
var _transition_tween: Tween
var _overlay_nodes: Array[Control] = []
var shop_view: Control
var ability_hud: Control
var sandbox_view: Control
var audio_view: Control
var _feedback: Control
var _achievement_queue: Array[Dictionary] = []
var _achievement_toast: Panel
var _achievement_toast_tween: Tween
var _portrait_tween: Tween
var _character_detail: Callable
var _character_cards: Dictionary = {}
var _character_selection_label: Label
var _character_error: Label
var _key_capture_id: String = ""
var _keybind_status: Label
var score_feedback: float = 0.0:
	set(value):
		score_feedback = value
		_apply_score_feedback()


func _ready() -> void:
	_build_theme()
	_content = Control.new()
	_content.name = "ScreenContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feedback = EffectLayer.new()
	_feedback.name = "ComicUiFeedback"
	_feedback.z_index = 100
	add_child(_feedback)
	_hero_style = _style(Color("122334"), 18, BORDER)
	show_screen(_screen, _data)


func show_screen(screen: String, data: Dictionary) -> void:
	var previous_screen: String = _screen
	var previous_focus: String = ""
	if is_node_ready() and previous_screen == screen:
		if color_picker != null and is_instance_valid(color_picker) and color_picker.has_focus():
			previous_focus = "color_picker"
		for identifier in action_buttons:
			if action_buttons[identifier].has_focus():
				previous_focus = identifier
				break
	_screen = screen
	_data = data.duplicate(true)
	_key_capture_id = ""
	if _feedback != null:
		_feedback.animations_enabled = bool(_data.get("background_animations", true)) and not _animations_paused
		if previous_screen != screen:
			_feedback.clear()
	if not bool(_data.get("music_sync_effects", true)) or not bool(_data.get("background_animations", true)):
		_rhythm_pulse = 0.0
		_rhythm_downbeat = 0.0
	if not is_node_ready():
		return
	# Sandbox values change frequently. Preserve native fields, tab, scroll and
	# focus while updating the detached snapshot instead of rebuilding the panel.
	if screen == "sandbox_menu" and previous_screen == screen and is_instance_valid(sandbox_view):
		update_sandbox_context(data)
		return
	if screen == "audio" and previous_screen == screen and is_instance_valid(audio_view):
		update_audio_context(data)
		return
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_content.modulate = Color.WHITE
	_content.position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_IGNORE if screen in ["playing", "dying"] else Control.MOUSE_FILTER_STOP
	_score_label = null
	_round_hud_labels.clear()
	_event_hud_label = null
	if _boss_phase_tween != null and _boss_phase_tween.is_valid():
		_boss_phase_tween.kill()
	_boss_phase_tween = null
	_boss_progress = null
	_boss_survival_caption = null
	_boss_phase_label = null
	_boss_intro_bar = null
	_boss_phase_number = 0
	_hud_root = null
	_hud_brand = null
	_hud_metrics.clear()
	_hud_backings.clear()
	_footer_label = null
	_character_detail = Callable()
	_character_cards.clear()
	_character_selection_label = null
	_character_error = null
	_overlay_nodes.clear()
	shop_view = null
	ability_hud = null
	sandbox_view = null
	audio_view = null
	color_picker = null
	_color_label = null
	_custom_color_text = null
	_preview_controls.clear()
	_color_swatches.clear()
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	action_buttons.clear()
	_focus_controls.clear()
	name_input = null
	match screen:
		"main":
			_build_brand()
			_main_menu()
		"achievements":
			_build_brand()
			_achievements_menu()
		"characters":
			_build_brand()
			_characters_menu()
		"profiles":
			_build_brand()
			_profiles_menu()
		"playing", "dying":
			_hud()
		"boss_intro":
			_hud()
			_boss_intro_menu()
		"boss_finish", "final_boss_finish":
			_hud()
		"pause":
			_hud()
			_pause_menu()
		"game_over":
			_hud()
			if _is_roguelike():
				_roguelike_game_over_menu()
			else:
				_game_over_menu()
		"round_complete":
			_hud()
			_round_complete_menu()
		"shop":
			_shop_menu()
		"event_selection":
			_event_selection_menu()
		"run_difficulty":
			_run_difficulty_menu()
		"victory":
			_hud()
			_victory_menu()
		"highscores":
			_build_brand()
			_highscores_menu()
		"settings":
			_build_brand()
			_settings_menu()
		"ability_keys":
			_build_brand()
			_ability_keys_menu()
		"graphics":
			_build_brand()
			_graphics_menu()
		"audio":
			_build_brand()
			_audio_menu()
		"skins":
			_build_brand()
			_skins_menu()
		"modes":
			_build_brand()
			_modes_menu()
		"sandbox_menu":
			_sandbox_menu()
		"sandbox_death", "sandbox_complete":
			_hud()
			_sandbox_result_menu(screen == "sandbox_complete")
	if screen in ["event_selection", "boss_intro", "pause", "game_over", "round_complete", "victory", "sandbox_death", "sandbox_complete"]:
		for child in _content.get_children():
			if child is Control and child != _hud_root:
				child.set_meta("menu_base_position", child.position)
				_overlay_nodes.append(child)
	_database_warning()
	_footer()
	if screen != "sandbox_menu": _wire_focus()
	if screen == "skins" and str(_data.get("skin_page", "gallery")) == "gallery":
		_wire_skin_focus()
	var initial: String = "play"
	match screen:
		"boss_intro":
			initial = "skip_boss_intro"
		"pause":
			initial = "resume"
		"game_over":
			initial = "restart" if _is_roguelike() or bool(_data.get("saved", false)) else "name"
		"round_complete":
			initial = "next_round"
		"shop":
			initial = "next_round"
		"victory":
			initial = "restart"
		"highscores":
			initial = "main"
		"characters":
			initial = "character_card:" + str(_data.get("selected_character_id", "classic"))
		"profiles":
			initial = "profile:" + str(_data.get("active_profile", "progress"))
		"settings":
			initial = str(_data.get("difficulty", "normal"))
		"ability_keys":
			initial = "bind_select:" + str(AbilityCatalog.BINDABLE_IDS[0])
		"graphics":
			initial = "display_mode:" + str(_data.get("display_mode", "windowed"))
		"audio":
			initial = "audio_master"
		"skins":
			match str(_data.get("skin_page", "gallery")):
				"worlds": initial = "background:" + str(_data.get("background_id", "classic"))
				"color": initial = "skins:color"
				_: initial = "skin:" + str(_data.get("skin_id", "classic"))
		"modes":
			initial = "mode:" + _selected_mode()
		"run_difficulty":
			initial = "run:" + str(_data.get("pending_run_difficulty", "normal"))
		"event_selection":
			initial = "event:0" if _data.get("difficulty") == "extreme" else "event:-1"
		"sandbox_menu":
			initial = "sandbox:resume" if bool(_data.get("sandbox", {}).get("can_resume", false)) else "sandbox:round:1"
		"sandbox_death", "sandbox_complete":
			initial = "sandbox:restart"
	if not previous_focus.is_empty() and action_buttons.has(previous_focus) and not action_buttons[previous_focus].disabled:
		initial = previous_focus
	elif previous_focus == "color_picker":
		initial = previous_focus
	call_deferred("_focus_default", initial, screen)
	_apply_viewport_layout()
	if previous_screen != screen:
		_animate_screen_entry()
		_play_screen_feedback(screen)
	queue_redraw()


func _play_screen_feedback(screen: String) -> void:
	if not is_instance_valid(_feedback):
		return
	var effect := ""
	match screen:
		"boss_intro":
			effect = "boss_warning"
		"round_complete", "victory":
			effect = "completion"
		"game_over", "sandbox_death":
			effect = "game_over"
	if not effect.is_empty():
		var center := _canvas_rect.get_center()
		if screen == "victory":
			var spread := minf(_canvas_rect.size.x * 0.39, 380.0)
			for side in [-1.0, 1.0]:
				_feedback.play(effect, center + Vector2(spread * side, -84), Vector2(184, 184))
			return
		if screen == "game_over" and not _data.get("run_statistics", {}).is_empty():
			_feedback.play(effect, center - Vector2(380, 0), Vector2(140, 140))
		else:
			_feedback.play(effect, center, Vector2(260, 260))


func _process(delta: float) -> void:
	if _screen in ["main", "victory"] and not _animations_paused:
		_time += minf(delta, 0.1)
		if _time_thief_pulse > 0:
			_time_thief_pulse = maxf(0, _time_thief_pulse-delta)
			if _round_hud_labels.has("time"): _round_hud_labels.time.modulate = Color("ffd36b") if _time_thief_pulse > 0 else Color.WHITE
		queue_redraw()


func set_rhythm_state(state: Dictionary) -> void:
	# Root passes the same playback-derived snapshot used by every world effect.
	# No separate beat clock, tween, control rebuild or new nodes are required.
	var enabled: bool = bool(_data.get("music_sync_effects", true)) and bool(_data.get("background_animations", true)) and bool(state.get("active", false))
	_rhythm_pulse = clampf(float(state.get("pulse", 0.0)), 0.0, 1.0) if enabled else 0.0
	_rhythm_downbeat = clampf(float(state.get("downbeat", 0.0)), 0.0, 1.0) if enabled else 0.0
	if _screen == "shop" and is_instance_valid(shop_view):
		shop_view.set_rhythm_state(state, enabled)
	elif _screen in ["main", "highscores", "settings", "ability_keys", "graphics", "audio", "skins", "modes"]:
		queue_redraw()


func _draw() -> void:
	if _screen == "run_difficulty":
		draw_rect(_canvas_rect, Color("101122"))
	if _screen in MENU_BACKGROUND_FILES or _screen == "event_selection":
		_draw_menu_backdrop()
	if _screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "dying", "pause", "game_over", "round_complete", "victory", "sandbox_death", "sandbox_complete"]:
		# Detailed environments may extend behind the HUD, but these quiet
		# backings stay outside the unchanged local gameplay rectangle.
		for rect in _hud_backings:
			draw_style_box(Comic.stylebox("ui/hud/metric_panel.png"), rect)
	if _screen == "main" and _hero_style != null:
		_draw_hero_card()
		_draw_hero_snake()
	if _screen == "victory":
		_draw_victory_celebration()
	_draw_brand_icon()


func _build_theme() -> void:
	_font = Design.font()
	_bold_font = Design.font(true)
	theme = Design.create()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _animate_screen_entry() -> void:
	# UI transitions remain usable while the gameplay itself is paused.
	if _screen in ["playing", "dying"]:
		return
	_content.modulate.a = 0.0
	_transition_tween = create_tween().set_parallel(true)
	_transition_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_property(_content, "modulate:a", 1.0, 0.18)
	if _screen not in ["game_over", "sandbox_death", "victory"] or not bool(_data.get("background_animations", true)): return
	for item in _overlay_nodes:
		var stat_piece := item is TextureRect or (item is Panel and item.size.y < 110.0)
		if not (item is Label or item is VBoxContainer or stat_piece): continue
		var title: bool = item is Label and item.get_theme_font_size("font_size") >= 30
		var base: Vector2 = item.get_meta("menu_base_position", item.position)
		var delay := 0.025 if title else (0.21 if item is VBoxContainer else clampf(base.y / 3000.0 + base.x / 12000.0, 0.04, 0.21))
		item.pivot_offset = item.size * 0.5
		item.modulate.a = 0.
		_transition_tween.tween_property(item, "modulate:a", 1., 0.18).set_delay(delay)
		if item is VBoxContainer:
			item.scale = Vector2(0.97, 0.96)
			_transition_tween.tween_property(item, "scale", Vector2.ONE, 0.22).set_delay(delay).set_trans(Tween.TRANS_BACK)
		if title:
			item.scale = Vector2(1.12,0.86)
			_transition_tween.tween_property(item,"scale",Vector2.ONE,0.26).set_delay(delay).set_trans(Tween.TRANS_BACK)


func _draw_menu_backdrop() -> void:
	var filename: String = str(MENU_BACKGROUND_FILES.get(_screen, "01_hauptmenue.png"))
	var path: String = "res://assets/backgrounds/comic13/02_menues/" + filename
	var texture: Texture2D = _menu_background_cache.get(path)
	if texture == null and ResourceLoader.exists(path):
		texture = load(path) as Texture2D
		if texture != null:
			_menu_background_cache[path] = texture
	if texture != null:
		draw_texture_rect(texture, EnvironmentArt.texture_destination(_canvas_rect, texture.get_size()), false)


func _draw_hero_card() -> void:
	draw_style_box(Comic.stylebox("ui/panels/glass.png"), Rect2(32, 112, 672, 244))
	for index in range(12):
		var x: float = 390.0 + index * 25.0
		draw_line(Vector2(x, 124), Vector2(x - 65.0, 344), Color(0.4, 0.9, 0.82, 0.028), 1.0, true)
	draw_arc(Vector2(563, 226), 93, 0.1, 5.8, 56, Color(0.45, 0.95, 0.81, 0.11), 1.0, true)
	draw_arc(Vector2(563, 226), 108, 3.0, 5.3, 28, Color(0.55, 0.68, 1.0, 0.15), 2.0, true)


func _style(color: Color, radius: int = 5, border: Color = BORDER, border_width: int = 2) -> StyleBoxFlat:
	return Design.box(color, radius, border, border_width)


func _panel(rect: Rect2, color: Color = PANEL) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Comic.stylebox("ui/panels/base.png"))
	_content.add_child(panel)
	_place(panel, rect)
	return panel


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _label(parent: Node, text: String, rect: Rect2, font_size: int = 16,
		color: Color = TEXT, bold: bool = false, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", _bold_font)
	parent.add_child(label)
	_place(label, rect)
	return label


func _icon(parent: Node, identifier: String, rect: Rect2) -> TextureRect:
	var result := TextureRect.new()
	result.name = identifier.capitalize() + "Icon"
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	result.texture = Comic.navigation_icon(identifier)
	parent.add_child(result)
	_place(result, rect)
	return result


func _wrapped(text: String, rect: Rect2, color: Color = MUTED, font_size: int = 13) -> Label:
	var label: Label = _label(_content, text, rect, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_maximum_size.x = rect.size.x
	label.add_theme_constant_override("line_spacing", 0)
	label.max_lines_visible = 2
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# Setting wrapping changes Label's minimum width; restore the intended bounds.
	_place(label, rect)
	return label


func _vbox(rect: Rect2, separation: int = 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", separation)
	_content.add_child(box)
	_place(box, rect)
	return box


func _button(parent: Node, identifier: String, text: String, height: float = 52,
		primary: bool = false, disabled: bool = false) -> Button:
	var button: Button = AnimatedButton.new()
	button.name = identifier
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.clip_text = true
	var icon_name := Comic.navigation_for_action(identifier)
	if not icon_name.is_empty():
		button.icon = Comic.navigation_icon(icon_name)
		button.add_theme_constant_override("icon_max_width", 28)
	if primary:
		for item in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			button.add_theme_color_override(item, Design.TEXT)
		button.add_theme_stylebox_override("normal",
			Comic.button_style("selected", height <= 48.0))
	parent.add_child(button)
	action_buttons[identifier] = button
	button.pressed.connect(func() -> void: action_requested.emit(identifier))
	button.focus_entered.connect(func() -> void: ui_sound_requested.emit("ui_select"))
	button.mouse_entered.connect(func() -> void: ui_sound_requested.emit("ui_select"))
	if not disabled:
		_focus_controls.append(button)
	return button


func _build_brand() -> void:
	_label(_content, "SNAKE", Rect2(78, 24, 96, 36), 22, TEXT, true)
	_label(_content, "ARCADE", Rect2(171, 32, 100, 25), 11, MINT, true)
	_label(_content, "ROBIN & SILVAN", Rect2(490, 32, 214, 25), 11, MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_brand_icon() -> void:
	if _screen not in ["main", "settings", "ability_keys", "graphics", "audio", "skins", "highscores", "modes"]:
		return
	var texture := Comic.navigation_icon("classic")
	if texture != null:
		draw_texture_rect(texture, Rect2(32, 27, 34, 34), false)


func _main_menu() -> void:
	var selected: String = _selected_mode()
	var mode_label: Label = _label(_content, "SPIELMODUS: " + _mode_label(selected).to_upper(),
		Rect2(60, 133, 470, 20), 11, CYAN, true)
	mode_label.name = "SelectedModeLabel"
	_label(_content, "SNAKE", Rect2(55, 157, 300, 86), 64, TEXT, true)
	var version_panel: Panel = _panel(Rect2(299, 204, 52, 27), Color("1c443f"))
	version_panel.add_theme_stylebox_override("panel", _style(Color("1c443f"), 8, Color("1c443f"), 0))
	_label(_content, "2.0", Rect2(299, 204, 52, 27), 16, MINT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_wrapped("20 Runden überleben. Äpfel sammeln. Durchhalten." if selected == "roguelike"
		else "Ein Apfel. Ein Punkt. Dein nächster Rekord.", Rect2(60, 265, 300, 54), MUTED, 16)
	var hint: Label = _label(_content, "SPIELMODUS ÄNDERN · HIER KLICKEN  →",
		Rect2(60, 325, 430, 20), 11, MUTED, true)
	hint.name = "ModeSelectionHint"
	_label(_content, "TEMPO", Rect2(34, 370, 50, 24), 11, MUTED, true)
	_label(_content, _difficulty_label(), Rect2(90, 370, 120, 24), 13, MINT)
	_label(_content, "DEIN REKORD  " + _record_text(), Rect2(470, 370, 232, 24), 13, CYAN, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var actions: VBoxContainer = _vbox(Rect2(32, 406, 672, 184))
	var checkpoint_round: int = int(_data.get("checkpoint_round",0))
	if selected == "roguelike" and checkpoint_round > 0:
		_button(_content, "continue_run", "Run fortsetzen – Runde %d" % checkpoint_round, 42, true)
		_place(action_buttons["continue_run"], Rect2(32,354,672,42))
		# Leave the existing tempo/record labels readable above the actions.
		for child in _content.get_children():
			if child is Label and child.position.y == 370: child.visible = false
	_button(actions, "play", "Neuer Run" if selected == "roguelike" and checkpoint_round > 0 else "Spielen", 56, true)
	var checkpoint_error: String = str(_data.get("checkpoint_error",""))
	if not checkpoint_error.is_empty(): _wrapped(checkpoint_error, Rect2(32,650,672,25), Color("ff9b8d"),11)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 16)
	actions.add_child(pair)
	var shortcuts := [["scores", "Highscores"], ["skins", "Skins"], ["achievements", "Achievements"],
		["settings", "Einstellungen"]]
	if bool(_data.get("can_access_sandbox", false)): shortcuts.append(["sandbox:open", "Sandbox"])
	for item in shortcuts:
		var shortcut := _button(pair, item[0], item[1])
		shortcut.add_theme_font_size_override("font_size", 13)
		shortcut.add_theme_constant_override("icon_max_width", 22)
	# The full existing hero remains visible behind an empty native button.
	# Insert it here so keyboard traversal keeps the familiar menu order.
	var banner: Button = _button(_content, "modes", "", 244)
	_place(banner, Rect2(32, 112, 672, 244))
	banner.tooltip_text = "Spielmodus auswählen · Aktuell: " + _mode_label(selected)
	banner.add_theme_stylebox_override("normal", _style(Color.TRANSPARENT, 18, Color.TRANSPARENT, 0))
	banner.add_theme_stylebox_override("hover", _style(Color(0.18, 0.50, 0.56, 0.08), 18, CYAN))
	banner.add_theme_stylebox_override("pressed", _style(Color(0.24, 0.70, 0.62, 0.12), 18, MINT))
	var banner_focus: StyleBoxFlat = _style(Color.TRANSPARENT, 18, MINT, 2)
	banner_focus.draw_center = false
	banner.add_theme_stylebox_override("focus", banner_focus)
	var last_row := HBoxContainer.new()
	last_row.add_theme_constant_override("separation", 16)
	actions.add_child(last_row)
	_button(last_row, "characters", "Charaktere")
	var profile_button := _button(last_row, "profiles", "Alles freigeschaltet" if _data.get("active_profile") == "unlocked" else "Mein Fortschritt")
	profile_button.tooltip_text = "Aktives Profil · Profile wechseln"
	_button(last_row, "quit", "Beenden")


func _selected_mode() -> String:
	return "roguelike" if str(_data.get("selected_mode", "classic")) == "roguelike" else "classic"


func _profiles_menu() -> void:
	var current: String = str(_data.get("active_profile", "progress"))
	_label(_content, "Spielprofile", Rect2(36, 108, 664, 58), 42, TEXT, true)
	for index in range(2):
		var progress: bool = index == 0
		var id: String = "progress" if progress else "unlocked"
		var x := 36.0 + index * 338.0
		_panel(Rect2(x, 190, 324, 302))
		_label(_content, "MEIN FORTSCHRITT" if progress else "ALLES FREIGESCHALTET",
			Rect2(x + 24, 210, 276, 39), 20, MINT if current == id else TEXT, true)
		_label(_content, "Normaler Spielfortschritt" if progress else "Freies Spielen und Testen",
			Rect2(x + 24, 253, 276, 26), 15, MUTED)
		var achievement_count: int = int(_data.get("achievement_count", 41))
		var character_count: int = int(_data.get("character_count", 13))
		_label(_content, "Achievements   %d / %d" % [int(_data.get("profile_achievements", 0)) if progress else achievement_count, achievement_count],
			Rect2(x + 24, 298, 276, 24), 16, TEXT, true)
		_label(_content, "Charaktere   %d / %d" % [int(_data.get("profile_characters", 1)) if progress else character_count, character_count],
			Rect2(x + 24, 335, 276, 24), 16, TEXT, true)
		_label(_content, "Classic · Roguelike" if progress else "Classic · Roguelike · Sandbox",
			Rect2(x + 24, 382, 276, 26), 15, CYAN)
		var button := _button(_content, "profile:" + id, "Aktives Profil" if current == id else "Profil wählen", 46, current == id)
		_place(button, Rect2(x + 24, 422, 276, 46))
	var actions := _vbox(Rect2(36, 546, 662, 98), 6)
	if current == "progress": _button(actions, "reset_progress", "Fortschritt zurücksetzen", 44)
	_button(actions, "main", "Zurück zum Hauptmenü", 44)
	var error := str(_data.get("profile_error", ""))
	if not error.is_empty(): _wrapped(error, Rect2(38, 503, 660, 40), CORAL, 13)


func _characters_menu() -> void:
	_character_cards.clear()
	_panel(Rect2(24, 92, 688, 556))
	_label(_content, "Charaktere", Rect2(47, 108, 340, 57), 38, TEXT, true)
	_character_selection_label = _label(_content, "", Rect2(407, 125, 277, 26), 15, MINT, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var scroll := ScrollContainer.new()
	scroll.name = "CharacterList"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	_place(scroll, Rect2(47, 172, 280, 405))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	_panel(Rect2(345, 172, 342, 407))
	var preview = Preview.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(preview)
	_place(preview, Rect2(362, 190, 306, 104))
	var portrait := TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_content.add_child(portrait)
	_place(portrait, Rect2(362, 190, 306, 104))
	var title := _label(_content, "", Rect2(362, 305, 306, 36), 22, TEXT, true)
	var description := _wrapped("", Rect2(362, 349, 306, 99), TEXT, 15)
	var requirement := _wrapped("", Rect2(362, 449, 306, 52), CYAN, 13)
	description.max_lines_visible = 5
	requirement.max_lines_visible = 3
	_character_error = _wrapped("", Rect2(362, 555, 306, 21), CORAL, 11)
	var select := _button(_content, "select_character", "Auswählen", 40)
	_place(select, Rect2(362, 507, 306, 42))
	var viewed := {"id": ""}
	select.pressed.connect(func() -> void:
		action_requested.emit("character:" + str(viewed.id))
		if select.disabled and _character_cards.has(viewed.id):
			var card: Button = _character_cards[viewed.id].button
			var restore_focus := func() -> void:
				if is_instance_valid(card) and card.is_inside_tree(): card.grab_focus()
			restore_focus.call_deferred())
	_character_detail = func(entry: Dictionary) -> void:
		if viewed.id != entry.id and bool(_data.get("background_animations", true)):
			if _portrait_tween != null: _portrait_tween.kill()
			portrait.pivot_offset = portrait.size * 0.5
			portrait.scale = Vector2.ONE * 0.94
			_portrait_tween = portrait.create_tween()
			_portrait_tween.tween_property(portrait, "scale", Vector2.ONE, 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		viewed.id = entry.id
		title.text = entry.name
		description.text = entry.text
		requirement.text = entry.requirement if not entry.unlocked else "Für neue Roguelike-Runs verfügbar"
		portrait.texture = entry.portrait as Texture2D
		portrait.visible = portrait.texture != null
		preview.visible = not portrait.visible
		preview.snake_color = entry.color
		preview.queue_redraw()
		var active: bool = entry.id == _data.get("selected_character_id")
		select.disabled = active or not entry.unlocked
		select.text = "Ausgewählt" if active else ("Auswählen" if entry.unlocked else "Gesperrt")
	var selected: String = str(_data.get("selected_character_id", "classic"))
	var initial: Dictionary = {}
	for entry: Dictionary in _data.get("character_choices", []):
		var card := _button(list, "character_card:" + str(entry.id), "", 43)
		card.add_theme_font_size_override("font_size", 14)
		_character_cards[entry.id] = {"button": card, "entry": entry}
		card.pressed.connect(_character_detail.bind(entry))
		card.focus_entered.connect(func() -> void:
			_character_detail.call(entry)
			scroll.ensure_control_visible(card))
		if entry.id == selected: initial = entry
	_focus_controls.erase(select)
	_focus_controls.append(select)
	update_character_selection(selected, "")
	if not initial.is_empty(): _character_detail.call(initial)
	_button(_vbox(Rect2(47, 590, 640, 40), 0), "main", "Zurück zum Hauptmenü", 40)


func update_character_selection(id: String, error: String) -> void:
	_data["selected_character_id"] = id
	for key in _character_cards:
		var card: Dictionary = _character_cards[key]
		var button: Button = card.button
		var entry: Dictionary = card.entry
		button.text = ("✓  " if key == id else ("◇  " if not entry.unlocked else "")) + str(entry.name)
		button.add_theme_stylebox_override("normal", Comic.button_style("selected" if key == id else "normal", true))
	if not _character_cards.has(id): return
	var selected: Dictionary = _character_cards[id].entry
	_character_selection_label.text = str(selected.name)
	_character_error.text = error
	_character_detail.call(selected)


func _achievements_menu() -> void:
	var entries: Array = _data.get("achievements", [])
	var unlocked_count := 0
	for entry in entries:
		if entry.unlocked: unlocked_count += 1
	_panel(Rect2(24, 98, 688, 544))
	_label(_content, "Achievements", Rect2(46, 111, 403, 56), 39, TEXT, true)
	_label(_content, "%d / %d freigeschaltet" % [unlocked_count, entries.size()],
		Rect2(440, 125, 246, 28), 16, MINT, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var scroll := ScrollContainer.new()
	scroll.name = "AchievementList"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	_place(scroll, Rect2(48, 178, 368, 396))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	var name_label := _label(_content, "", Rect2(443, 190, 231, 66), 20, TEXT, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var description := _wrapped("", Rect2(443, 271, 231, 107), TEXT, 16)
	var status := _label(_content, "", Rect2(443, 383, 231, 27), 15, MINT, true)
	var meter := ProgressBar.new()
	meter.show_percentage = false
	_content.add_child(meter)
	_place(meter, Rect2(443, 423, 218, 8))
	var detail := func(entry: Dictionary) -> void:
		name_label.text = entry.name
		description.text = entry.description
		status.text = "???" if entry.hidden else ("Freigeschaltet" if entry.unlocked else (
			"%d / %d%s" % [int(entry.progress), int(entry.goal), str(entry.get("unit", ""))] if int(entry.goal) > 1 else "Gesperrt"))
		meter.visible = not entry.hidden and int(entry.goal) > 1
		meter.max_value = maxi(1, int(entry.goal))
		var previous: Tween = meter.get_meta("progress_tween", null) if meter.has_meta("progress_tween") else null
		if previous != null: previous.kill()
		if meter.visible and bool(_data.get("background_animations", true)):
			var fill := meter.create_tween()
			meter.set_meta("progress_tween", fill)
			fill.tween_property(meter, "value", float(entry.progress), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else: meter.value = int(entry.progress)
	var category := ""
	for entry: Dictionary in entries:
		if category != entry.category:
			category = entry.category
			var heading := _label(list, category.to_upper(), Rect2(), 13, CYAN, true)
			heading.custom_minimum_size.y = 28
		var prefix := "✓  " if entry.unlocked else ""
		var button := _button(list, "achievement:" + entry.id, prefix + entry.name, 39, entry.unlocked)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(detail.bind(entry))
		button.focus_entered.connect(func() -> void:
			detail.call(entry)
			scroll.ensure_control_visible(button))
	if not entries.is_empty(): detail.call(entries[0])
	var error := str(_data.get("achievement_error", ""))
	if not error.is_empty(): _wrapped(error, Rect2(443, 456, 231, 84), CORAL, 13)
	_button(_vbox(Rect2(48, 586, 640, 40), 0), "main", "Zurück zum Hauptmenü", 40)


func queue_achievement(_id: String, entry: Dictionary) -> void:
	_achievement_queue.append(entry)
	if not is_instance_valid(_achievement_toast): _show_next_achievement()


func _show_next_achievement() -> void:
	if _achievement_queue.is_empty() or not is_inside_tree(): return
	var entry: Dictionary = _achievement_queue.pop_front()
	var toast := Panel.new()
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 90
	toast.add_theme_stylebox_override("panel", Comic.stylebox("ui/panels/base.png"))
	add_child(toast)
	_achievement_toast = toast
	toast.size = Vector2(330, 68)
	_position_achievement_toast()
	var caption := "ACHIEVEMENT FREIGESCHALTET"
	var catalogue = preload("res://scripts/roguelike/character_catalog.gd")
	for character: Dictionary in catalogue.DEFINITIONS.values():
		if character.get("achievement", "") == entry.get("id", "-"):
			caption = "NEUER CHARAKTER · " + str(character.name).to_upper()
			break
	_label(toast, caption, Rect2(19, 9, 292, 19), 11, CYAN, true)
	_label(toast, entry.name, Rect2(19, 28, 292, 30), 18, TEXT, true)
	toast.modulate.a = 0.0
	var tween := toast.create_tween()
	_achievement_toast_tween = tween
	toast.pivot_offset = toast.size
	toast.scale = Vector2(0.90, 0.94)
	tween.tween_property(toast, "modulate:a", 1.0, 0.20)
	tween.parallel().tween_property(toast, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.3)
	tween.tween_property(toast, "modulate:a", 0.0, 0.22)
	tween.finished.connect(func() -> void:
		toast.queue_free()
		_achievement_toast = null
		_achievement_toast_tween = null
		_show_next_achievement())


func clear_achievement_notifications() -> void:
	_achievement_queue.clear()
	if _achievement_toast_tween != null and _achievement_toast_tween.is_valid(): _achievement_toast_tween.kill()
	_achievement_toast_tween = null
	if is_instance_valid(_achievement_toast): _achievement_toast.queue_free()
	_achievement_toast = null


func _position_achievement_toast() -> void:
	if not is_instance_valid(_achievement_toast): return
	_achievement_toast.position = _canvas_rect.end - _achievement_toast.size - Vector2(20, 12)


func _mode_label(identifier: String) -> String:
	return "Roguelike – 20 Runden" if identifier == "roguelike" else "Klassisch"


func _modes_menu() -> void:
	_section_title("SPIELMODUS", "Wie möchtest du spielen?", "Wähle deinen Modus. Starten kannst du danach mit Spielen.")
	var selected: String = _selected_mode()
	for entry in [
		["classic", "Klassisch", "Zeitloses Snake ohne Rundenlimit.", "Punkte sammeln · Die eigene Bestleistung verbessern"],
		["roguelike", "Roguelike – 20 Runden", "Überlebe 20 Runden mit Countdown.", "Äpfel sammeln · Guthaben behalten · Zwischen Runden pausieren"],
	]:
		var identifier: String = str(entry[0])
		var active: bool = selected == identifier
		var y: float = 226.0 if identifier == "classic" else 386.0
		var button: Button = _button(_content, "mode:" + identifier, "", 142)
		_place(button, Rect2(32, y, 672, 142))
		button.tooltip_text = str(entry[1]) + (" · ausgewählt" if active else " · auswählen")
		_selection_style(button, active)
		_label(button, str(entry[1]), Rect2(22, 17, 430, 32), 24, TEXT, true)
		if active:
			_label(button, "AUSGEWÄHLT", Rect2(478, 19, 170, 28), 11, MINT, true, HORIZONTAL_ALIGNMENT_RIGHT)
		_label(button, str(entry[2]), Rect2(23, 62, 626, 26), 16, TEXT)
		_label(button, str(entry[3]), Rect2(23, 96, 626, 24), 13, MUTED)
	if bool(_data.get("can_access_sandbox", false)):
		var sandbox: Button = _button(_content, "sandbox:open", "Sandbox · Alle Runden, Gegner und Power-ups testen", 54)
		_place(sandbox, Rect2(32, 548, 672, 54))
	var back: VBoxContainer = _vbox(Rect2(32, 618, 672, 54), 0)
	_button(back, "main", "Zurück zum Hauptmenü", 54)


func _hud() -> void:
	_hud_root = Control.new()
	_hud_root.name = "ResponsiveHud"
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_hud_root)
	_hud_brand = Control.new()
	_hud_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_hud_brand)
	var boss: bool = _boss_hud_active()
	var boss_title: String = str(_data.get("boss_title", "BOSS"))
	_label(_hud_brand, boss_title if boss else "SNAKE", Rect2(0, 8, 126, 31), 17 if boss_title == "FINAL BOSS" else 23, TEXT, true)
	var brand_label: Label = _label(_hud_brand, str(_data.get("boss_name", "")) if boss else ("SANDBOX · F1" if _is_sandbox() else ("ROGUELIKE" if _is_roguelike() else "KLASSISCH")), Rect2(1, 40, 126, 20), 10, MINT, true)
	if boss:
		brand_label.name = "BossNameValue"
	if _is_roguelike():
		_round_hud()
		if boss:
			_build_boss_hud()
	else:
		_hud_metric("PUNKTE", str(int(_data.get("score", 0))), MINT, "ScoreValue", "score", "ScoreIcon")
		_hud_metric("REKORD", _record_text(), CYAN, "RecordValue", "highscore", "RecordIcon")
		_hud_metric("TEMPO", _difficulty_label(), TEXT, "DifficultyValue")
		_score_label = _hud_metrics[0].get_meta("value") as Label
		_apply_score_feedback()

func _boss_hud_active() -> bool:
	return _is_roguelike() and not str(_data.get("boss_name", "")).is_empty()

func _build_boss_hud() -> void:
	_boss_progress = ProgressBar.new()
	_boss_progress.name = "BossSurvivalProgress"
	_boss_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_progress.max_value = 1.0
	_boss_progress.step = 0.0001
	_boss_progress.show_percentage = false
	_boss_progress.tooltip_text = "Verbleibende Überlebenszeit – der Boss hat keine Lebenspunkte."
	_boss_progress.add_theme_stylebox_override("background", Comic.stylebox("ui/controls/progress_track.png"))
	_boss_progress.add_theme_stylebox_override("fill", Comic.stylebox("ui/controls/progress_fill.png"))
	_hud_root.add_child(_boss_progress)
	_boss_survival_caption = _label(_hud_root, "ÜBERLEBEN", Rect2(), 10, MUTED, true)
	_boss_phase_label = _label(_hud_root, "", Rect2(), 12, CYAN, true)
	_boss_phase_label.name = "BossPhaseValue"
	update_round_hud({})

func _boss_intro_menu() -> void:
	_panel(Rect2(72, 208, 592, 292), Color("152239"))
	_label(_content, "⚠  " + str(_data.get("boss_title", "BOSS")), Rect2(96, 226, 544, 34), 20, Color("ffd278"), true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, str(_data.get("boss_name", "MASCHINENWURM")), Rect2(92, 270, 552, 52), 34, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "60 Sekunden überleben · Kein Lebensbalken", Rect2(96, 328, 544, 30), 16, CYAN, false, HORIZONTAL_ALIGNMENT_CENTER)
	if str(_data.get("boss_title", "")) == "FINAL BOSS":
		_label(_content, "FLÄCHEN  ·  PROJEKTILE  ·  BESCHWÖRUNG", Rect2(96, 358, 544, 20), 11, MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	_boss_intro_bar = ProgressBar.new()
	_boss_intro_bar.name = "BossIntroProgress"
	_boss_intro_bar.max_value = 1.0
	_boss_intro_bar.step = 0.0001
	_boss_intro_bar.show_percentage = false
	_boss_intro_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_bar.add_theme_stylebox_override("background", Comic.stylebox("ui/controls/progress_track.png"))
	_boss_intro_bar.add_theme_stylebox_override("fill", Comic.stylebox("ui/controls/progress_fill.png"))
	_content.add_child(_boss_intro_bar)
	_place(_boss_intro_bar, Rect2(120, 380, 496, 8))
	var actions: VBoxContainer = _vbox(Rect2(120, 414, 496, 54))
	_button(actions, "skip_boss_intro", "Intro überspringen  ·  Enter / Leertaste", 54, true)
	update_boss_intro(float(_data.get("boss_intro_progress", 0.0)))

func update_boss_intro(progress: float) -> void:
	if _boss_intro_bar != null and is_instance_valid(_boss_intro_bar):
		_boss_intro_bar.value = clampf(progress, 0.0, 1.0)


func _hud_metric(heading: String, value: String, color: Color, identifier: String,
		icon_kind: String = "", icon_name: String = "") -> Label:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Comic.stylebox("ui/hud/metric_panel.png"))
	_hud_root.add_child(panel)
	_hud_metrics.append(panel)
	var has_icon := not icon_kind.is_empty()
	var text_left := 40.0 if has_icon else 12.0
	var caption: Label = _label(panel, heading, Rect2(text_left, 7, 150.0 - text_left, 18), 10, MUTED, true)
	var number: Label = _label(panel, value, Rect2(text_left, 27, 150.0 - text_left, 31), 22, color, true)
	number.name = identifier
	number.clip_text = true
	number.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.clip_text = true
	panel.set_meta("heading", caption)
	panel.set_meta("value", number)
	panel.set_meta("icon", has_icon)
	if has_icon:
		var icon: Control
		if icon_kind in ["apple", "currency"]:
			icon = AppleIcon.new()
			icon.kind = icon_kind
		else:
			var icon_path := "ui/hud/" + icon_kind + ".png"
			var icon_texture := Comic.texture(icon_path)
			var texture_icon := TextureRect.new()
			texture_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			texture_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			texture_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			texture_icon.texture = icon_texture
			icon = texture_icon
		icon.name = icon_name
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		_place(icon, Rect2(12, 22, 22, 22))
	return number


func _is_roguelike() -> bool:
	return str(_data.get("mode", "classic")) in ["roguelike", "sandbox"]


func _is_sandbox() -> bool:
	return str(_data.get("mode", "classic")) == "sandbox" or bool(_data.get("sandbox", {}).get("active", false))


func _round_hud() -> void:
	_event_hud_label = _label(_hud_root, "", Rect2(), 16, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_event_hud_label.name = "RiskEventHud"
	_event_hud_label.add_theme_color_override("font_outline_color", INK)
	_event_hud_label.add_theme_constant_override("outline_size", 8)
	for entry in [
		["round", "RUNDE", CYAN, "RoundNumberValue", "round", "RoundNumberIcon"],
		["time", "ZEIT", TEXT, "RoundTimeValue", "timer", "RoundTimeIcon"],
		["apples", "RUNDENÄPFEL", MINT, "RoundApplesValue", "apple", "RoundApplesIcon"],
		["balance", "APFELGUTHABEN", MINT, "AppleBalanceValue", "currency", "AppleBalanceIcon"],
	]:
		var value: Label = _hud_metric(str(entry[1]), "", entry[2], str(entry[3]), str(entry[4]), str(entry[5]))
		_round_hud_labels[str(entry[0])] = value
		if entry[0] == "apples":
			_score_label = value
			_apply_score_feedback()
	ability_hud = AbilityStatus.new()
	ability_hud.name = "AbilityHUD"
	_hud_root.add_child(ability_hud)
	update_round_hud({})


func set_viewport_layout(canvas_rect: Rect2, board_rect: Rect2) -> void:
	# Rectangles use this control's local logical coordinates, independent of pixels.
	# Resize never rebuilds the HUD or its focused controls and score animation.
	_canvas_rect = canvas_rect
	_board_rect = board_rect
	_position_achievement_toast()
	var root_extent := Vector2(canvas_rect.end.x - Layout.CONTENT_ORIGIN.x,
		canvas_rect.end.y - Layout.CONTENT_ORIGIN.y)
	size = Vector2(maxf(WINDOW_SIZE.x, root_extent.x), maxf(WINDOW_SIZE.y, root_extent.y))
	if is_node_ready():
		_apply_viewport_layout()
		queue_redraw()


func _apply_viewport_layout() -> void:
	if is_instance_valid(sandbox_view):
		_place(sandbox_view, Rect2(_canvas_rect.position + Vector2(16, 16), _canvas_rect.size - Vector2(32, 32)))
		return
	if shop_view != null and is_instance_valid(shop_view):
		_place(shop_view, _canvas_rect)
		return
	if _screen == "run_difficulty":
		var panel := _content.get_node("RunDifficultyPanel") as Panel
		var grid := panel.get_node("Cards") as GridContainer
		var pixel_scale := get_global_transform_with_canvas().get_scale().x
		var wide := _canvas_rect.size.x >= 960.0 and _canvas_rect.size.x * pixel_scale >= 960.0
		grid.columns = 4 if wide else 2
		var card_font_scale := clampf(1.0 / pixel_scale, 1.0, 1.45) if not wide else 1.0
		for card: Button in grid.get_children():
			card.custom_minimum_size.y = 142 if wide else 178
			for line: Label in card.get_node("Copy").get_children():
				line.add_theme_font_size_override("font_size", roundi(int(line.get_meta("base_size")) * card_font_scale))
		var extent := Vector2(minf(_canvas_rect.size.x - 48.0, 1112.0 if wide else 920.0), 348.0 if wide else 574.0)
		_place(panel, Rect2(_canvas_rect.get_center() - extent * 0.5, extent))
		_place(panel.get_node("Title"), Rect2(18, 24, extent.x - 36, 56))
		_place(grid, Rect2(28, 99, extent.x - 56, 142 if wide else 368))
		_place(panel.get_node("Actions"), Rect2(extent.x * 0.5 - 208, extent.y - 80, 416, 48))
		return
	if _screen == "event_selection":
		var center := _canvas_rect.get_center() - WINDOW_SIZE * 0.5
		for node in _overlay_nodes:
			node.position = Vector2(node.get_meta("menu_base_position")) + center
		return
	if _hud_root == null or not is_instance_valid(_hud_root):
		return
	_hud_backings.clear()
	var sidebar: bool = _canvas_rect.end.x - _board_rect.end.x >= 280.0
	var boss: bool = _boss_hud_active()
	var panel_width: float
	if sidebar:
		panel_width = minf(300.0, _canvas_rect.end.x - _board_rect.end.x - 48.0)
		var x: float = _board_rect.end.x + 24.0
		_place(_hud_brand, Rect2(x + 16.0, _board_rect.position.y + 6.0, panel_width - 32.0, 66))
		_hud_backings.append(Rect2(x, _board_rect.position.y, panel_width, 84.0 + _hud_metrics.size() * 78.0 + (68.0 if boss else 0.0)))
		for index in range(_hud_metrics.size()):
			_place(_hud_metrics[index], Rect2(x + 12.0, _board_rect.position.y + 80.0 + index * 78.0, panel_width - 24.0, 66))
		if boss and _boss_progress != null:
			var y: float = _board_rect.position.y + 84.0 + _hud_metrics.size() * 78.0
			_place(_boss_survival_caption, Rect2(x + 16, y, panel_width - 32, 18))
			_place(_boss_progress, Rect2(x + 16, y + 24, panel_width - 32, 8))
			_place(_boss_phase_label, Rect2(x + 16, y + 38, panel_width - 32, 22))
	else:
		var left: float = maxf(_canvas_rect.position.x + 16.0, _board_rect.position.x - 12.0)
		var right: float = minf(_canvas_rect.end.x - 16.0, _board_rect.end.x + 12.0)
		var width: float = right - left
		var y: float = maxf(_canvas_rect.position.y + 8.0, _board_rect.position.y - (120.0 if boss else 96.0))
		_hud_backings.append(Rect2(left, y, width, 106 if boss else 82))
		var brand_width: float = 124.0 if width >= 660.0 else 102.0
		_place(_hud_brand, Rect2(left + 16.0, y + 8.0, brand_width, 66))
		panel_width = (width - brand_width - 28.0 - (_hud_metrics.size() - 1) * 8.0) / _hud_metrics.size()
		for index in range(_hud_metrics.size()):
			_place(_hud_metrics[index], Rect2(left + brand_width + 16.0 + index * (panel_width + 8.0), y + 8.0, panel_width, 66))
		if boss and _boss_progress != null:
			_place(_boss_survival_caption, Rect2(left + 16, y + 81, 96, 18))
			_place(_boss_progress, Rect2(left + 112, y + 87, width - 344, 7))
			_place(_boss_phase_label, Rect2(left + width - 216, y + 79, 200, 22))
	for metric in _hud_metrics:
		var heading: Label = metric.get_meta("heading") as Label
		var value: Label = metric.get_meta("value") as Label
		heading.size.x = metric.size.x - 24.0
		var value_x: float = 42.0 if bool(metric.get_meta("icon")) else 12.0
		value.position.x = value_x
		value.size.x = metric.size.x - value_x - 10.0
	if _footer_label != null and is_instance_valid(_footer_label):
		var footer_width: float = minf(maxf(_board_rect.size.x + 24.0, 672.0), _canvas_rect.size.x - 32.0)
		var footer_x: float = clampf(_board_rect.get_center().x - footer_width * 0.5,
			_canvas_rect.position.x + 16.0, _canvas_rect.end.x - footer_width - 16.0)
		var footer_y: float = minf(_board_rect.end.y + 18.0, _canvas_rect.end.y - 40.0)
		_place(_footer_label, Rect2(footer_x + 8.0, footer_y, footer_width - 16.0, 28))
		_hud_backings.append(Rect2(footer_x, footer_y - 4.0, footer_width, 36))
	var shift: Vector2 = _canvas_rect.get_center() - WINDOW_SIZE * 0.5
	_layout_ability_hud()
	if is_instance_valid(_event_hud_label):
		var width := minf(700.0, _board_rect.size.x)
		_place(_event_hud_label, Rect2(_board_rect.get_center().x - width * 0.5, _board_rect.position.y + 5, width, 30))
	for node in _overlay_nodes:
		if is_instance_valid(node):
			node.position = Vector2(node.get_meta("menu_base_position")) + shift


func _layout_ability_hud() -> void:
	if not is_instance_valid(ability_hud): return
	var sidebar: bool = _canvas_rect.end.x - _board_rect.end.x >= 280.0
	ability_hud.compact = not sidebar
	if sidebar:
		var width: float = minf(300.0, _canvas_rect.end.x - _board_rect.end.x - 48.0)
		var y: float = _board_rect.position.y + 90.0 + _hud_metrics.size() * 78.0 + (68.0 if _boss_hud_active() else 0.0)
		var height: float = minf(ability_hud.preferred_height(width), maxf(0.0, _canvas_rect.end.y - y - 8.0))
		_place(ability_hud, Rect2(_board_rect.end.x + 24, y, width, height))
	elif is_instance_valid(_footer_label):
		var width: float = _footer_label.size.x
		var y: float = _board_rect.end.y + 8.0
		var height: float = minf(ability_hud.preferred_height(width), maxf(0.0, _canvas_rect.end.y - y - 4.0))
		_place(ability_hud, Rect2(_footer_label.position.x, y, width, height))
	if is_instance_valid(_footer_label): _footer_label.visible = sidebar or not ability_hud.visible
	ability_hud._layout()


func update_round_hud(data: Dictionary) -> void:
	# Timer updates must never rebuild controls or disturb keyboard focus.
	_data.merge(data, true)
	if not _is_roguelike() or _round_hud_labels.is_empty():
		return
	if is_instance_valid(ability_hud):
		ability_hud.animate_feedback = bool(_data.get("background_animations", true))
		ability_hud.present(_data.get("abilities", {}))
		_layout_ability_hud()
	if is_instance_valid(_event_hud_label):
		var event_text := str(_data.get("event_hud", ""))
		if _event_hud_label.text != event_text and event_text.contains("↑↔↓") and bool(_data.get("background_animations", true)):
			_event_hud_label.modulate = Color("d39aff")
			_event_hud_label.create_tween().tween_property(_event_hud_label, "modulate", Color.WHITE, .38)
		_event_hud_label.text = event_text
		_event_hud_label.visible = not _event_hud_label.text.is_empty()
	var values: Dictionary = {
		"round": "%d / %d" % [int(_data.get("round_number", 1)), int(_data.get("round_count", 20))],
		"time": str(_data.get("time_text", "00:00")),
		"apples": str(int(_data.get("round_apples", 0))),
		"balance": "∞" if _is_sandbox() else str(int(_data.get("balance", 0))),
	}
	var urgent: bool = float(_data.get("remaining_seconds", 0.0)) <= 10.0
	for identifier in values:
		var label: Label = _round_hud_labels[identifier]
		if is_instance_valid(label) and label.text != values[identifier]:
			var gain := str(values[identifier]).to_int() - label.text.to_int() if identifier == "balance" else 0
			label.text = values[identifier]
			if identifier == "balance" and bool(_data.get("background_animations", true)):
				pulse_score(1.3 if gain >= 5 else 1.0)
			if (identifier == "round" or (identifier == "time" and urgent)) and bool(_data.get("background_animations", true)):
				label.pivot_offset = label.size * 0.5
				var seconds_left := float(_data.get("remaining_seconds", 0.0))
				label.scale = Vector2(1.16, 1.22) if identifier == "time" and seconds_left <= 3.0 else Vector2.ONE * 1.06
				label.create_tween().tween_property(label, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var time_label: Label = _round_hud_labels["time"]
	var time_color := CORAL if urgent else TEXT
	if time_label.get_theme_color("font_color") != time_color:
		time_label.add_theme_color_override("font_color", time_color)
	var caption: Label = _hud_metrics[1].get_meta("heading") as Label
	if caption.text != "ZEIT": caption.text = "ZEIT"
	if caption.get_theme_font_size("font_size") != 10:
		caption.add_theme_font_size_override("font_size", 10)
	if _boss_progress != null and is_instance_valid(_boss_progress):
		_boss_progress.value = float(_data.get("boss_progress", 1.0))
		var phase: int = clampi(int(_data.get("boss_phase", 1)), 1, 3)
		if phase != _boss_phase_number:
			var phase_labels: Array = _data.get("boss_phase_labels", ["JÄGER", "LASER", "ÜBERLASTUNG"])
			_boss_phase_label.text = "PHASE %d · %s" % [phase, phase_labels[phase - 1]]
			_boss_phase_label.add_theme_color_override("font_color", [CYAN, Color("ffd278"), CORAL][phase - 1])
			if _boss_phase_number > 0:
				if _boss_phase_tween != null and _boss_phase_tween.is_valid():
					_boss_phase_tween.kill()
				_boss_phase_label.self_modulate = Color(1.8, 1.8, 1.8)
				_boss_phase_tween = create_tween()
				_boss_phase_tween.tween_property(_boss_phase_label, "self_modulate", Color.WHITE, 0.65)
				_boss_phase_tween.tween_callback(func(): _boss_phase_tween = null)
			_boss_phase_number = phase


func pulse_score(strength := 1.0) -> void:
	# One tween targets a persistent menu property, so replacing the HUD is safe.
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	score_feedback = 0.0
	_score_tween = create_tween()
	_score_tween.tween_property(self, "score_feedback", strength, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_score_tween.tween_property(self, "score_feedback", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_score_tween.tween_callback(func(): _score_tween = null)
	if _animations_paused:
		_score_tween.pause()


func set_animations_paused(paused: bool) -> void:
	_animations_paused = paused
	if is_instance_valid(_feedback):
		_feedback.animations_enabled = not paused and bool(_data.get("background_animations", true))
	if _boss_phase_tween != null and _boss_phase_tween.is_valid():
		if paused:
			_boss_phase_tween.pause()
		else:
			_boss_phase_tween.play()
	if _score_tween != null and _score_tween.is_valid():
		if paused:
			_score_tween.pause()
		else:
			_score_tween.play()


func reset_feedback() -> void:
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	_score_tween = null
	score_feedback = 0.0


func _apply_score_feedback() -> void:
	var wallet: Label = _round_hud_labels.get("balance")
	if is_instance_valid(wallet):
		wallet.pivot_offset = wallet.size * 0.5
		wallet.scale = Vector2(1.0 + score_feedback * 0.12, 1.0 + score_feedback * 0.17)
		wallet.add_theme_color_override("font_color", MINT.lerp(Color("fff2b1"), score_feedback))
	if _score_label != null and is_instance_valid(_score_label):
		_score_label.pivot_offset = Vector2(0, 16)
		_score_label.scale = Vector2.ONE * (1.0 + score_feedback * 0.16)
		_score_label.add_theme_color_override("font_color", MINT.lerp(Color.WHITE, score_feedback * 0.85))


func _pause_menu() -> void:
	var show_abilities := _is_roguelike()
	_panel(Rect2(32, 154, 672, 436) if show_abilities else Rect2(104, 154, 528, 436))
	_icon(_content, "pause", Rect2(348, 177, 24, 24))
	_label(_content, "SPIELPAUSE", Rect2(140, 178, 456, 20), 11, CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Kurz durchatmen.", Rect2(120, 209, 496, 50), 36, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	var summary: String = "Runde %d / %d   ·   Zeit %s" % [int(_data.get("round_number", 1)),
		int(_data.get("round_count", 20)), str(_data.get("time_text", "00:00"))] if _is_roguelike() else \
		"Punkte: %s   ·   Rekord %s" % [int(_data.get("score", 0)), _record_text()]
	_label(_content, summary,
		Rect2(140, 266, 456, 32), 16, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var actions: VBoxContainer = _vbox(Rect2(54, 308, 258, 222) if show_abilities else Rect2(144, 308, 448, 222), 10)
	_button(actions, "resume", "Fortsetzen", 56, true)
	_button(actions, "audio", "Audio-Einstellungen", 46)
	_button(actions, "restart", "Neuer Durchlauf" if _is_roguelike() else "Neu starten", 50)
	_button(actions, "main", "Hauptmenü", 50)
	if show_abilities:
		_pause_abilities(_data.get("paused_abilities", []))
	_label(_content, "Deine Runde bleibt genau hier stehen.", Rect2(144, 551, 448, 24),
		13, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)


func _pause_abilities(items: Array) -> void:
	_label(_content, "Deine Fähigkeiten", Rect2(334, 303, 346, 27), 18, TEXT, true)
	if items.is_empty():
		_label(_content, "Noch keine Fähigkeiten erworben.", Rect2(334, 337, 346, 28), 14, MUTED)
		return
	var list := ScrollContainer.new()
	list.name = "PausedAbilityList"
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus = true
	_content.add_child(list)
	_place(list, Rect2(334, 334, 346, 100))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	list.add_child(rows)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.name = "PausedAbilityDescriptionScroll"
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(detail_scroll)
	_place(detail_scroll, Rect2(334, 441, 346, 99))
	var detail := Label.new()
	detail.name = "PausedAbilityDescription"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", TEXT)
	detail_scroll.add_child(detail)
	for item: Dictionary in items:
		var level := int(item.level)
		var descriptions: PackedStringArray = item.level_details
		var description := String(item.get("description", ""))
		if not descriptions.is_empty():
			description = descriptions[clampi(level - 1, 0, descriptions.size() - 1)]
		var id := String(item.id)
		if id in AbilityCatalog.BINDABLE_IDS:
			description += "\nTaste: " + AbilityCatalog.key_label(id)
		var row := Button.new()
		row.name = "PausedAbility_" + id
		row.text = "%s · Stufe %d" % [item.name, level]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.icon = item.get("icon") as Texture2D
		row.add_theme_constant_override("icon_max_width", 26)
		row.add_theme_font_size_override("font_size", 14)
		row.custom_minimum_size.y = 32
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rows.add_child(row)
		_focus_controls.append(row)
		var show_description := func() -> void:
			if detail.text != description:
				detail.text = description
				detail_scroll.scroll_vertical = 0
		row.pressed.connect(func() -> void:
			if not _content.has_node("PausedAbilityDetails"):
				var dialog := preload("res://scripts/ui/comic_modal.gd").new()
				dialog.name = "PausedAbilityDetails"
				dialog.show_ability(_content, item))
		row.mouse_entered.connect(show_description)
		row.focus_entered.connect(show_description)
		if detail.text.is_empty():
			show_description.call()


func _round_complete_menu() -> void:
	_panel(Rect2(88, 132, 560, 462))
	_label(_content, "RUNDE ÜBERLEBT", Rect2(120, 150, 496, 22), 11, MINT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Runde %d abgeschlossen!" % int(_data.get("round_number", 1)),
		Rect2(120, 179, 496, 48), 30, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Zeit für eine Verschnaufpause.", Rect2(120, 229, 496, 30),
		16, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_stat_card(Rect2(120, 277, 240, 78), "ÄPFEL DIESER RUNDE", str(int(_data.get("round_apples", 0))), MINT,
		"apple", "RoundCompleteApplesValueIcon")
	_stat_card(Rect2(376, 277, 240, 78), "APFELGUTHABEN", str(int(_data.get("balance", 0))), CYAN,
		"currency", "RoundCompleteBalanceValueIcon")
	_label(_content, "Nächste Runde: %d / %d" % [int(_data.get("round_number", 1)) + 1,
		int(_data.get("round_count", 20))], Rect2(120, 371, 496, 30), 18, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	var actions: VBoxContainer = _vbox(Rect2(120, 421, 496, 116), 12)
	_button(actions, "next_round", "Runde %d starten" % (int(_data.get("round_number", 1)) + 1), 54, true)
	_button(actions, "main", "Hauptmenü", 50)
	_label(_content, "Es geht erst weiter, wenn du bereit bist.", Rect2(120, 551, 496, 24),
		13, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)


func _run_difficulty_menu() -> void:
	var panel := _panel(Rect2())
	panel.name = "RunDifficultyPanel"
	var title := _label(panel, "Schwierigkeit wählen", Rect2(), 32, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "Title"
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	panel.add_child(grid)
	var selected: String = _data.get("pending_run_difficulty", "normal")
	var choices := [
		["easy", "Einfach", "Mehr Zeit zum Lenken. Normale Gegnergrösse.", MINT],
		["normal", "Normal", "Klassisches Tempo und normale Gegnergrösse.", CYAN],
		["hard", "Schwer", "Grössere Gegner. Gesparte Äpfel verlängern die Schlange.", Color("ffcc78")],
		["extreme", "Extrem", "Grössere, schnellere Gegner. Events sind Pflicht.", CORAL],
	]
	for choice: Array in choices:
		var id: String = choice[0]
		var card := _button(grid, "run:" + id, "", 142)
		card.set_selected(id == selected)
		var copy := VBoxContainer.new()
		copy.name = "Copy"
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(copy)
		copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		copy.offset_left = 12
		copy.offset_right = -12
		var heading := str(choice[1]) + ("  ✓" if selected == id else "")
		for line in [[heading, 20, choice[3]], ["%d ms / Feld" % roundi(Difficulty.PLAYER_STEP_SECONDS[id] * 1000), 15, TEXT], [choice[2], 13, TEXT]]:
			var label := _label(copy, line[0], Rect2(), line[1], line[2], true, HORIZONTAL_ALIGNMENT_CENTER)
			label.set_meta("base_size", line[1])
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 16)
	panel.add_child(actions)
	_button(actions, "back", "Abbrechen", 48)
	_button(actions, "start_selected_run", "Run starten", 48, true)


func _event_selection_menu() -> void:
	var events = preload("res://scripts/roguelike/risk_events.gd")
	_panel(Rect2(26, 123, 684, 481))
	_label(_content, "ROGUELIKE  ·  RUNDE %d" % int(_data.get("event_round", 1)), Rect2(55, 144, 626, 23),
		13, CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Zufälliges Ereignis!", Rect2(55, 171, 626, 55), 36, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	var offers: Array = _data.get("event_offers", [])
	for index in range(offers.size()):
		var offer: Dictionary = offers[index]
		var entry: Array = events.EVENTS[offer.id]
		var x := 47.0 + index * 326.0
		var card := _panel(Rect2(x, 235, 316, 279))
		var symbol := TextureRect.new()
		symbol.texture = Comic.powerup_icon(entry[2])
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(symbol)
		_place(symbol, Rect2(134, 12, 48, 48))
		var copy := ScrollContainer.new()
		copy.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		copy.focus_mode = Control.FOCUS_ALL
		card.add_child(copy)
		_place(copy, Rect2(25, 66, 266, 155))
		var lines := VBoxContainer.new()
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_theme_constant_override("separation", 6)
		copy.add_child(lines)
		for line in [[entry[0], 20, entry[3]], [entry[1], 15, TEXT],
				[events.REWARDS[int(offer.reward)], 15, MINT]]:
			var label := Label.new()
			label.text = line[0]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", line[1])
			label.add_theme_color_override("font_color", line[2])
			lines.add_child(label)
		_button(_vbox(Rect2(x + 18, 462, 280, 39), 0), "event:%d" % index, "Event wählen", 39, true)
	if _data.get("difficulty") != "extreme":
		_button(_vbox(Rect2(153, 536, 430, 46), 0), "event:-1", "Ohne Event starten", 46)
	var save_error := str(_data.get("checkpoint_error", ""))
	if not save_error.is_empty():
		_label(_content, save_error, Rect2(54, 578, 628, 24), 13, CORAL, false, HORIZONTAL_ALIGNMENT_CENTER)


func _shop_menu() -> void:
	shop_view = ShopView.new()
	shop_view.name = "PowerUpShop"
	_content.add_child(shop_view)
	shop_view.action_requested.connect(func(action: String) -> void: action_requested.emit(action))
	update_shop_context(_data)
	shop_view.set_rhythm_state({"active": _rhythm_pulse > 0.0, "pulse": _rhythm_pulse, "downbeat": _rhythm_downbeat}, bool(_data.get("music_sync_effects", true)) and bool(_data.get("background_animations", true)))
	shop_view.play_entry()
	shop_view.play_reward_notice()


func _sandbox_menu() -> void:
	sandbox_view = SandboxView.new()
	sandbox_view.name = "SandboxMenu"
	sandbox_view.data = _data.get("sandbox", {}).duplicate(true)
	_content.add_child(sandbox_view)
	sandbox_view.action_requested.connect(func(action: String) -> void: action_requested.emit(action))
	action_buttons = sandbox_view.action_buttons.duplicate()
	_focus_controls.assign(sandbox_view.focus_controls)


func update_sandbox_context(data: Dictionary) -> void:
	if _screen != "sandbox_menu" or not is_instance_valid(sandbox_view): return
	_data.merge(data, true)
	sandbox_view.update_data(_data.get("sandbox", {}))
	action_buttons = sandbox_view.action_buttons.duplicate()
	_focus_controls.assign(sandbox_view.focus_controls)
	_apply_viewport_layout()


func _sandbox_result_menu(completed: bool) -> void:
	_panel(Rect2(88, 132, 560, 482))
	_label(_content, "SANDBOX · TESTLAUF", Rect2(120, 150, 496, 24), 12, CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Runde abgeschlossen" if completed else "Schlange gestorben", Rect2(112, 190, 512, 50), 30, MINT if completed else CORAL, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Runde %d · Power-ups bleiben erhalten · Keine Highscores" % int(_data.get("round_number", 1)), Rect2(116, 251, 504, 32), 13, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var actions: VBoxContainer = _vbox(Rect2(120, 307, 496, 264), 9)
	if completed:
		_button(actions, "sandbox:next", "Nächste Runde", 43, true, int(_data.get("round_number", 1)) >= 20)
	_button(actions, "sandbox:restart", "Runde wiederholen" if completed else "Runde neu starten", 43, not completed)
	_button(actions, "sandbox:open", "Sandbox-Menü öffnen · F1", 43)
	_button(actions, "sandbox:select", "Zur Rundenauswahl", 43)
	_button(actions, "sandbox:exit", "Sandbox verlassen", 43)


func update_shop_context(data: Dictionary) -> void:
	if _screen != "shop" or shop_view == null or not is_instance_valid(shop_view):
		return
	var previous_focus: Control = get_viewport().gui_get_focus_owner()
	_data.merge(data, true)
	shop_view.update_shop(_data)
	action_buttons = shop_view.action_buttons.duplicate()
	_focus_controls.assign(shop_view.focus_controls)
	_wire_focus()
	if is_instance_valid(previous_focus) and previous_focus is BaseButton and previous_focus.disabled:
		_focus_default("next_round", "shop")
	_apply_viewport_layout()


func close_shop(callback: Callable) -> bool:
	if _screen != "shop" or shop_view == null or not is_instance_valid(shop_view):
		return false
	return shop_view.play_close(callback)


func _roguelike_game_over_menu() -> void:
	if not _data.get("run_statistics", {}).is_empty():
		_run_summary(false)
		return
	_panel(Rect2(88, 132, 560, 462))
	_label(_content, "DER DURCHLAUF IST BEENDET", Rect2(120, 149, 496, 22),
		11, CORAL, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Game Over", Rect2(120, 178, 496, 52), 36, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_stat_card(Rect2(120, 253, 240, 76), "ERREICHTE RUNDE", "%d / %d" % [
		int(_data.get("round_number", 1)), int(_data.get("round_count", 20))], CYAN)
	_stat_card(Rect2(376, 253, 240, 76), "RUNDEN ABGESCHLOSSEN", "%d / %d" % [
		int(_data.get("completed_rounds", 0)), int(_data.get("round_count", 20))], TEXT)
	_stat_card(Rect2(120, 341, 240, 76), "ÄPFEL GESAMMELT", str(int(_data.get("total_apples", 0))), MINT,
		"apple", "RunTotalApplesIcon")
	_stat_card(Rect2(376, 341, 240, 76), "APFELGUTHABEN", str(int(_data.get("balance", 0))), CYAN,
		"currency", "RunBalanceIcon")
	var actions: VBoxContainer = _vbox(Rect2(120, 441, 496, 112), 12)
	_button(actions, "restart", "Neuer Durchlauf", 52, true)
	_button(actions, "main", "Hauptmenü", 48)


func _victory_menu() -> void:
	if not _data.get("run_statistics", {}).is_empty():
		_run_summary(true)
		return
	if bool(_data.get("final_boss_victory", false)):
		_final_boss_victory_menu()
		return
	_panel(Rect2(104, 132, 528, 472), Color("102c2b"))
	_label(_content, "ROGUELIKE · DURCHLAUF GESCHAFFT", Rect2(128, 150, 480, 24),
		11, Color("ffd58a"), true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "SIEG!", Rect2(128, 179, 480, 78), 58, MINT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Du hast alle 20 Runden überlebt!", Rect2(128, 266, 480, 32),
		20, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Abgeschlossene Runden: %d / %d" % [int(_data.get("completed_rounds", 20)),
		int(_data.get("round_count", 20))], Rect2(128, 306, 480, 30),
		16, Color("c2d9d4"), false, HORIZONTAL_ALIGNMENT_CENTER)
	_stat_card(Rect2(136, 357, 224, 78), "ÄPFEL GESAMMELT", str(int(_data.get("total_apples", 0))), MINT,
		"apple", "VictoryTotalApplesIcon")
	_stat_card(Rect2(376, 357, 224, 78), "APFELGUTHABEN", str(int(_data.get("balance", 0))), Color("ffd58a"),
		"currency", "VictoryBalanceIcon")
	var actions: VBoxContainer = _vbox(Rect2(136, 459, 464, 112), 12)
	_button(actions, "restart", "Erneut spielen", 52, true)
	_button(actions, "main", "Hauptmenü", 48)


func _final_boss_victory_menu() -> void:
	_panel(Rect2(72, 126, 592, 484), Color("102c2b"))
	var title: Label = _label(_content, "ROGUELIKE ABGESCHLOSSEN", Rect2(96, 150, 544, 34), 24,
		Color("ffd58a"), true, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "FinalVictoryTitle"
	_label(_content, "SIEG!", Rect2(96, 188, 544, 72), 56, MINT, true, HORIZONTAL_ALIGNMENT_CENTER)
	var summary: Label = _label(_content, "ALLE 20 RUNDEN ÜBERLEBT!", Rect2(96, 268, 544, 34), 23,
		TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	summary.name = "FinalVictorySummary"
	_label(_content, "Die Chaos-Hydra ist aufgelöst. Dein Durchlauf ist geschafft.",
		Rect2(96, 310, 544, 28), 14, Color("c2d9d4"), false, HORIZONTAL_ALIGNMENT_CENTER)
	_stat_card(Rect2(104, 358, 256, 78), "ÄPFEL GESAMMELT", str(int(_data.get("total_apples", 0))), MINT,
		"apple", "VictoryTotalApplesIcon")
	_stat_card(Rect2(376, 358, 256, 78), "APFELGUTHABEN", str(int(_data.get("balance", 0))), Color("ffd58a"),
		"currency", "VictoryBalanceIcon")
	var actions: VBoxContainer = _vbox(Rect2(104, 462, 528, 112), 12)
	_button(actions, "restart", "Erneut spielen", 52, true)
	_button(actions, "main", "Hauptmenü", 48)


func _run_summary(won: bool) -> void:
	var stats: Dictionary = _data["run_statistics"]
	var accent: Color = MINT if won else CORAL
	_panel(Rect2(72, 96, 592, 550), Color("102c2b") if won else Color("18172e"))
	_label(_content, "ROGUELIKE · RUN-ZUSAMMENFASSUNG", Rect2(104, 115, 528, 22),
		12, accent, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Sieg!" if won else "Game Over", Rect2(104, 145, 528, 64),
		46, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	var seconds := int(stats.get("seconds", 0))
	_stat_card(Rect2(104, 224, 256, 78), "ERREICHTE RUNDE", "%d / 20" % int(stats.round), accent)
	_stat_card(Rect2(376, 224, 256, 78), "ÜBERLEBENSZEIT", "%d:%02d" % [floori(seconds / 60.0), seconds % 60], CYAN)
	_stat_card(Rect2(104, 314, 256, 78), "NORMALE ÄPFEL / GOLDÄPFEL",
		"%d / %d" % [int(stats.normal_apples), int(stats.gold_apples)], MINT, "apple", "SummaryApplesIcon")
	_stat_card(Rect2(376, 314, 256, 78), "GEGNER / BOSSE BESIEGT",
		"%d / %d" % [int(stats.enemies), int(stats.bosses)], CYAN)
	_label(_content, "Fähigkeiten: %d manuell · %d automatisch    |    Treffer: %d" %
		[int(stats.manual), int(stats.automatic), int(stats.hits)], Rect2(104, 401, 528, 26),
		15, TEXT, false, HORIZONTAL_ALIGNMENT_CENTER)
	var difficulty_label: String = {"easy": "Einfach", "normal": "Normal", "hard": "Schwer", "extreme": "Extrem"}.get(stats.difficulty, "")
	_label(_content, "%s · %s    |    %d Äpfel verdient" %
		[difficulty_label, Catalog.background(str(stats.world)).label, int(stats.earned)], Rect2(104, 430, 528, 24),
		14, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var cause: String = {"wall": "Wand", "self": "Selbstkollision", "enemy_hazard": "Gegnerangriff",
		"enemy": "Gegner"}.get(stats.cause, str(stats.cause).replace("_", " ").capitalize())
	var status: String = str(_data.get("statistics_error", ""))
	if status.is_empty():
		status = "Alle 20 Runden überlebt" if won else "Todesursache: " + cause
		if won and not str(_data.get("event_reward_notice", "")).is_empty(): status = _data.event_reward_notice
	_label(_content, status, Rect2(104, 460, 528, 26), 15, accent, true, HORIZONTAL_ALIGNMENT_CENTER)
	if bool(stats.get("partial", false)):
		_label(_content, "Statistik ab Fortsetzung des älteren Spielstands", Rect2(104, 612, 528, 22),
			11, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var actions: VBoxContainer = _vbox(Rect2(104, 501, 528, 112), 12)
	_button(actions, "restart", "Erneut spielen" if won else "Neuer Durchlauf", 52, true)
	_button(actions, "main", "Hauptmenü", 48)


func _stat_card(rect: Rect2, heading: String, value: String, color: Color,
		icon_kind: String = "", icon_name: String = "") -> void:
	_panel(rect, Color("0b1726"))
	_label(_content, heading, Rect2(rect.position + Vector2(14, 8), Vector2(rect.size.x - 28, 20)),
		11, MUTED, true)
	var value_x: float = 13.0
	if not icon_kind.is_empty():
		_counter_icon(icon_name, icon_kind, rect.position + Vector2(14, 37))
		value_x = 44.0
	var number: Label = _label(_content, value, Rect2(rect.position + Vector2(value_x, 29), Vector2(rect.size.x - value_x - 13, 37)),
		26, color, true)
	if not icon_name.is_empty():
		var value_name: String = icon_name.trim_suffix("Icon")
		number.name = value_name if value_name.ends_with("Value") else value_name + "Value"


func _counter_icon(identifier: String, icon_kind: String, icon_position: Vector2) -> Control:
	var icon = AppleIcon.new()
	icon.name = identifier
	icon.kind = icon_kind
	_content.add_child(icon)
	_place(icon, Rect2(icon_position, Vector2(22, 22)))
	return icon


func _draw_victory_celebration() -> void:
	# A fixed set of sparks: no extra nodes, gameplay particles or growing lists.
	for index in range(18):
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var phase: float = float(index) * 1.91
		var position := Vector2(368.0 + side * (290.0 + sin(_time * 0.6 + phase) * 16.0),
			140.0 + fposmod(float(index) * 31.0 - _time * 13.0, 460.0))
		var color: Color = MINT if index % 3 == 0 else Color("ffd58a")
		color.a = 0.35 + (sin(_time * 1.3 + phase) + 1.0) * 0.2
		draw_circle(position, 2.0 + float(index % 3), color, true, -1.0, true)


func _game_over_menu() -> void:
	_panel(Rect2(88, 118, 560, 496))
	var won: bool = bool(_data.get("won", false))
	_label(_content, "ALLE FELDER BELEGT" if won else "NEUE RUNDE. NEUE CHANCE.",
		Rect2(120, 136, 496, 22), 11, MINT if won else CORAL, true, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_content, "Perfekte Runde!" if won else "Game Over",
		Rect2(120, 163, 496, 52), 36, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	for entry in [[120, "DEINE PUNKTE", str(int(_data.get("score", 0))), MINT],
			[376, "BESTLEISTUNG", _record_text(), CYAN]]:
		var x: float = float(entry[0])
		_panel(Rect2(x, 228, 240, 73), Color("0b1726"))
		_label(_content, str(entry[1]), Rect2(x + 16, 236, 210, 20), 11, MUTED, true)
		_label(_content, str(entry[2]), Rect2(x + 15, 256, 210, 34), 22, entry[3], true)
	_label(_content, "DEIN NAME FÜR DIE BESTENLISTE", Rect2(120, 310, 496, 24), 11, MUTED, true)
	name_input = LineEdit.new()
	name_input.name = "name"
	name_input.placeholder_text = "Dein Name"
	name_input.max_length = 16
	name_input.caret_blink = true
	name_input.keep_editing_on_text_submit = true
	name_input.editable = not bool(_data.get("saved", false))
	_updating_name = true
	name_input.text = str(_data.get("player_name", ""))
	_updating_name = false
	_content.add_child(name_input)
	_place(name_input, Rect2(120, 338, 496, 52))
	name_input.text_changed.connect(_on_name_changed)
	name_input.text_submitted.connect(func(_value: String) -> void: action_requested.emit("save"))
	name_input.gui_input.connect(_name_gui_input)
	if name_input.editable:
		_focus_controls.append(name_input)
	else:
		name_input.focus_mode = Control.FOCUS_NONE
	var save_box: VBoxContainer = _vbox(Rect2(120, 404, 496, 50), 0)
	var saved: bool = bool(_data.get("saved", false))
	_button(save_box, "save", "Gespeichert" if saved else "Punktestand speichern", 50, not saved, saved)
	var message: String = str(_data.get("message", ""))
	if not message.is_empty():
		_wrapped(message, Rect2(120, 463, 496, 42), CORAL if bool(_data.get("message_error", false)) else MINT)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 16)
	_content.add_child(pair)
	_place(pair, Rect2(120, 511, 496, 50))
	_button(pair, "restart", "Neu starten", 50)
	_button(pair, "main", "Hauptmenü", 50)
	var hint: String = "Speichern ist freiwillig. Vor Neustart oder Hauptmenü speichern; sonst wird diese Runde verworfen."
	if saved:
		hint = "Dein Ergebnis ist gespeichert. Du kannst neu starten oder zum Hauptmenü zurückkehren."
	_wrapped(hint, Rect2(120, 575, 496, 38))


func _section_title(eyebrow: String, title: String, description: String) -> void:
	_label(_content, eyebrow, Rect2(33, 97, 670, 20), 11, CYAN, true)
	var heading := _label(_content, title, Rect2(30, 119, 674, 50), 36, TEXT, true)
	if bool(_data.get("background_animations", true)):
		heading.scale = Vector2.ONE * 0.965
		heading.create_tween().tween_property(heading, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_label(_content, description, Rect2(32, 172, 672, 26), 16, MUTED)


func _highscores_menu() -> void:
	_section_title("DIE BESTEN RUNDEN", "Dein Name. Dein Rekord.",
		"Die zehn besten Ergebnisse auf diesem Gerät.")
	_panel(Rect2(32, 210, 672, 320))
	var table: VBoxContainer = _vbox(Rect2(48, 222, 640, 296), 0)
	var header: HBoxContainer = _score_row(table, 27)
	_row_label(header, "PLATZ", 48, 11, MUTED, false)
	_row_label(header, "NAME", 0, 11, MUTED, true)
	_row_label(header, "PUNKTE", 90, 11, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_row_label(header, "DATUM (UTC)", 134, 11, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var separator := HSeparator.new()
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var separator_style: StyleBoxFlat = _style(BORDER, 0, BORDER, 0)
	separator_style.content_margin_left = 0.0
	separator_style.content_margin_right = 0.0
	separator_style.content_margin_top = 0.0
	separator_style.content_margin_bottom = 0.0
	separator.add_theme_stylebox_override("separator", separator_style)
	separator.add_theme_constant_override("separation", 1)
	separator.custom_minimum_size.y = 1
	table.add_child(separator)
	var scores: Array = _data.get("scores", [])
	for index in range(mini(10, scores.size())):
		var score: Dictionary = scores[index]
		var row: HBoxContainer = _score_row(table, 26)
		var color: Color = MINT if index == 0 else MUTED
		_row_label(row, "%02d" % (index + 1), 48, 13, color)
		_row_label(row, str(score.get("name", "")), 0, 16, TEXT, true)
		_row_label(row, str(int(score.get("score", 0))), 90, 18, MINT if index == 0 else TEXT,
			false, HORIZONTAL_ALIGNMENT_RIGHT)
		_row_label(row, _date(str(score.get("created_at", ""))), 134, 13, MUTED,
			false, HORIZONTAL_ALIGNMENT_RIGHT)
	if scores.is_empty():
		_label(_content, "Die Liste wartet auf dich.", Rect2(64, 322, 608, 44), 22, TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
		_label(_content, "Beende eine Runde und speichere deinen Namen.", Rect2(64, 370, 608, 30),
			13, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var back: VBoxContainer = _vbox(Rect2(32, 552, 672, 54), 0)
	_button(back, "main", "Zurück zum Hauptmenü", 54)


func _score_row(parent: Node, height: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = height
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _row_label(parent: Node, text: String, width: float, font_size: int, color: Color,
		expand: bool = false, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label: Label = _label(parent, text, Rect2(0, 0, width, 26), font_size, color, false, alignment)
	label.custom_minimum_size = Vector2(width, 26)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _settings_menu() -> void:
	_section_title("EINSTELLUNGEN", "Dein Spiel. Dein Tempo.",
		"Passe Schwierigkeit, Effekte, Anzeige und Steuerung an.")
	var choices: Array = [
		["easy", "Einfach"],
		["normal", "Normal"],
		["hard", "Schwer"],
		["extreme", "Extrem"],
	]
	_settings_heading("SCHWIERIGKEIT", _difficulty_label(), 226)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_content.add_child(row)
	_place(row, Rect2(32, 250, 672, 48))
	for choice in choices:
		var identifier: String = str(choice[0])
		var active: bool = str(_data.get("difficulty", "normal")) == identifier
		var button: Button = _button(row, identifier, "", 48)
		var tempo := "%d ms / Feld" % roundi(Difficulty.PLAYER_STEP_SECONDS[identifier] * 1000)
		button.tooltip_text = "%s · %s" % [choice[1], tempo]
		_selection_style(button, active)
		var content_width: float = (672.0 - 12.0 * (choices.size() - 1)) / choices.size() - 16.0
		_label(button, str(choice[1]) + ("  ●" if active else ""), Rect2(8, 4, content_width, 23),
			15, MINT if active else TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
		_label(button, tempo, Rect2(8, 26, content_width, 17), 11, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	var animation_row := HBoxContainer.new()
	animation_row.add_theme_constant_override("separation", 12)
	_content.add_child(animation_row)
	_place(animation_row, Rect2(32, 342, 672, 34))
	var enabled: bool = bool(_data.get("background_animations", true))
	var animation_button: Button = _button(animation_row, "background_animations",
		"Hintergrundanimationen: " + ("Ein" if enabled else "Aus"), 34)
	animation_button.icon = Comic.texture("ui/controls/toggle_on.png" if enabled else "ui/controls/toggle_off.png")
	animation_button.add_theme_constant_override("icon_max_width", 28)
	animation_button.add_theme_font_size_override("font_size", 13)
	animation_button.tooltip_text = "Nur die dekorative Umgebung wird bewegt. Diese Einstellung wird gespeichert."
	_selection_style(animation_button, enabled)
	var skin_effects: bool = bool(_data.get("skin_effects", true))
	var effects_button: Button = _button(animation_row, "skin_effects",
		"Skin-Effekte: " + ("Ein" if skin_effects else "Aus"), 34)
	effects_button.icon = Comic.texture("ui/controls/toggle_on.png" if skin_effects else "ui/controls/toggle_off.png")
	effects_button.add_theme_constant_override("icon_max_width", 28)
	effects_button.add_theme_font_size_override("font_size", 13)
	effects_button.tooltip_text = "Dezente Skin-Akzente. Konturen und Muster bleiben auch ohne Effekte sichtbar."
	_selection_style(effects_button, skin_effects)
	var back := HBoxContainer.new()
	back.add_theme_constant_override("separation", 12)
	_content.add_child(back)
	_place(back, Rect2(32, 404, 672, 42))
	for pair in [["ability_keys", "Tastenbelegung  →"], ["graphics", "Grafik & Anzeige"],
			["audio", "Audio"], ["main", "Hauptmenü"]]:
		var button := _button(back, str(pair[0]), str(pair[1]), 42)
		button.add_theme_font_size_override("font_size", 13)


func _ability_keys_menu() -> void:
	_section_title("TASTENBELEGUNG", "Deine Fähigkeiten. Deine Tasten.",
		"Taste ändern oder Automatik pro Fähigkeit ein- und ausschalten.")
	_panel(Rect2(32, 190, 672, 386))
	for index in range(AbilityCatalog.BINDABLE_IDS.size()):
		var id: String = AbilityCatalog.BINDABLE_IDS[index]
		var y: float = 202.0 + index * 42.0
		_label(_content, AbilityCatalog.LABELS[id], Rect2(52, y, 300, 34), 15, TEXT, true)
		var button := _button(_content, "bind_select:" + id, AbilityCatalog.key_label(id), 34)
		var has_auto: bool = id in AbilityCatalog.AUTO_IDS
		_place(button, Rect2(390, y, 150 if has_auto else 286, 34))
		if has_auto:
			var enabled: bool = bool(_data.get("auto_abilities", {}).get(id, true))
			var toggle := _button(_content, "auto_toggle:" + id, "AUTO AN" if enabled else "AUTO AUS", 34)
			_place(toggle, Rect2(550, y, 126, 34))
			_selection_style(toggle, enabled)
	_keybind_status = _label(_content, str(_data.get("keybind_message", "")),
		Rect2(48, 548, 640, 22), 12, MINT)
	_keybind_status.clip_text = true
	_keybind_status.tooltip_text = _keybind_status.text
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	_content.add_child(actions)
	_place(actions, Rect2(32, 620, 672, 42))
	_button(actions, "bind_reset", "Auf Standard zurücksetzen", 42)
	_button(actions, "settings", "Zurück zu den Einstellungen", 42)


func begin_key_capture(id: String) -> void:
	if id not in AbilityCatalog.BINDABLE_IDS:
		return
	_key_capture_id = id
	var button: Button = action_buttons.get("bind_select:" + id)
	if button != null:
		button.text = "Taste drücken …"
	if is_instance_valid(_keybind_status):
		_keybind_status.text = "Taste drücken · Escape bricht ab"
		_keybind_status.tooltip_text = _keybind_status.text


func is_capturing_key() -> bool:
	return not _key_capture_id.is_empty()


func _input(event: InputEvent) -> void:
	if _key_capture_id.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var id: String = _key_capture_id
	_key_capture_id = ""
	get_viewport().set_input_as_handled()
	var button: Button = action_buttons.get("bind_select:" + id)
	if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
		if button != null:
			button.text = AbilityCatalog.key_label(id)
		if is_instance_valid(_keybind_status):
			_keybind_status.text = "Tastenwahl abgebrochen."
		return
	if AbilityCatalog.is_protected_key(event.keycode) or AbilityCatalog.is_protected_key(event.physical_keycode):
		if button != null:
			button.text = AbilityCatalog.key_label(id)
		if is_instance_valid(_keybind_status):
			_keybind_status.text = "Bewegungs-, Pause- und Systemtasten sind geschützt."
		return
	var keycode: int = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	action_requested.emit.call_deferred("bind_set:%s:%d" % [id, keycode])


func _audio_menu() -> void:
	_section_title("AUDIO", "Dein Sound. Dein Spiel.",
		"Musik und Effekte lassen sich unabhängig anpassen.")
	audio_view = AudioSettingsView.new()
	audio_view.name = "AudioSettings"
	_content.add_child(audio_view)
	_place(audio_view, Rect2(32, 217, 672, 392))
	audio_view.action_requested.connect(func(action: String) -> void: action_requested.emit(action))
	for control in audio_view.focus_controls:
		_focus_controls.append(control)
		control.focus_entered.connect(func() -> void: ui_sound_requested.emit("ui_select"))
		control.mouse_entered.connect(func() -> void: ui_sound_requested.emit("ui_select"))
	audio_view.update_settings(_data.get("audio", {}))
	var back: VBoxContainer = _vbox(Rect2(32, 630, 672, 42))
	_button(back, "audio_back", "Zurück", 42)


func update_audio_context(data: Dictionary) -> void:
	_data = data.duplicate(true)
	if is_instance_valid(audio_view): audio_view.update_settings(data.get("audio", {}))


func _graphics_menu() -> void:
	_section_title("GRAFIK & ANZEIGE", "Mehr Raum fürs Spiel.",
		"Änderungen werden gespeichert · F11 wechselt den Vollbildmodus.")
	var mode: String = str(_data.get("display_mode", "windowed"))
	_settings_heading("ANZEIGEMODUS", _display_mode_label(mode), 215)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 12)
	_content.add_child(modes)
	_place(modes, Rect2(32, 243, 672, 76))
	for entry in [["windowed", "Fenster", "Grösse frei ändern"],
		["borderless", "Randlos", "Vollbild am Desktop"],
		["exclusive", "Exklusiv", "Plattformabhängig"]]:
		var supported: bool = str(entry[0]) != "exclusive" or bool(_data.get("exclusive_supported", true))
		var button: Button = _button(modes, "display_mode:" + str(entry[0]), "", 76, false, not supported)
		_selection_style(button, mode == str(entry[0]))
		_label(button, str(entry[1]), Rect2(12, 12, 190, 27), 18,
			MINT if mode == str(entry[0]) else TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
		_label(button, str(entry[2]) if supported else "Nicht verfügbar",
			Rect2(8, 43, 198, 21), 12, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
		button.tooltip_text = _display_mode_label(str(entry[0])) if supported else "Auf dieser Plattform nicht unterstützt."
	var resolution: String = str(_data.get("display_resolution", "1280x720"))
	_settings_heading("FENSTERAUFLÖSUNG", resolution.replace("x", " × "), 341)
	var resolutions: Array = _data.get("display_resolutions", ["960x720", "1280x720", "1600x900", "1920x1080"])
	# Two rows keep every available choice readable at the minimum UI size.
	var cell_width: float = (672.0 - 24.0) / 3.0
	for index in range(resolutions.size()):
		var identifier: String = str(resolutions[index])
		var choice: Button = _button(_content, "resolution:" + identifier, identifier.replace("x", " × "), 42)
		choice.add_theme_font_size_override("font_size", 15)
		_place(choice, Rect2(32.0 + (index % 3) * (cell_width + 12.0), 369.0 + (index / 3) * 52.0, cell_width, 42))
		_selection_style(choice, resolution == identifier)
		choice.tooltip_text = "Gespeicherte Fenstergrösse · wird beim Fenstermodus verwendet."
	var enabled: bool = bool(_data.get("vsync", true))
	_settings_heading("BILDSYNCHRONISATION", "Ein" if enabled else "Aus", 485)
	var sync := HBoxContainer.new()
	sync.add_theme_constant_override("separation", 12)
	_content.add_child(sync)
	_place(sync, Rect2(32, 511, 672, 44))
	for value in [true, false]:
		var button: Button = _button(sync, "vsync:" + ("on" if value else "off"), "VSync " + ("Ein" if value else "Aus"), 44)
		button.icon = Comic.texture("ui/controls/toggle_on.png" if value else "ui/controls/toggle_off.png")
		button.add_theme_constant_override("icon_max_width", 28)
		_selection_style(button, enabled == value)
	var rhythm_enabled: bool = bool(_data.get("music_sync_effects", true))
	var rhythm_button: Button = _button(sync, "music_sync_effects", "Musiksynchronisierte Effekte · " + ("Ein" if rhythm_enabled else "Aus"), 44)
	rhythm_button.icon = Comic.texture("ui/controls/toggle_on.png" if rhythm_enabled else "ui/controls/toggle_off.png")
	rhythm_button.add_theme_constant_override("icon_max_width", 28)
	rhythm_button.size_flags_stretch_ratio = 2.0
	rhythm_button.add_theme_font_size_override("font_size", 13)
	rhythm_button.tooltip_text = "Dezente Musikimpulse in Feuer, Licht und Effekten. Beeinflusst weder Spieltempo noch Kollisionen."
	_selection_style(rhythm_button, rhythm_enabled)
	var error: String = str(_data.get("display_error", ""))
	_wrapped(error if not error.is_empty() else "VSync stimmt die Bildausgabe auf den Bildschirm ab. Fenstergrössen bleiben proportional.",
		Rect2(34, 570, 668, 38), CORAL if not error.is_empty() else MUTED, 13)
	var back: VBoxContainer = _vbox(Rect2(32, 630, 672, 42), 0)
	_button(back, "settings", "Zurück zu den Einstellungen", 42)


func _display_mode_label(identifier: String) -> String:
	match identifier:
		"borderless":
			return "Randloser Vollbildmodus"
		"exclusive":
			return "Exklusiver Vollbildmodus"
	return "Fenstermodus"


func _skins_menu() -> void:
	var skin_id: String = str(_data.get("skin_id", "classic"))
	var background_id: String = str(_data.get("background_id", "classic"))
	var page: String = str(_data.get("skin_page", "gallery"))
	_section_title("DESIGN", "Skins", "Aktiv: %s  ·  %s" % [Catalog.skin(skin_id).label, Catalog.background(background_id).label])
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content.add_child(tabs)
	_place(tabs, Rect2(32, 205, 672, 32))
	for entry in [["gallery", "Schlangen"], ["worlds", "Welten"], ["color", "Klassische Farbe"]]:
		_selection_style(_button(tabs, "skins:" + entry[0], entry[1], 32), page == entry[0])
	match page:
		"worlds":
			for i in range(Catalog.BACKGROUND_IDS.size()):
				var id: String = Catalog.BACKGROUND_IDS[i]
				_look_card("background:" + id, str(Catalog.background(id).label), id == background_id,
					skin_id, id, Rect2(32 + (i % 3) * 228, 250 + (i / 3) * 178, 216, 166), false)
		"color":
			_color_controls(52.0)
			var preview = Preview.new()
			preview.skin_id = skin_id if skin_id in Catalog.LEGACY_SKIN_IDS else "classic"
			preview.background_id = background_id
			preview.snake_color = _current_snake_color()
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content.add_child(preview)
			_preview_controls.append(preview)
			_place(preview, Rect2(32, 342, 672, 262))
		_:
			for i in range(Catalog.THEMED_SKIN_IDS.size()):
				var id: String = Catalog.THEMED_SKIN_IDS[i]
				_look_card("skin:" + id, str(Catalog.skin(id).label), id == skin_id, id, background_id,
					Rect2(32 + (i % 4) * 171, 248 + (i / 4) * 94, 159, 87))
			_label(_content, "KLASSISCHE MUSTER", Rect2(34, 530, 668, 20), 11, MUTED, true)
			for i in range(Catalog.LEGACY_SKIN_IDS.size()):
				var id: String = Catalog.LEGACY_SKIN_IDS[i]
				_look_card("skin:" + id, str(Catalog.skin(id).label), id == skin_id, id, background_id,
					Rect2(32 + i * 136, 553, 128, 76))
	_button(_vbox(Rect2(32, 642, 672, 38), 0), "main", "Zurück ins Hauptmenü", 38)


func _look_card(action: String, title: String, active: bool, skin: String, world: String,
		rect: Rect2, show_snake: bool = true) -> void:
	var button := _button(_content, action, "", rect.size.y)
	_place(button, rect)
	button.tooltip_text = title + (" · ausgewählt" if active else " · auswählen")
	_selection_style(button, active)
	var preview = Preview.new()
	preview.name = "SkinPreview" if show_snake else "ThemePreview"
	preview.skin_id = skin
	preview.background_id = world
	preview.show_snake = show_snake
	preview.snake_color = _current_snake_color()
	preview.skin_effects_enabled = bool(_data.get("skin_effects", true))
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(preview)
	_preview_controls.append(preview)
	var title_y := rect.size.y - 23.0
	_place(preview, Rect2(3, 3, rect.size.x - 6, title_y - 4))
	if active and bool(_data.get("background_animations", true)):
		preview.pivot_offset = preview.size * 0.5
		preview.scale = Vector2.ONE * 0.95
		preview.create_tween().tween_property(preview, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_label(button, ("✓  " if active else "") + title, Rect2(3, title_y, rect.size.x - 6, 21),
		13, MINT if active else TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)


func _color_controls(offset_y: float) -> void:
	var themed: bool = str(_data.get("skin_id", "classic")) not in Catalog.LEGACY_SKIN_IDS
	_label(_content, "KLASSISCHE FARBE" if themed else "SCHLANGENFARBE", Rect2(34, 204 + offset_y, 330, 20), 11, MUTED, true)
	_color_label = _label(_content, "", Rect2(364, 204 + offset_y, 338, 20), 13, MINT, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var swatches := HBoxContainer.new()
	swatches.add_theme_constant_override("separation", 8)
	_content.add_child(swatches)
	_place(swatches, Rect2(32, 228 + offset_y, 304, 38))
	for identifier in Catalog.COLOR_PRESET_IDS:
		var item: Dictionary = Catalog.COLOR_PRESETS[identifier]
		var button: Button = _button(swatches, "color:" + identifier, "", 38)
		button.tooltip_text = str(item["label"]) + " · #" + Color(item["color"]).to_html(false).to_upper()
		button.text = ""
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, Comic.stylebox("ui/controls/color_swatch_frame.png"))
		var color_fill := ColorRect.new()
		color_fill.name = "SwatchColor"
		color_fill.color = item["color"]
		color_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(color_fill)
		_place(color_fill, Rect2(5, 5, 28, 28))
		var frame := TextureRect.new()
		frame.name = "SwatchFrame"
		frame.texture = Comic.texture("ui/controls/color_swatch_frame.png")
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(frame)
		_place(frame, Rect2(Vector2.ZERO, Vector2(38, 38)))
		var check := _label(button, "", Rect2(3, 2, 32, 34), 22, Color.WHITE, true,
			HORIZONTAL_ALIGNMENT_CENTER)
		check.name = "SwatchSelected"
		_color_swatches[identifier] = button
	color_picker = ColorPickerButton.new()
	color_picker.name = "FreeColorPicker"
	color_picker.edit_alpha = false
	color_picker.get_picker().edit_intensity = false
	color_picker.get_picker().presets_visible = false
	color_picker.color = _current_snake_color()
	color_picker.focus_mode = Control.FOCUS_ALL
	color_picker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	color_picker.add_theme_font_size_override("font_size", 15)
	color_picker.tooltip_text = "Farbe der klassischen Muster wählen. Themen-Skins behalten ihre eigene Palette; deine Wunschfarbe bleibt gespeichert."
	_content.add_child(color_picker)
	_place(color_picker, Rect2(348, 228 + offset_y, 356, 38))
	_custom_color_text = _label(color_picker, "Eigene Farbe wählen …", Rect2(12, 0, 332, 38),
		15, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	# An opaque popup separates the native RGB/HSV controls from menu content.
	var popup_theme := theme.duplicate() as Theme
	popup_theme.set_stylebox("panel", "PopupPanel", Comic.stylebox("ui/panels/base.png"))
	color_picker.get_popup().theme = popup_theme
	_focus_controls.append(color_picker)
	color_picker.color_changed.connect(_on_color_changed)
	color_picker.popup_closed.connect(_on_color_committed)
	set_preview_color(_current_snake_color())


func _current_snake_color() -> Color:
	var value: Variant = _data.get("snake_color", Catalog.DEFAULT_SNAKE_COLOR)
	return Color(value, 1.0) if value is Color else Catalog.DEFAULT_SNAKE_COLOR


func set_preview_color(color: Color) -> void:
	var opaque := Color(color, 1.0)
	_data["snake_color"] = opaque
	if color_picker != null and is_instance_valid(color_picker):
		# Native drag/hex editing already owns the current value; avoid resetting
		# its controls or caret when the controller echoes the live preview.
		if not color_picker.color.is_equal_approx(opaque):
			_updating_color = true
			color_picker.color = opaque
			_updating_color = false
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			color_picker.add_theme_color_override(state, NAVY if opaque.get_luminance() > 0.42 else Color.WHITE)
	if _color_label != null and is_instance_valid(_color_label):
		_color_label.text = ("Klassisch: #" if str(_data.get("skin_id", "classic")) not in Catalog.LEGACY_SKIN_IDS
			else "Aktuell: #") + opaque.to_html(false).to_upper()
	if _custom_color_text != null and is_instance_valid(_custom_color_text):
		_custom_color_text.add_theme_color_override("font_color", NAVY if opaque.get_luminance() > 0.42 else Color.WHITE)
	for identifier in _color_swatches:
		var button: Button = _color_swatches[identifier]
		var swatch: Color = Catalog.COLOR_PRESETS[identifier]["color"]
		var active: bool = swatch.is_equal_approx(opaque)
		(button.get_node("SwatchColor") as ColorRect).color = swatch
		var check := button.get_node("SwatchSelected") as Label
		check.text = "✓" if active else ""
		check.add_theme_color_override("font_color", NAVY if swatch.get_luminance() > 0.42 else Color.WHITE)
	for preview in _preview_controls:
		if is_instance_valid(preview):
			preview.snake_color = opaque
			preview.queue_redraw()
	queue_redraw()


func _on_color_changed(color: Color) -> void:
	if _updating_color:
		return
	_color_pending = true
	set_preview_color(color)
	snake_color_changed.emit(Color(color, 1.0))


func _on_color_committed() -> void:
	if _color_pending:
		_color_pending = false
		snake_color_committed.emit()


func _settings_heading(title: String, selected: String, y: float) -> void:
	_label(_content, title, Rect2(34, y, 330, 20), 11, MUTED, true)
	if title.contains("HINTERGRUND"):
		_icon(_content, "worlds", Rect2(340, y + 1, 18, 18))
	elif title.contains("SKIN"):
		_icon(_content, "skins", Rect2(340, y + 1, 18, 18))
	_label(_content, "Aktuell: " + selected, Rect2(364, y, 338, 20), 13, MINT, false, HORIZONTAL_ALIGNMENT_RIGHT)


func _selection_style(button: Button, active: bool) -> void:
	if button.has_method("set_selected"):
		button.set_selected(active)


func _database_warning() -> void:
	if _screen in ["shop", "sandbox_menu", "sandbox_death", "sandbox_complete"]:
		return
	if _is_roguelike() and _screen in ["playing", "dying", "pause", "game_over", "round_complete", "victory"]:
		return
	var message: String = str(_data.get("database_error", ""))
	if _screen in ["main", "modes", "settings", "ability_keys", "graphics", "audio", "skins"]:
		var preferences_error: String = str(_data.get("preferences_error", ""))
		if not preferences_error.is_empty():
			message = preferences_error if message.is_empty() else preferences_error + " " + message
	if message.is_empty():
		return
	var playing: bool = _screen in ["playing", "dying"]
	if playing:
		# During play the responsive footer owns the warning. A fixed warning
		# inside the header would cover score cards after a resize.
		return
	var rect := Rect2(32, 43, 235, 44) if playing else Rect2(32, 618, 672, 48)
	if _screen in ["settings", "ability_keys", "graphics", "audio", "skins", "modes"]:
		# Keep the toggle accessible; use the introductory line for warnings.
		rect = Rect2(32, 171, 672, 31)
	var panel: Panel = _panel(rect, Color("301f2b"))
	panel.add_theme_stylebox_override("panel", _style(Color("301f2b"), 9, Color("6b424d")))
	if _screen in ["settings", "ability_keys", "graphics", "audio", "skins", "modes"]:
		var warning: Label = _label(_content, message,
			Rect2(rect.position + Vector2(12, 3), rect.size - Vector2(24, 6)), 11, Color("edb9bb"))
		warning.clip_text = true
		warning.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		warning.tooltip_text = message
		warning.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		_wrapped(message, Rect2(rect.position + Vector2(12, 5), rect.size - Vector2(24, 10)),
			Color("edb9bb"), 11 if playing else 13)


func _footer() -> void:
	if _screen in ["shop", "sandbox_menu"]:
		return
	var text: String = "↑ ↓ / Tab  Auswählen     ·     Enter  Bestätigen     ·     ESC  Zurück"
	match _screen:
		"main":
			text = "↑ ↓ / Tab  Auswählen     ·     Enter  Bestätigen"
		"playing":
			text = "WASD / Pfeiltasten  Bewegen     ·     ESC / P  Pause" + ("     ·     F1  Sandbox" if _is_sandbox() else "")
		"sandbox_death", "sandbox_complete":
			text = "F1  Sandbox-Menü     ·     ESC  Zurück zur Sandbox"
		"boss_finish":
			text = "MASCHINENWURM BESIEGT  ·  Abschluss läuft  ·  ESC / P  Pause"
		"final_boss_finish":
			text = "CHAOS-HYDRA AUFGELÖST  ·  Finale läuft  ·  ESC / P  Pause"
		"dying":
			text = "Durchlauf beendet · Gleich geht es weiter." if _is_roguelike() else "Runde beendet · Gleich geht es weiter."
		"pause":
			text = "↑ ↓ / Tab  Auswählen     ·     Enter  Bestätigen     ·     ESC / P  Weiter"
		"game_over":
			if _is_roguelike() or bool(_data.get("saved", false)):
				text = "↑ ↓ / Tab  Auswählen     ·     Enter  Bestätigen     ·     ESC  Menü"
			else:
				text = "Name eingeben   ·   Tab  Weiter   ·   Enter  Bestätigen   ·   ESC  Menü"
		"round_complete", "victory":
			text = "↑ ↓ / Tab  Auswählen     ·     Enter  Bestätigen     ·     ESC  Hauptmenü"
	var warning: String = str(_data.get("database_error", "")) if _screen in ["playing", "dying"] else ""
	if not warning.is_empty():
		text = "Speicherfehler · " + warning
	_footer_label = _label(_content, text, Rect2(32, 683, 672, 28), 12 if warning.is_empty() else 11,
		MUTED if warning.is_empty() else CORAL, false, HORIZONTAL_ALIGNMENT_CENTER)
	_footer_label.clip_text = true
	_footer_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_footer_label.tooltip_text = text
	_footer_label.mouse_filter = Control.MOUSE_FILTER_PASS


func _record_text() -> String:
	var record: int = int(_data.get("record", 0))
	return "—" if record < 0 or not str(_data.get("database_error", "")).is_empty() else str(record)


func _difficulty_label() -> String:
	match str(_data.get("difficulty", "normal")):
		"easy":
			return "Einfach"
		"hard":
			return "Schwer"
		"extreme":
			return "Extrem"
	return "Normal"


func _date(value: String) -> String:
	if value.length() < 10 or value.substr(4, 1) != "-" or value.substr(7, 1) != "-":
		return "—"
	return value.substr(8, 2) + "." + value.substr(5, 2) + "." + value.substr(0, 4)


func _wire_focus() -> void:
	for index in range(_focus_controls.size()):
		var current: Control = _focus_controls[index]
		var previous: Control = _focus_controls[posmod(index - 1, _focus_controls.size())]
		var next: Control = _focus_controls[(index + 1) % _focus_controls.size()]
		current.focus_previous = current.get_path_to(previous)
		current.focus_next = current.get_path_to(next)
		current.focus_neighbor_top = current.get_path_to(previous)
		current.focus_neighbor_bottom = current.get_path_to(next)


func _wire_skin_focus() -> void:
	# Tab follows every card; arrows follow the current four-column gallery grid.
	var themed: Array = Catalog.THEMED_SKIN_IDS
	var legacy: Array = Catalog.LEGACY_SKIN_IDS
	var columns: int = 4
	for index in range(themed.size()):
		var current: Control = action_buttons["skin:" + str(themed[index])]
		var row_start: int = (index / columns) * columns
		var row_size: int = mini(columns, themed.size() - row_start)
		var column: int = index - row_start
		var left: Control = action_buttons["skin:" + str(themed[row_start + posmod(column - 1, row_size)])]
		var right: Control = action_buttons["skin:" + str(themed[row_start + (column + 1) % row_size])]
		var top: Control = action_buttons["skins:gallery"] if index < columns else action_buttons["skin:" + str(themed[index - columns])]
		var bottom: Control
		if index + columns < themed.size():
			bottom = action_buttons["skin:" + str(themed[index + columns])]
		else:
			bottom = action_buttons["skin:" + str(legacy[posmod(column, legacy.size())])]
		current.focus_neighbor_left = current.get_path_to(left)
		current.focus_neighbor_right = current.get_path_to(right)
		current.focus_neighbor_top = current.get_path_to(top)
		current.focus_neighbor_bottom = current.get_path_to(bottom)
	for index in range(legacy.size()):
		var current: Control = action_buttons["skin:" + str(legacy[index])]
		var left: Control = action_buttons["skin:" + str(legacy[posmod(index - 1, legacy.size())])]
		var right: Control = action_buttons["skin:" + str(legacy[(index + 1) % legacy.size()])]
		var last_row_start: int = ((themed.size() - 1) / columns) * columns
		var last_row_size: int = mini(columns, themed.size() - last_row_start)
		var last_column: int = roundi(float(index) * float(last_row_size - 1) / float(maxi(1, legacy.size() - 1)))
		var top: Control = action_buttons["skin:" + str(themed[last_row_start + last_column])]
		current.focus_neighbor_left = current.get_path_to(left)
		current.focus_neighbor_right = current.get_path_to(right)
		current.focus_neighbor_top = current.get_path_to(top)
		current.focus_neighbor_bottom = current.get_path_to(action_buttons["main"])
	var back: Control = action_buttons["main"]
	back.focus_neighbor_top = back.get_path_to(action_buttons["skin:" + str(legacy.back())])
	back.focus_neighbor_bottom = back.get_path_to(action_buttons["skin:" + str(themed.front())])


func _focus_default(identifier: String, for_screen: String) -> void:
	if _screen != for_screen:
		return
	var target: Control
	if identifier == "name":
		target = name_input
	elif identifier == "color_picker":
		target = color_picker
	elif identifier == "audio_master" and is_instance_valid(audio_view):
		target = audio_view.sliders.get("master")
	else:
		target = action_buttons.get(identifier)
	# A fast Next action can start the shop's close transition before this
	# deferred callback runs. The closing button has already relinquished focus.
	if target != null and is_instance_valid(target) and target.is_visible_in_tree() \
			and target.focus_mode != Control.FOCUS_NONE \
			and not (target is BaseButton and target.disabled):
		target.grab_focus()
		if target is LineEdit:
			var field := target as LineEdit
			field.edit()
			field.caret_column = field.text.length()


func _name_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			# LineEdit normally consumes Escape to leave editing; our menu goes back.
			name_input.accept_event()
			action_requested.emit("main")
			return
		if event.keycode in [KEY_UP, KEY_DOWN]:
			var offset: int = -1 if event.keycode == KEY_UP else 1
			var current: int = _focus_controls.find(name_input)
			if current >= 0 and not _focus_controls.is_empty():
				var target: Control = _focus_controls[posmod(current + offset, _focus_controls.size())]
				name_input.accept_event()
				target.grab_focus()


func _on_name_changed(value: String) -> void:
	if not _updating_name:
		name_changed.emit(value)


func _draw_hero_snake() -> void:
	var drift: float = sin(_time * 1.5) * 3.0
	var origin := Vector2(534, 216 + drift)
	var points := PackedVector2Array([
		origin + Vector2(50, -15), origin + Vector2(15, -15), origin + Vector2(15, 20),
		origin + Vector2(15, 55), origin + Vector2(-20, 55), origin + Vector2(-72, 55),
	])
	var skin_id: String = str(_data.get("skin_id", "classic"))
	var skin: Dictionary = Catalog.skin(skin_id, _current_snake_color())
	var effects: bool = bool(_data.get("skin_effects", true))
	var path: PackedVector2Array = SnakeArt.skin_path(points, skin, 18.0)
	if skin.has("modular_source"):
		if _modular_hero == null: _modular_hero = ModularArt.new()
		var chunks: Array[PackedVector2Array] = [points]
		_modular_hero.draw_pose(self, chunks, skin, 34.0, 0.0)
	else:
		_hero_mesh = SnakeArt.build_skin_ribbon(path, 15.0, 85.0, skin, 1.0, [], effects, _time)
		draw_mesh(_hero_mesh, null)
		SnakeArt.draw_skin_head(self, points[0], 0.0, skin, 15.0, 0.0, effects, _time)
	var apple: Vector2 = origin + Vector2(75, -70)
	draw_circle(apple + Vector2(0, 3), 10.0, Color("9d334f"), true, -1.0, true)
	draw_circle(apple + Vector2(-3, 1), 9.0, CORAL, true, -1.0, true)
	draw_circle(apple + Vector2(3, 1), 9.0, Color("f8687d"), true, -1.0, true)
	draw_line(apple + Vector2(-5, -3), apple + Vector2(-5, 1), Color("ffcdc9"), 2.0, true)
	draw_line(apple + Vector2(0, -8), apple + Vector2(1, -15), Color("c49369"), 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		apple + Vector2(2, -14), apple + Vector2(7, -16),
		apple + Vector2(12, -13), apple + Vector2(7, -10),
	]), MINT)


func pulse_round_time() -> void:
	_time_thief_pulse = 0.45


func confirm_new_run() -> void:
	if has_node("ConfirmNewRun"): return
	var dialog := preload("res://scripts/ui/comic_modal.gd").new()
	dialog.name = "ConfirmNewRun"
	dialog.show_confirmation(self,
		func() -> void: action_requested.emit.call_deferred("confirm_new_run"),
		func() -> void: action_requested.emit.call_deferred("cancel_new_run"))



func confirm_profile_reset() -> void:
	if has_node("ConfirmProfileReset"): return
	var dialog := ConfirmationDialog.new()
	dialog.name = "ConfirmProfileReset"
	dialog.title = "Fortschritt zurücksetzen?"
	dialog.dialog_text = "Möchtest du deinen gesamten Spielfortschritt wirklich zurücksetzen? Alle Achievements, Charakterfreischaltungen, Statistiken und gespeicherten Runs dieses Profils werden gelöscht. Diese Aktion kann nicht rückgängig gemacht werden."
	dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog.get_label().custom_minimum_size = Vector2(430, 105)
	dialog.ok_button_text = "Endgültig zurücksetzen"
	dialog.cancel_button_text = "Abbrechen"
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		action_requested.emit.call_deferred("confirm_profile_reset")
		dialog.queue_free())
	dialog.canceled.connect(func() -> void:
		action_requested.emit.call_deferred("cancel_profile_reset")
		dialog.queue_free())
	dialog.popup_centered(Vector2i(620, 205))
	dialog.get_cancel_button().grab_focus()
