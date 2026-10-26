class_name SnakeEnemyAppearanceCatalog
extends RefCounted
## Cosmetic metadata only: every world uses the same enemy mechanics/cell.

const ENEMY_IDS := ["mine", "beetle", "chaser", "bomb", "thief"]
const BACKGROUND_IDS := ["classic", "garden", "starlight", "paper", "dusk", "lagoon"]
const ENEMY_LABELS := {
	"mine": "Stachelmine", "beetle": "Wanderkäfer", "chaser": "Verfolger",
	"bomb": "Zeitbombe", "thief": "Apfeldieb",
}
const WORLDS := {
	"classic": {"label": "Cyber Neon", "body": Color("3ca9be"),
		"shade": Color("20506b"), "accent": Color("85f4ed"), "detail": Color("ed87d2"),
		"motif": "circuit"},
	"garden": {"label": "Dschungel", "body": Color("9abb51"),
		"shade": Color("41674a"), "accent": Color("e4ee9d"), "detail": Color("e6a4ca"),
		"motif": "leaf"},
	"starlight": {"label": "Weltraum", "body": Color("9c83d3"),
		"shade": Color("49436b"), "accent": Color("e3d1ff"), "detail": Color("7ce0f4"),
		"motif": "orbital"},
	"paper": {"label": "Retro Pixel", "body": Color("d7b85b"),
		"shade": Color("77613e"), "accent": Color("fff1b0"), "detail": Color("79d5b4"),
		"motif": "pixel"},
	"dusk": {"label": "Vulkan", "body": Color("b66a50"),
		"shade": Color("4e3941"), "accent": Color("ffc17d"), "detail": Color("ff8c4f"),
		"motif": "magma"},
	"lagoon": {"label": "Unterwasser", "body": Color("5bb8ce"),
		"shade": Color("35527c"), "accent": Color("c2f0ef"), "detail": Color("eca2d9"),
		"motif": "marine"},
}
const VARIANTS := {
	"mine": {
		"classic": {"design": "electro_mine", "label": "Elektronische Mine"},
		"garden": {"design": "thorn_flower", "label": "Stachelblüte"},
		"starlight": {"design": "orbital_mine", "label": "Weltraummine"},
		"paper": {"design": "pixel_mine", "label": "Pixel-Mine"},
		"dusk": {"design": "lava_rock", "label": "Stacheliger Lavastein"},
		"lagoon": {"design": "sea_urchin", "label": "Seeigel"},
	},
	"beetle": {
		"classic": {"design": "crawler_bot", "label": "Laufroboter"},
		"garden": {"design": "leaf_beetle", "label": "Blattkäfer"},
		"starlight": {"design": "scout_saucer", "label": "Kleiner Weltraumdroide"},
		"paper": {"design": "pixel_beetle", "label": "Pixel-Käfer"},
		"dusk": {"design": "lava_beetle", "label": "Lavakäfer"},
		"lagoon": {"design": "crab", "label": "Krabbe"},
	},
	"chaser": {
		"classic": {"design": "security_drone", "label": "Sicherheitsdrohne"},
		"garden": {"design": "jaguar", "label": "Dschungel-Raubtier"},
		"starlight": {"design": "tentacle_alien", "label": "Tentakel-Alien"},
		"paper": {"design": "pixel_monster", "label": "Pixel-Monster"},
		"dusk": {"design": "fire_spirit", "label": "Feuergeist"},
		"lagoon": {"design": "predator_fish", "label": "Raubfisch"},
	},
	"bomb": {
		"classic": {"design": "energy_bomb", "label": "Energiebombe"},
		"garden": {"design": "seed_bomb", "label": "Explosive Samenkapsel"},
		"starlight": {"design": "plasma_charge", "label": "Plasmaladung"},
		"paper": {"design": "pixel_bomb", "label": "Pixel-Bombe"},
		"dusk": {"design": "volcano", "label": "Vulkanausbruch"},
		"lagoon": {"design": "naval_mine", "label": "Unterwassermine"},
	},
	"thief": {
		"classic": {"design": "collector_bot", "label": "Sammelroboter"},
		"garden": {"design": "monkey", "label": "Apfelaffe"},
		"starlight": {"design": "collector_alien", "label": "Sammler-Alien"},
		"paper": {"design": "pixel_thief", "label": "Pixel-Dieb"},
		"dusk": {"design": "fire_imp", "label": "Feuerkobold"},
		"lagoon": {"design": "collector_fish", "label": "Apfelfisch"},
	},
}


static func appearance(enemy_id: String, background_id: String) -> Dictionary:
	var world_id: String = background_id if WORLDS.has(background_id) else "classic"
	var result: Dictionary = WORLDS[world_id].duplicate(true)
	var options: Dictionary = VARIANTS.get(enemy_id, {})
	var variant: Dictionary = options.get(world_id, {})
	# An as-yet unknown enemy still receives the selected world's motif/palette.
	# Adding its own six silhouettes later only requires extending VARIANTS.
	result.merge(variant, true)
	result["background_id"] = world_id
	result["enemy_id"] = enemy_id
	result["enemy_label"] = ENEMY_LABELS.get(enemy_id, "Gegner")
	result["label"] = variant.get("label", result["enemy_label"])
	result["design"] = variant.get("design", "themed_core")
	result["outline"] = Color("101923")
	result["rim"] = Color("f0ece3")
	return result
