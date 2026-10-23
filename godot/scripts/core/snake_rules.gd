class_name SnakeRules
extends RefCounted
## Port of snake_game/model.py. No nodes, rendering, input or persistence.

const BoardScript = preload("res://scripts/core/snake_board.gd")
const BodyScript = preload("res://scripts/core/snake_body.gd")
enum Phase { MENU, RUNNING, PAUSED, GAME_OVER, WON }

var board = BoardScript.new()
var snake = BodyScript.new()
var score: int = 0
var phase: int = Phase.MENU
var food: Vector2i = Vector2i(-1, -1)
var _pending: Vector2i = Vector2i.ZERO
var _random := RandomNumberGenerator.new()

func _init(columns: int = 24, rows: int = 20, random_seed: int = -1) -> void:
	board = BoardScript.new(columns, rows)
	if random_seed >= 0:
		_random.seed = random_seed
	else:
		_random.randomize()
	_reset()

func _reset() -> void:
	var center := Vector2i(board.columns / 2, board.rows / 2)
	var initial: Array[Vector2i] = [center, center + Vector2i.LEFT, center + Vector2i.LEFT * 2]
	snake = BodyScript.new(initial, Vector2i.RIGHT)
	score = 0
	_pending = Vector2i.ZERO
	_spawn_food()

func start_round() -> void:
	_reset()
	phase = Phase.RUNNING

func request_turn(direction: Vector2i) -> bool:
	if phase != Phase.RUNNING or _pending != Vector2i.ZERO:
		return false
	if not [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].has(direction):
		return false
	if direction == snake.direction or direction == -snake.direction:
		return false
	_pending = direction
	return true

func toggle_pause() -> void:
	if phase == Phase.RUNNING:
		phase = Phase.PAUSED
	elif phase == Phase.PAUSED:
		phase = Phase.RUNNING

func step() -> void:
	if phase != Phase.RUNNING:
		return
	if _pending != Vector2i.ZERO:
		snake.direction = _pending
		_pending = Vector2i.ZERO
	var next: Vector2i = snake.head + snake.direction
	var growing: bool = next == food
	var occupied: Array[Vector2i] = snake.cells.duplicate()
	if not growing:
		occupied.pop_back()
	if not board.contains(next) or occupied.has(next):
		phase = Phase.GAME_OVER
		return
	snake.cells.push_front(next)
	if growing:
		score += 1
		_spawn_food()
		if food == Vector2i(-1, -1):
			phase = Phase.WON
	else:
		snake.cells.pop_back()

func _spawn_food() -> void:
	var free: Array[Vector2i] = board.free_cells(snake.cells)
	food = free[_random.randi_range(0, free.size() - 1)] if not free.is_empty() else Vector2i(-1, -1)
