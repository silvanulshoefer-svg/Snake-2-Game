extends RefCounted
const Main = preload("res://scenes/main.tscn")
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Definition = preload("res://scripts/powerups/power_up_definition.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Store = preload("res://scripts/data/run_checkpoint_store.gd")
var tree: SceneTree
var passed: int = 0
var failures: Array[String] = []
var paths: Array[String] = []
func check(value: bool, message: String) -> void:
	if value: passed += 1
	else: failures.append("checkpoint: " + message)
func settle() -> void:
	await tree.process_frame
	await tree.process_frame
func app(path: String):
	var value = Main.instantiate()
	value.automatic_ticks = false; value.import_legacy_scores = false
	value.risk_events.rng.seed = 1
	var fixture: String = path + "_%d" % Time.get_ticks_usec()
	value.database_path = fixture+".sqlite3"; value.preferences_path = fixture+".cfg"; value.display_preferences_path = fixture+".display.cfg"
	value.run_checkpoint_path = path
	paths.append_array([value.database_path,value.preferences_path,value.display_preferences_path])
	tree.root.add_child(value); await settle(); value.set_process(false)
	return value
func fixture_manager():
	var m = Manager.new(537)
	for index in range(3):
		var d = Definition.new(); d.id = StringName("item%d" % index); d.display_name = String(d.id); d.max_level = 2; d.price = 1
		m.register_definition(d)
	return m
func run(scene_tree: SceneTree) -> Dictionary:
	tree = scene_tree
	var m = fixture_manager(); var w = Wallet.new(); w.balance = 30
	var first: Dictionary = m.open_shop(5,w)
	for slot in range(2):
		check(m.purchase(first.session_id,slot).ok, "initial purchases")
		check(m.shop_snapshot().session_id == first.session_id, "partial set remains")
	check(m.purchase(first.session_id,2).ok, "last purchase accepted")
	var second: Dictionary = m.shop_snapshot()
	check(second.session_id != first.session_id and second.balance == 24 and second.reroll.used == 0, "automatic refresh free and no dice count")
	for offer in second.offers: check(offer.upgrade_level == 2 and not offer.purchased, "new upgrade quote")
	check(not m.purchase(first.session_id,0).ok, "stale purchase cannot debit new set")
	for slot in range(3): m.purchase(second.session_id,slot)
	check(m.shop_snapshot().empty and m.shop_snapshot().message == "Alle Power-ups vollständig aufgewertet!" and w.balance == 18, "exhausted pool stops exactly once")
	var exhausted: Dictionary = m.shop_snapshot()
	for repeat in range(5): check(not m.purchase(exhausted.session_id,0).ok and m.shop_snapshot() == exhausted, "exhaustion no loop")
	m = fixture_manager();m.register_definition(load("res://resources/powerups/fate_dice.tres"))
	m._owned[Manager.FATE_DICE] = {"level":3,"charges":-1,"active":false}
	w = Wallet.new();w.balance = 50;m.open_shop(5,w)
	m.reroll(m.shop_snapshot().session_id);m.reroll(m.shop_snapshot().session_id)
	var paid_set: Dictionary = m.shop_snapshot()
	for slot in range(3):m.purchase(paid_set.session_id,slot)
	check(m.shop_snapshot().reroll.used == 2 and m.shop_snapshot().reroll.cost == 1 and w.balance == 43,"auto refresh preserves already consumed free use and paid counter")
	var path: String = "user://tests/checkpoint_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	paths.append_array([path,path+".bak",path+".tmp"])
	var value = await app(path)
	value.menus.pulse_score()
	await tree.create_timer(0.4).timeout;await settle()
	value.menus.set_animations_paused(true);value.menus.set_animations_paused(false)
	check(value.menus._score_tween == null,"finished feedback tween released before pause/resume")
	check(value._checkpoint_preview.is_empty(), "missing save harmless")
	value.difficulty = "extreme"; value.selected_mode = "roguelike"; value._start_roguelike_run()
	check(not FileAccess.file_exists(path), "no live-round checkpoint before first shop")
	value.round_manager._begin_round(5); value._start_roguelike_round()
	value.round_manager.wallet.balance = 250; value.round_manager.wallet.total_collected = 61
	value.power_up_manager._owned[Manager.FATE_DICE] = {"level":2,"charges":-1,"active":true}
	value.power_up_manager._owned[Manager.PHOENIX] = {"level":3,"charges":1,"spent":1,"active":true}
	for id in Manager.GALACTIC_IDS: value.power_up_manager._owned[id] = {"level":1,"charges":-1,"active":true}
	value.power_up_manager._owned["sprint"] = {"level":2,"charges":-1,"active":true}
	value.power_up_manager._owned["snake_king"] = {"level":2,"charges":-1,"active":true}
	value.extended.configure(value.power_up_manager); value.extended.stamina = 2.5; value.extended.apple_count = 19
	# Complete a real round boundary without collisions; the main loop opens shop.
	value.round_manager.advance_time(100)
	value._finish_timed_round()
	check(value.screen == "shop" and FileAccess.file_exists(path) and value._checkpoint_error.is_empty(), "round5 shop checkpoint committed")
	check(value.menus.shop_view.next_button.text == "Runde 6 starten", "shop labels the actual upcoming round")
	var saved: Dictionary = value.run_checkpoint.load_checkpoint()
	if saved.is_empty():
		check(false,"save validation: " + value._checkpoint_error)
		value.queue_free(); await settle()
		return {"passed":passed,"failures":failures}
	check(saved.next_round == 6 and saved.difficulty == "extreme" and saved.balance == 250, "round and difficulty and wallet saved")
	check(saved.shop.owned.phoenix.charges == 1 and saved.shop.owned.phoenix.spent == 1, "remaining Phoenix lives saved")
	check(saved.king_apples == 19 and saved.stamina == 2.5, "persistent king counter and stamina saved")
	var old: int = value.power_up_manager.shop_snapshot().session_id
	value.activate("shop_reroll:%d" % old)
	check(value.run_checkpoint.load_checkpoint().shop.rerolls_used == 1, "free reroll saved")
	old = value.power_up_manager.shop_snapshot().session_id
	value.activate("shop_reroll:%d" % old)
	check(value.run_checkpoint.load_checkpoint().balance == 247 and value.run_checkpoint.load_checkpoint().shop.rerolls_used == 2, "paid reroll saved")
	var shop: Dictionary = value.power_up_manager.shop_snapshot()
	value.activate("shop_buy:%d:0" % shop.session_id)
	saved = value.run_checkpoint.load_checkpoint()
	check(saved.balance == 247-int(shop.offers[0].price) and saved.shop.offers[0].purchased, "purchase and quoted card saved")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	value._shop_unlock_at_usec = 0; value.menus.update_shop_context(value.context()); value._leave_shop(); await tree.create_timer(0.25).timeout; await settle()
	check(value.screen == "playing" and value.round_manager.round_number == 6, "checkpoint does not skip next round")
	check(FileAccess.get_file_as_bytes(path) == bytes, "leaving shop preserves exact checkpoint")
	value.round_manager.wallet.balance = 1; value.rules.score = 777
	value._save_shop_checkpoint()
	check(FileAccess.get_file_as_bytes(path) == bytes, "live round cannot overwrite checkpoint")
	value.queue_free(); await settle()
	value = await app(path)
	value.selected_mode = "roguelike"; value._refresh_ui()
	check(value._checkpoint_preview.next_round == 6 and value.menus.action_buttons.has("continue_run"), "new Main loads continuation preview")
	value.activate("continue_run")
	check(value.screen == "shop" and value.round_manager.wallet.balance == saved.balance and value.difficulty == "extreme", "resume directly into exact shop")
	check(value.menus.shop_view.next_button.text == "Runde 6 starten", "restored shop labels the saved upcoming round")
	check(value.power_up_manager.ability_level(Manager.COSMIC) == 1 and value.power_up_manager.ability_level(Manager.UNSTOPPABLE) == 1, "both galactic passives restored")
	check(value.power_up_manager._owned.phoenix.charges == 1 and value.power_up_manager._owned.phoenix.spent == 1, "Phoenix restore no refund")
	check(value.power_up_manager.shop_snapshot().reroll.cost == 3 and value.power_up_manager.shop_snapshot().reroll.used == 2, "dice counter and paid cost restored")
	for slot in range(3):
		var offer: Dictionary = value.power_up_manager.shop_snapshot().offers[slot]
		check(offer.id == saved.shop.offers[slot].id and offer.purchased == saved.shop.offers[slot].purchased and offer.price == saved.shop.offers[slot].price, "offer slot preserved")
	check(value.power_up_manager._random.state == saved.shop.random_state.to_int(), "exact 64bit RNG restored from text")
	value._main_menu(); value.selected_mode = "roguelike"; value._refresh_ui()
	bytes = FileAccess.get_file_as_bytes(path)
	value.activate("play")
	check(value.screen == "main" and value.menus.has_node("ConfirmNewRun"), "new run asks before overwrite")
	value.menus.get_node("ConfirmNewRun").canceled.emit(); await settle()
	check(FileAccess.get_file_as_bytes(path) == bytes and not value._new_run_confirmation_pending, "cancel preserves checkpoint")
	value.activate("profile:unlocked"); value.activate("sandbox:open"); value.activate("sandbox:level:fate_dice:3"); value.activate("sandbox:shop_test")
	value.activate("shop_reroll:%d" % value.power_up_manager.shop_snapshot().session_id)
	check(FileAccess.get_file_as_bytes(path) == bytes, "sandbox cannot overwrite normal run")
	value._main_menu(); value.activate("profile:progress")
	value._main_menu(); value._start_round(); value._save_shop_checkpoint()
	check(FileAccess.get_file_as_bytes(path) == bytes, "classic cannot overwrite normal run")
	value._main_menu(); value.activate("continue_run")
	value._shop_unlock_at_usec = 0; value.menus.update_shop_context(value.context()); value._leave_shop(); await tree.create_timer(0.25).timeout; await settle()
	value.power_up_manager._owned.erase(Manager.PHOENIX)
	value.power_up_manager._owned.erase(Manager.UNSTOPPABLE)
	value.power_up_manager._owned.erase(Manager.COSMIC)
	value._fail_from_enemy(true)
	check(not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"), "actual death removes checkpoint and backup")
	value._main_menu(); check(value._checkpoint_preview.is_empty(), "death has no continuation")
	# A normal victory clears the same checkpoint before the finale animation.
	var victory_run: Dictionary = saved.duplicate(true)
	victory_run.statistics.id += "_victory"
	value.run_checkpoint.save(victory_run); value._main_menu(); value.activate("continue_run")
	value._shop_unlock_at_usec = 0; value.menus.update_shop_context(value.context()); value._leave_shop(); await tree.create_timer(0.25).timeout; await settle()
	value.round_manager.start_test_round(20); value._start_roguelike_round(); value._begin_boss_fight()
	value.round_manager.advance_time(100); value._finish_timed_round()
	check(not FileAccess.file_exists(path) and value.round_manager.state == value.round_manager.State.VICTORY, "round20 victory clears before final animation")
	var replaceable_run: Dictionary = saved.duplicate(true)
	replaceable_run.statistics.id += "_replace"
	value.run_checkpoint.save(replaceable_run); value._main_menu(); value.selected_mode = "roguelike"; value._refresh_ui()
	value.activate("play")
	var confirmation = value.menus.get_node_or_null("ConfirmNewRun")
	check(confirmation != null, "confirmation for a separate unfinished run")
	if confirmation != null: confirmation.confirmed.emit()
	await settle()
	check(value.screen == "playing" and value.round_manager.round_number == 1 and not FileAccess.file_exists(path), "confirmed new run replaces old checkpoint")
	for difficulty in ["easy","normal","hard","extreme"]:
		var variant: Dictionary = saved.duplicate(true); variant.difficulty = difficulty; variant.statistics.id += "_" + difficulty
		value._main_menu(); value.run_checkpoint.save(variant); value.activate("continue_run")
		check(value.screen == "shop" and value.difficulty == difficulty, "all difficulties restore " + difficulty)
	# Corruption/version/schema failures cannot mutate an existing run.
	var store = Store.new(path)
	store.clear()
	check(store.save(saved), "fixture save")
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string("{broken"); file.close()
	check(store.load_checkpoint().is_empty() and not store.error_message.is_empty(), "corrupt file harmless")
	check(store.save(saved), "replace corrupt file")
	var invalid: Dictionary = saved.duplicate(true); invalid.next_round = 21
	check(not value._valid_checkpoint(invalid), "invalid round rejected")
	invalid = saved.duplicate(true); invalid.shop.owned.phoenix.charges = 999
	check(not value._valid_checkpoint(invalid), "invalid Phoenix rejected")
	invalid = saved.duplicate(true); invalid.shop.offers[0].price = -1
	check(not value._valid_checkpoint(invalid), "invalid quote rejected")
	invalid = saved.duplicate(true); invalid.shop.random_state = "9223372036854775808"
	check(not value._valid_checkpoint(invalid), "overflowed RNG rejected")
	invalid = saved.duplicate(true); invalid.stamina = 999
	check(not value._valid_checkpoint(invalid), "invalid permanent state rejected")
	check(store.save(saved) and store.save(saved), "valid previous backup")
	file = FileAccess.open(path,FileAccess.WRITE); file.store_string("truncated"); file.close()
	check(store.load_checkpoint().next_round == 6, "previous committed backup recovers interrupted replacement")
	check(store.clear() and store.load_checkpoint().is_empty(), "ended tombstone/cleanup")
	file = FileAccess.open(path,FileAccess.WRITE); file.store_string(JSON.stringify({"version":999,"data":"{}","sha256":"{}".sha256_text()})); file.close()
	check(store.load_checkpoint().is_empty() and not store.error_message.is_empty(), "unknown version rejected")
	value._checkpoint_enabled_run = false
	value._main_menu();value.selected_mode = "roguelike";value._refresh_ui();value.activate("play")
	check(value.menus.has_node("ConfirmNewRun") and FileAccess.file_exists(path),"incompatible checkpoint also requires confirmation before overwrite")
	value.menus.get_node("ConfirmNewRun").canceled.emit();await settle()
	value.queue_free(); await settle()
	for path_to_delete in paths:
		for suffix in ["","-wal","-shm","-journal"]:
			if FileAccess.file_exists(path_to_delete+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path_to_delete+suffix))
	return {"passed":passed,"failures":failures}
