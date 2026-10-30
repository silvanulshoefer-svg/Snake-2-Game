extends RefCounted
## Cosmetic only: fixed-size procedural drawings, no nodes or gameplay state.

const COLLECTION_SECONDS := 0.72
const GOLD := Color("f6c644")
const GOLD_LIGHT := Color("fff6c1")
const MAGNET := Color("a7e9ef")
# The indented crown, two shoulders and tapered base are an apple silhouette.
# Coordinates use the existing 28-pixel grid; uniformly scaled for previews.
const BODY := [
	Vector2(0, -5.8), Vector2(-2.6, -7.2), Vector2(-5.6, -7.6),
	Vector2(-8.1, -6.7), Vector2(-9.8, -4.6), Vector2(-10.5, -1.8),
	Vector2(-10.3, 1.5), Vector2(-9.2, 4.8), Vector2(-7.5, 7.7),
	Vector2(-5.3, 9.7), Vector2(-3.0, 10.5), Vector2(-0.5, 9.9),
	Vector2(1.1, 9.9), Vector2(3.3, 10.5), Vector2(5.7, 9.6),
	Vector2(7.8, 7.3), Vector2(9.4, 4.1), Vector2(10.2, 0.8),
	Vector2(10.1, -2.0), Vector2(9.2, -4.8), Vector2(7.3, -6.7),
	Vector2(4.7, -7.5), Vector2(2.1, -7.2),
]


