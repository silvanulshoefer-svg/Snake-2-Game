extends RefCounted
## Isolated state, inventory, round-clock and existing-enemy test contracts.
const Sandbox = preload("res://scripts/dev/sandbox_state.gd")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Rounds = preload("res://scripts/roguelike/round_manager.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	for method in ["test_inactive_defaults_cannot_affect_a_game", "test_start_and_reset_isolate_all_options",
		"test_valid_game_speeds", "test_invalid_game_speeds_are_rejected", "test_player_speed_range",
		"test_round_and_boolean_setters", "test_twenty_rounds_use_real_enemy_mapping", "test_rounds_support_all_six_worlds",
		"test_snapshots_are_detached", "test_test_round_entry_restarts_and_moves_backward",
		"test_invalid_test_rounds_do_not_mutate", "test_timer_reset_preserves_pause_wallet_and_apples",
		"test_normal_round_progression_stays_gated", "test_sandbox_inventory_apis_are_explicitly_gated",
		"test_mode_boundary_clears_inventory_and_wallet_reference", "test_all_definitions_and_rarities_are_listed",
		"test_later_registered_definition_appears_automatically", "test_catalog_quotes_use_existing_dynamic_prices",
		"test_all_levels_can_be_selected_without_a_wallet", "test_invalid_levels_are_atomic",
		"test_removing_a_product_clears_its_effect", "test_catalog_is_detached", "test_refill_specific_and_all_charges",
		"test_shield_refill_and_regeneration_clock", "test_phoenix_spending_survives_round_jumps_and_upgrades",
		"test_phoenix_explicit_refill_restores_lives", "test_same_and_previous_round_refill_round_abilities",
		"test_active_effect_end_and_cooldown_reset", "test_slow_cooldown_survives_test_round_restart",
		"test_multiple_abilities_use_the_same_runtime", "test_normal_shop_never_receives_infinite_funds",
		"test_normal_shop_and_lifecycle_are_unchanged", "test_manual_spawning_requires_explicit_sandbox",
		"test_manual_spawning_uses_known_bounded_actors", "test_manual_spawn_clear_and_mode_exit",
		"test_ending_director_effects_is_gated_and_selective", "test_ending_all_director_effects_keeps_actors"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(ok: bool, message: String) -> void:
	if not ok: _failures.append("Sandbox domain / %s: %s" % [_case, message])


func _manager():
	var manager = Manager.new(924)
	manager.register_run_power_ups()
	manager.set_sandbox_enabled(true)
	return manager


func _row(manager, id: String, number: int = 1) -> Dictionary:
	for row in manager.sandbox_catalog(number):
		if row.id == id: return row
	return {}


func _rules():
	var rules = Rules.new(24, 20, 44)
	rules.start_round()
	return rules


func test_inactive_defaults_cannot_affect_a_game() -> void:
	var state = Sandbox.new()
	var data: Dictionary = state.snapshot()
	_expect(not data.active and not data.immortal and not data.unlimited_balance, "inactive flags never grant powers")
	_expect(data.game_speed == 1.0 and data.player_speed == 1.0, "normal speed is one")
	_expect(not state.set_immortal(true) and not state.set_game_speed(2.0), "inactive options reject changes")


func test_start_and_reset_isolate_all_options() -> void:
	var state = Sandbox.new()
	_expect(state.start(20) and state.active and state.immortal, "valid test session starts immortal")
	state.set_game_speed(2.0)
	state.set_player_speed(3.0)
	state.set_timer_paused(true)
	state.set_timer_disabled(true)
	state.set_enemies_paused(true)
	state.reset()
	_expect(not state.active and state.game_speed == 1.0 and state.player_speed == 1.0, "exit resets speeds")
	_expect(not state.timer_paused and not state.timer_disabled and not state.enemies_paused, "exit resets pauses")
	_expect(not state.start(0) and not state.start(21) and not state.active, "invalid startup has no effects")


func test_valid_game_speeds() -> void:
	var state = Sandbox.new()
	state.start()
	for value in [0.25, 0.5, 1.0, 1.5, 2.0]:
		_expect(state.set_game_speed(value) and state.game_speed == value, "all five explicit test speeds work")


func test_invalid_game_speeds_are_rejected() -> void:
	var state = Sandbox.new()
	state.start()
	for value in [-1.0, 0.0, 0.3, 3.0, INF, NAN]:
		_expect(not state.set_game_speed(value) and state.game_speed == 1.0, "invalid speed is atomic")


func test_player_speed_range() -> void:
	var state = Sandbox.new()
	state.start()
	for value in [0.25, 0.7, 1.0, 3.0]:
		_expect(state.set_player_speed(value) and state.player_speed == value, "player range accepts independent multipliers")
	for value in [0.24, 3.01, INF, NAN]:
		_expect(not state.set_player_speed(value) and state.player_speed == 3.0, "invalid player speeds do not mutate")
	_expect(state.game_speed == 1.0, "player speed never changes global test speed")


func test_round_and_boolean_setters() -> void:
	var state = Sandbox.new()
	state.start()
	_expect(state.set_round_number(10) and state.round_number == 10, "valid round selection")
	_expect(not state.set_round_number(-1) and not state.set_round_number(21) and state.round_number == 10, "invalid round is rejected")
	_expect(state.set_immortal(false) and not state.immortal, "mortality can be restored immediately")
	_expect(state.set_timer_paused(true) and state.set_enemies_paused(true) and state.set_timer_disabled(true), "independent pause options")
	_expect(state.snapshot().balance_text == "∞", "unlimited currency is explicit text")


func test_twenty_rounds_use_real_enemy_mapping() -> void:
	var state = Sandbox.new()
	var rounds: Array[Dictionary] = state.rounds_snapshot()
	_expect(rounds.size() == Schedule.ROUND_COUNT, "exactly twenty central rounds")
	for index in range(rounds.size()):
		var data: Dictionary = rounds[index]
		_expect(data.round_number == index + 1 and data.duration == Schedule.duration_for(index + 1), "real number and duration")
		_expect(data.enemy_id == Balance.enemy_id_for_round(index + 1) and not data.name.is_empty(), "real enemy label and ID")
	_expect(rounds[9].enemy_id == "machine_worm" and rounds[19].enemy_id == "chaos_hydra", "both real bosses")
	_expect(rounds[17].enemy_id == "gravity_core", "round eighteen is the existing gravity core")


func test_rounds_support_all_six_worlds() -> void:
	var state = Sandbox.new()
	for world in ["classic", "garden", "starlight", "paper", "dusk", "lagoon"]:
		for row in state.rounds_snapshot(world):
			_expect(row.appearance.background_id == world and not row.appearance.design.is_empty(), "central appearance exists for every enemy/world")


func test_snapshots_are_detached() -> void:
	var state = Sandbox.new()
	state.start(10)
	var snapshot: Dictionary = state.snapshot()
	snapshot.immortal = false
	var rounds: Array[Dictionary] = state.rounds_snapshot()
	rounds[9].appearance.enemy_label = "changed"
	_expect(state.immortal and state.rounds_snapshot()[9].name == "Maschinenwurm", "data cannot mutate session or catalog")


func test_test_round_entry_restarts_and_moves_backward() -> void:
	var manager = Rounds.new()
	_expect(manager.start_test_round(20), "direct final boss entry")
	manager.advance_time(12.0)
	_expect(manager.start_test_round(20) and manager.remaining_seconds == 60.0, "restart uses full existing duration")
	_expect(manager.start_test_round(3) and manager.round_number == 3 and manager.remaining_seconds == 20.0, "backward jump uses same round implementation")


func test_invalid_test_rounds_do_not_mutate() -> void:
	var manager = Rounds.new()
	manager.start_run()
	var before: Dictionary = manager.snapshot()
	for number in [-3, 0, 21, 999]:
		_expect(not manager.start_test_round(number) and manager.snapshot() == before, "bad rounds do not change clock or run")


func test_timer_reset_preserves_pause_wallet_and_apples() -> void:
	var manager = Rounds.new()
	_expect(not manager.reset_round_timer(), "idle has no timer")
	manager.start_test_round(12)
	manager.advance_time(13.5)
	manager.collect_apple(5)
	manager.pause()
	_expect(manager.reset_round_timer() and manager.remaining_seconds == 40.0, "paused timer resets")
	_expect(manager.state == Rounds.State.PAUSED and manager.round_apples == 1 and manager.wallet.balance == 5, "pause and wallet stay intact")
	manager.resume()
	manager.advance_time(40.0)
	_expect(not manager.reset_round_timer(), "completed state requires an explicit round restart")


func test_normal_round_progression_stays_gated() -> void:
	var manager = Rounds.new()
	manager.start_run()
	_expect(not manager.start_next_round(), "regular progression still requires completion")
	manager.advance_time(20.0)
	_expect(manager.start_next_round() and manager.round_number == 2, "normal completion still advances once")


func test_sandbox_inventory_apis_are_explicitly_gated() -> void:
	var manager = Manager.new()
	manager.register_run_power_ups()
	_expect(manager.sandbox_catalog(1).is_empty(), "normal mode has no test catalog")
	_expect(not manager.sandbox_set_level(Manager.SHIELD, 3) and not manager.sandbox_refill(), "no normal-mode free inventory mutation")
	_expect(not manager.sandbox_reset_cooldown() and not manager.sandbox_end_effect() and not manager.sandbox_begin_round(1), "all test mutators gated")


func test_mode_boundary_clears_inventory_and_wallet_reference() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.PHOENIX, 3)
	manager.sandbox_begin_round(20)
	_expect(manager.set_sandbox_enabled(false) and manager.owned_snapshot().is_empty(), "leaving drops test powers")
	_expect(manager._wallet == null and not manager._sandbox_enabled and manager._started_round == 0, "no wallet or lifecycle state escapes")
	manager.set_sandbox_enabled(true)
	manager.sandbox_set_level(Manager.FROST, 1)
	manager.reset_run()
	_expect(not manager.sandbox_refill() and manager.owned_snapshot().is_empty(), "general reset also disables sandbox")


