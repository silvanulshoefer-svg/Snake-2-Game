extends RefCounted
## Authored final-boss artwork. Four solid raster footprints are authoritative;
## animated necks are explicitly decorative, and never enlarge those hitboxes.
## No particles are spawned as Nodes. Every accent has a fixed bounded budget.

const Layout = preload("res://scripts/presentation/board_layout.gd")
const INK := Color("101826")
const RIM := Color("f3f4df")
const WARN := Color("ffdc83")
const HOT := Color("ff735f")
const TURN_SECONDS := 0.16
const FINISH_SECONDS := 1.2


static func part_cells(part: Dictionary, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var anchor: Vector2i = part.get("cell", Vector2i(-99, -99))
	for y in range(size.y):
		for x in range(size.x):
			var cell: Vector2i = anchor + Vector2i(x, y)
			if _valid(cell): cells.append(cell)
	return cells


static func part_rect(part: Dictionary, size: Vector2i) -> Rect2:
	return Rect2(Layout.cell_center(part.get("cell", Vector2i(-99, -99))) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2(size) * Layout.CELL_SIZE)


static func geometry(state: Dictionary) -> Array[Dictionary]:
	var regions: Array[Dictionary] = []
	if String(state.get("phase", "waiting")) == "waiting": return regions
	var finishing: bool = String(state.get("phase", "")) == "finished"
	if not finishing:
		for effect in state.get("effect_cells", []):
			if not effect is Dictionary or not effect.get("cell") is Vector2i or not _valid(effect.cell): continue
			if _summon_body_or_movement_effect(effect, state): continue
			var region: Dictionary = effect.duplicate(true)
			region["effect_kind"] = String(effect.get("kind", ""))
			region["kind"] = "danger" if String(effect.get("phase", "warning")) == "active" else "warning"
			region["rect"] = part_rect(effect, Vector2i.ONE)
			regions.append(region)
		for key in ["projectiles", "summons"]:
			for unit in state.get(key, []):
				if not unit is Dictionary or not unit.get("cell") is Vector2i or not _valid(unit.cell): continue
				var size: Vector2i = unit.get("size", Vector2i.ONE) if key == "summons" else Vector2i.ONE
				regions.append({"kind": "projectile" if key == "projectiles" else "creature",
					"cell": unit.cell, "rect": part_rect(unit, size), "state": unit,
					"visual_key": "chaos_hydra/%s/%s" % [key, unit.get("id", 0)]})
	var parts: Array[Dictionary] = []
	if state.get("core") is Dictionary and not state.core.is_empty():
		parts.append({"part": state.core, "size": state.core.get("size", state.get("core_size", Vector2i(4, 4))), "role": "core", "id": 0})
	for head in state.get("heads", []):
		if head is Dictionary:
			parts.append({"part": head, "size": head.get("size", state.get("head_size", Vector2i(2, 2))), "role": String(head.get("role", "destruction")), "id": int(head.get("id", parts.size()))})
	for entry in parts:
		var cells: Array[Vector2i] = part_cells(entry.part, entry.size)
		if cells.size() != entry.size.x * entry.size.y: continue
		var rect: Rect2 = part_rect(entry.part, entry.size)
		var heading: Vector2i = entry.part.get("heading", Vector2i.UP)
		regions.append({"kind": "actor", "hydra_part": true, "part_id": entry.id, "role": entry.role,
			"cell": entry.part.cell, "rect": rect, "body_rect": rect, "body_cells": cells,
			"actor_rect": rect.grow(-0.5), "actor_center": rect.get_center(),
			"actor_angle": Vector2(heading).angle(), "actor_scale": 1.0,
			"local_body_bounds": Rect2(-rect.size * 0.5 + Vector2.ONE * 0.5, rect.size - Vector2.ONE),
			"state": state, "part": entry.part, "visual_key": "chaos_hydra/part/%s" % entry.id})
	return regions


static func _summon_body_or_movement_effect(effect: Dictionary, state: Dictionary) -> bool:
	# Snapshot reservations are still used by the boss AI/collision model.
	# Existing servants are drawn as sprites; their ordinary next tile is not
	# an attack telegraph. Preserve a coincident, genuinely new summon attack.
	if String(effect.get("kind", "")) != "hydra_summon": return false
	for creature in state.get("summons", []):
		if not creature is Dictionary: continue
		var phase: String = String(effect.get("phase", "warning"))
		if phase == "active" and effect.cell in creature.get("body_cells", [creature.get("cell")]):
			return true
		if phase == "warning" and effect.cell in creature.get("next_body_cells", [creature.get("next_cell")]) and effect.cell not in creature.get("body_cells", [creature.get("cell")]):
			for attack in state.get("attacks", []):
				if attack is Dictionary and String(attack.get("phase", "")) == "warning" and String(attack.get("kind", "")) == "hydra_summon" and effect.cell in attack.get("future_cells", []):
					return false
			return true
	return false


static func draw_boss(v, state: Dictionary, a: Dictionary, seconds: float,
		regions: Array[Dictionary], phase_age: float, rhythm: float = 0.0) -> void:
	var core: Dictionary = {}
	var heads: Array[Dictionary] = []
	for region in regions:
		if String(region.kind) == "actor":
			if String(region.role) == "core": core = region
			else: heads.append(region)
		elif String(region.kind) in ["projectile", "creature"]:
			_draw_unit(v, region, a, seconds)
		else: _draw_hazard(v, region, a, seconds)
	if core.is_empty(): return
	var core_center: Vector2 = core.get("visual_center", core.actor_center)
	var stage: int = clampi(int(state.get("boss_phase", 1)), 1, 3)
	var energy: Color = (a.accent as Color).lerp(HOT, [0.0, 0.18, 0.65][stage - 1])
	energy = energy.lerp(RIM, clampf(rhythm, 0.0, 1.0) * 0.12)
	var world: String = String(a.background_id)
	var intro: bool = String(state.get("phase", "")) == "intro"
	var finish: bool = String(state.get("phase", "")) == "finished"
	var build: float = clampf(float(state.get("intro_progress", 1.0)), 0.0, 1.0) if intro else 1.0
	var dissolve: float = clampf(float(state.get("finish_progress", 0.0)), 0.0, 1.0) if finish else 0.0
	# Heads materialise one after another, then the central silhouette appears.
	var core_alpha: float = smoothstep(0.40, 0.78, build) * (1.0 - smoothstep(0.58, 1.0, dissolve))
	for head in heads:
		var id: int = int(head.part_id)
		var alpha: float = smoothstep(float(id - 1) * 0.14, float(id - 1) * 0.14 + 0.20, build)
		alpha *= 1.0 - smoothstep(float(id - 1) * 0.19, float(id - 1) * 0.19 + 0.30, dissolve) if finish else 1.0
		if alpha > 0.001: _neck(v, core_center, head.get("visual_center", head.actor_center), id, a, energy, seconds, stage, alpha)
	if core_alpha > 0.001:
		v.draw_set_transform(core_center)
		_core(v, a, energy, seconds, stage, core_alpha, bool(state.get("body_lethal", false)), (core.body_rect as Rect2).size * 0.5)
		v.draw_set_transform(Vector2.ZERO)
	for head in heads:
		var id: int = int(head.part_id)
		var alpha: float = smoothstep(float(id - 1) * 0.14, float(id - 1) * 0.14 + 0.20, build)
		alpha *= 1.0 - smoothstep(float(id - 1) * 0.19, float(id - 1) * 0.19 + 0.30, dissolve) if finish else 1.0
		if alpha <= 0.001: continue
		var head_center: Vector2 = head.get("visual_center", head.actor_center)
		v.draw_set_transform(head_center)
		_footprint(v, Vector2.ONE * 28.0, energy, alpha, bool(state.get("body_lethal", false)))
		# Rotating inner details fit a 25px circle within each fixed 56px hull.
		v.draw_set_transform(head_center, float(head.get("visual_angle", head.actor_angle)))
		_head(v, head.part, String(head.role), a, energy, seconds, stage, alpha)
		v.draw_set_transform(Vector2.ZERO)
	if phase_age < 0.65 and not intro and not finish:
		var ratio: float = clampf(phase_age / 0.65, 0.0, 1.0)
		v.draw_set_transform(core_center)
		v.draw_arc(Vector2.ZERO, 34.0 + ratio * 17.0, -PI, PI, 48, Color(energy, (1.0 - ratio) * 0.7), 2.1, world != "paper")
		v.draw_set_transform(Vector2.ZERO)
	if intro or finish:
		# Bounded scan shards stay within the physical core's footprint.
		for index in range(10):
			var amount: float = fmod(seconds * 0.7 + index * 0.137, 1.0)
			var at: Vector2 = core_center + Vector2.from_angle(index * 2.4) * (12.0 + amount * 35.0)
			var opacity: float = (1.0 - amount) * (1.0 - dissolve if finish else build) * 0.6
			v.draw_line(at, at + Vector2.from_angle(index * 2.4) * 4.0, Color(energy, opacity), 1.5, world != "paper")


static func _footprint(v, half: Vector2, energy: Color, alpha: float, lethal: bool) -> void:
	# A soft solid footprint plus four bright corners makes even the tapered
	# decorative silhouettes' full rectangular collision area readable.
	var rect := Rect2(-half + Vector2.ONE, half * 2.0 - Vector2.ONE * 2.0)
	v.draw_rect(rect, Color(INK, alpha * 0.78))
	v.draw_rect(rect.grow(-0.5), Color(energy, alpha * (0.5 if lethal else 0.26)), false, 0.8, true)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var at: Vector2 = (half - Vector2.ONE * 2.4) * Vector2(x, y)
			v.draw_polyline(PackedVector2Array([at - Vector2(x * 7.0, 0), at, at - Vector2(0, y * 7.0)]), Color(RIM, alpha * 0.72), 1.2, true)


static func _neck(v, from: Vector2, to: Vector2, id: int, a: Dictionary, energy: Color,
		time: float, stage: int, alpha: float) -> void:
	var along: Vector2 = to - from
	var side: Vector2 = along.normalized().orthogonal()
	var bend: float = sin(time * (1.5 + stage * 0.35) + id * 1.6) * 10.0 + float(id - 2) * 18.0
	var points := PackedVector2Array()
	for index in range(17):
		var t: float = float(index) / 16.0
		var wave: float = sin(t * TAU + time * 1.5 + id * 1.3) * 9.0
		var at: Vector2 = from.lerp(to, t) + side * sin(t * PI) * (bend + wave)
		# Decorative curves can approach a border but never spill outside it.
		at = at.clamp(Layout.BOARD_RECT.position + Vector2.ONE * 9.0, Layout.BOARD_RECT.end - Vector2.ONE * 9.0)
		points.append(at)
	# A quiet translucent spine intentionally differs from opaque lethal hulls.
	v.draw_polyline(points, Color(INK, alpha * 0.65), 17.0, true)
	v.draw_polyline(points, Color(a.shade, alpha * 0.65), 13.0, true)
	for index in range(2, 15):
		var normal: Vector2 = (points[index + 1] - points[index - 1]).normalized().orthogonal()
		var tint: Color = Color((a.body as Color).lerp(energy, 0.2), alpha * 0.65)
		v.draw_line(points[index] - normal * 6.0, points[index] + normal * 6.0, tint, 1.4, true)
		if index % 4 == 1:
			v.draw_circle(points[index], 1.7, Color(energy, alpha * (0.45 + 0.25 * sin(time * 4.0 - index))), true, -1, true)
		if index in [5, 10]:
			var at: Vector2 = points[index]
			if String(a.background_id) == "garden":
				for sign_value in [-1.0, 1.0]:
					v.draw_colored_polygon(neck_leaf_polygon(at,normal,sign_value), Color(a.body, alpha * 0.65))
			elif String(a.background_id) == "starlight":
				v.draw_arc(at, 7, time + index, time + index + PI * 1.5, 12, Color(a.detail, alpha * 0.45), 0.9, true)
			elif String(a.background_id) == "dusk":
				v.draw_polyline(PackedVector2Array([at - normal * 5, at + normal * 2 + Vector2(2, -2), at + normal * 5]), Color(energy, alpha * 0.6), 1.1, true)
	if String(a.background_id) == "lagoon":
		v.draw_polyline(points, Color(a.detail, alpha * 0.32), 2.0, true)


static func neck_leaf_polygon(at: Vector2, normal: Vector2, sign_value: float) -> PackedVector2Array:
	var leaf: Vector2=at+normal*sign_value*7.0
	if absf(normal.x)>=0.0001:
		return PackedVector2Array([at,leaf+Vector2(0,-4),leaf+normal*sign_value*3.0,leaf+Vector2(0,3)])
	# World-vertical side offsets collapse the old leaf to one line when the
	# neck normal is vertical (or zero at a clamped edge). Keep the leaf visible
	# with a local tangent only in that degenerate pose, never a failed polygon.
	var direction: Vector2=normal*sign_value if not normal.is_zero_approx() else Vector2.RIGHT*sign_value
	var tangent: Vector2=direction.orthogonal()
	leaf=at+direction*7.0
	return PackedVector2Array([at,leaf-tangent*4.0,leaf+direction*3.0,leaf+tangent*3.0])


static func _core(v, a: Dictionary, energy: Color, time: float, stage: int, alpha: float, lethal: bool,
		half: Vector2 = Vector2(56, 56)) -> void:
	_footprint(v, half, energy, alpha, lethal)
	if half.x > 56.0:
		# Real additional core plates, not a stretched version of its motifs.
		for side in [-1.0, 1.0]:
			var outer: float = half.x - 2.0
			var points := PackedVector2Array([Vector2(side * 50.0, -44), Vector2(side * outer, -35), Vector2(side * outer, 35), Vector2(side * 50.0, 44)])
			v.draw_colored_polygon(points, Color(a.shade, alpha))
			v.draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3]]), Color(energy, alpha), 1.4, String(a.background_id) != "paper")
			for y in [-27.0, 0.0, 27.0]:
				v.draw_circle(Vector2(side * (half.x - 7), y), 2.4, Color(a.detail, alpha), true, -1, true)
	var p: Dictionary = _faded(a, alpha)
	var e: Color = Color(energy, alpha)
	match String(a.background_id):
		"classic": _cyber_core(v, p, e, time, stage)
		"garden": _jungle_core(v, p, e, time, stage)
		"starlight": _cosmic_core(v, p, e, time, stage)
		"paper": _pixel_core(v, p, e, time, stage)
		"dusk": _lava_core(v, p, e, time, stage)
		"lagoon": _abyss_core(v, p, e, time, stage)
	for index in range(stage):
		var at := Vector2(float(index - (stage - 1) * 0.5) * 8.0, 43.0)
		v.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3), at + Vector2(3, 0), at + Vector2(0, 3), at + Vector2(-3, 0)]), e)
	if stage == 3:
		for index in range(5):
			var fraction: float = fmod(time * 1.2 + index * 0.217, 1.0)
			var angle: float = float(index) * 2.4 + time * 0.15
			var at: Vector2 = Vector2.from_angle(angle) * (28.0 + fraction * 19.0)
			v.draw_line(at, at + Vector2.from_angle(angle + 0.5) * 3.0, Color(energy.lerp(RIM, 0.5), alpha * (1.0 - fraction)), 1.3, true)


