extends RefCounted
const Layout = preload("res://scripts/presentation/board_layout.gd")
## Small, authored motion details layered over the 108 existing silhouettes.
## These details stay inside their body's conservative artwork envelope.

const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const INK := Color("101923")
const LIGHT := Color("f4f5e9")
const WARNING := Color("f8d181")
const IDS := ["mine", "beetle", "chaser", "bomb", "thief", "frost", "laser", "teleport",
	"spider", "poison", "electric_beetle", "projectile_hunter", "rammer", "shadow_snake",
	"illusionist", "arsonist", "gravity_core", "summoner"]


# Silhouette left behind by each actor. Uses the already loaded comic atlas.
const SIGNATURE := {"mine": Ink.SIGHT, "beetle": Ink.DUST, "chaser": Ink.COMET,
	"bomb": Ink.BLAST, "thief": Ink.GLINT, "frost": Ink.ICE, "laser": Ink.BEAM,
	"teleport": Ink.GATE, "spider": Ink.SILK, "poison": Ink.SPORES, "electric_beetle": Ink.VOLTAGE,
	"projectile_hunter": Ink.SIGHT, "rammer": Ink.FRACTURE, "shadow_snake": Ink.COMET,
	"illusionist": Ink.GATE, "arsonist": Ink.FLAME, "gravity_core": Ink.VORTEX, "summoner": Ink.SIGIL}


