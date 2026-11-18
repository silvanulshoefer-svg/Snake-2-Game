extends SceneTree

const Suite = preload("res://tests/test_enemy_comic_art.gd")
const REGRESSION_SUITES := [
	"res://tests/test_enemy_animation.gd",
	"res://tests/test_enemy_warning_visuals.gd",
	"res://tests/test_advanced_enemy_app.gd",
	"res://tests/test_late_enemy_app.gd",
	"res://tests/test_endgame_enemy_app.gd",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var passed: int = 0
	var failures: Array[String] = []
	var suites: Array = [Suite]
	for path in REGRESSION_SUITES:
		suites.append(load(path))
	for script in suites:
		if script == null or not script.can_instantiate():
			failures.append("Could not load enemy rendering regression suite.")
			continue
		var suite = script.new()
		var result: Dictionary = await suite.run(self)
		passed += int(result.get("passed", 0))
		for failure in result.get("failures", []):
			push_error(String(failure))
			failures.append(String(failure))
		print("Enemy comic regression %s: %d passed, %d failed." % [
			script.resource_path.get_file(), int(result.get("passed", 0)),
			(result.get("failures", []) as Array).size(),
		])
		suite = null
		script = null
	await process_frame
	if failures.is_empty():
		print("Enemy comic regression: %d passed, 0 failed." % passed)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("Enemy comic regression: %d passed, %d failed." % [passed, failures.size()])
		quit(1)