func test_all_definitions_and_rarities_are_listed() -> void:
	var manager = _manager()
	var rows: Array[Dictionary] = manager.sandbox_catalog(1)
	_expect(rows.size() == manager.registered_ids().size() and rows.size() == 22, "all twenty_two real products displayed simultaneously")
	var previous: int = -1
	for row in rows:
		var index: int = Rarities.ORDER.find(row.rarity)
		_expect(index >= previous, "rarity groups are in central order")
		previous = index
		for field in ["current_description", "next_description", "next_level", "next_price", "icon_glyph", "max_charges", "active_remaining", "cooldown_remaining"]:
			_expect(row.has(field), "complete UI contract: " + field)


func test_later_registered_definition_appears_automatically() -> void:
	var manager = _manager()
	var definition = Definition.new()
	definition.id = &"future_registered_test_product"
	definition.display_name = "Registered test fixture"
	definition.rarity = "galactic"
	definition.price = 17
	_expect(manager.register_definition(definition), "test definition registers through existing API")
	_expect(_row(manager, String(definition.id)).name == definition.display_name and manager.sandbox_catalog(1).size() == 23, "catalog needs no duplicate product list")


func test_catalog_quotes_use_existing_dynamic_prices() -> void:
	var manager = _manager()
	for number in [1, 5, 10, 20]:
		var row: Dictionary = _row(manager, Manager.SHIELD, number)
		_expect(row.base_price == 6 and row.next_price == Prices.for_round(6, number), "same central dynamic price formula")
	_expect(manager.sandbox_catalog(0).is_empty() and manager.sandbox_catalog(21).is_empty(), "invalid round catalog refused")


