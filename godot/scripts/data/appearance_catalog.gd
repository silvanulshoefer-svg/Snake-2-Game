class_name SnakeAppearanceCatalog
extends RefCounted
## Stable cosmetic IDs; themed floors remain independent from the real grid.

const DEFAULT_SNAKE_COLOR := Color("47ca91")
const SKIN_IDS := ["classic", "arctic", "ember", "floral", "scales"]
const BACKGROUND_IDS := ["classic", "garden", "starlight", "paper", "dusk", "lagoon"]
const COLOR_PRESET_IDS := ["mint", "red", "blue", "gold", "violet", "white"]
const COLOR_PRESETS := {
	"mint": {"label": "Mint", "color": DEFAULT_SNAKE_COLOR},
	"red": {"label": "Rot", "color": Color("a72c45")},
	"blue": {"label": "Blau", "color": Color("4c9fd6")},
	"gold": {"label": "Gold", "color": Color("e2b247")},
	"violet": {"label": "Violett", "color": Color("a482d1")},
	"white": {"label": "Weiss", "color": Color("f2eee4")},
}

const SKINS := {
	"classic": {"label": "Einfarbig", "head": DEFAULT_SNAKE_COLOR, "body": DEFAULT_SNAKE_COLOR,
		"tail": DEFAULT_SNAKE_COLOR, "outline": Color("14382e"), "eye": Color("ffffff"),
		"pupil": Color("102c28"), "highlight": Color("ffffff"), "accent": Color("ffffff"), "pattern": "plain"},
	"arctic": {"label": "Bänder", "head": DEFAULT_SNAKE_COLOR, "body": DEFAULT_SNAKE_COLOR,
		"tail": DEFAULT_SNAKE_COLOR, "outline": Color("14382e"), "eye": Color("ffffff"),
		"pupil": Color("102c28"), "highlight": Color("ffffff"), "accent": Color("ffffff"), "pattern": "bands"},
	"ember": {"label": "Mosaik", "head": DEFAULT_SNAKE_COLOR, "body": DEFAULT_SNAKE_COLOR,
		"tail": DEFAULT_SNAKE_COLOR, "outline": Color("14382e"), "eye": Color("ffffff"),
		"pupil": Color("102c28"), "highlight": Color("ffffff"), "accent": Color("ffffff"), "pattern": "mosaic"},
	"floral": {"label": "Botanik", "head": DEFAULT_SNAKE_COLOR, "body": DEFAULT_SNAKE_COLOR,
		"tail": DEFAULT_SNAKE_COLOR, "outline": Color("14382e"), "eye": Color("ffffff"),
		"pupil": Color("102c28"), "highlight": Color("ffffff"), "accent": Color("ffffff"), "pattern": "botanical"},
	"scales": {"label": "Schuppen", "head": DEFAULT_SNAKE_COLOR, "body": DEFAULT_SNAKE_COLOR,
		"tail": DEFAULT_SNAKE_COLOR, "outline": Color("14382e"), "eye": Color("ffffff"),
		"pupil": Color("102c28"), "highlight": Color("ffffff"), "accent": Color("ffffff"), "pattern": "scales"},
}

