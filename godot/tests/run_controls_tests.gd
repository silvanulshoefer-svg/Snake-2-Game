extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var passed: int = 0
	var failures: Array[String] = []
	for path in [
		"res://tests/test_preferences.gd",
		"res://tests/test_active_ability_inventory.gd",
		"res://tests/test_arcade_app.gd",
		"res://tests/test_extended_powerups.gd",
		"res://tests/test_extended_powerups_app.gd",
	]:
		var script = load(path)
		var suite = script.new()
		var result: Dictionary
		if path in ["res://tests/test_arcade_app.gd", "res://tests/test_extended_powerups_app.gd"]:
			result = await suite.run(self)
		else:
			result = suite.run()
		passed += int(result.get("passed", 0))
		failures.append_array(result.get("failures", []))
		suite = null
		script = null
	await process_frame
	await process_frame
	if failures.is_empty():
		print("CONTROL TESTS: %d passed, 0 failed" % passed)
		quit(0)
	else:
		for failure in failures:
			printerr("FAILED: ", failure)
		printerr("CONTROL TESTS: %d passed, %d failed" % [passed, failures.size()])
		quit(1)
