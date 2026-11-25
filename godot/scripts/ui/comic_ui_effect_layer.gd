extends Control
## Bounded, one-shot presentation for the supplied six-frame UI effects.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const FRAMES_PER_SECOND := 12.0
const FRAME_COUNT := 6

var animations_enabled: bool = true
var _effects: Array[Dictionary] = []


func _ready() -> void:
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func play(effect: String, center: Vector2, dimensions: Vector2) -> void:
	if not animations_enabled or dimensions.x <= 0.0 or dimensions.y <= 0.0:
		return
	if effect not in ["boss_warning", "completion", "game_over", "purchase", "reroll"]:
		push_error("Unsupported comic UI effect: " + effect)
		return
	set_process(true)
	_effects.append({"name": effect, "center": center, "size": dimensions, "age": 0.0})
	if _effects.size() > 4:
		_effects.pop_front()
	queue_redraw()


func clear() -> void:
	_effects.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not animations_enabled:
		if not _effects.is_empty():
			clear()
		return
	for index in range(_effects.size() - 1, -1, -1):
		_effects[index].age = float(_effects[index].age) + minf(maxf(delta, 0.0), 0.1)
		if float(_effects[index].age) >= float(FRAME_COUNT) / FRAMES_PER_SECOND:
			_effects.remove_at(index)
	set_process(not _effects.is_empty())
	queue_redraw()


func _draw() -> void:
	for effect in _effects:
		var age := float(effect.age)
		var frame := mini(floori(age * FRAMES_PER_SECOND), FRAME_COUNT - 1)
		var texture := Comic.effect_frame(str(effect.name), frame)
		if texture == null:
			continue
		var dimensions := Vector2(effect.size)
		var rect := Rect2(Vector2(effect.center) - dimensions * 0.5, dimensions)
		var alpha := clampf(1.0 - age / (float(FRAME_COUNT) / FRAMES_PER_SECOND), 0.0, 1.0)
		draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