static func _cyber_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	_poly(v, _cut(51, 13), p.shade, p.accent, 1.3)
	for side in [-1.0, 1.0]:
		_poly(v, _points([Vector2(-43, side * 14), Vector2(-26, side * 38), Vector2(27, side * 36), Vector2(44, side * 14), Vector2(31, side * 7), Vector2(-31, side * 7)]), p.body, p.detail, 1.1)
		for index in range(4):
			var x: float = -27.0 + index * 17.0
			v.draw_line(Vector2(x, side * 24), Vector2(x + 7, side * 17), p.ink, 3.0, true)
			v.draw_line(Vector2(x, side * 25), Vector2(x + 7, side * 18), e, 1.0, true)
	for side in [-1.0, 1.0]:
		_poly(v, _points([Vector2(side * 29, -41), Vector2(side * 46, -45), Vector2(side * 41, -17), Vector2(side * 23, -11)]), p.shade, p.rim, 1.0)
	_reactor(v, e, p.detail, time, 21.0, stage, false)
	for side in [-1.0, 1.0]:
		v.draw_line(Vector2(side * 28, 16), Vector2(side * 38, 37), p.ink, 5.0, true)
		v.draw_line(Vector2(side * 28, 16), Vector2(side * 38, 37), e, 1.8, true)


