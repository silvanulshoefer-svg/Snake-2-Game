extends RefCounted
## One claimed apple, advanced only by active gameplay. Pixels are board-local;
## the controller supplies the same interpolated head used by the renderer.
const Layout = preload("res://scripts/presentation/board_layout.gd")
const MIN_FLIGHT_SECONDS: float = 0.10
const CONTACT_PIXELS: float = 3.5
var cosmic: bool = false
var active: bool = false
var position := Vector2.ZERO
var age: float = 0.0
var golden: bool = false
var segment: int = 0 # Body index the apple flies to; 0 = head (Segmentmagnet uses > 0).
var _speed: float = 0.0


func start(origin: Vector2, is_golden: bool, is_cosmic: bool = false) -> void:
	active = true
	cosmic = is_cosmic
	position = origin
	golden = is_golden
	segment = 0
	age = 0.0
	_speed = 0.0


func advance(seconds: float, head: Vector2, cell_size: float, step_seconds: float) -> bool:
	if not active or not is_finite(seconds) or seconds <= 0.0: return false
	var remaining: float = seconds
	while remaining > 0.000000001:
		var slice: float = minf(remaining, 1.0 / 120.0)
		remaining -= slice
		age += slice
		var distance: float = position.distance_to(head)
		var desired: float = clampf(maxf(distance * 8.0, cell_size * 2.2 / step_seconds), cell_size * 8.0, cell_size * 48.0)
		if cosmic: desired = maxf(cell_size * 120.0, distance / 0.045)
		_speed = desired if cosmic else move_toward(_speed, desired, cell_size * 100.0 * slice)
		position = position.move_toward(head, _speed * slice)
		if age >= (0.025 if cosmic else MIN_FLIGHT_SECONDS) and position.distance_to(head) <= CONTACT_PIXELS:
			# The arrival tolerance is smaller than the visible apple/head overlap.
			active = false
			return true
	return false


func reset() -> void:
	active = false
	segment = 0
	cosmic = false
	age = 0.0
	_speed = 0.0


func snapshot() -> Dictionary:
	return {"active": active, "position": position, "age": age, "golden": golden, "cosmic": cosmic}


## Nearest surface body segment (index >= 1) within the Segmentmagnet radius, else -1.
static func segment_magnet_target(snake_rules, radius: float, cell: Vector2i) -> int:
	if radius <= 0.0: return -1
	var best: int = -1
	var best_distance: float = INF
	var cells: Array[Vector2i] = snake_rules.snake.cells
	for index in range(1, cells.size()):
		if index < snake_rules.segment_underground.size() and snake_rules.segment_underground[index]: continue
		var distance: float = Vector2(cell - cells[index]).length()
		if distance <= radius and distance < best_distance:
			best = index
			best_distance = distance
	return best


static func magnet_target_position(snake_rules, segment: int, head: Vector2) -> Vector2:
	var cells: Array[Vector2i] = snake_rules.snake.cells
	if segment <= 0 or cells.size() < 2: return head
	return Layout.cell_center(cells[mini(segment, cells.size() - 1)])
