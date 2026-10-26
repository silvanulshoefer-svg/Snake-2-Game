class_name SnakeAppearanceCatalog
extends RefCounted
## Stable cosmetic IDs; themed floors remain independent from the real grid.

const DEFAULT_SNAKE_COLOR := Color("47ca91")
const LEGACY_SKIN_IDS := ["classic", "arctic", "ember", "floral", "scales"]
const THEMED_SKIN_IDS := ["cyber", "jungle", "galaxy", "retro", "lava", "coral"]
const SKIN_IDS := LEGACY_SKIN_IDS + THEMED_SKIN_IDS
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
	"cyber": {"label": "Cyber", "category": "Cyber Neon", "themed": true,
		"head": Color("258ca8"), "body": Color("23768c"), "tail": Color("16566b"),
		"outline": Color("071820"), "rim": Color("8df5fa"), "highlight": Color("9efaff"),
		"accent": Color("47e1f4"), "secondary": Color("ea69cc"), "shadow": Color("164252"),
		"eye": Color("f2fcff"), "pupil": Color("112035"), "pattern": "cyber",
		"head_design": "circuit_visor", "body_design": "rounded_armour", "tail_design": "circuit_tip",
		"effect": "energy", "motif_spacing": 24.0, "preview": "procedural"},
	"jungle": {"label": "Wald", "category": "Dschungel", "themed": true,
		"head": Color("acd64d"), "body": Color("7eb340"), "tail": Color("5e9235"),
		"outline": Color("15291e"), "rim": Color("e2ef91"), "highlight": Color("e8f69f"),
		"accent": Color("cfe05c"), "secondary": Color("326d3c"), "shadow": Color("3e752e"),
		"eye": Color("fff5c8"), "pupil": Color("1b3020"), "pattern": "jungle",
		"head_design": "leaf_crown", "body_design": "overlapping_leaves", "tail_design": "leaf_tip",
		"effect": "leaf_sheen", "motif_spacing": 22.0, "preview": "procedural"},
	"galaxy": {"label": "Galaxie", "category": "Weltraum", "themed": true,
		"head": Color("7961c9"), "body": Color("5443a1"), "tail": Color("343b80"),
		"outline": Color("11162d"), "rim": Color("cdc4ff"), "highlight": Color("f5d7ff"),
		"accent": Color("d9b1ff"), "secondary": Color("6d9fe8"), "shadow": Color("31275e"),
		"eye": Color("f7ecff"), "pupil": Color("211c40"), "pattern": "galaxy",
		"head_design": "celestial_crown", "body_design": "nebula_stars", "tail_design": "comet_tip",
		"effect": "twinkle", "motif_spacing": 28.0, "preview": "procedural"},
	"retro": {"label": "Pixel", "category": "Retro Pixel", "themed": true,
		"head": Color("b4e451"), "body": Color("82c641"), "tail": Color("4c9d3e"),
		"outline": Color("162d25"), "rim": Color("e1f69b"), "highlight": Color("d8f488"),
		"accent": Color("bce66a"), "secondary": Color("38694a"), "shadow": Color("45853d"),
		"eye": Color("fff6cf"), "pupil": Color("16332c"), "pattern": "retro",
		"head_design": "pixel_face", "body_design": "stepped_pixels", "tail_design": "pixel_tip",
		"effect": "pixel_sheen", "motif_spacing": 16.0, "preview": "procedural"},
	"lava": {"label": "Lava", "category": "Vulkan", "themed": true,
		"head": Color("8a493a"), "body": Color("514747"), "tail": Color("3b393f"),
		"outline": Color("1c1721"), "rim": Color("ffd3a0"), "highlight": Color("fff0a8"),
		"accent": Color("ffad47"), "secondary": Color("f85c30"), "shadow": Color("302e38"),
		"eye": Color("ffe7b7"), "pupil": Color("271b25"), "pattern": "lava",
		"head_design": "basalt_mask", "body_design": "basalt_fissures", "tail_design": "ember_tip",
		"effect": "heat_pulse", "motif_spacing": 24.0, "preview": "procedural"},
	"coral": {"label": "Korallen", "category": "Unterwasser", "themed": true,
		"head": Color("69d5dd"), "body": Color("43adc4"), "tail": Color("318aaf"),
		"outline": Color("122b44"), "rim": Color("bff4ed"), "highlight": Color("e1fff6"),
		"accent": Color("a5f2e5"), "secondary": Color("aa91d9"), "shadow": Color("286183"),
		"eye": Color("f2fff7"), "pupil": Color("19334e"), "pattern": "coral",
		"head_design": "pearl_fins", "body_design": "ocean_scales", "tail_design": "fin_tip",
		"effect": "iridescence", "motif_spacing": 22.0, "preview": "procedural"},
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
	if not bool(result.get("themed", false)):
		for part in ["head", "body", "tail"]:
			result[part] = opaque_color
	return result


static func background(identifier: String) -> Dictionary:
	return BACKGROUNDS.get(identifier, BACKGROUNDS["classic"])
