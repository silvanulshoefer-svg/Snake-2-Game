extends RefCounted
## Bounded procedural effects. No nodes, physics, shaders or resource loading.
const BLUE := Color("579eff")
const LIGHT := Color("cfedff")
const Layout = preload("res://scripts/presentation/board_layout.gd")


static func draw(v, head: Vector2, state: Dictionary, events: Array[Dictionary], seconds: float, rhythm: Vector2 = Vector2.ZERO) -> void:
	if int(state.get("shield_charges", 0)) > 0 or float(state.get("shield_grace", 0.0)) > 0.0:
		var pulse: float = 0.5 + sin(seconds * 3.0) * 0.5
		var beat: float = clampf(rhythm.x * 0.7 + rhythm.y * 0.3, 0.0, 1.0)
		v.draw_circle(head, 16.5 + pulse + beat * 0.5, Color(BLUE, 0.08 + beat * 0.02), true, -1.0, true)
		v.draw_arc(head, 15.0 + pulse, 0, TAU, 32, Color(BLUE, 0.65 + beat * 0.07), 1.3 + beat * 0.15, true)
		for i in range(4):
			var at: Vector2 = head + Vector2.from_angle(seconds * 0.8 + i * TAU / 4) * (18 + sin(seconds + i))
			v.draw_circle(at, 1.0, Color(LIGHT, 0.75), true, -1.0, true)
	for event: Dictionary in events:
		var age: float = float(event.age)
		var fraction: float = clampf(age / float(event.duration), 0.0, 1.0)
		if event.kind == "portal":
			for point in [event.entry, event.exit]:
				_portal(v, point, event.direction, seconds, 1.0 - smoothstep(0.65, 1.0, fraction), event.get("world", "classic"))
		else:
			var fade: float = 1.0 - fraction
			v.draw_arc(head, 16.0 + fraction * 23.0, seconds, seconds + TAU, 32, Color(BLUE, fade * 0.7), 1.8, true)
			if event.kind == "hit":
				var ink = preload("res://scripts/presentation/arcade_ink.gd")
				ink.stamp(v,head,41.+22.*fraction,ink.SIGIL,-fraction,Color(LIGHT,fade))
				preload("res://scripts/presentation/impact_art.gd").burst(v, head, fraction, 40.0, LIGHT, 6)
				v.draw_circle(head, 20.0, Color(LIGHT, fade * fade * 0.28), true, -1.0, true)
			for i in range(8):
				var angle: float = i * TAU / 8.0 + seconds * 0.3
				var center: Vector2 = head + Vector2.from_angle(angle) * (15.0 + fraction * 22.0)
				v.draw_line(center, center + Vector2.from_angle(angle + 0.5) * 3.5, Color(LIGHT, fade), 1.1, true)


static func _portal(v, center: Vector2, direction: Vector2i, seconds: float, opacity: float, world: String) -> void:
	var colors := {"classic": Color("5ed7ff"), "garden": Color("a1e69b"), "starlight": Color("c9a1ff"),
		"paper": Color("ffe19b"), "dusk": Color("ffb187"), "lagoon": Color("78f0dd")}
	var color: Color = colors.get(world, BLUE)
	v.draw_set_transform(center, Vector2(direction).angle(), Vector2(0.55, 1.0))
	v.draw_circle(Vector2.ZERO, 18, Color(color, opacity * 0.08), true, -1.0, true)
	v.draw_circle(Vector2.ZERO, 12, Color(Color("0b1526"), opacity * 0.4), true, -1.0, true)
	for side in [0.0, PI]:
		var turn: float = seconds * 3.0 + side
		v.draw_arc(Vector2.ZERO, 13, turn, turn + 2.6, 20, Color(color, opacity * 0.85), 1.7, true)
		v.draw_arc(Vector2.ZERO, 10, -turn, -turn + 1.6, 14, Color(LIGHT, opacity * 0.7), 1.0, true)
	for i in range(6):
		var progress: float = fposmod(seconds * 1.4 + i / 6.0, 1.0)
		var at: Vector2 = Vector2.from_angle(seconds + i * TAU / 6) * (8 + progress * 10)
		v.draw_circle(at, 0.9, Color(color, opacity * (1.0 - progress)), true, -1.0, true)
	v.draw_set_transform(Vector2.ZERO)
