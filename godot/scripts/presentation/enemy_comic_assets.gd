extends RefCounted

const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const ROOT := "res://assets/bosses/comic/Snake_Comic_Enemies"
const WORLD_ASSETS := {
	"classic": "cyber_neon",
	"garden": "jungle",
	"starlight": "space",
	"paper": "retro_pixel",
	"dusk": "volcano",
	"lagoon": "underwater",
}
const DISPLAY_SIZES := {
	"mine": Vector2(84, 84),
	"beetle": Vector2(84, 84),
	"chaser": Vector2(84, 84),
	"bomb": Vector2(84, 84),
	"thief": Vector2(42, 42),
	"frost": Vector2(42, 42),
	"laser": Vector2(42, 42),
	"teleport": Vector2(126, 126),
	"spider": Vector2(84, 84),
	"poison": Vector2(42, 42),
	"rammer": Vector2(126, 84),
	"illusionist": Vector2(84, 84),
	"summoner": Vector2(84, 84),
	"projectile_hunter": Vector2(84, 84),
	"arsonist": Vector2(84, 84),
	"electric_beetle": Vector2(84, 84),
	"gravity_core": Vector2(126, 126),
}
const IDS: Array[String] = [
	"mine", "beetle", "chaser", "bomb", "thief", "frost", "laser", "teleport",
	"spider", "poison", "rammer", "illusionist", "summoner", "projectile_hunter",
	"arsonist", "electric_beetle", "gravity_core",
]

static var _texture_cache: Dictionary = {}
static var _appearance_cache: Dictionary = {}


static func texture(enemy_id: String, background_id: String) -> Texture2D:
	if not DISPLAY_SIZES.has(enemy_id):
		push_error("No comic enemy art mapping for '%s'." % enemy_id)
		return null
	if not WORLD_ASSETS.has(background_id):
		push_error("No comic enemy art mapping for world '%s'." % background_id)
		return null
	var path := "%s/enemies/%s/%s.png" % [ROOT, enemy_id, WORLD_ASSETS[background_id]]
	if _texture_cache.has(path):
		return _texture_cache[path]
	var loaded := load(path) as Texture2D
	if loaded == null:
		push_error("Could not load comic enemy texture: %s" % path)
		return null
	_texture_cache[path] = loaded
	return loaded


static func display_size(enemy_id: String) -> Vector2:
	if not DISPLAY_SIZES.has(enemy_id):
		push_error("No comic enemy display size for '%s'." % enemy_id)
		return Vector2.ZERO
	return DISPLAY_SIZES[enemy_id]


static func appearance(enemy_id: String, background_id: String) -> Dictionary:
	var key := "%s/%s" % [enemy_id, background_id]
	if not _appearance_cache.has(key):
		_appearance_cache[key] = Catalog.appearance(enemy_id, background_id)
	return _appearance_cache[key]
