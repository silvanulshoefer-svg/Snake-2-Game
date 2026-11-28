extends RefCounted
## One local ink burst. The caller owns its clock and lifetime.
static func burst(canvas: CanvasItem, at: Vector2, progress: float, radius: float,
		color: Color, rays: int, twist: float = 0.0) -> void:
	if progress < 0.0 or progress >= 1.0: return
	var travel := 1.0 - pow(1.0 - progress, 3)
	var fade := color.a * (1.0 - smoothstep(0.16, 1.0, progress))
	var segments := PackedVector2Array()
	for i in range(rays):
		var axis := Vector2.from_angle(TAU * i / rays + twist)
		var tip := radius * (0.34 + travel * (0.66 if i % 2 == 0 else 0.48))
		segments.append(at + axis * (tip - radius * 0.24 * (1.0 - progress)))
		segments.append(at + axis * tip)
	# A dark keyline separates the bright fractured edge from any of the six floors.
	canvas.draw_multiline(segments, Color(Color("201a36"),fade*.76),3.4*(1.-progress)+.8,true)
	canvas.draw_multiline(segments, Color(color, fade), 1.2 + 1.6 * (1.0 - progress), true)
	if progress < .60:
		var halo := radius*(.16+.58*travel)
		for n in 3:
			var angle := n*TAU/3.+twist+progress*.6
			canvas.draw_arc(at,halo,angle,angle+.72*(1.-progress),10,Color(color,fade*.75),1.9,true)
	if progress < 0.42:
		canvas.draw_arc(at, maxf(1.0, radius * (0.12 + travel * 0.42)), 0, TAU, 24,
			Color(Color.WHITE, fade * (1.0 - progress / 0.42)), 1.7, true)
