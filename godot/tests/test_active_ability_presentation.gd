extends RefCounted
const Board = preload("res://scripts/presentation/board_view.gd")
const Art = preload("res://scripts/presentation/active_ability_art.gd")
const HUD = preload("res://scripts/ui/ability_status_view.gd")
const Router = preload("res://scripts/input/input_router.gd")
const Catalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Timeline = preload("res://scripts/presentation/enemy_animation_timeline.gd")
const EnemyView = preload("res://scripts/presentation/enemy_view.gd")
var _passed := 0
var _failures: Array[String] = []
var _case: String
var _received: Array[StringName] = []


func run(tree: SceneTree) -> Dictionary:
	for method in ["test_ghost_interpolates_and_rejects_board_seam", "test_effects_bounded_detached_reset_and_pause", "test_rewind_interpolation_preserves_food_length_and_portal_seams", "test_enemy_body_clock_stops_frozen_animation", "test_thaw_effect_is_bounded_and_reset"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if _failures.size() == before: _passed += 1
	for method in ["test_number_bindings_echo_pause_menu_and_shift", "test_seven_fixed_slots_locked_reserved_and_countdown", "test_compact_and_sidebar_slots_and_passives_fit"]:
		_case = method
		var before: int = _failures.size()
		await call(method, tree)
		if _failures.size() == before: _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Active ability presentation / %s: %s" % [_case, message])


func test_ghost_interpolates_and_rejects_board_seam() -> void:
	_expect(Art.ghost_opacity({"active": true, "fade": 0.0}) == 1.0, "active production ghost remains visible while its separate end-fade timer is zero")
	_expect(Art.ghost_opacity({"active": false, "fade": 0.5, "remaining": 0.0}) == 0.5, "expired ghost dissolves smoothly after its lifetime has reached zero")
	var ghost := {"cells": [Vector2i(4, 5), Vector2i(3, 5)], "previous": [Vector2i(3, 5), Vector2i(2, 5)], "progress": 0.5}
	var points: PackedVector2Array = Art.ghost_positions(ghost)
	_expect(points[0].is_equal_approx(Layout.cell_center(Vector2i(3, 5)) + Vector2(Layout.CELL_SIZE * 0.5, 0)), "ghost movement uses the same smooth previous/current cell midpoint")
	ghost.cells = [Vector2i(Layout.COLUMNS - 1, 5)]
	ghost.previous = [Vector2i(0, 5)]
	_expect(Art.ghost_positions(ghost)[0] == Layout.cell_center(Vector2i(Layout.COLUMNS - 1, 5)), "discontinuity never draws an interpolated ghost across the board")
	ghost.cells = []
	for index in range(300): ghost.cells.append(Vector2i(index % Layout.COLUMNS, index / Layout.COLUMNS))
	_expect(Art.ghost_positions(ghost).size() == Art.MAX_GHOST_SEGMENTS, "malformed/large ghost snapshot geometry is explicitly bounded")


func test_effects_bounded_detached_reset_and_pause() -> void:
	var board = Board.new()
	var state := {"ghost": {"active": true, "cells": [Vector2i(2, 3)]}}
	board.set_new_ability_state(state)
	state.ghost.cells[0] = Vector2i(9, 9)
	_expect(board._new_ability_state.ghost.cells[0] == Vector2i(2, 3), "nested presentation state is detached")
	for index in range(100): board.play_ability_effect("shock_wave", Vector2i(3, 4), 7)
	_expect(board._new_ability_events.size() == Art.MAX_EVENTS, "only the twelve most recent finite effects are retained")
	board.set_animations_paused(true)
	board._process(0.3)
	_expect(board._new_ability_events[0].age == 0.0, "pause stops effect particles and wave age")
	board.set_animations_paused(false)
	board._process(1.0)
	_expect(board._new_ability_events.is_empty(), "all finished effects retire without nodes or tweens")
	var rules = Rules.new(345)
	rules.start_round()
	board.play_ability_effect("phoenix", Vector2i(3, 4))
	board.reset_visuals(rules)
	_expect(board._new_ability_events.is_empty() and board._new_ability_state.is_empty(), "round reset clears ghost, tint and transient events")
	board.free()


func test_rewind_interpolation_preserves_food_length_and_portal_seams() -> void:
	var rules = Rules.new(Layout.COLUMNS, Layout.ROWS, 546)
	rules.start_round()
	var last_column: int = rules.board.columns - 1
	rules.snake.cells.assign([Vector2i(last_column, 5), Vector2i(last_column - 1, 5), Vector2i(last_column - 2, 5)])
	var board = Board.new()
	board.reset_visuals(rules)
	var food: Vector2i = rules.food
	var target := {"cells": [Vector2i(0, 5), Vector2i(last_column, 5), Vector2i(last_column - 1, 5)], "direction": Vector2i.LEFT}
	board.present_rewind(rules, target, 0.5)
	_expect(board._cells.size() == 3 and rules.snake.cells[0] == Vector2i(last_column, 5), "render-only rewind changes no logical body or length")
	_expect(board._food == food and board.growth_effects.is_empty() and board._apple_collections.is_empty(), "rewind neither restores food nor generates collection/growth effects")
	for path in board.portal_paths():
		for index in range(1, path.size()):
			_expect(path[index].distance_to(path[index - 1]) <= Layout.CELL_SIZE * (board._cells.size() + 1),
				"rewind reuses portal split paths without a long cross-board line")
	board.free()


func test_enemy_body_clock_stops_frozen_animation() -> void:
	var timeline = Timeline.new()
	var actor := {"enemy_id": "beetle", "phase": "active", "cell": Vector2i(3, 4), "body_lethal": true, "ability_frozen": true, "ability_speed": 0.0, "time": 4.5}
	timeline.synchronize([actor])
	var before: Dictionary = timeline.sample(actor, "beetle/0")
	timeline.advance(0.5)
	var after: Dictionary = timeline.sample(actor, "beetle/0")
	_expect(before == after, "all body gait/timer sample fields remain fixed during frost")
	actor.ability_frozen = false
	actor.ability_speed = 0.5
	timeline.synchronize([actor])
	timeline.advance(0.5)
	_expect(is_equal_approx(timeline.tracks["beetle/0"].age, 0.25), "the per-actor timer advances at half speed exactly once")
	actor.time = 4.75
	_expect(timeline.sample(actor, "beetle/0").seconds == 4.75, "normal body decorations consume the authoritative scaled actor clock")


func test_thaw_effect_is_bounded_and_reset() -> void:
	var view = EnemyView.new()
	var actor := {"enemy_id": "beetle", "phase": "active", "cell": Vector2i(3, 4), "body_cells": [Vector2i(3, 4)], "body_lethal": true, "ability_frozen": true}
	view.present(actor, "classic")
	actor.ability_frozen = false
	view.present(actor, "classic")
	_expect(view._thaw_events.size() == 1 and view._thaw_events[0].kind == "thaw", "one ice-breaking cue is generated when freeze ends")
	view.set_animations_paused(true)
	view._process(1.0)
	_expect(view._thaw_events[0].age == 0.0, "thaw cue pauses with the rest of the game")
	view.set_animations_paused(false)
	view._process(1.0)
	_expect(view._thaw_events.is_empty(), "ice fragments expire")
	view.clear()
	_expect(view._ability_ice.is_empty(), "round clear retires all frozen appearance state")
	view.free()


func test_number_bindings_echo_pause_menu_and_shift(tree: SceneTree) -> void:
	var router = Router.new()
	tree.root.add_child(router)
	router.ability_requested.connect(func(id: StringName): _received.append(id))
	router.playing = true
	var event := InputEventKey.new()
	event.pressed = true
	for key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6]:
		event.keycode = key
		router._unhandled_key_input(event)
	_expect(_received.size() == 12 and _received[0] == &"frost_wave" and _received[5] == &"doppelganger", "number row and keypad directly select all six fixed IDs")
	for key in [KEY_7, KEY_KP_7, KEY_SHIFT]:
		event.keycode = key
		router._unhandled_key_input(event)
	_expect(_received.size() == 12, "reserved seven and burrow Shift never emit another active ability")
	event.keycode = KEY_1
	event.echo = true
	router._unhandled_key_input(event)
	event.echo = false
	router.playing = false
	for pause in [false, true]:
		router.paused = pause
		router._unhandled_key_input(event)
	_expect(_received.size() == 12, "echo, pause and menu/shop gates reject ability input")
	router.queue_free()
	await tree.process_frame


