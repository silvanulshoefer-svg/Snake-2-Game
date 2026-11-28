extends RefCounted

const View = preload("res://scripts/presentation/enemy_view.gd")
const ComicAssets = preload("res://scripts/presentation/enemy_comic_assets.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const MainScene = preload("res://scenes/main.tscn")
const DrawProbe = preload("res://tests/enemy_draw_probe.gd")
const WORLD_ASSETS := {
	"classic": "cyber_neon",
	"garden": "jungle",
	"starlight": "space",
	"paper": "retro_pixel",
	"dusk": "volcano",
	"lagoon": "underwater",
}
const ROTATING_IDS := [
	"beetle", "chaser", "thief", "frost", "spider", "electric_beetle",
	"projectile_hunter", "rammer", "arsonist",
]

var _tree: SceneTree
var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""
var _manifest: Dictionary = {}
var _frame_average_ms: float = 0.0
var _frame_max_ms: float = 0.0


func run(tree: SceneTree) -> Dictionary:
	_tree = tree
	_manifest = JSON.parse_string(FileAccess.get_file_as_string(
		ComicAssets.ROOT + "/manifest.json"))
	for test_name in ["test_manifest_assets_import_alpha_and_display_sizes",
		"test_all_enemy_world_textures_render_as_centered_linear_sprites",
		"test_rotation_laser_axis_and_collision_cells_remain_independent",
		"test_multiple_enemy_and_explosion_render_frames",
		"test_main_sandbox_routes_every_comic_enemy_sprite"]:
		_case = test_name
		var before: int = _failures.size()
		await call(test_name)
		if _failures.size() == before:
			_passed += 1
	return {
		"passed": _passed,
		"failures": _failures.duplicate(),
		"frame_average_ms": _frame_average_ms,
		"frame_max_ms": _frame_max_ms,
	}


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		_failures.append("Enemy comic art / %s: %s" % [_case, detail])


func _manifest_entry(enemy_id: String, world_asset: String) -> Dictionary:
	var relative := "enemies/%s/%s.png" % [enemy_id, world_asset]
	for entry in _manifest.get("assets", []):
		if String(entry.get("file", "")) == relative:
			return entry
	return {}


func _state(enemy_id: String, cell: Vector2i, heading: Vector2i = Vector2i.RIGHT) -> Dictionary:
	var phase := "countdown" if enemy_id == "bomb" else "active"
	return {
		"enemy_id": enemy_id,
		"cell": cell,
		"next_cell": cell,
		"heading": heading,
		"attack_axis": heading,
		"body_cells": [cell],
		"body_lethal": true,
		"phase": phase,
		"phase_left": 2.0,
		"time": 1.0,
		"warning_cells": [],
		"danger_cells": [cell],
		"effect_cells": [],
		"creatures": [],
	}


func _sprite_for(view, key: String = "0") -> Sprite2D:
	var sprite: Sprite2D = view._comic_sprites.get(key) as Sprite2D
	if sprite != null:
		return sprite
	for value in view._comic_sprites.values():
		return value as Sprite2D
	return null


func _actor_region(view) -> Dictionary:
	for region in view._render_regions:
		if String(region.get("kind", "")) == "actor":
			return region
	return {}


func test_manifest_assets_import_alpha_and_display_sizes() -> void:
	_expect(not _manifest.is_empty(), "the filtered project manifest must load")
	_expect(ComicAssets.IDS.size() == 17, "exactly the 17 requested IDs are registered")
	var count: int = 0
	for enemy_id in ComicAssets.IDS:
		for world_asset in WORLD_ASSETS.values():
			var entry: Dictionary = _manifest_entry(enemy_id, world_asset)
			_expect(not entry.is_empty(), "%s/%s is missing from manifest" % [enemy_id, world_asset])
			if entry.is_empty():
				continue
			count += 1
			var size: Array = entry.get("size", [])
			var display: Array = entry.get("display", [])
			var expected: Vector2 = ComicAssets.display_size(enemy_id)
			_expect(size.size() == 2 and display.size() == 2, "manifest dimensions exist for %s" % entry.file)
			if size.size() != 2 or display.size() != 2:
				continue
			_expect(Vector2(float(display[0]), float(display[1])) == expected,
				"display size differs from manifest for %s" % entry.file)
			_expect(int(entry.alpha_min) == 0 and int(entry.alpha_max) == 255,
				"source manifest confirms transparency and opaque figure pixels for %s" % entry.file)
			var source_path := "%s/%s" % [ComicAssets.ROOT, String(entry.file)]
			var import_path := source_path + ".import"
			var options: String = FileAccess.get_file_as_string(import_path)
			_expect(options.contains("compress/mode=0"), "lossless import is required for %s" % entry.file)
			_expect(options.contains("process/channel_remap/alpha=3"), "alpha import is required for %s" % entry.file)
			_expect(options.contains("process/size_limit=0"), "image trimming/resizing must remain disabled for %s" % entry.file)
	_expect(count == 102, "all six world variants for 17 enemies must be present")


func test_all_enemy_world_textures_render_as_centered_linear_sprites() -> void:
	for enemy_id in ComicAssets.IDS:
		for background_id in Catalog.BACKGROUND_IDS:
			var view = View.new()
			view.present(_state(enemy_id, Vector2i(12, 9)), background_id)
			var sprite: Sprite2D = _sprite_for(view)
			var world_asset: String = WORLD_ASSETS[background_id]
			var entry: Dictionary = _manifest_entry(enemy_id, world_asset)
			_expect(sprite != null, "%s/%s must create its sprite" % [enemy_id, world_asset])
			if sprite == null or entry.is_empty():
				view.free()
				continue
			var expected_path := "%s/enemies/%s/%s.png" % [ComicAssets.ROOT, enemy_id, world_asset]
			_expect(sprite.texture.resource_path == expected_path, "wrong world texture for %s/%s" % [enemy_id, world_asset])
			_expect(sprite.centered and sprite.offset == Vector2.ZERO, "%s sprite pivot must stay centered" % enemy_id)
			_expect(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "%s must use linear filtering" % enemy_id)
			var texture_size := Vector2(sprite.texture.get_size())
			var manifest_size: Array = entry.size
			_expect(texture_size == Vector2(float(manifest_size[0]), float(manifest_size[1])),
				"Godot must preserve untrimmed source dimensions for %s" % entry.file)
			var fitted_scale: float = minf(entry.display[0] / texture_size.x, entry.display[1] / texture_size.y)
			var region: Dictionary = _actor_region(view)
			_expect(not region.is_empty(), "%s must have an actor render region" % enemy_id)
			if region.is_empty():
				view.free()
				continue
			var pose: Dictionary = view._comic_pose(region, sprite.texture)
			var animation_factor: float = float(pose.scale) / float(region.overlay_scale)
			fitted_scale *= sqrt(region.body_rect.get_area() / (entry.display[0] * entry.display[1]))
			_expect(is_equal_approx(sprite.scale.x, fitted_scale * animation_factor)
				and is_equal_approx(sprite.scale.y, fitted_scale * animation_factor),
				"%s must be fitted proportionally into its manifest display box" % enemy_id)
			_expect(sprite.texture == ComicAssets.texture(enemy_id, background_id),
				"all users of the same world texture should share the cached resource")
			var image: Image = sprite.texture.get_image()
			_expect(image != null and image.get_pixel(0, 0).a == 0.0,
				"%s/%s must keep its transparent canvas" % [enemy_id, world_asset])
			view.free()


func test_rotation_laser_axis_and_collision_cells_remain_independent() -> void:
	var directions: Array[Vector2i] = [
		Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	]
	for enemy_id in ComicAssets.IDS:
		for world_index in range(Catalog.BACKGROUND_IDS.size()):
			var background_id: String = Catalog.BACKGROUND_IDS[world_index]
			var heading_count: int = directions.size() if background_id == "classic" else 1
			for heading_index in range(heading_count):
				var direction_index: int = heading_index if background_id == "classic" else world_index % directions.size()
				var heading: Vector2i = directions[direction_index]
				var state: Dictionary = _state(enemy_id, Vector2i(12, 9), heading)
				if enemy_id == "laser":
					state["phase"] = "attack_active"
				if enemy_id in ["chaser", "rammer"]:
					state["extreme"] = true
					state["body_cells"] = [Vector2i(12, 9), Vector2i(13, 9),
						Vector2i(12, 10), Vector2i(13, 10)]
				var original_cells: Array = state.get("body_cells", []).duplicate()
				var view = View.new()
				view.present(state, background_id)
				var sprite: Sprite2D = _sprite_for(view)
				var region: Dictionary = _actor_region(view)
				_expect(sprite != null and not region.is_empty(),
					"%s must have a drawable actor region in %s" % [enemy_id, background_id])
				if sprite == null or region.is_empty():
					view.free()
					continue
				var should_rotate: bool = enemy_id in ROTATING_IDS or enemy_id == "laser"
				var expected_angle: float = Vector2(heading).angle() if should_rotate else 0.0
				_expect(is_equal_approx(sprite.rotation, expected_angle),
					"%s rotation must follow the heading/laser axis in %s" % [enemy_id, background_id])
				_expect(region.get("body_cells", []) == original_cells,
					"%s image must not alter normal/extreme collision cells in %s" % [enemy_id, background_id])
				_expect(sprite.position == view._comic_pose(region, sprite.texture).center,
					"%s sprite pivot must use the animated body center in %s" % [enemy_id, background_id])
				if enemy_id in ["mine", "bomb", "poison", "gravity_core"]:
					_expect(sprite.position.distance_to(Layout.cell_center(Vector2i(12, 9))) < 0.8,
						"%s must stay centered on its stationary cell in %s (got %s)" % [enemy_id, background_id, sprite.position])
				view.free()


func test_multiple_enemy_and_explosion_render_frames() -> void:
	var probe = DrawProbe.new()
	_tree.root.add_child(probe)
	var actors: Array[Dictionary] = []
	for index in range(ComicAssets.IDS.size()):
		var cell := Vector2i(4 + (index % 6) * 5, 3 + int(index / 6) * 5)
		var state: Dictionary = _state(ComicAssets.IDS[index], cell)
		if state.get("enemy_id") == "bomb":
			state["phase"] = "explosion"
			state["danger_cells"] = [cell, cell + Vector2i.RIGHT, cell + Vector2i.DOWN]
		if state.get("enemy_id") in ["electric_beetle", "projectile_hunter", "arsonist", "gravity_core", "summoner"]:
			state["phase"] = "attack_warning"
		actors.append(state)
	probe.present({
		"actors": actors,
		"danger_cells": [],
		"warning_cells": [],
		"effect_cells": [],
		"time": 1.0,
	}, "classic")
	probe.play_collision_feedback([Vector2i(9, 8)])
	_expect(probe._comic_sprites.size() == ComicAssets.IDS.size(),
		"all 17 sprites should be reused together in the explosion stress frame")
	for index in range(5):
		probe.queue_redraw()
		await _tree.process_frame
	var frame_times: Array[float] = []
	for index in range(20):
		var started: int = Time.get_ticks_usec()
		probe.queue_redraw()
		await _tree.process_frame
		frame_times.append(float(Time.get_ticks_usec() - started) / 1000.0)
	_frame_average_ms = 0.0
	for value in frame_times:
		_frame_average_ms += value
	_frame_average_ms /= maxf(1, frame_times.size())
	for value in frame_times:
		_frame_max_ms = maxf(_frame_max_ms, value)
	_expect(not probe.draw_costs.is_empty(), "the multi-enemy scene must complete real draw callbacks")
	_expect(probe._comic_overlay != null and probe._comic_overlay.visible,
		"the overlay layer must keep script effects above the enemy sprites")
	print("Enemy comic multi-enemy draw: 17 sprites, 20 measured frames, %.3f ms average / %.3f ms max including frame wait."
		% [_frame_average_ms, _frame_max_ms])
	probe.clear()
	_expect(not probe._comic_overlay.visible, "clearing the view must hide pooled overlays")
	probe.queue_free()
	await _tree.process_frame


func test_main_sandbox_routes_every_comic_enemy_sprite() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	var stem := "user://tests/comic_sandbox_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var app = MainScene.instantiate()
	app.database_path = stem + ".sqlite3"
	app.preferences_path = stem + ".cfg"
	app.display_preferences_path = stem + ".display.cfg"
	app.import_legacy_scores = false
	app.automatic_ticks = false
	_tree.root.add_child(app)
	app.activate("profile:unlocked")
	await _tree.process_frame
	await _tree.process_frame
	app.set_process(false)
	app.activate("sandbox:open")
	app.activate("sandbox:round:1")
	_expect(app.sandbox.active and app.screen in ["playing", "sandbox_menu"],
		"comic enemy art test must run through the real Sandbox Main scene")
	for enemy_id in ComicAssets.IDS:
		app.enemy_view.present(_state(enemy_id, Vector2i(12, 9)), "classic")
		var expected_path := "%s/enemies/%s/cyber_neon.png" % [ComicAssets.ROOT, enemy_id]
		var found_texture: bool = false
		for value in app.enemy_view._comic_sprites.values():
			var sprite: Sprite2D = value as Sprite2D
			if sprite.visible and sprite.texture.resource_path == expected_path:
				found_texture = true
				break
		_expect(found_texture, "Sandbox Main must route the %s comic PNG into its EnemyView" % enemy_id)
	app.queue_free()
	await _tree.process_frame
	await _tree.process_frame
	for extension in [".sqlite3", ".sqlite3-wal", ".sqlite3-shm", ".sqlite3-journal", ".cfg", ".display.cfg"]:
		var path := ProjectSettings.globalize_path(stem + extension)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