static func _jungle_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	_poly(v, _points([Vector2(-45, -24), Vector2(-30, -47), Vector2(0, -39), Vector2(31, -47), Vector2(47, -21), Vector2(43, 28), Vector2(23, 44), Vector2(-26, 43), Vector2(-47, 20)]), p.shade, p.rim, 1.1)
	for row in range(4):
		for column in range(4):
			var at := Vector2(-29 + column * 19 + (row % 2) * 3, -28 + row * 18)
			var leaf := PackedVector2Array([at + Vector2(-8, -6), at + Vector2(5, -8), at + Vector2(10, 2), at + Vector2(0, 10), at + Vector2(-8, 3)])
			_poly(v, leaf, p.body, p.shade, 0.9)
			v.draw_line(at + Vector2(0, -4), at + Vector2(1, 6), p.accent, 0.8, true)
	for side in [-1.0, 1.0]:
		var vine := PackedVector2Array([Vector2(side * 34, 37), Vector2(side * 43, 19), Vector2(side * (38 + sin(time * 1.8) * 2), 0), Vector2(side * 45, -19), Vector2(side * 35, -38)])
		v.draw_polyline(vine, p.ink, 5, true)
		v.draw_polyline(vine, e, 1.8, true)
		for y in [-28, 26]:
			_poly(v, _points([Vector2(side * 35, y), Vector2(side * 50, y - 8), Vector2(side * 47, y + 7)]), p.body, p.accent, 0.8)
	_reactor(v, e, p.detail, time * 0.45, 13, stage, false)


