extends RefCounted
## One owner for temporary input effects. The existing Snake FIFO remains the
## only direction queue; parallel readiness times never duplicate directions.
const Balance = preload("res://scripts/enemies/enemy_balance.gd")
const NONE := Vector2i(-1, -1)
const EPSILON: float = 0.000000001
var event_turn_delay := 0.0
var frost_remaining: float = 0.0
var web_remaining: float = 0.0
var web_immunity_remaining: float = 0.0
var _ready_in: Array[float] = []
var _frost_cell: Vector2i = NONE
var _web_cell: Vector2i = NONE

func _sync(rules) -> void:
	var size: int = rules.queued_turns().size()
	while _ready_in.size() > size:
		_ready_in.pop_front()
	while _ready_in.size() < size:
		_ready_in.append(_turn_delay())

func _turn_delay() -> float:
	return maxf(event_turn_delay, Balance.FROST_TURN_DELAY_SECONDS if frost_remaining > 0.0 else 0.0)

func request_turn(rules, direction: Vector2i) -> bool:
	_sync(rules)
	if movement_stopped() or not rules.request_turn(direction):
		return false
	_ready_in.append(_turn_delay())
	return true

func apply_contacts(rules, contacts: Dictionary) -> void:
	var head: Vector2i = rules.snake.head
	if bool(contacts.get("frost", false)):
		if head != _frost_cell and frost_remaining <= 0.0:
			frost_remaining = Balance.FROST_STATUS_SECONDS
			_sync(rules)
			for index in range(_ready_in.size()):
				_ready_in[index] = maxf(_ready_in[index], Balance.FROST_TURN_DELAY_SECONDS)
		_frost_cell = head
	else:
		_frost_cell = NONE
	if bool(contacts.get("web", false)):
		if head != _web_cell and not movement_stopped() and web_immunity_remaining <= 0.0:
			web_remaining = Balance.WEB_STOP_SECONDS
			clear_pending(rules)
		_web_cell = head
	else:
		_web_cell = NONE

func advance_time(seconds: float, rules) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		return
	_sync(rules)
	frost_remaining = maxf(0.0, frost_remaining - seconds)
	advance_web_time(seconds)
	if frost_remaining <= EPSILON:
		frost_remaining = 0.0
	for index in range(_ready_in.size()):
		_ready_in[index] = maxf(0.0, _ready_in[index] - seconds) if frost_remaining > 0.0 or event_turn_delay > 0.0 else 0.0

func forecast_turn_delays() -> Array[float]:
	return _ready_in.duplicate()


func movement_stopped() -> bool:
	return web_remaining > EPSILON

func advance_web_time(seconds: float) -> void:
	# Web hold and immunity use active real time even when a hitch caps enemy
	# simulation. A hold ending mid-frame grants only the remaining immunity.
	if not is_finite(seconds) or seconds <= 0.0:
		return
	var remaining: float = seconds
	if movement_stopped():
		var spent: float = minf(remaining, web_remaining)
		web_remaining = maxf(0.0, web_remaining - spent)
		remaining -= spent
		if web_remaining <= EPSILON:
			web_remaining = 0.0
			web_immunity_remaining = Balance.WEB_IMMUNITY_SECONDS
		else:
			return
	web_immunity_remaining = maxf(0.0, web_immunity_remaining - remaining)
	if web_immunity_remaining <= EPSILON:
		web_immunity_remaining = 0.0

func turn_ready() -> bool:
	return web_remaining <= 0.0 and (_ready_in.is_empty() or _ready_in[0] <= EPSILON)


func step(rules, abilities: Dictionary = {}) -> Dictionary:
	if movement_stopped():
		return {}
	_sync(rules)
	var consume := turn_ready()
	var before: int = rules.queued_turns().size()
	var result: Dictionary = rules.step(consume, abilities)
	if consume and rules.queued_turns().size() < before and not _ready_in.is_empty():
		_ready_in.pop_front()
	_sync(rules)
	return result

func clear_pending(rules) -> void:
	rules.clear_turns()
	_ready_in.clear()

func clear(rules) -> void:
	clear_surface_status()
	clear_pending(rules)


func clear_surface_status() -> void:
	frost_remaining = 0.0
	web_remaining = 0.0
	web_immunity_remaining = 0.0
	_frost_cell = NONE
	_web_cell = NONE
	for index in range(_ready_in.size()):
		_ready_in[index] = minf(_ready_in[index], event_turn_delay)
