extends RefCounted
const Rules=preload("res://scripts/core/snake_rules.gd")
const Director=preload("res://scripts/enemies/enemy_director.gd")
const Board=preload("res://scripts/presentation/board_view.gd")
const Status=preload("res://scripts/enemies/enemy_ability_status.gd")
const EnemyView=preload("res://scripts/presentation/enemy_view.gd")
const AbilityHud=preload("res://scripts/ui/ability_status_view.gd")
const HydraArt=preload("res://scripts/presentation/chaos_hydra_art.gd")
var passed: int=0
var failures: Array[String]=[]

func expect(ok: bool, message: String) -> void:
	if ok: passed+=1
	else: failures.append(message)

func run(_tree: SceneTree=null) -> Dictionary:
	_test_boundaries()
	_test_status_factors()
	_test_body_and_head()
	_test_visual_lookup()
	_test_hud()
	_test_enemy_body_membership()
	_test_neck_polygons()
	return {"passed":passed,"failures":failures}

func _test_boundaries() -> void:
	# snapshot.phase_left is the existing public scheduler contract. Compare
	# every actor family through changing clocks and independent child statuses.
	for round_number in range(1,21):
		var rules=Rules.new(24,20,1234)
		rules.start_round()
		var director=Director.new(100+round_number)
		director.start_round(round_number,rules)
		if round_number in [10,20]: director.begin_boss_fight(rules)
		elif director.enemy.has_method("_activate"): director.enemy._activate(rules)
		for step in range(64):
			if step==8: director.set_time_slow(true)
			if step==16: director.apply_frost(rules.snake.head,100,0.31)
			if step==24: director.set_time_slow(false)
			if step==32: director.apply_shockwave(rules.snake.head,100,0.18)
			var old: float=float(director.snapshot().phase_left)
			var direct: float=director.next_update_boundary()
			expect(old==direct,"identical deadline round%d step%d: %.12f /%.12f"%[round_number,step,old,direct])
			director.advance_time(0.05,rules,step*0.05,false,true)
			director.advance_effect_time(0.05)
		director.clear()

func _test_status_factors() -> void:
	var director=Director.new(1)
	var actor=director._create_actor("beetle")
	var status=Status.new()
	for slow in [false,true]:
		status.time_slow=slow
		for boss in [false,true]:
			for bits in range(8):
				status.records.clear()
				for entry in [[1,"frost"],[2,"stun"],[4,"heat"]]:
					if bits&int(entry[0]): status.apply(actor,String(entry[1]),0.7)
				expect(status.factor(actor,boss)==float(status.flags(actor,boss).clock_speed),"clock/display factor agrees for all status combinations")

func _test_body_and_head() -> void:
	var rules=Rules.new(24,20,55)
	rules.start_round()
	var board=Board.new()
	for length in [3,100,200,400]:
		rules.reconfigure_length(length)
		board.reset_visuals(rules)
		for alpha in [0.0,0.21,0.5,0.94,1.0]:
			board.present(rules,alpha)
			expect(board.visual_head_position().is_equal_approx(board.visual_positions()[0]),"head-only equals full interpolation length%d"%length)
		var previous: Array[Vector2i]=rules.snake.cells.duplicate()
		rules.snake.cells[0]=rules.snake.head+Vector2i.RIGHT
		board.advance_step(previous,rules,0)
		board.present(rules,0.43)
		expect(board.visual_head_position().is_equal_approx(board.visual_positions()[0]),"moving head-only sample agrees")
	var current: Array[Vector2i]=[Vector2i(0,5),Vector2i(23,5),Vector2i(22,5)]
	var previous: Array[Vector2i]=[Vector2i(23,5),Vector2i(22,5),Vector2i(21,5)]
	rules.snake.cells.assign(current)
	board.advance_step(previous,rules,0)
	for alpha in [0.0,0.2,0.5,0.8,1.0]:
		board.present(rules,alpha)
		expect(board.visual_head_position().is_equal_approx(board.visual_positions()[0]),"portal head sample preserves wrapping")
	for source in [[Vector2i(1,1),Vector2i(1,2),Vector2i(2,2)], [Vector2i(1,1),Vector2i(1,2),Vector2i(1,1)]]:
		rules.snake.cells.assign(source)
		for at in [Vector2i(1,1),Vector2i(2,2),Vector2i(0,0)]:
			var shortened: Array[Vector2i]=rules.snake.cells.duplicate()
			shortened.pop_back()
			expect(rules._body_contains(at,false)==shortened.has(at),"tail-excluding collision preserves duplicate-body cases")
			expect(rules._body_contains(at,true)==rules.snake.cells.has(at),"growing collision includes tail")
	board.free()