static func _cosmic_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	_poly(v, _points([Vector2(0, -51), Vector2(19, -38), Vector2(44, -43), Vector2(40, -16), Vector2(52, 3), Vector2(35, 25), Vector2(29, 46), Vector2(0, 38), Vector2(-29, 46), Vector2(-37, 22), Vector2(-51, 0), Vector2(-39, -20), Vector2(-42, -43), Vector2(-18, -38)]), p.shade, p.accent, 1.1)
	for side in [-1.0, 1.0]:
		_poly(v, _points([Vector2(side * 12, -17), Vector2(side * 30, -35), Vector2(side * 37, -7), Vector2(side * 25, 23), Vector2(side * 9, 30)]), p.body, p.detail, 1.0)
		for index in range(4):
			var at := Vector2(side * (24 + sin(index) * 4), -20 + index * 13)
			v.draw_circle(at, 2.0, e, true, -1, true)
	_reactor(v, e, p.detail, -time * 0.65, 23, stage, false)
	for index in range(8):
		var angle: float = index * TAU / 8.0 + time * 0.08
		var at := Vector2.from_angle(angle) * 39
		v.draw_line(at - Vector2(2, 0), at + Vector2(2, 0), p.rim, 0.9, true)
		v.draw_line(at - Vector2(0, 2), at + Vector2(0, 2), p.rim, 0.9, true)


static func _pixel_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	_poly(v, _points([Vector2(-48, -28), Vector2(-32, -28), Vector2(-32, -48), Vector2(32, -48), Vector2(32, -28), Vector2(48, -28), Vector2(48, 28), Vector2(32, 28), Vector2(32, 48), Vector2(-32, 48), Vector2(-32, 28), Vector2(-48, 28)]), p.shade, p.rim, 1.0)
	for side in [-1.0, 1.0]:
		v.draw_rect(Rect2(Vector2(side * 30 - 9, -32), Vector2(18, 64)), p.body)
		v.draw_rect(Rect2(Vector2(side * 30 - 5, -26), Vector2(10, 20)), p.accent)
		for index in range(4): v.draw_rect(Rect2(Vector2(side * 30 - 3, 3 + index * 6), Vector2(6, 3)), p.ink)
	_poly(v, _cut(22, 8), p.ink, e, 2)
	var bright: Color = e.lerp(p.rim, 0.35 + sin(time * (3 + stage)) * 0.2)
	_poly(v, _points([Vector2(0, -16), Vector2(12, -16), Vector2(12, -8), Vector2(18, -8), Vector2(18, 8), Vector2(8, 8), Vector2(8, 17), Vector2(-8, 17), Vector2(-8, 8), Vector2(-18, 8), Vector2(-18, -8), Vector2(-12, -8), Vector2(-12, -16)]), bright, p.detail, 1.0)
	v.draw_rect(Rect2(-5, -5, 10, 10), p.rim)