static func draw_actor(v, enemy_id: String, a: Dictionary, seconds: float, state: Dictionary, motion: Dictionary) -> void:
	var accent: Color = a.accent
	var detail: Color = a.detail
	var gait: float = float(motion.get("gait", 0.0))
	var attack: float = float(motion.get("attack", 0.0))
	var charge: float = float(motion.get("charge", 0.0))
	var feeding: float = float(motion.get("feeding", 0.0))
	var phase: String = String(state.get("phase", "active"))
	var world: String = String(a.background_id)
	# Existing attack envelopes drive the light on the artwork itself.
	detail = detail.lerp(LIGHT, 0.24 * maxf(attack, charge * charge))
	var moving := float(motion.get("motion", 0.))
	# A different contact point for each cast. Its recoil settles on the actor clock.
	if attack > 0.01 and SIGNATURE.has(enemy_id):
		var recover := 1.0 - attack
		var nozzle := Vector2(5, 0)
		if enemy_id in ["spider", "rammer", "thief"]: nozzle = Vector2(-7, 3)
		elif enemy_id in ["summoner", "poison", "arsonist"]: nozzle = Vector2(0, -6)
		Ink.stamp(v, nozzle, 9.0 + 10.0 * sin(PI * recover), SIGNATURE[enemy_id], recover, Color(detail, attack * 0.88))
	match enemy_id:
		"mine":
			Ink.stamp(v,Vector2.ZERO,18.+2.*gait,Ink.SIGHT,seconds*.43,Color(accent,.76))
			var latch := Vector2.from_angle(seconds * 0.8) * 5.0
			v.draw_line(latch, latch + latch.orthogonal() * 0.36, Color(detail, 0.76), 1.2, true)
			# A living warning lamp, plus four separate mechanical/organic fuses.
			v.draw_circle(Vector2.ZERO, 2.2 + 0.5 * gait, Color(detail, 0.55 + absf(gait) * 0.45), true, -1, true)
			for index in range(4):
				var direction := Vector2.from_angle(float(index) * PI * 0.5)
				var start: Vector2 = direction * 5.4
				var end: Vector2 = direction * (7.1 + absf(gait) * 0.6)
				v.draw_line(start, end, LIGHT if index == int(seconds * 2.0) % 4 else accent, 1.0, true)
		"beetle":
			if moving > .02:
				Ink.stamp(v,Vector2(-6,4.*gait),10.+moving*5.,Ink.DUST,seconds*.85,Color(detail,.6*moving))
			for side in [-1.0, 1.0]:
				v.draw_line(Vector2(-5, side * (1.7 + gait * 0.55)), Vector2(0, side * 3.6), Color(accent, 0.72), 1.0, true)
			# The shell catches a travelling glint while the actual legs walk.
			var x: float = -4.0 + fmod(seconds * 5.0, 8.0)
			v.draw_line(Vector2(x, -3.3), Vector2(x + 1.8, -1.8), Color(LIGHT, 0.65), 0.9, true)
			v.draw_circle(Vector2(6, gait * 0.4), 0.7, detail, true, -1, true)
		"chaser":
			if moving > .02:
				Ink.stamp(v,Vector2(-9,0),14.+4.*moving,Ink.COMET,seconds,Color(accent,.66*moving))
			# A wave passes down the existing long body; the head stays anchored.
			if moving > 0.1:
				v.draw_arc(Vector2(7,0), 4.0 + moving, -0.8, 0.8, 8, Color(LIGHT,moving * 0.86), 1.2, true)
			if bool(state.get("compact_chaser", false)):
				v.draw_arc(Vector2.ZERO, 14.0, -0.6 + gait * 0.1, 0.6 + gait * 0.1, 10, accent, 1.2, true)
			elif (state.get("body_cells", []) as Array).size() > 1:
				for index in range(4):
					var at := Vector2(-27 + index * 16, -6 + sin(seconds * 8.5 - index * 0.8) * 1.5)
					v.draw_line(at, at + Vector2(6, 0), Color(detail, 0.65), 1.1, true)
				v.draw_arc(Vector2(34, 0), 5.0, -0.6 + gait * 0.1, 0.6 + gait * 0.1, 10, accent, 1.2, true)
			else:
				v.draw_arc(Vector2.ZERO, 4.0, -0.7 + gait * 0.1, 0.7 + gait * 0.1, 10, accent, 1.0, true)
		"bomb":
			var urgency: float = 1.0 - clampf(float(state.get("phase_left", 3.0)) / 3.0, 0.0, 1.0)
			var intensity: float = 0.25 + 0.75 * pow(absf(gait), 3.0)
			v.draw_arc(Vector2.ZERO, 6.4, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.08, 1.0 - urgency), 24, Color(WARNING, intensity), 1.6, true)
			Ink.stamp(v,Vector2.ZERO,21.+urgency*5.,Ink.SIGHT,seconds*.66,Color(WARNING,.5+urgency*.4))
			var flick := fposmod(seconds * (1.8 + urgency * 2.2), 1.0)
			v.draw_line(Vector2(3.2,-6.2) + Vector2(2,-3) * flick, Vector2(3.2,-6.2) + Vector2(3,-5) * flick, Color(WARNING, 1.0-flick), 1.2, true)
			_spark(v, Vector2(3.2, -6.2), world, detail, seconds * 3.0, 1.2)
		"thief":
			var sniff := maxf(0.0, sin(seconds * 4.0))
			v.draw_arc(Vector2(5,-1), 2.1 + sniff * 1.4, -0.6, 0.6, 6, Color(detail, sniff * 0.78), 1.0, true)
			# The short mouth movement is driven only by the real food event.
			if feeding > 0.0:
				Ink.stamp(v,Vector2(6,-5),14.*feeding,Ink.GLINT,seconds,Color("ffcf9e"))
				v.draw_arc(Vector2(4.8, 0), 2.7 + sin(feeding * PI * 5.0) * 0.4, -1.0, 1.0, 9, INK, 1.1, true)
				for side in [-1, 1]:
					_spark(v, Vector2(1.5, side * (2.5 + feeding)), world, WARNING, seconds, 0.6)
			else:
				v.draw_line(Vector2(-5, -3 + gait * 0.5), Vector2(-2, -3 + gait * 0.5), Color(LIGHT, 0.5), 0.9, true)
		"frost":
			Ink.stamp(v,Vector2(4.5,-1.5),11.+charge*10.,Ink.ICE,seconds*.52,Color(detail,.7))
			var breath := fposmod(seconds * 0.56, 1.0)
			Ink.stamp(v, Vector2(4 + breath * 5, -3 - breath * 2), 8.0 * sin(PI * breath), Ink.ICE, breath, Color(LIGHT, 0.65))
			# Three tiny ice motes travel on different paths, inside the ice silhouette.
			for index in range(3):
				var angle: float = float(index) * TAU / 3.0 + seconds * 0.7
				var at: Vector2 = Vector2.from_angle(angle) * (6.0 + sin(seconds * 2.0 + index) * 0.7)
				_spark(v, at, world, LIGHT, seconds + index, 0.65)
		"laser":
			if charge+attack>0.: Ink.stamp(v,Vector2(6,0),12.+6.*charge,Ink.SIGHT,seconds,Color(WARNING,.88))
			var radius: float = 2.8 + charge * 2.0
			for side in [-1, 1]:
				v.draw_line(Vector2(-4, side * 4.0), Vector2(1.5 + gait * 0.7, side * 4.0), detail, 0.9, true)
			v.draw_arc(Vector2(5.0, 0), radius, -1.2, 1.2, 14, LIGHT if phase == "attack_active" else accent, 1.2 + charge * 0.6, true)
		"teleport":
			Ink.stamp(v,Vector2.ZERO,20.,Ink.GATE,seconds*.37,Color(accent,.54+charge*.3))
			var scan_y := sin(seconds * 2.8) * 5.0
			v.draw_line(Vector2(-6, scan_y), Vector2(4, scan_y), Color(detail, 0.42), 1.0)
			# Broken scan fragments materialize around a fully opaque lethal body.
			for index in range(4):
				var progress: float = fmod(seconds * (1.4 if charge > 0.0 else 0.45) + index * 0.25, 1.0)
				var at := Vector2(-7 + index * 4.0, 7.0 - progress * 13.0)
				_spark(v, at, world, detail, seconds + index, 0.6 + charge * 0.4)
		"spider":
			if state.get("hunting", false):
				for side: int in [-1,1]: Ink.stamp(v,Vector2(9,side*7),10.+2.*gait,Ink.GLINT,seconds,Color("ff8c99"))
			var tug := 0.5 + 0.5 * sin(seconds * (9.0 if state.get("hunting", false) else 3.0))
			v.draw_arc(Vector2(-6,0), 3.0 + tug * 1.8, 2.0, 4.2, 8, Color(detail, 0.74), 1.15, true)
			# The abdomen spinneret draws actual short silk, independently of legs.
			var silk := PackedVector2Array()
			for index in range(7):
				var x: float = -10.0 - float(index) * 1.8
				silk.append(Vector2(x, sin(seconds * 9.0 + index * 0.6) * (0.7 + index * 0.12)))
			v.draw_polyline(silk, INK, 2.4, true)
			v.draw_polyline(silk, Color(LIGHT, 0.82), 0.9, true)
		"poison":
			var swell := 0.5 + 0.5 * sin(seconds * 2.1)
			v.draw_arc(Vector2(0,-1), 5.0 + swell, -2.8, -0.5, 10, Color(accent, 0.5 + 0.3 * swell), 1.1, true)
			Ink.stamp(v,Vector2(0,-5),20.,Ink.SPORES,seconds*.55,Color(detail,.87))
			for index in range(3):
				var progress: float = fmod(seconds * 0.7 + index * 0.33, 1.0)
				var at := Vector2(-5 + index * 4.5 + sin(seconds * 1.5 + index), 3 - progress * 9)
				_spark(v, at, world, accent, seconds + index, 0.6 + progress * 0.6)
		"electric_beetle":
			if charge+attack>0.: Ink.stamp(v,Vector2.ZERO,32.,Ink.VOLTAGE,seconds*1.8,Color(detail,.94))
			for side in [-1, 1]:
				var y: float = side * 14.0
				var points := PackedVector2Array([Vector2(-10, y), Vector2(-3, y + gait * 2), Vector2(2, y - gait * 2), Vector2(10, y)])
				v.draw_polyline(points, INK, 3.3, true)
				v.draw_polyline(points, Color(detail, 0.4 + charge * 0.5 + attack * 0.1), 1.2, true)
		"projectile_hunter":
			if charge>0.: Ink.stamp(v,Vector2(13,0),20.,Ink.SIGHT,seconds*.9,Color(WARNING,.84))
			# Barrel rails visibly pull back on a confirmed shot, never in advance.
			var recoil: float = attack * 3.0
			if attack > 0.04:
				var casing := Vector2(-3 - (1.0 - attack) * 6.0, -4 - sin(PI * attack) * 6.0)
				v.draw_line(casing, casing + Vector2(2,1).rotated(attack * 3), Color(WARNING, attack), 1.5, true)
			for side in [-1, 1]:
				v.draw_line(Vector2(6 - recoil, side * 4), Vector2(17 - recoil, side * 4), detail, 1.7, true)
			if attack > 0.0:
				_spark(v, Vector2(21.5, 0), world, LIGHT, seconds * 5.0, 1.2 + attack * 1.6)
		"rammer":
			if phase == "charging":
				var progress := fposmod(seconds * 4.5, 1.0)
				for i in 3:
					var at := Vector2(-18.0 - 15.0 * progress - i * 4.0, (i - 1) * 7.0)
					v.draw_line(at, at + Vector2(8.0, 0), Color(detail, (1.0 - progress) * 0.78), 1.6, true)
			if phase in ["charging","cooldown"]: Ink.stamp(v,Vector2(-16,5),26.,Ink.DUST,seconds*1.2)
			if phase == "cooldown":
				var settle := clampf(float(motion.get("phase_age", 1.0)) / 0.32, 0.0, 1.0)
				Ink.spiral(v, Vector2(15,0), 18.0, settle, 4, detail)
			# A braced shoulder during wind-up, then fast tread/hoof strokes.
			for index in range(3):
				var x: float = -23 + index * 15 + gait * (2.0 if phase == "charging" else 0.7)
				for side in [-1, 1]:
					v.draw_line(Vector2(x, side * 14), Vector2(x + 4, side * 17), accent, 1.3, true)
			if charge > 0.0:
				v.draw_arc(Vector2(23, 0), 8, -1.0, 1.0, 12, Color(WARNING, 0.6 + charge * 0.4), 1.7, true)
		"illusionist":
			var split := sin(seconds * 2.1)
			for side in [-1.0,1.0]:
				v.draw_arc(Vector2(side * split * 4.0, 1), 8.0, side + seconds * 0.52, side + seconds * 0.52 + 1.5, 10, Color(detail, 0.38), 1.0, true)
			Ink.stamp(v,Vector2(-8,5),23.,Ink.GATE,seconds*.6,Color(accent,.66))
			for side in [-1, 1]:
				var at := Vector2(side * 18.0, -5 + sin(seconds * 3.0 + side) * 5)
				_spark(v, at, world, detail, seconds + side, 1.2)
			v.draw_arc(Vector2(0, 6), 11.0, seconds * 0.7, seconds * 0.7 + 1.0, 12, Color(accent, 0.7), 1.1, true)
		"arsonist":
			Ink.stamp(v,Vector2(-6,-6),16.,Ink.FLAME,seconds*1.4,Color(detail,.8))
			var cinder := fposmod(seconds * 1.3, 1.0)
			v.draw_circle(Vector2(3 + sin(seconds * 3.0) * 2.0, -6.0 - cinder * 9.0), 1.5 - cinder, Color(WARNING, 1.0 - cinder))
			# Three authored flame tongues flutter and shrink independently.
			for index in range(3):
				var at := Vector2(-10 + index * 7.0, -5)
				var flame: float = 3.0 + sin(seconds * (8 + index) + index) * 1.4 + attack
				var points := PackedVector2Array([at + Vector2(-2, 3), at + Vector2(-1, -flame), at + Vector2(1, -1), at + Vector2(2, 3)])
				v.draw_colored_polygon(points, Color(detail, 0.8))
		"gravity_core":
			Ink.stamp(v,Vector2.ZERO,32.+3.*gait,Ink.VORTEX,-seconds*.56,Color(accent,.65))
			var sink := fposmod(seconds * 0.65, 1.0)
			var mote := Vector2.from_angle(sink * 2.6) * (19.0 - sink * 15.0)
			v.draw_circle(mote, 1.2, Color(LIGHT, sin(PI * sink)))
			# Opposing moving arcs belong to the energy core, not the hitbox.
			for index in range(2):
				var turn: float = seconds * (0.6 if index == 0 else -0.9)
				var radius: float = 15.0 + index * 11.0 + sin(seconds * 2.2) * 0.6
				for side in [0.0, PI]:
					v.draw_arc(Vector2.ZERO, radius, turn + side, turn + side + 1.1, 18, INK, 3.1, true)
					v.draw_arc(Vector2.ZERO, radius, turn + side, turn + side + 1.1, 18, Color(detail, 0.85), 1.3, true)
		"summoner":
			Ink.stamp(v,Vector2.ZERO,26.,Ink.SIGIL,seconds*.38,Color(detail,.6+charge*.25))
			var casting: float = maxf(charge, attack)
			if casting > 0.05:
				Ink.spiral(v, Vector2.ZERO, 19.0, fposmod(seconds * 1.5, 1.0), 3, detail, true)
			for index in range(3):
				var at: Vector2 = Vector2.from_angle(float(index) * TAU / 3.0 - seconds * 0.65) * (15.0 + casting * 3.0)
				_spark(v, at, world, detail, seconds + index, 1.0 + casting * 0.8)


