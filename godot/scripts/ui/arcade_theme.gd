class_name ArcadeTheme
extends RefCounted
## Shared native theme. Uses installed system fonts; no bundled third-party assets.

const INK := Color("080d1b")
const SURFACE := Color("131d33")
const EDGE := Color("30435f")
const TEXT := Color("f1f6ff")
const MUTED := Color("a2b4cc")
const MINT := Color("70f3c2")
const CYAN := Color("79d8ff")
const VIOLET := Color("ae9aff")


static func font(bold: bool = false) -> SystemFont:
	var result := SystemFont.new()
	result.font_names = PackedStringArray(["Segoe UI Variable Display", "Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
	result.font_weight = 700 if bold else 400
	return result


static func box(color: Color, radius: int = 12, border: Color = EDGE,
		border_width: int = 1) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(radius)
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
	var normal: StyleBoxFlat = box(Color("192840"), 12)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.23)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	result.set_stylebox("normal", "Button", normal)
	result.set_stylebox("hover", "Button", box(Color("233a53"), 12, CYAN))
	result.set_stylebox("pressed", "Button", box(Color("254d51"), 12, MINT))
	result.set_stylebox("disabled", "Button", box(Color("1b293b"), 12))
	var focus: StyleBoxFlat = box(Color.TRANSPARENT, 12, MINT, 2)
	focus.draw_center = false
	result.set_stylebox("focus", "Button", focus)
	for type in ["LineEdit", "OptionButton"]:
		result.set_color("font_color", type, TEXT)
		result.set_font_size("font_size", type, 18)
		result.set_stylebox("normal", type, box(Color("0d172a"), 10))
		result.set_stylebox("focus", type, box(Color.TRANSPARENT, 10, MINT, 2))
	result.set_color("font_uneditable_color", "LineEdit", MUTED)
	result.set_color("font_placeholder_color", "LineEdit", MUTED)
	result.set_color("caret_color", "LineEdit", MINT)
	result.set_color("selection_color", "LineEdit", Color("285f57"))
	result.set_stylebox("read_only", "LineEdit", box(Color("17243a"), 10))
	result.set_stylebox("panel", "PopupPanel", box(SURFACE, 14))
	return result
