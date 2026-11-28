extends Node2D

const Layout = preload("res://scripts/presentation/board_layout.gd")
const LateArt = preload("res://scripts/presentation/late_enemy_art.gd")
const EndgameArt = preload("res://scripts/presentation/endgame_enemy_art.gd")
const AnimationArt = preload("res://scripts/presentation/enemy_animation_art.gd")
const AbilityArt = preload("res://scripts/presentation/active_ability_art.gd")
const INK := Color("101923")
const RIM := Color("f0ece3")
const FRIENDLY := Color("8de2cd")
const WARNING := Color("f8d181")
const DIGIT_SEGMENTS := [
	"abcedf", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgecd",
	"abc", "abcdefg", "abfgcd",
]

var _actors: Array[Dictionary] = []
var _events: Array[Dictionary] = []
var _thaw_events: Array[Dictionary] = []
var _seconds: float = 0.0
var _appearance: Dictionary = {}
var _draw_global_effects: bool = false


func set_frame(actors: Array[Dictionary], events: Array[Dictionary],
		thaw_events: Array[Dictionary], seconds: float, appearance: Dictionary,
		draw_global_effects: bool) -> void:
	_actors = actors
	_events = events
	_thaw_events = thaw_events
	_seconds = seconds
	_appearance = appearance
	_draw_global_effects = draw_global_effects
	visible = not _actors.is_empty() or (draw_global_effects and (not _events.is_empty() or not _thaw_events.is_empty()))
	queue_redraw()


func _draw() -> void:
	for actor in _actors:
		var enemy_id: String = actor.enemy_id
		var state: Dictionary = actor.state
		var pose: Dictionary = actor.pose
		draw_set_transform(pose.center, float(pose.angle), Vector2.ONE * float(pose.scale))
		LateArt.draw_actor_overlay(self, enemy_id, actor.appearance,
			float(pose.motion.seconds), state)
		EndgameArt.draw_actor_overlay(self, enemy_id, state)
		AnimationArt.draw_actor(self, enemy_id, actor.appearance,
			float(pose.motion.seconds), state, pose.motion)
		draw_set_transform(Vector2.ZERO)

		AbilityArt.draw_enemy_status(self, actor.visual_rect, state, _seconds)
		if enemy_id == "thief":
			draw_set_transform(pose.center + Vector2(7, 7) * float(actor.actor_scale), 0.0, Vector2.ONE * float(actor.actor_scale))
			draw_apple_badge(self)
			draw_set_transform(Vector2.ZERO)
		elif enemy_id == "bomb" and String(state.get("phase", "")) == "countdown":
			draw_set_transform(actor.actor_center, 0.0,
				Vector2.ONE * 2.2 * float(actor.actor_scale))
			draw_countdown(self, float(state.get("phase_left", 0.0)))
			draw_set_transform(Vector2.ZERO)
		_draw_extended_status(state, pose.center, actor.actor_scale)

	if not _draw_global_effects:
		return
	for event in _events:
		AnimationArt.draw_event(self, event, _appearance)
	AbilityArt.draw(self, Layout.BOARD_RECT.get_center(), 0.0, {}, _thaw_events, _seconds)


func _draw_extended_status(state: Dictionary, center: Vector2, scale_factor: float) -> void:
	if String(state.get("phase", "")) in ["waiting", "warning", "spawn_warning", "defeated", "galactic_respawn"]:
		return
	if not state.get("static_slow", false) and not state.get("black_pulled", false): return
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	if bool(state.get("static_slow", false)):
		for index in range(3):
			var at: Vector2 = Vector2.from_angle(_seconds * 2.0 + index * TAU / 3.0) * 19.0
			draw_polyline(PackedVector2Array([at + Vector2(-3, -4), at + Vector2(2, 0),
				at + Vector2(-1, 1), at + Vector2(3, 5)]), Color("72b8ff"), 1.3, true)
	if bool(state.get("black_pulled", false)):
		var away: Vector2 = (center - Layout.cell_center(state.get("pull_target", Vector2i.ZERO))).normalized()
		for index in range(3):
			var side := Vector2(-away.y, away.x) * (index - 1) * 7.0
			draw_line(side + away * 12.0, side + away * 38.0,
				Color("ac85ff", 0.35), 2.0, true)
	draw_set_transform(Vector2.ZERO)


func _valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Layout.COLUMNS and cell.y < Layout.ROWS


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2.ONE * Layout.CELL_SIZE)


func _disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center, radius + 1.2, INK, true, -1.0, true)
	draw_circle(center, radius + 0.45, RIM, true, -1.0, true)
	draw_circle(center, radius, fill, true, -1.0, true)


static func draw_apple_badge(v) -> void:
	v.draw_circle(Vector2.ZERO, 4.5, INK, true, -1.0, true)
	v.draw_circle(Vector2(-1.1, 0.5), 2.4, Color("f88888"), true, -1.0, true)
	v.draw_circle(Vector2(1.1, 0.5), 2.4, Color("e75e72"), true, -1.0, true)
	v.draw_line(Vector2.ZERO, Vector2(0.5, -2.8), RIM, 1.1, true)
	v.draw_line(Vector2(0.6, -2.1), Vector2(2.9, -2.8), FRIENDLY, 1.3, true)


static func draw_countdown(v, seconds: float) -> void:
	var number: int = clampi(ceili(maxf(0.0, seconds)), 0, 9)
	v.draw_circle(Vector2.ZERO, 5.6, INK, true, -1.0, true)
	var endpoints := {
		"a": [Vector2(-2, -4), Vector2(2, -4)],
		"b": [Vector2(2.2, -3.6), Vector2(2.2, -0.5)],
		"c": [Vector2(2.2, 0.5), Vector2(2.2, 3.6)],
		"d": [Vector2(-2, 4), Vector2(2, 4)],
		"e": [Vector2(-2.2, 0.5), Vector2(-2.2, 3.6)],
		"f": [Vector2(-2.2, -3.6), Vector2(-2.2, -0.5)],
		"g": [Vector2(-2, 0), Vector2(2, 0)],
	}
	for key in DIGIT_SEGMENTS[number]:
		var line: Array = endpoints[key]
		v.draw_line(line[0], line[1], WARNING, 1.25, true)
