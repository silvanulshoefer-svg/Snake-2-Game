extends RefCounted
## Cosmetic only: fixed-size procedural drawings, no nodes or gameplay state.

const COLLECTION_SECONDS := 0.72
const NORMAL_COLLECTION_SECONDS := 0.43
const GOLD := Color("f6c644")
const GOLD_LIGHT := Color("fff6c1")
const MAGNET := Color("a7e9ef")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")


static func gold(canvas: Node2D, center: Vector2, cell_size: float, seconds: float,
		opacity: float = 1.0) -> void:
	if cell_size <= 0.0 or opacity <= 0.0:
		return
	var alpha: float = clampf(opacity, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(seconds * 2.1)
	canvas.draw_circle(center + Vector2(0, 1), cell_size * (0.32 + pulse * 0.03),
		Color(GOLD, alpha * 0.08), true, -1.0, true)
	var texture_size := roundi(cell_size * 0.88)
	var texture := Comic.scaled_texture("collectibles/apple_gold.png", texture_size)
	if texture == null:
		return
	var dimensions := Vector2.ONE * texture_size
	canvas.draw_texture_rect(texture, Rect2(center - dimensions * 0.5, dimensions),
		false, Color(1.0, 1.0, 1.0, alpha))


static func magnet(canvas: Node2D, apple: Vector2, head: Vector2, cell_size: float,
		seconds: float) -> void:
	if cell_size <= 0.0:
		return
	var scale: float = cell_size / 28.0
	var distance: float = apple.distance_to(head)
	if distance < 0.5 * scale:
		return
	var tangent: Vector2 = (head - apple) / distance
	var side := Vector2(-tangent.y, tangent.x)
	# Sparse moving motes imply suction without painting a solid path over hazards.
	for index in range(4):
		var progress: float = fposmod(seconds * 1.8 + float(index) / 4.0, 1.0)
		var strength: float = sin(progress * PI)
		var point: Vector2 = apple.lerp(head, progress)
		point += side * sin(progress * TAU + seconds * 3.0) * 3.0 * scale * strength
		canvas.draw_line(point - tangent * 2.2 * scale, point + tangent * 0.8 * scale,
			Color(MAGNET, 0.40 * strength), maxf(0.7, scale), true)
	var pulse: float = fposmod(seconds * 2.0, 1.0)
	canvas.draw_arc(head, (10.0 + pulse * 5.0) * scale,
		seconds * 0.7, seconds * 0.7 + TAU, 24, Color(MAGNET, (1.0 - pulse) * 0.16), scale, true)
	canvas.draw_circle(apple, 11.8 * scale, Color(MAGNET, 0.045), true, -1.0, true)


static func collection(canvas: Node2D, center: Vector2, cell_size: float, age: float,
		golden: bool, chain := 0) -> void:
	var duration := COLLECTION_SECONDS if golden else NORMAL_COLLECTION_SECONDS
	if age < 0.0 or age >= duration or cell_size <= 0.0:
		return
	var progress: float = age / duration
	var fade: float = 1.0 - smoothstep(0.32, 1.0, progress)
	preload("res://scripts/presentation/impact_art.gd").burst(canvas, center, progress, cell_size * (1.05 if golden else 0.63), GOLD_LIGHT if golden else Color("ffe3ad"), 8 if golden else 4, 0.35)
	var effect_name := "golden_apple_collect" if golden else "apple_collect"
	var texture_size := roundi(cell_size * (2.2 if golden else 1.45))
	var texture := Comic.resized_texture("effects/%s/frame_%02d.png" % [
		effect_name, mini(floori(progress * 6.0), 5)], Vector2i(texture_size, texture_size))
	if texture != null:
		var dimensions := Vector2.ONE * texture_size
		canvas.draw_texture_rect(texture, Rect2(center - dimensions * 0.5, dimensions),
			false, Color(1.0, 1.0, 1.0, fade))
	var pop := 1.0 - pow(1.0-progress,3.)
	var tint := GOLD_LIGHT if golden else Color("ffb98e")
	var spread := cell_size*(0.45+0.055*chain)*(1.48 if golden else 1.0)
	for i in (6 if golden else 3):
		var dir := Vector2.from_angle(i*2.4+0.4)
		var at := center+dir*spread*(0.42+pop)+Vector2.DOWN*progress*progress*7.
		Ink.stamp(canvas,at,(17. if golden else 10.)*(1.-progress*.65),Ink.GLINT,progress,Color(tint,fade))
	if progress < 0.65:
		canvas.draw_arc(center, maxf(1.,spread*pop),-.8,4.6,32,Color(tint,(1.-progress/.65)*.75),1.8,true)
	if golden:
		var shaft := sin(PI * minf(1.0, progress * 2.8))
		if shaft > 0.01:
			var apex := center - Vector2(0, cell_size * (0.4 + shaft * 1.15))
			canvas.draw_line(center, apex, Color(GOLD_LIGHT, shaft * 0.76), 2.0 + shaft * 1.5, true)
			Ink.stamp(canvas, apex, 20.0 * shaft, Ink.GLINT, progress)
		Ink.spiral(canvas, center, cell_size * 0.92, progress, 7, GOLD, false, -1.25)
	elif chain > 0:
		Ink.spiral(canvas, center, spread * 1.15, progress, 3 + chain, tint, false, 0.75 * chain)
	var credit := "+5" if golden else "+1"
	if fade > 0.01:
		var font: Font = ThemeDB.fallback_font
		var font_size: int = maxi(8, roundi((16.0 if golden else 11.0) * cell_size / 28.0))
		var text_size: Vector2 = font.get_string_size(credit, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var text_at: Vector2 = center + Vector2(-text_size.x * 0.5, -14.0 - (1.0 - pow(1.0 - progress, 2)) * 24.0)
		var bounds := preload("res://scripts/presentation/board_layout.gd").BOARD_RECT
		text_at.x = clampf(text_at.x,bounds.position.x+3.,bounds.end.x-text_size.x-3.)
		if text_at.y < bounds.position.y + font_size:
			text_at.y = center.y + font_size + 8. + pop*8.
		canvas.draw_string_outline(font, text_at, credit, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, maxi(2, roundi(3.0 * cell_size / 28.0)), Color(Color("352b1a"), fade * 0.95))
		canvas.draw_string(font, text_at, credit, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, Color(GOLD_LIGHT, fade))
