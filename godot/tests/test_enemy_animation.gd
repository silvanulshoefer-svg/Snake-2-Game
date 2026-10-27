extends RefCounted
## Animation contracts against authoritative snapshots; no AI or balance mocks.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Timeline = preload("res://scripts/presentation/enemy_animation_timeline.gd")
const Art = preload("res://scripts/presentation/enemy_animation_art.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_all_existing_types_and_worlds_have_individual_motion",
		"test_snapshots_remain_independent_of_presentation",
		"test_pose_stays_inside_current_artwork_and_board_envelopes",
		"test_next_cell_never_becomes_a_rendered_current_body",
		"test_pause_freezes_clock_gait_and_lifecycle_events",
		"test_invalid_visual_time_does_nothing",
		"test_initial_arrival_and_repeated_present_do_not_restart",
		"test_second_actor_keeps_independent_age_and_departure",
		"test_teleport_particles_only_after_committed_position",
		"test_attack_cue_uses_actual_phase_transitions",
		"test_bomb_burst_starts_when_countdown_body_disappears",
		"test_new_fields_trigger_casting_but_remaining_time_does_not",
		"test_creature_ids_keep_independent_lifecycle",
		"test_warning_creatures_never_count_as_active_visual_bodies",
		"test_food_feedback_only_affects_actual_competitor_cell",
		"test_collision_feedback_survives_cleanup_and_expires",
		"test_clear_removes_every_owned_visual_state",
		"test_particle_and_track_counts_stay_bounded",
		"test_large_hitch_expires_cues_without_advancing_model"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size():
			_passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value:
		_failures.append("Enemy animation / %s: %s" % [_case, detail])


func _state(enemy_id: String, cell := Vector2i(8, 8), heading := Vector2i.RIGHT) -> Dictionary:
	var size := Vector2i.ONE
	if enemy_id in ["mine", "beetle", "bomb", "spider", "electric_beetle", "projectile_hunter", "illusionist", "arsonist", "summoner"]:
		size = Vector2i(2, 2)
	elif enemy_id in ["teleport", "gravity_core"]:
		size = Vector2i(3, 3)
	elif enemy_id == "chaser":
		size = Vector2i(4, 2) if heading.y == 0 else Vector2i(2, 4)
	elif enemy_id == "rammer":
		size = Vector2i(3, 2) if heading.y == 0 else Vector2i(2, 3)
	var cells: Array[Vector2i] = []
	for y in range(size.y):
		for x in range(size.x):
			cells.append(cell + Vector2i(x, y))
	if enemy_id == "shadow_snake":
		cells.assign([cell, cell + Vector2i.LEFT, cell + Vector2i(-2, 0), cell + Vector2i(-2, 1), cell + Vector2i(-2, 2)])
	return {"enemy_id": enemy_id, "cell": cell, "next_cell": cell + heading,
		"heading": heading, "body_cells": cells, "segments": cells.duplicate(),
		"body_lethal": enemy_id != "thief", "phase": "countdown" if enemy_id == "bomb" else "active",
		"phase_left": 2.0, "time": 12.0, "warning_cells": [cell + heading],
		"danger_cells": [] if enemy_id == "thief" else cells.duplicate(), "effect_cells": [], "creatures": []}


func _events(timeline, kind: String) -> int:
	var count: int = 0
	for event in timeline.events:
		if event.kind == kind:
			count += 1
	return count


func test_all_existing_types_and_worlds_have_individual_motion() -> void:
	_expect(Art.IDS.size() == 18 and Catalog.BACKGROUND_IDS.size() == 6, "existing 18 types and six worlds remain")
	var speeds: Dictionary = {}
	var timeline = Timeline.new()
	for enemy_id in Art.IDS:
		var state: Dictionary = _state(enemy_id)
		var sample: Dictionary = timeline.sample(state, "")
		speeds[sample.speed] = true
		for world in Catalog.BACKGROUND_IDS:
			_expect(not String(Catalog.appearance(enemy_id, world).design).is_empty(), "missing preserved world anatomy")
	_expect(speeds.size() >= 12, "individually timed anatomy must not share one global pulse")


func test_snapshots_remain_independent_of_presentation() -> void:
	var view = View.new()
	var source: Dictionary = _state("arsonist")
	var original: Dictionary = source.duplicate(true)
	view.present(source, "dusk")
	view._process(0.15)
	view.play_food_feedback(Vector2i(8, 8))
	_expect(source == original, "present and animation may not edit caller state")
	source.body_cells.clear()
	_expect(not view.geometry_snapshot().is_empty(), "renderer retains an independent snapshot")
	view.free()


func test_pose_stays_inside_current_artwork_and_board_envelopes() -> void:
	var view = View.new()
	for enemy_id in Art.IDS:
		for world in Catalog.BACKGROUND_IDS:
			for heading in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
				view.clear()
				view.present(_state(enemy_id, Vector2i(3, 3), heading), world)
				var before: Array[Dictionary] = view.geometry_snapshot()
				for delta in [0.0, 0.07, 0.11, 0.34]:
					view._process(delta)
					_expect(view.geometry_snapshot() == before, "animation cannot change consumed cell geometry")
					for region in view.geometry_snapshot():
						if region.kind != "actor":
							continue
						var pose: Dictionary = view.animated_actor_geometry(region)
						_expect((region.actor_rect as Rect2).grow(0.001).encloses(pose.rect), "animated envelope exceeds authoritative artwork envelope")
						_expect(Layout.BOARD_RECT.grow(0.001).encloses(pose.rect), "animation leaks beyond board")
	view.free()


func test_next_cell_never_becomes_a_rendered_current_body() -> void:
	var view = View.new()
	var state: Dictionary = _state("beetle")
	state.next_cell = Vector2i(19, 15)
	view.present(state, "classic")
	view._process(0.7)
	for region in view.geometry_snapshot():
		if region.kind == "actor":
			_expect(region.cell == state.cell and region.body_cells == state.body_cells, "future intent cannot move visible collision geometry")
	view.free()


func test_pause_freezes_clock_gait_and_lifecycle_events() -> void:
	var view = View.new()
	view.present(_state("spider"), "garden")
	view._process(0.08)
	view.set_animations_paused(true)
	var before: Dictionary = view.animation_snapshot()
	view._process(5.0)
	view.present(_state("spider"), "garden")
	_expect(view.animation_snapshot() == before, "pause must freeze clock, particles and per-actor ages exactly")
	view.set_animations_paused(false)
	view._process(0.08)
	_expect(float(view.animation_snapshot().seconds) > float(before.seconds), "resume continues visual time")
	view.free()


func test_invalid_visual_time_does_nothing() -> void:
	var timeline = Timeline.new()
	timeline.synchronize([_state("mine")])
	var before: Dictionary = timeline.diagnostic_snapshot()
	for value in [0.0, -0.1, NAN, INF]:
		timeline.advance(value)
	_expect(timeline.diagnostic_snapshot() == before, "invalid delta cannot affect particles or clock")


func test_initial_arrival_and_repeated_present_do_not_restart() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("mine")
	timeline.synchronize([state])
	_expect(_events(timeline, "arrival") == 1, "one initial materialization")
	timeline.advance(0.12)
	for index in range(8):
		timeline.synchronize([state])
	_expect(_events(timeline, "arrival") == 1 and is_equal_approx(timeline.tracks["mine/0"].age, 0.12), "snapshot refresh may not restart spawn")


func test_second_actor_keeps_independent_age_and_departure() -> void:
	var timeline = Timeline.new()
	var first: Dictionary = _state("laser")
	var second: Dictionary = _state("laser", Vector2i(18, 8))
	timeline.synchronize([first])
	timeline.advance(0.2)
	timeline.synchronize([first, second])
	_expect(is_equal_approx(timeline.tracks["laser/0"].age, 0.2) and timeline.tracks["laser/1"].age == 0.0, "reinforcement gets its own arrival")
	timeline.synchronize([first])
	_expect(timeline.tracks.size() == 1 and _events(timeline, "departure") == 1, "removed reinforcement leaves a finite departure cue")


func test_teleport_particles_only_after_committed_position() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("teleport")
	timeline.synchronize([state])
	timeline.advance(0.4)
	state.phase = "teleport_warning"
	state.teleport_target = Vector2i(18, 15)
	timeline.synchronize([state])
	_expect(_events(timeline, "departure") == 0 and timeline.tracks["teleport/0"].cell == state.cell, "telegraph cannot dissolve or move current lethal body")
	state.cell = state.teleport_target
	state.body_cells = [state.cell]
	state.phase = "active"
	timeline.synchronize([state])
	_expect(_events(timeline, "arrival") == 1 and _events(timeline, "departure") == 1, "confirmed teleport has distinct old/new particle cues")


func test_attack_cue_uses_actual_phase_transitions() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("laser")
	timeline.synchronize([state])
	state.phase = "attack_warning"
	timeline.synchronize([state])
	_expect(timeline.sample(state, "laser/0").preparing and _events(timeline, "cast") == 0, "charge does not execute the attack")
	state.phase = "attack_active"
	timeline.synchronize([state])
	_expect(_events(timeline, "cast") == 1 and timeline.sample(state, "laser/0").attack == 1.0, "actual execution triggers feedback")
	timeline.synchronize([state])
	_expect(_events(timeline, "cast") == 1, "repeated attack snapshot cannot repeat burst")


func test_new_fields_trigger_casting_but_remaining_time_does_not() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("arsonist")
	timeline.synchronize([state])
	timeline.advance(0.4)
	state.effect_cells.append({"cell": Vector2i(5, 8), "kind": "fire", "phase": "warning", "remaining": 0.8})
	timeline.synchronize([state])
	_expect(timeline.sample(state, "arsonist/0").attack == 1.0, "new fire telegraph drives authored flame attack")
	timeline.advance(0.1)
	state.effect_cells[0].remaining = 0.7
	timeline.synchronize([state])
	_expect(timeline.tracks["arsonist/0"].attack_age > 0.09, "remaining time cannot restart casting every frame")


func test_bomb_burst_starts_when_countdown_body_disappears() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("bomb")
	state.erase("body_lethal")
	timeline.synchronize([state])
	state.phase = "explosion"
	timeline.synchronize([state])
	_expect(_events(timeline, "burst") == 1 and timeline.tracks.is_empty(), "explosion uses finite particles after actual countdown body removal")
	timeline.synchronize([state])
	_expect(_events(timeline, "burst") == 1, "explosion cannot add particles every snapshot")


func test_creature_ids_keep_independent_lifecycle() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("summoner")
	state.creatures = [{"id": 11, "cell": Vector2i(4, 4), "phase": "active"}]
	timeline.synchronize([state])
	timeline.advance(0.15)
	state.creatures.append({"id": 12, "cell": Vector2i(6, 6), "phase": "active"})
	timeline.synchronize([state])
	_expect(timeline.tracks.has("summoner/0/creature/11") and timeline.tracks.has("summoner/0/creature/12"), "stable creature identity")
	_expect(timeline.tracks["summoner/0/creature/11"].age > 0.1 and timeline.tracks["summoner/0/creature/12"].age == 0.0, "independent creature clocks")
	state.creatures.pop_front()
	timeline.synchronize([state])
	_expect(not timeline.tracks.has("summoner/0/creature/11") and timeline.tracks.has("summoner/0/creature/12"), "expiration only removes its own track")


func test_warning_creatures_never_count_as_active_visual_bodies() -> void:
	var timeline = Timeline.new()
	var state: Dictionary = _state("summoner")
	state.creatures = [{"id": 1, "cell": Vector2i(2, 3), "phase": "warning"}]
	timeline.synchronize([state])
	_expect(timeline.tracks.size() == 1, "warning creates no false active creature")
	state.creatures[0].phase = "active"
	timeline.synchronize([state])
	_expect(timeline.tracks.size() == 2, "real activation gets materialization")


func test_food_feedback_only_affects_actual_competitor_cell() -> void:
	var timeline = Timeline.new()
	timeline.synchronize([_state("thief"), _state("shadow_snake", Vector2i(16, 8))])
	timeline.food(Vector2i(3, 3))
	_expect(timeline.tracks["thief/0"].food_age == 60.0, "no invented eating")
	timeline.food(Vector2i(8, 8))
	_expect(timeline.tracks["thief/0"].food_age == 0.0 and timeline.tracks["shadow_snake/1"].food_age == 60.0, "only actual eater has mouth cue")


func test_collision_feedback_survives_cleanup_and_expires() -> void:
	var view = View.new()
	view.present(_state("mine"), "classic")
	view.clear()
	var impacts: Array[Vector2i] = [Vector2i(8, 8)]
	view.play_collision_feedback(impacts)
	_expect(view.geometry_snapshot().is_empty() and view.animation_snapshot().events.size() == 1, "death cue works after logical cleanup")
	view._process(0.51)
	_expect(view.animation_snapshot().events.is_empty(), "death cue has finite lifetime")
	view.free()


func test_clear_removes_every_owned_visual_state() -> void:
	var view = View.new()
	view.present(_state("summoner"), "lagoon")
	view._process(0.1)
	view.clear()
	var state: Dictionary = view.animation_snapshot()
	_expect(state.seconds == 0.0 and state.tracks.is_empty() and state.events.is_empty() and view.geometry_snapshot().is_empty(), "round restart clears every animation owner")
	view.free()


func test_particle_and_track_counts_stay_bounded() -> void:
	var timeline = Timeline.new()
	for index in range(100):
		var state: Dictionary = _state("mine", Vector2i(index % 20, 5))
		timeline.synchronize([state])
		timeline.collision([Vector2i(2, 2)])
	_expect(timeline.events.size() <= Timeline.MAX_EVENTS and timeline.tracks.size() <= Timeline.MAX_TRACKS, "bounded event/owner counts under repeated transitions")


func test_large_hitch_expires_cues_without_advancing_model() -> void:
	var view = View.new()
	var source: Dictionary = _state("beetle")
	view.present(source, "paper")
	var before: Array[Dictionary] = view.geometry_snapshot()
	view._process(10000.0)
	_expect(view.animation_snapshot().events.is_empty() and float(view.animation_snapshot().seconds) < 4096.0, "hitch must expire, not accumulate effects")
	_expect(view.geometry_snapshot() == before and source.cell == Vector2i(8, 8), "visual hitch may not advance grid state")
	view.free()
