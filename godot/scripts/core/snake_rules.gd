class_name SnakeRules
extends RefCounted
## Classic raster rules with a bounded turn queue. No rendering or persistence.

const BoardScript = preload("res://scripts/core/snake_board.gd")
const BodyScript = preload("res://scripts/core/snake_body.gd")
enum Phase { MENU, RUNNING, PAUSED, GAME_OVER, WON }

const MAX_QUEUED_TURNS: int = 3
const INITIAL_LENGTH: int = 3

var board = BoardScript.new()
var snake = BodyScript.new()
var score: int = 0
var phase: int = Phase.MENU
var food: Vector2i = Vector2i(-1, -1)
var _turn_queue: Array[Vector2i] = []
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
	clear_turns()
	_spawn_food()

func start_round() -> void:
	_reset()
	phase = Phase.RUNNING

func request_turn(direction: Vector2i) -> bool:
	if phase != Phase.RUNNING or _turn_queue.size() >= MAX_QUEUED_TURNS:
		return false
	if not [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].has(direction):
		return false
	var previous: Vector2i = snake.direction if _turn_queue.is_empty() else _turn_queue.back()
	if direction == previous or direction == -previous:
		return false
	_turn_queue.append(direction)
	return true

func clear_turns() -> void:
	_turn_queue.clear()

func queued_turns() -> Array[Vector2i]:
	return _turn_queue.duplicate()

func shrink_tail(amount: int) -> int:
	# Enemy penalties remove only existing tail segments. Scores and accepted
	# future turns still describe the same run and must not be rewritten.
	if phase != Phase.RUNNING or amount <= 0:
		return 0
	var removed: int = mini(amount, maxi(0, snake.cells.size() - INITIAL_LENGTH))
	if removed > 0:
		snake.cells.resize(snake.cells.size() - removed)
	return removed

func toggle_pause() -> void:
	if phase == Phase.RUNNING:
		phase = Phase.PAUSED
		clear_turns()
	elif phase == Phase.PAUSED:
		phase = Phase.RUNNING

func step(allow_turn: bool = true) -> void:
	if phase != Phase.RUNNING:
		return
	if allow_turn and not _turn_queue.is_empty():
		snake.direction = _turn_queue.pop_front()
	var next: Vector2i = snake.head + snake.direction
	var growing: bool = next == food
	var occupied: Array[Vector2i] = snake.cells.duplicate()
	if not growing:
		occupied.pop_back()
	if not board.contains(next) or occupied.has(next):
		phase = Phase.GAME_OVER
		clear_turns()
		return
	snake.cells.push_front(next)
	if growing:
		score += 1
		_spawn_food()
		if food == Vector2i(-1, -1):
			phase = Phase.WON
			clear_turns()
	else:
		snake.cells.pop_back()

func _spawn_food() -> void:
	var free: Array[Vector2i] = board.free_cells(snake.cells)
	food = free[_random.randi_range(0, free.size() - 1)] if not free.is_empty() else Vector2i(-1, -1)
