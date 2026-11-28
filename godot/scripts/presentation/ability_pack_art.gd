extends RefCounted

const Layout = preload("res://scripts/presentation/board_layout.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const ROOT := "res://assets/powerups/pack8/"
static var textures: Dictionary = {}


static func draw(canvas: CanvasItem, state, head: Vector2, seconds: float) -> void:
	if state.shedding_grace > 0.0 and head.is_finite():
		var pulse := 0.5 + 0.5 * sin(seconds * 18.0)
		canvas.draw_arc(head, 23.0 + pulse * 3.0, 0.0, TAU, 24,
			Color(0.55, 1.0, 0.72, 0.55 + 0.35 * pulse), 2.2, true)
	for index in state.gates.size():
		var asset := "wormhole_portal_a" if index == 0 else "wormhole_portal_b"
		var alpha := 1.0 if state.gate_available() else 0.35
		for cell: Vector2i in state.gate_cells(state.gates[index]):
			Ink.stamp(canvas,Layout.cell_center(cell),Layout.CELL_SIZE,Ink.VORTEX,seconds*(.64 if index==0 else -.64),Color(Color.WHITE,alpha))
			_sprite(canvas, asset, Layout.cell_center(cell), Vector2.ONE * Layout.CELL_SIZE, seconds * (1.0 if index == 0 else -1.0), alpha)
	for bomb in state.bombs:
		var diameter := 34.0 + 5.0 * sin((0.9 - bomb.left) * 22.0)
		_sprite(canvas, "bomb_tail_bomb", Layout.cell_center(bomb.cell), Vector2.ONE * diameter)
	if state.levels.has("shield_drone") and head.is_finite():
		var orbit := Vector2.from_angle(seconds * 3.1)
		canvas.draw_arc(head,35.,seconds*3.1-.75,seconds*3.1,13,Color("91ebfe",.63 if state.drone_charges>0 else .21),1.8,true)
		_sprite(canvas, "shield_drone", head + orbit * 35.0, Vector2.ONE * 27.0,
			0.2 * orbit.y, 1.0 if state.drone_charges > 0 else 0.42)
	for effect in state.effects:
		var at := Layout.cell_center(effect.cell)
		var fraction: float = effect.left / effect.duration
		var age := 1.0 - fraction
		if effect.asset in ["shield_drone_impact", "bomb_tail_explosion", "golden_harvest_effect"]:
			var tint := Color("7ceeff") if effect.asset == "shield_drone_impact" else Color("ffca64")
			preload("res://scripts/presentation/impact_art.gd").burst(canvas, at, age, minf(effect.size * 0.56, 65.0), tint, 8)
		if effect.asset == "shedding_fragment":
			Ink.stamp(canvas,at+Vector2(sin(effect.cell.x)*7.,-13.)*age,effect.size*fraction,Ink.SIGIL,age,Color("9bffd0",fraction))
		if effect.asset == "chain_lightning_bolt":
			var target := Layout.cell_center(effect.target)
			var normal := (target-at).normalized().orthogonal()
			for i in 3:
				var tap := at.lerp(target,.25+i*.22)
				var tip := tap+normal*(1. if i%2 else -1.)*(6.+sin(i+age*8.)*4.)
				canvas.draw_polyline(PackedVector2Array([tap,tip,tip+(target-at)*.045,tip+normal*(i-1)*4.]),Color("ceebff",fraction),1.3,true)
			_sprite(canvas, effect.asset, (at + target) * 0.5, Vector2(at.distance_to(target) * 256.0 / 224.0, effect.size), at.angle_to_point(target), fraction)
		else:
			_sprite(canvas, effect.asset, at, Vector2.ONE * float(effect.size) * (0.72 + 0.28 * smoothstep(0.0, 0.23, age) + 0.12 * sin(PI * age)), (1.0 - fraction) * 0.25, fraction)


static func _sprite(canvas: CanvasItem, id: String, center: Vector2, size: Vector2, angle: float = 0.0, alpha: float = 1.0) -> void:
	if not textures.has(id): textures[id] = load(ROOT + id + ".png")
	var texture: Texture2D = textures[id]
	if texture == null: return
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
