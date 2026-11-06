extends RefCounted
## Continuous presentation between committed raster states. The fixtures below
## never advance an AI: model timing/collision regression stays in its own suites.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const WormArt = preload("res://scripts/presentation/machine_worm_art.gd")
const HydraArt = preload("res://scripts/presentation/chaos_hydra_art.gd")
const AnimationArt = preload("res://scripts/presentation/enemy_animation_art.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Rammer = preload("res://scripts/enemies/rammer_enemy.gd")
const WormFixture = preload("res://tests/test_machine_worm_art.gd")
const HydraFixture = preload("res://tests/test_chaos_hydra_art.gd")
const MOBILE := ["beetle", "chaser", "thief", "frost", "spider", "electric_beetle",
	"projectile_hunter", "rammer", "shadow_snake", "illusionist", "arsonist", "summoner"]
const STATIONARY := ["mine", "bomb", "laser", "poison"]

class PolygonSpy:
	extends RefCounted
	var polygons: int = 0
	func draw_colored_polygon(_points: PackedVector2Array, _color: Color) -> void:
		polygons += 1
	func draw_primitive(_points: PackedVector2Array, _colors: PackedColorArray, _uvs: PackedVector2Array) -> void:
		polygons += 1

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_initial_snapshot_never_invents_a_previous_position",
		"test_every_mobile_type_has_a_continuous_midpoint",
		"test_commit_does_not_snap_the_visual_to_its_destination",
		"test_edge_finishes_and_never_overshoots",
		"test_uncommitted_intent_cannot_start_visual_movement",
		"test_thirty_sixty_one_twenty_and_one_forty_four_fps_agree",
		"test_fast_rammer_uses_its_existing_charge_interval",
		"test_last_rammer_charge_keeps_its_step_clock_during_recovery",
		"test_rammer_turn_at_same_anchor_updates_the_whole_visual_pose",
		"test_slow_and_fast_types_use_their_own_step_duration",
		"test_soft_turn_does_not_delay_authoritative_heading",
		"test_turn_uses_the_shortest_angle_arc",
		"test_retargeting_starts_at_the_current_visual_pose",
		"test_pause_resume_preserves_an_inflight_edge",
		"test_repeated_snapshots_do_not_restart_motion",
		"test_invalid_time_cannot_change_motion_state",
		"test_clear_removes_all_motion_history",
		"test_removed_actor_cannot_leave_history_for_a_new_arrival",
		"test_teleport_is_abrupt_even_to_an_adjacent_cell",
		"test_gravity_relocation_is_abrupt_even_when_adjacent",
		"test_multicell_hitch_never_invents_an_unobserved_path",
		"test_stationary_actors_retain_idle_without_artificial_translation",
		"test_authoritative_geometry_is_unchanged_throughout_visual_motion",
		"test_present_never_mutates_the_source_snapshot",
		"test_model_clock_is_not_advanced_twice_by_process",
		"test_raw_actor_deadline_wins_over_an_unrelated_effect_deadline",
		"test_shadow_segments_follow_their_own_grid_edges",
		"test_shadow_curve_keeps_actual_corners_and_growth_history",
		"test_worm_all_seven_parts_interpolate_without_separating",
		"test_hydra_core_and_three_heads_move_independently",
		"test_hydra_projectile_can_interpolate_its_actual_diagonal_edge",
		"test_hydra_summon_and_warning_keep_separate_geometry",
		"test_summoner_creatures_keep_stable_independent_ids",
		"test_hunter_projectiles_keep_identity_when_another_expires",
		"test_hunter_reorder_and_new_shot_cannot_steal_a_live_trajectory",
		"test_six_worlds_preserve_identical_motion_and_authored_designs",
		"test_boss_finish_does_not_replay_movement_after_cleanup",
		"test_invisible_spark_remnant_never_submits_collapsed_polygon"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Enemy motion / %s: %s" % [_case, detail])


func _near(actual: Vector2, expected: Vector2, detail: String) -> void:
	_expect(actual.distance_to(expected) < 0.002, "%s; actual %s expected %s" % [detail, actual, expected])


func _duration(id: String) -> float:
	if id == "rammer": return Balance.RAMMER_CHARGE_STEP_SECONDS
	if id == "shadow_snake": return Balance.SHADOW_DEFAULT_STEP_SECONDS * Balance.SHADOW_STEP_FACTOR
	return float(Balance.parameters_for(id).get("step_seconds", 0.5))


func _state(id: String, cell := Vector2i(8, 8), heading := Vector2i.RIGHT) -> Dictionary:
	var state: Dictionary = {"enemy_id": id, "phase": "countdown" if id == "bomb" else "active",
		"cell": cell, "next_cell": cell + heading, "heading": heading,
		"body_lethal": id != "thief", "phase_left": _duration(id), "step_seconds": _duration(id),
		"warning_cells": [], "danger_cells": [], "effect_cells": [], "creatures": [], "projectiles": []}
	if id == "rammer": state.phase = "charging"
	_set_body(state, cell, heading)
	return state


func _set_body(state: Dictionary, cell: Vector2i, heading: Vector2i) -> void:
	var id: String = String(state.enemy_id)
	var size := Vector2i.ONE
	if id in ["mine", "beetle", "bomb", "spider", "electric_beetle", "projectile_hunter", "illusionist", "arsonist", "summoner"]: size = Vector2i(2, 2)
	elif id in ["teleport", "gravity_core"]: size = Vector2i(3, 3)
	elif id == "chaser": size = Vector2i(4, 2) if heading.y == 0 else Vector2i(2, 4)
	elif id == "rammer": size = Vector2i(3, 2) if heading.y == 0 else Vector2i(2, 3)
	var cells: Array[Vector2i] = []
	for y in range(size.y):
		for x in range(size.x): cells.append(cell + Vector2i(x, y))
	if id == "shadow_snake":
		cells.assign([cell, cell + Vector2i.LEFT, cell + Vector2i(-2, 0), cell + Vector2i(-2, 1), cell + Vector2i(-2, 2)])
		state.segments = cells.duplicate()
	state.cell = cell
	state.heading = heading
	state.next_cell = cell + heading
	state.body_cells = cells
	state.danger_cells = cells.duplicate() if bool(state.body_lethal) else []


func _regions(view, kind: String = "actor") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for region in view.geometry_snapshot():
		if String(region.kind) == kind: result.append(region)
	return result


func _actor(view) -> Dictionary:
	var actors: Array[Dictionary] = _regions(view)
	_expect(not actors.is_empty(), "fixture must contain a visible actor")
	if actors.is_empty(): return {}
	var result: Dictionary = actors[0].duplicate(false)
	if String(result.state.get("enemy_id", "")) == "shadow_snake":
		var pose: Dictionary = view._motion.sample(String(result.visual_key) + "/segment/0")
		result["_test_shadow_center"] = pose.get("center", Layout.cell_center(result.cell))
	return result


func _center(region: Dictionary) -> Vector2:
	if region.has("_test_shadow_center"): return region._test_shadow_center
	return region.get("visual_center", region.get("actor_center", (region.get("visual_rect", region.get("rect", Rect2())) as Rect2).get_center()))


func _actual(region: Dictionary) -> Vector2:
	if String((region.get("state", {}) as Dictionary).get("enemy_id", "")) == "shadow_snake": return Layout.cell_center(region.cell)
	return region.get("actor_center", (region.get("rect", Rect2()) as Rect2).get_center())


func _shadow_pose(view) -> Dictionary:
	var region: Dictionary = _actor(view)
	var copy: Dictionary = region.state.duplicate(true)
	view._apply_shadow_pose(copy, String(region.visual_key))
	return copy


func _begin(id: String) -> Dictionary:
	var view = View.new()
	var state: Dictionary = _state(id)
	view.present(state, "classic")
	var start: Vector2 = _center(_actor(view))
	_set_body(state, state.cell + Vector2i.RIGHT, Vector2i.RIGHT)
	view.present(state, "classic")
	return {"view": view, "state": state, "start": start, "end": _actual(_actor(view))}


func test_initial_snapshot_never_invents_a_previous_position() -> void:
	for id in MOBILE:
		var view = View.new()
		var state: Dictionary = _state(id)
		state.previous_cell = Vector2i(1, 1)
		view.present(state, "classic")
		_near(_center(_actor(view)), _actual(_actor(view)), "initial observed pose is current " + id)
		view.free()


func test_every_mobile_type_has_a_continuous_midpoint() -> void:
	for id in MOBILE:
		var fixture: Dictionary = _begin(id)
		fixture.view._process(_duration(id) * 0.5)
		_near(_center(_actor(fixture.view)), (fixture.start as Vector2).lerp(fixture.end, 0.5), "actual half-edge " + id)
		fixture.view.free()


func test_commit_does_not_snap_the_visual_to_its_destination() -> void:
	for id in MOBILE:
		var fixture: Dictionary = _begin(id)
		_near(_center(_actor(fixture.view)), fixture.start, "commit begins at visible prior position " + id)
		_expect((_actual(_actor(fixture.view)) as Vector2).distance_to(fixture.start) > 20, "logical raster commits immediately " + id)
		fixture.view.free()


func test_edge_finishes_and_never_overshoots() -> void:
	for id in MOBILE:
		var fixture: Dictionary = _begin(id)
		fixture.view._process(_duration(id))
		_near(_center(_actor(fixture.view)), fixture.end, "edge reaches exact current endpoint " + id)
		fixture.view._process(8.0)
		_near(_center(_actor(fixture.view)), fixture.end, "no extrapolation beyond committed endpoint " + id)
		fixture.view.free()


func test_uncommitted_intent_cannot_start_visual_movement() -> void:
	var view = View.new()
	var state: Dictionary = _state("beetle")
	view.present(state, "classic")
	var center: Vector2 = _center(_actor(view))
	state.next_cell = Vector2i(21, 17)
	view.present(state, "classic")
	view._process(3.0)
	_near(_center(_actor(view)), center, "a planned cell is not a committed edge")
	view.free()


func _at_fps(fps: float) -> Vector2:
	var view = View.new()
	var state: Dictionary = _state("thief")
	var duration: float = _duration("thief")
	state.time = 0.0
	state._motion = {"left": duration}
	view.present(state, "classic")
	var elapsed: float = 0.0
	while elapsed < 1.125 - 0.000000001:
		var delta: float = minf(1.0 / fps, 1.125 - elapsed)
		elapsed += delta
		var steps: int = floori((elapsed + 0.000000001) / duration)
		var amount: float = elapsed - float(steps) * duration
		_set_body(state, Vector2i(8 + steps, 8), Vector2i.RIGHT)
		state.time = elapsed
		state._motion.left = duration - amount
		view.present(state, "classic")
		view._process(delta)
	var center: Vector2 = _center(_actor(view))
	view.free()
	return center


func test_thirty_sixty_one_twenty_and_one_forty_four_fps_agree() -> void:
	var reference: Vector2 = _at_fps(60.0)
	for fps in [30.0, 60.0, 120.0, 144.0]:
		_near(_at_fps(fps), reference, "same model time gives same pose at %d FPS" % int(fps))
	var expected: Vector2 = Layout.cell_center(Vector2i(11, 8)).lerp(Layout.cell_center(Vector2i(12, 8)), 0.5)
	_near(reference, expected, "four real .25s commits and half a following render edge")


func test_fast_rammer_uses_its_existing_charge_interval() -> void:
	var fixture: Dictionary = _begin("rammer")
	var duration: float = Balance.RAMMER_CHARGE_STEP_SECONDS
	var prior: Vector2 = fixture.start
	for index in range(1, 14):
		fixture.view._process(duration / 13.0)
		var at: Vector2 = _center(_actor(fixture.view))
		_expect(at.x > prior.x and at.x - prior.x < Layout.CELL_SIZE / 10.0, "fast charge has real sub-cell frames")
		prior = at
	_near(prior, fixture.end, ".065 seconds reaches the single committed cell")
	fixture.view.free()


func _real_rammer() -> Dictionary:
	var rules = Rules.new(24, 20, 349)
	rules.start_round()
	rules.food = Vector2i(21, 17)
	var actor = Rammer.new(349)
	actor.start(rules)
	actor.cell = Vector2i(3, 3)
	actor.next_cell = actor.cell + Vector2i.RIGHT
	actor.heading = Vector2i.RIGHT
	actor.charge_direction = Vector2i.RIGHT
	actor.charge_steps_left = 1
	actor.phase = "charging"
	actor.phase_left = Balance.RAMMER_CHARGE_STEP_SECONDS
	actor.time = 1.0
	actor.effects.clear()
	actor.attack_cells.clear()
	return {"rules": rules, "actor": actor, "view": View.new()}


func _present_actor(view, actor) -> void:
	var state: Dictionary = actor.snapshot()
	state["_motion"] = {"left": float(actor.phase_left)}
	view.present(state, "classic")


func test_last_rammer_charge_keeps_its_step_clock_during_recovery() -> void:
	for overshoot in [0.0, 0.005]:
		var fixture: Dictionary = _real_rammer()
		_present_actor(fixture.view, fixture.actor)
		var start: Vector2 = _center(_actor(fixture.view))
		fixture.actor.advance_time(Balance.RAMMER_CHARGE_STEP_SECONDS, fixture.rules)
		if overshoot > 0.0: fixture.actor.advance_time(overshoot, fixture.rules)
		_expect(fixture.actor.phase == "cooldown", "the real final charge immediately enters recovery")
		_present_actor(fixture.view, fixture.actor)
		var target: Vector2 = _actual(_actor(fixture.view))
		_near(_center(_actor(fixture.view)), start.lerp(target, overshoot / Balance.RAMMER_CHARGE_STEP_SECONDS), "one render after a partitioned final commit retains its exact overshoot")
		var tracks: Dictionary = fixture.view.animation_snapshot().motion.tracks
		_expect(is_equal_approx(float(tracks["rammer/0"].duration), Balance.RAMMER_CHARGE_STEP_SECONDS), "recovery cannot replace the observed .065s movement with the generic .16s duration")
		fixture.actor.advance_time(0.0325 - overshoot, fixture.rules)
		_present_actor(fixture.view, fixture.actor)
		_near(_center(_actor(fixture.view)), start.lerp(target, 0.5), "the last real charge reaches half-edge at .0325 seconds")
		fixture.actor.advance_time(0.0325, fixture.rules)
		_present_actor(fixture.view, fixture.actor)
		_near(_center(_actor(fixture.view)), target, "the last edge finishes at .065 seconds during normal cooldown")
		fixture.view.free()


func test_rammer_turn_at_same_anchor_updates_the_whole_visual_pose() -> void:
	var fixture: Dictionary = _real_rammer()
	fixture.actor.phase = "attack_warning"
	fixture.actor.phase_left = 0.001
	fixture.actor.charge_direction = Vector2i.DOWN
	fixture.actor.charge_steps_left = 3
	fixture.actor.next_cell = fixture.actor.cell
	_present_actor(fixture.view, fixture.actor)
	var before: Dictionary = _actor(fixture.view).duplicate(true)
	var start: Vector2 = _center(before)
	fixture.actor.advance_time(0.001, fixture.rules)
	_present_actor(fixture.view, fixture.actor)
	var changed: Dictionary = _actor(fixture.view)
	var target: Vector2 = _actual(changed)
	_expect(changed.cell == before.cell and fixture.actor.phase == "charging", "the real warning boundary rotates in place at the same anchor")
	_expect(changed.body_rect.size == Vector2(2, 3) * Layout.CELL_SIZE and before.body_rect.size == Vector2(3, 2) * Layout.CELL_SIZE, "logical 3x2 changes immediately to the complete 2x3 footprint")
	_near(target - start, Vector2(-Layout.CELL_SIZE * 0.5, Layout.CELL_SIZE * 0.5), "the real footprint rotation changes its artwork center")
	_near(_center(changed), start, "in-place rotation begins at the existing visible center")
	fixture.actor.advance_time(0.0325, fixture.rules)
	_present_actor(fixture.view, fixture.actor)
	var middle: Dictionary = _actor(fixture.view)
	_near(_center(middle), start.lerp(target, 0.5), "center follows the shape change continuously despite equal anchor cells")
	_near((middle.visual_rect as Rect2).position, (before.body_rect as Rect2).position.lerp(changed.body_rect.position, 0.5), "visual footprint position interpolates independently of current collision geometry")
	_near((middle.visual_rect as Rect2).size, (before.body_rect as Rect2).size.lerp(changed.body_rect.size, 0.5), "visual footprint dimensions interpolate without stale shape")
	_expect(float(middle.visual_angle) > 0.0 and float(middle.visual_angle) < PI * 0.5, "the inner anatomy turns through a real intermediate angle")
	fixture.actor.advance_time(0.0324999, fixture.rules)
	_present_actor(fixture.view, fixture.actor)
	var finish: Dictionary = _actor(fixture.view)
	_expect(finish.cell == before.cell, "endpoint is checked just before the next actual charge-cell commit")
	_near(_center(finish), target, "in-place center converges to the current footprint center")
	_near((finish.visual_rect as Rect2).size, changed.body_rect.size, "visual rectangle converges to the complete rotated footprint")
	_expect(absf(wrapf(float(finish.visual_angle) - PI * 0.5, -PI, PI)) < 0.0001, "in-place angle reaches the committed DOWN direction")
	fixture.view.free()


func test_slow_and_fast_types_use_their_own_step_duration() -> void:
	for id in ["summoner", "chaser", "arsonist", "rammer"]:
		var fixture: Dictionary = _begin(id)
		fixture.view._process(_duration(id) * 0.25)
		_near(_center(_actor(fixture.view)), (fixture.start as Vector2).lerp(fixture.end, 0.25), "existing duration scales smoothly " + id)
		fixture.view.free()


func test_soft_turn_does_not_delay_authoritative_heading() -> void:
	var view = View.new()
	var state: Dictionary = _state("beetle")
	view.present(state, "classic")
	_set_body(state, state.cell + Vector2i.DOWN, Vector2i.DOWN)
	view.present(state, "classic")
	_expect(_actor(view).state.heading == Vector2i.DOWN, "logical direction is already DOWN")
	view._process(0.08)
	var angle: float = float(_actor(view).get("visual_angle", _actor(view).actor_angle))
	_expect(angle > 0.0 and angle < PI * 0.5, "the visible anatomy turns through intermediate angles")
	view._process(0.5)
	_expect(is_equal_approx(float(_actor(view).visual_angle), PI * 0.5), "visible heading settles at committed direction")
	view.free()


func test_turn_uses_the_shortest_angle_arc() -> void:
	var view = View.new()
	var state: Dictionary = _state("beetle", Vector2i(8, 8), Vector2i.LEFT)
	view.present(state, "classic")
	_set_body(state, state.cell + Vector2i.UP, Vector2i.UP)
	view.present(state, "classic")
	view._process(0.08)
	var angle: float = float(_actor(view).get("visual_angle", 0.0))
	_expect(absf(wrapf(angle - PI, -PI, PI)) < PI * 0.5, "crossing the angle branch cut takes a quarter turn")
	_expect(cos(angle) < 0.0 and sin(angle) < 0.0, "mid-turn faces between LEFT and UP")
	view.free()


func test_retargeting_starts_at_the_current_visual_pose() -> void:
	var fixture: Dictionary = _begin("thief")
	fixture.view._process(_duration("thief") * 0.4)
	var prior: Vector2 = _center(_actor(fixture.view))
	_set_body(fixture.state, fixture.state.cell + Vector2i.DOWN, Vector2i.DOWN)
	fixture.view.present(fixture.state, "classic")
	_near(_center(_actor(fixture.view)), prior, "a new observed edge cannot pop to a hidden waypoint")
	fixture.view._process(_duration("thief"))
	_near(_center(_actor(fixture.view)), _actual(_actor(fixture.view)), "latest observed endpoint is reached")
	fixture.view.free()


func test_pause_resume_preserves_an_inflight_edge() -> void:
	var fixture: Dictionary = _begin("spider")
	fixture.view._process(_duration("spider") * 0.35)
	fixture.view.set_animations_paused(true)
	var snapshot: Dictionary = fixture.view.animation_snapshot()
	var geometry: Array = fixture.view.geometry_snapshot()
	var center: Vector2 = _center(_actor(fixture.view))
	fixture.view._process(30.0)
	fixture.view.present(fixture.state, "classic")
	_expect(fixture.view.animation_snapshot() == snapshot and fixture.view.geometry_snapshot() == geometry, "pause freezes every interpolation and idle clock exactly")
	fixture.view.set_animations_paused(false)
	_near(_center(_actor(fixture.view)), center, "resume itself has no position jump")
	fixture.view._process(_duration("spider") * 0.65)
	_near(_center(_actor(fixture.view)), fixture.end, "resume consumes only the missing part of this edge")
	fixture.view.free()


func test_repeated_snapshots_do_not_restart_motion() -> void:
	var fixture: Dictionary = _begin("frost")
	fixture.view._process(_duration("frost") * 0.3)
	var before: Dictionary = fixture.view.animation_snapshot().motion
	for index in range(10): fixture.view.present(fixture.state, "classic")
	_expect(fixture.view.animation_snapshot().motion == before, "unchanged snapshots cannot restart or duplicate a track")
	fixture.view._process(_duration("frost") * 0.2)
	_near(_center(_actor(fixture.view)), (fixture.start as Vector2).lerp(fixture.end, 0.5), "remaining progress survives refreshes")
	fixture.view.free()


func test_invalid_time_cannot_change_motion_state() -> void:
	var fixture: Dictionary = _begin("electric_beetle")
	var before: Dictionary = fixture.view.animation_snapshot()
	for delta in [0.0, -0.1, NAN, INF]: fixture.view._process(delta)
	_expect(fixture.view.animation_snapshot() == before, "all motion clocks reject invalid delta")
	fixture.view.free()


func test_clear_removes_all_motion_history() -> void:
	var fixture: Dictionary = _begin("beetle")
	fixture.view._process(0.03)
	_expect(not fixture.view.animation_snapshot().motion.tracks.is_empty(), "the fixture has interpolation history")
	fixture.view.clear()
	_expect(fixture.view.animation_snapshot().motion.tracks.is_empty() and fixture.view.geometry_snapshot().is_empty(), "clear retires motion and geometry")
	fixture.view._process(2.0)
	fixture.view.present(_state("beetle", Vector2i(16, 4)), "garden")
	_near(_center(_actor(fixture.view)), _actual(_actor(fixture.view)), "next round starts without stale motion")
	fixture.view.free()


func test_removed_actor_cannot_leave_history_for_a_new_arrival() -> void:
	var fixture: Dictionary = _begin("summoner")
	fixture.view.present({}, "classic")
	_expect(fixture.view.animation_snapshot().motion.tracks.is_empty(), "no invisible interpolation survives a removed actor")
	fixture.view.present(_state("summoner", Vector2i(18, 12)), "classic")
	_near(_center(_actor(fixture.view)), _actual(_actor(fixture.view)), "new arrival materializes at actual new cell")
	fixture.view.free()


func test_teleport_is_abrupt_even_to_an_adjacent_cell() -> void:
	var view = View.new()
	var state: Dictionary = _state("teleport")
	state.phase = "teleport_warning"
	state.teleport_target = state.cell + Vector2i.RIGHT
	view.present(state, "classic")
	var prior: Vector2 = _center(_actor(view))
	view._process(0.4)
	_near(_center(_actor(view)), prior, "telegraph keeps complete old location")
	_set_body(state, state.teleport_target, Vector2i.RIGHT)
	state.phase = "active"
	view.present(state, "classic")
	_near(_center(_actor(view)), _actual(_actor(view)), "confirmed adjacent teleport is never a glide")
	view.free()


func test_gravity_relocation_is_abrupt_even_when_adjacent() -> void:
	var view = View.new()
	var state: Dictionary = _state("gravity_core")
	view.present(state, "lagoon")
	_set_body(state, state.cell + Vector2i.DOWN, Vector2i.DOWN)
	view.present(state, "lagoon")
	_near(_center(_actor(view)), _actual(_actor(view)), "relocation remains its deliberate special mechanic")
	view.free()


func test_multicell_hitch_never_invents_an_unobserved_path() -> void:
	var fixture: Dictionary = _begin("chaser")
	_set_body(fixture.state, fixture.state.cell + Vector2i(4, 3), Vector2i.DOWN)
	fixture.view.present(fixture.state, "classic")
	_near(_center(_actor(fixture.view)), _actual(_actor(fixture.view)), "unobserved multi-cell history is snapped safely")
	fixture.view.free()


func test_stationary_actors_retain_idle_without_artificial_translation() -> void:
	for id in STATIONARY:
		var view = View.new()
		view.present(_state(id), "garden")
		var prior: Vector2 = _center(_actor(view))
		var seconds: float = float(view.animation_snapshot().seconds)
		view._process(0.37)
		_near(_center(_actor(view)), prior, "stationary raster center stays fixed " + id)
		_expect(float(view.animation_snapshot().seconds) > seconds, "existing idle/attack clock continues " + id)
		view.free()


func test_authoritative_geometry_is_unchanged_throughout_visual_motion() -> void:
	for id in MOBILE:
		var fixture: Dictionary = _begin(id)
		var before: Dictionary = _actor(fixture.view)
		for index in range(12):
			fixture.view._process(_duration(id) / 11.0)
			var actor: Dictionary = _actor(fixture.view)
			for field in ["cell", "body_cells", "body_rect", "actor_center", "actor_rect", "rect"]:
				_expect(actor[field] == before[field], "presentation cannot change authoritative %s for %s" % [field, id])
		fixture.view.free()


func test_present_never_mutates_the_source_snapshot() -> void:
	var view = View.new()
	var state: Dictionary = _state("shadow_snake")
	var before: Dictionary = state.duplicate(true)
	view.present(state, "garden")
	view._process(0.07)
	view.geometry_snapshot()
	_expect(state == before, "renderer owns a copy and cannot add visual fields to the model snapshot")
	view.free()


func test_model_clock_is_not_advanced_twice_by_process() -> void:
	var view = View.new()
	var state: Dictionary = _state("thief")
	var duration: float = _duration("thief")
	state.time = 1.0
	state._motion = {"left": duration}
	view.present(state, "classic")
	var start: Vector2 = _center(_actor(view))
	_set_body(state, state.cell + Vector2i.RIGHT, Vector2i.RIGHT)
	state.time += duration
	state._motion.left = duration * 0.75
	view.present(state, "classic")
	var expected: Vector2 = start.lerp(_actual(_actor(view)), 0.25)
	_near(_center(_actor(view)), expected, "committed model remainder supplies exact render progress")
	view._process(duration * 0.5)
	_near(_center(_actor(view)), expected, "visual _process cannot count the model delta a second time")
	state.time += duration * 0.25
	state._motion.left = duration * 0.5
	view.present(state, "classic")
	_near(_center(_actor(view)), start.lerp(_actual(_actor(view)), 0.5), "next model snapshot advances the same edge")
	view.free()


func test_raw_actor_deadline_wins_over_an_unrelated_effect_deadline() -> void:
	var view = View.new()
	var state: Dictionary = _state("summoner")
	state.time = 1.0
	state._motion = {"left": _duration("summoner")}
	view.present(state, "classic")
	var start: Vector2 = _center(_actor(view))
	_set_body(state, state.cell + Vector2i.RIGHT, Vector2i.RIGHT)
	state.time += _duration("summoner")
	state.phase_left = 0.001
	state._motion.left = _duration("summoner") * 0.5
	view.present(state, "classic")
	_near(_center(_actor(view)), start.lerp(_actual(_actor(view)), 0.5), "earliest effect/creature boundary cannot make actor teleport to endpoint")
	view.free()


func test_shadow_segments_follow_their_own_grid_edges() -> void:
	var view = View.new()
	var state: Dictionary = _state("shadow_snake")
	view.present(state, "starlight")
	var old: Array = state.segments.duplicate()
	state.segments = [old[0] + Vector2i.RIGHT, old[0], old[1], old[2], old[3]]
	state.body_cells = state.segments.duplicate()
	state.cell = state.segments[0]
	view.present(state, "starlight")
	view._process(_duration("shadow_snake") * 0.5)
	var shown: Array = _shadow_pose(view).get("_visual_segment_centers", [])
	_expect(shown.size() == 5, "every observed shadow segment has its own continuous center")
	for index in range(mini(shown.size(), 5)):
		_near(shown[index], Layout.cell_center(old[index]).lerp(Layout.cell_center(state.segments[index]), 0.5), "shadow segment %d follows the actual edge" % index)
	view.free()


func test_shadow_curve_keeps_actual_corners_and_growth_history() -> void:
	var view = View.new()
	var state: Dictionary = _state("shadow_snake")
	view.present(state, "garden")
	var old: Array = state.segments.duplicate()
	state.segments = [old[0] + Vector2i.RIGHT, old[0], old[1], old[2], old[3], old[4]]
	state.body_cells = state.segments.duplicate()
	state.cell = state.segments[0]
	view.present(state, "garden")
	view._process(_duration("shadow_snake") * 0.5)
	var pose: Dictionary = _shadow_pose(view)
	var shown: Array = pose.get("_visual_segment_centers", [])
	var path: PackedVector2Array = pose.get("_visual_segment_path", PackedVector2Array())
	_expect(shown.size() == 6 and path.size() >= shown.size(), "growing shadow retains every segment and grid-corner path")
	if shown.size() == 6: _near(shown[-1], Layout.cell_center(old[-1]), "new tail starts at the previous tail instead of appearing from elsewhere")
	for index in range(1, path.size()):
		var offset: Vector2 = path[index] - path[index - 1]
		_expect(absf(offset.x) < 0.002 or absf(offset.y) < 0.002, "curve path never takes a diagonal shortcut through empty cells")
	view.free()


func test_worm_all_seven_parts_interpolate_without_separating() -> void:
	var view = View.new()
	var state: Dictionary = WormFixture.new().fixture()
	state.move_seconds = 0.25
	view.present(state, "classic")
	var old: Array = _regions(view).duplicate(true)
	for segment in state.segments: segment.cell += Vector2i.RIGHT
	view.present(state, "classic")
	view._process(0.125)
	var parts: Array[Dictionary] = _regions(view)
	_expect(parts.size() == 7, "all seven separately collidable parts persist")
	for index in range(parts.size()):
		_near(_center(parts[index]), _actual(old[index]).lerp(_actual(parts[index]), 0.5), "worm segment %d traverses its own observed edge" % index)
		_expect(parts[index].body_cells.size() == 9, "each moving plate retains exactly nine model cells")
		if index > 0: _expect(_center(parts[index - 1]).distance_to(_center(parts[index])) <= Layout.CELL_SIZE * 3.0 + 0.002, "adjacent plates stay joined while the body bends")
	view.free()


func test_hydra_core_and_three_heads_move_independently() -> void:
	var view = View.new()
	var state: Dictionary = HydraFixture.new().fixture(3)
	state.move_seconds = 1.7
	for head in state.heads: head.move_seconds = 1.05
	view.present(state, "dusk")
	var old: Array = _regions(view).duplicate(true)
	state.core.cell += Vector2i.RIGHT
	for head in state.heads: head.cell += Vector2i.DOWN
	view.present(state, "dusk")
	view._process(0.525)
	var parts: Array[Dictionary] = _regions(view)
	_expect(parts.size() == 4, "core and all three heads remain distinct")
	for index in range(parts.size()):
		var progress: float = 0.525 / (1.7 if index == 0 else 1.05)
		_near(_center(parts[index]), _actual(old[index]).lerp(_actual(parts[index]), progress), "independent Hydra part clock %d" % index)
		_expect(parts[index].body_cells.size() == (16 if index == 0 else 4), "necks do not add model collision cells")
	view.free()


func test_hydra_projectile_can_interpolate_its_actual_diagonal_edge() -> void:
	var view = View.new()
	var state: Dictionary = HydraFixture.new().fixture(3)
	state.projectiles = [{"id": 7, "cell": Vector2i(3, 4), "heading": Vector2i(1, 1), "duration": 0.12, "remaining": 0.12}]
	view.present(state, "paper")
	var start: Vector2 = _center(_regions(view, "projectile")[0])
	state.projectiles[0].cell += Vector2i(1, 1)
	view.present(state, "paper")
	view._process(0.06)
	var region: Dictionary = _regions(view, "projectile")[0]
	_near(_center(region), start.lerp(_actual(region), 0.5), "true diagonal projectile path interpolates without inventing an orthogonal detour")
	_expect(region.cell == Vector2i(4, 5), "diagonal shot collision remains at its actual committed cell")
	view.free()


func test_hydra_summon_and_warning_keep_separate_geometry() -> void:
	var view = View.new()
	var state: Dictionary = HydraFixture.new().fixture(3)
	state.summons = [{"id": 3, "cell": Vector2i(Layout.COLUMNS - 4, Layout.ROWS - 4), "heading": Vector2i.LEFT, "move_seconds": 0.65, "move_left": 0.65}]
	state.effect_cells = [{"cell": Vector2i(Layout.COLUMNS - 5, Layout.ROWS - 4), "kind": "hydra_summon", "phase": "warning"}]
	view.present(state, "lagoon")
	var warning: Dictionary = _regions(view, "warning")[0].duplicate(true)
	var start: Vector2 = _center(_regions(view, "creature")[0])
	state.summons[0].cell += Vector2i.LEFT
	view.present(state, "lagoon")
	view._process(0.325)
	var creature: Dictionary = _regions(view, "creature")[0]
	_near(_center(creature), start.lerp(_actual(creature), 0.5), "summon follows its existing interval")
	_expect(_regions(view, "warning")[0].rect == warning.rect, "fixed telegraph is never dragged along with moving creature")
	view.free()


func test_summoner_creatures_keep_stable_independent_ids() -> void:
	var view = View.new()
	var state: Dictionary = _state("summoner")
	state.creatures = [{"id": 11, "cell": Vector2i(4, 4), "heading": Vector2i.RIGHT, "phase": "active", "move_left": 0.55},
		{"id": 12, "cell": Vector2i(15, 12), "heading": Vector2i.UP, "phase": "active", "move_left": 0.55}]
	view.present(state, "classic")
	state.creatures.pop_front()
	state.creatures[0].cell += Vector2i.UP
	view.present(state, "classic")
	view._process(0.275)
	var creatures: Array[Dictionary] = _regions(view, "creature")
	_expect(creatures.size() == 1 and int(creatures[0].state.id) == 12, "expiration only removes its own identity")
	_near(_center(creatures[0]), Layout.cell_center(Vector2i(15, 12)).lerp(Layout.cell_center(Vector2i(15, 11)), 0.5), "surviving minion keeps its own previous position")
	view.free()


func _hunter_effects(state: Dictionary) -> void:
	state.effect_cells = []
	for shot in state.projectiles:
		state.effect_cells.append({"cell": shot.cell, "kind": "projectile", "phase": "active", "heading": shot.direction,
			"remaining": shot.remaining, "duration": Balance.PROJECTILE_STEP_SECONDS})


func test_hunter_projectiles_keep_identity_when_another_expires() -> void:
	var view = View.new()
	var state: Dictionary = _state("projectile_hunter")
	state.time = 0.0
	state.projectiles = [{"cell": Vector2i(23, 3), "direction": Vector2i.RIGHT, "remaining": 0.1},
		{"cell": Vector2i(12, 11), "direction": Vector2i.DOWN, "remaining": 0.1}]
	_hunter_effects(state)
	view.present(state, "classic")
	state.projectiles.pop_front()
	state.projectiles[0].cell += Vector2i.DOWN
	state.time = 0.1
	_hunter_effects(state)
	view.present(state, "classic")
	state.time = 0.15
	state.projectiles[0].remaining = 0.05
	_hunter_effects(state)
	view.present(state, "classic")
	var shots: Array[Dictionary] = []
	for region in _regions(view, "effect"):
		if String(region.get("effect_kind", "")) == "projectile": shots.append(region)
	_expect(shots.size() == 1, "only actual surviving projectile remains")
	if shots.size() == 1:
		_near(_center(shots[0]), Layout.cell_center(Vector2i(12, 11)).lerp(Layout.cell_center(Vector2i(12, 12)), 0.5), "array compaction cannot reuse an expired shot's distant history")
	view.free()


func test_hunter_reorder_and_new_shot_cannot_steal_a_live_trajectory() -> void:
	var view = View.new()
	var state: Dictionary = _state("projectile_hunter")
	state.time = 0.0
	state.projectiles = [{"cell": Vector2i(5, 5), "direction": Vector2i.RIGHT, "remaining": 0.1},
		{"cell": Vector2i(9, 5), "direction": Vector2i.RIGHT, "remaining": 0.1}]
	_hunter_effects(state)
	view.present(state, "classic")
	state.time = 0.1
	state.projectiles = [{"cell": Vector2i(5, 5), "direction": Vector2i.RIGHT, "remaining": 0.1},
		{"cell": Vector2i(10, 5), "direction": Vector2i.RIGHT, "remaining": 0.1},
		{"cell": Vector2i(6, 5), "direction": Vector2i.RIGHT, "remaining": 0.1}]
	_hunter_effects(state)
	view.present(state, "classic")
	state.time = 0.15
	for shot in state.projectiles: shot.remaining = 0.05
	_hunter_effects(state)
	view.present(state, "classic")
	var count: int = 0
	for region in _regions(view, "effect"):
		if String(region.get("effect_kind", "")) != "projectile": continue
		count += 1
		var expected: Vector2 = Layout.cell_center(region.cell)
		if region.cell.x in [6, 10]: expected -= Vector2(Layout.CELL_SIZE * 0.5, 0)
		_near(_center(region), expected, "global trajectory match preserves both survivors and the actual new shot")
	_expect(count == 3, "all and only the three actual shots are rendered")
	view.free()


func test_six_worlds_preserve_identical_motion_and_authored_designs() -> void:
	var designs: Dictionary = {}
	var reference := Vector2.ZERO
	for world in Catalog.BACKGROUND_IDS:
		var view = View.new()
		var state: Dictionary = _state("spider")
		view.present(state, world)
		_set_body(state, state.cell + Vector2i.RIGHT, Vector2i.RIGHT)
		view.present(state, world)
		view._process(0.15)
		var center: Vector2 = _center(_actor(view))
		if reference == Vector2.ZERO: reference = center
		_near(center, reference, "cosmetic world cannot alter interpolation timing")
		designs[Catalog.appearance("spider", world).design] = true
		view.free()
	_expect(designs.size() == 6, "all six existing authored identities remain registered")


func test_boss_finish_does_not_replay_movement_after_cleanup() -> void:
	for fixture in [WormFixture.new().fixture(), HydraFixture.new().fixture()]:
		var view = View.new()
		view.present(fixture, "classic")
		view.present_boss_finish(fixture, "classic")
		view._process(2.0)
		_expect(view.geometry_snapshot().is_empty() and view.animation_snapshot().motion.tracks.is_empty(), "bounded finish removes the last body and every movement track")
		view.free()


func test_invisible_spark_remnant_never_submits_collapsed_polygon() -> void:
	var spy := PolygonSpy.new()
	for world in ["garden", "dusk"]:
		AnimationArt._spark(spy, Vector2(10000, 10000), world, Color.WHITE, 0.37, 0.0000001)
	_expect(spy.polygons == 0, "unrepresentable transparent subpixel remnants are retired before triangulation")
	for world in ["garden", "dusk"]:
		AnimationArt._spark(spy, Vector2(10000, 10000), world, Color.WHITE, 0.37, 1.0)
	_expect(spy.polygons == 2, "ordinary authored leaf and flame particles keep their original geometry")