static func _lava_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	_poly(v, _points([Vector2(-50, -27), Vector2(-37, -48), Vector2(-18, -39), Vector2(0, -50), Vector2(18, -39), Vector2(37, -48), Vector2(50, -27), Vector2(43, -4), Vector2(49, 23), Vector2(26, 47), Vector2(0, 38), Vector2(-28, 47), Vector2(-48, 22), Vector2(-42, -3)]), p.shade, p.detail, 1.2)
	for side in [-1.0, 1.0]:
		for index in range(3):
			var y: float = -28.0 + index * 23.0
			_poly(v, _points([Vector2(side * 8, y - 7), Vector2(side * 27, y - 13), Vector2(side * 44, y - 3), Vector2(side * 35, y + 14), Vector2(side * 13, y + 11)]), p.body, p.ink, 1.2)
			var crack := PackedVector2Array([Vector2(side * 12, y), Vector2(side * 24, y + 3), Vector2(side * 31, y - 3), Vector2(side * 39, y + 2)])
			v.draw_polyline(crack, e, 1.6, true)
	_reactor(v, e, p.detail, time * 0.7, 18 + sin(time * 3) * 1.5, stage, false)
	_poly(v, _points([Vector2(-5, -23), Vector2(0, -38), Vector2(6, -21), Vector2(17, -14), Vector2(7, 4), Vector2(0, 14), Vector2(-10, 3), Vector2(-17, -13)]), p.ink, e, 1)


static func _abyss_core(v, p: Dictionary, e: Color, time: float, stage: int) -> void:
	for index in range(6):
		var side: float = -1.0 if index < 3 else 1.0
		var y: float = -28 + (index % 3) * 27
		var tentacle := PackedVector2Array([Vector2(side * 22, y), Vector2(side * 36, y - 4), Vector2(side * 48, y + sin(time * 2.5 + index) * 4), Vector2(side * 47, y + 10), Vector2(side * 38, y + 8)])
		v.draw_polyline(tentacle, p.ink, 9.0, true)
		v.draw_polyline(tentacle, p.body, 6.0, true)
		v.draw_polyline(tentacle, e, 1.1, true)
	_poly(v, _points([Vector2(0, -48), Vector2(26, -36), Vector2(37, -13), Vector2(33, 19), Vector2(20, 38), Vector2(0, 47), Vector2(-22, 38), Vector2(-35, 18), Vector2(-38, -12), Vector2(-26, -36)]), p.shade, p.rim, 1.1)
	for side in [-1.0, 1.0]:
		_poly(v, _points([Vector2(side * 8, -28), Vector2(side * 27, -21), Vector2(side * 28, 15), Vector2(side * 13, 30), Vector2(side * 6, 9)]), p.body, p.accent, 1.1)
		for y in [-20, -5, 10, 25]:
			v.draw_circle(Vector2(side * 24, y), 2.4, Color(e, e.a * (0.6 + sin(time * 3 + y) * 0.25)), true, -1, true)
	_reactor(v, e, p.detail, time * 0.5, 16, stage, false)