const GAMEPLAY_SURFACE := Color("0e1b2b")
const GAMEPLAY_GRID := Color("172a3b")
# Keep the existing save-file IDs so installed preferences remain readable.
# Environment assets are loaded by the renderer, rather than preloaded here.
const BACKGROUNDS := {
	"classic": {"label": "Cyber Neon", "background": Color("05151c"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("3fc8d6"), "grid": GAMEPLAY_GRID,
		"accent": Color("70eaf0"), "detail": Color("1b6071"), "pattern": "grid",
		"asset": "res://assets/backgrounds/cyber_neon.png", "preview": "res://assets/backgrounds/cyber_neon.png",
		"effect": "neon", "frame_style": "technology",
		"floor_asset": "res://assets/backgrounds/floors/cyber_neon.png",
		"floor_color": Color("101e26"), "floor_grid": Color("36505c"),
		"floor_tint": Color("8a9da5"), "floor_opacity": 0.62},
	"garden": {"label": "Dschungel", "background": Color("071d1b"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("729660"), "grid": GAMEPLAY_GRID,
		"accent": Color("c3db89"), "detail": Color("345c35"), "pattern": "meadow",
		"asset": "res://assets/backgrounds/jungle.png", "preview": "res://assets/backgrounds/jungle.png",
		"effect": "leaves", "frame_style": "jungle",
		"floor_asset": "res://assets/backgrounds/floors/jungle.png",
		"floor_color": Color("19251b"), "floor_grid": Color("4d6250"),
		"floor_tint": Color("8e9b82"), "floor_opacity": 0.64},
	"starlight": {"label": "Weltraum", "background": Color("100c29"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("8875c9"), "grid": GAMEPLAY_GRID,
		"accent": Color("c5b6fa"), "detail": Color("56417e"), "pattern": "stars",
		"asset": "res://assets/backgrounds/space.png", "preview": "res://assets/backgrounds/space.png",
		"effect": "stars", "frame_style": "orbit",
		"floor_asset": "res://assets/backgrounds/floors/space.png",
		"floor_color": Color("15152a"), "floor_grid": Color("4a486b"),
		"floor_tint": Color("9690ae"), "floor_opacity": 0.60},
	"paper": {"label": "Retro Pixel", "background": Color("11231f"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("81a66b"), "grid": GAMEPLAY_GRID,
		"accent": Color("cfe58c"), "detail": Color("49784d"), "pattern": "paper",
		"asset": "res://assets/backgrounds/retro_pixel.png", "preview": "res://assets/backgrounds/retro_pixel.png",
		"effect": "pixel", "frame_style": "pixel",
		"floor_asset": "res://assets/backgrounds/floors/retro_pixel.png",
		"floor_color": Color("1b281c"), "floor_grid": Color("4f654d"),
		"floor_tint": Color("8e9b82"), "floor_opacity": 0.64},
	"dusk": {"label": "Vulkan", "background": Color("27110e"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("c16b43"), "grid": GAMEPLAY_GRID,
		"accent": Color("ffb16b"), "detail": Color("743520"), "pattern": "horizon",
		"asset": "res://assets/backgrounds/volcano.png", "preview": "res://assets/backgrounds/volcano.png",
		"effect": "lava", "frame_style": "basalt",
		"floor_asset": "res://assets/backgrounds/floors/volcano.png",
		"floor_color": Color("261b18"), "floor_grid": Color("705044"),
		"floor_tint": Color("aa8c7c"), "floor_opacity": 0.60},
	"lagoon": {"label": "Unterwasser", "background": Color("062734"), "board": GAMEPLAY_SURFACE,
		"surface": GAMEPLAY_SURFACE, "border": Color("418fa8"), "grid": GAMEPLAY_GRID,
		"accent": Color("96dcdf"), "detail": Color("286d83"), "pattern": "water",
		"asset": "res://assets/backgrounds/underwater.png", "preview": "res://assets/backgrounds/underwater.png",
		"effect": "bubbles", "frame_style": "coral",
		"floor_asset": "res://assets/backgrounds/floors/underwater.png",
		"floor_color": Color("102732"), "floor_grid": Color("3b6371"),
		"floor_tint": Color("83a2ad"), "floor_opacity": 0.64},
}


static func valid_skin(identifier: String) -> bool:
	return SKINS.has(identifier)


static func valid_background(identifier: String) -> bool:
	return BACKGROUNDS.has(identifier)


static func skin(identifier: String, base_color: Color = DEFAULT_SNAKE_COLOR) -> Dictionary:
	var result: Dictionary = SKINS.get(identifier, SKINS["classic"]).duplicate()
	var opaque_color := Color(base_color, 1.0)
	for part in ["head", "body", "tail"]:
		result[part] = opaque_color
	return result


static func background(identifier: String) -> Dictionary:
	return BACKGROUNDS.get(identifier, BACKGROUNDS["classic"])
