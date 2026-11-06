extends RefCounted
const Board = preload("res://scripts/core/snake_board.gd")
const Rules = preload("res://scripts/core/snake_rules.gd")
const View = preload("res://scripts/presentation/board_view.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")
const Gravity = preload("res://scripts/enemies/gravity_core_enemy.gd")
const Art = preload("res://scripts/presentation/snake_art.gd")
var passed: int = 0
var failures: Array[String] = []
func check(value: bool, message: String) -> void:
	if value:passed += 1
	else:failures.append("runtime performance: "+message)
func run() -> Dictionary:
	var bulges: Array = [{"age":0.0},{"age":0.12},{"age":0.33},{"age":0.5}]
	for total in [80.0,400.0,13000.0]:
		var identical: bool = true
		for at in range(0,int(total)+1,7):
			var distance: float = float(at)
			var width: float = Art.radius_at(distance,total,10.5,68.0,0.5)
			var resting: float = width
			for bulge in bulges:
				var progress: float = clampf(float(bulge.age)/0.55,0.0,1.0)
				var deviation: float = (distance-progress*minf(total,180.0))/14.0
				width *= 1.0 + exp(-deviation*deviation)*0.16*sin(progress*PI)
			if Art.radius_at(distance,total,10.5,68.0,0.5,bulges) != minf(width,resting*1.20):identical = false
		check(identical,"digestion widths exactly equal old formula across "+str(total)+" pixels")
	var board = Board.new()
	var capacity: int = board.columns * board.rows
	for count in [0,3,120,300,capacity]:
		var occupied: Array[Vector2i] = []
		for index in range(count):occupied.append(Vector2i(index % board.columns, index / board.columns))
		occupied.append(Vector2i(-1,-1)); occupied.append_array(occupied.duplicate())
		var expected: Array[Vector2i] = []
		for y in range(board.rows):
			for x in range(board.columns):
				if Vector2i(x,y) not in occupied:expected.append(Vector2i(x,y))
		check(board.free_cells(occupied) == expected,"free-cell order and duplicate/outside handling "+str(count))
	for length in [3,120,300,capacity]:
		var rules = Rules.new(board.columns, board.rows, 666);rules.start_round(length-3)
		var view = View.new();view.reset_visuals(rules)
		for index in range(view._previous.size()):view._previous[index] = view._cells[mini(index+1,view._cells.size()-1)]
		for alpha in [0.0,0.37,1.0]:
			var positions: PackedVector2Array = view.visual_positions(alpha)
			var expected := PackedVector2Array()
			for index in range(positions.size()):
				expected.append(positions[index])
				if index+1 < positions.size() and view._current == view._cells and not view._previous.is_empty():
					var corner: Vector2 = view._center(view._cells[index+1])
					if not corner.is_equal_approx(positions[index]) and not corner.is_equal_approx(positions[index+1]):expected.append(corner)
			check(view.visual_path(alpha) == expected,"identical path geometry "+str(length)+"/"+str(alpha))
			view._alpha = alpha
			view._draw_positions_cache = view.visual_positions()
			view._drawing_geometry = true;view._draw_path_valid = false
			check(view.visual_path() == expected and view.visual_path() == expected,"same-draw cache preserves exact interpolation")
			view._drawing_geometry = false
		view.free()
	# Large overlapping gravity snapshots retain the exact first-seen union.
	var rules = Rules.new(board.columns, board.rows, 333); rules.start_round()
	var director = Director.new(222)
	for index in range(8):
		var actor = Gravity.new(index+100)
		actor.cell = Vector2i(2+index*2,mini(7, board.rows - 3));actor.next_cell = actor.cell
		actor._activate(rules); actor._warn_field(rules)
		for effect in actor.effects: effect.phase = "active"
		director.actors.append(actor)
	director.enemy = director.actors[0]
	var expected: Dictionary = {"warning_cells":[],"danger_cells":[]}
	for actor in director.actors:
		var snapshot: Dictionary = actor.snapshot()
		for key in expected:
			for cell in snapshot.get(key,[]):
				if cell not in expected[key]:expected[key].append(cell)
	var result: Dictionary = director.snapshot()
	for key in expected:check(result[key] == expected[key],"ordered field union unchanged "+key)
	check(result.actors.size() == 8 and result.effect_cells.size() > 100,"no effects or actors dropped")
	var warnings: Array = []
	for actor in director.actors:
		for effect in actor.effects:effect.phase = "warning"
		for cell in actor.snapshot().warning_cells:
			if cell not in warnings:warnings.append(cell)
	check(warnings.size() > 100 and director.snapshot().warning_cells == warnings,"large warning union preserves exact order")
	return {"passed":passed,"failures":failures}
