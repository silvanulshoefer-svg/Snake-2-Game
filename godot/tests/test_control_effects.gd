extends RefCounted
const Rules = preload("res://scripts/core/snake_rules.gd")
const Effects = preload("res://scripts/roguelike/control_effects.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
var failures: Array[String] = []

func run() -> Dictionary:
	var passed: int = 0
	for name in ["test_delay_is_real_and_fifo", "test_queued_before_frost_cannot_bypass",
		"test_capacity_and_reverse_are_preserved", "test_expiry_preserves_pending_turns",
		"test_web_entry_clears_ignores_and_stops_all_segments", "test_adjacent_web_is_ignored_while_stopped_and_immune",
		"test_same_cell_does_not_refresh", "test_clear_and_pause_queue", "test_effects_do_not_mix",
		"test_web_expiry_exactly_starts_complete_immunity", "test_web_immunity_accounts_for_frame_overshoot",
		"test_web_retriggers_after_immunity_on_a_later_entry", "test_web_invalid_time_cannot_change_stop_or_immunity"]:
		var before: int = failures.size()
		call(name)
		if failures.size() == before:
			passed += 1
	return {"passed": passed, "failures": failures}

func check(condition: bool, reason: String) -> void:
	if not condition:
		failures.append("Control effects: " + reason)

func rules_new():
	var rules = Rules.new(24,20,42)
	rules.start_round()
	rules.food = Vector2i.ZERO
	return rules

func test_delay_is_real_and_fifo() -> void:
	var rules = rules_new()
	var effects = Effects.new()
	effects.apply_contacts(rules, {"frost":true})
	check(effects.request_turn(rules, Vector2i.UP), "first frost command accepted")
	check(effects.request_turn(rules, Vector2i.LEFT), "second frost command accepted")
	effects.advance_time(Balance.FROST_TURN_DELAY_SECONDS-0.001,rules)
	effects.step(rules)
	check(rules.snake.direction==Vector2i.RIGHT and rules.queued_turns().size()==2, "no turn before real delay; FIFO retained")
	effects.advance_time(0.001,rules)
	effects.step(rules)
	check(rules.snake.direction==Vector2i.UP and rules.queued_turns()==[Vector2i.LEFT], "first due command exactly once")
	effects.step(rules)
	check(rules.snake.direction==Vector2i.LEFT and rules.queued_turns().is_empty(), "second command on later grid step")

func test_queued_before_frost_cannot_bypass() -> void:
	var rules = rules_new()
	var effects = Effects.new()
	rules.request_turn(Vector2i.DOWN)
	effects.apply_contacts(rules,{"frost":true})
	effects.step(rules)
	check(rules.snake.direction==Vector2i.RIGHT and rules.queued_turns().size()==1, "existing queue receives frost delay too")

func test_capacity_and_reverse_are_preserved() -> void:
	var rules = rules_new()
	var effects = Effects.new()
	effects.apply_contacts(rules,{"frost":true})
	check(not effects.request_turn(rules,Vector2i.LEFT), "direct reverse rejected")
	check(effects.request_turn(rules,Vector2i.UP) and not effects.request_turn(rules,Vector2i.DOWN), "queued-relative reverse rejected")
	check(effects.request_turn(rules,Vector2i.LEFT) and effects.request_turn(rules,Vector2i.DOWN), "three commands fit")
	check(not effects.request_turn(rules,Vector2i.RIGHT) and rules.queued_turns().size()==3, "delay cannot exceed original queue capacity")

func test_expiry_preserves_pending_turns() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.frost_remaining=0.01
	effects.request_turn(rules,Vector2i.UP)
	effects.advance_time(0.01,rules)
	effects.step(rules)
	check(effects.frost_remaining==0.0 and rules.snake.direction==Vector2i.UP, "normal steering returns without losing pending command")

func test_web_entry_clears_ignores_and_stops_all_segments() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.request_turn(rules,Vector2i.UP)
	effects.apply_contacts(rules,{"web":true})
	check(rules.queued_turns().is_empty() and effects.web_remaining>0.0, "active web clears old directions")
	check(not effects.request_turn(rules,Vector2i.DOWN), "stopped input discarded")
	var before: Array[Vector2i] = rules.snake.cells.duplicate()
	effects.step(rules)
	check(rules.snake.direction==Vector2i.RIGHT and rules.snake.cells==before and effects.movement_stopped(), "web freezes every segment and its direction")
	effects.advance_time(Balance.WEB_STOP_SECONDS,rules)
	check(effects.request_turn(rules,Vector2i.UP), "new input accepted after expiry")
	effects.step(rules)
	check(rules.snake.direction==Vector2i.UP and rules.queued_turns().is_empty(), "no discarded direction replayed")

func test_adjacent_web_is_ignored_while_stopped_and_immune() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true})
	effects.advance_time(0.1,rules)
	rules.snake.cells[0] += Vector2i.RIGHT
	effects.apply_contacts(rules,{"web":true})
	check(is_equal_approx(effects.web_remaining,Balance.WEB_STOP_SECONDS-0.1), "an adjacent field cannot extend an existing stop")
	effects.advance_time(effects.web_remaining,rules)
	rules.snake.cells[0] += Vector2i.RIGHT
	effects.apply_contacts(rules,{"web":true})
	check(not effects.movement_stopped() and is_equal_approx(effects.web_immunity_remaining,Balance.WEB_IMMUNITY_SECONDS), "an adjacent field cannot bypass post-stop immunity")

