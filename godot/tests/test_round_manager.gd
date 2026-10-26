extends RefCounted
## Pure round-state tests: no scene tree, database, Snake fixture or player data.

const Manager = preload("res://scripts/roguelike/round_manager.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const Wallet = preload("res://scripts/roguelike/apple_wallet.gd")

var _failures: Array[String] = []
var _passed: int = 0
var _current: String = ""


func run() -> Dictionary:
	var cases: Array[Callable] = [
		test_all_twenty_durations, test_only_ten_and_twenty_are_boss_rounds,
		test_invalid_schedule_numbers_are_rejected, test_metadata_is_an_independent_snapshot,
		test_idle_has_no_active_round, test_start_run_initializes_round_one,
		test_countdown_rounds_up_partial_seconds, test_exact_frame_partitions_finish_together,
		test_mixed_frame_sizes_preserve_elapsed_time, test_long_frame_is_not_capped,
		test_split_remaining_time_finishes_at_the_deadline,
		test_split_deadline_with_pause_before_or_between_frames,
		test_genuine_positive_time_is_not_finished_early,
		test_invalid_delta_is_ignored, test_pause_freezes_time_and_collection,
		test_pause_and_resume_cannot_be_reentered, test_completion_happens_once,
		test_finished_round_waits_indefinitely, test_next_round_requires_completion,
		test_each_next_round_uses_its_own_duration, test_apples_and_balance_survive_round_change,
		test_only_running_rounds_accept_apple_events, test_snapshot_cannot_change_live_statistics,
		test_game_over_freezes_run, test_failure_while_paused_is_terminal,
		test_failure_cannot_replace_a_completed_round, test_new_run_resets_all_progress,
		test_reset_restores_idle_from_every_state, test_all_twenty_rounds_end_in_victory,
		test_victory_cannot_start_round_twenty_one, test_wallet_collects_and_resets,
		test_wallet_lifetime_total_is_separate_from_available_balance,
	]
	for method in cases:
		_current = method.get_method()
		var before: int = _failures.size()
		method.call()
		if _failures.size() == before:
			_passed += 1
	return {"passed": _passed, "failures": _failures}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Round manager / " + _current + ": " + message)


func _new_run():
	var manager = Manager.new()
	manager.start_run()
	return manager


func _reach_round(number: int):
	var manager = _new_run()
	for _index in range(1, number):
		manager.advance_time(manager.remaining_seconds)
		manager.start_next_round()
	return manager


func test_all_twenty_durations() -> void:
	var expected: Array[float] = [20, 20, 20, 20, 20, 40, 40, 40, 40, 60,
		40, 40, 40, 40, 40, 40, 40, 40, 40, 60]
	_expect(Schedule.ROUND_COUNT == 20, "A run must contain exactly twenty rounds.")
	for index in range(20):
		_expect(Schedule.duration_for(index + 1) == expected[index],
			"Incorrect duration for round %d." % (index + 1))
	_expect(is_equal_approx(expected.reduce(func(total, value): return total + value, 0.0), 740.0),
		"The central twenty-round schedule must sum to twelve minutes and twenty seconds.")


func test_only_ten_and_twenty_are_boss_rounds() -> void:
	for number in range(1, 21):
		_expect(Schedule.is_boss_round(number) == (number == 10 or number == 20),
			"Only rounds ten and twenty may carry boss metadata.")


func test_invalid_schedule_numbers_are_rejected() -> void:
	for number in [-999, -1, 0, 21, 999]:
		_expect(Schedule.duration_for(number) == 0.0, "Invalid rounds have no playable duration.")
		_expect(not Schedule.is_boss_round(number), "Invalid rounds cannot be boss rounds.")
		_expect(Schedule.round_data(number).is_empty(), "Invalid metadata must be empty.")


func test_metadata_is_an_independent_snapshot() -> void:
	var data: Dictionary = Schedule.round_data(10)
	_expect(data == {"round_number": 10, "duration": 60.0, "boss_round": true},
		"Metadata must expose the round number, duration and future boss marker.")
	data["duration"] = 1.0
	data["boss_round"] = false
	_expect(Schedule.duration_for(10) == 60.0 and Schedule.is_boss_round(10),
		"A caller must not mutate the central schedule through metadata.")


func test_idle_has_no_active_round() -> void:
	var manager = Manager.new()
	var before: Dictionary = manager.snapshot()
	_expect(manager.state == Manager.State.IDLE and manager.round_number == 0,
		"An unused manager must remain idle without an active round.")
	_expect(before.time_text == "00:00" and before.total_apples == 0 and before.balance == 0,
		"Idle values must contain no time or run currency.")
	_expect(not manager.advance_time(100.0), "Idle time must not start a run.")
	_expect(not manager.collect_apple() and not manager.pause() and not manager.resume(),
		"Idle input must not create gameplay progress.")
	_expect(not manager.fail_run() and not manager.start_next_round(),
		"An idle run cannot fail or skip to another round.")
	_expect(manager.snapshot() == before, "Every ignored idle action must preserve the snapshot.")


func test_start_run_initializes_round_one() -> void:
	var manager = _new_run()
	var data: Dictionary = manager.snapshot()
	_expect(manager.state == Manager.State.RUNNING, "A new run must start running.")
	_expect(data.round_number == 1 and data.round_count == 20, "A new run starts at one of twenty.")
	_expect(data.remaining_seconds == 20.0 and data.time_text == "00:20", "Round one starts at twenty seconds.")
	_expect(data.round_apples == 0 and data.total_apples == 0 and data.balance == 0,
		"A new run starts with no collected apples.")
	_expect(data.completed_rounds == 0 and not data.boss_round, "Round one is not a completed or boss round.")


func test_countdown_rounds_up_partial_seconds() -> void:
	var manager = _new_run()
	manager.advance_time(0.01)
	_expect(manager.snapshot().time_text == "00:20", "A fraction of the first second must still show twenty.")
	manager.advance_time(0.99)
	_expect(manager.snapshot().time_text == "00:19", "One elapsed second must show nineteen.")
	manager.advance_time(18.99)
	_expect(manager.state == Manager.State.RUNNING and manager.snapshot().time_text == "00:01",
		"Any positive remaining time must still be displayed as one second.")
	manager.advance_time(0.01)
	_expect(manager.snapshot().time_text == "00:00" and manager.remaining_seconds == 0.0,
		"Zero must only be shown after time has expired.")


func test_exact_frame_partitions_finish_together() -> void:
	for fps in [1, 10, 30, 60, 144, 240]:
		var manager = _new_run()
		for _frame in range(fps * 20):
			manager.advance_time(1.0 / fps)
		_expect(manager.state == Manager.State.ROUND_COMPLETE,
			"Twenty seconds must finish independently of %d simulated FPS." % fps)
		_expect(manager.remaining_seconds == 0.0 and manager.completed_rounds == 1,
			"Partitioned frame time must not leave residual time or duplicate completion.")


func test_mixed_frame_sizes_preserve_elapsed_time() -> void:
	var manager = _new_run()
	for delta in [0.016, 0.024, 2.0, 0.125, 9.5, 7.335]:
		manager.advance_time(delta)
	_expect(is_equal_approx(manager.remaining_seconds, 1.0), "All mixed real frame deltas must be consumed.")
	_expect(manager.state == Manager.State.RUNNING, "An unfinished mixed-time round must remain running.")
	_expect(manager.advance_time(1.0), "The remaining one seconds must complete the round.")


func test_long_frame_is_not_capped() -> void:
	var manager = _new_run()
	_expect(manager.advance_time(120.0), "A long real frame must consume its full duration.")
	_expect(manager.state == Manager.State.ROUND_COMPLETE and manager.remaining_seconds == 0.0,
		"Time overrun must clamp at zero and finish only the active round.")
	_expect(manager.round_number == 1 and manager.completed_rounds == 1,
		"Extra elapsed time must not automatically start or complete subsequent rounds.")


func test_split_remaining_time_finishes_at_the_deadline() -> void:
	for number in [1, 6, 10]:
		var manager = _reach_round(number)
		manager.advance_time(0.12)
		# The controller may divide the reported remainder at the next Snake
		# movement. The subtraction introduces a few femtoseconds of error.
		var rest: float = manager.remaining_seconds
		manager.advance_time(0.12)
		_expect(manager.advance_time(rest - 0.12),
			"Partitioned remaining time must complete a %ds round on this frame." % Schedule.duration_for(number))
		_expect(manager.state == Manager.State.ROUND_COMPLETE and manager.remaining_seconds == 0.0,
			"A rounded remainder must not leave a nearly-zero running round.")
		_expect(manager.snapshot().time_text == "00:00" and manager.completed_rounds == number,
			"The exact deadline must show zero and count completion only once.")


func test_split_deadline_with_pause_before_or_between_frames() -> void:
	for number in [1, 6, 10]:
		for pause_position in [0, 1, 2]:
			var manager = _reach_round(number)
			manager.advance_time(0.12)
			var rest: float = manager.remaining_seconds
			for position in range(3):
				if position == pause_position:
					_expect(manager.pause(), "A pre-deadline pause must be accepted.")
					var before: Dictionary = manager.snapshot()
					manager.advance_time(12345.0)
					_expect(manager.snapshot() == before, "Pause cannot alter a split deadline.")
					_expect(manager.resume(), "A paused split deadline must be resumable.")
				if position == 0:
					manager.advance_time(0.06)
				elif position == 1:
					manager.advance_time(0.06)
				else:
					manager.advance_time(rest - 0.12)
			_expect(manager.state == Manager.State.ROUND_COMPLETE and manager.remaining_seconds == 0.0,
				"Pauses between frame partitions must not defer completion past the deadline.")
			_expect(not manager.pause() and not manager.resume(),
				"Pause after the deadline cannot revive a completed round.")
			var completed: Dictionary = manager.snapshot()
			manager.advance_time(12345.0)
			_expect(manager.snapshot() == completed, "Time after completion must remain frozen.")


func test_genuine_positive_time_is_not_finished_early() -> void:
	for number in [1, 6, 10]:
		for rest in [0.1, 0.000001, 0.000000002]:
			var manager = _reach_round(number)
			manager.advance_time(Schedule.duration_for(number) - rest)
			_expect(manager.state == Manager.State.RUNNING and manager.remaining_seconds > 0.0,
				"Genuine positive time above one nanosecond must never be clamped early.")
			_expect(manager.snapshot().time_text == "00:01", "Positive real time must show one, not zero.")
			manager.pause()
			var before: Dictionary = manager.snapshot()
			manager.advance_time(100.0)
			_expect(manager.snapshot() == before, "Pause near the deadline must still freeze the clock.")
			manager.resume()
			_expect(manager.advance_time(manager.remaining_seconds), "The remaining positive interval must finish normally.")


func test_invalid_delta_is_ignored() -> void:
	var manager = _new_run()
	manager.advance_time(2.0)
	var before: Dictionary = manager.snapshot()
	for delta in [0.0, -1.0, -1000.0, NAN, INF, -INF]:
		_expect(not manager.advance_time(delta), "Nonpositive and nonfinite frame times must be ignored.")
		_expect(manager.snapshot() == before, "Invalid frame time must leave all run state intact.")
	manager.advance_time(1.0)
	_expect(manager.remaining_seconds == 17.0, "Valid time must continue normally after invalid inputs.")


func test_pause_freezes_time_and_collection() -> void:
	var manager = _new_run()
	manager.advance_time(3.5)
	manager.collect_apple()
	_expect(manager.pause(), "An active round must accept pause.")
	var before: Dictionary = manager.snapshot()
	_expect(not manager.advance_time(600.0) and not manager.collect_apple(),
		"Paused frames and apples must not change progress.")
	_expect(manager.snapshot() == before, "A long pause must freeze the entire snapshot.")
	_expect(manager.resume(), "Pause must be resumable.")
	manager.advance_time(0.5)
	_expect(manager.remaining_seconds == 16.0 and manager.wallet.balance == 1,
		"Resuming must continue from the exact paused time and balance.")


func test_pause_and_resume_cannot_be_reentered() -> void:
	var manager = _new_run()
	_expect(not manager.resume(), "Running state cannot be resumed again.")
	_expect(manager.pause() and not manager.pause(), "Repeated pause must produce just one state change.")
	_expect(manager.state == Manager.State.PAUSED, "Repeated pause must not accidentally resume.")
	_expect(manager.resume() and not manager.resume(), "Repeated resume must produce just one state change.")
	manager.advance_time(20.0)
	_expect(not manager.pause() and not manager.resume(), "A completed round cannot be paused or resumed.")


func test_completion_happens_once() -> void:
	var manager = _new_run()
	_expect(manager.advance_time(20.0), "The expiry call must report the state change.")
	var before: Dictionary = manager.snapshot()
	for _index in range(10):
		_expect(not manager.advance_time(100.0), "Later frames must not report completion again.")
		_expect(manager.snapshot() == before, "Repeated expiry must preserve completed-round statistics.")


func test_finished_round_waits_indefinitely() -> void:
	var manager = _new_run()
	manager.advance_time(20.0)
	manager.advance_time(100000.0)
	_expect(manager.round_number == 1 and manager.completed_rounds == 1,
		"The completion screen must wait for an explicit next-round action.")
	_expect(manager.start_next_round(), "The player's next-round action must be accepted.")
	_expect(manager.round_number == 2 and manager.remaining_seconds == 20.0,
		"The new round must start at its complete configured time, without carried overrun.")


func test_next_round_requires_completion() -> void:
	var manager = _new_run()
	_expect(not manager.start_next_round(), "An active round cannot be skipped.")
	manager.pause()
	_expect(not manager.start_next_round(), "Pause cannot skip a round.")
	manager.resume()
	manager.advance_time(20.0)
	_expect(manager.start_next_round() and not manager.start_next_round(),
		"A repeated next action must start exactly one new round.")
	_expect(manager.round_number == 2, "A repeated next action must not skip round two.")


func test_each_next_round_uses_its_own_duration() -> void:
	var manager = _new_run()
	for number in range(1, 21):
		_expect(manager.round_number == number and manager.remaining_seconds == Schedule.duration_for(number),
			"Each accepted round must use its configured initial duration.")
		_expect(manager.snapshot().boss_round == (number == 10 or number == 20),
			"The run snapshot must correctly expose future boss-round metadata.")
		manager.advance_time(manager.remaining_seconds)
		if number < 20:
			_expect(manager.start_next_round(), "All valid intermediate rounds must be reachable.")


func test_apples_and_balance_survive_round_change() -> void:
	var manager = _new_run()
	for _index in range(7):
		_expect(manager.collect_apple(), "Each actual food event in a running round must count once.")
	_expect(manager.round_apples == 7 and manager.wallet.total_collected == 7 and manager.wallet.balance == 7,
		"Round, lifetime and currency counters must each increase once per event.")
	manager.advance_time(20.0)
	manager.start_next_round()
	_expect(manager.round_apples == 0 and manager.wallet.total_collected == 7 and manager.wallet.balance == 7,
		"A new round must clear only its own apple counter.")
	manager.collect_apple()
	_expect(manager.round_apples == 1 and manager.wallet.total_collected == 8 and manager.wallet.balance == 8,
		"New-round collection must add to, rather than replace, the run wallet.")


func test_only_running_rounds_accept_apple_events() -> void:
	for target_state in [Manager.State.IDLE, Manager.State.PAUSED,
			Manager.State.ROUND_COMPLETE, Manager.State.GAME_OVER, Manager.State.VICTORY]:
		var manager = _manager_in_state(target_state)
		var before: Dictionary = manager.snapshot()
		_expect(not manager.collect_apple(), "Inactive state %s must reject apple events." % target_state)
		_expect(manager.snapshot() == before, "Rejected apple events must not alter any statistics.")


func test_snapshot_cannot_change_live_statistics() -> void:
	var manager = _new_run()
	manager.collect_apple()
	var copy: Dictionary = manager.snapshot()
	copy.balance = 999
	copy.total_apples = 999
	copy.round_apples = 999
	copy.round_number = 20
	copy.remaining_seconds = -1
	_expect(manager.snapshot().balance == 1 and manager.snapshot().total_apples == 1,
		"Presentation snapshots must not mutate the wallet.")
	_expect(manager.round_apples == 1 and manager.round_number == 1 and manager.remaining_seconds == 20.0,
		"Presentation snapshots must not mutate round progress or time.")


func test_game_over_freezes_run() -> void:
	var manager = _reach_round(3)
	manager.advance_time(4.0)
	manager.collect_apple()
	_expect(manager.fail_run() and not manager.fail_run(), "A collision must fail the run only once.")
	var before: Dictionary = manager.snapshot()
	_expect(manager.state == Manager.State.GAME_OVER and manager.completed_rounds == 2,
		"Game over must retain the reached round and count only earlier successful rounds.")
	_expect(not manager.advance_time(999.0) and not manager.start_next_round(),
		"A failed run must not tick or advance to another round.")
	_expect(not manager.pause() and not manager.resume() and not manager.collect_apple(),
		"A failed run must reject gameplay state changes.")
	_expect(manager.snapshot() == before, "A failed run's final statistics must stay frozen.")


func test_failure_while_paused_is_terminal() -> void:
	var manager = _new_run()
	manager.pause()
	_expect(manager.fail_run(), "The controller can terminate a paused run safely.")
	_expect(manager.state == Manager.State.GAME_OVER and not manager.resume(),
		"A failed pause must not be resumable.")


func test_failure_cannot_replace_a_completed_round() -> void:
	for target_state in [Manager.State.IDLE, Manager.State.ROUND_COMPLETE, Manager.State.VICTORY]:
		var manager = _manager_in_state(target_state)
		var before: Dictionary = manager.snapshot()
		_expect(not manager.fail_run(), "Inactive/final states must reject a late collision signal.")
		_expect(manager.snapshot() == before, "A late collision signal cannot replace completion or victory.")


func test_new_run_resets_all_progress() -> void:
	for target_state in [Manager.State.RUNNING, Manager.State.PAUSED, Manager.State.ROUND_COMPLETE,
			Manager.State.GAME_OVER, Manager.State.VICTORY]:
		var manager = _manager_in_state(target_state)
		manager.start_run()
		var reference = _new_run()
		_expect(manager.snapshot() == reference.snapshot(),
			"Restart must restore the same clean first-round state from %s." % target_state)


func test_reset_restores_idle_from_every_state() -> void:
	for target_state in Manager.State.values():
		var manager = _manager_in_state(target_state)
		manager.reset()
		var reference = Manager.new()
		_expect(manager.snapshot() == reference.snapshot(), "Reset must clear all run state from %s." % target_state)
		manager.reset()
		_expect(manager.snapshot() == reference.snapshot(), "A second reset must remain harmless.")


func test_all_twenty_rounds_end_in_victory() -> void:
	var manager = _new_run()
	for number in range(1, 21):
		for _index in range(number):
			manager.collect_apple()
		_expect(manager.advance_time(manager.remaining_seconds), "Each configured deadline must finish its round.")
		_expect(manager.completed_rounds == number and manager.round_number == number,
			"Each completed round must increase progress exactly once.")
		if number < 20:
			_expect(manager.state == Manager.State.ROUND_COMPLETE, "Only the final round may enter victory.")
			manager.start_next_round()
	_expect(manager.state == Manager.State.VICTORY and manager.completed_rounds == 20,
		"Surviving all twenty deadlines must win the run.")
	_expect(manager.wallet.total_collected == 210 and manager.wallet.balance == 210 and manager.round_apples == 20,
		"Victory statistics must retain all run currency and the final round's apples.")


func test_victory_cannot_start_round_twenty_one() -> void:
	var manager = _manager_in_state(Manager.State.VICTORY)
	var before: Dictionary = manager.snapshot()
	for _index in range(10):
		_expect(not manager.start_next_round() and not manager.advance_time(1000.0),
			"No action may create a twenty-first round.")
	_expect(manager.snapshot() == before and manager.round_number == 20,
		"Victory must stay at round twenty with zero remaining time.")


func test_wallet_collects_and_resets() -> void:
	var wallet = Wallet.new()
	for _index in range(17):
		wallet.collect_apple()
	_expect(wallet.total_collected == 17 and wallet.balance == 17, "Each normal apple gives one currency unit.")
	wallet.reset()
	_expect(wallet.total_collected == 0 and wallet.balance == 0, "A new run must reset both wallet statistics.")
	wallet.collect_apple()
	_expect(wallet.total_collected == 1 and wallet.balance == 1, "Collection after reset must start from one.")


func test_wallet_lifetime_total_is_separate_from_available_balance() -> void:
	var wallet = Wallet.new()
	wallet.collect_apple()
	wallet.collect_apple()
	# Demonstrate separate storage without implementing a shop or spending API.
	wallet.balance = 1
	_expect(wallet.total_collected == 2, "A future balance change must not rewrite lifetime collection.")
	wallet.collect_apple()
	_expect(wallet.total_collected == 3 and wallet.balance == 2,
		"A later collection must increase each independent value by exactly one.")


func _manager_in_state(target_state: int):
	if target_state == Manager.State.IDLE:
		return Manager.new()
	var manager = _reach_round(20 if target_state == Manager.State.VICTORY else 3)
	manager.collect_apple()
	manager.advance_time(2.5)
	match target_state:
		Manager.State.PAUSED:
			manager.pause()
		Manager.State.ROUND_COMPLETE, Manager.State.VICTORY:
			manager.advance_time(manager.remaining_seconds)
		Manager.State.GAME_OVER:
			manager.fail_run()
	return manager