static func gold(canvas: Node2D, center: Vector2, cell_size: float, seconds: float,
		opacity: float = 1.0) -> void:
	if cell_size <= 0.0 or opacity <= 0.0:
		return
	var alpha: float = clampf(opacity, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(seconds * 2.1)
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * cell_size / 28.0)
	# Small translucent halos keep grid and enemy danger fields readable.
	canvas.draw_circle(Vector2(0, 1), 15.0 + pulse, Color(GOLD, alpha * 0.045), true, -1.0, true)
	canvas.draw_circle(Vector2(0, 1), 12.0, Color(GOLD, alpha * 0.075), true, -1.0, true)
	canvas.draw_colored_polygon(PackedVector2Array(BODY), Color(Color("bf7d1d"), alpha))
	# Large warm/cool metal planes and a narrow polished band create material,
	# rather than changing the ordinary apple's red fill to yellow.
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-9.8, -4.6), Vector2(-5.6, -7.6), Vector2(0, -5.8),
		Vector2(-0.5, 9.9), Vector2(-5.3, 9.7), Vector2(-9.2, 4.8),
	]), Color(Color("ffe68a"), alpha))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(0, -5.8), Vector2(4.7, -7.5), Vector2(9.2, -4.8),
		Vector2(10.2, 0.8), Vector2(7.8, 7.3), Vector2(3.3, 10.5),
		Vector2(-0.5, 9.9),
	]), Color(GOLD, alpha))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-9.4, -3.4), Vector2(-5.0, -6.2), Vector2(-2.8, -5.5),
		Vector2(-4.0, 1.0), Vector2(-7.1, 5.5), Vector2(-8.6, 3.2),
	]), Color(GOLD_LIGHT, alpha * 0.82))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-5.3, 9.7), Vector2(-0.5, 9.9), Vector2(3.3, 10.5),
		Vector2(7.8, 7.3), Vector2(8.8, 4.0), Vector2(2.0, 7.6),
		Vector2(-3.0, 7.8),
	]), Color(Color("c78823"), alpha * 0.86))
	var outline := PackedVector2Array(BODY)
	outline.append(BODY[0])
	canvas.draw_polyline(outline, Color(Color("68491d"), alpha), 1.35, true)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(2.8, -5.8), Vector2(5.4, -5.4), Vector2(7.0, -4.0),
	]), Color(GOLD_LIGHT, alpha * 0.84), 1.3, true)
	# A dark-edged stem and jade/gold leaf preserve the familiar apple reading.
	canvas.draw_line(Vector2(0, -5.6), Vector2(0.8, -11.0), Color(Color("654b26"), alpha), 2.6, true)
	canvas.draw_line(Vector2(-0.1, -6.6), Vector2(0.7, -10.4), Color(Color("d5ac57"), alpha), 1.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(2.0, -10.3), Vector2(5.8, -13.0), Vector2(10.4, -11.8),
		Vector2(7.2, -8.7), Vector2(3.8, -8.5),
	]), Color(Color("94bd68"), alpha))
	canvas.draw_line(Vector2(2.7, -9.6), Vector2(8.6, -11.7), Color(GOLD_LIGHT, alpha * 0.8), 0.85, true)
	# Only three small orbiting flecks, with no persistent emitters.
	for index in range(3):
		var phase: float = fposmod(seconds * 0.27 + float(index) / 3.0, 1.0)
		var angle: float = float(index) * TAU / 3.0 + seconds * 0.30
		var point: Vector2 = Vector2.from_angle(angle) * (12.0 + sin(phase * PI) * 3.0)
		var strength: float = pow(sin(phase * PI), 4.0) * alpha
		_sparkle(canvas, point, 1.5 + strength * 0.8, Color(GOLD_LIGHT, strength * 0.9))
	# A specular glint crosses the polished shoulder without stretching the body.
	var gleam: float = pow(maxf(0.0, sin(seconds * 1.8)), 12.0) * alpha
	_sparkle(canvas, Vector2(-5.5, -3.5), 2.7, Color(Color.WHITE, gleam))
	canvas.draw_set_transform(Vector2.ZERO)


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
		golden: bool) -> void:
	if age < 0.0 or age >= COLLECTION_SECONDS or cell_size <= 0.0:
		return
	var scale: float = cell_size / 28.0
	var progress: float = age / COLLECTION_SECONDS
	var fade: float = 1.0 - smoothstep(0.32, 1.0, progress)
	var color: Color = GOLD if golden else MAGNET
	var flash: float = maxf(0.0, 1.0 - age / 0.16)
	canvas.draw_circle(center, (9.0 + progress * 9.0) * scale,
		Color(GOLD_LIGHT if golden else Color.WHITE, flash * flash * 0.24), true, -1.0, true)
	canvas.draw_arc(center, (9.0 + progress * 18.0) * scale, 0, TAU, 28,
		Color(color, fade * 0.34), maxf(0.7, scale), true)
	var count: int = 10 if golden else 6
	for index in range(count):
		var angle: float = float(index) * TAU / float(count) + 0.28
		var radius: float = (5.0 + sqrt(progress) * (17.0 + float(index % 3) * 2.5)) * scale
		var point: Vector2 = center + Vector2.from_angle(angle) * radius
		if golden and index % 2 == 0:
			_sparkle(canvas, point, (1.3 + fade) * scale, Color(GOLD_LIGHT, fade * 0.9))
		else:
			canvas.draw_circle(point, (0.8 + fade * 0.8) * scale,
				Color(color, fade * 0.8), true, -1.0, true)
	if golden:
		var font: Font = ThemeDB.fallback_font
		var font_size: int = maxi(8, roundi(16.0 * scale))
		var text_size: Vector2 = font.get_string_size("+5", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var text_at: Vector2 = center + Vector2(-text_size.x * 0.5, (-14.0 - progress * 20.0) * scale)
		canvas.draw_string_outline(font, text_at, "+5", HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, maxi(2, roundi(3.0 * scale)), Color(Color("352b1a"), fade * 0.95))
		canvas.draw_string(font, text_at, "+5", HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, Color(GOLD_LIGHT, fade))


static func _sparkle(canvas: Node2D, point: Vector2, radius: float, color: Color) -> void:
	if color.a <= 0.001:
		return
	canvas.draw_colored_polygon(PackedVector2Array([
		point + Vector2(0, -radius), point + Vector2(radius * 0.23, -radius * 0.23),
		point + Vector2(radius, 0), point + Vector2(radius * 0.23, radius * 0.23),
		point + Vector2(0, radius), point + Vector2(-radius * 0.23, radius * 0.23),
		point + Vector2(-radius, 0), point + Vector2(-radius * 0.23, -radius * 0.23),
	]), color)
