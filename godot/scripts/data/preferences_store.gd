class_name SnakePreferencesStore
extends RefCounted
## Player preferences only. Highscores remain in their existing SQLite store.

const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const Characters = preload("res://scripts/roguelike/character_catalog.gd")
const Profiles = preload("res://scripts/data/player_profiles.gd")
const DEFAULT_PATH := "user://appearance.cfg"
const LEGACY_BASE_COLORS := {"classic": Color("46d6a0"), "arctic": Color("79d9f1"), "ember": Color("ff9a62")}

var skin_id: String = "classic"
var background_id: String = "classic"
var snake_color: Color = Color("47ca91")
var background_animations: bool = true
var skin_effects: bool = true
var music_sync_effects: bool = true
var game_mode: String = "classic"
var character_id: String = Characters.DEFAULT
var active_profile: String = Profiles.PROGRESS
var ability_keys: Dictionary = AbilityCatalog.default_bindings()
var auto_abilities: Dictionary = {}
var error_message: String = ""
var _path: String = DEFAULT_PATH
var _config: ConfigFile = ConfigFile.new()
var _may_save: bool = true


func load_preferences(path: String = DEFAULT_PATH) -> bool:
	auto_abilities.clear()
	_path = path
	skin_id = "classic"
	background_id = "classic"
	snake_color = Color("47ca91")
	background_animations = true
	skin_effects = true
	music_sync_effects = true
	game_mode = "classic"
	character_id = Characters.DEFAULT
	active_profile = Profiles.PROGRESS
	ability_keys = AbilityCatalog.default_bindings()
	AbilityCatalog.install_bindings(ability_keys)
	error_message = ""
	_may_save = true
	_config = ConfigFile.new()
	if not FileAccess.file_exists(path):
		return true
	var result: Error = _config.load(path)
	if result != OK:
		_may_save = false
		error_message = "Einstellungsdatei kann nicht gelesen werden (%s). Sie bleibt unverändert." % error_string(result)
		return false
	for id in AbilityCatalog.AUTO_IDS:
		var setting: Variant = _config.get_value("auto_abilities", id, true)
		if setting is bool: auto_abilities[id] = setting
	var skin_value: Variant = _config.get_value("appearance", "skin_id", "classic")
	var background_value: Variant = _config.get_value("appearance", "background_id", "classic")
	var valid_skin: bool = skin_value is String and Catalog.valid_skin(skin_value)
	var valid_background: bool = background_value is String and Catalog.valid_background(background_value)
	if valid_skin:
		skin_id = Catalog.canonical_skin_id(skin_value)
	if valid_background:
		background_id = background_value
	# Old files contain only IDs. Derive their previous base colour in memory,
	# without rewriting the player's file merely by loading it.
	var legacy_color: Color = LEGACY_BASE_COLORS.get(skin_id, Color("47ca91"))
	var color_value: Variant = _config.get_value("appearance", "snake_color", legacy_color)
	var valid_color: bool = valid_snake_color(color_value)
	if valid_color:
		snake_color = Color(color_value, 1.0)
	var animation_value: Variant = _config.get_value("appearance", "background_animations", true)
	var valid_animations: bool = animation_value is bool
	if valid_animations:
		background_animations = animation_value
	var skin_effect_value: Variant = _config.get_value("appearance", "skin_effects", true)
	var valid_skin_effects: bool = skin_effect_value is bool
	if valid_skin_effects:
		skin_effects = skin_effect_value
	var rhythm_value: Variant = _config.get_value("appearance", "music_sync_effects", true)
	var valid_rhythm: bool = rhythm_value is bool
	if valid_rhythm:
		music_sync_effects = rhythm_value
	var mode_value: Variant = _config.get_value("game", "mode", "classic")
	var valid_mode: bool = valid_game_mode(mode_value)
	if valid_mode:
		game_mode = mode_value
	var character_value: Variant = _config.get_value("game", "character_id", Characters.DEFAULT)
	if Characters.valid(character_value): character_id = character_value
	var profile_value: Variant = _config.get_value("game", "profile", Profiles.PROGRESS)
	if profile_value in Profiles.IDS: active_profile = profile_value
	var loaded_keys: Dictionary = AbilityCatalog.default_bindings()
	var valid_keys: bool = true
	for id in AbilityCatalog.BINDABLE_IDS:
		var key_value: Variant = _config.get_value("controls", id, loaded_keys[id])
		if not key_value is int:
			valid_keys = false
			break
		loaded_keys[id] = key_value
	if valid_keys:
		valid_keys = AbilityCatalog.bindings_are_valid(loaded_keys)
	if valid_keys:
		ability_keys = loaded_keys
	AbilityCatalog.install_bindings(ability_keys)
	if not valid_skin or not valid_background or not valid_color or not valid_animations or not valid_skin_effects or not valid_rhythm or not valid_mode or not valid_keys:
		# Loading is read-only: a future/unknown selection is not silently rewritten.
		error_message = "Ungültige Einstellung: Standardwert wird verwendet. Erneute Auswahl zum Speichern."
		return false
	return true