func test_all_levels_can_be_selected_without_a_wallet() -> void:
	var manager = _manager()
	for row in manager.sandbox_catalog(20):
		for level in range(1, int(row.max_level) + 1):
			_expect(manager.sandbox_set_level(row.id, level) and manager.ability_level(row.id) == level, "every real upgrade works without spending")
		_expect(not _row(manager, row.id, 20).can_buy, "maximum disables upgrade")
	_expect(manager._wallet == null, "unlimited buying does not synthesize a huge wallet")


func test_invalid_levels_are_atomic() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.SHIELD, 2)
	var before: Array[Dictionary] = manager.owned_snapshot()
	for args in [["unknown", 1], [Manager.SHIELD, -1], [Manager.SHIELD, 4], [Manager.SHIELD, 2]]:
		_expect(not manager.sandbox_set_level(args[0], args[1]) and manager.owned_snapshot() == before, "invalid or unchanged selection is atomic")


func test_removing_a_product_clears_its_effect() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.PREDATOR, 3)
	manager.sandbox_begin_round(1)
	manager.activate_ability(Manager.PREDATOR)
	_expect(manager.sandbox_set_level(Manager.PREDATOR, 0) and not manager.ability_active(Manager.PREDATOR), "level zero removes active state")
	_expect(not manager.can_activate_ability(Manager.PREDATOR) and manager.owned_snapshot().is_empty(), "removed product cannot activate")


