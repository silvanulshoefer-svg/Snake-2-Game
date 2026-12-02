extends RefCounted
## Presentation contracts: model reservations remain untouched, while only
## genuine attack/spawn/teleport fields appear on the board.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Normal = preload("res://tests/test_enemy_animation.gd")
const Worm = preload("res://tests/test_machine_worm_art.gd")
const Hydra = preload("res://tests/test_chaos_hydra_art.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_all_normal_bodies_and_next_tiles_have_no_grid_overlay",
		"test_all_six_worlds_keep_the_same_actor_geometry",
		"test_model_reservations_are_not_modified",
		"test_committed_movement_still_interpolates",
		"test_normal_spawn_warnings_are_preserved",
		"test_teleport_destination_warnings_are_preserved",
		"test_special_attack_warning_includes_every_announced_cell",
		"test_rammer_warning_corridor_survives_charging",
		"test_active_laser_keeps_its_complete_line_including_source",
		"test_active_electric_discharge_includes_all_36_cells",
		"test_bomb_countdown_and_explosion_keep_the_complete_square",
		"test_lingering_attack_fields_survive_normal_body_filtering",
		"test_one_actor_cannot_hide_another_actors_warning",
		"test_overlapping_danger_fields_keep_all_source_states",
		"test_active_summoner_creatures_have_no_body_or_next_overlay",
		"test_creature_spawn_warning_survives_coincident_next_reservation",
		"test_hydra_servant_body_and_next_effects_are_not_attack_fields",
		"test_hydra_new_summon_attack_survives_a_coincident_servant_step",
		"test_both_bosses_keep_special_attack_geometry",
		"test_both_bosses_keep_interpolated_bodies_without_grid_cues",
		"test_pause_freezes_filtered_geometry_and_motion"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Enemy warning visuals / %s: %s" % [_case, detail])


func _state(id: String, at := Vector2i(8, 8)) -> Dictionary:
	var result: Dictionary = Normal.new()._state(id, at)
	result.phase = "active"
	result.step_seconds = 0.4
	result.time = 0.0
	return result


func _cells(view, kind: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for region in view.geometry_snapshot():
		if String(region.kind) == kind and not cells.has(region.cell): cells.append(region.cell)
	return cells


func _regions(view, kind: String) -> Array[Dictionary]:
	var regions: Array[Dictionary] = []
	for region in view.geometry_snapshot():
		if String(region.kind) == kind: regions.append(region)
	return regions


func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size(): return false
	for cell in a:
		if not b.has(cell): return false
	return true


func _square(anchor: Vector2i, size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(size):
		for x in range(size): cells.append(anchor + Vector2i(x, y))
	return cells


func test_all_normal_bodies_and_next_tiles_have_no_grid_overlay() -> void:
	var view = View.new()
	for id in Catalog.ENEMY_IDS:
		var state: Dictionary = _state(id)
		state.next_body_cells = _square(Vector2i(15, 14), 2)
		state.warning_cells = state.next_body_cells.duplicate()
		view.present(state, "classic")
		_expect(_cells(view, "warning").is_empty() and _cells(view, "danger").is_empty(), "ordinary current/next raster overlay removed for " + id)
		_expect(_regions(view, "actor").size() == 1, "the enemy sprite remains " + id)
	view.free()


func test_all_six_worlds_keep_the_same_actor_geometry() -> void:
	var view = View.new()
	for id in Catalog.ENEMY_IDS:
		var state: Dictionary = _state(id)
		for world in Catalog.BACKGROUND_IDS:
			view.present(state, world)
			var actor: Dictionary = _regions(view, "actor")[0]
			_expect(actor.body_cells == state.body_cells, "existing footprint remains " + id + "/" + world)
			_expect(_cells(view, "warning").is_empty() and _cells(view, "danger").is_empty(), "no theme-specific movement overlay " + world)
	view.free()


func test_model_reservations_are_not_modified() -> void:
	var view = View.new()
	var state: Dictionary = _state("summoner")
	state.creatures = [{"id": 11, "phase": "active", "cell": Vector2i(3, 3), "next_cell": Vector2i(4, 3)}]
	state.warning_cells.append(Vector2i(4, 3))
	state.danger_cells.append(Vector2i(3, 3))
	var before: Dictionary = state.duplicate(true)
	view.present(state, "garden")
	view.geometry_snapshot()
	view._process(0.17)
	_expect(state == before and view._snapshot == before, "presentation neither edits caller data nor internal copied model reservations")
	view.free()


func test_committed_movement_still_interpolates() -> void:
	var view = View.new()
	var old: Dictionary = _state("beetle")
	view.present(old, "classic")
	var start: Vector2 = _regions(view, "actor")[0].visual_center
	var current: Dictionary = _state("beetle", old.cell + Vector2i.RIGHT)
	current.time = 0.4
	view.present(current, "classic")
	view._process(0.2)
	var actor: Dictionary = _regions(view, "actor")[0]
	_expect((actor.visual_center as Vector2).is_equal_approx(start.lerp(actor.actor_center, 0.5)), "actual committed edge still reaches its smooth midpoint")
	_expect(actor.body_cells == current.body_cells and _cells(view, "danger").is_empty(), "logical footprint stays current without its red preview")
	view.free()


func test_normal_spawn_warnings_are_preserved() -> void:
	var view = View.new()
	for id in Catalog.ENEMY_IDS:
		var state: Dictionary = _state(id)
		state.phase = "warning"
		state.body_lethal = false
		state.danger_cells = []
		state.warning_cells = state.body_cells.duplicate()
		view.present(state, "classic")
		_expect(_same(_cells(view, "warning"), state.warning_cells), "full harmless materialisation remains " + id)
		_expect(_cells(view, "danger").is_empty(), "spawn creates no new active danger")
	view.free()


func test_teleport_destination_warnings_are_preserved() -> void:
	var view = View.new()
	for id in ["teleport", "gravity_core"]:
		var state: Dictionary = _state(id)
		state.phase = "teleport_warning"
		state.teleport_target = Vector2i(16, 13)
		state.warning_cells = _square(state.teleport_target, 3)
		view.present(state, "lagoon")
		_expect(_same(_cells(view, "warning"), state.warning_cells), "full teleport arrival remains " + id)
		_expect(_cells(view, "danger").is_empty(), "the old body has no raster frame")
	view.free()


func test_special_attack_warning_includes_every_announced_cell() -> void:
	var view = View.new()
	for id in ["electric_beetle", "projectile_hunter", "laser", "rammer"]:
		var state: Dictionary = _state(id)
		state.phase = "attack_warning"
		state.attack_cells = _square(Vector2i(6, 6), 6)
		state.warning_cells = state.attack_cells.duplicate()
		view.present(state, "starlight")
		_expect(_same(_cells(view, "warning"), state.attack_cells), "every announced special-attack tile remains " + id)
		_expect(_cells(view, "danger").is_empty(), "warning is not made active early " + id)
	view.free()


func test_rammer_warning_corridor_survives_charging() -> void:
	var view = View.new()
	var state: Dictionary = _state("rammer")
	state.phase = "charging"
	state.attack_cells = _square(Vector2i(11, 8), 2)
	state.warning_cells = state.attack_cells.duplicate()
	view.present(state, "paper")
	_expect(_same(_cells(view, "warning"), state.attack_cells), "swept assault corridor remains during its moving special attack")
	_expect(_cells(view, "danger").is_empty(), "rammer body has no separate red grid frame")
	view.free()


func test_active_laser_keeps_its_complete_line_including_source() -> void:
	var view = View.new()
	var state: Dictionary = _state("laser")
	state.phase = "attack_active"
	state.danger_cells = []
	for x in range(Layout.COLUMNS): state.danger_cells.append(Vector2i(x, state.cell.y))
	view.present(state, "classic")
	_expect(_same(_cells(view, "danger"), state.danger_cells) and _cells(view, "danger").has(state.cell), "complete active beam includes its emitter tile")
	view.free()


func test_active_electric_discharge_includes_all_36_cells() -> void:
	var view = View.new()
	var state: Dictionary = _state("electric_beetle")
	state.phase = "attack_active"
	state.attack_cells = _square(state.cell - Vector2i(2, 2), 6)
	state.danger_cells = state.attack_cells.duplicate()
	view.present(state, "dusk")
	_expect(_cells(view, "danger").size() == 36 and _same(_cells(view, "danger"), state.attack_cells), "the real discharge restores all four central body tiles as attack cells")
	view.free()


func test_bomb_countdown_and_explosion_keep_the_complete_square() -> void:
	var view = View.new()
	var state: Dictionary = _state("bomb")
	state.phase = "countdown"
	state.urgent = true
	state.warning_cells = _square(state.cell - Vector2i.ONE, 4)
	state.danger_cells = []
	view.present(state, "garden")
	_expect(_same(_cells(view, "warning"), state.warning_cells), "urgent countdown keeps its full 16-tile attack warning")
	state.phase = "explosion"
	state.danger_cells = state.warning_cells.duplicate()
	state.warning_cells = []
	view.present(state, "garden")
	_expect(_cells(view, "danger").size() == 16 and _same(_cells(view, "danger"), state.danger_cells), "active blast retains its center and all outer tiles")
	view.free()


func test_lingering_attack_fields_survive_normal_body_filtering() -> void:
	var view = View.new()
	for kind in ["poison", "fire", "projectile"]:
		var state: Dictionary = _state("arsonist")
		var warning: Vector2i = state.cell + Vector2i(0, 3)
		state.warning_cells.append(warning)
		state.effect_cells = [{"kind": kind, "phase": "active", "cell": state.cell}, {"kind": kind, "phase": "warning", "cell": warning}]
		view.present(state, "classic")
		_expect(_cells(view, "warning") == [warning] and _cells(view, "danger") == [state.cell], "real field still wins over coincident body/movement filtering " + kind)
	view.free()


func test_one_actor_cannot_hide_another_actors_warning() -> void:
	var view = View.new()
	var body: Dictionary = _state("beetle")
	var attack: Dictionary = _state("electric_beetle", Vector2i(3, 3))
	attack.phase = "attack_warning"
	attack.warning_cells = body.body_cells.duplicate()
	for actors in [[body, attack], [attack, body]]:
		view.present({"actors": actors}, "classic")
		_expect(_same(_cells(view, "warning"), body.body_cells), "union is independent of actor order and overlapping body reservations")
	view.free()


func test_overlapping_danger_fields_keep_all_source_states() -> void:
	var view = View.new()
	var first: Dictionary = _state("electric_beetle", Vector2i(8, 8))
	var second: Dictionary = _state("electric_beetle", Vector2i(9, 8))
	for state in [first, second]:
		state.phase = "attack_active"
		state.attack_cells = _square(state.cell - Vector2i(2, 2), 6)
		state.danger_cells = state.attack_cells.duplicate()
	view.present({"actors": [first, second]}, "classic")
	var overlap := Vector2i(7, 7)
	var sources: Array = view._presentation_hazard_cells().danger_sources[overlap]
	_expect(sources.size() == 2 and sources[0] == first and sources[1] == second,
		"overlapping danger cells retain each source in actor order")
	view.free()


func test_active_summoner_creatures_have_no_body_or_next_overlay() -> void:
	var view = View.new()
	var state: Dictionary = _state("summoner")
	state.creatures = [{"id": 7, "phase": "active", "cell": Vector2i(3, 3), "next_cell": Vector2i(4, 3), "heading": Vector2i.RIGHT}]
	state.warning_cells.append(Vector2i(4, 3))
	state.danger_cells.append(Vector2i(3, 3))
	view.present(state, "garden")
	_expect(_cells(view, "warning").is_empty() and _cells(view, "danger").is_empty(), "servant body and step reservations are hidden")
	_expect(_regions(view, "creature").size() == 1, "the moving servant itself remains rendered")
	view.free()


func test_creature_spawn_warning_survives_coincident_next_reservation() -> void:
	var view = View.new()
	var state: Dictionary = _state("summoner")
	var spawn: Dictionary = {"id": 8, "phase": "warning", "cell": Vector2i(4, 3), "next_cell": Vector2i(4, 3)}
	var active: Dictionary = {"id": 7, "phase": "active", "cell": Vector2i(3, 3), "next_cell": Vector2i(4, 3)}
	state.warning_cells.append(spawn.cell)
	for creatures in [[spawn, active], [active, spawn]]:
		state.creatures = creatures
		view.present(state, "classic")
		_expect(_cells(view, "warning") == [spawn.cell], "genuine summon spawn survives coincident next reservations in either order")
	view.free()


func _hydra_servant_state() -> Dictionary:
	var state: Dictionary = Hydra.new().fixture(3)
	state.summons = [{"id": 8, "cell": Vector2i(3, 16), "next_cell": Vector2i(4, 16), "heading": Vector2i.RIGHT}]
	state.effect_cells = [{"kind": "hydra_summon", "phase": "active", "cell": Vector2i(3, 16), "id": 8},
		{"kind": "hydra_summon", "phase": "warning", "cell": Vector2i(4, 16), "id": 8}]
	return state


func test_hydra_servant_body_and_next_effects_are_not_attack_fields() -> void:
	var view = View.new()
	var state: Dictionary = _hydra_servant_state()
	var original: Dictionary = state.duplicate(true)
	view.present(state, "lagoon")
	_expect(_cells(view, "warning").is_empty() and _cells(view, "danger").is_empty(), "snapshot effect entries for an existing servant are no visible raster warning")
	_expect(_regions(view, "creature").size() == 1 and _regions(view, "actor").size() == 4, "servant and four boss parts remain")
	_expect(state == original and view._snapshot == original, "boss model remains untouched")
	view.free()


func test_hydra_new_summon_attack_survives_a_coincident_servant_step() -> void:
	var view = View.new()
	var state: Dictionary = _hydra_servant_state()
	state.attacks = [{"kind": "hydra_summon", "phase": "warning", "future_cells": [Vector2i(4, 16)]}]
	view.present(state, "starlight")
	_expect(_cells(view, "warning") == [Vector2i(4, 16)], "a real new summon attack is still warned on a servant's planned next cell")
	view.free()


func test_both_bosses_keep_special_attack_geometry() -> void:
	var view = View.new()
	for boss in [Worm.new().fixture(3), Hydra.new().fixture(3)]:
		boss.effect_cells = [{"kind": "boss_laser" if boss.enemy_id == "machine_worm" else "hydra_area", "phase": "warning", "cell": Vector2i(2, 2)},
			{"kind": "boss_block" if boss.enemy_id == "machine_worm" else "hydra_block", "phase": "active", "cell": Vector2i(3, 2)}]
		for world in Catalog.BACKGROUND_IDS:
			view.present(boss, world)
			_expect(_cells(view, "warning") == [Vector2i(2, 2)] and _cells(view, "danger") == [Vector2i(3, 2)], "special boss warnings and active fields keep exact geometry on " + world)
	view.free()


func test_both_bosses_keep_interpolated_bodies_without_grid_cues() -> void:
	var view = View.new()
	for boss in [Worm.new().fixture(3), Hydra.new().fixture(3)]:
		view.clear()
		boss.move_seconds = 0.4
		view.present(boss, "classic")
		var before: Array[Dictionary] = _regions(view, "actor")
		if boss.enemy_id == "machine_worm":
			for part in boss.segments: part.cell += Vector2i.RIGHT
			for index in range(boss.head_path.size()):
				boss.head_path[index] += Vector2i.RIGHT
		else:
			boss.core.cell += Vector2i.RIGHT
			for head in boss.heads:
				head.move_seconds = 0.4
				head.cell += Vector2i.RIGHT
		view.present(boss, "classic")
		view._process(0.2)
		var after: Array[Dictionary] = _regions(view, "actor")
		_expect(before.size() == after.size(), "all existing boss bodies remain")
		for index in range(after.size()):
			_expect((after[index].visual_center as Vector2).is_equal_approx((before[index].actor_center as Vector2).lerp(after[index].actor_center, 0.5)), "boss part still interpolates its committed move")
		_expect(_cells(view, "warning").is_empty() and _cells(view, "danger").is_empty(), "boss body movement introduces no raster cue")
	view.free()


func test_pause_freezes_filtered_geometry_and_motion() -> void:
	var view = View.new()
	view.present(_state("electric_beetle"), "classic")
	view._process(0.13)
	view.set_animations_paused(true)
	var geometry: Array[Dictionary] = view.geometry_snapshot()
	var animation: Dictionary = view.animation_snapshot()
	view._process(30.0)
	_expect(view.geometry_snapshot() == geometry and view.animation_snapshot() == animation, "new hazard filtering does not change pause or any independent visual clock")
	view.free()