static func _head(v, head: Dictionary, role: String, a: Dictionary, energy: Color, time: float, stage: int, alpha: float) -> void:
	var p: Dictionary = _faded(a, alpha)
	var e: Color = Color(energy, alpha)
	var world: String = String(a.background_id)
	var warning: bool = String(head.get("attack_phase", "")) in ["warning", "charging"]
	var active: bool = String(head.get("attack_phase", "")) in ["active", "firing"]
	var charge: float = clampf(float(head.get("charge_progress", 0.4)), 0.0, 1.0)
	var glow: Color = Color(WARN if warning else RIM if active else energy, alpha)
	# A characteristic world-specific skull, followed by role-specific anatomy.
	match world:
		"classic":
			_poly(v, _points([Vector2(-19, -15), Vector2(-10, -22), Vector2(10, -19), Vector2(23, -9), Vector2(23, 9), Vector2(10, 19), Vector2(-10, 22), Vector2(-19, 15)]), p.body, p.accent, 1.0)
			for side in [-1.0, 1.0]: v.draw_line(Vector2(-13, side * 10), Vector2(3, side * 14), p.ink, 3, true)
		"garden":
			_poly(v, _points([Vector2(-19, -13), Vector2(-7, -22), Vector2(10, -18), Vector2(21, -9), Vector2(23, 0), Vector2(21, 9), Vector2(10, 18), Vector2(-7, 22), Vector2(-19, 13)]), p.body, p.accent, 1.0)
			for side in [-1.0, 1.0]:
				_poly(v, _points([Vector2(-14, side * 8), Vector2(-16, side * 16), Vector2(-8, side * 14), Vector2(-2, side * 7)]), p.shade, p.detail, 0.8)
		"starlight":
			_poly(v, _points([Vector2(-21, 0), Vector2(-14, -18), Vector2(-2, -23), Vector2(9, -16), Vector2(23, -7), Vector2(19, 0), Vector2(23, 7), Vector2(9, 16), Vector2(-2, 23), Vector2(-14, 18)]), p.shade, p.accent, 1.0)
			_poly(v, _points([Vector2(-8, -13), Vector2(13, -8), Vector2(17, 0), Vector2(13, 8), Vector2(-8, 13), Vector2(-13, 0)]), p.body, p.detail, 0.9)
		"paper":
			_poly(v, _points([Vector2(-20, -12), Vector2(-12, -12), Vector2(-12, -20), Vector2(12, -20), Vector2(12, -12), Vector2(20, -12), Vector2(20, 12), Vector2(12, 12), Vector2(12, 20), Vector2(-12, 20), Vector2(-12, 12), Vector2(-20, 12)]), p.body, p.rim, 1.0)
			v.draw_rect(Rect2(-12, -12, 24, 24), p.shade)
		"dusk":
			_poly(v, _points([Vector2(-21, -11), Vector2(-11, -21), Vector2(4, -17), Vector2(15, -19), Vector2(23, -5), Vector2(21, 7), Vector2(11, 18), Vector2(-4, 20), Vector2(-19, 12)]), p.shade, p.detail, 1.1)
			v.draw_polyline(PackedVector2Array([Vector2(-12, -4), Vector2(-2, -9), Vector2(5, -4), Vector2(14, -8)]), e, 1.4, true)
		"lagoon":
			_poly(v, _points([Vector2(-21, 0), Vector2(-15, -17), Vector2(0, -21), Vector2(17, -13), Vector2(23, 0), Vector2(17, 13), Vector2(0, 21), Vector2(-15, 17)]), p.body, p.accent, 1.0)
			for side in [-1.0, 1.0]:
				v.draw_polyline(PackedVector2Array([Vector2(-12, side * 9), Vector2(-21, side * 16), Vector2(-17, side * 20), Vector2(-8, side * 16)]), p.detail, 1.6, true)
	match role:
		"destruction":
			for side in [-1.0, 1.0]:
				_poly(v, _points([Vector2(-9, side * 9), Vector2(-15, side * 15), Vector2(-8, side * 23), Vector2(5, side * 23), Vector2(-2, side * 17), Vector2(2, side * 10)]), p.shade, glow, 1.0)
			_poly(v, _points([Vector2(5, -9), Vector2(20, -7), Vector2(24, 0), Vector2(20, 7), Vector2(5, 9), Vector2(9, 0)]), p.ink, p.detail, 1.0)
			for side in [-1.0, 1.0]: v.draw_line(Vector2(14, side * 4), Vector2(18, side * 1.5), p.rim, 1.7, true)
			if warning or stage == 3: v.draw_arc(Vector2(1, 0), 18, time * 2, time * 2 + PI * 1.45, 18, Color(glow, alpha * 0.6), 1.2, true)
		"projectile":
			_poly(v, _points([Vector2(2, -11), Vector2(20, -9), Vector2(24, -5), Vector2(24, 5), Vector2(20, 9), Vector2(2, 11)]), p.shade, p.rim, 1.0)
			v.draw_line(Vector2(6, -6), Vector2(21, -5), e, 1.4, true)
			v.draw_line(Vector2(6, 6), Vector2(21, 5), e, 1.4, true)
			v.draw_circle(Vector2(18, 0), 5.0, p.ink, true, -1, true)
			v.draw_circle(Vector2(19, 0), 2.6 + (charge * 1.4 if warning else 0.0), glow, true, -1, true)
			if warning: v.draw_arc(Vector2(14, 0), 10, -PI * 0.5, PI * 0.5, 18, glow, 1.4, true)
			if active: v.draw_line(Vector2(17, 0), Vector2(24, 0), p.rim, 3.0, true)
		"summon":
			for index in range(3):
				var y: float = -13 + index * 13
				_poly(v, _points([Vector2(-10, y - 4), Vector2(-20, y - 4), Vector2(-23, y), Vector2(-19, y + 4), Vector2(-10, y + 4)]), p.shade, p.detail, 0.9)
			var rune_center := Vector2(4, 0)
			v.draw_arc(rune_center, 12.0, -time * 1.6, -time * 1.6 + TAU * 0.85, 22, glow, 1.4, world != "paper")
			for index in range(3):
				var at: Vector2 = rune_center + Vector2.from_angle(index * TAU / 3 + time * 0.8) * 8.5
				v.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -2), at + Vector2(2, 1), at + Vector2(-2, 1)]), glow)
			v.draw_circle(rune_center, 2.3, p.rim, true, -1, true)
	# Eyes retain high contrast for each world and attack role.
	for side in [-1.0, 1.0]:
		var eye := Vector2(4, side * 11)
		v.draw_line(eye - Vector2(3, side), eye + Vector2(3, -side), p.ink, 4.6, true)
		v.draw_line(eye - Vector2(2, side * 0.5), eye + Vector2(2, -side * 0.5), glow, 2.1, true)