func test_catalog_is_detached() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.FROST, 2)
	var row: Dictionary = _row(manager, Manager.FROST)
	row.level = 3
	row.name = "changed"
	_expect(manager.ability_level(Manager.FROST) == 2 and _row(manager, Manager.FROST).name != "changed", "returned catalog is not owned state")


func test_refill_specific_and_all_charges() -> void:
	var manager = _manager()
	for id in [Manager.FROST, Manager.SHOCK, Manager.LUCK]: manager.sandbox_set_level(id, 1)
	manager.sandbox_begin_round(1)
	manager.activate_ability(Manager.FROST)
	manager.activate_ability(Manager.SHOCK)
	_expect(manager.sandbox_refill(Manager.FROST) and _row(manager, Manager.FROST).charges == 2, "one refill restores exact configured count")
	_expect(_row(manager, Manager.SHOCK).charges == 1, "one refill never mutates another product")
	_expect(manager.sandbox_refill() and _row(manager, Manager.SHOCK).charges == 2, "global refill restores all counters")
	_expect(_row(manager, Manager.LUCK).charges == -1 and not manager.sandbox_refill("unknown"), "passive no-counter stays unlimited; unknown is rejected")


func test_shield_refill_and_regeneration_clock() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.SHIELD, 3)
	manager.sandbox_begin_round(1)
	_expect(manager.absorb_collision("enemy").consumed and _row(manager, Manager.SHIELD).charges == 0, "normal shield hit is used")
	_expect(_row(manager, Manager.SHIELD).recharge_remaining == 20.0, "existing regeneration begins")
	_expect(manager.sandbox_reset_cooldown(Manager.SHIELD) and _row(manager, Manager.SHIELD).charges == 1, "reset cannot strand an empty shield")
	manager.advance_gameplay(1.0)
	manager.absorb_collision("enemy")
	_expect(manager.sandbox_refill(Manager.SHIELD) and _row(manager, Manager.SHIELD).recharge_remaining == 0.0, "manual refill clears regeneration")


func test_phoenix_spending_survives_round_jumps_and_upgrades() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.PHOENIX, 1)
	manager.sandbox_begin_round(12)
	_expect(manager.consume_phoenix(), "same actual phoenix consumption")
	manager.sandbox_begin_round(3)
	_expect(_row(manager, Manager.PHOENIX).charges == 0, "backward round does not refund a life")
	manager.sandbox_set_level(Manager.PHOENIX, 3)
	_expect(_row(manager, Manager.PHOENIX).charges == 1, "upgrade retains spent life")
	manager.sandbox_begin_round(3)
	_expect(_row(manager, Manager.PHOENIX).charges == 1, "same round restart retains run consumption")


func test_phoenix_explicit_refill_restores_lives() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.PHOENIX, 3)
	manager.sandbox_begin_round(1)
	manager.consume_phoenix()
	_expect(manager.sandbox_refill(Manager.PHOENIX) and _row(manager, Manager.PHOENIX).charges == 2, "explicit test refill restores two lives")
	manager.sandbox_set_level(Manager.PHOENIX, 2)
	_expect(_row(manager, Manager.PHOENIX).charges == 2, "refill also resets lifetime spent counter")


