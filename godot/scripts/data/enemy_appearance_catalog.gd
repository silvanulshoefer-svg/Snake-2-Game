class_name SnakeEnemyAppearanceCatalog
extends RefCounted
## Cosmetic metadata only: every world shares each type's actual cell footprint.

const ENEMY_IDS := ["mine", "beetle", "chaser", "bomb", "thief",
	"frost", "laser", "teleport", "spider", "poison",
	"electric_beetle", "projectile_hunter", "rammer", "shadow_snake", "illusionist",
	"arsonist", "gravity_core", "summoner"]
## Bosses remain separate from the eighteen normal round opponents.
const BOSS_IDS := ["machine_worm", "chaos_hydra"]
const BACKGROUND_IDS := ["classic", "garden", "starlight", "paper", "dusk", "lagoon"]
const ENEMY_LABELS := {
	"mine": "Stachelmine", "beetle": "Wanderkäfer", "chaser": "Verfolger",
	"bomb": "Zeitbombe", "thief": "Apfeldieb",
	"frost": "Frostgeist", "laser": "Laserwächter", "teleport": "Teleportgeist",
	"spider": "Netzspinne", "poison": "Giftpilz",
	"electric_beetle": "Elektrokäfer", "projectile_hunter": "Projektiljäger",
	"rammer": "Rammbock", "shadow_snake": "Schatten-Schlange", "illusionist": "Illusionist",
	"arsonist": "Brandstifter", "gravity_core": "Gravitationskern", "summoner": "Beschwörer",
	"machine_worm": "Maschinenwurm",
	"chaos_hydra": "Chaos-Hydra",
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
	"chaos_hydra": {
		"classic": {"design": "cyber_trinity_dragon", "label": "Neon-Dreifaltigkeitsdrache"},
		"garden": {"design": "ancient_jungle_hydra", "label": "Uralte Dschungelhydra"},
		"starlight": {"design": "cosmic_crown_hydra", "label": "Kosmische Kronenhydra"},
		"paper": {"design": "pixel_overlord_hydra", "label": "Pixel-Endboss-Hydra"},
		"dusk": {"design": "obsidian_demon_hydra", "label": "Obsidian-Lavahydra"},
		"lagoon": {"design": "abyssal_tentacle_hydra", "label": "Biolumineszente Tiefseehydra"},
	},
	"machine_worm": {
		"classic": {"design": "titan_robot_worm", "label": "Neon-Titanenwurm"},
		"garden": {"design": "armored_centipede", "label": "Gepanzerter Riesentausendfüssler"},
		"starlight": {"design": "alien_engine_worm", "label": "Mechanischer Weltraumwurm"},
		"paper": {"design": "pixel_mech_worm", "label": "Pixel-Mech-Wurm"},
		"dusk": {"design": "molten_plate_worm", "label": "Glühender Panzer-Lavawurm"},
		"lagoon": {"design": "abyssal_mech_eel", "label": "Mechanischer Tiefsee-Aal"},
	},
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
	"frost": {
		"classic": {"design": "ice_drone", "label": "Eis-Drohne"},
		"garden": {"design": "frost_wisp", "label": "Frostwesen"},
		"starlight": {"design": "cosmic_ice", "label": "Kosmischer Eisgeist"},
		"paper": {"design": "pixel_ice", "label": "Pixel-Eisgeist"},
		"dusk": {"design": "ash_wisp", "label": "Aschegeist"},
		"lagoon": {"design": "cold_jelly", "label": "Kältequalle"},
	},
	"laser": {
		"classic": {"design": "laser_turret", "label": "Laserturm"},
		"garden": {"design": "plant_cannon", "label": "Pflanzenkanone"},
		"starlight": {"design": "orbital_cannon", "label": "Weltraumgeschütz"},
		"paper": {"design": "pixel_turret", "label": "Pixel-Turm"},
		"dusk": {"design": "lava_cannon", "label": "Lavakanone"},
		"lagoon": {"design": "water_cannon", "label": "Wasserstrahl-Geschütz"},
	},
	"teleport": {
		"classic": {"design": "hologram", "label": "Hologramm"},
		"garden": {"design": "forest_wisp", "label": "Waldgeist"},
		"starlight": {"design": "phase_alien", "label": "Phasen-Alien"},
		"paper": {"design": "pixel_phantom", "label": "Pixel-Phantom"},
		"dusk": {"design": "phase_flame", "label": "Teleport-Feuergeist"},
		"lagoon": {"design": "abyss_wisp", "label": "Leuchtendes Tiefseewesen"},
	},
	"spider": {
		"classic": {"design": "robot_spider", "label": "Roboterspinne"},
		"garden": {"design": "jungle_spider", "label": "Dschungelspinne"},
		"starlight": {"design": "orbital_spider", "label": "Weltraumspinne"},
		"paper": {"design": "pixel_spider", "label": "Pixel-Spinne"},
		"dusk": {"design": "lava_spider", "label": "Lavaspinne"},
		"lagoon": {"design": "web_crab", "label": "Netzkrabbe"},
	},
	"poison": {
		"classic": {"design": "chemical_reactor", "label": "Chemie-Reaktor"},
		"garden": {"design": "poison_mushroom", "label": "Giftpilz"},
		"starlight": {"design": "gas_entity", "label": "Gasnebelwesen"},
		"paper": {"design": "pixel_mushroom", "label": "Pixel-Pilz"},
		"dusk": {"design": "sulfur_vent", "label": "Schwefelquelle"},
		"lagoon": {"design": "toxic_anemone", "label": "Giftige Seeanemone"},
	},
	"electric_beetle": {
		"classic": {"design": "coil_scarab", "label": "Spulen-Roboterkäfer"},
		"garden": {"design": "storm_firefly", "label": "Blitz-Leuchtkäfer"},
		"starlight": {"design": "ion_drone", "label": "Ionen-Drohne"},
		"paper": {"design": "pixel_sparkbug", "label": "Pixel-Blitzkäfer"},
		"dusk": {"design": "voltaic_scarab", "label": "Glühender Lavakäfer"},
		"lagoon": {"design": "electric_eel", "label": "Zitteraal"},
	},
	"projectile_hunter": {
		"classic": {"design": "mobile_gunbot", "label": "Mobiles Robotergeschütz"},
		"garden": {"design": "seed_stalker", "label": "Samen-Jäger"},
		"starlight": {"design": "plasma_sentry", "label": "Plasma-Drohne"},
		"paper": {"design": "pixel_gunner", "label": "Pixel-Kanone"},
		"dusk": {"design": "fire_spitter", "label": "Feuerwerfer"},
		"lagoon": {"design": "spiny_puffer", "label": "Kugelfisch"},
	},
	"rammer": {
		"classic": {"design": "siege_robot", "label": "Sturm-Kampfroboter"},
		"garden": {"design": "jungle_rhino", "label": "Nashorn"},
		"starlight": {"design": "asteroid_beast", "label": "Asteroidenwesen"},
		"paper": {"design": "pixel_golem", "label": "Pixel-Golem"},
		"dusk": {"design": "magma_golem", "label": "Lavagolem"},
		"lagoon": {"design": "armored_crab", "label": "Panzerkrabbe"},
	},
	"shadow_snake": {
		"classic": {"design": "cyber_serpent", "label": "Cyber-Schlange"},
		"garden": {"design": "jungle_serpent", "label": "Riesenschlange"},
		"starlight": {"design": "alien_worm", "label": "Alien-Wurm"},
		"paper": {"design": "pixel_serpent", "label": "Pixel-Schlange"},
		"dusk": {"design": "lava_worm", "label": "Lavawurm"},
		"lagoon": {"design": "sea_serpent", "label": "Seeschlange"},
	},
	"arsonist": {
		"classic": {"design": "flame_robot", "label": "Flammenroboter"},
		"garden": {"design": "fire_beetle", "label": "Feuerkäfer"},
		"starlight": {"design": "plasma_entity", "label": "Plasmawesen"},
		"paper": {"design": "pixel_fire_wisp", "label": "Pixel-Feuergeist"},
		"dusk": {"design": "ember_golem", "label": "Lavagolem"},
		"lagoon": {"design": "thermal_angler", "label": "Heisse Tiefseekreatur"},
	},
	"gravity_core": {
		"classic": {"design": "gravity_reactor", "label": "Energiekern"},
		"garden": {"design": "runic_monolith", "label": "Mystischer Stein"},
		"starlight": {"design": "black_hole", "label": "Schwarzes Loch"},
		"paper": {"design": "pixel_energy_sphere", "label": "Pixel-Energiekugel"},
		"dusk": {"design": "magma_heart", "label": "Magmakern"},
		"lagoon": {"design": "abyss_vortex", "label": "Strudel"},
	},
	"summoner": {
		"classic": {"design": "drone_commander", "label": "Drohnen-Kommandant"},
		"garden": {"design": "jungle_shaman", "label": "Schamanenwesen"},
		"starlight": {"design": "alien_commander", "label": "Alien-Kommandant"},
		"paper": {"design": "pixel_necromancer", "label": "Pixel-Nekromant"},
		"dusk": {"design": "infernal_caller", "label": "Feuerdämon"},
		"lagoon": {"design": "abyss_summoner", "label": "Tiefsee-Beschwörer"},
	},
	"illusionist": {
		"classic": {"design": "holo_trickster", "label": "Hologramm-Illusionist"},
		"garden": {"design": "woodland_spirit", "label": "Waldgeist"},
		"starlight": {"design": "cosmic_mage", "label": "Kosmischer Magier"},
		"paper": {"design": "pixel_wizard", "label": "Pixel-Zauberer"},
		"dusk": {"design": "fire_demon", "label": "Feuerdämon"},
		"lagoon": {"design": "deepsea_ghost", "label": "Tiefseegeist"},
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
