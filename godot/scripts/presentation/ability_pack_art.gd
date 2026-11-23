extends RefCounted

const Layout = preload("res://scripts/presentation/board_layout.gd")
const ROOT := "res://assets/powerups/pack8/"
static var textures: Dictionary = {}


static func draw(canvas: CanvasItem, state, head: Vector2, seconds: float) -> void:
	for index in state.gates.size():
		var diameter := 54.0 + 5.0 * sin(seconds * 5.0 + index * PI)
		_sprite(canvas, "wormhole_portal_a" if index == 0 else "wormhole_portal_b",
			Layout.cell_center(state.gates[index]), Vector2.ONE * diameter, seconds * (1.0 if index == 0 else -1.0))
	for bomb in state.bombs:
		var diameter := 34.0 + 5.0 * sin((0.9 - bomb.left) * 22.0)
		_sprite(canvas, "bomb_tail_bomb", Layout.cell_center(bomb.cell), Vector2.ONE * diameter)
	if state.levels.has("shield_drone") and head.is_finite():
		var orbit := Vector2.from_angle(seconds * 3.1)
		_sprite(canvas, "shield_drone", head + orbit * 35.0, Vector2.ONE * 27.0,
			0.2 * orbit.y, 1.0 if state.drone_charges > 0 else 0.42)
	for effect in state.effects:
		var at := Layout.cell_center(effect.cell)
		var fraction: float = effect.left / effect.duration
		if effect.asset == "chain_lightning_bolt":
			var target := Layout.cell_center(effect.target)
			_sprite(canvas, effect.asset, (at + target) * 0.5, Vector2(at.distance_to(target) * 256.0 / 224.0, effect.size), at.angle_to_point(target), fraction)
		else:
			_sprite(canvas, effect.asset, at, Vector2.ONE * float(effect.size) * lerpf(1.0, 0.8, fraction), (1.0 - fraction) * 0.25, fraction)


static func _sprite(canvas: CanvasItem, id: String, center: Vector2, size: Vector2, angle: float = 0.0, alpha: float = 1.0) -> void:
	if not textures.has(id): textures[id] = load(ROOT + id + ".png")
	var texture: Texture2D = textures[id]
	if texture == null: return
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