static func draw_effect(v, region: Dictionary, a: Dictionary, seconds: float) -> void:
	var rect: Rect2 = region.get("visual_rect", region.rect)
	var center: Vector2 = rect.get_center()
	var kind: String = String(region.get("effect_kind", ""))
	var phase: String = String(region.get("phase", "active"))
	var seed: float = float(region.cell.x * 3 + region.cell.y * 7)
	var color: Color = a.detail
	match kind:
		"frost":
			var along := Vector2.from_angle(seconds * 0.7 + seed)
			v.draw_line(center + along * 4.5, center + along * 7.5, Color(LIGHT, 0.8), 1.0, true)
		"web":
			var progress: float = fmod(seconds * 1.6 + seed, 1.0)
			var angle: float = float(int(seed) % 8) * TAU / 8.0
			v.draw_circle(center + Vector2.from_angle(angle) * (2.0 + progress * 8.0), 0.9, LIGHT, true, -1, true)
		"poison":
			if phase == "active":
				for index in range(2):
					var progress: float = fmod(seconds * 0.8 + seed * 0.1 + index * 0.5, 1.0)
					var at: Vector2 = center + Vector2(-4 + index * 7 + sin(seconds + seed), 5.0 - progress * 11.0)
					v.draw_arc(at, 1.2 + progress, 0.0, TAU, 10, Color(color, 0.7), 0.9, true)
		"projectile":
			var heading := Vector2(region.get("heading", Vector2i.RIGHT)).normalized()
			var progress: float = fmod(seconds * 5.0 + seed, 1.0)
			v.draw_circle(center + heading * (-5.0 + progress * 10.0), 1.1, LIGHT, true, -1, true)
		"fake_apple":
			_spark(v, center + Vector2(-5, -4 + sin(seconds * 3.5 + seed)), String(a.background_id), LIGHT, seconds, 0.9)
		"fire":
			if phase == "active":
				var progress: float = fmod(seconds * 1.8 + seed * 0.13, 1.0)
				_spark(v, center + Vector2(sin(seed + seconds) * 4, 5 - progress * 12), String(a.background_id), LIGHT, seconds, 0.65)
		"gravity":
			if phase == "active":
				var progress: float = fmod(seconds * 0.8 + seed * 0.12, 1.0)
				var at: Vector2 = center + Vector2.from_angle(seed) * (8 - progress * 6)
				v.draw_circle(at, 0.8, LIGHT, true, -1, true)