static func _draw_hazard(v, region: Dictionary, a: Dictionary, time: float) -> void:
	var rect: Rect2 = region.rect
	var center: Vector2 = rect.get_center()
	var active: bool = String(region.kind) == "danger"
	var kind: String = String(region.get("effect_kind", ""))
	var pulse: float = 0.5 + 0.5 * sin(time * (15.0 if active else 7.0))
	var tint: Color = HOT.lerp(a.detail, 0.12) if active else WARN
	v.draw_rect(rect.grow(-1.4), Color(INK, 0.85))
	v.draw_rect(rect.grow(-2.4), Color(tint, (0.27 if active else 0.08) + pulse * 0.08))
	var world: String = String(a.background_id)
	if kind == "hydra_projectile":
		var axis: Vector2 = Vector2(region.get("axis", Vector2.RIGHT)).normalized()
		if axis == Vector2.ZERO: axis = Vector2.RIGHT
		var side: Vector2 = axis.orthogonal()
		v.draw_line(center - axis * 9, center + axis * 9, tint, 1.1, true)
		v.draw_polyline(PackedVector2Array([center + axis * 2 + side * 4, center + axis * 7, center + axis * 2 - side * 4]), tint, 1.2, true)
	elif kind == "hydra_summon":
		v.draw_arc(center, 9.0, time * 2, time * 2 + TAU * 0.8, 20, tint, 1.3, world != "paper")
		_poly(v, _star(center, 6, 3, 3), Color(a.shade, 0.9), tint, 1.0)
	elif active:
		match world:
			"classic":
				_poly(v, _cut_at(center, 8, 3), a.shade, tint, 1.2)
				v.draw_polyline(PackedVector2Array([center + Vector2(-5, 4), center + Vector2(-1, -5), center + Vector2(3, 1), center + Vector2(6, -4)]), RIM, 1.1, true)
			"garden":
				for index in range(3):
					var at := center + Vector2(-6 + index * 6, 4)
					_poly(v, _points([at + Vector2(-3, 4), at + Vector2(0, -10), at + Vector2(4, 2)]), a.body, tint, 0.9)
			"starlight":
				v.draw_arc(center, 9, time, time + TAU * 0.85, 20, tint, 2.0, true)
				_poly(v, _star(center, 7, 3, 5), a.shade, RIM, 0.8)
			"paper":
				v.draw_rect(Rect2(center - Vector2(8, 4), Vector2(16, 8)), tint)
				v.draw_rect(Rect2(center - Vector2(4, 8), Vector2(8, 16)), tint)
				v.draw_rect(Rect2(center - Vector2.ONE * 2, Vector2.ONE * 4), RIM)
			"dusk":
				_poly(v, _points([center + Vector2(-9, 6), center + Vector2(-5, -6), center + Vector2(0, -10), center + Vector2(5, -4), center + Vector2(9, 7)]), a.shade, tint, 1.2)
				v.draw_polyline(PackedVector2Array([center + Vector2(-5, 4), center + Vector2(-1, -4), center + Vector2(3, 2), center + Vector2(6, 0)]), RIM, 1.2, true)
			"lagoon":
				for index in range(3):
					var at := center + Vector2(-6 + index * 6, 3)
					v.draw_polyline(PackedVector2Array([at + Vector2(0, 6), at + Vector2(sin(time * 3 + index) * 3, -2), at + Vector2(1, -8)]), tint, 2.1, true)
	else:
		v.draw_rect(rect.grow(-4), tint, false, 1.1, true)
		for side in [-1.0, 1.0]: v.draw_line(center + Vector2(-5, side * 5), center + Vector2(5, -side * 5), tint, 1.3, true)
	var duration: float = maxf(0.001, float(region.get("duration", 1.0)))
	var ratio: float = clampf(float(region.get("remaining", duration)) / duration, 0.0, 1.0)
	v.draw_rect(Rect2(rect.position + Vector2(5, 23), Vector2(18 * ratio, 1.3)), tint)
	if kind == "hydra_block":
		v.draw_line(rect.position + Vector2(6, 3), rect.position + Vector2(22, 3), tint, 2.0, true)


