class_name SnakeEnemyView
extends Node2D
## Authoritative grid snapshots plus an independent, pauseable visual clock.
## Animations never advance model movement, warnings or collision phases.

const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Ink = preload("res://scripts/presentation/arcade_ink.gd")
const LaserBeam = preload("res://scripts/presentation/laser_beam_art.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const ComicAssets = preload("res://scripts/presentation/enemy_comic_assets.gd")
const ComicOverlayScript = preload("res://scripts/presentation/enemy_comic_overlay.gd")
const LateArt = preload("res://scripts/presentation/late_enemy_art.gd")
const EndgameArt = preload("res://scripts/presentation/endgame_enemy_art.gd")
const Timeline = preload("res://scripts/presentation/enemy_animation_timeline.gd")
const Motion = preload("res://scripts/presentation/enemy_motion.gd")
const AnimationArt = preload("res://scripts/presentation/enemy_animation_art.gd")
const BossArt = preload("res://scripts/presentation/machine_worm_art.gd")
const WormBalance = preload("res://scripts/enemies/boss_balance.gd")
const HydraArt = preload("res://scripts/presentation/chaos_hydra_art.gd")
const AbilityArt = preload("res://scripts/presentation/active_ability_art.gd")
const WARNING := Color("f8d181")
const TELEGRAPH := {
	"laser": Color("ff536c"), "projectile_hunter": Color("ff85ad"), "rammer": Color("ff936a"),
	"bomb": Color("ff8269"), "mine": Color("ff8269"), "electric_beetle": Color("90d7ff"),
	"frost": Color("a0e9ff"), "spider": Color("d4c5ff"), "arsonist": Color("ff8451"),
	"poison": Color("abe878"), "gravity_core": Color("bca6ff"), "teleport": Color("cd9bff"),
	"summoner": Color("dfaaff"),
}
const DANGER := Color("ff8c91")
const FRIENDLY := Color("8de2cd")
const INK := Color("101923")
const RIM := Color("f0ece3")
# Four 42-unit tiles: fixed warning ink/diamond, pulse-tinted corners, danger and
# directional dashes. Supersample once; every field shares the same texture.
const WARNING_ATLAS_SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="336" height="42" viewBox="0 0 336 42">
<defs><path id="corners" d="M7.2 2.2H2.2V7.2 M34.8 2.2H39.8V7.2 M7.2 39.8H2.2V34.8 M34.8 39.8H39.8V34.8"/>
<path id="dashes" d="M8.4 21h4.2 M15.4 21h4.2 M22.4 21h4.2 M29.4 21h4.2"/></defs>
<g fill="none" xmlns:xlink="http://www.w3.org/1999/xlink">
<use xlink:href="#corners" stroke="#101923" stroke-opacity=".95" stroke-width="3.1"/>
<path d="M21 17l4 4-4 4-4-4Z" stroke="#f8d181" stroke-opacity=".7"/>
<use xlink:href="#corners" transform="translate(42)" stroke="#101923" stroke-width="3.1"/>
<use xlink:href="#corners" transform="translate(42)" stroke="white" stroke-width="1.3"/>
<g transform="translate(84)"><use xlink:href="#dashes" stroke="#101923" stroke-width="3.5"/>
<use xlink:href="#dashes" stroke="#f8d181" stroke-width="1.4"/></g></g>
<rect x="128" y="2" width="38" height="38" fill="#ff8c91" fill-opacity=".13" stroke="#101923" stroke-width="2.5"/>
<rect x="128" y="2" width="38" height="38" fill="none" stroke="#ff8c91"/>
<g transform="translate(168)" fill="none" stroke="white">
<rect x="4" y="4" width="34" height="34" stroke-width="1.1"/><path d="M16 16l10 10m-10 0l10 -10" stroke-width="1.3"/></g>
<g transform="translate(210)" fill="none" stroke="white"><path d="M12 21h18" stroke-width="1.1"/>
<path d="M23 25l5 -4-5 -4" stroke-width="1.2"/></g>
<defs><path id="blast" d="M31 21L24.464 23 26 29.660 21 25 16 29.660 17.536 23 11 21 17.536 19 16 12.340 21 17 26 12.340 24.464 19Z"/></defs>
<g xmlns:xlink="http://www.w3.org/1999/xlink"><use xlink:href="#blast" transform="translate(252)" fill="white"/>
<g transform="translate(294)"><use xlink:href="#blast" fill="none" stroke="#101923" stroke-width="2"/>
<use xlink:href="#blast" fill="none" stroke="#f0ece3" stroke-opacity=".8" stroke-width=".65"/>
<circle cx="21" cy="21" r="4.3" fill="#101923"/><circle cx="21" cy="21" r="3.55" fill="#f0ece3"/>
<circle cx="21" cy="21" r="3.1" fill="#fff2c8"/></g></g></svg>"""
const WARNING_TILE_PX := 168.0
static var _warning_atlas: ImageTexture
static var _chase_atlas: ImageTexture
static var _poison_apple_texture: Texture2D
const CHASE_FRAMES := 16
## Conservative local artwork bounds before VISUAL_SCALE. Each box unions the
## analytic shape envelope with native alpha bounds at all four cardinal angles
## and both sin(time * 6) animation extrema. Sharp polyline joins project beyond
## half the line width, especially the urchin's decorative spines. An additional
## 0.5 local pixel, rounded outward to a half-pixel grid, reserves subpixel/AA
## coverage. Unchanged single-cell actors retain their decorative overhang.
## Enlarged bodies instead fit these envelopes uniformly into their real cell
## footprint. Spiders are authored at the larger 52-pixel working size, and
## the long chaser uses LONG_CHASER_BOUNDS below.
## Rendering never changes the body's occupied cells or collision rules.
const DESIGN_BOUNDS := {
	"electro_mine": Rect2(-14.0, -14.0, 28.0, 28.0),
	"thorn_flower": Rect2(-12.5, -14.0, 27.5, 28.0),
	"orbital_mine": Rect2(-12.0, -13.5, 24.0, 23.0),
	"pixel_mine": Rect2(-12.5, -12.5, 25.0, 25.0),
	"lava_rock": Rect2(-12.0, -12.5, 24.5, 25.0),
	"sea_urchin": Rect2(-15.5, -15.5, 31.0, 31.0),
	"crawler_bot": Rect2(-9.0, -11.0, 18.0, 22.0),
	"leaf_beetle": Rect2(-10.5, -12.0, 22.5, 24.0),
	"scout_saucer": Rect2(-12.0, -12.0, 25.5, 24.0),
	"pixel_beetle": Rect2(-9.0, -11.0, 18.0, 22.0),
	"lava_beetle": Rect2(-10.5, -12.0, 22.5, 24.0),
	"crab": Rect2(-10.0, -13.5, 23.5, 27.0),
	"security_drone": Rect2(-12.5, -11.0, 25.0, 22.0),
	"jaguar": Rect2(-9.5, -12.0, 22.0, 24.0),
	"tentacle_alien": Rect2(-13.5, -11.0, 26.0, 22.0),
	"pixel_monster": Rect2(-10.5, -12.0, 22.5, 24.0),
	"fire_spirit": Rect2(-13.5, -14.0, 26.0, 26.0),
	"predator_fish": Rect2(-13.5, -14.0, 26.0, 25.0),
	"energy_bomb": Rect2(-11.0, -11.0, 22.0, 22.0),
	"seed_bomb": Rect2(-12.0, -13.5, 24.5, 25.5),
	"plasma_charge": Rect2(-11.0, -12.0, 23.5, 24.0),
	"pixel_bomb": Rect2(-10.5, -11.0, 21.0, 21.5),
	"volcano": Rect2(-13.5, -10.5, 27.0, 22.5),
	"naval_mine": Rect2(-9.5, -9.5, 19.0, 19.0),
	"collector_bot": Rect2(-11.0, -13.5, 20.0, 21.0),
	"monkey": Rect2(-12.5, -12.5, 24.5, 25.0),
	"collector_alien": Rect2(-10.5, -12.5, 22.5, 25.0),
	"pixel_thief": Rect2(-9.5, -11.0, 18.5, 20.5),
	"fire_imp": Rect2(-13.5, -13.5, 25.5, 27.0),
	"collector_fish": Rect2(-13.5, -11.0, 26.0, 22.0),
	# New artwork stays inside a 30-pixel local envelope including outlines,
	# moving legs/tendrils and AA. This deliberately conservative box is also
	# used to clamp the 1.35-scaled silhouettes at the board edge.
	"ice_drone": Rect2(-15, -15, 30, 30),
	"frost_wisp": Rect2(-15, -15, 30, 30),
	"cosmic_ice": Rect2(-15, -15, 30, 30),
	"pixel_ice": Rect2(-15, -15, 30, 30),
	"ash_wisp": Rect2(-15, -15, 30, 30),
	"cold_jelly": Rect2(-15, -15, 30, 30),
	"laser_turret": Rect2(-15, -15, 30, 30),
	"plant_cannon": Rect2(-15, -15, 30, 30),
	"orbital_cannon": Rect2(-15, -15, 30, 30),
	"pixel_turret": Rect2(-15, -15, 30, 30),
	"lava_cannon": Rect2(-15, -15, 30, 30),
	"water_cannon": Rect2(-15, -15, 30, 30),
	"hologram": Rect2(-15, -15, 30, 30),
	"forest_wisp": Rect2(-15, -15, 30, 30),
	"phase_alien": Rect2(-15, -15, 30, 30),
	"pixel_phantom": Rect2(-15, -15, 30, 30),
	"phase_flame": Rect2(-15, -15, 30, 30),
	"abyss_wisp": Rect2(-15, -15, 30, 30),
	"robot_spider": Rect2(-26, -26, 52, 52),
	"jungle_spider": Rect2(-26, -26, 52, 52),
	"orbital_spider": Rect2(-26, -26, 52, 52),
	"pixel_spider": Rect2(-26, -26, 52, 52),
	"lava_spider": Rect2(-26, -26, 52, 52),
	"web_crab": Rect2(-26, -26, 52, 52),
	"chemical_reactor": Rect2(-15, -15, 30, 30),
	"poison_mushroom": Rect2(-15, -15, 30, 30),
	"gas_entity": Rect2(-15, -15, 30, 30),
	"pixel_mushroom": Rect2(-15, -15, 30, 30),
	"sulfur_vent": Rect2(-15, -15, 30, 30),
	"toxic_anemone": Rect2(-15, -15, 30, 30),
}

var animation_speed: float = 1.0
var _snapshot: Dictionary = {}
var _render_regions: Array[Dictionary] = []
var _hazard_cache: Dictionary = {}
var _visible_effect_cache: Array[Dictionary] = []
var _visible_effect_cache_valid: bool = false
var _appearance: Dictionary = {}
var _appearance_enemy_id: String = ""
var _background_id: String = "classic"
var _animations = Timeline.new()
var _motion = Motion.new()
var _cast_endpoints: Dictionary = {}
var _beam_spans: Dictionary = {}
signal projectile_grazed(at: Vector2, strength: float)
var player_cell := Vector2i(-100, -100)
var _graze_cooldown := 0.0
var _contours: Array[Dictionary] = []
var _afterglows: Array[Dictionary] = []
var _projectile_visuals: Array[Dictionary] = []
var _projectile_key_lookup: Dictionary = {}
var _boss_turns: Dictionary = {}
var _machine_worm_pipe: Line2D
var _comic_sprites: Dictionary = {}
var _comic_overlay: Node2D
var _boss_phase: int = 0
var _boss_phase_age: float = 60.0
var _boss_finish: Dictionary = {}
var _hydra_turns: Dictionary = {}
var _hydra_phase: int = 0
var _hydra_phase_age: float = 60.0
var _ability_ice: Dictionary = {}
var _thaw_events: Array[Dictionary] = []
var _rhythm_strength: float = 0.0
const RHYTHM_WORLD_STRENGTH := {"classic": 1.0, "garden": 0.65, "starlight": 0.55, "paper": 0.8, "dusk": 1.0, "lagoon": 0.55}
const COMPACT_CHASER_BOUNDS := Rect2(-18, -18, 36, 36)
const LONG_CHASER_BOUNDS := Rect2(-53.0, -25.0, 106.0, 50.0)
const EXTREME_CHASER_BOUNDS := Rect2(-67.5, -25.5, 135.0, 51.0)


func _init() -> void:
	z_index = 1
	_appearance = Catalog.appearance("", "classic")


func _ready() -> void:
	if _warning_atlas == null:
		var image := Image.new()
		image.load_svg_from_string(WARNING_ATLAS_SVG, 4.0)
		image.generate_mipmaps()
		_warning_atlas = ImageTexture.create_from_image(image)
		# Bake corners and travelling dashes together once. Dense boss warnings still cost one quad per tile.
		var chase := Image.create_empty(84 * CHASE_FRAMES, 84, false, Image.FORMAT_RGBA8)
		var corners := image.get_region(Rect2i(168, 0, 168, 168))
		corners.resize(84, 84, Image.INTERPOLATE_LANCZOS)
		for i in CHASE_FRAMES:
			var tile := corners.duplicate() as Image
			var x := 9 + roundi(55.0 * i / (CHASE_FRAMES - 1))
			tile.fill_rect(Rect2i(x, 3, 9, 3), Color.WHITE)
			tile.fill_rect(Rect2i(84 - x - 9, 78, 9, 3), Color.WHITE)
			chase.blit_rect(tile, Rect2i(0, 0, 84, 84), Vector2i(i * 84, 0))
		chase.generate_mipmaps()
		_chase_atlas = ImageTexture.create_from_image(chase)


func _draw_warning_tile(rect: Rect2, tile: int, tint: Color = Color.WHITE, transpose: bool = false) -> void:
	var source := Rect2(tile * WARNING_TILE_PX, 0, WARNING_TILE_PX, WARNING_TILE_PX)
	draw_texture_rect_region(_warning_atlas, rect, source, tint, transpose)


func _ensure_machine_worm_pipe() -> void:
	if _machine_worm_pipe != null:
		return
	_machine_worm_pipe = Line2D.new()
	_machine_worm_pipe.name = "MachineWormPipe"
	_machine_worm_pipe.width = BossArt.PIPE_WIDTH
	_machine_worm_pipe.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_machine_worm_pipe.end_cap_mode = Line2D.LINE_CAP_ROUND
	_machine_worm_pipe.joint_mode = Line2D.LINE_JOINT_ROUND
	_machine_worm_pipe.antialiased = true
	_machine_worm_pipe.show_behind_parent = true
	_machine_worm_pipe.visible = false
	add_child(_machine_worm_pipe)


func _update_machine_worm_pipe() -> void:
	var boss: Dictionary = _boss_state()
	if boss.is_empty():
		if _machine_worm_pipe != null:
			_machine_worm_pipe.visible = false
		return
	_ensure_machine_worm_pipe()
	var actors: Array[Dictionary] = []
	for region in _render_regions:
		if String(region.get("kind", "")) == "actor":
			actors.append(region)
	BossArt.update_pipe(_machine_worm_pipe, boss, _appearance, actors)


func _refresh_comic_layers() -> void:
	# The grid data only changes when a snapshot arrives. Between snapshots
	# only visual poses advance, so reuse the renderer's private regions.
	_apply_visual_poses(_render_regions)
	_update_machine_worm_pipe()
	var active_sprites: Dictionary = {}
	var comic_actors: Array[Dictionary] = []
	for region in _render_regions:
		if String(region.get("kind", "")) != "actor":
			continue
		var state: Dictionary = region.state
		var enemy_id: String = String(state.get("enemy_id", ""))
		if enemy_id not in ComicAssets.IDS:
			continue
		var key: String = String(region.visual_key)
		var sprite: Sprite2D = _comic_sprites.get(key) as Sprite2D
		if sprite == null:
			sprite = Sprite2D.new()
			sprite.name = "ComicEnemySprite%d" % _comic_sprites.size()
			sprite.centered = true
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sprite.z_index = 1
			add_child(sprite)
			_comic_sprites[key] = sprite
		var texture: Texture2D = ComicAssets.texture(enemy_id, _background_id)
		if texture == null:
			sprite.visible = false
			continue
		var pose := _comic_pose(region, texture)
		sprite.texture = texture
		sprite.position = pose.center
		sprite.rotation = pose.angle
		sprite.scale = Vector2.ONE * float(pose.sprite_scale)
		sprite.visible = true
		active_sprites[key] = true

		var visual_state: Dictionary = state.duplicate(false)
		visual_state["_visual"] = pose.motion
		comic_actors.append({
			"enemy_id": enemy_id,
			"state": visual_state,
			"pose": pose,
			"appearance": ComicAssets.appearance(enemy_id, _background_id),
			"visual_rect": region.get("visual_rect", region.body_rect),
			"actor_center": pose.center,
			"actor_scale": region.footprint_scale,
		})
	for key in _comic_sprites:
		if not active_sprites.has(key):
			(_comic_sprites[key] as Sprite2D).visible = false

	if _comic_overlay == null and (not comic_actors.is_empty()
			or not _animations.events.is_empty() or not _thaw_events.is_empty()):
		_comic_overlay = ComicOverlayScript.new()
		_comic_overlay.name = "ComicEnemyOverlays"
		_comic_overlay.z_index = 2
		add_child(_comic_overlay)
	if _comic_overlay != null:
		var draw_global_effects: bool = _hydra_state().is_empty() and _boss_state().is_empty()
		_comic_overlay.set_frame(comic_actors, _animations.events, _thaw_events,
			_animations.seconds, _appearance, draw_global_effects)


func present(snapshot: Dictionary, background_id: String, take_ownership: bool = false) -> void:
	if _machine_worm_pipe != null:
		_machine_worm_pipe.visible = false
	_boss_finish.clear()
	_hazard_cache.clear()
	_visible_effect_cache.clear()
	_visible_effect_cache_valid = false
	# Main hands over a fresh detached model snapshot. Other callers retain
	# the public copy-on-present contract (including editor/test previews).
	_snapshot = snapshot if take_ownership else snapshot.duplicate(true)
	_synchronize_ability_ice()
	if _appearance.is_empty() or _background_id != background_id or String(_snapshot.get("enemy_id","")) != _appearance_enemy_id:
		_appearance = Catalog.appearance(String(snapshot.get("enemy_id", "")), background_id)
		_appearance_enemy_id = String(snapshot.get("enemy_id",""))
	_background_id = background_id
	var hydra: Dictionary = _hydra_state()
	if not hydra.is_empty():
		_synchronize_hydra(hydra)
		_animations.synchronize([])
		_synchronize_motion()
		_refresh_comic_layers()
		queue_redraw()
		return
	_hydra_turns.clear()
	_hydra_phase = 0
	var boss: Dictionary = _boss_state()
	if not boss.is_empty():
		_synchronize_boss(boss)
		_animations.synchronize([])
	else:
		_boss_turns.clear()
		_boss_phase = 0
		_animations.synchronize(_actor_snapshots())
	_synchronize_motion()
	_refresh_comic_layers()
	queue_redraw()


func clear() -> void:
	_snapshot.clear()
	_hazard_cache.clear()
	_visible_effect_cache.clear()
	_visible_effect_cache_valid = false
	_animations.clear()
	_motion.clear()
	_render_regions.clear()
	_projectile_visuals.clear()
	_projectile_key_lookup.clear()
	_cast_endpoints.clear()
	_beam_spans.clear()
	_afterglows.clear()
	_graze_cooldown = 0.0
	_contours.clear()
	player_cell = Vector2i(-100, -100)
	_boss_turns.clear()
	_boss_phase = 0
	_boss_phase_age = 60.0
	_boss_finish.clear()
	_hydra_turns.clear()
	_hydra_phase = 0
	_hydra_phase_age = 60.0
	_ability_ice.clear()
	_thaw_events.clear()
	if _machine_worm_pipe != null:
		_machine_worm_pipe.visible = false
	for sprite in _comic_sprites.values():
		sprite.visible = false
	if _comic_overlay != null:
		var no_actors: Array[Dictionary] = []
		var no_events: Array[Dictionary] = []
		var no_thaw_events: Array[Dictionary] = []
		_comic_overlay.set_frame(no_actors, no_events, no_thaw_events,
			0.0, _appearance, false)
	queue_redraw()


func present_boss_finish(snapshot: Dictionary, background_id: String) -> void:
	## A bounded, harmless celebration after the controller removed the model.
	## It holds no collision state and expires even if the next round is not begun.
	var state: Dictionary = snapshot.duplicate(true)
	var hydra: bool = String(state.get("enemy_id", "")) == "chaos_hydra"
	if state.has("actors"):
		for actor in state.actors:
			if actor is Dictionary and String(actor.get("enemy_id", "")) in ["machine_worm", "chaos_hydra"]:
				state = actor.duplicate(true)
				hydra = String(state.get("enemy_id", "")) == "chaos_hydra"
				break
	state["phase"] = "finished"
	state["body_lethal"] = false
	state["danger_cells"] = []
	state["warning_cells"] = []
	state["effect_cells"] = []
	state["lasers"] = []
	state["blocks"] = []
	if hydra:
		state["attacks"] = []
		state["projectiles"] = []
		state["summons"] = []
	state["finish_progress"] = 0.0
	present(state, background_id)
	_boss_finish = {"age": 0.0, "duration": HydraArt.FINISH_SECONDS if hydra else BossArt.FINISH_SECONDS}


func _hydra_state() -> Dictionary:
	if String(_snapshot.get("enemy_id", "")) == "chaos_hydra": return _snapshot
	for actor in _snapshot.get("actors", []):
		if actor is Dictionary and String(actor.get("enemy_id", "")) == "chaos_hydra": return actor
	return {}


func _synchronize_hydra(state: Dictionary) -> void:
	var stage: int = int(state.get("boss_phase", 1))
	if stage != _hydra_phase:
		_hydra_phase = stage
		_hydra_phase_age = 0.0
	var seen: Dictionary = {}
	for head in state.get("heads", []):
		var id: int = int(head.get("id", 0))
		var angle: float = Vector2(head.get("heading", Vector2i.UP)).angle()
		seen[id] = true
		if not _hydra_turns.has(id):
			_hydra_turns[id] = {"from": angle, "to": angle, "age": HydraArt.TURN_SECONDS}
		elif not is_equal_approx(float(_hydra_turns[id].to), angle):
			_hydra_turns[id] = {"from": _hydra_angle(id), "to": angle, "age": 0.0}
	for id in _hydra_turns.keys():
		if not seen.has(id): _hydra_turns.erase(id)


func _hydra_angle(id: int) -> float:
	var turn: Dictionary = _hydra_turns.get(id, {"from": 0.0, "to": 0.0, "age": HydraArt.TURN_SECONDS})
	var amount: float = smoothstep(0.0, 1.0, clampf(float(turn.age) / HydraArt.TURN_SECONDS, 0.0, 1.0))
	return lerp_angle(float(turn.from), float(turn.to), amount)


func _boss_state() -> Dictionary:
	if String(_snapshot.get("enemy_id", "")) == "machine_worm":
		return _worm_presentation_state(_snapshot)
	for actor in _snapshot.get("actors", []):
		if actor is Dictionary and String(actor.get("enemy_id", "")) == "machine_worm":
			return _worm_presentation_state(actor)
	return {}


func _worm_presentation_state(state: Dictionary) -> Dictionary:
	if String(state.get("phase", "")) != "spawn_warning":
		return state
	# Reuse the existing materialisation for a clearly harmless new arrival.
	# The authoritative actor stays in spawn_warning for its entire interval.
	var warning: Dictionary = state.duplicate()
	warning["phase"] = "intro"
	warning["intro_progress"] = clampf(1.0 - float(state.get("phase_left", WormBalance.SPAWN_WARNING_SECONDS)) / WormBalance.SPAWN_WARNING_SECONDS, 0.0, 1.0)
	return warning


func _synchronize_boss(state: Dictionary) -> void:
	var stage: int = int(state.get("boss_phase", 1))
	if stage != _boss_phase:
		_boss_phase = stage
		_boss_phase_age = 0.0
	var seen: Dictionary = {}
	for index in range((state.get("segments", []) as Array).size()):
		var segment: Dictionary = state.segments[index]
		var heading: Vector2i = segment.get("heading", Vector2i.RIGHT)
		var angle: float = Vector2(heading).angle()
		seen[index] = true
		if not _boss_turns.has(index):
			_boss_turns[index] = {"from": angle, "to": angle, "age": BossArt.TURN_SECONDS}
		elif not is_equal_approx(float(_boss_turns[index].to), angle):
			_boss_turns[index] = {"from": _boss_angle(index), "to": angle, "age": 0.0}
	for index in _boss_turns.keys():
		if not seen.has(index): _boss_turns.erase(index)
func _boss_angle(index: int) -> float:
	var turn: Dictionary = _boss_turns.get(index, {"from": 0.0, "to": 0.0, "age": BossArt.TURN_SECONDS})
	var amount: float = smoothstep(0.0, 1.0, clampf(float(turn.age) / BossArt.TURN_SECONDS, 0.0, 1.0))
	return lerp_angle(float(turn.from), float(turn.to), amount)


func set_animations_paused(value: bool) -> void:
	_animations.paused = value
	_motion.paused = value


func set_rhythm_state(state: Dictionary) -> void:
	if not bool(state.get("active", false)):
		_rhythm_strength = 0.0
	elif not _animations.paused:
		var pulse: float = float(state.get("pulse", 0.0))
		var downbeat: float = float(state.get("downbeat", 0.0))
		pulse = clampf(pulse, 0.0, 1.0) if is_finite(pulse) else 0.0
		downbeat = clampf(downbeat, 0.0, 1.0) if is_finite(downbeat) else 0.0
		_rhythm_strength = (pulse * 0.72 + downbeat * 0.28) * float(RHYTHM_WORLD_STRENGTH.get(_background_id, 0.7))
	if visible and not _animations.paused and (_boss_phase > 0 or _hydra_phase > 0): queue_redraw()


func impact_material(cell: Vector2i, source: String) -> String:
	for region in _render_regions:
		if region.cell != cell or region.kind not in ["effect","danger"]: continue
		if region.get("phase","active") != "active": continue
		match str(region.get("effect_kind","")):
			"boss_laser", "laser", "electric": return "laser"
			"fire": return "fire"
			"poison", "mushroom": return "poison"
			"explosion", "hydra_block": return "explosion"
			"snowball", "snow_hit": return "frost"
	return source


func play_collision_feedback(cells: Array[Vector2i]) -> void:
	_animations.collision(_valid_cells(cells))
	_refresh_comic_layers()
	queue_redraw()


func play_food_feedback(cell: Vector2i) -> void:
	_animations.food(cell)
	_refresh_comic_layers()
	queue_redraw()


func animation_snapshot() -> Dictionary:
	## Read-only diagnostics for pause, lifecycle and bounded-effects checks.
	var result: Dictionary = _animations.diagnostic_snapshot()
	result["motion"] = _motion.diagnostic_snapshot()
	if not _hydra_state().is_empty():
		result["hydra_turns"] = _hydra_turns.duplicate(true)
		result["hydra_phase_age"] = _hydra_phase_age
		result["boss_finish"] = _boss_finish.duplicate(true)
	if not _boss_state().is_empty():
		result["boss_turns"] = _boss_turns.duplicate(true)
		result["boss_phase_age"] = _boss_phase_age
		result["boss_finish"] = _boss_finish.duplicate(true)
	return result


func _process(delta: float) -> void:
	if _animations.paused or (_snapshot.is_empty() and _animations.events.is_empty() and _afterglows.is_empty()):
		return
	if not is_finite(delta) or delta <= 0.0:
		return
	delta *= animation_speed
	_animations.advance(delta)
	_graze_cooldown = maxf(0.0, _graze_cooldown - delta)
	for i in range(_afterglows.size()-1,-1,-1):
		_afterglows[i].age += delta
		if _afterglows[i].age >= .25: _afterglows.remove_at(i)
	_motion.advance(delta)
	for index in range(_thaw_events.size() - 1, -1, -1):
		_thaw_events[index].age += delta
		if float(_thaw_events[index].age) >= 0.6: _thaw_events.remove_at(index)
	if not _hydra_state().is_empty():
		var factor: float = float(_hydra_state().get("ability_speed", 1.0))
		_hydra_phase_age = minf(60.0, _hydra_phase_age + delta * factor)
		for turn in _hydra_turns.values():
			turn.age = minf(HydraArt.TURN_SECONDS, float(turn.age) + delta * factor)
	var boss_factor: float = float(_boss_state().get("ability_speed", 1.0))
	_boss_phase_age = minf(60.0, _boss_phase_age + delta * boss_factor)
	for turn in _boss_turns.values():
		turn.age = minf(BossArt.TURN_SECONDS, float(turn.age) + delta * boss_factor)
	if not _boss_finish.is_empty():
		_boss_finish.age += delta
		_snapshot["finish_progress"] = clampf(float(_boss_finish.age) / float(_boss_finish.duration), 0.0, 1.0)
		if float(_boss_finish.age) >= float(_boss_finish.duration):
			clear()
			return
	_refresh_comic_layers()
	queue_redraw()


func geometry_snapshot() -> Array[Dictionary]:
	## Grid geometry stays authoritative. The separate visual_* fields are used
	## only by artwork; special-attack fields keep their exact grid rectangles.
	var regions: Array[Dictionary] = _grid_geometry_snapshot()
	_apply_visual_poses(regions)
	return regions


func _apply_visual_poses(regions: Array[Dictionary]) -> void:
	for region in regions:
		if bool(region.get("boss_segment", false)):
			region["visual_angle"] = _boss_angle(int(region.segment_index))
		elif bool(region.get("hydra_part", false)) and String(region.role) != "core":
			region["visual_angle"] = _hydra_angle(int(region.part_id))
		if not region.has("visual_key"): continue
		var pose: Dictionary = _motion.sample(String(region.visual_key))
		if pose.is_empty():
			continue
		region["visual_center"] = pose.center
		if bool(region.get("boss_segment", false)):
			region["visual_progress"] = pose.progress
		region["visual_rect"] = pose.rect
		region["visual_angle"] = pose.angle


func _grid_geometry_snapshot() -> Array[Dictionary]:
	var hydra: Dictionary = _hydra_state()
	if not hydra.is_empty():
		var hydra_regions: Array[Dictionary] = HydraArt.geometry(hydra)
		for region in hydra_regions:
			if String(region.kind) == "actor" and String(region.role) != "core":
				region["visual_angle"] = _hydra_angle(int(region.part_id))
		return hydra_regions
	var boss: Dictionary = _boss_state()
	if not boss.is_empty():
		var boss_regions: Array[Dictionary] = BossArt.geometry(boss)
		for region in boss_regions:
			if String(region.kind) == "actor":
				region["visual_angle"] = _boss_angle(int(region.segment_index))
		return boss_regions
	var regions: Array[Dictionary] = []
	var visible_hazards: Dictionary = _presentation_hazard_cells()
	var hazards: Array[Vector2i] = _valid_cells(visible_hazards.danger)
	for cell in visible_hazards.warning:
		if cell not in hazards:
			regions.append({"kind": "warning", "cell": cell, "rect": _cell_rect(cell), "sources": visible_hazards.sources[cell]})
	for cell in hazards:
		regions.append({"kind": "danger", "cell": cell, "rect": _cell_rect(cell)})
	for effect in _visible_effects():
		if not effect is Dictionary or not effect.get("cell") is Vector2i:
			continue
		var effect_cell: Vector2i = effect["cell"]
		if not _valid_cell(effect_cell):
			continue
		var region: Dictionary = effect.duplicate(true)
		region["effect_kind"] = String(effect.get("kind", ""))
		region["kind"] = "effect"
		region["rect"] = _cell_rect(effect_cell)
		if String(region.effect_kind) in ["projectile", "snowball"]:
			region["visual_key"] = _projectile_effect_key(effect)
		regions.append(region)
	var actor_index: int = 0
	for state in _actor_snapshots():
		var visual_key: String = Timeline.actor_key(state, actor_index)
		actor_index += 1
		var cell: Vector2i = state.get("cell", Vector2i(-1, -1))
		var phase: String = String(state.get("phase", "waiting"))
		if _valid_cell(cell) and (phase in ["active", "countdown"] or bool(state.get("body_lethal", false))):
			var actor: Dictionary = {"kind": "actor", "cell": cell, "rect": _cell_rect(cell), "state": state, "visual_key": visual_key}
			actor.merge(_actor_geometry(cell, state))
			regions.append(actor)
		if String(state.get("enemy_id", "")) == "summoner":
			for creature in state.get("creatures", []):
				if not creature is Dictionary or not creature.get("cell") is Vector2i:
					continue
				var creature_cell: Vector2i = creature["cell"]
				if _valid_cell(creature_cell):
					var size: Vector2i = creature.get("size", Vector2i.ONE)
					regions.append({"kind": "creature", "cell": creature_cell,
						"rect": Rect2(_cell_rect(creature_cell).position, Vector2(size) * Layout.CELL_SIZE), "state": creature,
						"visual_key": Timeline.creature_key(visual_key, creature)})
	return regions


func _presentation_hazard_cells() -> Dictionary:
	if not _hazard_cache.is_empty(): return _hazard_cache
	## Model warnings also reserve ordinary next bodies for AI/collision safety.
	## Only the view omits those movement cues and current-body raster frames.
	## Build each actor's contribution separately so another actor's overlapping
	## attack remains visible, even where a moving body currently stands.
	var result: Dictionary = {"warning": [], "danger": [], "sources": {}, "outlines": []}
	for state in _actor_snapshots():
		var phase: String = String(state.get("phase", "waiting"))
		var enemy_id: String = String(state.get("enemy_id", ""))
		var original_warnings: Array[Vector2i] = _valid_cells(state.get("warning_cells", []))
		var original_danger: Array[Vector2i] = _valid_cells(state.get("danger_cells", []))
		var warnings: Array[Vector2i] = []
		if phase != "active":
			warnings.assign(original_warnings)
		var danger: Array[Vector2i] = original_danger.duplicate()
		# A full bomb blast and a firing laser are attacks, including their
		# source tile. Ordinary bodies are represented by the sprites alone.
		if not (enemy_id == "bomb" and phase == "explosion") and not (enemy_id == "laser" and phase == "attack_active"):
			for occupied in _body_cells(state):
				danger.erase(occupied)
		for creature in state.get("creatures", []):
			if not creature is Dictionary: continue
			if String(creature.get("phase", "warning")) == "active":
				for cell in creature.get("body_cells", [creature.get("cell", Vector2i(-1, -1))]): danger.erase(cell)
				for cell in creature.get("next_body_cells", [creature.get("next_cell", Vector2i(-1, -1))]): warnings.erase(cell)
		for creature in state.get("creatures", []):
			if not creature is Dictionary: continue
			if String(creature.get("phase", "warning")) != "active" and creature.get("cell") in original_warnings and not warnings.has(creature.cell):
				warnings.append(creature.cell)
		# Restore real field/projectile attacks at any omitted body/next tile.
		# Status fields remain harmless because only model-danger cells qualify.
		for effect in state.get("effect_cells", []):
			if not effect is Dictionary: continue
			var cell: Vector2i = effect.get("cell", Vector2i(-1, -1))
			if String(effect.get("phase", "active")) == "warning":
				if cell in original_warnings and not warnings.has(cell): warnings.append(cell)
			elif cell in original_danger and not danger.has(cell):
				danger.append(cell)
		if enemy_id == "electric_beetle" and phase == "attack_active":
			for cell in _valid_cells(state.get("attack_cells", [])):
				if cell in original_danger and not danger.has(cell): danger.append(cell)
		if not warnings.is_empty():
			var motif := Ink.SIGHT
			if enemy_id in ["bomb", "mine"]: motif = Ink.BLAST
			elif enemy_id == "gravity_core": motif = Ink.VORTEX
			var source := {"state": state, "motif": motif, "tint": TELEGRAPH.get(enemy_id, FRIENDLY),
				"beam": enemy_id == "laser" and phase == "attack_warning",
				"urgency": 1.0 - smoothstep(0.0, 0.7, float(state.get("phase_left", 1.0)))}
			# Touching blast cells form one shape. Cache the perimeter with the detached snapshot.
			if enemy_id in ["bomb", "mine", "electric_beetle", "rammer"] and warnings.size() >= 9:
				source["outline"] = _warning_perimeter(warnings)
				result.outlines.append(source)
			for cell in warnings:
				if not result.sources.has(cell):
					result.warning.append(cell)
					result.sources[cell] = []
				result.sources[cell].append(source)
		for cell in danger:
			if not result.danger.has(cell): result.danger.append(cell)
	_hazard_cache = result
	return result


func _warning_perimeter(warnings: Array[Vector2i]) -> Dictionary:
	for cached in _contours:
		if cached.cells == warnings: return cached
	var occupied := {}
	for cell in warnings: occupied[cell] = true
	var perimeter := PackedVector2Array()
	var bounds := _cell_rect(warnings[0])
	for cell in warnings:
		var tile := _cell_rect(cell)
		bounds = bounds.merge(tile)
		var top_right := Vector2(tile.end.x, tile.position.y)
		var bottom_left := Vector2(tile.position.x, tile.end.y)
		if not occupied.has(cell + Vector2i.UP):
			perimeter.append(tile.position)
			perimeter.append(top_right)
		if not occupied.has(cell + Vector2i.DOWN):
			perimeter.append(bottom_left)
			perimeter.append(tile.end)
		if not occupied.has(cell + Vector2i.LEFT):
			perimeter.append(tile.position)
			perimeter.append(bottom_left)
		if not occupied.has(cell + Vector2i.RIGHT):
			perimeter.append(top_right)
			perimeter.append(tile.end)
	if _contours.size() >= 6: _contours.pop_front()
	var shape := {"cells": warnings, "lines": perimeter, "bounds": bounds,
		"rectangular": is_equal_approx(bounds.get_area(), warnings.size() * Layout.CELL_SIZE * Layout.CELL_SIZE)}
	_contours.append(shape)
	return shape


func _synchronize_motion() -> void:
	var sources: Array[Dictionary] = []
	_projectile_visuals.clear()
	_projectile_key_lookup.clear()
	var endpoints := {}
	var beams := {}
	var actors: Array[Dictionary] = _actor_snapshots()
	for index in range(actors.size()):
		var state: Dictionary = actors[index]
		if state.get("enemy_id") == "laser" and state.get("phase") == "attack_active":
			var key := "turret/%d" % index
			endpoints[key] = state.cell
			var cells: Array = state.get("attack_cells", [])
			if not cells.is_empty(): beams[key] = PackedVector2Array([Layout.cell_center(cells[0]), Layout.cell_center(cells[-1])])
		for laser in state.get("lasers",[]):
			if laser.get("phase") == "active":
				var key := "emitter/%s" % laser.get("id", laser.origin)
				endpoints[key] = laser.origin
				var cells: Array = laser.get("cells", [])
				if not cells.is_empty(): beams[key] = PackedVector2Array([Layout.cell_center(cells[0]), Layout.cell_center(cells[-1])])
		if String(state.get("enemy_id", "")) not in ["projectile_hunter", "frost"]:
			continue
		var shot_seconds: float = maxf(0.000000001, float(state.get("projectile_step_seconds", Balance.PROJECTILE_STEP_SECONDS)))
		var owner: String = Timeline.actor_key(state, index)
		var shots: Array = state.get("projectiles", [])
		var keys: Array[String] = _motion.projectile_keys(owner, shots,
			float(state.get("projectile_time", state.get("time", 0.0))), shot_seconds)
		for shot_index in range(shots.size()):
			var shot: Dictionary = shots[shot_index]
			var cell: Vector2i = shot.get("cell", Vector2i(-1, -1))
			if not _valid_cell(cell): continue
			var direction: Vector2i = shot.get("direction", Vector2i.RIGHT)
			var source: Dictionary = _motion_source(keys[shot_index], owner, cell,
				Layout.cell_center(cell), _cell_rect(cell), Vector2(direction).angle(),
				shot_seconds, state)
			source["clocked"] = state.has("time") and shot.has("remaining")
			source["diagonal"] = String(state.get("enemy_id", "")) == "frost"
			source["time"] = float(state.get("projectile_time", state.get("time", 0.0)))
			source["progress"] = clampf(1.0 - float(shot.get("remaining", shot_seconds)) / shot_seconds, 0.0, 1.0)
			sources.append(source)
			endpoints[keys[shot_index]] = cell
			_projectile_visuals.append({"key": keys[shot_index], "cell": cell, "heading": direction})
			var lookup_key := Vector4i(cell.x,cell.y,direction.x,direction.y)
			# Keep the existing first-match rule for overlapping identical shots.
			if not _projectile_key_lookup.has(lookup_key): _projectile_key_lookup[lookup_key]=keys[shot_index]
	_render_regions = _grid_geometry_snapshot()
	if not _hydra_state().is_empty():
		_render_regions = HydraArt.merge_projectile_guides(_render_regions)
	for region in _render_regions:
		var kind: String = String(region.kind)
		if kind == "actor":
			var state: Dictionary = region.state
			var enemy_id: String = String(state.get("enemy_id", ""))
			var key: String = String(region.visual_key)
			var duration: float = _movement_seconds(state)
			if enemy_id == "shadow_snake":
				var segments: Array = state.get("segments", [])
				for segment_index in range(segments.size()):
					var cell: Vector2i = segments[segment_index]
					var heading: Vector2i = state.get("heading", Vector2i.RIGHT) if segment_index == 0 else Vector2i(segments[segment_index - 1]) - cell
					var source: Dictionary = _motion_source("%s/segment/%d" % [key, segment_index], key,
						cell, Layout.cell_center(cell), _cell_rect(cell), Vector2(heading).angle(), duration, state)
					_apply_normal_clock(source, state, duration)
					sources.append(source)
				continue
			var source: Dictionary = _motion_source(key, key, region.cell, region.actor_center,
				region.body_rect, float(region.actor_angle), duration, state)
			if bool(state.get("compact_chaser", false)) or enemy_id == "rammer": source["diagonal"] = true
			if bool(region.get("boss_segment", false)):
				_apply_progress_clock(source, state, state)
				source["turn_seconds"] = BossArt.TURN_SECONDS
			elif bool(region.get("hydra_part", false)):
				_apply_progress_clock(source, state if String(region.role) == "core" else region.part, state)
			else:
				_apply_normal_clock(source, state, duration)
				source["continuous"] = enemy_id not in ["teleport", "gravity_core", "mine", "bomb", "laser", "poison"]
			sources.append(source)
		elif kind in ["creature", "projectile"]:
			var unit: Dictionary = region.state
			var hydra_unit: bool = String(region.visual_key).begins_with("chaos_hydra/")
			var state: Dictionary = _hydra_state() if hydra_unit else _creature_owner(String(region.visual_key))
			var fallback_duration: float = float(unit.get("duration", Balance.PROJECTILE_STEP_SECONDS)) if kind == "projectile" else Balance.SUMMONER_CREATURE_STEP_SECONDS
			var duration: float = maxf(0.000000001, float(unit.get("move_seconds", fallback_duration)))
			var heading: Vector2i = unit.get("heading", Vector2i.RIGHT)
			var source: Dictionary = _motion_source(String(region.visual_key), String(region.visual_key),
				region.cell, (region.rect as Rect2).get_center(), region.rect, Vector2(heading).angle(), duration, state)
			if kind == "projectile": endpoints[region.visual_key] = region.cell
			if kind == "projectile": source["time"] = float(state.get("projectile_time", state.get("time", 0.0)))
			elif unit.has("ability_speed"): source["time"] = float(unit.get("time", state.get("time", 0.0)))
			var has_clock: bool = unit.has("move_left") or unit.has("move_progress") or (kind == "projectile" and unit.has("remaining"))
			source["clocked"] = has_clock and state.has("time")
			var left: float = float(unit.get("move_left", unit.get("remaining", duration))) if kind == "projectile" else float(unit.get("move_left", duration))
			source["progress"] = clampf(float(unit.get("move_progress", 1.0 - left / duration)), 0.0, 1.0)
			source["diagonal"] = kind == "projectile" and hydra_unit
			source["continuous"] = String(unit.get("phase", "active")) == "active"
			sources.append(source)
	for key in _cast_endpoints:
		if not endpoints.has(key):
			if _afterglows.size() >= 12: _afterglows.pop_front()
			var glow := {"at": Layout.cell_center(_cast_endpoints[key]), "age": 0.0}
			if _beam_spans.has(key): glow.span = _beam_spans[key]
			_afterglows.append(glow)
		elif _graze_cooldown <= 0.0 and not _animations.paused:
			var last: Vector2i = _cast_endpoints[key]
			var next: Vector2i = endpoints[key]
			var offset := last - player_cell
			var step := next - last
			if step.length_squared() in [1, 2] and offset.length_squared() == 1 and step.x * offset.x + step.y * offset.y == 0:
				if _afterglows.size() >= 12: _afterglows.pop_front()
				var at := Layout.cell_center(last).lerp(Layout.cell_center(player_cell), 0.35)
				_afterglows.append({"at": at, "age": 0.0, "heading": Vector2(next - last)})
				projectile_grazed.emit(at, 0.85)
				_graze_cooldown = 0.32
	_cast_endpoints = endpoints
	_beam_spans = beams
	_motion.synchronize(sources)


func _movement_seconds(state: Dictionary) -> float:
	if state.has("move_seconds"): return maxf(0.000000001, float(state.move_seconds))
	if state.has("step_seconds"): return maxf(0.000000001, float(state.step_seconds))
	var parameters: Dictionary = Balance.parameters_for(String(state.get("enemy_id", "")))
	# The last charged cell and the cooldown phase arrive in the same snapshot.
	# All rammer translations still belong to its original short charge step.
	var value: float = float(parameters.get("charge_step_seconds", Motion.TURN_SECONDS)) if String(state.get("enemy_id", "")) == "rammer" else float(parameters.get("step_seconds", Motion.TURN_SECONDS))
	return maxf(0.000000001, value)


func _motion_source(key: String, owner: String, cell: Vector2i, center: Vector2,
		rect: Rect2, angle: float, duration: float, state: Dictionary) -> Dictionary:
	return {"key": key, "owner": owner, "cell": cell, "center": center, "rect": rect,
		"angle": angle, "duration": duration, "time": float(state.get("time", 0.0)),
		"clocked": false, "continuous": true, "progress": 0.0}


func _apply_normal_clock(source: Dictionary, state: Dictionary, duration: float) -> void:
	var clock: Dictionary = state.get("_motion", {})
	source["clocked"] = clock.has("left")
	if String(state.get("phase", "")) in ["active", "charging"] and clock.has("left"):
		source["progress"] = clampf(1.0 - float(clock.left) / duration, 0.0, 1.0)
	if String(state.get("enemy_id", "")) == "rammer" and clock.has("left"):
		if String(state.get("phase", "")) == "charging":
			source["pose_progress"] = source.progress
		elif String(state.get("phase", "")) == "cooldown":
			source["progress"] = clampf((Balance.RAMMER_RECOVERY_SECONDS - float(clock.left)) / duration, 0.0, 1.0)
	source["rescale"] = String(state.get("enemy_id", "")) == "shadow_snake"


func _apply_progress_clock(source: Dictionary, clock: Dictionary, state: Dictionary) -> void:
	source["duration"] = maxf(0.000000001, float(clock.get("move_seconds", source.duration)))
	source["clocked"] = clock.has("move_progress") and state.has("time")
	source["progress"] = clampf(float(clock.get("move_progress", 0.0)), 0.0, 1.0)
	source["rescale"] = true
	source["continuous"] = String(state.get("phase", "")) == "active"


func _projectile_effect_key(effect: Dictionary) -> String:
	if not effect.get("cell") is Vector2i or not effect.get("heading",Vector2i.RIGHT) is Vector2i: return ""
	var cell: Vector2i=effect.cell
	var heading: Vector2i=effect.get("heading",Vector2i.RIGHT)
	return String(_projectile_key_lookup.get(Vector4i(cell.x,cell.y,heading.x,heading.y),""))


func _creature_owner(key: String) -> Dictionary:
	var actors: Array[Dictionary] = _actor_snapshots()
	for index in range(actors.size()):
		if key.begins_with(Timeline.actor_key(actors[index], index) + "/creature/"):
			return actors[index]
	return {}


func _visible_effects() -> Array[Dictionary]:
	if _visible_effect_cache_valid: return _visible_effect_cache
	# Independent actors retain their own cloud timers in the model. Rendering
	# shows one tile per effect kind, with active poison taking precedence over
	# a second cloud's warning and the longest surviving lifetime staying visible.
	var merged: Dictionary = {}
	for effect in _snapshot.get("effect_cells", []):
		if not effect is Dictionary or not effect.get("cell") is Vector2i:
			continue
		var key: String = "%s/%s" % [effect["cell"], effect.get("kind", "")]
		if not merged.has(key):
			merged[key] = effect
			continue
		var existing: Dictionary = merged[key]
		var active: bool = String(effect.get("phase", "active")) == "active"
		var previous_active: bool = String(existing.get("phase", "active")) == "active"
		if (active and not previous_active) or (active == previous_active and float(effect.get("remaining", 0.0)) > float(existing.get("remaining", 0.0))):
			merged[key] = effect
	var effects: Array[Dictionary] = []
	for effect in merged.values():
		effects.append(effect)
	_visible_effect_cache = effects
	_visible_effect_cache_valid = true
	return effects


func actor_visual_bounds() -> Rect2:
	## Union of decorative bodies; each body's body_rect describes its footprint.
	var bounds := Rect2()
	for region in geometry_snapshot():
		if region["kind"] == "actor":
			bounds = bounds.merge(region["actor_rect"]) if bounds.has_area() else region["actor_rect"]
	return bounds


func _actor_snapshots() -> Array[Dictionary]:
	var actors: Array[Dictionary] = []
	if _snapshot.has("actors"):
		for state in _snapshot["actors"]:
			if state is Dictionary:
				actors.append(state)
	elif not _snapshot.is_empty():
		actors.append(_snapshot)
	return actors


func _body_cells(state: Dictionary) -> Array[Vector2i]:
	if state.has("body_cells"):
		return _valid_cells(state["body_cells"])
	return _valid_cells([state.get("cell", Vector2i(-1, -1))])


func _body_rect(state: Dictionary) -> Rect2:
	var rect := Rect2()
	for occupied in _body_cells(state):
		rect = rect.merge(_cell_rect(occupied)) if rect.has_area() else _cell_rect(occupied)
	return rect


func _actor_geometry(cell: Vector2i, state: Dictionary = {}) -> Dictionary:
	if state.is_empty():
		state = _snapshot
	var angle: float = 0.0
	var enemy_id: String = String(state.get("enemy_id", ""))
	if enemy_id in ["beetle", "chaser", "thief", "frost", "spider", "electric_beetle", "projectile_hunter", "rammer", "arsonist"]:
		var heading: Vector2i = state.get("heading", Vector2i.RIGHT)
		if enemy_id == "projectile_hunter" and String(state.get("phase", "")) in ["attack_warning", "attack_active"]:
			heading = state.get("attack_axis", heading)
		if heading != Vector2i.ZERO:
			angle = Vector2(heading).angle()
	elif enemy_id == "laser":
		var axis: Vector2i = state.get("attack_axis", Vector2i.RIGHT)
		if axis != Vector2i.ZERO:
			angle = Vector2(axis).angle()
	var actor_appearance: Dictionary = ComicAssets.appearance(enemy_id, _background_id) if enemy_id in ComicAssets.IDS else _appearance
	var local_bounds: Rect2 = DESIGN_BOUNDS.get(String(actor_appearance["design"]),
		Rect2(-11.5, -11.5, 23.0, 23.0))
	var scale_factor: float = Balance.VISUAL_SCALE
	var body_rect: Rect2 = _body_rect(state)
	if enemy_id == "shadow_snake":
		# Bent snakes are rendered segment by segment inside these exact cells.
		# Their union's bounding box is descriptive, never a filled hitbox.
		return {"actor_scale": 1.0, "actor_angle": 0.0, "actor_center": body_rect.get_center(),
			"local_body_bounds": Rect2(-body_rect.size * 0.5, body_rect.size),
			"body_rect": body_rect, "body_cells": _body_cells(state), "long_chaser": false,
			"actor_rect": body_rect}
	var enlarged: bool = _body_cells(state).size() > 1
	var long_chaser: bool = enemy_id == "chaser" and enlarged
	if long_chaser:
		local_bounds = COMPACT_CHASER_BOUNDS if bool(state.get("compact_chaser", false)) else (EXTREME_CHASER_BOUNDS if bool(state.get("extreme", false)) else LONG_CHASER_BOUNDS)
	elif enemy_id in LateArt.IDS:
		local_bounds = LateArt.RAMMER_BOUNDS if enemy_id == "rammer" else LateArt.BODY_BOUNDS
	elif enemy_id in EndgameArt.IDS:
		local_bounds = EndgameArt.GRAVITY_BOUNDS if enemy_id == "gravity_core" else EndgameArt.BODY_BOUNDS
	if bool(state.get("compact_chaser", false)):
		# Fixed rotation-invariant envelope, including diagonal headings.
		scale_factor = (minf(body_rect.size.x, body_rect.size.y)-5.0) / COMPACT_CHASER_BOUNDS.size.x
	elif enlarged:
		# Fit once, uniformly, inside the actual occupied area. The old 1.35
		# decorative overhang applies only to unchanged single-cell actors.
		var oriented_size: Vector2 = (Transform2D(angle, Vector2.ZERO) * local_bounds).size
		scale_factor = minf((body_rect.size.x - 5.0) / oriented_size.x,
			(body_rect.size.y - 5.0) / oriented_size.y)
	var orientation := Transform2D(angle, Vector2.ZERO).scaled(Vector2.ONE * scale_factor)
	var relative_bounds: Rect2 = orientation * local_bounds
	if bool(state.get("compact_chaser", false)):
		relative_bounds = Rect2(local_bounds.position * scale_factor, local_bounds.size * scale_factor)
	# Some inherited silhouettes have an asymmetric analytic envelope. Centre
	# that entire envelope, rather than shifting its edges outside the hitbox.
	var center: Vector2 = body_rect.get_center() - relative_bounds.get_center() if enlarged else Layout.cell_center(cell)
	center.x = clampf(center.x, Layout.BOARD_RECT.position.x - relative_bounds.position.x,
		Layout.BOARD_RECT.end.x - relative_bounds.end.x)
	center.y = clampf(center.y, Layout.BOARD_RECT.position.y - relative_bounds.position.y,
		Layout.BOARD_RECT.end.y - relative_bounds.end.y)
	var actor_rect := Rect2(relative_bounds.position + center, relative_bounds.size)
	var sprite_factor := 1.0
	var overlay_scale := scale_factor
	if enemy_id in ComicAssets.IDS:
		var reference: Vector2 = ComicAssets.display_size(enemy_id)
		sprite_factor = Layout.footprint_scale(body_rect.size, reference)
		var base_overlay := Balance.VISUAL_SCALE
		if reference.x > Layout.CELL_SIZE or reference.y > Layout.CELL_SIZE:
			base_overlay = minf((reference.x - 5.0) / local_bounds.size.x, (reference.y - 5.0) / local_bounds.size.y)
		overlay_scale = base_overlay * sprite_factor
	return {"footprint_scale": sprite_factor, "overlay_scale": overlay_scale, "actor_scale": scale_factor, "actor_angle": angle, "actor_center": center,
		"local_body_bounds": local_bounds,
		"body_rect": body_rect, "body_cells": _body_cells(state), "long_chaser": long_chaser,
		"actor_rect": actor_rect}


func _valid_cells(source: Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for value in source:
		if value is Vector2i and _valid_cell(value) and value not in result:
			result.append(value)
	return result


func _valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Layout.COLUMNS and cell.y < Layout.ROWS


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Layout.cell_center(cell) - Vector2.ONE * Layout.CELL_SIZE * 0.5,
		Vector2.ONE * Layout.CELL_SIZE)


func _draw() -> void:
	_draw_extended_status()
	for glow in _afterglows:
		var f := clampf(float(glow.age)/.25,0.,1.)
		if glow.has("heading"):
			Ink.wake(self, glow.at, glow.heading, 28.0 + 13.0 * f, f, Color("d8f4ff", 1.0 - f))
		else:
			if glow.has("span"):
				var span: PackedVector2Array = glow.span
				draw_line(span[0].lerp(span[1], f * 0.43), span[1].lerp(span[0], f * 0.43), Color("a8edff", (1.0-f) * 0.42), 1.6, true)
			Ink.stamp(self,glow.at,28.+10.*f,Ink.GLINT,f,Color("a8edff",1.-f))
	var seconds: float = _animations.seconds
	var hydra: Dictionary = _hydra_state()
	if not hydra.is_empty():
		var regions: Array[Dictionary] = _render_regions
		HydraArt.draw_boss(self, hydra, _appearance, float(hydra.get("time", seconds)) if hydra.has("ability_speed") else seconds, regions, _hydra_phase_age, _rhythm_strength)
		_draw_boss_ability_status(regions, hydra)
		return
	var boss: Dictionary = _boss_state()
	if not boss.is_empty():
		var regions: Array[Dictionary] = _render_regions
		BossArt.draw_boss(self, boss, _appearance,
			float(boss.get("time", seconds)) if boss.has("ability_speed") else seconds,
			regions, _boss_phase_age, _rhythm_strength,
			_machine_worm_pipe.points if is_instance_valid(_machine_worm_pipe) and _machine_worm_pipe.visible else PackedVector2Array())
		_draw_boss_ability_status(regions, boss)
		return
	var pulse: float = 0.5 + 0.5 * sin(seconds * 7.0)
	var states: Array[Dictionary] = _actor_snapshots()
	for source: Dictionary in _hazard_cache.get("outlines", []):
		draw_multiline(source.outline.lines, Color(INK, 0.9), 3.4)
		draw_multiline(source.outline.lines, Color(source.tint, 0.66 + 0.3 * pulse), 1.7)
		if source.outline.rectangular:
			var box: Rect2 = source.outline.bounds
			var travel := fposmod(seconds * 0.66, 1.0)
			for i in 4:
				var uv := Vector2(travel, 0.0)
				match i:
					1: uv = Vector2(1.0, travel)
					2: uv = Vector2(1.0 - travel, 1.0)
					3: uv = Vector2(0.0, 1.0 - travel)
				var pip := box.position + uv * box.size
				draw_circle(pip, 2.5 + 1.4 * source.urgency, Color(source.tint, 0.95), true, -1, true)
	for region in _render_regions:
		var rect: Rect2 = region["rect"]
		match String(region["kind"]):
			"warning":
				for source: Dictionary in region.sources:
					_draw_attack_mark(rect, region.cell, false, pulse, source.state)
					if source.has("outline"):
						if (region.cell.x + region.cell.y) % 3 == 0:
							Ink.stamp(self, rect.get_center(), rect.size.x * (0.35 + source.urgency * 0.2), source.motif, seconds * 0.65, source.tint)
					elif not source.beam:
						_draw_warning(rect, pulse, source.urgency, source.tint, source.motif)
			"danger":
				var explosion := false
				var laser := false
				for state in states:
					if region.cell in state.get("danger_cells", []):
						explosion = explosion or state.get("phase") == "explosion"
						laser = laser or (state.get("enemy_id") == "laser" and state.get("phase") == "attack_active")
				if not laser: _draw_danger(rect, explosion, pulse)
				for state in states:
					if region["cell"] in state.get("danger_cells", []):
						_draw_attack_mark(rect, region["cell"], true, pulse, state)
			"effect":
				_draw_effect(region, pulse)
			"creature":
				var creature_region: Dictionary = region.duplicate()
				creature_region["animation"] = _animations.sample(region.state, String(region.visual_key))
				EndgameArt.draw_creature(self, creature_region, _appearance, float(region.state.get("time", seconds)) if region.state.has("ability_speed") else seconds)
				AbilityArt.draw_enemy_status(self, region.get("visual_rect", rect), region.state, seconds)
			"actor":
				var state: Dictionary = region["state"]
				var phase: String = String(state.get("phase", "waiting"))
				var enemy_id: String = String(state.get("enemy_id", ""))
				var comic_actor: bool = enemy_id in ComicAssets.IDS
				if enemy_id == "frost" and phase == "attack_warning":
					var charge_center: Vector2 = region.get("visual_center", region.actor_center)
					draw_arc(charge_center, 16.0 + pulse * 3.0, 0.0, TAU, 24, TELEGRAPH.frost, 2.0, true)
				var urgent: bool = phase == "countdown" and bool(state.get("urgent", false))
				if not comic_actor:
					_draw_animated_actor(region)
				if enemy_id == "shadow_snake":
					for cell in state.get("segments", []): AbilityArt.draw_enemy_status(self, _cell_rect(cell), state, seconds)
				elif not comic_actor:
					AbilityArt.draw_enemy_status(self, region.get("visual_rect", region.body_rect), state, seconds)
				if enemy_id == "shadow_snake":
					continue
				if enemy_id == "thief" and not comic_actor:
					# The harmless competitor's apple badge follows its sprite,
					# without a separate marker at the newly committed raster cell.
					draw_set_transform(Vector2(region.get("visual_center", region.actor_center)) + Vector2(7, 7))
					_draw_apple_badge()
					draw_set_transform(Vector2.ZERO)
				elif enemy_id == "bomb" and phase == "countdown" and not comic_actor:
					draw_set_transform(region["actor_center"], 0.0, Vector2.ONE * minf(2.2, float(region["actor_scale"])))
					_draw_countdown(float(state.get("phase_left", 0.0)), urgent)
					draw_set_transform(Vector2.ZERO)
	if _comic_overlay == null:
		for event in _animations.events:
			AnimationArt.draw_event(self, event, _appearance)
		AbilityArt.draw(self, Layout.BOARD_RECT.get_center(), 0.0, {}, _thaw_events, seconds)


func _gait_transform(enemy_id: String, motion: Dictionary) -> Transform2D:
	var factor: float = 1.0
	var shift := Vector2.ZERO
	if enemy_id in ["frost", "teleport", "illusionist"]:
		factor = 0.96 + absf(float(motion.gait)) * 0.015
		shift.y = float(motion.gait) * 0.65
	elif enemy_id in ["beetle", "chaser", "thief", "spider", "electric_beetle", "arsonist", "summoner", "rammer", "projectile_hunter"]:
		factor = 0.985 + absf(float(motion.gait)) * 0.01
		shift = -Vector2(motion.direction) * float(motion.motion) * 0.75
		shift.y += float(motion.gait) * 0.16
	elif enemy_id == "poison":
		factor = 0.98 + (0.5 + float(motion.gait) * 0.5) * 0.02
	return Transform2D(0.0, Vector2.ONE * factor, 0.0, shift)


func _comic_pose(region: Dictionary, texture: Texture2D) -> Dictionary:
	var state: Dictionary = region.state
	var motion := _animations.sample(state, region.visual_key)
	var gait := Transform2D.IDENTITY if region.long_chaser else _gait_transform(state.enemy_id, motion)
	var reference := ComicAssets.display_size(state.enemy_id)
	var source_size := texture.get_size()
	var fit := minf(reference.x / source_size.x, reference.y / source_size.y)
	var sprite_scale := fit * float(region.footprint_scale) * gait.x.x
	var angle: float = region.get("visual_angle", region.actor_angle)
	var extent := source_size * sprite_scale
	var bounds := Transform2D(angle, Vector2.ZERO) * Rect2(-extent * 0.5, extent)
	var footprint: Rect2 = region.get("visual_rect", region.body_rect)
	var center := footprint.get_center() + gait.origin * float(region.footprint_scale)
	center = center.clamp(Layout.BOARD_RECT.position - bounds.position, Layout.BOARD_RECT.end - bounds.end)
	return {"center": center, "angle": angle, "scale": float(region.overlay_scale) * gait.x.x,
		"sprite_scale": sprite_scale, "motion": motion}


func animated_actor_geometry(region: Dictionary) -> Dictionary:
	## Artwork follows the previous committed pose while collision stays
	## raster-based. Ordinary bodies have no separate collision preview.
	if bool(region.get("boss_segment", false)):
		return {"center": region.get("visual_center", region.actor_center), "angle": region.get("visual_angle", region.actor_angle),
			"scale": 1.0, "rect": region.get("visual_rect", region.actor_rect), "motion": {"seconds": _animations.seconds}}
	var state: Dictionary = region.state
	var motion: Dictionary = _animations.sample(state, String(region.get("visual_key", "")))
	var enemy_id: String = String(state.get("enemy_id", ""))
	if bool(region.get("long_chaser", false)):
		return _animated_chaser_geometry(region, motion)
	var scale_factor: float = float(region.actor_scale)
	var gait := _gait_transform(enemy_id, motion)
	var shift := gait.origin
	var factor := gait.x.x
	var angle: float = float(region.get("visual_angle", region.actor_angle))
	var footprint: Rect2 = region.get("visual_rect", region.body_rect)
	if (region.body_cells as Array).size() > 1:
		# A long actor may turn while its rectangular footprint changes aspect.
		# Fit uniformly throughout that rotation; never shear existing designs.
		var rotated: Rect2 = Transform2D(angle, Vector2.ZERO) * (region.local_body_bounds as Rect2)
		scale_factor = minf(scale_factor, minf(maxf(1.0, footprint.size.x - 5.0) / rotated.size.x,
			maxf(1.0, footprint.size.y - 5.0) / rotated.size.y))
	var orientation := Transform2D(angle, Vector2.ZERO).scaled(Vector2.ONE * scale_factor * factor)
	var relative_bounds: Rect2 = orientation * (region.local_body_bounds as Rect2)
	var base_center: Vector2 = region.get("visual_center", region.actor_center)
	# Idle settling stays within its moving artwork envelope. Enlarged hulls
	# additionally stay in the interpolated footprint, and all art in the board.
	var full_orientation := Transform2D(angle, Vector2.ZERO).scaled(Vector2.ONE * scale_factor)
	var allowed: Rect2 = full_orientation * (region.local_body_bounds as Rect2)
	allowed.position += base_center
	if (region.body_cells as Array).size() > 1:
		allowed = allowed.intersection(footprint.grow(-1.0))
	allowed = allowed.intersection(Layout.BOARD_RECT)
	var center: Vector2 = base_center + shift
	center.x = clampf(center.x, allowed.position.x - relative_bounds.position.x, allowed.end.x - relative_bounds.end.x)
	center.y = clampf(center.y, allowed.position.y - relative_bounds.position.y, allowed.end.y - relative_bounds.end.y)
	var painted_rect := Rect2(center + relative_bounds.position, relative_bounds.size)
	return {"center": center, "angle": angle, "scale": scale_factor * factor,
		"rect": painted_rect, "motion": motion}


func _animated_chaser_geometry(region: Dictionary, motion: Dictionary) -> Dictionary:
	# The 4x2 footprint swaps axes instantly, while the existing motion track
	# turns through intermediate angles. Fitting that rigid body to a lerped
	# axis-aligned rectangle shrinks it. Keep its authored dimensions and scale;
	# the faster existing turn leads the head while the centre keeps gliding.
	var angle: float = float(region.get("visual_angle", region.actor_angle))
	var scale_factor: float = float(region.actor_scale)
	var orientation := Transform2D(angle, Vector2.ZERO).scaled(Vector2.ONE * scale_factor)
	var relative_bounds: Rect2 = orientation * (region.local_body_bounds as Rect2)
	if bool(region.state.get("compact_chaser", false)):
		relative_bounds = Rect2(COMPACT_CHASER_BOUNDS.position * scale_factor, COMPACT_CHASER_BOUNDS.size * scale_factor)
	var center: Vector2 = region.get("visual_center", region.actor_center)
	# Near a wall, shift only as far inward as necessary. No scaling or tween
	# is introduced; this continuous projection vanishes again at the endpoint.
	center.x = clampf(center.x, Layout.BOARD_RECT.position.x - relative_bounds.position.x,
		Layout.BOARD_RECT.end.x - relative_bounds.end.x)
	center.y = clampf(center.y, Layout.BOARD_RECT.position.y - relative_bounds.position.y,
		Layout.BOARD_RECT.end.y - relative_bounds.end.y)
	return {"center": center, "angle": angle, "scale": scale_factor,
		"rect": Rect2(center + relative_bounds.position, relative_bounds.size), "motion": motion}


func _draw_animated_actor(region: Dictionary) -> void:
	var state: Dictionary = region.state.duplicate(false)
	var enemy_id: String = String(state.get("enemy_id", ""))
	var pose: Dictionary = animated_actor_geometry(region)
	state["_visual"] = pose.motion
	if enemy_id == "shadow_snake":
		_apply_shadow_pose(state, String(region.visual_key))
		LateArt.draw_shadow(self, state, _appearance)
		return
	draw_set_transform(pose.center, float(pose.angle), Vector2.ONE * float(pose.scale))
	if region.long_chaser:
		if bool(state.get("compact_chaser", false)):
			if bool(state.get("extreme", false)):
				draw_circle(Vector2.ZERO, 16.8, Color(_appearance.accent, 0.8), false, 1.0, true)
			_disc(Vector2.ZERO, 16.0, _appearance.shade)
			_disc(Vector2.ZERO, 12.5, _appearance.body)
			_draw_actor(String(_appearance.design), float(pose.motion.seconds), state)
		else:
			_draw_long_chaser(String(_appearance.design), float(pose.motion.seconds) * float(pose.motion.speed) / 6.0)
			AnimationArt.draw_actor(self, enemy_id, _appearance, float(pose.motion.seconds), state, pose.motion)
	else:
		_draw_actor(String(_appearance.design), float(pose.motion.seconds), state)
	draw_set_transform(Vector2.ZERO)


func _draw_boss_ability_status(regions: Array[Dictionary], state: Dictionary) -> void:
	for region in regions:
		if String(region.get("kind", "")) == "actor": AbilityArt.draw_enemy_status(self, region.get("visual_rect", region.rect), state, _animations.seconds)
	AbilityArt.draw(self, Layout.BOARD_RECT.get_center(), 0.0, {}, _thaw_events, _animations.seconds)


func _synchronize_ability_ice() -> void:
	var next: Dictionary = {}
	for index in range(_actor_snapshots().size()):
		var actor: Dictionary = _actor_snapshots()[index]
		var key: String = Timeline.actor_key(actor, index)
		if bool(actor.get("ability_frozen", false)) or bool(actor.get("ability_frosted", false)):
			next[key] = _body_rect(actor).get_center()
		for creature in actor.get("creatures", []):
			if bool(creature.get("ability_frozen", false)):
				next[Timeline.creature_key(key, creature)] = Layout.cell_center(creature.cell)
	for key in _ability_ice:
		if not next.has(key):
			_thaw_events.append({"kind": "thaw", "center": _ability_ice[key], "age": 0.0, "duration": 0.6})
			while _thaw_events.size() > AbilityArt.MAX_EVENTS: _thaw_events.pop_front()
	_ability_ice = next


func _apply_shadow_pose(state: Dictionary, key: String) -> void:
	var centers: Array[Vector2] = []
	var angles: Array[float] = []
	var segments: Array = state.get("segments", [])
	for index in range(segments.size()):
		var pose: Dictionary = _motion.sample("%s/segment/%d" % [key, index])
		centers.append(pose.get("center", Layout.cell_center(segments[index])))
		var heading: Vector2i = state.get("heading", Vector2i.RIGHT) if index == 0 else Vector2i(segments[index - 1]) - Vector2i(segments[index])
		angles.append(float(pose.get("angle", Vector2(heading).angle())))
	var path := PackedVector2Array()
	for index in range(centers.size()):
		path.append(centers[index])
		if index + 1 < centers.size():
			var corner: Vector2 = Layout.cell_center(segments[index + 1])
			if not corner.is_equal_approx(centers[index]) and not corner.is_equal_approx(centers[index + 1]):
				path.append(corner)
	state["_visual_segment_centers"] = centers
	state["_visual_segment_angles"] = angles
	state["_visual_segment_path"] = path


func _effect_color(kind: String) -> Color:
	var thematic: Color = _appearance["accent"]
	match kind:
		"frost":
			return Color("8cdef4").lerp(thematic, 0.23)
		"web":
			return Color("ede4dc").lerp(thematic, 0.18)
		"poison":
			return Color("b2df67").lerp(_appearance["detail"], 0.28)
		"laser":
			return (_appearance["body"] as Color).lerp(thematic, 0.60)
		_:
			return Color("eb94ef").lerp(thematic, 0.35)


func _draw_attack_mark(rect: Rect2, cell: Vector2i, active: bool, pulse: float, state: Dictionary = {}) -> void:
	if state.is_empty():
		state = _snapshot
	var enemy_id: String = String(state.get("enemy_id", ""))
	var phase: String = String(state.get("phase", "waiting"))
	if enemy_id in LateArt.IDS:
		LateArt.draw_attack(self, rect, cell, active, pulse, state, _appearance)
		return
	if enemy_id in EndgameArt.IDS:
		EndgameArt.draw_attack(self, rect, cell, active, pulse, state)
		return
	if enemy_id == "laser" and phase in ["attack_warning", "attack_active"]:
		var axis: Vector2i = state.get("attack_axis", Vector2i.RIGHT)
		if active: draw_rect(rect, Color(DANGER, 0.12))
		else: _draw_warning_tile(rect, 1, Color(TELEGRAPH.laser, 0.6 + 0.35 * pulse))
		var edge := (cell.x == 0 or cell.x == Layout.COLUMNS - 1) if axis.x != 0 else (cell.y == 0 or cell.y == Layout.ROWS - 1)
		if not active and (edge or cell == state.get("cell")):
			Ink.tile(self, rect, Ink.SIGHT, _animations.seconds * 0.72, TELEGRAPH.laser)
		if active:
			var beam: Color = _effect_color("laser").lerp(DANGER, 0.30)
			LaserBeam.draw(self, rect, axis, LaserBeam.TURRET_ACTIVE, beam, _animations.seconds)
		else:
			var charge := 1.0 - smoothstep(0.0, Balance.LASER_WARNING_SECONDS, float(state.get("phase_left", 0.0)))
			LaserBeam.draw(self, rect, axis, LaserBeam.WARNING, TELEGRAPH.laser, _animations.seconds, charge)
	elif enemy_id == "teleport" and not active and phase == "teleport_warning":
		var center: Vector2 = rect.get_center()
		var color: Color = TELEGRAPH.teleport
		draw_arc(center, 8.3 + pulse * 0.7, 0.0, TAU, 24, INK, 3.4, true)
		draw_arc(center, 8.3 + pulse * 0.7, 0.0, TAU, 24, color, 1.5, true)
		Ink.tile(self, rect, Ink.GATE, _animations.seconds*.7, color)
		_draw_corners(rect.grow(-3.7), color, 4.5, 1.4)
		for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(center + direction * 4.8, center + direction * 7.0, RIM, 1.2, true)


func _draw_effect(region: Dictionary, pulse: float) -> void:
	var rect: Rect2 = region["rect"]
	var center: Vector2 = rect.get_center()
	var kind: String = String(region.get("effect_kind", ""))
	if kind in ["electric", "laser", "explosion"]:
		var detached := {"time": _animations.seconds, "enemy_id": "electric_beetle" if kind == "electric" else "laser" if kind == "laser" else "bomb", "phase": "attack_active" if kind != "explosion" else "explosion", "attack_axis": region.get("axis", Vector2i.RIGHT), "attack_cells": [region.get("cell", Vector2i.ZERO)]}
		_draw_attack_mark(rect, region.get("cell", Vector2i.ZERO), true, pulse, detached)
		if kind == "explosion": _draw_danger(rect, true, pulse)
		return
	if kind == "snowball":
		var at: Vector2 = Rect2(region.get("visual_rect", rect)).get_center()
		Ink.wake(self, at, Vector2(region.get("heading", Vector2i.RIGHT)), 37., _animations.seconds, Color("bdeeff"))
		draw_circle(at, 9.0, INK, true, -1.0, true)
		draw_circle(at, 7.0, Color("a0e7ff"), true, -1.0, true)
		var spin := Vector2.from_angle(_animations.seconds * 4.0) * 5.5
		draw_line(at - spin, at + spin, Color("f5ffff"), 1.4, true)
		Ink.stamp(self, at, 18., Ink.ICE, _animations.seconds*.8)
		return
	if kind == "snow_hit":
		var progress := 1.0 - clampf(float(region.remaining) / 0.24, 0.0, 1.0)
		preload("res://scripts/presentation/impact_art.gd").burst(self, center, progress, 28.0, Color("a0e7ff"), 6)
		return
	if kind == "mushroom":
		var tint: Color = TELEGRAPH.poison if region.phase == "warning" else Color("b8ed6b")
		var alpha := 0.65 if region.phase == "warning" else 1.0
		var opening := 1.0 - clampf(float(region.get("remaining", 0.0)) / 0.9, 0., 1.) if region.phase == "warning" else 1.0
		Ink.stamp(self,center+Vector2(0,4),24.+opening*9.,Ink.FRACTURE,_animations.seconds,Color(tint,alpha))
		center.y += (1.0-opening)*4.
		draw_line(center, center + Vector2(0, 7), Color(RIM, alpha), 4.0, true)
		draw_circle(center - Vector2(0, 3), 9.0, Color(INK, alpha), true, -1.0, true)
		draw_circle(center - Vector2(0, 4), 7.0, Color(tint, alpha), true, -1.0, true)
		draw_circle(center - Vector2(2, 6), 2.0, Color(RIM, alpha))
		return
	if kind == "gravity_destination":
		var charge := 1.0 - clampf(float(region.remaining) / float(region.duration), 0.0, 1.0)
		Ink.stamp(self, center, 38.0 + 9.0 * charge, Ink.GATE, _animations.seconds, Color("a7dcff"))
		draw_arc(center, 19.0, -PI / 2.0, -PI / 2.0 + TAU * charge, 48, Color("faeeff"), 3.0, true)
		return
	if kind == "fake_apple":
		_draw_poison_apple(center, rect.size.x, _animations.seconds + region.cell.x * 0.47 + region.cell.y * 0.31)
		return
	if kind == "projectile":
		var target: Vector2 = Rect2(region.get("visual_rect", rect)).get_center()
		Ink.wake(self,target,Vector2(region.get("heading",Vector2i.RIGHT)),39.,_animations.seconds,Color("ffc8d9"))
		LateArt.draw_effect(self, region, pulse, _appearance, _animations.seconds)
		AnimationArt.draw_effect(self, region, _appearance, _animations.seconds)
		return
	if kind in ["fire", "gravity"]:
		EndgameArt.draw_effect(self, region, pulse, _appearance, _animations.seconds)
		if kind == "gravity":
			EndgameArt.draw_gravity_spark(self, region, _animations.seconds)
		else:
			AnimationArt.draw_effect(self, region, _appearance, _animations.seconds)
		return
	var active: bool = String(region.get("phase", "active")) == "active"
	var color: Color = _effect_color(kind)
	var remaining: float = maxf(0.0, float(region.get("remaining", 0.0)))
	var duration: float = maxf(0.001, float(region.get("duration", 1.0)))
	var opacity: float = clampf(remaining / minf(1.3, duration), 0.16, 1.0) if kind == "frost" else 1.0
	if kind == "web":
		opacity = clampf(remaining / 0.8, 0.24, 1.0) if active else 0.7
	var ink: Color = Color(INK, opacity * 0.9)
	var line: Color = Color(color, opacity * 0.9)
	if active: draw_rect(rect.grow(-2.4), Color(color, 0.10 * opacity))
	match kind:
		"frost":
			# An inset blue square and snowflake mark delayed steering.
			draw_rect(rect.grow(-3.0), ink, false, 2.7)
			draw_rect(rect.grow(-3.0), line, false, 1.0)
			for index in range(6):
				var along := Vector2.from_angle(float(index) * TAU / 6.0)
				var side := Vector2(-along.y, along.x)
				draw_line(center, center + along * 7.8, ink, 3.0, true)
				draw_line(center, center + along * 7.8, line, 1.1, true)
				for sign_value in [-1, 1]:
					draw_line(center + along * 5.1, center + along * 3.5 + side * sign_value * 2.0, line, 1.0, true)
		"web":
			if not active and region.has("cast_cell"):
				var from := _cell_rect(region.cast_cell).get_center() + Vector2.ONE * Layout.CELL_SIZE*.5
				var f := clampf(1.-float(region.remaining)/maxf(.001,region.cast_seconds),0.,1.)
				var at := from.lerp(center,f) + Vector2.UP * (14.*sin(PI*f))
				var lag := maxf(0.0, f - 0.10)
				draw_line(from.lerp(center, lag) + Vector2.UP * (14.0 * sin(PI * lag)), at, Color("d5edff", 0.72), 1.7, true)
				Ink.stamp(self, at, 12.+f*12., Ink.SILK, f, Color("e0f6ff"))
			var unfolding := 1.0 - smoothstep(0.0, 0.28, duration - remaining) if active else 0.0
			center += Vector2(sin(_animations.seconds * 8.0 + rect.position.y) * (0.85 + unfolding * 2.0), 0)
			Ink.tile(self, rect, Ink.SILK, _animations.seconds*.45, Color(line, 0.72))
			# Thick radial strands and polygonal rings cannot be mistaken for
			# the board's thin square grid. Neighboring webs share edge strands.
			for index in range(8):
				var along := Vector2.from_angle(float(index) * TAU / 8.0)
				draw_line(center, center + along * 11.0, ink, 3.6, true)
				draw_line(center, center + along * 11.0, line, 1.35, true)
			for radius in [4.4, 8.6]:
				var ring: PackedVector2Array = _regular(radius, 8)
				for index in range(ring.size()):
					ring[index] += center
				ring.append(ring[0])
				draw_polyline(ring, ink, 3.5, true)
				draw_polyline(ring, line, 1.3, true)
			for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
				var neighbor: Vector2i = region["cell"] + direction
				for effect in _snapshot.get("effect_cells", []):
					if effect.get("cell", Vector2i(-1, -1)) == neighbor and effect.get("kind", "") == "web" and (effect.get("phase", "active") == "active") == active:
						var end: Vector2 = center + Vector2(direction) * Layout.CELL_SIZE * 0.5
						draw_line(center + Vector2(direction) * 8.6, end, ink, 3.6, true)
						draw_line(center + Vector2(direction) * 8.6, end, line, 1.35, true)
						break
			draw_circle(center, 2.0, ink, true, -1.0, true)
			draw_circle(center, 0.9, line, true, -1.0, true)
		"poison":
			if active:
				Ink.tile(self, rect, Ink.SPORES, _animations.seconds*.62 + region.cell.x*.13)
				# Filled clover clouds and a red closed frame mean lethal poison.
				for offset in [Vector2(-3, 2), Vector2(3, 2), Vector2(0, -3)]:
					draw_circle(center + offset, 4.4, INK, true, -1.0, true)
					draw_circle(center + offset, 3.8, Color(color, 0.72 + pulse * 0.1), true, -1.0, true)
				for offset in [Vector2(-2, -1), Vector2(2, -1)]:
					draw_circle(center + offset, 1.1, INK, true, -1.0, true)
				draw_line(center + Vector2(-1.6, 3), center + Vector2(1.6, 3), INK, 1.1, true)
				_draw_danger_frame(rect)
			else:
				Ink.stamp(self,center,32.,Ink.SIGHT,_animations.seconds*.64,Color(color,opacity))
				# Hollow rings/corners indicate the same cell before activation.
				draw_arc(center, 6.5, 0.0, TAU, 20, INK, 3.2, true)
				draw_arc(center, 6.5, 0.0, TAU, 20, color, 1.2, true)
				draw_line(center + Vector2(0, -3.5), center + Vector2(0, 0.8), color, 1.6, true)
				draw_circle(center + Vector2(0, 3.3), 0.9, color, true, -1.0, true)
				_draw_warning_frame(rect, pulse, color)
	AnimationArt.draw_effect(self, region, _appearance, _animations.seconds)


func _poison_apple_sprite() -> Texture2D:
	if _poison_apple_texture != null: return _poison_apple_texture
	var original := preload("res://scripts/ui/comic_ui_assets.gd").scaled_texture("collectibles/apple_red.png", roundi(Layout.CELL_SIZE))
	if original == null: return null
	var image := original.get_image()
	if image == null or image.is_empty(): return original
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var source := image.get_pixel(x, y)
			if source.a <= 0.0: continue
			var value := maxf(source.r, maxf(source.g, source.b))
			var stain := smoothstep(-0.2, 0.8, sin(x * 0.31 + y * 0.19)) * 0.4
			var pigment := Color("25321e").lerp(Color("c5ff5a"), value * (1.0 - stain))
			image.set_pixel(x, y, Color(pigment, source.a))
	_poison_apple_texture = ImageTexture.create_from_image(image)
	return _poison_apple_texture


func _draw_poison_apple(center: Vector2, diameter: float, clock: float) -> void:
	var pulse := sin(clock * 4.2)
	Ink.stamp(self, center, diameter * (0.95 + 0.08 * pulse), Ink.SPORES, clock * 0.32, Color("9bf848", 0.73))
	var texture := _poison_apple_sprite()
	if texture == null: return
	var half := Vector2.ONE * diameter * 0.5
	var at := center + Vector2(sin(clock * 2.3), pulse * 1.6)
	draw_set_transform(at, 0.09 * sin(clock * 1.9), Vector2(1.0 - pulse * 0.04, 1.0 + pulse * 0.04))
	draw_texture_rect(texture, Rect2(-half * 1.14, half * 2.28), false, Color("171126"))
	draw_texture_rect(texture, Rect2(-half, half * 2.0), false)
	# The source apple is red. An opaque green drawing over its flesh gives
	# a real green pigment, while the texture still supplies the silhouette.
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-4),Vector2(-7,-10),Vector2(1,-8),
		Vector2(8,-10),Vector2(13,-4),Vector2(12,4),Vector2(7,11),Vector2(0,12),
		Vector2(-8,9),Vector2(-12,3)]), Color("77da39"))
	draw_polyline(PackedVector2Array([Vector2(-10,0),Vector2(-5,-3),Vector2(-6,3),
		Vector2(-1,6),Vector2(2,11)]), Color("62217e"), 2.6, true)
	draw_arc(Vector2(4,-3), 6.5, -2.0, -0.3, 10, Color("ddff8a"), 1.7, true)
	# A skull mark also identifies the decoy without colour.
	draw_circle(Vector2(4, 1), 5.0, Color("2b163e"))
	draw_rect(Rect2(1,3,6,4), Color("2b163e"))
	for x in [2.0, 6.0]: draw_circle(Vector2(x,1), 1.05, Color("e2ffa4"))
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var rise := fposmod(clock * 0.67 + i / 3.0, 1.0)
		draw_circle(at + Vector2((i - 1) * 7 + sin(clock + i) * 2, -10.0 - 9.0 * rise),
			1.65 - rise * 0.55, Color("d3ff5b", (1.0 - rise) * 0.84))


func _draw_warning(rect: Rect2, pulse: float, urgency := 0.0, tint := FRIENDLY, motif := Ink.SIGHT) -> void:
	Ink.tile(self, rect.grow(-3.0 * urgency), motif, _animations.seconds * 0.46,
		Color(tint, 0.68 + urgency * 0.3))
	_draw_warning_frame(rect, pulse, tint)


func _draw_warning_frame(rect: Rect2, pulse: float, tint: Color) -> void:
	var travel := fposmod(_animations.seconds * 0.85 + rect.position.x * 0.002, 1.0)
	var frame := floori(travel * CHASE_FRAMES)
	draw_texture_rect_region(_chase_atlas, rect, Rect2(frame * 84, 0, 84, 84), Color(tint, 0.72 + pulse * 0.28))


func _draw_danger(rect: Rect2, explosion: bool, pulse: float) -> void:
	if not explosion:
		_draw_warning_tile(rect, 3)
		return
	var inner: Rect2 = rect.grow(-2.0)
	draw_rect(inner, Color(DANGER, 0.30 + pulse * 0.08))
	_draw_danger_frame(rect)
	var center: Vector2 = rect.get_center()
	var flash: Color = (_appearance["accent"] as Color).lerp(DANGER, pulse * 0.35)
	draw_set_transform(center, _animations.seconds * 0.7)
	var local := Rect2(-rect.size * 0.5, rect.size)
	Ink.tile(self, local, Ink.BLAST, _animations.seconds * 1.5, Color.WHITE.lerp(flash, .14))
	draw_set_transform(Vector2.ZERO)


func _draw_danger_frame(rect: Rect2) -> void:
	var inner: Rect2 = rect.grow(-2.0)
	draw_rect(inner, INK, false, 2.5)
	draw_rect(inner, DANGER, false, 1.0)


func _draw_corners(rect: Rect2, color: Color, length: float, width: float) -> void:
	for corner in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var position: Vector2 = rect.position + rect.size * corner
		var inward := Vector2(1.0 if corner.x == 0 else -1.0, 1.0 if corner.y == 0 else -1.0)
		draw_polyline(PackedVector2Array([position + Vector2(inward.x * length, 0),
			position, position + Vector2(0, inward.y * length)]), color, width, true)


func _draw_actor(design: String, seconds: float, state: Dictionary = {}) -> void:
	var enemy_id: String = String(_appearance.get("enemy_id", ""))
	var motion: Dictionary = state.get("_visual", _animations.sample(state, ""))
	if enemy_id in LateArt.IDS:
		LateArt.draw_actor(self, enemy_id, _appearance, seconds, _snapshot if state.is_empty() else state)
		AnimationArt.draw_actor(self, enemy_id, _appearance, seconds, state, motion)
		return
	if enemy_id in EndgameArt.IDS:
		EndgameArt.draw_actor(self, enemy_id, _appearance, seconds, _snapshot if state.is_empty() else state)
		AnimationArt.draw_actor(self, enemy_id, _appearance, seconds, state, motion)
		return
	var body: Color = _appearance["body"]
	var shade: Color = _appearance["shade"]
	var accent: Color = _appearance["accent"]
	var detail: Color = _appearance["detail"]
	var step: float = float(motion.get("gait", sin(seconds * 6.0)))
	match design:
		"electro_mine":
			_poly(_star(10.3, 6.4, 8), shade)
			_poly(_regular(6.7, 6), body)
			draw_arc(Vector2.ZERO, 4.5, 0.0, TAU, 20, accent, 1.2, true)
			_disc(Vector2.ZERO, 2.0, DANGER)
		"thorn_flower":
			for index in range(5):
				_leaf(float(index) * TAU / 5.0, 10.7, body, shade)
			_disc(Vector2.ZERO, 4.7, detail)
			_poly(_star(3.7, 1.7, 5), accent)
		"orbital_mine":
			for index in range(3):
				var arm: Vector2 = Vector2.from_angle(float(index) * TAU / 3.0 - PI * 0.5)
				_wire(arm * 4.0, arm * 9.2, accent, 2.0)
				_disc(arm * 9.2, 1.3, detail)
			_disc(Vector2.ZERO, 6.5, body)
			draw_arc(Vector2.ZERO, 4.3, 0.3, 2.8, 12, accent, 1.0, true)
			_disc(Vector2(1, 1), 1.6, DANGER)
		"pixel_mine":
			_pixel_cross(body)
			draw_rect(Rect2(-5, -5, 10, 10), shade)
			draw_rect(Rect2(-2, -2, 4, 4), DANGER)
			draw_rect(Rect2(-4, -4, 2, 2), accent)
		"lava_rock":
			_poly(_rock(), shade)
			draw_polyline(PackedVector2Array([Vector2(-7, -4), Vector2(-1, -2), Vector2(1, 3),
				Vector2(7, 7)]), detail, 2.0, true)
			draw_polyline(PackedVector2Array([Vector2(-1, -2), Vector2(3, -7)]), accent, 1.3, true)
			_disc(Vector2(-3, 4), 1.2, accent)
		"sea_urchin":
			_poly(_star(10.4, 5.4, 11), detail)
			_disc(Vector2.ZERO, 6.3, shade)
			for dot in [Vector2(-3, -2), Vector2(2, -3), Vector2(0, 3)]:
				_disc(dot, 1.2, accent)
		"crawler_bot":
			for side in [-1, 1]:
				_box(Rect2(-6, float(side) * 7.0 - 2.0, 12, 4), shade)
				for x in [-4, 0, 4]:
					draw_line(Vector2(x, side * 8.5), Vector2(x, side * 6.0), accent, 1.0)
			_box(Rect2(-7, -5, 14, 10), body)
			draw_rect(Rect2(2, -3, 3, 6), INK)
			draw_rect(Rect2(3, -2, 1.5, 4), detail)
		"leaf_beetle", "lava_beetle":
			_legs(accent, step)
			_poly(PackedVector2Array([Vector2(-7, -5), Vector2(0, -7), Vector2(6, -4),
				Vector2(7, 4), Vector2(0, 7), Vector2(-7, 5)]), body if design == "leaf_beetle" else shade)
			draw_line(Vector2(-6, 0), Vector2(5, 0), shade if design == "leaf_beetle" else detail, 1.6, true)
			if design == "leaf_beetle":
				draw_line(Vector2(-4, -3), Vector2(1, -5), accent, 1.0, true)
			else:
				draw_line(Vector2(-2, -5), Vector2(1, 0), detail, 1.4, true)
				draw_line(Vector2(-4, 4), Vector2(1, 0), accent, 1.0, true)
			_disc(Vector2(6, 0), 3.0, shade)
			_eyes(Vector2(7, 0), accent, 1.7)
		"scout_saucer":
			for angle in [0.0, 2.1, 4.2]:
				var arm := Vector2.from_angle(angle) * 8.3
				_disc(arm, 2.0, detail)
			_poly(PackedVector2Array([Vector2(-9, 0), Vector2(-3, -6), Vector2(6, -5),
				Vector2(10, 0), Vector2(6, 5), Vector2(-3, 6)]), shade)
			_disc(Vector2(1, 0), 4.5, body)
			draw_line(Vector2(3, -2), Vector2(3, 2), accent, 2.0, true)
		"pixel_beetle":
			for side in [-1, 1]:
				for x in [-5, 1, 5]:
					_box(Rect2(x - 1 + step * side * 0.6, side * 7.0 - 2, 3, 4), shade)
			_box(Rect2(-7, -5, 14, 10), body)
			draw_rect(Rect2(-5, -3, 5, 2), accent)
			draw_rect(Rect2(3, -3, 3, 2), INK)
			draw_rect(Rect2(3, 1, 3, 2), INK)
		"crab":
			for side in [-1, 1]:
				_wire(Vector2(-3, side * 4), Vector2(-7, side * 8), accent, 1.5)
				_wire(Vector2(1, side * 4), Vector2(-1, side * 9), accent, 1.5)
				_poly(PackedVector2Array([Vector2(4, side * 4), Vector2(9, side * 9),
					Vector2(10, side * 4), Vector2(7, side * 5), Vector2(9, side * 1)]), detail)
			_poly(PackedVector2Array([Vector2(-7, -4), Vector2(3, -6), Vector2(6, 0),
				Vector2(3, 6), Vector2(-7, 4)]), body)
			_eyes(Vector2(5, 0), accent, 2.4)
		"security_drone":
			_poly(PackedVector2Array([Vector2(-9, -8), Vector2(6, -4), Vector2(10, 0),
				Vector2(6, 4), Vector2(-9, 8), Vector2(-5, 0)]), body)
			_poly(PackedVector2Array([Vector2(-7, -5), Vector2(-1, -2), Vector2(-2, 2), Vector2(-7, 5)]), shade)
			_disc(Vector2(4, 0), 3.1, DANGER)
			draw_line(Vector2(-3, -6), Vector2(0, -4), accent, 1.0, true)
		"jaguar":
			_poly(PackedVector2Array([Vector2(-7, -8), Vector2(-1, -6), Vector2(4, -9),
				Vector2(7, -4), Vector2(10, 0), Vector2(7, 4), Vector2(4, 9),
				Vector2(-1, 6), Vector2(-7, 8), Vector2(-6, 0)]), body)
			_disc(Vector2(5, 0), 4.0, accent)
			_eyes(Vector2(3, 0), INK, 3.3)
			for dot in [Vector2(-3, -4), Vector2(-4, 3), Vector2(-1, 1)]:
				draw_circle(dot, 1.3, shade, true, -1.0, true)
			draw_line(Vector2(8, -1), Vector2(8, 1), INK, 1.4, true)
		"tentacle_alien":
			for side in [-1, 1]:
				_wire(Vector2(-2, side * 3), Vector2(-7, side * (7.0 + step)), body, 2.3)
				_wire(Vector2(-7, side * (7.0 + step)), Vector2(-10, side * 5), accent, 1.4)
			_poly(PackedVector2Array([Vector2(-5, -4), Vector2(1, -8), Vector2(7, -5),
				Vector2(10, 0), Vector2(7, 5), Vector2(1, 8), Vector2(-5, 4)]), body)
			_eyes(Vector2(4, 0), INK, 3.2)
			draw_line(Vector2(7, -1), Vector2(7, 1), accent, 1.0, true)
		"pixel_monster":
			_poly(PackedVector2Array([Vector2(-8, -7), Vector2(-2, -7), Vector2(-2, -9),
				Vector2(5, -9), Vector2(5, -5), Vector2(9, -5), Vector2(9, 5),
				Vector2(5, 5), Vector2(5, 9), Vector2(-2, 9), Vector2(-2, 7), Vector2(-8, 7)]), body)
			draw_rect(Rect2(2, -5, 4, 3), INK)
			draw_rect(Rect2(2, 2, 4, 3), INK)
			draw_rect(Rect2(7, -3, 2, 6), shade)
			draw_rect(Rect2(7, -2, 2, 2), RIM)
		"fire_spirit":
			_poly(PackedVector2Array([Vector2(-10, 4), Vector2(-6, -1), Vector2(-7, -8),
				Vector2(-1, -5), Vector2(3, -10), Vector2(5, -5), Vector2(10, -1),
				Vector2(8, 5), Vector2(3, 9), Vector2(0, 6), Vector2(-5, 9)]), detail)
			_poly(PackedVector2Array([Vector2(-3, 4), Vector2(-1, -2), Vector2(3, -5),
				Vector2(7, 0), Vector2(5, 5)]), accent)
			_eyes(Vector2(3, 0), INK, 2.5)
		"predator_fish":
			_fish(body, shade, accent, false)
			_poly(PackedVector2Array([Vector2(-2, -5), Vector2(1, -10), Vector2(4, -5)]), detail)
			draw_line(Vector2(7, 2), Vector2(10, 2), INK, 1.3, true)
			_poly(PackedVector2Array([Vector2(7, 2), Vector2(8, 4), Vector2(9, 2)]), RIM, false)
		"energy_bomb":
			_box(Rect2(-9, -4, 18, 8), shade)
			_box(Rect2(-4, -9, 8, 18), body)
			draw_circle(Vector2.ZERO, 7.6, accent, false, 1.5, true)
			_disc(Vector2.ZERO, 5.2, shade)
		"seed_bomb":
			for angle in [0.5, 2.6, 4.4]:
				_leaf(angle, 10.0, shade, body)
			_poly(PackedVector2Array([Vector2(-7, -3), Vector2(-4, -8), Vector2(3, -8),
				Vector2(7, -2), Vector2(5, 6), Vector2(0, 9), Vector2(-6, 5)]), detail)
			draw_arc(Vector2.ZERO, 5.3, 0.1, PI * 0.9, 10, accent, 1.0, true)
		"plasma_charge":
			for index in range(3):
				_disc(Vector2.from_angle(float(index) * TAU / 3.0) * 6.8, 3.0, detail)
			_disc(Vector2.ZERO, 7.0, body)
			draw_arc(Vector2.ZERO, 9.1, seconds * 0.4, seconds * 0.4 + PI * 1.4, 24, accent, 1.0, true)
		"pixel_bomb":
			_pixel_cross(shade, 8.0)
			draw_rect(Rect2(-5, -5, 10, 10), body)
			draw_rect(Rect2(-1, -10, 4, 3), accent)
			draw_rect(Rect2(3, -10, 3, 2), detail)
		"volcano":
			_poly(PackedVector2Array([Vector2(-10, 9), Vector2(-6, 0), Vector2(-4, -7),
				Vector2(3, -7), Vector2(6, 0), Vector2(10, 9)]), shade)
			_poly(PackedVector2Array([Vector2(-4, -6), Vector2(-1, -8), Vector2(4, -6),
				Vector2(1, -3)]), detail)
			draw_polyline(PackedVector2Array([Vector2(0, -4), Vector2(-2, 1), Vector2(2, 6)]), accent, 2.0, true)
		"naval_mine":
			for index in range(4):
				var arm := Vector2.from_angle(float(index) * PI * 0.5 + PI * 0.25)
				_wire(arm * 4.0, arm * 9.1, detail, 2.2)
			_disc(Vector2.ZERO, 7.0, body)
			draw_arc(Vector2.ZERO, 5.1, 3.5, 5.6, 10, accent, 1.1, true)
		"collector_bot":
			_box(Rect2(-7, -6, 14, 12), body)
			_box(Rect2(-9, -2, 4, 7), shade)
			_wire(Vector2(-2, -6), Vector2(-2, -9), accent, 1.0)
			_disc(Vector2(-2, -9), 1.2, detail)
			draw_rect(Rect2(0, -4, 5, 8), INK)
			draw_rect(Rect2(2, -2, 2, 4), accent)
		"monkey":
			draw_arc(Vector2(-5, 5), 4.0, 0.0, PI * 1.5, 12, INK, 3.8, true)
			draw_arc(Vector2(-5, 5), 4.0, 0.0, PI * 1.5, 12, body, 1.8, true)
			_disc(Vector2(0, -6), 3.5, shade)
			_disc(Vector2(0, 6), 3.5, shade)
			_disc(Vector2(2, 0), 6.8, body)
			_disc(Vector2(5, 0), 4.0, accent)
			_eyes(Vector2(4, 0), INK, 2.3)
		"collector_alien":
			for side in [-1, 1]:
				_wire(Vector2(-2, side * 3), Vector2(-6, side * 8), body, 1.4)
				_disc(Vector2(-6, side * 8), 1.4, detail)
			_poly(PackedVector2Array([Vector2(-6, -4), Vector2(2, -7), Vector2(9, -3),
				Vector2(9, 3), Vector2(2, 7), Vector2(-6, 4)]), body)
			_disc(Vector2(4, 0), 3.2, accent)
			_disc(Vector2(5, 0), 1.3, INK)
		"pixel_thief":
			_box(Rect2(-7, -6, 14, 12), body)
			draw_rect(Rect2(0, -5, 6, 10), shade)
			draw_rect(Rect2(3, -3, 3, 2), RIM)
			draw_rect(Rect2(3, 1, 3, 2), RIM)
			_box(Rect2(-8, -9, 13, 3), detail)
			draw_rect(Rect2(-7, 4, 4, 5), accent)
		"fire_imp":
			_poly(PackedVector2Array([Vector2(-7, -9), Vector2(-1, -6), Vector2(5, -10),
				Vector2(6, -4), Vector2(9, 0), Vector2(6, 6), Vector2(-3, 7), Vector2(-7, 2)]), body)
			_poly(PackedVector2Array([Vector2(-6, 4), Vector2(-10, 8), Vector2(-9, 1)]), detail)
			_eyes(Vector2(3, 0), accent, 2.5)
			draw_line(Vector2(6, 3), Vector2(3, 4), INK, 1.0, true)
		"collector_fish":
			_fish(body, shade, accent, true)
			for x in [-2, 1]:
				draw_line(Vector2(x - 2, -4), Vector2(x, 4), detail, 1.5, true)
		"ice_drone", "frost_wisp", "cosmic_ice", "pixel_ice", "ash_wisp", "cold_jelly":
			_draw_frost_actor(design, body, shade, accent, detail, step)
		"laser_turret", "plant_cannon", "orbital_cannon", "pixel_turret", "lava_cannon", "water_cannon":
			_draw_cannon_actor(design, body, shade, accent, detail)
		"hologram", "forest_wisp", "phase_alien", "pixel_phantom", "phase_flame", "abyss_wisp":
			_draw_teleport_actor(design, body, shade, accent, detail, step)
		"robot_spider", "jungle_spider", "orbital_spider", "pixel_spider", "lava_spider", "web_crab":
			_draw_spider_actor(design, body, shade, accent, detail, step)
		"chemical_reactor", "poison_mushroom", "gas_entity", "pixel_mushroom", "sulfur_vent", "toxic_anemone":
			_draw_poison_actor(design, body, shade, accent, detail, step)
		_:
			_draw_themed_core(body, shade, accent, detail)
	AnimationArt.draw_actor(self, enemy_id, _appearance, seconds, state, motion)


func _draw_long_chaser(design: String, seconds: float) -> void:
	## New lengthwise anatomy at native 106×50 scale. Head always faces +X;
	## the enclosing actor transform rotates the whole body to its real heading.
	var body: Color = _appearance["body"]
	var shade: Color = _appearance["shade"]
	var accent: Color = _appearance["accent"]
	var detail: Color = _appearance["detail"]
	var step: float = sin(seconds * 6.0)
	match design:
		"security_drone":
			# Rear thruster, three armoured bays and a forward sensor cockpit.
			_poly(PackedVector2Array([Vector2(-51, -10), Vector2(-34, -7), Vector2(-34, 7), Vector2(-51, 10), Vector2(-46, 0)]), detail)
			_box(Rect2(-36, -15, 61, 30), shade)
			for x in [-31, -12, 7]:
				_box(Rect2(x, -12, 16, 24), body)
				draw_line(Vector2(x + 3, -8), Vector2(x + 12, -8), accent, 1.4, true)
			for side in [-1, 1]:
				_poly(PackedVector2Array([Vector2(-29, side * 15), Vector2(-20, side * 22), Vector2(18, side * 19), Vector2(27, side * 12)]), shade)
			_poly(PackedVector2Array([Vector2(22, -16), Vector2(39, -13), Vector2(50, -5), Vector2(50, 5), Vector2(39, 13), Vector2(22, 16)]), body)
			_box(Rect2(33, -9, 11, 18), INK)
			draw_line(Vector2(40, -6), Vector2(40, 6), DANGER, 3.0, true)
		"jaguar":
			# A low hunting body, articulated paws, curled tail and broad muzzle.
			draw_polyline(PackedVector2Array([Vector2(-29, 3), Vector2(-40, 6), Vector2(-49, 0), Vector2(-46, -8)]), INK, 5.8, true)
			draw_polyline(PackedVector2Array([Vector2(-29, 3), Vector2(-40, 6), Vector2(-49, 0), Vector2(-46, -8)]), body, 3.8, true)
			for side in [-1, 1]:
				for x in [-22, 12]:
					_poly(PackedVector2Array([Vector2(x - 6, side * 8), Vector2(x - 4 + step, side * 20), Vector2(x + 5 + step, side * 21), Vector2(x + 8, side * 9)]), shade)
			_poly(PackedVector2Array([Vector2(-34, -7), Vector2(-21, -13), Vector2(12, -13), Vector2(32, -9), Vector2(35, 8), Vector2(12, 13), Vector2(-21, 13), Vector2(-34, 7)]), body)
			for x in [-24, -8, 8]:
				for side in [-1, 1]:
					draw_circle(Vector2(x, side * 7), 2.6, shade, true, -1.0, true)
			_poly(PackedVector2Array([Vector2(23, -9), Vector2(25, -19), Vector2(34, -13), Vector2(41, -12), Vector2(48, -6), Vector2(48, 6), Vector2(41, 12), Vector2(34, 13), Vector2(25, 19), Vector2(23, 9)]), body)
			_disc(Vector2(41, 0), 7.0, accent)
			_eyes(Vector2(35, 0), INK, 7.0)
			draw_line(Vector2(46, -2), Vector2(46, 2), INK, 2.2, true)
		"tentacle_alien":
			for side in [-1, 1]:
				for x in [-33, -12, 9]:
					_wire(Vector2(x, side * 6), Vector2(x - 7, side * (17 + step)), body, 3.0)
					_wire(Vector2(x - 7, side * (17 + step)), Vector2(x - 16, side * 20), detail, 1.5)
			for index in range(3):
				_disc(Vector2(-29 + index * 19, 0), 11.0 + index * 1.5, shade if index % 2 == 0 else body)
			_poly(PackedVector2Array([Vector2(12, -10), Vector2(28, -17), Vector2(42, -13), Vector2(50, 0), Vector2(42, 13), Vector2(28, 17), Vector2(12, 10)]), body)
			_eyes(Vector2(35, 0), INK, 7.0)
			_disc(Vector2(39, -7), 1.6, accent)
			_disc(Vector2(39, 7), 1.6, accent)
			draw_line(Vector2(44, -3), Vector2(44, 3), detail, 1.5, true)
		"pixel_monster":
			_box(Rect2(-48, -6, 19, 12), shade)
			_box(Rect2(-36, -13, 65, 26), body)
			for x in [-28, -8, 12]:
				draw_rect(Rect2(x, -9, 12, 4), accent)
				for side in [-1, 1]:
					_box(Rect2(x - step, side * 17.0 - 3, 10, 6), shade)
			_box(Rect2(24, -19, 25, 38), body)
			draw_rect(Rect2(31, -13, 10, 7), INK)
			draw_rect(Rect2(31, 6, 10, 7), INK)
			draw_rect(Rect2(43, -8, 6, 16), shade)
			for y in [-7, 3]:
				draw_rect(Rect2(44, y, 5, 4), RIM)
		"fire_spirit":
			_poly(PackedVector2Array([Vector2(-46, -8), Vector2(-32, -7), Vector2(-39, -19), Vector2(-15, -12), Vector2(-8, -22), Vector2(7, -14), Vector2(21, -20), Vector2(37, -13), Vector2(49, -4), Vector2(49, 5), Vector2(34, 15), Vector2(20, 20), Vector2(8, 14), Vector2(-9, 22), Vector2(-18, 13), Vector2(-40, 18), Vector2(-33, 7), Vector2(-45, 9), Vector2(-40, 0)]), detail)
			_poly(PackedVector2Array([Vector2(-34, 0), Vector2(-16, -5), Vector2(-22, -10), Vector2(4, -6), Vector2(22, -11), Vector2(42, -4), Vector2(44, 5), Vector2(26, 12), Vector2(6, 8), Vector2(-11, 10)]), body)
			_poly(PackedVector2Array([Vector2(-18, 0), Vector2(8, -3), Vector2(30, -7), Vector2(39, 0), Vector2(25, 8), Vector2(7, 4)]), accent)
			_eyes(Vector2(35, 0), INK, 7.0)
		"predator_fish":
			_poly(PackedVector2Array([Vector2(-49, -18), Vector2(-28, -7), Vector2(-28, 7), Vector2(-49, 18), Vector2(-45, 0)]), detail)
			_poly(PackedVector2Array([Vector2(-11, -9), Vector2(1, -23), Vector2(19, -10)]), shade)
			_poly(PackedVector2Array([Vector2(-8, 9), Vector2(10, 21), Vector2(20, 10)]), detail)
			_poly(PackedVector2Array([Vector2(-33, -5), Vector2(-17, -13), Vector2(12, -15), Vector2(36, -11), Vector2(50, -3), Vector2(49, 6), Vector2(34, 13), Vector2(9, 15), Vector2(-17, 12), Vector2(-33, 5)]), body)
			for x in [-13, -1, 11]:
				draw_arc(Vector2(x, 0), 7.0, -1.0, 1.0, 10, shade, 1.7, true)
			_disc(Vector2(35, -5), 3.0, INK)
			draw_line(Vector2(38, 5), Vector2(49, 4), INK, 1.8, true)
			for x in [40, 45]:
				_poly(PackedVector2Array([Vector2(x, 5), Vector2(x + 2, 9), Vector2(x + 4, 5)]), RIM, false)


func _draw_frost_actor(design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	var ice: Color = body.lerp(Color("bcecf6"), 0.62)
	match design:
		"ice_drone":
			for side in [-1, 1]:
				_box(Rect2(-5, side * 8.0 - 1.5, 10, 3), shade)
				_disc(Vector2(-4, side * 8.0), 1.4, accent)
			_poly(PackedVector2Array([Vector2(-8, -4), Vector2(0, -7), Vector2(8, -4),
				Vector2(9, 3), Vector2(0, 7), Vector2(-8, 4)]), ice)
			_box(Rect2(2, -3, 4, 6), shade)
			_eyes(Vector2(4, 0), Color("d4f7ff"), 1.7)
		"frost_wisp":
			_leaf(-1.5, 10.5, ice, accent)
			_leaf(1.6, 10.5, ice, accent)
			_poly(PackedVector2Array([Vector2(-8, 7), Vector2(-5, -5), Vector2(2, -8),
				Vector2(8, -3), Vector2(7, 6), Vector2(2, 4), Vector2(-2, 9)]), ice)
			_eyes(Vector2(3, 0), shade, 2.6)
		"cosmic_ice":
			draw_arc(Vector2.ZERO, 10.3, -0.7, 3.5, 20, INK, 3.1, true)
			draw_arc(Vector2.ZERO, 10.3, -0.7, 3.5, 20, detail, 1.2, true)
			_poly(PackedVector2Array([Vector2(-8, 3), Vector2(-5, -5), Vector2(1, -9),
				Vector2(7, -5), Vector2(8, 4), Vector2(3, 8), Vector2(-2, 5), Vector2(-5, 9)]), ice)
			_disc(Vector2(3, -1), 2.1, shade)
			_disc(Vector2(9, -5), 1.1, accent)
		"pixel_ice":
			_pixel_ghost(ice, shade)
			draw_rect(Rect2(-5, -9, 3, 2), accent)
			draw_rect(Rect2(-6, 3, 3, 3), detail)
		"ash_wisp":
			ice = Color("c4cbd2")
			_poly(PackedVector2Array([Vector2(-9, 6), Vector2(-6, -2), Vector2(-3, -8),
				Vector2(0, -5), Vector2(5, -10), Vector2(7, -3), Vector2(9, 3),
				Vector2(4, 7), Vector2(0, 5), Vector2(-4, 9)]), ice)
			_poly(PackedVector2Array([Vector2(-4, 5), Vector2(-1, -1), Vector2(3, -5),
				Vector2(5, 3), Vector2(1, 7)]), shade)
			_eyes(Vector2(3, 0), Color("9de9f8"), 2.5)
		"cold_jelly":
			for index in range(4):
				var x: float = -5.4 + float(index) * 3.6
				_wire(Vector2(x, 2), Vector2(x + step * 1.1, 9.0 - float(index % 2)), ice, 1.5)
			_poly(PackedVector2Array([Vector2(-9, 2), Vector2(-8, -4), Vector2(-4, -8),
				Vector2(3, -9), Vector2(8, -5), Vector2(9, 2)]), ice)
			draw_arc(Vector2(0, -1), 5.0, PI, TAU, 12, accent, 1.3, true)
			_eyes(Vector2(2, -2), shade, 2.8)
	# All six variants share an ice crystal, separate from the world's palette.
	_draw_snowflake(Vector2(-2, 0), Color("e0f8fc"), 3.1)


func _draw_cannon_actor(design: String, body: Color, shade: Color, accent: Color, detail: Color) -> void:
	match design:
		"laser_turret":
			_box(Rect2(-8, -8, 13, 16), shade)
			_box(Rect2(-6, -6, 11, 12), body)
			_box(Rect2(0, -3, 10, 6), shade)
			draw_rect(Rect2(7, -2, 3, 4), detail)
			for y in [-5, 5]:
				draw_line(Vector2(-5, y), Vector2(-1, y), accent, 1.2, true)
		"plant_cannon":
			for angle in [-2.6, -1.2, 1.2, 2.6]:
				_leaf(angle, 10.3, shade, accent)
			_disc(Vector2(-2, 0), 6.8, body)
			_poly(PackedVector2Array([Vector2(-1, -4), Vector2(8, -5), Vector2(10, -2),
				Vector2(10, 2), Vector2(8, 5), Vector2(-1, 4)]), body)
			_disc(Vector2(8, 0), 2.8, shade)
			_disc(Vector2(8, 0), 1.3, detail)
		"orbital_cannon":
			_poly(_regular(9.0, 6), shade)
			_disc(Vector2(-2, 0), 5.4, body)
			for side in [-1, 1]:
				_box(Rect2(0, side * 4.5 - 1.5, 10, 3), body)
				_disc(Vector2(9, side * 4.5), 1.2, detail)
			draw_arc(Vector2(-2, 0), 7.0, 1.5, 4.8, 16, accent, 1.1, true)
		"pixel_turret":
			_box(Rect2(-8, -8, 12, 16), shade)
			_box(Rect2(-6, -5, 11, 10), body)
			_box(Rect2(1, -3, 9, 6), detail)
			draw_rect(Rect2(8, -2, 2, 4), INK)
			draw_rect(Rect2(-5, -4, 3, 3), accent)
		"lava_cannon":
			_poly(PackedVector2Array([Vector2(-10, 5), Vector2(-7, -6), Vector2(-2, -9),
				Vector2(5, -7), Vector2(7, 5), Vector2(2, 9), Vector2(-6, 8)]), shade)
			_poly(PackedVector2Array([Vector2(-1, -4), Vector2(9, -4), Vector2(10, 3),
				Vector2(0, 5)]), body)
			draw_line(Vector2(-5, -5), Vector2(-3, 1), detail, 2.0, true)
			draw_line(Vector2(-3, 1), Vector2(-6, 5), accent, 1.2, true)
			_disc(Vector2(8, 0), 2.3, detail)
		"water_cannon":
			_poly(PackedVector2Array([Vector2(-10, 0), Vector2(-7, -8), Vector2(0, -9),
				Vector2(5, -5), Vector2(5, 5), Vector2(0, 9), Vector2(-7, 8)]), body)
			for y in [-5, 0, 5]:
				draw_line(Vector2(-7, y), Vector2(0, 0), accent, 1.0, true)
			_box(Rect2(1, -3, 9, 6), shade)
			_disc(Vector2(8, 0), 3.3, detail)
			_disc(Vector2(8, 0), 1.7, accent)


func _draw_teleport_actor(design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	match design:
		"hologram":
			_poly(PackedVector2Array([Vector2(-7, 5), Vector2(-7, -5), Vector2(-3, -9),
				Vector2(4, -9), Vector2(8, -4), Vector2(7, 6), Vector2(3, 4), Vector2(0, 8), Vector2(-3, 5)]), body)
			for y in [-4, 0, 4]:
				draw_line(Vector2(-5, y), Vector2(5, y), accent, 0.9, true)
			_box(Rect2(-8, 9, 16, 2), shade)
			_eyes(Vector2(3, -2), INK, 2.6)
		"forest_wisp":
			_leaf(-2.0, 10.0, shade, accent)
			_leaf(-0.8, 10.0, shade, accent)
			_poly(PackedVector2Array([Vector2(-8, 6), Vector2(-6, -5), Vector2(0, -8),
				Vector2(7, -4), Vector2(8, 6), Vector2(2, 4), Vector2(-1, 9)]), body)
			_disc(Vector2(-2, -1), 2.5, accent)
			_eyes(Vector2(4, 0), INK, 2.7)
		"phase_alien":
			for side in [-1, 1]:
				_wire(Vector2(-2, side * 5), Vector2(-7, side * 9), detail, 1.3)
				_disc(Vector2(-7, side * 9), 1.2, accent)
			_poly(PackedVector2Array([Vector2(-7, -5), Vector2(0, -8), Vector2(7, -5),
				Vector2(9, 0), Vector2(5, 6), Vector2(0, 9), Vector2(-6, 5)]), body)
			_eyes(Vector2(3, 0), INK, 3.0)
			_eyes(Vector2(3, 0), accent, 3.0)
		"pixel_phantom":
			_pixel_ghost(body, INK)
			draw_rect(Rect2(-6, 7, 3, 3), detail)
			draw_rect(Rect2(5, -8, 3, 3), accent)
		"phase_flame":
			_poly(PackedVector2Array([Vector2(-9, 5), Vector2(-6, -1), Vector2(-7, -7),
				Vector2(-2, -4), Vector2(2, -10), Vector2(5, -4), Vector2(8, -6),
				Vector2(8, 3), Vector2(3, 8), Vector2(-2, 6), Vector2(-6, 9)]), detail)
			_poly(PackedVector2Array([Vector2(-4, 4), Vector2(-2, -2), Vector2(3, -5),
				Vector2(5, 2), Vector2(1, 7)]), accent)
			_eyes(Vector2(3, 0), INK, 2.8)
		"abyss_wisp":
			for side in [-1, 1]:
				_wire(Vector2(-3, side * 4), Vector2(-9, side * (7.0 + step)), detail, 1.4)
				_disc(Vector2(-9, side * (7.0 + step)), 1.2, accent)
			_poly(PackedVector2Array([Vector2(-7, 0), Vector2(-4, -7), Vector2(3, -8),
				Vector2(8, -3), Vector2(9, 2), Vector2(4, 7), Vector2(-3, 6)]), body)
			_disc(Vector2(2, -1), 3.5, shade)
			_disc(Vector2(3, -1), 1.8, accent)
	# Broken orbital arcs make this family recognizable across worlds.
	for offset in [0.0, PI]:
		draw_arc(Vector2.ZERO, 11.3, offset + 0.2, offset + 1.2, 10, INK, 3.0, true)
		draw_arc(Vector2.ZERO, 11.3, offset + 0.2, offset + 1.2, 10, detail, 1.2, true)


func _draw_spider_actor(design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	# Authored for a 2x2 footprint: articulated legs, separate abdomen/head,
	# world-specific carapace details and fangs. Only uniform fitting is used.
	for side in [-1, 1]:
		for index in range(4):
			var x: float = -10.0 + float(index) * 6.5
			var swing: float = step * (1.2 if index % 2 == 0 else -1.2)
			var knee := Vector2(x - 3.0, float(side) * (13.0 + swing))
			var foot := Vector2(x - 6.0 + swing, float(side) * 22.0)
			if design == "pixel_spider":
				# Orthogonal stepped legs belong to the pixel world.
				_wire(Vector2(x, side * 6.0), Vector2(x, side * 13.0), body, 2.4)
				_wire(Vector2(x, side * 13.0), Vector2(foot.x, side * 13.0), accent, 2.4)
				_wire(Vector2(foot.x, side * 13.0), foot, accent, 2.4)
			else:
				_wire(Vector2(x, side * 5.0), knee, shade if design == "lava_spider" else body, 2.7)
				_wire(knee, foot, detail if design == "robot_spider" else accent, 1.9)
			if design == "robot_spider" or design == "orbital_spider":
				_disc(knee, 1.9, detail)
	match design:
		"robot_spider":
			_box(Rect2(-15, -10, 21, 20), shade)
			_box(Rect2(-12, -8, 18, 16), body)
			_box(Rect2(-9, -4, 10, 8), shade)
			for x in [-7, -3]:
				draw_line(Vector2(x, -3), Vector2(x, 3), accent, 1.4, true)
			_disc(Vector2(12, 0), 6.8, shade)
			_eyes(Vector2(14, 0), detail, 3.0)
			for y in [-7, 7]:
				_disc(Vector2(-10, y), 1.1, detail)
		"jungle_spider":
			_disc(Vector2(-5, 0), 12.0, body)
			_poly(PackedVector2Array([Vector2(-13, 0), Vector2(-5, -7), Vector2(4, 0), Vector2(-5, 7)]), detail)
			_wire(Vector2(-11, 0), Vector2(1, 0), shade, 1.0)
			for side in [-1, 1]:
				_wire(Vector2(-4, 0), Vector2(-7, side * 4.0), shade, 0.8)
			_disc(Vector2(12, 0), 6.5, shade)
			_eyes(Vector2(14, 0), accent, 3.1)
			_disc(Vector2(9, -4), 1.0, detail)
			_disc(Vector2(9, 4), 1.0, detail)
		"orbital_spider":
			_poly(PackedVector2Array([Vector2(-17, 0), Vector2(-11, -10), Vector2(1, -10), Vector2(7, 0), Vector2(1, 10), Vector2(-11, 10)]), shade)
			draw_arc(Vector2(-5, 0), 7.7, 0.0, TAU, 28, detail, 1.8, true)
			_disc(Vector2(-5, 0), 4.3, body)
			_poly(PackedVector2Array([Vector2(-5, -3), Vector2(-2, 0), Vector2(-5, 3), Vector2(-8, 0)]), accent)
			_disc(Vector2(13, 0), 6.2, body)
			_disc(Vector2(15, 0), 3.0, accent)
			_disc(Vector2(16, -1), 1.0, detail)
		"pixel_spider":
			_box(Rect2(-16, -10, 22, 20), shade)
			_box(Rect2(-12, -8, 17, 16), body)
			draw_rect(Rect2(-10, -5, 4, 4), detail)
			draw_rect(Rect2(-4, 1, 4, 4), accent)
			_box(Rect2(6, -6, 12, 12), detail)
			draw_rect(Rect2(12, -4, 4, 3), INK)
			draw_rect(Rect2(12, 1, 4, 3), INK)
		"lava_spider":
			_poly(PackedVector2Array([Vector2(-17, 0), Vector2(-12, -11), Vector2(-1, -10),
				Vector2(7, 0), Vector2(-1, 10), Vector2(-12, 11)]), shade)
			_wire(Vector2(-12, -6), Vector2(-5, 0), detail, 2.0)
			_wire(Vector2(-5, 0), Vector2(-10, 8), detail, 2.0)
			_wire(Vector2(-5, 0), Vector2(3, -3), accent, 1.4)
			_poly(PackedVector2Array([Vector2(7, -6), Vector2(15, -7), Vector2(20, 0), Vector2(15, 7), Vector2(7, 6)]), body)
			_eyes(Vector2(15, 0), accent, 3.0)
		"web_crab":
			_poly(PackedVector2Array([Vector2(-15, -7), Vector2(-5, -11), Vector2(10, -8),
				Vector2(15, 0), Vector2(10, 8), Vector2(-5, 11), Vector2(-15, 7)]), body)
			_poly(PackedVector2Array([Vector2(-9, 0), Vector2(-3, -6), Vector2(5, 0), Vector2(-3, 6)]), shade)
			draw_arc(Vector2(-3, 0), 3.5, -1.8, 1.8, 12, detail, 1.2, true)
			for side in [-1, 1]:
				_wire(Vector2(9, side * 5.0), Vector2(16, side * 11.0), detail, 2.5)
				_poly(PackedVector2Array([Vector2(14, side * 10), Vector2(20, side * 17),
					Vector2(23, side * 8), Vector2(19, side * 10)]), detail)
			_eyes(Vector2(12, 0), accent, 3.0)
	if design != "web_crab":
		for side in [-1, 1]:
			_wire(Vector2(17, side * 3.0), Vector2(21, side * 5.0), detail, 1.5)
			_wire(Vector2(21, side * 5.0), Vector2(21, side * 1.5), detail, 1.5)


func _draw_poison_actor(design: String, body: Color, shade: Color, accent: Color, detail: Color, step: float) -> void:
	var toxin: Color = _effect_color("poison")
	match design:
		"chemical_reactor":
			_box(Rect2(-8, -6, 16, 14), shade)
			_box(Rect2(-6, -4, 12, 10), body)
			for x in [-5, 4]:
				_box(Rect2(x - 1, -10, 3, 6), shade)
			_disc(Vector2(0, 0), 3.5, toxin)
			draw_line(Vector2(-7, 8), Vector2(7, 8), accent, 1.6, true)
		"poison_mushroom":
			_poly(PackedVector2Array([Vector2(-3, -1), Vector2(3, -1), Vector2(4, 9), Vector2(-4, 9)]), accent)
			_poly(PackedVector2Array([Vector2(-10, 0), Vector2(-8, -5), Vector2(-3, -9),
				Vector2(4, -9), Vector2(9, -5), Vector2(10, 0)]), body)
			for dot in [Vector2(-4, -4), Vector2(2, -6), Vector2(6, -2)]:
				_disc(dot, 1.4, detail)
			draw_line(Vector2(-2, 3), Vector2(2, 3), shade, 1.0, true)
		"gas_entity":
			for offset in [Vector2(-6, -2), Vector2(0, -6), Vector2(6, -1), Vector2(3, 5), Vector2(-4, 5)]:
				_disc(offset + Vector2(0, step * 0.4), 4.3, body)
			_disc(Vector2.ZERO, 5.4, toxin)
			_eyes(Vector2(2, 0), shade, 2.5)
		"pixel_mushroom":
			_box(Rect2(-3, -1, 6, 10), accent)
			_poly(PackedVector2Array([Vector2(-10, 0), Vector2(-10, -5), Vector2(-6, -5),
				Vector2(-6, -9), Vector2(6, -9), Vector2(6, -5), Vector2(10, -5), Vector2(10, 0)]), body)
			draw_rect(Rect2(-5, -7, 3, 3), detail)
			draw_rect(Rect2(3, -5, 3, 3), toxin)
			draw_rect(Rect2(-2, 3, 1, 2), shade)
			draw_rect(Rect2(1, 3, 1, 2), shade)
		"sulfur_vent":
			_poly(PackedVector2Array([Vector2(-10, 8), Vector2(-7, 0), Vector2(-4, -5),
				Vector2(3, -5), Vector2(7, 1), Vector2(10, 8)]), shade)
			_poly(PackedVector2Array([Vector2(-5, -2), Vector2(0, -5), Vector2(5, -2), Vector2(0, 1)]), toxin)
			_disc(Vector2(-2, -7), 2.5, toxin)
			_disc(Vector2(3, -9), 1.6, accent)
			draw_line(Vector2(-4, 3), Vector2(-6, 7), detail, 1.6, true)
		"toxic_anemone":
			for index in range(7):
				var angle: float = PI + float(index) * PI / 6.0
				var end: Vector2 = Vector2.from_angle(angle) * 9.5 + Vector2(step * 0.5, -1)
				_wire(Vector2(0, 5), end, detail, 1.9)
				_disc(end, 1.2, toxin)
			_poly(PackedVector2Array([Vector2(-8, 8), Vector2(-5, 2), Vector2(4, 2), Vector2(8, 8)]), body)
			_disc(Vector2(0, 4), 3.4, toxin)


func _pixel_ghost(body: Color, eye: Color) -> void:
	_poly(PackedVector2Array([Vector2(-8, 7), Vector2(-8, -5), Vector2(-5, -5),
		Vector2(-5, -9), Vector2(5, -9), Vector2(5, -5), Vector2(8, -5),
		Vector2(8, 8), Vector2(4, 8), Vector2(4, 5), Vector2(0, 5),
		Vector2(0, 9), Vector2(-4, 9), Vector2(-4, 7)]), body)
	draw_rect(Rect2(-4, -4, 3, 4), eye)
	draw_rect(Rect2(3, -4, 3, 4), eye)


func _draw_snowflake(center: Vector2, color: Color, radius: float) -> void:
	for index in range(3):
		var along := Vector2.from_angle(float(index) * PI / 3.0) * radius
		draw_line(center - along, center + along, INK, 2.8, true)
		draw_line(center - along, center + along, color, 1.0, true)


func _draw_themed_core(body: Color, shade: Color, accent: Color, detail: Color) -> void:
	# A newly registered mechanic without custom art remains world-themed.
	match String(_appearance["motif"]):
		"leaf":
			_leaf(0.6, 10.0, body, shade)
			_leaf(3.7, 10.0, body, shade)
		"pixel":
			_pixel_cross(body, 8.0)
		"magma":
			_poly(_rock(), shade)
			draw_line(Vector2(-5, -5), Vector2(4, 5), detail, 2.0, true)
		"marine":
			_poly(_star(9.0, 5.0, 5), detail)
		"orbital":
			draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 24, accent, 1.2, true)
		_:
			_box(Rect2(-8, -7, 16, 14), shade)
	_disc(Vector2.ZERO, 5.0, body)
	_disc(Vector2(2, -1), 1.8, accent)


func _fish(body: Color, shade: Color, accent: Color, friendly: bool) -> void:
	_poly(PackedVector2Array([Vector2(-4, 0), Vector2(-10, -6), Vector2(-9, 0), Vector2(-10, 6)]), shade)
	_poly(PackedVector2Array([Vector2(-7, 0), Vector2(-2, -6), Vector2(5, -5),
		Vector2(10, 0), Vector2(5, 6), Vector2(-2, 6)]), body)
	_disc(Vector2(5, -1.5), 2.1 if friendly else 1.6, accent)
	draw_circle(Vector2(5.7, -1.5), 0.8, INK, true, -1.0, true)


func _legs(color: Color, step: float) -> void:
	for side in [-1, 1]:
		for x in [-5, 0, 4]:
			var foot := Vector2(float(x) - 2.0 + step * 0.5, float(side) * 9.0)
			_wire(Vector2(x, side * 4), foot, color, 1.3)


func _eyes(center: Vector2, color: Color, separation: float) -> void:
	for side in [-1, 1]:
		draw_circle(center + Vector2(0, float(side) * separation), 1.25, color, true, -1.0, true)


func _leaf(angle: float, radius: float, fill: Color, vein: Color) -> void:
	var along := Vector2.from_angle(angle)
	var side := Vector2(-along.y, along.x)
	_poly(PackedVector2Array([along * 1.0, along * 4.5 + side * 3.0,
		along * radius, along * 4.5 - side * 3.0]), fill)
	draw_line(along * 2.0, along * (radius - 1.5), vein, 1.0, true)


func _wire(start: Vector2, end: Vector2, color: Color, width: float) -> void:
	draw_line(start, end, INK, width + 1.7, true)
	draw_line(start, end, color, width, true)


func _disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center, radius + 1.2, INK, true, -1.0, true)
	draw_circle(center, radius + 0.45, RIM, true, -1.0, true)
	draw_circle(center, radius, fill, true, -1.0, true)


func _poly(points: PackedVector2Array, fill: Color, outlined: bool = true) -> void:
	draw_colored_polygon(points, fill)
	if outlined:
		var edge: PackedVector2Array = points.duplicate()
		edge.append(points[0])
		draw_polyline(edge, INK, 2.0, true)
		draw_polyline(edge, Color(RIM, 0.8), 0.65, true)


func _box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(1.0), INK)
	draw_rect(rect.grow(0.35), RIM)
	draw_rect(rect, fill)


func _regular(radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count):
		points.append(Vector2.from_angle(float(index) * TAU / float(count)) * radius)
	return points


func _star(radius: float, inner: float, count: int, angle: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count * 2):
		points.append(Vector2.from_angle(angle + float(index) * PI / float(count)) * (radius if index % 2 == 0 else inner))
	return points


func _rock() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-9, -5), Vector2(-5, -10), Vector2(4, -8),
		Vector2(10, -2), Vector2(8, 6), Vector2(0, 10), Vector2(-8, 6)])


func _pixel_cross(fill: Color, extent: float = 10.0) -> void:
	_poly(PackedVector2Array([Vector2(-4, -extent), Vector2(4, -extent), Vector2(4, -6),
		Vector2(6, -6), Vector2(6, -4), Vector2(extent, -4), Vector2(extent, 4),
		Vector2(6, 4), Vector2(6, 6), Vector2(4, 6), Vector2(4, extent),
		Vector2(-4, extent), Vector2(-4, 6), Vector2(-6, 6), Vector2(-6, 4),
		Vector2(-extent, 4), Vector2(-extent, -4), Vector2(-6, -4), Vector2(-6, -6), Vector2(-4, -6)]), fill)


func _draw_apple_badge() -> void:
	ComicOverlayScript.draw_apple_badge(self)


func _draw_countdown(seconds: float, _urgent: bool) -> void:
	ComicOverlayScript.draw_countdown(self, seconds)


func _draw_extended_status() -> void:
	for actor in _actor_snapshots():
		if String(actor.get("enemy_id", "")) in ComicAssets.IDS: continue
		if actor.phase in ["waiting", "warning", "spawn_warning", "defeated", "galactic_respawn"]: continue
		if not actor.get("static_slow", false) and not actor.get("black_pulled", false): continue
		var center: Vector2 = _body_rect(actor).get_center()
		if bool(actor.get("static_slow", false)):
			for index in range(3):
				var at: Vector2 = center + Vector2.from_angle(_animations.seconds * 2 + index*TAU/3) * 19
				draw_polyline(PackedVector2Array([at+Vector2(-3,-4),at+Vector2(2,0),at+Vector2(-1,1),at+Vector2(3,5)]),Color("72b8ff"),1.3,true)
		if bool(actor.get("black_pulled", false)):
			var away: Vector2 = (center-Layout.cell_center(actor.pull_target)).normalized()
			for index in range(3):
				var side := Vector2(-away.y,away.x) * (index-1) * 7
				draw_line(center+side+away*12,center+side+away*38,Color("ac85ff",0.35),2,true)