static func draw_event(v, event: Dictionary, a: Dictionary) -> void:
	var bounds := Rect2()
	for cell in event.cells:
		if v._valid_cell(cell):
			var rect: Rect2 = v._cell_rect(cell)
			bounds = bounds.merge(rect) if bounds.has_area() else rect
	if not bounds.has_area():
		return
	var progress: float = clampf(float(event.age) / float(event.duration), 0.0, 1.0)
	var center: Vector2 = bounds.get_center()
	var radius: float = sqrt(float(event.cells.size())) * Layout.CELL_SIZE * 0.34
	var kind: String = event.kind
	var color: Color = LIGHT if kind == "collision" else a.detail
	var world: String = String(a.background_id)
	# Departures use neutral, unframed wisps. They never retain a lethal actor
	# or a red danger frame after its logical removal.
	if kind in ["arrival", "departure", "cast", "burst"]:
		var motif: int = SIGNATURE.get(event.enemy_id, Ink.DUST)
		var inward := kind == "arrival"
		var diameter := radius * (2.4 - 1.35 * progress if inward else 1.0 + 2.2 * progress)
		if kind == "burst": motif = Ink.BLAST
		Ink.spiral(v, center, radius * (2.25 if kind == "burst" else 1.4), progress,
			4 + motif % 4, color, inward, -1.4 if motif % 2 else 0.85)
		Ink.stamp(v,center,diameter,motif,progress,Color(color,(1.-progress)*.9))
	if kind == "burst" and event.enemy_id == "bomb":
		var pressure := radius * (0.5 + 2.2 * (1.0 - pow(1.0 - progress, 3.0)))
		v.draw_arc(center, pressure, 0.0, TAU, 48, Color("ffc985", (1.0 - progress) * 0.88), 2.0 + 2.8 * (1.0 - progress), true)
		Ink.spiral(v, center, pressure, progress, 8, Color("ffbc77"), false, -0.5)
	if kind == "arrival":
		preload("res://scripts/presentation/impact_art.gd").burst(v, center, progress, radius * 1.25, Color(color, 0.68), 4, PI * 0.25)
	if kind in ["arrival", "departure"]:
		var ring: float = radius * (0.55 + progress * 0.4) if kind == "arrival" else radius * (0.8 - progress * 0.35)
		for side in [0.0, PI]:
			v.draw_arc(center, ring, side + progress, side + progress + 1.0, 12, Color(color, (1.0 - progress) * 0.8), 1.3, true)
	for index in range(6):
		var angle: float = float(index) * TAU / 6.0 + 0.3
		var distance: float = radius * (0.25 + progress * (2.0 - progress) * 0.7)
		var at: Vector2 = center + Vector2.from_angle(angle) * distance
		_spark(v, at, world, Color(color, 1.0 - progress), float(event.age) + index, (1.0 - progress) * (1.6 if kind == "collision" else 1.0))