func test_same_cell_does_not_refresh() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true,"frost":true})
	effects.advance_time(0.1,rules)
	var frost:float=effects.frost_remaining
	var web:float=effects.web_remaining
	effects.apply_contacts(rules,{"web":true,"frost":true})
	check(effects.frost_remaining==frost and effects.web_remaining==web, "frame polling cannot refresh status infinitely")

func test_clear_and_pause_queue() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"frost":true})
	effects.request_turn(rules,Vector2i.UP)
	effects.clear_pending(rules)
	check(rules.queued_turns().is_empty() and effects.frost_remaining>0.0, "pause drops input without advancing effect")
	effects.clear(rules)
	check(effects.frost_remaining==0.0 and effects.web_remaining==0.0 and effects.web_immunity_remaining==0.0, "round/death reset clears all effects including immunity")
	effects.request_turn(rules,Vector2i.DOWN)
	effects.step(rules)
	check(rules.snake.direction==Vector2i.DOWN, "no stale readiness after reset")

func test_effects_do_not_mix() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"frost":true})
	effects.request_turn(rules,Vector2i.UP)
	effects.apply_contacts(rules,{"web":true})
	check(rules.queued_turns().is_empty() and effects.frost_remaining>0.0 and effects.web_remaining>0.0, "web clears delayed inputs with separate timers")
	effects.advance_time(Balance.WEB_STOP_SECONDS,rules)
	check(effects.web_remaining==0.0 and effects.frost_remaining>0.0, "expiring web does not erase frost")

func test_web_expiry_exactly_starts_complete_immunity() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true})
	check(is_equal_approx(effects.web_remaining,0.75), "default stop is exactly the requested 0.75 seconds")
	effects.advance_time(Balance.WEB_STOP_SECONDS-0.00001,rules)
	check(effects.movement_stopped() and effects.web_immunity_remaining==0.0, "immunity cannot run while stop is still active")
	effects.advance_time(0.00001,rules)
	check(not effects.movement_stopped() and effects.web_remaining==0.0 and is_equal_approx(effects.web_immunity_remaining,Balance.WEB_IMMUNITY_SECONDS), "exact expiry grants all configured immunity")

func test_web_immunity_accounts_for_frame_overshoot() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true})
	effects.advance_time(Balance.WEB_STOP_SECONDS+0.1,rules)
	check(not effects.movement_stopped() and is_equal_approx(effects.web_immunity_remaining,Balance.WEB_IMMUNITY_SECONDS-0.1), "time after stop expiry must consume only the corresponding immunity remainder")
	effects.advance_time(Balance.WEB_IMMUNITY_SECONDS,rules)
	check(effects.web_immunity_remaining==0.0, "immunity itself expires instead of sticking forever")

func test_web_retriggers_after_immunity_on_a_later_entry() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true})
	effects.advance_time(Balance.WEB_STOP_SECONDS+Balance.WEB_IMMUNITY_SECONDS,rules)
	effects.apply_contacts(rules,{"web":true})
	check(not effects.movement_stopped(), "remaining on the same cell cannot immediately restick after immunity")
	effects.step(rules)
	effects.apply_contacts(rules,{"web":true})
	check(effects.movement_stopped() and is_equal_approx(effects.web_remaining,Balance.WEB_STOP_SECONDS), "a fresh later net entry can stop the Snake after immunity")

func test_web_invalid_time_cannot_change_stop_or_immunity() -> void:
	var rules=rules_new()
	var effects=Effects.new()
	effects.apply_contacts(rules,{"web":true})
	for delta: float in [0.0,-1.0,NAN,INF,-INF]:
		effects.advance_time(delta,rules)
	check(is_equal_approx(effects.web_remaining,Balance.WEB_STOP_SECONDS) and effects.web_immunity_remaining==0.0, "invalid deltas cannot advance or corrupt the stop")
	effects.advance_time(Balance.WEB_STOP_SECONDS,rules)
	for delta: float in [0.0,-1.0,NAN,INF,-INF]:
		effects.advance_time(delta,rules)
	check(not effects.movement_stopped() and is_equal_approx(effects.web_immunity_remaining,Balance.WEB_IMMUNITY_SECONDS), "invalid deltas cannot corrupt post-stop immunity")