func _test_visual_lookup() -> void:
	var rules=Rules.new(24,20,17)
	rules.start_round()
	var director=Director.new(20)
	director.start_round(13,rules)
	var actor=director.enemy
	actor._activate(rules)
	for index in range(6): actor.projectiles.append({"cell":Vector2i(1+index,2),"direction":Vector2i.DOWN,"remaining":0.1})
	actor.projectiles.append(actor.projectiles[0].duplicate(true))
	var view=EnemyView.new()
	var source: Dictionary=director.snapshot()
	view.present(source,"classic")
	for effect in source.effect_cells:
		if effect.kind!="projectile": continue
		var expected: String=""
		for projectile in view._projectile_visuals:
			if projectile.cell==effect.cell and projectile.heading==effect.heading:
				expected=projectile.key
				break
		expect(view._projectile_effect_key(effect)==expected,"indexed projectile preserves first-match identity")
	var initial: Dictionary=view._snapshot.duplicate(true)
	source.actors[0].projectiles.clear()
	expect(view._snapshot==initial,"public presentation retains detached input contract")
	actor.projectiles.clear()
	view.present(director.snapshot(),"garden",true)
	expect(view._projectile_key_lookup.is_empty() and view._visible_effects().is_empty(),"next snapshot retires projectile lookup/effect caches")
	view.clear()
	expect(view._projectile_key_lookup.is_empty() and view._presentation_hazard_cells().warning.is_empty(),"clear retires all visual indexes")
	view.free()
	director.clear()

func _test_hud() -> void:
	var tree: SceneTree=Engine.get_main_loop()
	var hud=AbilityHud.new()
	tree.root.add_child(hud)
	hud.size=Vector2(220,326)
	var data: Dictionary={"portal_level":1,"portal_charges":3,"slots":[],"extended":{"products":[]}}
	hud.present(data)
	var label_before: String=hud._portal.text
	var rects: Array=hud._slot_rects.duplicate()
	hud.present(data)
	expect(hud._portal.text==label_before and hud._slot_rects==rects,"identical HUD data preserves controls/layout")
	data.portal_charges=2
	hud.present(data)
	expect(hud._portal.text!=label_before and "2" in hud._portal.text,"changed HUD values appear immediately")
	data.extended.products.append({"name":"test"})
	expect(hud.state.extended.products.is_empty(),"HUD comparison state is detached from caller mutation")
	hud.compact=true
	hud._layout()
	expect(hud._slot_rects[0].size.y==55,"compact layout changes despite identical game data")
	hud.size=Vector2(700,148)
	hud._layout()
	expect(hud._slot_rects[6].end.x<=hud.size.x,"resized HUD recomputes all slot bounds")
	hud.free()

func _test_enemy_body_membership() -> void:
	var rules=Rules.new(24,20,9)
	rules.start_round()
	var director=Director.new(12)
	var actor=director._create_actor("beetle")
	actor.cell=Vector2i(9,10)
	actor.heading=Vector2i.RIGHT
	for length in [3,100,200,400]:
		rules.reconfigure_length(length)
		for allow_head in [false,true]:
			for y in range(0,20,3):
				for x in range(0,24,3):
					var target:=Vector2i(x,y)
					var expected: bool=true
					for at in actor.body_cells_at(target,Vector2i.RIGHT):
						if not rules.board.contains(at): expected=false
						for index in range(rules.snake.cells.size()):
							if rules.snake.cells[index]==at and (index!=0 or not allow_head): expected=false
					expect(actor._can_move(target,rules,allow_head,Vector2i.RIGHT)==expected,"native body membership preserves head exception and full footprint")

func _test_neck_polygons() -> void:
	for index in range(360):
		var normal: Vector2=Vector2.from_angle(index*TAU/360.0)
		for side in [-1.0,1.0]:
			var polygon: PackedVector2Array=HydraArt.neck_leaf_polygon(Vector2(300,300),normal,side)
			expect(Geometry2D.triangulate_polygon(polygon).size()==6,"garden Hydra leaf triangulates through every neck angle")
	for normal in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2(.00000001,1)]:
		expect(Geometry2D.triangulate_polygon(HydraArt.neck_leaf_polygon(Vector2(300,300),normal,1)).size()==6,"degenerate/clamped neck retains a valid leaf")
