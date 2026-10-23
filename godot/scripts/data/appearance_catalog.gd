class_name SnakeAppearanceCatalog
extends RefCounted
## Shared procedural palettes. IDs are stable save-file values, labels are presentation only.

const DEFAULT_SNAKE_COLOR := Color("47ca91")
const SKIN_IDS := ["classic", "arctic", "ember", "floral", "scales"]
const BACKGROUND_IDS := ["classic", "starlight", "dusk", "garden", "paper", "lagoon"]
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

const BACKGROUNDS := {
	"classic": {"label": "Klassisch", "background": Color("080f1c"), "board": Color("0e1b2b"),
		"surface": Color("0e1b2b"), "border": Color("294358"), "grid": Color("172a3b"),
		"accent": Color("69cfec"), "detail": Color("295367"), "pattern": "grid"},
	"starlight": {"label": "Sternennacht", "background": Color("080d20"), "board": Color("101831"),
		"surface": Color("101831"), "border": Color("37496c"), "grid": Color("1c2944"),
		"accent": Color("a6b8fa"), "detail": Color("52668e"), "pattern": "stars"},
	"dusk": {"label": "Abendrot", "background": Color("211611"), "board": Color("33241c"),
		"surface": Color("33241c"), "border": Color("7b5c43"), "grid": Color("4d3828"),
		"accent": Color("d8a253"), "detail": Color("79553e"), "pattern": "horizon"},
	"garden": {"label": "Garten", "background": Color("0c1b18"), "board": Color("122b24"),
		"surface": Color("122b24"), "border": Color("47695a"), "grid": Color("244236"),
		"accent": Color("c3dbaf"), "detail": Color("355d43"), "pattern": "meadow"},
	"paper": {"label": "Papier", "background": Color("d8d0bf"), "board": Color("eee8dc"),
		"surface": Color("eee8dc"), "border": Color("aea38e"), "grid": Color("d1c7b4"),
		"accent": Color("796e5b"), "detail": Color("b8ab93"), "pattern": "paper"},
	"lagoon": {"label": "Lagune", "background": Color("08232c"), "board": Color("0f3441"),
		"surface": Color("0f3441"), "border": Color("346c78"), "grid": Color("1d4b59"),
		"accent": Color("93d8d3"), "detail": Color("306672"), "pattern": "water"},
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