static func _spark(v, at: Vector2, world: String, color: Color, seconds: float, radius: float) -> void:
	# Vanishing lifecycle polygons can collapse to identical Float32 canvas
	# points before their last transparent frame. Retire that invisible remnant.
	if radius <= 0.01:
		return
	match world:
		"classic":
			v.draw_line(at + Vector2(-radius, 0), at + Vector2(radius, 0), color, 0.8, true)
			v.draw_line(at + Vector2(0, -radius), at + Vector2(0, radius), color, 0.8, true)
		"garden":
			var sway: float = sin(seconds * 2.0) * radius * 0.3
			# This convex four-point primitive needs no world-coordinate polygon
			# triangulation, whose area sum loses tiny fading sparks to Float32.
			v.draw_primitive(PackedVector2Array([at + Vector2(-radius, radius * 0.3), at + Vector2(sway, -radius), at + Vector2(radius, -radius * 0.3), at + Vector2(-sway, radius)]), PackedColorArray([color]), PackedVector2Array())
		"starlight":
			v.draw_circle(at, radius * 0.55, color, true, -1, true)
			v.draw_arc(at, radius + 0.4, seconds, seconds + 2.5, 8, color, 0.7, true)
		"paper":
			v.draw_rect(Rect2(at.round() - Vector2.ONE * maxf(0.6, radius * 0.5), Vector2.ONE * maxf(1.0, radius)), color)
		"dusk":
			v.draw_primitive(PackedVector2Array([at + Vector2(-radius, radius), at + Vector2(radius * 0.15, -radius * 1.3), at + Vector2(radius, radius)]), PackedColorArray([color]), PackedVector2Array())
		"lagoon":
			v.draw_arc(at, radius + 0.3, 0, TAU, 10, color, 0.8, true)
