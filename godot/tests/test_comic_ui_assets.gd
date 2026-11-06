extends RefCounted
## Verifies the supplied comic UI package and its runtime UI bindings.

const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const PowerUpManager = preload("res://scripts/powerups/power_up_manager.gd")
const ShopCard = preload("res://scripts/ui/power_up_shop_card.gd")

var _passed: int = 0
var _failures: Array[String] = []


func run(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failures.clear()
	var manifest_path := Comic.MANIFEST_PATH
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	_expect(file != null, "Comic UI manifest is readable.")
	if file == null:
		return _result()
	var manifest: Variant = JSON.parse_string(file.get_as_text())
	_expect(manifest is Dictionary and manifest.get("assets", []) is Array,
		"Comic UI manifest contains an asset list.")
	if not manifest is Dictionary or not manifest.get("assets", []) is Array:
		return _result()

	var assets: Array = manifest.assets
	_expect(assets.size() == 139, "The complete 139-image package is represented.")
	var type_counts: Dictionary = {}
	var effect_counts: Dictionary = {}
	for record in assets:
		if not record is Dictionary:
			_expect(false, "Each manifest entry is a dictionary.")
			continue
		var relative_path := str(record.get("file", ""))
		type_counts[record.get("type", "")] = int(type_counts.get(record.get("type", ""), 0)) + 1
		_check_source_file(relative_path, record)
		var loaded := Comic.texture(relative_path)
		_expect(loaded != null, "Godot loads " + relative_path)
		if loaded == null:
			continue
		var image := loaded.get_image()
		var expected_size: Array = record.get("png_pixels", [])
		_expect(expected_size.size() == 2 and image.get_size() == Vector2i(
			int(expected_size[0]), int(expected_size[1])), "Imported dimensions match manifest: " + relative_path)
		_expect(image.detect_alpha() != Image.ALPHA_NONE,
			"Transparency channel is preserved: " + relative_path)
		if str(record.get("type", "")) == "nine_patch":
			_check_stylebox(relative_path, record)
		elif str(record.get("type", "")) == "animation_frame":
			var parts := relative_path.split("/")
			var effect_name := parts[1] if parts.size() > 2 else ""
			effect_counts[effect_name] = int(effect_counts.get(effect_name, 0)) + 1

	var expected_counts := {
		"ability_slot_state": 4, "animation_frame": 54, "collectible": 2,
		"hud_icon": 6, "navigation_icon": 19, "nine_patch": 29,
		"powerup_icon": 22, "slider_handle": 1, "toggle_state": 2,
	}
	_expect(type_counts == expected_counts, "All manifest asset groups match their delivered counts.")
	_expect(effect_counts.size() == 9, "All nine supplied effect sequences are present.")
	for effect_name in effect_counts:
		_expect(int(effect_counts[effect_name]) == 6, "Effect has all six frames: " + str(effect_name))

	_check_powerup_registration()
	await _check_shop_icons(tree)
	return _result()


func _check_source_file(relative_path: String, record: Dictionary) -> void:
	var path := Comic.ROOT + relative_path
	_expect(FileAccess.file_exists(path), "Manifest source exists: " + relative_path)
	if not FileAccess.file_exists(path):
		return
	var expected_hash := str(record.get("sha256", ""))
	var hasher := HashingContext.new()
	var start_error := hasher.start(HashingContext.HASH_SHA256)
	_expect(start_error == OK, "SHA-256 hashing starts: " + relative_path)
	if start_error != OK:
		return
	var update_error := hasher.update(FileAccess.get_file_as_bytes(path))
	_expect(update_error == OK, "SHA-256 hashing reads: " + relative_path)
	if update_error == OK:
		_expect(hasher.finish().hex_encode() == expected_hash,
			"Delivered source matches its manifest hash: " + relative_path)


func _check_stylebox(relative_path: String, record: Dictionary) -> void:
	var style := Comic.stylebox(relative_path)
	_expect(style != null, "Manifest nine-patch creates a StyleBoxTexture: " + relative_path)
	if style == null:
		return
	var pixels: Array = record.get("png_pixels", [])
	var logical: Array = record.get("logical_patch_units", [])
	var export_scale := float(record.get("export_pixels_per_logical_unit", 0.0))
	_expect(style.texture.get_size() == Vector2(
		float(pixels[0]) / export_scale, float(pixels[1]) / export_scale),
		"Nine-patch texture is downscaled to its logical template: " + relative_path)
	var actual_margins := [
		style.texture_margin_left, style.texture_margin_top,
		style.texture_margin_right, style.texture_margin_bottom,
	]
	for index in range(4):
		_expect(is_equal_approx(float(actual_margins[index]), float(logical[index])),
			"Nine-patch uses logical border units: " + relative_path)
	_expect(is_equal_approx(style.content_margin_left, 16.0)
		and is_equal_approx(style.content_margin_right, 16.0)
		and is_equal_approx(style.content_margin_top, 8.0)
		and is_equal_approx(style.content_margin_bottom, 8.0),
		"Text padding is independent of illustration border thickness: " + relative_path)


func _check_powerup_registration() -> void:
	var manager = PowerUpManager.new()
	manager.register_run_power_ups()
	var registered: PackedStringArray = manager.registered_ids()
	_expect(registered.size() == Comic.POWERUP_IDS.size(), "All 22 Power-up resources register.")
	for identifier in Comic.POWERUP_IDS:
		_expect(registered.has(identifier), "Power-up resource is registered: " + identifier)
		var definition: Resource = manager._definitions.get(identifier)
		var icon := definition.get("icon") as Texture2D if definition != null else null
		_expect(icon != null, "Registered Power-up has its comic icon: " + identifier)
		if icon != null:
			_expect(icon.resource_path == Comic.ROOT + "icons/powerups/" + identifier + ".png",
				"Registered Power-up uses the delivered original: " + identifier)


func _check_shop_icons(tree: SceneTree) -> void:
	var card = ShopCard.new()
	card.size = Vector2(363, 380)
	tree.root.add_child(card)
	await tree.process_frame
	for index in range(Comic.POWERUP_IDS.size()):
		var identifier: String = Comic.POWERUP_IDS[index]
		var icon := Comic.powerup_icon(identifier)
		card.update_offer({
			"id": identifier, "name": identifier, "description": "Power-up",
			"icon": icon, "rarity": "common", "level": 1, "max_level": 2,
			"price": 1, "can_buy": true,
		}, index % 3)
		_expect(card._icon.visible and card._icon.texture == icon,
			"Shop card displays the supplied icon for " + identifier)
	for rarity in ["common", "rare", "epic", "legendary", "galactic"]:
		_expect(Comic.stylebox("ui/shop/card_" + rarity + ".png") != null,
			"Shop rarity frame loads: " + rarity)
	card.queue_free()
	await tree.process_frame


func _expect(condition: bool, detail: String) -> void:
	if condition:
		_passed += 1
	else:
		_failures.append(detail)


func _result() -> Dictionary:
	return {"passed": _passed, "failures": _failures.duplicate()}
