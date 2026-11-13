extends SceneTree


const View = preload("res://scripts/presentation/enemy_view.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var passed: int = 0
	var failures: Array[String] = []
	for path in ["res://tests/test_machine_worm_art.gd", "res://tests/test_chaos_hydra_art.gd"]:
		var script = load(path)
		if script == null or not script.can_instantiate():
			failures.append("Could not load " + path)
			continue
		var suite = script.new()
		var result: Dictionary = suite.run(self)
		passed += int(result.get("passed", 0))
		failures.append_array(result.get("failures", []))
		for world in Catalog.BACKGROUND_IDS:
			var view = View.new()
			root.add_child(view)
			view.present(suite.fixture(3), world)
			await process_frame
			view.queue_free()
			await process_frame
	if failures.is_empty():
		print("BOSS ART FOCUS: %d passed, 0 failed; 12 boss render frames exercised" % passed)
		quit(0)
	else:
		for failure in failures:
			printerr("FAILED: ", failure)
		printerr("BOSS ART FOCUS: %d passed, %d failed" % [passed, failures.size()])
		quit(1)
