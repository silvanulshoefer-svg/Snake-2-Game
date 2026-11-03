extends RefCounted
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Prices = preload("res://scripts/powerups/power_up_prices.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Chaser = preload("res://scripts/enemies/chaser_enemy.gd")
const Difficulty = preload("res://scripts/enemies/enemy_difficulty.gd")
const View = preload("res://scripts/presentation/enemy_view.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const Main = preload("res://scenes/main.tscn")
const Store = preload("res://scripts/data/run_checkpoint_store.gd")
const Worlds = preload("res://scripts/data/appearance_catalog.gd")
var passed: int = 0
var failures: Array[String] = []
var tree: SceneTree
func check(value: bool, message: String) -> void:
	if value: passed += 1
	else: failures.append("shop_balance: "+message)
func manager():
	var m = Manager.new(135)
	m.register_run_power_ups()
	return m
func session(m) -> int: return int(m.shop_snapshot().session_id)
func settle() -> void:
	await tree.process_frame
	await tree.process_frame
func wait_wall(seconds: float) -> void:
	var until: int = Time.get_ticks_usec()+int(seconds*1000000)
	while Time.get_ticks_usec() < until: await tree.process_frame
func app(path: String):
	var a = Main.instantiate()
	a.automatic_ticks = false; a.import_legacy_scores = false
	a.database_path = path+".sqlite3"; a.preferences_path = path+".cfg"; a.display_preferences_path = path+".display.cfg"; a.run_checkpoint_path = path+".json"
	tree.root.add_child(a); await settle()
	return a
func run(scene_tree: SceneTree) -> Dictionary:
	tree = scene_tree
	_test_prices_rerolls_portals()
	_test_migration()
	_test_chaser()
	_test_chaser_art()
	await _test_app()
	return {"passed": passed, "failures": failures}
func _test_prices_rerolls_portals() -> void:
	for round_number in range(1,21):
		for base in [1,4,5,6,7,9,10,14,16,19,24,100]:
			check(Prices.for_round(base,round_number) == maxi(1,ceili(base*(1.0+0.04*(round_number-1))*0.85-0.0000001)), "central discount and round scaling")
	for level in range(5):
		var m = manager(); var w = Wallet.new(); w.balance = 1000
		if level > 0: m._owned[Manager.PORTAL] = {"level": level, "charges": [-1,1,2,3,-1][level]}
		m.on_round_started(1)
		for count in range(5):
			check(m.use_portal() == (level == 4 or count < level), "portal finite uses or unlimited level "+str(level))
		m.on_round_ended(1); m.on_round_started(2)
		check(m.ability_snapshot().portal_unlimited == (level==4), "HUD infinity only level4")
		check(m.ability_snapshot().portal_charges == 0, "spent portal charges stay spent across rounds")
	for level in [2,3]:
		var m=manager(); var w=Wallet.new()
		m._owned[Manager.PORTAL]={"level":level,"charges":level}
		m.on_round_started(1); m.use_portal(); m.on_round_ended(1)
		m.open_shop(1,w)
		var restored=manager()
		check(restored.restore_checkpoint(m.checkpoint_state(),w),"partly spent portal checkpoint restores")
		restored.close_shop(session(restored)); restored.on_round_started(2)
		check(restored.ability_snapshot().portal_charges==level-1,"saved remaining portal charges survive next round")
	for dice in range(4):
		var m = manager(); var w = Wallet.new(); w.balance = 40
		if dice > 0: m._owned[Manager.FATE_DICE] = {"level":dice,"charges":-1}
		m.open_shop(1,w)
		check(m.reroll(session(m)).success and w.balance==40, "standard free reroll for every level")
		var saved: Dictionary = m.checkpoint_state()
		var restored = manager()
		check(restored.restore_checkpoint(saved,w) and restored.shop_snapshot().reroll.used==1, "free usage persists")
		check(restored.reroll(session(restored)).success == (dice>0), "paid reroll requires dice")
		check(w.balance == (40-[5,3,1][dice-1] if dice>0 else 40), "fixed paid cost")
		w.balance=0
		check(not restored.reroll(session(restored)).success, "insufficient balance rejects paid reroll")
		m.close_shop(session(m)); m.open_shop(2,w)
		check(m.reroll(session(m)).success and w.balance==0, "next visit resets free regardless of wallet")
	var sb = manager(); sb.set_sandbox_enabled(true)
	sb.open_sandbox_shop(1)
	check(sb.reroll(session(sb)).success and not sb.reroll(session(sb)).success, "infinite sandbox still one free without dice")
	sb._owned[Manager.FATE_DICE]={"level":3,"charges":-1}
	check(sb.reroll(session(sb)).success and sb.shop_snapshot().unlimited_balance, "infinite sandbox paid logic")
func _test_migration() -> void:
	for level in range(1,4):
		var m = manager(); var w = Wallet.new(); w.balance=100
		m._owned[Manager.PORTAL]={"level":4 if level==3 else level,"charges":-1 if level==3 else 0}
		m.open_shop(3,w)
		# Construct a genuine old quote set, including an old purchased maximum.
		var data: Dictionary = m.checkpoint_state(); data.erase("shop_version")
		data.owned[Manager.PORTAL].level=level
		data.offers=[{"slot":0,"id":Manager.PORTAL,"purchased":true,"upgrade_level":level,"upcoming_round":4,"base_price":[5,6,11][level-1],"price":ceili([5,6,11][level-1]*1.12)}, {"slot":1}, {"slot":2}]
		data.rerolls_used=2
		var restored = manager()
		check(restored.restore_checkpoint(data,w), "legacy portal checkpoint accepted")
		check(restored.ability_level(Manager.PORTAL)==(4 if level==3 else level), "old unlimited ownership preserved")
		check(restored.shop_snapshot().reroll.used==2 and w.balance==100, "legacy reroll and wallet preserved")
		var current: Dictionary = restored.checkpoint_state()
		check(current.shop_version==2, "migration version persisted")
		var again = manager()
		check(again.restore_checkpoint(current,w) and again.ability_level(Manager.PORTAL)==restored.ability_level(Manager.PORTAL), "migration idempotent")
		current.offers[0].price+=1
		check(not manager().restore_checkpoint(current,w), "current altered quote rejected")
	var m=manager(); var w=Wallet.new(); m._owned[Manager.PORTAL]={"level":2,"charges":0}
	m.open_shop(1,w)
	var data: Dictionary=m.checkpoint_state(); data.erase("shop_version")
	data.offers=[{"slot":0,"id":Manager.PORTAL,"purchased":false,"upgrade_level":3,"upcoming_round":2,"base_price":11,"price":12},{"slot":1},{"slot":2}]
	var restored=manager()
	check(restored.restore_checkpoint(data,w) and restored.shop_snapshot().offers[0].upgrade_level==3 and restored.shop_snapshot().offers[0].base_price==9,"legacy unpurchased quote gets current third tier")
	data.offers[0].price=1
	check(not manager().restore_checkpoint(data,w),"tampered legacy quote rejected")
func _test_chaser() -> void:
	var r=Rules.new(24,20,15); r.start_round()
	r.snake.cells.assign([Vector2i(22,18),Vector2i(23,18),Vector2i(23,19)])
	var c=Chaser.new(13); c.cell=Vector2i(8,8); c.phase="active"
	for extreme in [false,true]:
		c.configure_difficulty("extreme" if extreme else "normal")
		check(c.body_size==Vector2i(3,3) if extreme else c.body_size==Vector2i(2,2), "square base and extreme footprint")
		for direction in Chaser.DIRECTIONS:
			c.cell=Vector2i(8,8); c.heading=Vector2i.RIGHT
			r.enemy_lure=c.cell+direction*4
			c._activate(r)
			check(c.next_cell==c.cell+direction, "eight-way pursuit")
			var duration: float = c._step_seconds
			check(is_equal_approx(duration, c.movement_seconds(c.Balance.CHASER_STEP_SECONDS)*Vector2(direction).length()), "equal diagonal distance speed")
			c._active_tick(duration,r,{})
			check(c.cell==Vector2i(8,8)+direction and c.heading==direction, "commit actual grid step")
			check(c.danger_cells().size()==(9 if extreme else 4), "whole square lethal")
			for spot in c.danger_cells(): check(c.hits_snake([spot]), "every body cell collides")
		c.external_reserved.assign([Vector2i(10,8)])
		check(not c._edge_clear(Vector2i(8,8),Vector2i(9,9),r,true), "diagonal swept strip blocks corner cutting")
		c.external_reserved.clear()
		for corner in [Vector2i.ZERO,Vector2i(22,0),Vector2i(0,18),Vector2i(22,18)]:
			c.cell=Vector2i(mini(corner.x,24-c.body_size.x),mini(corner.y,20-c.body_size.y)); r.enemy_lure=Vector2i(12,10)
			c._activate(r)
			check(c._edge_clear(c.cell,c.next_cell,r,true), "valid wall and corner path")
	for extreme in [false,true]:
		check(is_equal_approx(Difficulty.movement(1.0,extreme),1.0/(0.9*(1.3 if extreme else 1.0))), "normal speed applied once")
		check(is_equal_approx(Difficulty.movement(1.0,extreme,true),1.0/(0.95*(1.2 if extreme else 1.0))), "boss speed applied once")
		check(is_equal_approx(Difficulty.projectile(1.0,extreme),1.0/(0.95*(1.2 if extreme else 1.0))), "projectile speed applied once")
func _test_chaser_art() -> void:
	var c=Chaser.new(31); c.phase="active"; c.cell=Vector2i(8,8); c.next_cell=c.cell
	for world in Worlds.BACKGROUNDS:
		var view=View.new()
		for extreme in [false,true]:
			c.configure_difficulty("extreme" if extreme else "normal")
			var scale: float = -1
			for heading in Chaser.DIRECTIONS:
				c.heading=heading; c.time+=0.03
				view.present(c.snapshot(),String(world))
				for region in view.geometry_snapshot():
					if region.kind!="actor": continue
					var pose: Dictionary=view.animated_actor_geometry(region)
					if scale < 0: scale=pose.scale
					check(is_equal_approx(scale,float(pose.scale)),"six worlds: rigid size at cardinal and diagonal headings")
					check(Layout.BOARD_RECT.encloses(pose.rect),"rotated compact artwork remains inside board")
			for anchor in [Vector2i.ZERO,Vector2i(24-c.body_size.x,0),Vector2i(0,20-c.body_size.y),Vector2i(24-c.body_size.x,20-c.body_size.y)]:
				view.clear(); c.cell=anchor; c.next_cell=anchor
				for heading in Chaser.DIRECTIONS:
					c.heading=heading; c.time+=0.03; view.present(c.snapshot(),String(world))
					for region in view.geometry_snapshot():
						if region.kind!="actor": continue
						var pose: Dictionary=view.animated_actor_geometry(region)
						check(Layout.BOARD_RECT.encloses(pose.rect),"corner turns stay inside board")
						check(Vector2(pose.center).distance_to((region.body_rect as Rect2).get_center())<0.001,"corner turn has no collision-position offset")
			c.cell=Vector2i(8,8); c.next_cell=c.cell
		view.free()
func _test_app() -> void:
	var path: String = "user://shop_balance_%d" % Time.get_ticks_usec()
	var a = await app(path)
	a.selected_mode="roguelike"; a._start_roguelike_run(); a.round_manager.advance_time(31.0); a._finish_timed_round()
	check(a.screen=="shop" and a.menus.shop_view.next_button.disabled,"real shop opens locked")
	a.activate("next_round"); a._leave_shop()
	a.menus.shop_view.next_button.pressed.emit()
	check(a.screen=="shop" and not a._shop_closing,"direct actions and UI signals cannot bypass gate")
	await wait_wall(0.30)
	a.activate("next_round")
	check(a.screen=="shop" and a._shop_entry_locked(),"still locked before half second")
	await wait_wall(0.23)
	await settle()
	check(a.screen=="shop" and not a._shop_entry_locked() and not a.menus.shop_view.next_button.disabled,"auto unlock without queued exit")
	a.activate("next_round"); await tree.create_timer(0.25).timeout
	check(a.screen=="playing" and a.round_manager.round_number==2,"new action starts next round")
	a.round_manager.advance_time(31.0); a._finish_timed_round()
	check(a.screen=="shop" and a._shop_entry_locked(),"each new shop locks")
	var checkpoint: Dictionary = a.run_checkpoint.load_checkpoint()
	a.queue_free(); await settle()
	a=await app(path); a.activate("continue_run"); await settle()
	check(a.screen=="shop" and a._shop_entry_locked() and a.menus.shop_view.next_button.disabled,"loaded shop locks again")
	check(a.power_up_manager.checkpoint_state().rerolls_used==checkpoint.shop.rerolls_used,"loaded reroll state unchanged")
	a.queue_free(); await settle()
	for suffix in [".sqlite3",".sqlite3.audio.cfg",".cfg",".display.cfg",".json",".json.bak",".json.tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
