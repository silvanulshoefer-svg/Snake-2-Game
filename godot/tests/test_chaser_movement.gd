extends RefCounted
const Chaser=preload("res://scripts/enemies/chaser_enemy.gd")
const Rules=preload("res://scripts/core/snake_rules.gd")
var passed: int=0
var failures: Array[String]=[]
func check(value: bool,message: String) -> void:
	if value: passed+=1
	else: failures.append("Chaser movement: "+message)
func run() -> Dictionary:
	var r=Rules.new(24,20,37); r.start_round()
	r.snake.cells.assign([Vector2i(1,1),Vector2i(0,1),Vector2i(0,2)])
	r.food=Vector2i(23,0)
	for seed_value in range(40):
		var c=Chaser.new(seed_value); c.start(r)
		check(c.phase=="warning" and c.snapshot().body_cells.size()==4,"spawn square and original warning lifecycle")
		check(is_equal_approx(c.phase_left,c.Balance.SPAWN_WARNING_SECONDS),"full warning retained")
		for spot in c.body_cells_at(c.cell): check(r.board.contains(spot),"complete spawn fits")
	var c=Chaser.new(37); c.cell=Vector2i(10,8); c.phase="active"
	for cycle in range(5):
		for direction in Chaser.DIRECTIONS:
			c.cell=Vector2i(10,8); r.enemy_lure=c.cell+direction*4; c._activate(r)
			var before: Vector2i=c.cell
			var planned: Array=c.snapshot().next_body_cells
			c.advance_time(c._step_seconds-0.001,r)
			check(c.cell==before,"no early step")
			c.advance_time(0.001,r)
			check(c.cell==before+direction and c.heading==direction,"eight-direction movement commits exactly once")
			check(c.snapshot().body_cells==planned,"collision matches committed plan")
			for spot in c.body_cells_at(c.cell): check(c.hits_snake([spot]),"every body cell lethal")
	# The old bottom-row rotation trap no longer exists for a square body.
	c.cell=Vector2i(6,18); c.next_cell=c.cell+Vector2i.UP; c.phase_left=0
	c._move_planned(r)
	check(c.cell==Vector2i(6,17),"square can leave former bottom-row trap")
	for direction in Chaser.DIRECTIONS:
		c.cell=Vector2i(10,8)
		for spot in c.body_cells_at(c.cell+direction):
			r.snake.cells.assign([Vector2i.ZERO,spot])
			check(not c._edge_clear(c.cell,c.cell+direction,r,true),"destination body blocks every tail cell")
	r.snake.cells.assign([Vector2i(1,1),Vector2i(0,1),Vector2i(0,2)])
	c.cell=Vector2i(5,5); c.external_reserved.assign([Vector2i(7,5)])
	check(not c._edge_clear(c.cell,c.cell+Vector2i(1,1),r,true),"no diagonal corner cut")
	r.enemy_lure=Vector2i(12,5); c._activate(r)
	check(c.next_cell!=c.cell and c._edge_clear(c.cell,c.next_cell,r,true),"pathfinder detours around obstacle")
	c.external_reserved.clear()
	for direction in Chaser.DIRECTIONS:
		c.cell=Vector2i(10,8); c.next_cell=c.cell+direction
		r.snake.cells.assign([Vector2i.ZERO,c.next_cell+Vector2i.ONE])
		c._move_planned(r)
		check(c.cell==Vector2i(10,8),"live occupancy rechecked before commit")
	return {"passed":passed,"failures":failures}
