class_name ArcadeTheme
extends RefCounted
## Shared native theme. Uses installed system fonts; no bundled third-party assets.

const INK := Color("080a0d")
const SURFACE := Color("171b20")
const EDGE := Color("090c10")
const TEXT := Color("fff3dc")
const MUTED := Color("b9c2c2")
const MINT := Color("ffd451")
const CYAN := Color("58d9ed")
const VIOLET := Color("c78cff")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")


static func font(bold: bool = false) -> SystemFont:
	var result := SystemFont.new()
	result.font_names = PackedStringArray(["Segoe UI Variable Display", "Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
	result.font_weight = 700 if bold else 400
	return result


static func box(color: Color, radius: int = 12, border: Color = EDGE,
		border_width: int = 2) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(clampi(radius, 0, 5))
	result.border_color = border
	result.set_border_width_all(border_width)
	result.content_margin_left = 16.0
	result.content_margin_right = 16.0
	result.content_margin_top = 8.0
	result.content_margin_bottom = 8.0
	return result


static func create() -> Theme:
	var result := Theme.new()
	result.default_font = font()
	result.default_font_size = 16
	result.set_color("font_color", "Label", TEXT)
	for item in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		result.set_color(item, "Button", TEXT)
	result.set_color("font_disabled_color", "Button", Color("7d93aa"))
	result.set_font("font", "Button", font(true))
	result.set_font_size("font_size", "Button", 18)
	for type in ["Button", "OptionButton"]:
		result.set_stylebox("normal", type, Comic.button_style("normal"))
		result.set_stylebox("hover", type, Comic.button_style("hover"))
		result.set_stylebox("pressed", type, Comic.button_style("pressed"))
		result.set_stylebox("hover_pressed", type, Comic.button_style("pressed"))
		result.set_stylebox("disabled", type, Comic.button_style("disabled"))
		result.set_stylebox("focus", type, Comic.button_style("selected"))
		result.set_constant("icon_max_width", type, 28)
	result.set_icon("arrow", "OptionButton", Comic.scaled_texture("icons/navigation/down.png", 18))
	result.set_icon("updown", "SpinBox", Comic.scaled_texture("icons/navigation/up.png", 20))
	for type in ["LineEdit", "OptionButton"]:
		result.set_color("font_color", type, TEXT)
		result.set_font_size("font_size", type, 18)
	result.set_stylebox("normal", "LineEdit", Comic.stylebox("ui/controls/input.png"))
	result.set_stylebox("focus", "LineEdit", Comic.stylebox("ui/controls/input_focus.png"))
	result.set_stylebox("read_only", "LineEdit", Comic.stylebox("ui/controls/input.png"))
	result.set_color("font_uneditable_color", "LineEdit", MUTED)
	result.set_color("font_placeholder_color", "LineEdit", MUTED)
	result.set_color("caret_color", "LineEdit", MINT)
	result.set_color("selection_color", "LineEdit", Color("5d5636"))
	for type in ["Panel", "PanelContainer", "PopupPanel", "TabContainer"]:
		result.set_stylebox("panel", type, Comic.stylebox("ui/panels/base.png"))
	for type in ["TabBar", "TabContainer"]:
		result.set_stylebox("tab_unselected", type, Comic.stylebox("ui/controls/tab_normal.png"))
		result.set_stylebox("tab_hovered", type, Comic.button_style("hover", true))
		result.set_stylebox("tab_selected", type, Comic.stylebox("ui/controls/tab_selected.png"))
		result.set_stylebox("tab_focus", type, Comic.stylebox("ui/controls/tab_selected.png"))
	for type in ["CheckButton", "CheckBox"]:
		result.set_icon("checked", type, Comic.texture("ui/controls/toggle_on.png"))
		result.set_icon("unchecked", type, Comic.texture("ui/controls/toggle_off.png"))
		result.set_icon("checked_disabled", type, Comic.texture("ui/controls/toggle_on.png"))
		result.set_icon("unchecked_disabled", type, Comic.texture("ui/controls/toggle_off.png"))
		result.set_constant("icon_max_width", type, 40)
	for type in ["HSlider", "VSlider"]:
		result.set_stylebox("slider", type, Comic.stylebox("ui/controls/slider_track.png"))
		result.set_stylebox("grabber_area", type, Comic.stylebox("ui/controls/slider_track.png"))
		result.set_stylebox("grabber_area_highlight", type, Comic.stylebox("ui/controls/slider_track.png"))
		result.set_icon("grabber", type, Comic.scaled_texture("ui/controls/slider_handle.png", 32))
		result.set_icon("grabber_highlight", type, Comic.scaled_texture("ui/controls/slider_handle.png", 32))
		result.set_icon("grabber_disabled", type, Comic.scaled_texture("ui/controls/slider_handle.png", 32))
	for type in ["ProgressBar", "TextureProgressBar"]:
		result.set_stylebox("background", type, Comic.stylebox("ui/controls/progress_track.png"))
		result.set_stylebox("fill", type, Comic.stylebox("ui/controls/progress_fill.png"))
	for type in ["ScrollBar", "VScrollBar", "HScrollBar"]:
		result.set_stylebox("scroll", type, Comic.stylebox("ui/controls/scroll_track.png"))
		result.set_stylebox("grabber", type, Comic.stylebox("ui/controls/scroll_thumb.png"))
		result.set_stylebox("grabber_highlight", type, Comic.stylebox("ui/controls/scroll_thumb.png"))
		result.set_stylebox("grabber_pressed", type, Comic.stylebox("ui/controls/scroll_thumb.png"))
	return result
