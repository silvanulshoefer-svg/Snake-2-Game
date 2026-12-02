extends RefCounted
## Targeted checks for the December balance order: spider (Normal), round 5,
## size-weighted picks, Wachstumsschub, Glück gold chance, Segmentmagnet and
## loading a checkpoint written before the two new abilities existed.

const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Spider = preload("res://scripts/enemies/spider_enemy.gd")
const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const EnemyBalance = preload("res://scripts/enemies/enemy_balance.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Flight = preload("res://scripts/roguelike/apple_flight.gd")
const Extended = preload("res://scripts/roguelike/extended_run_effects.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Illusionist = preload("res://scripts/enemies/illusionist_enemy.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	for method in ["test_spider_normal_is_slower_hard_extreme_unchanged", "test_round_five_lasts_thirty_seconds",
			"test_size_factors_weight_picks_inside_a_rarity", "test_rarity_tables_and_luck_tiers_unchanged",
			"test_growth_boost_levels_with_fixed_seed", "test_compact_body_and_apple_drive_win_over_growth_boost",
			"test_growth_boost_adds_one_real_segment", "test_luck_gold_chance_per_level",
			"test_segment_magnet_radius_and_target", "test_segment_magnet_flight_collects_without_moving_cells",
			"test_segment_magnet_ignores_non_apples", "test_new_abilities_reach_hud_and_overview",
			"test_old_checkpoint_still_loads"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Growth/Luck/Magnet / %s: %s" % [_case, detail])


func _manager(seed_value: int = 7):
	var manager = Manager.new(seed_value)
	manager.register_run_power_ups()
	return manager


func _set_level(manager, id: String, level: int) -> void:
	for step in range(level): manager._apply_upgrade(id, 2)


func test_spider_normal_is_slower_hard_extreme_unchanged() -> void:
	var step: float = EnemyBalance.SPIDER_STEP_SECONDS
	var spider = Spider.new(1)
	spider.configure_difficulty("normal")
	_expect(is_equal_approx(spider.movement_seconds(step), Difficulty.movement(step, false) / 1.20 / 0.90), "Normal: ~10 % slower movement.")
	_expect(is_equal_approx(spider.web_flight_seconds(), EnemyBalance.WEB_FIELD_WARNING_SECONDS / 0.80), "Normal: web shot 20 % slower.")
	for tier in ["hard", "extreme"]:
		var other = Spider.new(1)
		other.configure_difficulty(tier)
		_expect(is_equal_approx(other.movement_seconds(step), Difficulty.actor_step("spider", step, tier == "extreme")), tier + ": movement unchanged.")
		_expect(is_equal_approx(other.web_flight_seconds(), EnemyBalance.WEB_FIELD_WARNING_SECONDS), tier + ": web speed unchanged.")


func test_round_five_lasts_thirty_seconds() -> void:
	_expect(Schedule.duration_for(5) == 30.0, "Round 5 (apple thief) lasts 30 s.")
	for number in [1, 2, 3, 4]:
		_expect(Schedule.duration_for(number) == 20.0, "Round %d stays at 20 s." % number)


func test_size_factors_weight_picks_inside_a_rarity() -> void:
	_expect(Manager.pick_tickets("wachstumsschub") == 1 and Manager.pick_tickets("goldsucher") == 2 and Manager.pick_tickets("kompakter_koerper") == 3, "Growing 1, neutral 2, shrinking 3.")
	_expect(Manager.pick_tickets("predator", {"predator": 2}) == 4, "Character weights multiply with the size factor.")
	var manager = _manager()
	var counts := {"wachstumsschub": 0, "goldsucher": 0, "kompakter_koerper": 0}
	var candidates: Array[String] = ["wachstumsschub", "goldsucher", "kompakter_koerper"]
	var random := RandomNumberGenerator.new()
	random.seed = 99
	for draw in range(6000):
		counts[manager._weighted_candidate(candidates, random)] += 1
	_expect(absi(counts.wachstumsschub - 1000) < 150 and absi(counts.goldsucher - 2000) < 200 and absi(counts.kompakter_koerper - 3000) < 200, "Picks follow 1:2:3 (%s)." % [counts])


func test_rarity_tables_and_luck_tiers_unchanged() -> void:
	_expect(Rarities.WEIGHTS == {"common": 5499, "rare": 3000, "epic": 1200, "legendary": 300, "galactic": 1}, "Base distribution unchanged.")
	for level in range(4):
		var total := 0
		for weight in Rarities.weights_for_luck(level).values(): total += int(weight)
		_expect(total == Rarities.TOTAL_WEIGHT, "Luck %d tier table still sums to 10000." % level)
	_expect(Rarities.weights_for_luck(3) == Rarities.LUCK_THREE_WEIGHTS, "Luck's shop effect is unchanged.")


func test_growth_boost_levels_with_fixed_seed() -> void:
	for level in range(4):
		var rules = Rules.new(40, 20, 5)
		rules.start_round()
		rules.growth_boost_level = level
		var bonus := 0
		for apple in range(2000):
			rules._record_player_apple()
			bonus += rules._growth_bonus
		var expected := 200 * level
		_expect(absi(bonus - expected) <= 70, "Level %d: about %d percent extra segments (got %d/2000)." % [level, 10 * level, bonus])


func test_compact_body_and_apple_drive_win_over_growth_boost() -> void:
	var rules = Rules.new(40, 20, 6)
	rules.start_round()
	rules.growth_boost_level = 3
	rules.compact_level = 3
	var blocked := 0
	for apple in range(500):
		var grows: bool = rules._next_apple_grows()
		rules._record_player_apple()
		if not grows:
			blocked += 1
			_expect(rules._growth_bonus == 0, "No extra segment when the compact body cancels growth.")
	_expect(blocked > 0, "Fixture contains cancelled growth.")
	rules.compact_level = 0
	rules.apple_drive_enabled = true
	rules.apple_drive_count = 0
	for apple in range(200):
		var grows: bool = rules._next_apple_grows()
		rules._record_player_apple()
		if not grows: _expect(rules._growth_bonus == 0, "Apple drive: no extra segment on a non-growing apple.")


func test_growth_boost_adds_one_real_segment() -> void:
	var rules = Rules.new(40, 20, 8)
	rules.start_round()
	rules.growth_boost_level = 3
	while posmod(hash([rules._random.state, rules.own_apple_sequence, "growth_boost"]), 100) >= 30:
		rules.own_apple_sequence += 1
	var before: int = rules.snake.cells.size()
	rules.food = rules.snake.head + rules.snake.direction
	rules.food_in_flight = false
	rules.step()
	_expect(rules.snake.cells.size() == before + 1 and rules.pending_growth_count() == 1, "Normal growth now plus one owed extra segment.")
	rules.step()
	_expect(rules.snake.cells.size() == before + 2 and rules.pending_growth_count() == 0, "The extra counts like an ordinary segment.")


func test_luck_gold_chance_per_level() -> void:
	var expected := [0.0, 0.05, 0.10, 0.20]
	for level in range(4):
		var manager = _manager()
		_set_level(manager, "luck", level)
		_expect(is_equal_approx(manager.golden_apple_chance(), expected[level]), "Luck %d gives %.0f percent gold." % [level, expected[level] * 100.0])
	var rules = Rules.new(40, 20, 9)
	rules.start_round()
	rules.golden_chance = 0.05
	var golden := 0
	for spawn in range(4000):
		if rules._golden_ticket(): golden += 1
	_expect(absi(golden - 200) <= 50, "5 percent integer tickets give ~200/4000 golden (got %d)." % golden)
	rules.golden_chance = 0.0
	for spawn in range(200): _expect(not rules._golden_ticket(), "0 % never draws gold.")


func _straight_rules(length: int = 8):
	var rules = Rules.new(40, 20, 4)
	rules.start_round()
	var cells: Array[Vector2i] = []
	for index in range(length): cells.append(Vector2i(20 - index, 10))
	rules.snake.cells.assign(cells)
	rules.snake.direction = Vector2i.RIGHT
	return rules


func test_segment_magnet_radius_and_target() -> void:
	var manager = _manager()
	_expect(manager.segment_magnet_radius() == 0.0, "Not owned: no radius.")
	for level in range(1, 5):
		_set_level(manager, "segment_magnet", 1)
		_expect(manager.segment_magnet_radius() == float(level), "Level %d: %d cells." % [level, level])
	_expect(manager._definitions["segment_magnet"].max_level == 4 and manager._definitions["segment_magnet"].rarity == "rare", "Rare, levels 1-4.")
	var rules = _straight_rules()
	# Segment 5 sits at (15,10); the apple is 2 cells below it.
	_expect(Flight.segment_magnet_target(rules, 1.0, Vector2i(15, 12)) == -1, "Radius 1 does not reach 2 cells.")
	_expect(Flight.segment_magnet_target(rules, 2.0, Vector2i(15, 12)) == 5, "Radius 2 pulls to the nearest segment.")
	_expect(Flight.segment_magnet_target(rules, 0.0, Vector2i(15, 11)) == -1, "Level 0 never pulls.")
	rules.segment_underground.assign([false, false, false, false, false, true, false, false])
	_expect(Flight.segment_magnet_target(rules, 1.0, Vector2i(15, 11)) == -1, "Underground segments do not collect.")


func test_segment_magnet_flight_collects_without_moving_cells() -> void:
	var rules = _straight_rules()
	rules.food = Vector2i(15, 12)
	rules.food_golden = false
	var segment: int = Flight.segment_magnet_target(rules, 2.0, rules.food)
	var cells_before: Array[Vector2i] = rules.snake.cells.duplicate()
	var claimed: Dictionary = rules.claim_food()
	var flight = Flight.new()
	flight.start(Layout.cell_center(claimed.cell), false)
	flight.segment = segment
	var target: Vector2 = Flight.magnet_target_position(rules, flight.segment, Vector2.ZERO)
	_expect(target == Layout.cell_center(Vector2i(15, 10)), "The flight aims at the segment, not the head.")
	var arrived := false
	for frame in range(120):
		if flight.advance(1.0 / 60.0, target, Layout.CELL_SIZE, 0.12):
			arrived = true
			break
	_expect(arrived, "The apple reaches the segment.")
	var score: int = rules.score
	_expect(rules.collect_claimed_food() == 1 and rules.score == score + 1, "Counts as a collected apple.")
	_expect(rules.snake.cells == cells_before, "Collision cells stay unchanged; growth waits for the next step.")
	_expect(rules.pending_growth_count() == 1, "One ordinary growth is owed.")


func test_segment_magnet_ignores_non_apples() -> void:
	var manager = _manager()
	_set_level(manager, "segment_magnet", 4)
	var rules = _straight_rules()
	rules.food = Vector2i(-1, -1)
	var illusionist = Illusionist.new(1)
	illusionist.fake_apples.append({"cell": Vector2i(15, 11), "remaining": 3.0})
	var fake_before: Array[Dictionary] = illusionist.fake_apples.duplicate(true)
	var extended = Extended.new()
	var collected: Array = extended.advance_extra_apples(0.5, manager, rules, Layout.cell_center(rules.snake.head), false)
	_expect(collected.is_empty() and extended.flights.is_empty(), "A fake apple next to segment 5 is not pulled.")
	_expect(illusionist.fake_apples == fake_before, "The illusionist's fake apple stays where it is.")
	var extra: Dictionary = rules.spawn_extra([])
	rules.extra_food[0].cell = Vector2i(15, 11)
	extended.advance_extra_apples(0.01, manager, rules, Layout.cell_center(rules.snake.head), false)
	_expect(extended.flights.has(int(extra.id)) and int(extended.flights[int(extra.id)].segment) == 5, "A real extra apple flies to segment 5.")


func test_new_abilities_reach_hud_and_overview() -> void:
	var manager = _manager()
	_set_level(manager, "segment_magnet", 2)
	_set_level(manager, "wachstumsschub", 1)
	var names := []
	for item in manager.owned_snapshot(): names.append(item.name)
	_expect("Segmentmagnet" in names and "Wachstumsschub" in names, "Pause/overview list both abilities.")
	var products := []
	for product in Extended.new().hud_snapshot(manager).products: products.append(product.id)
	_expect("segment_magnet" in products and "wachstumsschub" in products, "HUD shows both passives.")
	for id in ["segment_magnet", "wachstumsschub"]:
		_expect(manager._definitions[id].icon != null, id + " has a (template) icon.")


func test_old_checkpoint_still_loads() -> void:
	# A checkpoint written by a build without the two new abilities.
	var old = Manager.new(3)
	var full = _manager(3)
	for id in full.registered_ids():
		if id not in ["wachstumsschub", "segment_magnet"]:
			old.register_definition(full._definitions[id])
	var wallet = Wallet.new()
	wallet.balance = 40
	_set_level(old, "luck", 2)
	old.on_round_started(1)
	old.on_round_ended(1)
	old.open_shop(1, wallet)
	var data: Dictionary = JSON.parse_string(JSON.stringify(old.checkpoint_state()))
	_expect(not data.is_empty(), "Old manager writes a shop checkpoint.")
	var fresh = _manager(3)
	var restored: bool = fresh.restore_checkpoint(data, Wallet.new())
	_expect(restored, "The old checkpoint loads into the current build.")
	_expect(fresh.ability_level("luck") == 2 and is_equal_approx(fresh.golden_apple_chance(), 0.10), "Owned levels survive and use the new gold values.")
