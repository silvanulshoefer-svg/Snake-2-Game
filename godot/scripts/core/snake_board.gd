class_name SnakeBoard
extends RefCounted
## Grid geometry only; drawing and input belong to other nodes.

const DEFAULT_COLUMNS := 40
const DEFAULT_ROWS := 20

var columns: int
var rows: int

func _init(width: int = DEFAULT_COLUMNS, height: int = DEFAULT_ROWS) -> void:
	assert(width >= 4 and height >= 4, "The board must be at least 4 x 4 cells.")
	columns = width
	rows = height

func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < columns and cell.y >= 0 and cell.y < rows

func free_cells(occupied: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var blocked: Dictionary = {}
	for cell in occupied: blocked[cell] = true
	for y in range(rows):
		for x in range(columns):
			var cell := Vector2i(x, y)
			if not blocked.has(cell):
				result.append(cell)
	return result