func save_selection(new_skin_id: String, new_background_id: String, new_color: Variant = null,
		new_background_animations: Variant = null, new_skin_effects: Variant = null) -> bool:
	if not Catalog.valid_skin(new_skin_id) or not Catalog.valid_background(new_background_id):
		error_message = "Dieses Design ist nicht verfügbar. Bitte eine vorhandene Auswahl verwenden."
		return false
	var selected_color: Variant = snake_color if new_color == null else new_color
	if not valid_snake_color(selected_color):
		error_message = "Diese Farbe ist nicht gültig. Bitte eine normale RGB-Farbe auswählen."
		return false
	var selected_animations: Variant = background_animations if new_background_animations == null else new_background_animations
	if not selected_animations is bool:
		error_message = "Hintergrundanimationen müssen ein- oder ausgeschaltet sein."
		return false
	var selected_skin_effects: Variant = skin_effects if new_skin_effects == null else new_skin_effects
	if not selected_skin_effects is bool:
		error_message = "Skin-Effekte müssen ein- oder ausgeschaltet sein."
		return false
	# A failed disk write must not prevent the selected appearance during this session.
	skin_id = Catalog.canonical_skin_id(new_skin_id)
	background_id = new_background_id
	snake_color = Color(selected_color, 1.0)
	background_animations = selected_animations
	skin_effects = selected_skin_effects
	if not _may_save:
		error_message = "Die vorhandene Design-Datei ist fehlerhaft und wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	_config.set_value("appearance", "skin_id", skin_id)
	_config.set_value("appearance", "background_id", background_id)
	_config.set_value("appearance", "snake_color", snake_color)
	_config.set_value("appearance", "background_animations", background_animations)
	_config.set_value("appearance", "skin_effects", skin_effects)
	return _write_config()


func save_game_mode(new_mode: String) -> bool:
	if not valid_game_mode(new_mode):
		error_message = "Dieser Spielmodus ist nicht verfügbar. Bitte Klassisch oder Roguelike auswählen."
		return false
	# Selection is usable for this session even if saving is unavailable.
	game_mode = new_mode
	if not _may_save:
		error_message = "Die vorhandene Einstellungsdatei ist fehlerhaft und wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	# Leave every appearance/future setting intact when only changing the mode.
	_config.set_value("game", "mode", game_mode)
	return _write_config()


func save_character(id: String) -> bool:
	if not Characters.valid(id): return false
	character_id = id
	if not _may_save:
		error_message = "Die Einstellungsdatei konnte nicht geladen werden. Die Auswahl gilt nur für diese Sitzung."
		return false
	_config.set_value("game", "character_id", id)
	return _write_config()


func save_active_profile(id: String) -> bool:
	if id not in Profiles.IDS or not _may_save:
		error_message = "Die Profilwahl konnte nicht gespeichert werden."
		return false
	_config.set_value("game", "profile", id)
	if not _write_config():
		_config.set_value("game", "profile", active_profile)
		return false
	active_profile = id
	return true


func save_music_sync_effects(enabled: bool) -> bool:
	# Independent visual preference. Keep audio levels and every existing key.
	music_sync_effects = enabled
	if not _may_save:
		error_message = "Die vorhandene Einstellungsdatei ist fehlerhaft und wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	_config.set_value("appearance", "music_sync_effects", enabled)
	return _write_config()


func save_ability_key(id: String, keycode: int) -> bool:
	var problem: String = AbilityCatalog.binding_error(id, keycode, ability_keys)
	if not problem.is_empty():
		error_message = problem
		return false
	ability_keys[id] = keycode
	AbilityCatalog.install_bindings(ability_keys)
	if not _may_save:
		error_message = "Die vorhandene Einstellungsdatei ist fehlerhaft und wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	for ability_id in AbilityCatalog.BINDABLE_IDS:
		_config.set_value("controls", ability_id, int(ability_keys[ability_id]))
	return _write_config()


func reset_ability_keys() -> bool:
	ability_keys = AbilityCatalog.default_bindings()
	AbilityCatalog.install_bindings(ability_keys)
	if not _may_save:
		error_message = "Die vorhandene Einstellungsdatei ist fehlerhaft und wird nicht überschrieben. Auswahl gilt nur für diese Sitzung."
		return false
	for id in AbilityCatalog.BINDABLE_IDS:
		_config.set_value("controls", id, int(ability_keys[id]))
	return _write_config()


func auto_enabled(id: String) -> bool:
	return id in AbilityCatalog.AUTO_IDS and bool(auto_abilities.get(id, true))


func toggle_auto(id: String) -> bool:
	if id not in AbilityCatalog.AUTO_IDS: return false
	auto_abilities[id] = not auto_enabled(id)
	if not _may_save:
		error_message = "Einstellungen gelten nur für diese Sitzung."
		return false
	_config.set_value("auto_abilities", id, auto_abilities[id])
	return _write_config()


func _write_config() -> bool:
	# Commit through a same-directory temporary file. Failed writes/replacements
	# leave the last successful file intact; only our own temporary file is removed.
	var temporary_path: String = _path + ".tmp_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var result: Error = _config.save(temporary_path)
	if result == OK:
		result = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(_path))
	if result != OK and FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
	if result != OK:
		error_message = "Einstellungen konnten nicht gespeichert werden (%s). Auswahl gilt nur für diese Sitzung." % error_string(result)
		return false
	error_message = ""
	return true


static func valid_game_mode(value: Variant) -> bool:
	return value is String and value in ["classic", "roguelike"]


static func valid_snake_color(value: Variant) -> bool:
	if not value is Color:
		return false
	var color: Color = value
	for component in [color.r, color.g, color.b, color.a]:
		if not is_finite(component) or component < 0.0 or component > 1.0:
			return false
	return true