func test_same_and_previous_round_refill_round_abilities() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.FROST, 3)
	manager.sandbox_begin_round(19)
	manager.activate_ability(Manager.FROST)
	manager.activate_ability(Manager.FROST)
	_expect(_row(manager, Manager.FROST).charges == 0, "two real charges are exhausted")
	for number in [19, 1, 10]:
		_expect(manager.sandbox_begin_round(number) and _row(manager, Manager.FROST).charges == 2, "every explicit boundary refills configured round charges")
		_expect(not manager.ability_active(Manager.FROST), "round entry ends previous temporary effect")
		manager.activate_ability(Manager.FROST)
	_expect(not manager.sandbox_begin_round(21), "invalid round cannot mutate inventory")


func test_active_effect_end_and_cooldown_reset() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.SLOW, 2)
	manager.sandbox_begin_round(1)
	manager.activate_ability(Manager.SLOW)
	_expect(manager.sandbox_end_effect(Manager.SLOW) and not manager.ability_active(Manager.SLOW), "explicit end uses actual ability timer")
	_expect(_row(manager, Manager.SLOW).cooldown_remaining == 20.0, "ending slow preserves its normal cooldown rule")
	_expect(manager.sandbox_reset_cooldown(Manager.SLOW) and manager.can_activate_ability(Manager.SLOW), "explicit reset makes slow ready")
	_expect(not manager.sandbox_end_effect("unknown") and not manager.sandbox_reset_cooldown("unknown"), "unknown targets rejected")


func test_slow_cooldown_survives_test_round_restart() -> void:
	var manager = _manager()
	manager.sandbox_set_level(Manager.SLOW, 1)
	manager.sandbox_begin_round(10)
	manager.activate_ability(Manager.SLOW)
	manager.sandbox_begin_round(3)
	_expect(_row(manager, Manager.SLOW).cooldown_remaining == 20.0 and not manager.ability_active(Manager.SLOW), "round jump does not silently reset cooldown")


func test_multiple_abilities_use_the_same_runtime() -> void:
	var manager = _manager()
	for id in [Manager.FROST, Manager.SLOW, Manager.PREDATOR]: manager.sandbox_set_level(id, 3)
	manager.sandbox_begin_round(10)
	for id in [Manager.FROST, Manager.SLOW, Manager.PREDATOR]: _expect(manager.activate_ability(id), "actual active ability can overlap")
	manager.advance_gameplay(1.0)
	_expect(manager.ability_active(Manager.FROST) and manager.ability_active(Manager.SLOW) and manager.ability_active(Manager.PREDATOR), "all timers use real gameplay progression")
	manager.sandbox_end_effect()
	_expect(not manager.ability_active(Manager.FROST) and not manager.ability_active(Manager.SLOW) and not manager.ability_active(Manager.PREDATOR), "global end clears real durations")


func test_normal_shop_never_receives_infinite_funds() -> void:
	var manager = _manager()
	var wallet = Wallet.new()
	wallet.collect_apple(3)
	var before: int = wallet.balance
	var shop: Dictionary = manager.open_shop(1, wallet)
	_expect(not shop.active and manager._wallet == null, "normal three-offer shop cannot bind sandbox wallet")
	_expect(not manager.purchase(shop.session_id, 0).ok and wallet.balance == before, "normal purchase cannot spend external balance")
	manager.sandbox_set_level(Manager.PHOENIX, 3)
	_expect(wallet.balance == 3, "free sandbox purchase changes no external wallet")


