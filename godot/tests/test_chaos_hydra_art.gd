extends RefCounted
## Raster/presentation contracts; native alpha/pixel QA runs separately.

const View = preload("res://scripts/presentation/enemy_view.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Art = preload("res://scripts/presentation/chaos_hydra_art.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run(_tree: SceneTree) -> Dictionary:
	for method in ["test_six_authored_final_boss_identities", "test_four_parts_have_twenty_eight_actual_cells",
		"test_decorative_necks_do_not_fill_empty_collision_space", "test_hazards_and_units_match_supplied_cells",
		"test_view_cannot_activate_or_extend_attack_lifetimes", "test_head_turns_inside_fixed_current_footprint",
		"test_intro_has_no_invented_collision", "test_pause_freezes_all_hydra_clocks",
		"test_finish_is_harmless_and_finite", "test_new_round_and_clear_remove_final_boss_state",
		"test_phase_feedback_is_once_and_time_is_validated", "test_partial_outside_parts_are_rejected",
		"test_finished_root_actor_snapshot_is_independent", "test_boss_ten_keeps_seven_separate_parts"]:
		_case = method
		var count: int = _failures.size()
		call(method)
		if count == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(value: bool, detail: String) -> void:
	if not value: _failures.append("Hydra art / %s: %s" % [_case, detail])


func fixture(stage: int = 1, phase: String = "active") -> Dictionary:
	var core: Dictionary = {"cell": Vector2i(10, 9), "size": Vector2i(4, 4), "heading": Vector2i.UP}
	var heads: Array[Dictionary] = [
		{"id": 1, "role": "destruction", "cell": Vector2i(7, 8), "size": Vector2i(2, 2), "heading": Vector2i.UP, "attack_phase": "warning", "charge_progress": 0.5},
		{"id": 2, "role": "projectile", "cell": Vector2i(11, 5), "size": Vector2i(2, 2), "heading": Vector2i.UP, "attack_phase": "warning", "charge_progress": 0.6},
		{"id": 3, "role": "summon", "cell": Vector2i(15, 8), "size": Vector2i(2, 2), "heading": Vector2i.UP, "attack_phase": "active", "charge_progress": 0.0}]
	var cells: Array[Vector2i] = Art.part_cells(core, Vector2i(4, 4))
	for head in heads: cells.append_array(Art.part_cells(head, Vector2i(2, 2)))
	return {"enemy_id": "chaos_hydra", "phase": phase, "boss_phase": stage, "cell": core.cell,
		"core": core, "heads": heads, "body_cells": cells, "body_cells_union": cells.duplicate(),
		"body_lethal": phase == "active", "intro_progress": 0.6, "finish_progress": 0.0,
		"warning_cells": [], "danger_cells": cells.duplicate() if phase == "active" else [],
		"effect_cells": [], "attacks": [], "projectiles": [], "summons": [], "blocks": []}


func actors(view) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for region in view.geometry_snapshot():
		if String(region.kind) == "actor": result.append(region)
	return result


func test_six_authored_final_boss_identities() -> void:
	var designs: Dictionary = {}
	for world in Catalog.BACKGROUND_IDS:
		var a: Dictionary = Catalog.appearance("chaos_hydra", world)
		designs[a.design] = true
		_expect(a.enemy_label == "Chaos-Hydra" and a.background_id == world, "metadata " + world)
	_expect(designs.size() == 6 and not designs.has("themed_core"), "six different authored shapes")
	_expect(Catalog.ENEMY_IDS.size() == 18 and Catalog.BOSS_IDS == ["machine_worm", "chaos_hydra"], "normal roster unchanged")


func test_four_parts_have_twenty_eight_actual_cells() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	var parts: Array[Dictionary] = actors(view)
	_expect(parts.size() == 4, "one core and three heads")
	var union: Dictionary = {}
	for part in parts:
		var size: int = 16 if part.role == "core" else 4
		_expect(part.body_cells.size() == size, "complete part footprint")
		_expect(Layout.BOARD_RECT.encloses(part.body_rect), "part stays in board")
		for cell in part.body_cells: union[cell] = true
	_expect(union.size() == 28 and union.size() == state.body_cells_union.size(), "exact union")
	view.free()


func test_decorative_necks_do_not_fill_empty_collision_space() -> void:
	var view = View.new()
	view.present(fixture(), "garden")
	var between: Vector2 = Layout.cell_center(Vector2i(9, 8))
	_expect(view.actor_visual_bounds().has_point(between), "large overall bounding box")
	for part in actors(view): _expect(not (part.body_rect as Rect2).has_point(between), "neck space has no collision rectangle")
	view.free()


func test_hazards_and_units_match_supplied_cells() -> void:
	var state: Dictionary = fixture(3)
	state.effect_cells = [{"kind": "hydra_area", "cell": Vector2i(1, 2), "phase": "warning"},
		{"kind": "hydra_block", "cell": Vector2i(Layout.COLUMNS - 2, Layout.ROWS - 2), "phase": "active"}]
	state.projectiles = [{"id": 1, "cell": Vector2i(3, 4), "heading": Vector2i(1, 1)}]
	state.summons = [{"id": 2, "cell": Vector2i(Layout.COLUMNS - 4, Layout.ROWS - 4), "heading": Vector2i.LEFT}]
	var view = View.new()
	view.present(state, "dusk")
	var regions: Array[Dictionary] = view.geometry_snapshot()
	_expect(regions.size() == 8, "only four supplied hazard/unit regions")
	_expect(regions[0].kind == "warning" and regions[1].kind == "danger", "warning uses model state")
	_expect(regions[2].kind == "projectile" and regions[3].kind == "creature", "each unit separate")
	for index in range(4): _expect(regions[index].rect.size == Vector2.ONE * Layout.CELL_SIZE, "normal unit raster")
	view.free()


func test_view_cannot_activate_or_extend_attack_lifetimes() -> void:
	var state: Dictionary = fixture(3)
	state.effect_cells = [{"kind": "hydra_area", "cell": Vector2i(1, 2), "phase": "warning", "remaining": 0.1}]
	var prior: Dictionary = state.duplicate(true)
	var view = View.new()
	view.present(state, "lagoon")
	view._process(7.0)
	_expect(view.geometry_snapshot()[0].kind == "warning", "visual clock cannot activate")
	_expect(state == prior, "snapshot supplied by model unchanged")
	state.effect_cells = []
	view.present(state, "lagoon")
	_expect(view.geometry_snapshot().size() == 4, "model expiry immediately removes field")
	view.free()


func test_head_turns_inside_fixed_current_footprint() -> void:
	var state: Dictionary = fixture()
	state.heads[0].heading = Vector2i.RIGHT
	var view = View.new()
	view.present(state, "classic")
	state.heads[0].heading = Vector2i.DOWN
	state.heads[0].cell += Vector2i.RIGHT
	view.present(state, "classic")
	view._process(0.08)
	var head: Dictionary = actors(view)[1]
	_expect(float(head.visual_angle) > 0 and float(head.visual_angle) < PI * 0.5, "smooth independent turn")
	_expect(head.cell == state.heads[0].cell and head.body_rect == Art.part_rect(state.heads[0], Vector2i(2, 2)), "movement commits immediately on actual raster")
	view._process(0.2)
	_expect(is_equal_approx(float(actors(view)[1].visual_angle), PI * 0.5), "turn completes")
	view.free()


func test_intro_has_no_invented_collision() -> void:
	var view = View.new()
	view.present(fixture(1, "intro"), "starlight")
	_expect(actors(view).size() == 4, "four independent intro parts")
	for part in actors(view): _expect(not part.state.body_lethal, "intro harmless")
	view.free()


func test_pause_freezes_all_hydra_clocks() -> void:
	var view = View.new()
	view.present(fixture(3), "paper")
	view._process(0.13)
	view.set_animations_paused(true)
	var before: Dictionary = view.animation_snapshot()
	view._process(5.0)
	_expect(before == view.animation_snapshot(), "idle, neck, phase and head clocks frozen")
	view.set_animations_paused(false)
	view.present_boss_finish(fixture(3), "paper")
	view._process(0.2)
	view.set_animations_paused(true)
	before = view.animation_snapshot()
	view._process(5.0)
	_expect(before == view.animation_snapshot() and actors(view).size() == 4, "final dissolution pauses")
	view.free()


func test_finish_is_harmless_and_finite() -> void:
	var state: Dictionary = fixture(3)
	state.effect_cells = [{"kind": "hydra_block", "cell": Vector2i.ZERO, "phase": "active"}]
	state.projectiles = [{"cell": Vector2i(2, 2)}]
	state.summons = [{"cell": Vector2i(3, 3)}]
	var view = View.new()
	view.present_boss_finish(state, "classic")
	_expect(view.geometry_snapshot().size() == 4 and not view._hydra_state().body_lethal, "finish strips every hazard")
	view._process(1.19)
	_expect(actors(view).size() == 4, "bounded final image persists")
	view._process(0.02)
	_expect(view.geometry_snapshot().is_empty() and view._hydra_turns.is_empty(), "no next round required for cleanup")
	view.free()


func test_new_round_and_clear_remove_final_boss_state() -> void:
	var view = View.new()
	view.present_boss_finish(fixture(3), "classic")
	view.present({"enemy_id": "mine", "phase": "active", "cell": Vector2i(5, 5), "body_lethal": true}, "classic")
	view._process(3)
	_expect(actors(view).size() == 1 and not view.animation_snapshot().has("hydra_turns"), "old finish cannot erase next enemy")
	view.clear()
	_expect(view.geometry_snapshot().is_empty() and view._hydra_turns.is_empty(), "clear owns all tracks")
	view.free()


func test_phase_feedback_is_once_and_time_is_validated() -> void:
	var view = View.new()
	var state: Dictionary = fixture()
	view.present(state, "classic")
	view._process(0.5)
	var before: Dictionary = view.animation_snapshot()
	for delta in [NAN, INF, -1.0, 0.0]: view._process(delta)
	_expect(before == view.animation_snapshot(), "bad time cannot corrupt tracks")
	state.boss_phase = 2
	view.present(state, "classic")
	_expect(view.animation_snapshot().hydra_phase_age == 0.0, "phase resets once")
	view._process(0.1)
	view.present(state, "classic")
	_expect(is_equal_approx(float(view.animation_snapshot().hydra_phase_age), 0.1), "repeat snapshot does not restart flash")
	view.free()


func test_partial_outside_parts_are_rejected() -> void:
	var state: Dictionary = fixture()
	state.core.cell = Vector2i(22, 19)
	state.heads = [{"id": 1, "cell": Vector2i(23, 19), "role": "destruction"}]
	var view = View.new()
	view.present(state, "classic")
	_expect(view.geometry_snapshot().is_empty(), "outside partial parts never rendered as smaller hitboxes")
	view.free()


func test_finished_root_actor_snapshot_is_independent() -> void:
	var state: Dictionary = fixture(3)
	var root_state: Dictionary = state.duplicate(true)
	root_state.actors = [state.duplicate(true)]
	var before: Dictionary = root_state.duplicate(true)
	var view = View.new()
	view.present_boss_finish(root_state, "garden")
	view._process(0.6)
	_expect(root_state == before and actors(view).size() == 4, "director input unchanged during celebration")
	view.free()


func test_boss_ten_keeps_seven_separate_parts() -> void:
	var prior_fixture = load("res://tests/test_machine_worm_art.gd").new()
	var view = View.new()
	view.present(fixture(3), "classic")
	view.present(prior_fixture.fixture(2), "classic")
	_expect(actors(view).size() == 7 and view._hydra_turns.is_empty(), "worm still uses its own segmented renderer")
	_expect(view.animation_snapshot().has("boss_turns") and not view.animation_snapshot().has("hydra_turns"), "worm turn and phase state stay separate")
	view.free()
