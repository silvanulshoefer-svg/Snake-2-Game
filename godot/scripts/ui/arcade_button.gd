class_name ArcadeButton
extends Button
## Small, bounded state tweens never change the control's layout or action.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")

var _state_tween: Tween
var _hovered: bool = false
var _held: bool = false
var _selected: bool = false
var _selection_tween: Tween
var _normal_style: StyleBoxTexture
var _selected_style: StyleBoxTexture
var _selection_reveal: float = 0.0:
	set(value):
		_selection_reveal = value
		queue_redraw()


func _ready() -> void:
	resized.connect(_center_pivot)
	mouse_entered.connect(func() -> void: _hovered = true; _animate_state())
	mouse_exited.connect(func() -> void: _hovered = false; _animate_state())
	focus_entered.connect(_animate_state)
	focus_exited.connect(_animate_state)
	button_down.connect(func() -> void: _held = true; _animate_state())
	button_up.connect(func() -> void: _held = false; _animate_state())
	_center_pivot()
	var compact: bool = custom_minimum_size.y > 0.0 and custom_minimum_size.y <= 48.0
	var default_styles := {
		"normal": Comic.button_style("normal", compact),
		"hover": Comic.button_style("hover", compact),
		"pressed": Comic.button_style("pressed", compact),
		"disabled": Comic.button_style("disabled", compact),
		"focus": Comic.button_style("selected", compact),
	}
	for state in default_styles:
		if has_theme_stylebox_override(state):
			default_styles[state] = get_theme_stylebox(state)
	_normal_style = default_styles.normal as StyleBoxTexture
	_selected_style = Comic.button_style("selected", compact)
	for state in default_styles:
		add_theme_stylebox_override(state, default_styles[state])
	_apply_selection_style()


func _center_pivot() -> void:
	pivot_offset = size * 0.5


func set_selected(value: bool) -> void:
	_selected = value
	_apply_selection_style()
	if _selection_tween != null and _selection_tween.is_valid():
		_selection_tween.kill()
	_selection_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_selection_tween.tween_property(self, "_selection_reveal", 1.0 if value else 0.0, 0.24)


func _apply_selection_style() -> void:
	if _normal_style == null:
		return
	add_theme_stylebox_override("normal", _selected_style if _selected else _normal_style)


func _draw() -> void:
	if _selection_reveal <= 0.0 or size.x < 40.0:
		return
	var length: float = minf(size.x - 32.0, 84.0) * _selection_reveal
	var center := Vector2(size.x * 0.5, size.y - 4.0)
	draw_line(center - Vector2(length * 0.5, 0), center + Vector2(length * 0.5, 0),
		Color(0.44, 0.95, 0.76, 0.65 * _selection_reveal), 2.0, true)


func _animate_state() -> void:
	if disabled:
		return
	if _state_tween != null and _state_tween.is_valid():
		_state_tween.kill()
	var target: float = 0.968 if _held else (1.014 if _hovered else 1.0)
	_state_tween = create_tween().set_parallel(true)
	_state_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_state_tween.tween_property(self, "scale", Vector2.ONE * target, 0.07 if _held else 0.15)
	_state_tween.tween_property(self, "self_modulate", Color(1.06, 1.06, 1.06) if has_focus() or _hovered else Color.WHITE, 0.14)
