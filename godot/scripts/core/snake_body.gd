class_name SnakeBody
extends RefCounted
## Head-first body cells and the committed direction of one snake.

var cells: Array[Vector2i] = []
var direction: Vector2i = Vector2i.RIGHT
var head: Vector2i:
	get:
		return cells[0]

func _init(initial_cells: Array[Vector2i] = [], heading: Vector2i = Vector2i.RIGHT) -> void:
	cells.assign(initial_cells)
	direction = heading
