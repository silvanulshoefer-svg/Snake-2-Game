extends RefCounted
## Immutable character definitions. Preview appearance is independent of player skins.

const DEFAULT := "classic"
const EVENT_MAGNET := "Ereignismagnet"
const DEFINITIONS := {
	"classic": {"name": "Die Klassische", "text": "Das vertraute Snake-Gameplay ohne Boni oder Nachteile.", "color": Color("47ca91")},
	"berserker": {"name": "Berserker", "achievement": "exterminator", "text": "+20 % Tempo. Raubtier wirkt 50 % länger und hat im eigenen Seltenheitspool doppeltes Gewicht. Kein Schutzschild im Shop.", "color": Color("fb566a"),
		"speed": 1.20, "predator_duration": 1.5, "weights": {"predator": 2}, "blocked": ["shield"]},
	"lucky": {"name": "Glückspilz", "achievement": "gold_miner", "text": "+5 Prozentpunkte Goldapfelchance. Jede Shop-Neuladung kostet 2 Äpfel zusätzlich.", "color": Color("a1de54"),
		"gold": 0.05, "reroll_extra": 2},
	"phantom": {"name": "Phantom", "achievement": "back_to_future", "text": "Startet mit Rückspulung I und 3 zusätzlichen Segmenten. Begrenztes Wandportal hat eine zusätzliche Ladung.", "color": Color("b588fa"),
		"start": {"rewind": 1}, "portal_extra": 1, "length_delta": 3},
	"technician": {"name": "Techniker", "achievement": "fully_equipped", "text": "Aktive Fähigkeiten haben 20 % kürzere Cooldowns und kosten im Shop 20 % mehr.", "color": Color("77e2ed"),
		"cooldown": 0.8, "active_price_percent": 120},
	"frost": {"name": "Frostschlange", "achievement": "ice_cold", "text": "Startet mit Frostwelle I. Sie friert auf jeder Stufe 1 Sekunde länger ein. Kein Feuerschweif im Shop.", "color": Color("91cfff"),
		"start": {"frost_wave": 1}, "frost_extra": 1.0, "blocked": ["fire_tail"]},
	"lava": {"name": "Lavabestie", "achievement": "fire_and_ice", "text": "Startet mit Feuerschweif I. Flammen bleiben 50 % länger liegen. Keine Frostwelle im Shop.", "color": Color("ff8445"),
		"start": {"fire_tail": 1}, "flame_duration": 1.5, "blocked": ["frost_wave"]},
	"cosmic": {"name": "Kosmische Schlange", "achievement": "galactic_power", "text": "Startet mit Apfelmagnet II. Auf jeder Stufe +1 Feld Magnetradius.", "color": Color("d77cfa"),
		"start": {"apple_magnet": 2}, "magnet_extra": 1.0},
	"shadow": {"name": "Schattenjäger", "achievement": "untouchable", "text": "Startet mit Graben I. +1 Nutzung pro Runde und +25 % Feldreichweite, auf ganze Felder gerundet. Stufe IV bleibt bei 5 Sekunden. Kein Wandportal im Shop.", "color": Color("8499f0"),
		"start": {"burrow": 1}, "burrow_extra": 1, "burrow_distance": 1.25, "blocked": ["wall_portal"]},
	"king": {"name": "Schlangenkönig", "achievement": "hydra", "text": "Startet mit Schlangenkönig I. Goldene Ablenkschlangen halten 50 % länger. Kein Doppelgänger im Shop.", "color": Color("ffc665"),
		"start": {"snake_king": 1}, "decoy_duration": 1.5, "blocked": ["doppelganger"]},
	"tiny": {"name": "Winzling", "achievement": "minimalist", "text": "Startet nur mit dem Kopf. +15 % Tempo. Echte Äpfel, die Wachstum auslösen, geben zwei Segmente.", "color": Color("92ef9c"),
		"length_delta": -2, "speed": 1.15, "growth": 2},
	"undead": {"name": "Untote Schlange", "achievement": "close_call", "text": "Startet mit Phönix I. −10 % Tempo. Kein Schutzschild im Shop.", "color": Color("bbce78"),
		"start": {"phoenix": 1}, "speed": 0.9, "blocked": ["shield"]},
	"legend": {"name": "Die Legende", "achievement": "perfect_run", "text": "Startet mit Schutzschild III, Phönix III, Rückspulung III und Wandportal I. +15 % Tempo, 10 % kürzere aktive Cooldowns und +3 Prozentpunkte Goldapfelchance.", "color": Color("ffe183"),
		"start": {"shield": 3, "phoenix": 3, "rewind": 3, "wall_portal": 1}, "speed": 1.15, "cooldown": 0.9, "gold": 0.03},
	"lightning": {"name": "Blitzschlange", "achievement": "full_throttle", "text": "Startet mit Sprint Stufe 1 und bewegt sich dauerhaft 10 % schneller. Nur die Blitzschlange kann Sprint auf Stufe 4 verbessern. Auf Stufe 4 hat Sprint unbegrenzte Ausdauer.", "color": Color("e5ee66"),
		"start": {"sprint": 1}, "sprint_max": 4, "speed": 1.10},
	EVENT_MAGNET: {"name": "Ereignismagnet", "achievement": "event_marathon", "text": "Erhöht die Chance auf freiwillige Events im Roguelike von 20 % auf 34,56 %.", "color": Color("ee89d8"), "event_chance": 0.3456},
}


static func valid(id: Variant) -> bool:
	return id is String and DEFINITIONS.has(id)


static func get_character(id: String) -> Dictionary:
	return DEFINITIONS.get(id, DEFINITIONS[DEFAULT])


static func available(id: String, achievements) -> bool:
	if not valid(id): return false
	var achievement: String = get_character(id).get("achievement", "")
	return achievement.is_empty() or achievements.is_unlocked(achievement)


static func active_ability(id: String, definition) -> bool:
	# Shift and held Sprint have independent input bindings.
	return definition.activation_key > 0 or id in ["burrow", "sprint"]
