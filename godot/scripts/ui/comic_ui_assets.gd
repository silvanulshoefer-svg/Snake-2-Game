extends RefCounted
## Shared manifest-backed access to the supplied comic UI textures.

const ROOT := "res://assets/ui/comic/Snake_Comic_UI_v2/"
const MANIFEST_PATH := ROOT + "manifest.json"
const POWERUP_IDS := [
	"apple_breeder", "apple_magnet", "black_hole", "burrow", "cosmic_suction",
	"doppelganger", "fate_dice", "fire_tail", "frost_wave", "luck", "phoenix",
	"predator", "rewind", "shield", "shock_wave", "snake_king", "sprint",
	"static_field", "time_slow", "time_thief", "unstoppable", "wall_portal",
]

static var _manifest_loaded: bool = false
static var _asset_records: Dictionary = {}
static var _textures: Dictionary = {}
static var _styleboxes: Dictionary = {}
static var _scaled_textures: Dictionary = {}


static func texture(relative_path: String) -> Texture2D:
	if _textures.has(relative_path):
		return _textures[relative_path] as Texture2D
	var path := ROOT + relative_path
	if not ResourceLoader.exists(path):
		push_error("Missing comic UI texture: " + path)
		return null
	var result := ResourceLoader.load(path) as Texture2D
	if result == null:
		push_error("Comic UI texture is not a Texture2D: " + path)
		return null
	_textures[relative_path] = result
	return result


static func powerup_icon(identifier: String) -> Texture2D:
	return texture("icons/powerups/" + identifier + ".png")


static func navigation_icon(identifier: String) -> Texture2D:
	return texture("icons/navigation/" + identifier + ".png")


static func scaled_texture(relative_path: String, dimension: int) -> Texture2D:
	return resized_texture(relative_path, Vector2i(dimension, dimension))


static func resized_texture(relative_path: String, dimensions: Vector2i) -> Texture2D:
	var key := "%s@%dx%d" % [relative_path, dimensions.x, dimensions.y]
	if _scaled_textures.has(key):
		return _scaled_textures[key] as Texture2D
	var source := texture(relative_path)
	if source == null:
		return null
	var image := source.get_image()
	if image == null or dimensions.x <= 0 or dimensions.y <= 0:
		push_error("Cannot resize comic UI texture: " + relative_path)
		return null
	if image.get_size() != dimensions:
		image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
	var result := ImageTexture.create_from_image(image)
	_scaled_textures[key] = result
	return result


static func navigation_for_action(action: String) -> String:
	if action.begins_with("mode:"):
		var mode := action.substr(5)
		return mode if mode in ["classic", "roguelike"] else ""
	if action.contains("back"):
		return "back"
	if action == "modes":
		return "worlds"
	if action.begins_with("sandbox:"):
		if action == "sandbox:open":
			return "sandbox"
		if action.contains("restart"):
			return "restart"
		if action.contains("next"):
			return "next"
		if action.contains("exit"):
			return "home"
	if action.contains("restart"):
		return "restart"
	if action.contains("next"):
		return "next"
	if action.contains("quit"):
		return "quit"
	if action.contains("scores") or action.contains("highscores"):
		return "highscores"
	if action.contains("settings") or action.contains("graphics"):
		return "settings"
	if action.contains("audio"):
		return "audio"
	if action.contains("skins"):
		return "skins"
	if action.contains("sandbox"):
		return "sandbox"
	if action.contains("reroll"):
		return "reroll"
	if action.contains("main") or action.contains("home"):
		return "home"
	if action.contains("play") or action.contains("resume") or action.contains("continue"):
		return "play"
	return ""


static func stylebox(relative_path: String) -> StyleBoxTexture:
	if _styleboxes.has(relative_path):
		return _styleboxes[relative_path] as StyleBoxTexture
	var record := _asset_record(relative_path)
	if record.is_empty() or str(record.get("type", "")) != "nine_patch":
		push_error("Comic UI stylebox is not a manifest nine-patch: " + relative_path)
		return null
	var source_margins: Array = record.get("source_patch_px", [])
	var logical_margins: Array = record.get("logical_patch_units", [])
	var pixel_size: Array = record.get("png_pixels", [])
	var export_scale := float(record.get("export_pixels_per_logical_unit", 0.0))
	if source_margins.size() != 4 or logical_margins.size() != 4 or pixel_size.size() != 2:
		push_error("Comic UI nine-patch margins are invalid: " + relative_path)
		return null
	if export_scale <= 0.0:
		push_error("Comic UI nine-patch export scale is invalid: " + relative_path)
		return null
	if float(source_margins[0] + source_margins[2]) >= float(pixel_size[0]) \
			or float(source_margins[1] + source_margins[3]) >= float(pixel_size[1]):
		push_error("Comic UI nine-patch borders leave no scalable center: " + relative_path)
		return null
	for index in range(4):
		if not is_equal_approx(float(source_margins[index]) / export_scale, float(logical_margins[index])):
			push_error("Comic UI nine-patch pixel/logical margins disagree: " + relative_path)
			return null
	var source := resized_texture(relative_path,
		Vector2i(roundi(float(pixel_size[0]) / export_scale), roundi(float(pixel_size[1]) / export_scale)))
	if source == null:
		return null
	var result := StyleBoxTexture.new()
	result.texture = source
	result.texture_margin_left = float(logical_margins[0])
	result.texture_margin_top = float(logical_margins[1])
	result.texture_margin_right = float(logical_margins[2])
	result.texture_margin_bottom = float(logical_margins[3])
	result.content_margin_left = 16.0
	result.content_margin_top = 8.0
	result.content_margin_right = 16.0
	result.content_margin_bottom = 8.0
	_styleboxes[relative_path] = result
	return result


static func button_style(state: String, compact: bool = false) -> StyleBoxTexture:
	var suffix := "_compact" if compact else ""
	return stylebox("ui/buttons/" + state + suffix + ".png")


static func effect_frame(effect: String, frame: int) -> Texture2D:
	return texture("effects/" + effect + "/frame_%02d.png" % clampi(frame, 0, 5))


static func _asset_record(relative_path: String) -> Dictionary:
	if not _manifest_loaded:
		_load_manifest()
	return _asset_records.get(relative_path, {})


static func _load_manifest() -> void:
	_manifest_loaded = true
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Missing comic UI manifest: " + MANIFEST_PATH)
		return
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot read comic UI manifest: " + MANIFEST_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.get("assets", []) is Array:
		push_error("Comic UI manifest has an invalid asset list: " + MANIFEST_PATH)
		return
	for entry in parsed.assets:
		if entry is Dictionary and entry.has("file"):
			_asset_records[str(entry.file)] = entry