func test_normal_shop_and_lifecycle_are_unchanged() -> void:
	var manager = Manager.new(234)
	manager.register_run_power_ups()
	var wallet = Wallet.new()
	var shop: Dictionary = manager.open_shop(1, wallet)
	_expect(shop.active and shop.offers.size() == 3, "regular shop still has exactly three fixed offers")
	var occupied: int = 0
	for row in shop.offers:
		if row.has("id"):
			occupied += 1
			_expect(not manager.purchase(shop.session_id, row.slot).ok, "regular zero wallet still cannot buy")
	_expect(occupied == 3 and wallet.balance == 0, "no prices or affordability rules changed")
	manager.close_shop(manager.shop_snapshot().session_id)
	manager.on_round_started(5)
	manager.on_round_started(2)
	_expect(manager._started_round == 5, "regular lifecycle remains monotonic")


func test_manual_spawning_requires_explicit_sandbox() -> void:
	var director = Director.new(44)
	var rules = _rules()
	_expect(not director.spawn_existing("beetle", 1, rules) and director.actors.is_empty(), "ordinary director cannot spawn test enemies")
	_expect(director.set_sandbox_enabled(true) and director.spawn_existing("beetle", 1, rules), "explicit flag enables existing actor")


func test_manual_spawning_uses_known_bounded_actors() -> void:
	var director = Director.new(44)
	var rules = _rules()
	director.set_sandbox_enabled(true)
	for id in ["unknown", "machine_worm", "chaos_hydra"]:
		_expect(not director.spawn_existing(id, 1, rules), "unknown or phase-owned boss types cannot bypass complete boss round")
	for count in [-1, 0, 9]: _expect(not director.spawn_existing("beetle", count, rules), "count outside one through eight is rejected")
	_expect(director.spawn_existing("beetle", 3, rules) and director.actors.size() == 3, "bounded existing classes are reused")
	_expect(director.snapshot().actors.size() == 3 and director.enemy != null, "ordinary authoritative snapshot contains manual actors")
	_expect(not director.spawn_existing("mine", 6, rules) and director.actors.size() == 3, "overall actor cap is atomic")


func test_manual_spawn_clear_and_mode_exit() -> void:
	var director = Director.new(44)
	var rules = _rules()
	director.set_sandbox_enabled(true)
	director.spawn_existing("mine", 2, rules)
	director.clear()
	_expect(director.actors.is_empty() and director.spawn_existing("mine", 1, rules), "clearing current enemies does not revoke session flag")
	director.clear()
	director.set_sandbox_enabled(false)
	_expect(not director.spawn_existing("mine", 1, rules) and director.actors.is_empty(), "leaving revokes manual spawning")


func test_ending_director_effects_is_gated_and_selective() -> void:
	var director = Director.new(44)
	var rules = _rules()
	director.start_round(2, rules)
	var actor = director.enemy
	director.ability_status.apply(actor, "frost", 3.0)
	director.ability_status.apply(actor, "stun", 4.0)
	director.ability_status.apply(actor, "frost", 3.0, 8)
	_expect(not director.sandbox_end_effect(Manager.FROST) and director.ability_status.flags(actor).ability_frozen, "normal mode cannot end statuses")
	director.set_sandbox_enabled(true)
	_expect(director.sandbox_end_effect(Manager.FROST), "target frost can be cleared")
	_expect(not director.ability_status.flags(actor).ability_frozen and director.ability_status.flags(actor).ability_stunned, "clearing frost preserves stun")
	_expect(not director.ability_status.flags(actor, false, 8).ability_frozen, "child statuses cleared too")
	director.sandbox_end_effect(Manager.SHOCK)
	_expect(director.ability_status.records.is_empty(), "empty status records are retired")


func test_ending_all_director_effects_keeps_actors() -> void:
	var director = Director.new(44)
	var rules = _rules()
	director.set_sandbox_enabled(true)
	director.start_round(2, rules)
	var actor = director.enemy
	director.ability_status.apply(actor, "frost", 3.0)
	director.set_time_slow(true)
	director.set_predator(true)
	_expect(director.sandbox_end_effect() and director.ability_status.records.is_empty(), "all external statuses end")
	_expect(not director.ability_status.time_slow and not director.predator_active and director.enemy == actor, "actors and attack implementations survive reset")
	_expect(not director.sandbox_end_effect("unknown"), "unknown external effect is rejected")