func _state() -> Dictionary:
	var result := {"slots": [], "phoenix": {"level": 3, "charges": 1, "max_charges": 2}, "shield_level": 3, "shield_charges": 1, "portal_level": 4, "portal_unlimited": true, "burrow_level": 4, "burrow_active": true, "burrow_remaining_seconds": 3.2, "burrow_remaining_uses": 2, "burrow_max_uses": 3}
	for id in Catalog.slot_ids(): result.slots.append({"id": id, "level": 3 if not id.is_empty() else 0, "rarity": "rare" if result.slots.size() < 2 else "epic" if result.slots.size() < 4 else "legendary", "charges": 1, "max_charges": 2, "active": false})
	return result


func test_seven_fixed_slots_locked_reserved_and_countdown(tree: SceneTree) -> void:
	var hud = HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame
	var state: Dictionary = _state()
	hud.present(state)
	_expect(hud.visible and hud._slot_names.size() == 7 and "FREI" in hud._slot_names[6].text and "Reserviert" in hud._slot_status[6].text, "all seven slots are fixed and the last remains reserved")
	state.slots[0].level = 0
	state.slots[1].active = true
	state.slots[1].remaining = 3.7
	hud.present(state)
	_expect(hud._slot_status[0].text == "Gesperrt" and "3.7 s" in hud._slot_status[1].text, "unowned abilities lock while active countdown updates immediately")
	state.slots[1].active = false
	state.slots[1].cooldown = 19.9
	hud.present(state)
	_expect("19.9 s" in hud._slot_status[1].text and "1/2" in hud._phoenix.text, "cooldown and passive run-wide revival charge counter remain visible")
	hud.queue_free()
	await tree.process_frame


func test_compact_and_sidebar_slots_and_passives_fit(tree: SceneTree) -> void:
	var hud = HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame
	for compact in [true, false]:
		hud.compact = compact
		hud.size = Vector2(656 if compact else 224, 112 if compact else 290)
		hud.present(_state())
		for rect in hud._slot_rects: _expect(Rect2(Vector2.ZERO, hud.size).encloses(rect), "every slot is inside the responsive panel")
		for label in [hud._shield, hud._portal, hud._burrow, hud._phoenix]: _expect(label.get_rect().end.y <= hud.size.y, "existing passive indicators fit below active slots")
		_expect(not hud._progress.get_rect().intersects(hud._portal.get_rect()), "shield recharge indicator remains separate from portal text")
		for index in range(7):
			for other in range(index + 1, 7): _expect(not hud._slot_rects[index].intersects(hud._slot_rects[other]), "fixed slots never overlap")
	hud.queue_free()
	await tree.process_frame
