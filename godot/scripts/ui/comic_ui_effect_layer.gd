extends Control
## Bounded, one-shot presentation for the supplied six-frame UI effects.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const FRAMES_PER_SECOND := 12.0
const FRAME_COUNT := 6

var animations_enabled: bool = true
var _aftermath := false
var _drift := 0.0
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
	if effect == "game_over":
		_aftermath = true
		_drift = 0.0
	set_process(true)
	_effects.append({"name": effect, "center": center, "size": dimensions, "age": 0.0})
	if _effects.size() > 4:
		_effects.pop_front()
	queue_redraw()


func clear() -> void:
	_effects.clear()
	_aftermath = false
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not animations_enabled:
		if _aftermath or not _effects.is_empty():
			clear()
		return
	if _aftermath: _drift = fmod(_drift + delta, 40.0)
	for index in range(_effects.size() - 1, -1, -1):
		_effects[index].age = float(_effects[index].age) + minf(maxf(delta, 0.0), 0.1)
		if float(_effects[index].age) >= float(FRAME_COUNT) / FRAMES_PER_SECOND:
			_effects.remove_at(index)
	set_process(_aftermath or not _effects.is_empty())
	queue_redraw()


func _draw() -> void:
	if _aftermath:
		for i in 12:
			var rise := fposmod(_drift * 0.05 + i * 0.27, 1.0)
			var x := size.x * (0.025 + fposmod(i * 0.618, 1.0) * 0.125)
			if i % 2 == 0: x = size.x - x
			var at := Vector2(x + sin(_drift * 0.7 + i) * 6.0, size.y * (0.96 - rise * 0.83))
			draw_line(at, at + Vector2(1.5,-3.0), Color("ffba98", 0.38 * sin(PI * rise)), 1.5, true)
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
