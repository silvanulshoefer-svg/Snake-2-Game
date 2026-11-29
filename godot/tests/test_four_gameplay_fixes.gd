extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Rules = preload("res://scripts/core/snake_rules.gd")
const Worm = preload("res://scripts/enemies/machine_worm_boss.gd")
const Ram = preload("res://scripts/enemies/rammer_enemy.gd")
var failures: Array[String] = []
var checks := 0
var base := "user://tests/four_fixes_%d" % OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok: failures.append(msg)

func app_fixture():
	var app = Main.instantiate()
	app.automatic_ticks = false
	app.import_legacy_scores = false
	app.database_path = base + ".sqlite3"
	app.preferences_path = base + ".cfg"
	app.display_preferences_path = base + ".display.cfg"
	root.add_child(app)
	app.set_process(false)
	return app

func check_worm_blocked_turn_and_laser() -> void:
	var rules := Rules.new(40, 20, 19)
	rules.start_round()
	var boss := Worm.new(503)
	boss.start(rules)
	boss.begin_fight(rules)
	rules.snake.cells.assign([Vector2i(36,19), Vector2i(37,19), Vector2i(38,19)])
	rules.snake.direction = Vector2i.LEFT
	rules.request_turn(Vector2i.DOWN)
	boss._plan_step(rules)
	var start := boss.cell
	for i in 20:
		boss.advance_time(0.25, rules, true)
	check(boss.cell != start and boss.phase == "active" and boss._recovery_count == 0,
		"an impossible queued player turn must not freeze a legal boss route")
	rules.clear_turns()
	rules.snake.cells.assign([Vector2i(36,3), Vector2i(37,3), Vector2i(38,3)])
	var lane: Array[Vector2i] = []
	for x in 40: lane.append(Vector2i(x,3))
	boss.attacks.clear()
	boss._add_attack("boss_laser", lane, lane[0], Vector2i.RIGHT, 0.05, 0.5)
	boss.advance_time(0.05, rules, true)
	check(boss.attacks.size() == 1 and boss.attacks[0].phase == "warning", "occupied laser remains announced")
	rules.snake.cells.assign([Vector2i(36,12), Vector2i(37,12), Vector2i(38,12)])
	boss.advance_time(0.12, rules, true)
	check(boss.attacks.size() == 1 and boss.attacks[0].phase == "active", "same laser fires when released")
	var move_left := boss._move_left
	boss.advance_ability_time(0.0, 0.08, rules, true, 0.08)
	check(is_equal_approx(move_left,boss._move_left), "zero actor time pauses movement under stun")
	boss.advance_ability_time(0.06, 0.06, rules, true, 0.06)
	check(not is_equal_approx(move_left,boss._move_left), "movement clock resumes after stun")


