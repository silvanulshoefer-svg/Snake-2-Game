extends RefCounted
const Manager = preload("res://scripts/powerups/power_up_manager.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Effects = preload("res://scripts/roguelike/extended_run_effects.gd")
const Round = preload("res://scripts/roguelike/round_manager.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
var failures: Array[String] = []
var current: String
func expect(ok: bool, message: String) -> void:
	if not ok: failures.append(current + ": " + message)
func manager():
	var m = Manager.new(819)
	m.register_run_power_ups()
	m.set_sandbox_enabled(true)
	return m
func rules():
	var r = Rules.new(24,20,1234)
	r.start_round()
	return r
func run() -> Dictionary:
	var passed: int = 0
	for method in ["definitions", "shop_upgrades", "sprint_levels", "sprint_partial_and_release", "breeder_intervals", "breeder_safe_full_board", "extra_direct_and_growth", "extra_reservations", "simultaneous_cosmic", "flame_lifetime_bound", "king_thresholds", "king_safe_expiry", "time_reduction", "time_boss_exclusion", "field_levels", "field_projectiles_and_stacking", "fire_normal_and_boss", "black_all_normals", "black_hazards_survive", "black_boss_geometry", "stationary_and_boss_clocks", "reset_everything"]:
		current = method
		var before: int = failures.size()
		call(method)
		if before == failures.size(): passed += 1
	return {"passed":passed,"failures":failures}
func definitions() -> void:
	var m = manager()
	expect(m.registered_ids().size()==30,"exact approved expanded pool")
	var prices := {"sprint":[4,6,9,13],"static_field":[7,10,14],"apple_breeder":[7,10,15],"fire_tail":[11,15,20],"snake_king":[19,27,36],"time_thief":[20,28,38],"black_hole":[15]}
	var rarities := ["common","rare","rare","epic","legendary","legendary","galactic"]
	for index in range(m.MORE_IDS.size()):
		var id: String = m.MORE_IDS[index]
		var definition = m._definitions[id]
		expect(definition.validation_error().is_empty() and definition.icon != null,"valid resource and icon")
		expect(definition.rarity==rarities[index] and definition.max_level==prices[id].size(),"exact rarity and maximum")
		for level in range(1,definition.max_level+1): expect(definition.price_for_level(level)==prices[id][level-1],"exact prices")
	expect(Rarities.WEIGHTS.galactic==5 and Rarities.weights_for_luck(3).galactic==20,"current approved luck profile preserved")
func shop_upgrades() -> void:
	for id in Manager.MORE_IDS:
		var m = Manager.new(889)
		m.register_definition(load("res://resources/powerups/"+id+".tres"))
		var wallet = Wallet.new()
		wallet.collect_apple(10000)
		var maximum: int = 3 if id == "sprint" else m._definitions[id].max_level
		for level in range(1,maximum+1):
			var shop: Dictionary = m.open_shop(level,wallet)
			var offer: Dictionary = shop.offers[0]
			expect(offer.has("id"),"expected a shop offer for " + id)
			if not offer.has("id"): break
			expect(offer.price==ceili(offer.base_price*(1+0.04*level)*0.85-0.0000001),"upcoming round quote")
			expect(m.purchase(shop.session_id,0).ok and m.ability_level(id)==level,"actual upgrade")
			m.close_shop(m.shop_snapshot().session_id)
		var next: Dictionary = m.open_shop(maximum+1,wallet)
		for offer in next.offers: expect(not offer.has("id"),"maxed excluded")
func sprint_levels() -> void:
	for level in range(1,4):
		var m=manager(); m.sandbox_set_level("sprint",level)
		var e=Effects.new(); var r=rules(); var d=Director.new()
		e.configure(m); e.hold(true)
		expect(e.stamina==level*2 and e.sprinting(),"exact initial stamina")
		e.advance(level*2,m,r,d)
		expect(not e.sprinting() and e.stamina==0,"empty ends automatically")
		e.hold(false); e.advance(8,m,r,d)
		expect(is_equal_approx(e.stamina,level*2),"exact eight-second full regeneration")
func sprint_partial_and_release() -> void:
	var m=manager(); m.sandbox_set_level("sprint",3)
	var e=Effects.new();var r=rules();var d=Director.new()
	e.configure(m);e.hold(true);e.advance(2,m,r,d);e.hold(false)
	expect(e.stamina==4 and not e.sprinting(),"release preserves remainder")
	e.advance(1,m,r,d);expect(e.stamina==4.75,"proportional regeneration")
	e.hold(true);e.advance(0.5,m,r,d);expect(e.stamina==4.25,"partial resume no simultaneous regeneration")
func breeder_intervals() -> void:
	for level in range(1,4):
		var m=manager();m.sandbox_set_level("apple_breeder",level)
		var e=Effects.new();var r=rules();var d=Director.new()
		var interval: float=[15.0,12.0,9.0][level-1]
		e.advance(interval-0.01,m,r,d);expect(r.extra_food.is_empty(),"not early")
		e.advance(0.01,m,r,d);expect(r.extra_food.size()==1,"on exact boundary once")
		e.advance(interval,m,r,d);expect(r.extra_food.size()==2,"multiple real extras coexist")
		expect(r.food!=Vector2i(-1,-1),"regular food preserved")
func breeder_safe_full_board() -> void:
	var r=rules();r.golden_chance=1
	var blocked: Array[Vector2i]=r.snake.cells.duplicate()
	blocked.append(Vector2i(0,0))
	for i in range(100):
		var apple: Dictionary=r.spawn_extra(blocked)
		expect(not apple.is_empty() and apple.golden and apple.cell not in blocked and apple.cell!=r.food,"free unique golden spawn")
	var full: Array[Vector2i]=[]
	for y in range(20):
		for x in range(24):full.append(Vector2i(x,y))
	expect(r.spawn_extra(full).is_empty(),"full board safely skips spawn")
func extra_direct_and_growth() -> void:
	var r=rules();var apple:Dictionary=r.spawn_extra([])
	r.extra_food[0].cell=r.snake.head+Vector2i.RIGHT;r.extra_food[0].golden=true
	var length:int=r.snake.cells.size()
	var result:Dictionary=r.step()
	expect(result.get("apple_value",0)==5 and r.score==1 and r.snake.cells.size()==length+1 and r.extra_food.is_empty(),"direct extra gives standard growth and gold value once")
func extra_reservations() -> void:
	var r=rules();var apple:Dictionary=r.spawn_extra([])
	expect(r.collect_extra(apple.id)==1 and r.collect_extra(apple.id)==0 and r.score==1,"one reward per unique ID")
	expect(r.pending_growth_count()==1,"deferred flight growth")
	var old:int=apple.id;r.start_round();apple=r.spawn_extra([])
	expect(apple.id>old,"IDs cannot collide across reset")
	var only: Array[Vector2i]=[apple.cell]
	r.place_food(only,true)
	expect(r.food==Vector2i(-1,-1),"ordinary apple never respawns over another true apple")
func simultaneous_cosmic() -> void:
	var m=manager();m.sandbox_set_level(Manager.COSMIC,1);m.sandbox_set_level("apple_breeder",3)
	var e=Effects.new();var r=rules();var d=Director.new()
	e.advance(27,m,r,d)
	expect(r.extra_food.size()==3,"three actual independent apples")
	var count:int=0;var money:int=0
	for i in range(50):
		for apple in e.advance_extra_apples(0.01,m,r,Vector2(350,350),false):count+=1;money+=apple.value
	expect(count==3 and money==3 and r.extra_food.is_empty() and e.flights.is_empty(),"concurrent complete independent flights no duplicate")
func flame_lifetime_bound() -> void:
	var m=manager();m.sandbox_set_level("fire_tail",3)
	var e=Effects.new();var r=rules();var d=Director.new()
	for i in range(100):e.leave_cell(Vector2i(i%24,0),m)
	expect(e.flames.size()==24,"deduplicated board cells")
	e.advance(1.99,m,r,d);expect(e.flames.size()==24,"full two-second lifetime")
	e.advance(0.01,m,r,d);expect(e.flames.is_empty(),"finite expiration")
func king_thresholds() -> void:
	for level in range(1,4):
		var m=manager();m.sandbox_set_level("snake_king",level)
		var e=Effects.new();var r=rules();var d=Director.new()
		var every:int=6-level
		for i in range(every-1):e.collected(m,r,d)
		expect(e.decoys.is_empty(),"not before threshold")
		e.collected(m,r,d);expect(e.decoys.size()==1,"exact threshold independent of wallet value")
func king_safe_expiry() -> void:
	var m=manager();m.sandbox_set_level("snake_king",3)
	var e=Effects.new();var r=rules();var d=Director.new()
	for i in range(9):e.collected(m,r,d)
	expect(e.decoys.size()==3,"multiple simultaneous helpers")
	for ghost in e.decoys:
		for at in ghost.cells:expect(r.board.contains(at) and at not in r.snake.cells,"safe spawn")
	e.advance(4.99,m,r,d);expect(e.decoys.size()==3,"alive until five seconds")
	e.advance(0.01,m,r,d);expect(e.decoys.is_empty(),"expire exactly")
func time_reduction() -> void:
	for reduction in [0.5,1.0,1.5]:
		var r=Round.new();r.start_run();r.advance_time(2)
		expect(r.reduce_time(reduction) and r.remaining_seconds==18-reduction,"exact reduction")
		r.advance_time(1);expect(r.remaining_seconds==17-reduction and r.elapsed_round_seconds()==3,"reduction persists without advancing other clocks")
		r.reduce_time(100);expect(r.remaining_seconds==0 and r.state==Round.State.ROUND_COMPLETE,"normal completion no negative")
		r.start_next_round();expect(r.remaining_seconds==20,"new round clears reduction")
func time_boss_exclusion() -> void:
	for number in [10,20]:
		var r=Round.new();r.start_test_round(number)
		expect(not r.reduce_time(100) and r.remaining_seconds==60,"both bosses excluded")
func field_levels() -> void:
	for level in range(1,4):
		var r=rules();var d=Director.new();d.start_round(2,r)
		var actor=d.enemy;actor.cell=r.snake.head+Vector2i(0,1);actor._activate(r)
		d.configure_extended(r,level+1,level*0.1+0.1,[],0,[],false)
		actor.phase_left=1;actor._countdown(0.1)
		expect(is_equal_approx(actor.phase_left,1-0.1*(0.9-level*0.1)),"exact movement-only factor")
		actor.cell=Vector2i(0,0);d.configure_extended(r,level+1,level*0.1+0.1,[],0,[],false)
		expect(d.ability_status.movement[d.ability_status.key_for(actor)]==1,"outside restores speed")
func field_projectiles_and_stacking() -> void:
	var r=rules();var d=Director.new();d.start_round(12,r)
	var actor=d.enemy;actor.cell=r.snake.head+Vector2i(0,1);actor._activate(r)
	d.configure_extended(r,4,0.4,[],0,[],false);d.set_time_slow(true)
	expect(d.ability_status.factor(actor)==0.5,"field never scales independent projectile clock")
	d.ability_status.apply(actor,"frost",2)
	expect(d.ability_status.factor(actor)==0,"frost overrides movement")
	d.ability_status.advance(2)
	expect(d.ability_status.factor(actor)==0.5,"no permanent mutation after frost")
func fire_normal_and_boss() -> void:
	for number in [2,10,20]:
		var r=rules();var d=Director.new();d.start_round(number,r)
		if number in [10,20]:d.begin_boss_fight(r)
		else:d.enemy._activate(r)
		var at:Vector2i=d.enemy.body_cells_at(d.enemy.cell)[0]
		d.configure_extended(r,0,0,[{"cell":at,"remaining":2}],3,[],false)
		expect(is_equal_approx(d.ability_status.factor(d.enemy,number in [10,20]),0.7 if number in [10,20] else 0),"normal stun, boss thirty-percent slow")
		expect(not d.actors.is_empty(),"fire never kills")
		d.ability_status.advance(3);expect(d.ability_status.factor(d.enemy,number in [10,20])==1,"status expires")
func black_all_normals() -> void:
	for number in range(1,20):
		if number==10:continue
		var r=rules();var d=Director.new(98+number);d.start_round(number,r);d.enemy._activate(r)
		d.black_hole=true
		var actor=d.enemy;var before:Vector2i=actor.cell
		d._pull_enemies(0.06,r)
		expect(actor.cell!=before,"normal enemy pulled round %d"%number)
		var cells:Array[Vector2i]=actor.body_cells_at(actor.cell)
		expect(not d.resolve_black_hole_contact(cells).is_empty(),"whole normal body safely destroyed")
		for remaining in d.actors:expect(remaining.ability_defeated,"no living body remains")
func black_hazards_survive() -> void:
	var r=rules();var d=Director.new();d.start_round(13,r);d.enemy._activate(r)
	var actor=d.enemy
	actor.projectiles.append({"cell":Vector2i(0,0),"direction":Vector2i.RIGHT,"remaining":0.1})
	d.black_hole=true;d.resolve_black_hole_contact(actor.body_cells_at(actor.cell))
	expect(actor.projectiles.size()==1 and actor.ability_defeated,"independent projectiles survive body destruction")
func black_boss_geometry() -> void:
	for number in [10,20]:
		var r=rules();var d=Director.new(771);d.start_round(number,r);d.begin_boss_fight(r)
		d.black_hole=true
		for i in range(8):d._pull_enemies(0.65,r)
		var boss=d.enemy
		expect(boss.phase=="active" and not boss.body_cells_at(boss.cell).is_empty(),"boss remains alive")
		for at in boss.body_cells_at(boss.cell):expect(r.board.contains(at),"complete boss remains in bounds")
		expect(d.resolve_black_hole_contact(boss.body_cells_at(boss.cell)).is_empty(),"black hole alone cannot destroy bosses")
func reset_everything() -> void:
	var m=manager()
	for id in Manager.MORE_IDS:m.sandbox_set_level(id,m._definitions[id].max_level)
	var e=Effects.new();e.configure(m);e.hold(true);e.leave_cell(Vector2i.ONE,m)
	e.reset();m.reset_run()
	expect(not e.sprinting() and e.flames.is_empty() and e.decoys.is_empty() and e.flights.is_empty() and m.owned_snapshot().is_empty(),"no run state leaks")

func stationary_and_boss_clocks() -> void:
	var model=rules();var rammer_director=Director.new();rammer_director.start_round(14,model)
	var rammer=rammer_director.enemy
	rammer.cell=model.snake.head+Vector2i(0,1);rammer._activate(model)
	rammer_director.configure_extended(model,4,0.4,[],0,[],false)
	rammer.phase_left=1;rammer._countdown(0.1)
	expect(is_equal_approx(rammer.phase_left,0.9),"charge preparation clock unchanged")
	rammer.phase="charging";rammer.phase_left=1;rammer._countdown(0.1)
	expect(is_equal_approx(rammer.phase_left,0.94),"actual charge movement slowed")
	for number in [1,4,7,11]:
		var r=rules();var d=Director.new();d.start_round(number,r)
		var actor=d.enemy;actor._activate(r);actor.cell=r.snake.head+Vector2i(0,1)
		d.configure_extended(r,4,0.4,[],0,[],false)
		expect(d.ability_status.movement[d.ability_status.key_for(actor)]==1,"stationary hazard/attack clocks are not movement")
	for number in [10,20]:
		var r=rules();var d=Director.new(909);d.start_round(number,r);d.begin_boss_fight(r)
		var boss=d.enemy
		var before:float=boss._move_left if number==10 else boss._core_left
		var geometry:Array[Vector2i]=boss.body_cells_at(boss.cell)
		boss.black_hole_pull(r)
		var after:float=boss._move_left if number==10 else boss._core_left
		expect(after<before and is_equal_approx(before-after,0.075),"weak pull advances only validated movement deadline")
		expect(geometry==boss.body_cells_at(boss.cell) and boss.phase=="active","no external geometry commit or phase reset")
