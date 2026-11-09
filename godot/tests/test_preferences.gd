extends RefCounted
## Real isolated ConfigFile fixtures; never reads or writes the player's preferences.

const Store = preload("res://scripts/data/preferences_store.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
var _paths: Array[String] = []
var _failures: Array[String] = []
var _passed: int = 0
var _sequence: int = 0
var _current: String = ""


func run() -> Dictionary:
	var cases: Array[Callable] = [test_catalog_complete, test_missing_file_defaults_without_writing,
		test_all_selections_round_trip, test_new_instance_restores_selection,
		test_unknown_skin_falls_back_without_rewriting, test_unknown_background_falls_back_without_rewriting,
		test_wrong_value_types_fall_back, test_missing_keys_use_defaults,
		test_corrupt_file_is_preserved_on_load_and_save, test_failed_save_retains_session_selection,
		test_invalid_selection_is_rejected, test_explicit_selection_replaces_unknown_ids,
		test_unrelated_config_values_are_preserved, test_reloading_resets_previous_values,
		test_failed_replacement_preserves_last_saved_bytes,
		test_legacy_color_is_loaded_without_rewriting, test_preset_colors_round_trip,
		test_custom_color_is_restored_and_opaque, test_invalid_colors_preserve_saved_file,
		test_id_only_selection_preserves_custom_color,
		test_world_catalog_keeps_neutral_surface_and_stable_ids,
		test_legacy_background_animations_default_without_rewriting,
		test_background_animation_toggle_round_trip,
		test_invalid_animation_values_load_read_only,
		test_invalid_animation_values_cannot_change_selection,
		test_existing_selection_calls_preserve_animation_choice,
		test_failed_animation_save_retains_session_choice]
	cases.append_array([test_ability_key_defaults_and_persistence,
		test_ability_key_conflicts_and_protected_keys, test_ability_key_reset])
	for method in cases:
		_current = method.get_method()
		var before: int = _failures.size()
		method.call()
		if _failures.size() == before:
			_passed += 1
	for path in _paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	AbilityCatalog.install_bindings(AbilityCatalog.default_bindings())
	return {"passed": _passed, "failures": _failures}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Preferences / " + _current + ": " + message)


func _new_path() -> String:
	_sequence += 1
	var path: String = "user://test_appearance_%s_%s.cfg" % [Time.get_ticks_usec(), _sequence]
	_paths.append(path)
	return path


func _write(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "Fixture file must be writable.")
	if file != null:
		file.store_string(contents)
		file.close()


func test_catalog_complete() -> void:
	_expect(Catalog.SKIN_IDS.size() >= 3 and Catalog.BACKGROUND_IDS.size() >= 3, "Three of each appearance are required.")
	for identifier in Catalog.SKIN_IDS:
		var palette: Dictionary = Catalog.skin(identifier)
		for key in ["head", "body", "tail", "outline", "eye", "pupil", "highlight", "accent"]:
			_expect(palette.get(key) is Color, "Skin %s must contain color %s." % [identifier, key])
		_expect(not str(palette.get("label", "")).is_empty(), "Skin requires a label.")
	for identifier in Catalog.BACKGROUND_IDS:
		var palette: Dictionary = Catalog.background(identifier)
		for key in ["background", "board", "surface", "grid", "border", "accent", "detail"]:
			_expect(palette.get(key) is Color, "Background %s must contain color %s." % [identifier, key])
	_expect(Catalog.skin("future") == Catalog.skin("classic"), "Unknown render ID must fall back safely.")
	_expect(Catalog.background("future") == Catalog.background("classic"), "Unknown background must fall back safely.")


func test_missing_file_defaults_without_writing() -> void:
	var path := _new_path()
	var store := Store.new()
	_expect(store.load_preferences(path), "Missing optional preferences are not an error.")
	_expect(store.skin_id == "classic" and store.background_id == "classic", "New installation must use classic defaults.")
	_expect(not FileAccess.file_exists(path), "Loading must not create a file.")


func test_all_selections_round_trip() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	for skin_id in Catalog.SKIN_IDS:
		for background_id in Catalog.BACKGROUND_IDS:
			_expect(store.save_selection(skin_id, background_id), "Every combination must save.")
			var other := Store.new()
			_expect(other.load_preferences(path), "Every saved combination must load.")
			_expect(other.skin_id == skin_id and other.background_id == background_id, "IDs must round-trip.")


func test_new_instance_restores_selection() -> void:
	var path := _new_path()
	var first := Store.new()
	first.load_preferences(path)
	first.save_selection("arctic", "dusk")
	var second := Store.new()
	_expect(second.load_preferences(path), "A fresh store must read the same disk file.")
	_expect(second.skin_id == "arctic" and second.background_id == "dusk", "Selection must survive a new instance.")


func test_unknown_skin_falls_back_without_rewriting() -> void:
	var path := _new_path()
	_write(path, "[appearance]\nskin_id=\"future\"\nbackground_id=\"dusk\"\n")
	var before: String = FileAccess.get_file_as_string(path)
	var store := Store.new()
	_expect(not store.load_preferences(path), "Unknown skin must report a visible warning.")
	_expect(store.skin_id == "classic" and store.background_id == "dusk", "Only invalid field must fall back.")
	_expect(FileAccess.get_file_as_string(path) == before, "Read must preserve unknown future IDs on disk.")


func test_unknown_background_falls_back_without_rewriting() -> void:
	var path := _new_path()
	_write(path, "[appearance]\nskin_id=\"ember\"\nbackground_id=\"future\"\n")
	var before: String = FileAccess.get_file_as_string(path)
	var store := Store.new()
	_expect(not store.load_preferences(path), "Unknown background must report a warning.")
	_expect(store.skin_id == "ember" and store.background_id == "classic", "Valid skin must remain available.")
	_expect(FileAccess.get_file_as_string(path) == before, "Load must not rewrite the file.")


func test_wrong_value_types_fall_back() -> void:
	var path := _new_path()
	_write(path, "[appearance]\nskin_id=42\nbackground_id=true\n")
	var store := Store.new()
	_expect(not store.load_preferences(path), "Incorrect ConfigFile types must be rejected safely.")
	_expect(store.skin_id == "classic" and store.background_id == "classic", "Incorrect types use defaults.")


func test_missing_keys_use_defaults() -> void:
	var path := _new_path()
	_write(path, "[other]\nvalue=42\n")
	var store := Store.new()
	_expect(store.load_preferences(path), "Missing appearance section should retain defaults.")
	_expect(store.skin_id == "classic" and store.background_id == "classic", "Defaults must be usable.")


func test_corrupt_file_is_preserved_on_load_and_save() -> void:
	var path := _new_path()
	var contents: String = "[appearance\nthis is not valid ConfigFile syntax!"
	_write(path, contents)
	var store := Store.new()
	_expect(not store.load_preferences(path), "Corrupt file must not be accepted.")
	_expect(not store.error_message.is_empty(), "Corrupt file needs an actionable warning.")
	_expect(not store.save_selection("ember", "starlight", Color("8ac68a"), false), "A corrupt existing file must never be overwritten.")
	_expect(store.skin_id == "ember" and store.background_id == "starlight", "Temporary session selection remains available.")
	_expect(not store.background_animations, "A corrupt existing file must not prevent a session-only animation choice.")
	_expect(FileAccess.get_file_as_string(path) == contents, "Original bytes must remain unchanged.")


func test_failed_save_retains_session_selection() -> void:
	var path: String = "user://appearance_missing_parent_%s/no_file.cfg" % Time.get_ticks_usec()
	var store := Store.new()
	store.load_preferences(path)
	_expect(not store.save_selection("arctic", "dusk"), "A missing parent should report save failure.")
	_expect(store.skin_id == "arctic" and store.background_id == "dusk", "Save failure must not disable visual selection.")
	_expect(not store.error_message.is_empty(), "Failure requires a readable message.")


func test_invalid_selection_is_rejected() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("arctic", "dusk")
	var contents: String = FileAccess.get_file_as_string(path)
	_expect(not store.save_selection("not-a-skin", "dusk"), "Unknown skin cannot be saved.")
	_expect(not store.save_selection("arctic", "not-a-background"), "Unknown background cannot be saved.")
	_expect(store.skin_id == "arctic" and store.background_id == "dusk", "Invalid selections must not change current selection.")
	_expect(FileAccess.get_file_as_string(path) == contents, "Invalid requests must leave the disk file unchanged.")


func test_explicit_selection_replaces_unknown_ids() -> void:
	var path := _new_path()
	_write(path, "[appearance]\nskin_id=\"future\"\nbackground_id=\"classic\"\n")
	var store := Store.new()
	store.load_preferences(path)
	_expect(store.save_selection("ember", "starlight"), "Explicit known selection can replace a readable unknown ID.")
	_expect(store.error_message.is_empty(), "Successful explicit selection clears the warning.")
	var other := Store.new()
	_expect(other.load_preferences(path) and other.skin_id == "ember", "Corrected ID must persist.")


func test_unrelated_config_values_are_preserved() -> void:
	var path := _new_path()
	_write(path, "[future]\nvalue=123\n\n[appearance]\nskin_id=\"classic\"\nbackground_id=\"classic\"\n")
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("ember", "starlight")
	var config := ConfigFile.new()
	config.load(path)
	_expect(config.get_value("future", "value") == 123, "Saving cosmetics must preserve unrelated future config data.")


func test_reloading_resets_previous_values() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("ember", "dusk")
	_expect(store.load_preferences(_new_path()), "A second missing file should load defaults.")
	_expect(store.skin_id == "classic" and store.background_id == "classic" and store.error_message.is_empty(), "Load must not leak previous selection or warnings.")


func test_failed_replacement_preserves_last_saved_bytes() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	_expect(store.save_selection("arctic", "dusk"), "Initial known selection must save.")
	var contents: String = FileAccess.get_file_as_string(path)
	# Windows rejects replacing a file with a live FileAccess handle. Other
	# platforms allow it, so they exercise the separate missing-parent failure.
	if OS.has_feature("windows"):
		var held_open := FileAccess.open(path, FileAccess.READ)
		_expect(held_open != null, "Fixture must be held open for the replacement test.")
		_expect(not store.save_selection("ember", "starlight", null, false), "Locked target must report a replacement failure.")
		if held_open != null:
			held_open.close()
		_expect(FileAccess.get_file_as_string(path) == contents, "Failed replacement must retain the previous file bytes.")
		_expect(store.save_selection("ember", "starlight"), "An unlocked target must support retry.")
		var second := Store.new()
		_expect(second.load_preferences(path) and second.skin_id == "ember", "Retry must persist the current selection.")
		_expect(not second.background_animations, "Retry must persist the session-only animation choice after unlocking.")


func test_legacy_color_is_loaded_without_rewriting() -> void:
	var path := _new_path()
	_write(path, "[appearance]\nskin_id=\"arctic\"\nbackground_id=\"starlight\"\n")
	var original: String = FileAccess.get_file_as_string(path)
	var store := Store.new()
	_expect(store.load_preferences(path), "The existing two-ID format must remain readable.")
	_expect(store.snake_color == Color("79d9f1"), "Legacy selection should derive its previous ice-blue base color.")
	_expect(FileAccess.get_file_as_string(path) == original, "Loading older preferences must never rewrite the file.")
	_write(path, "[appearance]\nskin_id=\"classic\"\nbackground_id=\"classic\"\nsnake_color=\"invalid\"\n")
	var invalid: String = FileAccess.get_file_as_string(path)
	_expect(not store.load_preferences(path), "Wrong saved color types must produce a warning.")
	_expect(store.snake_color == Color("47ca91"), "Invalid color must fall back to an opaque default.")
	_expect(FileAccess.get_file_as_string(path) == invalid, "Invalid saved colors remain untouched until explicit selection.")


func test_preset_colors_round_trip() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	for identifier in Catalog.COLOR_PRESETS:
		var color: Color = Catalog.COLOR_PRESETS[identifier]["color"]
		_expect(store.save_selection("classic", "paper", color), "Every color preset must save.")
		var other := Store.new()
		_expect(other.load_preferences(path) and other.snake_color.is_equal_approx(color), "Preset must survive a new store instance: " + identifier)


func test_custom_color_is_restored_and_opaque() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	var color := Color(0.23, 0.41, 0.67, 0.2)
	_expect(store.save_selection("floral", "garden", color), "A custom RGB color must save.")
	var other := Store.new()
	_expect(other.load_preferences(path), "Saved custom color must be readable.")
	_expect(other.snake_color.is_equal_approx(Color(color, 1.0)), "Snake must stay opaque while RGB values round-trip.")
	_expect(other.skin_id == "floral" and other.background_id == "garden", "New appearance IDs must persist alongside the color.")


func test_invalid_colors_preserve_saved_file() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("classic", "classic", Color("f01845"))
	var original: String = FileAccess.get_file_as_string(path)
	for invalid in [Color(-0.1, 0.2, 0.3), Color(0.1, 2.0, 0.3), Color(INF, 0, 0), Color(NAN, 0, 0), "red", 42]:
		_expect(not store.save_selection("floral", "paper", invalid), "Invalid color types/components must be rejected.")
		_expect(store.skin_id == "classic" and store.background_id == "classic" and store.snake_color == Color("f01845"), "Rejected colors cannot change the active selection.")
		_expect(FileAccess.get_file_as_string(path) == original, "Rejected colors cannot change saved bytes.")


func test_id_only_selection_preserves_custom_color() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	var chosen := Color("6e62ce")
	store.save_selection("classic", "paper", chosen)
	store.save_selection("scales", "lagoon")
	var other := Store.new()
	_expect(other.load_preferences(path) and other.snake_color.is_equal_approx(chosen), "Changing a pattern/background must retain the chosen color.")


func test_world_catalog_keeps_neutral_surface_and_stable_ids() -> void:
	var expected: Dictionary = {"classic": "Cyber Neon", "garden": "Dschungel", "starlight": "Weltraum",
		"paper": "Retro Pixel", "dusk": "Vulkan", "lagoon": "Unterwasser"}
	_expect(Catalog.BACKGROUND_IDS.size() == expected.size(), "Exactly the six commissioned worlds must be available.")
	var assets: Array[String] = []
	for identifier in Catalog.BACKGROUND_IDS:
		var palette: Dictionary = Catalog.background(identifier)
		_expect(expected.has(identifier) and palette["label"] == expected[identifier], "Existing IDs must map to the intended new theme.")
		_expect(palette["board"] == Catalog.GAMEPLAY_SURFACE and palette["surface"] == Catalog.GAMEPLAY_SURFACE,
			"All worlds must share the same neutral gameplay surface.")
		_expect(palette["grid"] == Catalog.GAMEPLAY_GRID, "The real grid must remain equally visible in all worlds.")
		for key in ["asset", "preview", "effect", "frame_style"]:
			_expect(palette.get(key) is String and not str(palette[key]).is_empty(), "A world requires nonempty metadata: " + key)
		var asset: String = str(palette.get("asset", ""))
		_expect(asset.begins_with("res://assets/backgrounds/") and asset.ends_with(".png"), "Worlds use local PNG assets.")
		_expect(not assets.has(asset), "Each world requires its own environment image.")
		assets.append(asset)


func test_legacy_background_animations_default_without_rewriting() -> void:
	var path := _new_path()
	for identifier in Catalog.BACKGROUND_IDS:
		_write(path, "[appearance]\nskin_id=\"floral\"\nbackground_id=\"%s\"\nsnake_color=Color(0.2, 0.4, 0.6, 1)\n" % identifier)
		var original: String = FileAccess.get_file_as_string(path)
		var store := Store.new()
		_expect(store.load_preferences(path), "Every previous background ID must remain readable without migration writes.")
		_expect(store.background_id == identifier and store.background_animations, "Legacy ID must be retained and optional animation flag default to enabled.")
		_expect(store.skin_id == "floral" and store.snake_color.is_equal_approx(Color(0.2, 0.4, 0.6)), "New worlds must not reset existing skin/color choices.")
		_expect(FileAccess.get_file_as_string(path) == original, "Loading older preferences must preserve all bytes.")


func test_background_animation_toggle_round_trip() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	for identifier in Catalog.BACKGROUND_IDS:
		for enabled in [false, true]:
			_expect(store.save_selection("scales", identifier, Color("d47257"), enabled), "Both animation choices must save for every world.")
			var other := Store.new()
			_expect(other.load_preferences(path) and other.background_animations == enabled, "Animation choice must survive a fresh store instance.")
			_expect(other.background_id == identifier and other.skin_id == "scales", "Animation setting must persist with existing cosmetic fields.")
			_expect(other.snake_color.is_equal_approx(Color("d47257")), "Animation setting cannot alter snake color.")


func test_invalid_animation_values_load_read_only() -> void:
	var path := _new_path()
	for invalid in ["\"false\"", "0", "1.0", "[]"]:
		_write(path, "[appearance]\nskin_id=\"floral\"\nbackground_id=\"lagoon\"\nbackground_animations=%s\n" % invalid)
		var original: String = FileAccess.get_file_as_string(path)
		var store := Store.new()
		_expect(not store.load_preferences(path), "Wrong animation setting types must produce a warning.")
		_expect(store.background_animations and not store.error_message.is_empty(), "An invalid animation flag uses a safe enabled default and explains the issue.")
		_expect(store.skin_id == "floral" and store.background_id == "lagoon", "Invalid optional flag cannot discard valid IDs.")
		_expect(FileAccess.get_file_as_string(path) == original, "Invalid saved animation types must remain unchanged until explicit selection.")


func test_invalid_animation_values_cannot_change_selection() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("classic", "classic", Color("e5234d"), false)
	var original: String = FileAccess.get_file_as_string(path)
	for invalid in ["false", 0, 1, 1.0, [], {}]:
		_expect(not store.save_selection("floral", "garden", Color("338877"), invalid), "Non-boolean animation save requests must be rejected.")
		_expect(store.skin_id == "classic" and store.background_id == "classic" and not store.background_animations,
			"Rejected requests cannot partially change active cosmetic choices.")
		_expect(store.snake_color == Color("e5234d"), "Rejected animation requests cannot change snake color.")
		_expect(FileAccess.get_file_as_string(path) == original, "Rejected animation requests cannot modify saved bytes.")


func test_existing_selection_calls_preserve_animation_choice() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_selection("classic", "classic", Color("9155c7"), false)
	_expect(store.save_selection("ember", "paper"), "Existing two-argument calls must remain supported.")
	_expect(not store.background_animations and store.snake_color == Color("9155c7"), "Changing IDs must retain color and disabled animation choice.")
	_expect(store.save_selection("arctic", "dusk", Color("5ca9d7")), "Existing three-argument color calls must remain supported.")
	var other := Store.new()
	_expect(other.load_preferences(path) and not other.background_animations, "Omitted animation argument must preserve the saved false value.")
	_expect(store.load_preferences(_new_path()) and store.background_animations, "Loading a missing file resets the previous disabled choice to its default.")


func test_failed_animation_save_retains_session_choice() -> void:
	var path: String = "user://animation_missing_parent_%s/appearance.cfg" % Time.get_ticks_usec()
	var store := Store.new()
	store.load_preferences(path)
	_expect(not store.save_selection("floral", "lagoon", Color("94a5d6"), false), "Missing target directory must report the actual write failure.")
	_expect(not store.background_animations and store.background_id == "lagoon", "A disk failure must keep the requested session-only animation and world choice usable.")
	_expect(not store.error_message.is_empty(), "Session-only animation choice needs a visible persistence warning.")


func test_ability_key_defaults_and_persistence() -> void:
	var path := _new_path()
	var store := Store.new()
	_expect(store.load_preferences(path), "A new preference file loads.")
	_expect(store.ability_keys == AbilityCatalog.default_bindings(), "Existing ability keys remain the defaults.")
	_expect(store.save_ability_key(AbilityCatalog.SPRINT, KEY_F), "Sprint can be rebound.")
	_expect(AbilityCatalog.keycode_for_id(AbilityCatalog.SPRINT) == KEY_F, "Rebinding updates its InputMap action immediately.")
	var reloaded := Store.new()
	_expect(reloaded.load_preferences(path), "Ability key settings reload from the existing ConfigFile.")
	_expect(int(reloaded.ability_keys[AbilityCatalog.SPRINT]) == KEY_F, "A rebound key survives a fresh store instance.")
	var event := InputEventKey.new()
	event.keycode = KEY_F
	_expect(AbilityCatalog.id_for_event(event) == AbilityCatalog.SPRINT, "The persisted InputMap key resolves to Sprint.")


func test_ability_key_conflicts_and_protected_keys() -> void:
	var store := Store.new()
	store.load_preferences(_new_path())
	_expect(store.save_ability_key(AbilityCatalog.FROST, KEY_F), "An unused key is accepted.")
	for keycode in [KEY_2, KEY_W, KEY_UP, KEY_P, KEY_ESCAPE]:
		var before: Dictionary = store.ability_keys.duplicate()
		_expect(not store.save_ability_key(AbilityCatalog.FROST, keycode), "A duplicate or protected key is rejected.")
		_expect(store.ability_keys == before, "Rejected keys leave the previous binding untouched.")
		_expect(not store.error_message.is_empty(), "Rejected keys provide a short explanation.")


func test_ability_key_reset() -> void:
	var path := _new_path()
	var store := Store.new()
	store.load_preferences(path)
	store.save_ability_key(AbilityCatalog.SPRINT, KEY_F)
	_expect(store.reset_ability_keys(), "Reset restores and saves all defaults.")
	_expect(store.ability_keys == AbilityCatalog.default_bindings(), "Reset restores the original mapping.")
	var reloaded := Store.new()
	_expect(reloaded.load_preferences(path) and reloaded.ability_keys == AbilityCatalog.default_bindings(),
		"Reset defaults persist after reloading.")
