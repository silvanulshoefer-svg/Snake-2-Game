extends RefCounted
## Start a real Roguelike round from integration tests with isolated saves.

static func start(app, number: int) -> void:
	app.mode = "roguelike"
	app._reset_power_up_run()
	app.round_manager.start_run()
	app.round_manager.start_test_round(number)
	app._start_roguelike_round()