static func _draw_unit(v, region: Dictionary, a: Dictionary, time: float) -> void:
	var center: Vector2 = (region.get("visual_rect", region.rect) as Rect2).get_center()
	var state: Dictionary = region.state
	if String(region.kind) == "creature" and Vector2i(state.get("size", Vector2i.ONE)) != Vector2i.ONE:
		v._draw_extreme_hull_world(region.get("visual_rect", region.rect))
	var heading: Vector2 = Vector2(state.get("heading", Vector2i.RIGHT))
	var angle: float = float(region.get("visual_angle", heading.angle() if heading != Vector2.ZERO else 0.0))
	# The 0.84 inner fit includes sharp polygon joins at diagonal headings;
	# the true occupied tile remains fixed, including all warning/collision data.
	v.draw_set_transform(center, angle, Vector2.ONE * 0.84)
	var world: String = String(a.background_id)
	var e: Color = (a.accent as Color).lerp(HOT, 0.48)
	if String(region.kind) == "projectile":
		match world:
			"classic":
				_poly(v, _points([Vector2(-10, -3), Vector2(5, -4), Vector2(11, 0), Vector2(5, 4), Vector2(-10, 3), Vector2(-6, 0)]), e, RIM, 0.8)
			"garden":
				_poly(v, _points([Vector2(-10, -4), Vector2(1, -6), Vector2(11, 0), Vector2(1, 6), Vector2(-10, 4), Vector2(-4, 0)]), a.body, RIM, 0.8)
				v.draw_line(Vector2(-6, 0), Vector2(8, 0), e, 1.4, true)
			"starlight":
				_poly(v, _star(Vector2.ZERO, 10, 4, 4), a.shade, e, 1.4)
				v.draw_circle(Vector2.ZERO, 3.5, RIM, true, -1, true)
			"paper":
				v.draw_rect(Rect2(-10, -3, 17, 6), INK)
				v.draw_rect(Rect2(-7, -2, 14, 4), e)
				v.draw_rect(Rect2(5, -4, 5, 8), RIM)
			"dusk":
				_poly(v, _points([Vector2(-11, -6), Vector2(-3, -4), Vector2(4, -8), Vector2(11, -2), Vector2(9, 5), Vector2(1, 8), Vector2(-5, 3), Vector2(-11, 5)]), HOT, a.detail, 1.0)
				v.draw_circle(Vector2(4, 0), 3.3, RIM, true, -1, true)
			"lagoon":
				_poly(v, _points([Vector2(-11, 0), Vector2(-2, -6), Vector2(7, -6), Vector2(11, 0), Vector2(7, 6), Vector2(-2, 6)]), a.shade, e, 1.2)
				v.draw_arc(Vector2(4, 0), 4, -1.8, 1.8, 12, RIM, 1.2, true)
	else:
		# Six authored little servants; none borrow the normal enemy sprites.
		match world:
			"classic":
				_poly(v, _cut(8, 3), a.shade, e, 1.0)
				for side in [-1.0, 1.0]:
					v.draw_line(Vector2(-5, side * 5), Vector2(5, side * 10), RIM, 1.1, true)
					v.draw_circle(Vector2(2, side * 3), 1.6, e, true, -1, true)
			"garden":
				_poly(v, _points([Vector2(-8, -4), Vector2(-3, -9), Vector2(6, -7), Vector2(9, 0), Vector2(6, 7), Vector2(-3, 9), Vector2(-8, 4)]), a.body, a.accent, 1.0)
				for side in [-1.0, 1.0]: v.draw_polyline(PackedVector2Array([Vector2(-5, side * 3), Vector2(-9, side * 9), Vector2(-2, side * 8)]), a.detail, 1.2, true)
			"starlight":
				_poly(v, _star(Vector2.ZERO, 10, 6, 5), a.shade, e, 1.0)
				v.draw_circle(Vector2(2, 0), 3.5, RIM, true, -1, true)
				v.draw_circle(Vector2(3, 0), 1.8, INK, true, -1, true)
			"paper":
				_poly(v, _points([Vector2(-8, -5), Vector2(-4, -5), Vector2(-4, -9), Vector2(4, -9), Vector2(4, -5), Vector2(8, -5), Vector2(8, 7), Vector2(4, 7), Vector2(4, 10), Vector2(-4, 10), Vector2(-4, 7), Vector2(-8, 7)]), a.body, RIM, 1.0)
				v.draw_rect(Rect2(2, -2, 3, 3), e)
			"dusk":
				_poly(v, _points([Vector2(-9, 6), Vector2(-6, -4), Vector2(-9, -9), Vector2(-1, -5), Vector2(4, -10), Vector2(7, -3), Vector2(9, 4), Vector2(3, 9), Vector2(-4, 8)]), a.shade, HOT, 1.0)
				v.draw_line(Vector2(1, -2), Vector2(5, 1), RIM, 2.0, true)
			"lagoon":
				_poly(v, _points([Vector2(-8, -3), Vector2(-4, -8), Vector2(4, -9), Vector2(9, -2), Vector2(7, 5), Vector2(-1, 7), Vector2(-8, 3)]), a.shade, e, 1.0)
				for index in range(3):
					v.draw_polyline(PackedVector2Array([Vector2(-4 + index * 4, 4), Vector2(-6 + index * 4, 10), Vector2(-2 + index * 4, 9)]), a.detail, 1.2, true)
		var life: float = clampf(float(state.get("remaining", 1)) / maxf(0.001, float(state.get("duration", 1))), 0.0, 1.0)
		v.draw_arc(Vector2.ZERO, 11.4, -PI * 0.5, -PI * 0.5 + TAU * life, 24, Color(e, 0.45), 0.9, true)
	v.draw_set_transform(Vector2.ZERO)


static func _reactor(v, e: Color, detail: Color, time: float, radius: float, stage: int, pixel: bool) -> void:
	v.draw_circle(Vector2.ZERO, radius + 3, Color(INK, e.a), true, -1, true)
	v.draw_arc(Vector2.ZERO, radius, time * (0.8 + stage * 0.3), time * (0.8 + stage * 0.3) + TAU * 0.83, 32, e, 2.3, not pixel)
	v.draw_arc(Vector2.ZERO, radius - 5, -time * 1.4, -time * 1.4 + TAU * 0.75, 24, detail, 1.5, not pixel)
	_poly(v, _star(Vector2.ZERO, radius * 0.45, radius * 0.22, 3), e, Color(RIM, e.a), 0.7)


static func _faded(a: Dictionary, alpha: float) -> Dictionary:
	return {"body": Color(a.body, alpha), "shade": Color(a.shade, alpha), "accent": Color(a.accent, alpha),
		"detail": Color(a.detail, alpha), "ink": Color(INK, alpha), "rim": Color(RIM, alpha)}


static func _poly(v, points: PackedVector2Array, fill: Color, edge: Color, width: float) -> void:
	if points.size() < 3: return
	v.draw_colored_polygon(points, fill)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	v.draw_polyline(loop, Color(INK, edge.a), width + 1.6, true)
	v.draw_polyline(loop, edge, width, true)


static func _points(values: Array) -> PackedVector2Array:
	return PackedVector2Array(values)


static func _cut(half: float, cut: float) -> PackedVector2Array:
	return _cut_at(Vector2.ZERO, half, cut)


static func _cut_at(at: Vector2, half: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-half + cut, -half), at + Vector2(half - cut, -half),
		at + Vector2(half, -half + cut), at + Vector2(half, half - cut), at + Vector2(half - cut, half),
		at + Vector2(-half + cut, half), at + Vector2(-half, half - cut), at + Vector2(-half, -half + cut)])


static func _star(at: Vector2, radius: float, inner: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count * 2): points.append(at + Vector2.from_angle(float(index) * PI / count) * (radius if index % 2 == 0 else inner))
	return points


static func _valid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Layout.COLUMNS and cell.y < Layout.ROWS