func run() -> void:
	check_worm_blocked_turn_and_laser()
	for tier in ["normal", "extreme"]:
		for pos in [Vector2i(2,3),Vector2i(36,3),Vector2i(2,16),Vector2i(36,16)]:
			var rules := Rules.new(40,20,123)
			rules.start_round()
			rules.snake.cells.assign([pos,pos + Vector2i.DOWN,pos + 2*Vector2i.DOWN])
			rules.snake.direction = Vector2i.RIGHT
			var worm := Worm.new(503)
			worm.configure_difficulty(tier)
			worm.start(rules)
			worm.begin_fight(rules)
			var moves := 0
			var max_still := 0.0
			var still := 0.0
			var t := 0.0
			while t < 60:
				var previous := worm.cell
				var step := minf(.05,maxf(.000001,worm.phase_left))
				worm.advance_time(step,rules,true)
				t += step
				if worm.cell != previous:
					moves += 1
					still = 0.0
					check(worm.segments.size() == 7 and worm._path_geometry_is_valid(worm.head_path,rules),"legal body")
				elif worm.phase == "active":
					still += step
					max_still = maxf(still,max_still)
			print("WORM ",tier," ",pos," moves ",moves," still ",max_still," phase ",worm.phase," cell ",worm.cell)
			check(moves > 45 and max_still < 2., "worm mobility "+tier+str(pos))
	for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]:
		var rules := Rules.new(80,60,321)
		rules.start_round()
		rules.snake.cells.assign([Vector2i(40,30)+dir*22])
		rules.snake.direction = dir if dir.length_squared() == 1 else Vector2i(dir.x,0)
		var runs := []
		for tier in ["normal","extreme"]:
			var actor := Ram.new(77)
			actor.configure_difficulty(tier)
			actor.start(rules)
			actor.cell = Vector2i(40,30)
			actor._activate(rules)
			actor._prepare_charge(rules)
			check(actor.charge_direction == dir and actor.phase == "attack_warning","aim "+str(dir)+tier)
			runs.append([actor.charge_steps_left,actor._charge_step_seconds()])
			var warning := actor.warning_cells()
			actor.advance_time(actor.phase_left,rules)
			while actor.phase == "charging":
				var sweep := actor._step_sweep(actor.cell,dir)
				check(sweep.all(func(at): return warning.has(at)),"sweep in warning")
				actor.advance_time(actor.phase_left,rules)
		check(runs[0][0]*2 == runs[1][0] and is_equal_approx(runs[0][1]*.5,runs[1][1]),"rammer extreme double "+str(dir))
	var app = app_fixture()
	app._start_roguelike_run()
	app.difficulty = "extreme"
	app.round_manager.round_number = 17
	app.round_manager.completed_rounds = 17
	app.round_manager.state = app.RoundManagerScript.State.ROUND_COMPLETE
	app._open_shop()
	check(app._save_shop_checkpoint(),"round 17 checkpoint")
	app.power_up_manager.close_shop(int(app.power_up_manager.shop_snapshot().session_id))
	app.round_manager.start_next_round()
	app._start_roguelike_round()
	app.rules.snake.cells.assign([Vector2i(4,10),Vector2i(3,10),Vector2i(2,10),Vector2i(1,10)])
	app.rules.snake.direction = Vector2i.RIGHT
	for i in app.enemy_director.actors.size():
		var core = app.enemy_director.actors[i]
		core.cell = Vector2i(20 + 8 * i, 13)
		core._activate(app.rules)
	app._advance_gravity_jump(2.85)
	check(app._gravity_phase == app.GravityPhase.WARNING and app._gravity_caster == app.enemy_director.actors[0],"shared first owner")
	check(app._save_gravity_checkpoint(), "warning phase can be saved")
	var warned: Dictionary = app.run_checkpoint.load_checkpoint()
	var restored_warning: Dictionary = app.GravityCheckpoint.decode(warned.get("gravity_runtime"), app.rules.board)
	check(not restored_warning.is_empty() and restored_warning.owner == 0
		and restored_warning.controller._gravity_target == app._gravity_target, "warning keeps one owner and target")
	app._advance_gravity_jump(1.15)
	var origin: Vector2i = app.rules.snake.head
	var target: Vector2i = app._gravity_step_exit()
	check(target != Vector2i(-1,-1),"ready safe target")
	app.elapsed = app.movement_step_seconds()
	app.advance(0.001)
	check(app.rules.snake.cells.size() == 4 and app.rules.snake.cells[0] == target and app.rules.snake.cells[1] == origin,"head only crosses through the actual controller")
	check(app._gravity_phase == app.GravityPhase.TRANSFERRING,"the movement step opens the portal pair")
	app._advance_gravity_jump(5)
	check(app._gravity_phase == app.GravityPhase.TRANSFERRING and app._gravity_clock == 4.0,"one pending transfer deadline")
	check(app._save_gravity_checkpoint(),"save active transfer")
	var body: Array = app.rules.snake.cells.duplicate()
	app.queue_free()
	await process_frame
	app = app_fixture()
	app._continue_saved_run()
	check(app.screen == "playing" and app.rules.snake.cells == body and app._gravity_clock == 4.0 and app._gravity_phase == app.GravityPhase.TRANSFERRING,"restore split body and clock")
	for i in 3:
		app.rules.step()
		app._update_gravity_transfer()
	check(app._gravity_phase == app.GravityPhase.CLOSING and app.rules.snake.cells.size() == 4,"tail closes")
	var closing: Dictionary = app.GravityCheckpoint.decode(app.GravityCheckpoint.encode(app), app.rules.board)
	check(not closing.is_empty() and closing.controller._gravity_closing_left == 0.25, "closing phase and timing are serializable")
	app._advance_gravity_jump(.25)
	check(app._gravity_phase == app.GravityPhase.WARNING and app._gravity_caster == app.enemy_director.actors[1],"second waits and warns")
	print("CHECKS ", checks, " FAILURES ", failures)
	app.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
