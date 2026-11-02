class_name SnakeRoundManager
extends RefCounted
## Pure run state: no scene, Snake rules, input, database or rendering dependency.
## The controller reports one collection per actual food event and explicitly
## resets the Snake rules before beginning each newly accepted round.

const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")
const TIME_EPSILON_SECONDS: float = 0.000000001

enum State { IDLE, RUNNING, PAUSED, ROUND_COMPLETE, GAME_OVER, VICTORY }

var state: State = State.IDLE
var round_number: int = 0
var remaining_seconds: float = 0.0
var round_apples: int = 0
var completed_rounds: int = 0
var wallet = Wallet.new()
var _time_reduction: float = 0.0
var _elapsed_seconds: float = 0.0
var _elapsed_compensation: float = 0.0


func start_run() -> void:
	reset()
	_begin_round(1)


func start_next_round() -> bool:
	if state != State.ROUND_COMPLETE or round_number >= Schedule.ROUND_COUNT:
		return false
	_begin_round(round_number + 1)
	return true


func start_test_round(number: int) -> bool:
	# Explicit controller entry for test sessions; normal progression still uses
	# start_next_round and keeps its completion gate and twenty-round limit.
	if number < 1 or number > Schedule.ROUND_COUNT: return false
	_begin_round(number)
	return true


func reset_round_timer() -> bool:
	if round_number < 1 or round_number > Schedule.ROUND_COUNT or state not in [State.RUNNING, State.PAUSED]:
		return false
	remaining_seconds = Schedule.duration_for(round_number)
	_elapsed_seconds = 0.0
	_time_reduction = 0.0
	_elapsed_compensation = 0.0
	return true


func active_time_budget(seconds: float) -> float:
	return minf(maxf(0.0, seconds), remaining_seconds)


func elapsed_round_seconds() -> float:
	return _elapsed_seconds


func advance_time(delta: float) -> bool:
	if state != State.RUNNING or not is_finite(delta) or delta <= 0.0:
		return false
	# Sum real elapsed frame time without a frame cap or cumulative subtraction
	# drift. Compensated summation also handles many small frames reliably.
	var adjusted: float = delta - _elapsed_compensation
	var elapsed: float = _elapsed_seconds + adjusted
	_elapsed_compensation = (elapsed - _elapsed_seconds) - adjusted
	_elapsed_seconds = elapsed
	var regular_duration: float = Schedule.duration_for(round_number)
	remaining_seconds = maxf(0.0, regular_duration - _elapsed_seconds - _time_reduction)
	# A caller can partition a previously rounded remaining time at a movement
	# boundary. Treat sub-nanosecond arithmetic residue as the exact deadline.
	if remaining_seconds <= TIME_EPSILON_SECONDS:
		remaining_seconds = 0.0
	if remaining_seconds > 0.0:
		return false
	completed_rounds = round_number
	state = State.VICTORY if round_number == Schedule.ROUND_COUNT else State.ROUND_COMPLETE
	return true


func collect_apple(value: int = 1) -> bool:
	if state != State.RUNNING:
		return false
	round_apples += 1
	wallet.collect_apple(value)
	return true


func pause() -> bool:
	if state != State.RUNNING:
		return false
	state = State.PAUSED
	return true


func resume() -> bool:
	if state != State.PAUSED:
		return false
	state = State.RUNNING
	return true


func fail_run() -> bool:
	if state != State.RUNNING and state != State.PAUSED:
		return false
	state = State.GAME_OVER
	return true


func reset() -> void:
	state = State.IDLE
	round_number = 0
	remaining_seconds = 0.0
	round_apples = 0
	completed_rounds = 0
	_elapsed_seconds = 0.0
	_time_reduction = 0.0
	_elapsed_compensation = 0.0
	wallet.reset()


func snapshot() -> Dictionary:
	var seconds: int = ceili(remaining_seconds)
	return {"state": state, "round_number": round_number,
		"round_count": Schedule.ROUND_COUNT, "remaining_seconds": remaining_seconds,
		"round_apples": round_apples, "total_apples": wallet.total_collected,
		"balance": wallet.balance, "completed_rounds": completed_rounds,
		"round_total_seconds": Schedule.duration_for(round_number),
		"boss_round": Schedule.is_boss_round(round_number),
		"time_text": "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]}


func _begin_round(number: int) -> void:
	round_number = number
	remaining_seconds = Schedule.duration_for(number)
	round_apples = 0
	_elapsed_seconds = 0.0
	_time_reduction = 0.0
	_elapsed_compensation = 0.0
	state = State.RUNNING


func reduce_time(seconds: float) -> bool:
	if state != State.RUNNING or Schedule.is_boss_round(round_number) or not is_finite(seconds) or seconds <= 0: return false
	_time_reduction += seconds
	remaining_seconds = maxf(0, Schedule.duration_for(round_number) - _elapsed_seconds - _time_reduction)
	if remaining_seconds <= TIME_EPSILON_SECONDS:
		remaining_seconds = 0
		completed_rounds = round_number
		state = State.ROUND_COMPLETE
	return true
