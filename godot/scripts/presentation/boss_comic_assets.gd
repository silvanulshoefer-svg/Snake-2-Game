extends RefCounted

const ROOT := "res://assets/bosses/comic/Snake_Comic_Enemies"
const WORLD_ASSETS := {
	"classic": "cyber_neon",
	"garden": "jungle",
	"starlight": "space",
	"paper": "retro_pixel",
	"dusk": "volcano",
	"lagoon": "underwater",
}
const WORM_PARTS := ["head", "armor", "joint", "tail"]
const HYDRA_PARTS := ["core", "destruction_head", "projectile_head", "summoning_head", "neck"]
static var _texture_cache: Dictionary = {}


static func boss_texture(boss_id: String, background_id: String, part: String) -> Texture2D:
	if not WORLD_ASSETS.has(background_id):
		push_error("No comic boss art mapping for world '%s'." % background_id)
		return null
	var allowed_parts: Array = WORM_PARTS if boss_id == "machine_worm" else HYDRA_PARTS if boss_id == "chaos_hydra" else []
	if part not in allowed_parts:
		push_error("No comic boss art mapping for '%s/%s'." % [boss_id, part])
		return null
	return _load_texture("%s/bosses/%s/%s/%s.png" % [ROOT, boss_id, WORLD_ASSETS[background_id], part])


static func phase_texture(stage: int, part: String) -> Texture2D:
	if stage not in [2, 3] or part not in ["core", "segment"]:
		push_error("No comic boss phase overlay for stage %d, part '%s'." % [stage, part])
		return null
	return _load_texture("%s/effects/phase_%d_%s.png" % [ROOT, stage, part])


static func display_size(boss_id: String, part: String) -> Vector2:
	if boss_id == "machine_worm" and part in WORM_PARTS:
		return Vector2.ONE * (100.0 if part == "armor" else 90.0 if part == "joint" else 126.0)
	if boss_id == "chaos_hydra":
		if part == "core":
			return Vector2.ONE * 168.0
		if part in ["destruction_head", "projectile_head", "summoning_head", "neck"]:
			return Vector2.ONE * 84.0
	if boss_id == "phase" and part == "core":
		return Vector2.ONE * 168.0
	if boss_id == "phase" and part == "segment":
		return Vector2.ONE * 84.0
	push_error("No comic boss display size for '%s/%s'." % [boss_id, part])
	return Vector2.ZERO


static func _load_texture(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("Could not load comic boss texture: %s" % path)
		return null
	_texture_cache[path] = texture
	return texture
