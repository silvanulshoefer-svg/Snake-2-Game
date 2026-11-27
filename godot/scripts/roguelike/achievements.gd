extends RefCounted
## Stable IDs and event conditions for Roguelike achievements.

const CATEGORIES := ["Fortschritt", "Äpfel und Shop", "Fähigkeiten", "Herausforderungen", "Gegner und Bosse", "Geheim"]
# ID, title, description, category index, event, counter, goal, optional run predicates.
const RULES := [
	["first_run", "Erste Schritte", "Spiele deinen ersten Roguelike-Run.", 0, "round_started", "", 1],
	["round_five", "Überlebenskünstler", "Erreiche Runde 5.", 0, "round_started", "run.round", 5],
	["worm", "Maschinenbezwinger", "Besiege den Maschinenwurm in Runde 10.", 0, "boss_defeated", "", 1, {"boss": "machine_worm"}],
	["round_nineteen_death", "So kurz vor dem Ziel", "Verliere einen Run endgültig in Runde 19.", 0, "player_died", "", 1, {"round": 19}],
	["hydra", "Chaosbezwinger", "Besiege die Chaos-Hydra.", 0, "boss_defeated", "", 1, {"boss": "chaos_hydra"}],
	["extreme_win", "Unaufhaltsamer Aufstieg", "Gewinne einen Run auf Extrem.", 0, "run_completed", "", 1, {"won": true, "difficulty": "extreme"}],
	["veteran", "Veteran", "Schliesse insgesamt 25 Roguelike-Runs ab.", 0, "run_completed", "total.runs", 25],
	["apple_collector", "Apfelsammler", "Sammle insgesamt 1’000 echte Äpfel.", 1, "apple_collected", "total.apples", 1000],
	["apple_empire", "Apfelimperium", "Sammle insgesamt 10’000 echte Äpfel.", 1, "apple_collected", "total.apples", 10000],
	["gold_rush", "Goldrausch", "Sammle 10 Goldäpfel in einem Run.", 1, "apple_collected", "run.gold", 10],
	["gold_miner", "Goldgräber", "Sammle insgesamt 100 Goldäpfel.", 1, "apple_collected", "total.gold", 100],
	["shopping", "Shoppingtour", "Kaufe 10 Upgrades in einem Run.", 1, "upgrade_purchased", "run.purchases", 10],
	["rare_snake", "Rare Schlange", "Kaufe 5 seltene oder höherwertige Upgrades in einem Run.", 1, "upgrade_purchased", "run.rare", 5],
	["legendary_find", "Legendärer Fund", "Kaufe ein legendäres Upgrade.", 1, "upgrade_purchased", "", 1, {"rarity": "legendary"}],
	["galactic_power", "Galaktische Macht", "Kaufe ein galaktisches Upgrade.", 1, "upgrade_purchased", "", 1, {"rarity": "galactic"}],
	["ice_cold", "Eiskalt", "Friere insgesamt 50 normale Gegner mit Frostwelle ein.", 2, "enemy_frozen", "total.frozen", 50],
	["shock_therapy", "Schocktherapie", "Betäube 5 normale Gegner in einem Run mit Schockwelle.", 2, "enemy_shocked", "run.shocked", 5],
	["time_master", "Zeitmeister", "Aktiviere Zeitlupe insgesamt 20-mal.", 2, "ability_activated", "total.slow", 20],
	["second_chance", "Zweite Chance", "Verhindere insgesamt 10 tödliche Kollisionen durch Rückspulung.", 2, "hit_received", "total.rewind_saves", 10],
	["underground_king", "Untergrundkönig", "Verwende Graben insgesamt 40-mal.", 2, "ability_activated", "total.burrow", 40],
	["predator_instinct", "Raubtierinstinkt", "Besiege in einem Run 5 normale Gegner mit Raubtier.", 2, "enemy_defeated", "run.predator", 5],
	["ghost_hunter", "Geisterjäger", "Sammle insgesamt 50 Äpfel mit Doppelgängern.", 2, "apple_collected", "total.ghost", 50],
	["fire_and_ice", "Feuer und Eis", "Betäube einen zuvor eingefrorenen Gegner mit Feuerschweif.", 2, "fire_and_ice", "", 1],
	["lucky_knight", "Glücksritter", "Erreiche mit Glück Stufe 3.", 2, "upgrade_purchased", "", 1, {"luck_maxed": true}],
	["fully_equipped", "Voll ausgestattet", "Besitze gleichzeitig 10 verschiedene Fähigkeiten.", 2, "upgrade_purchased", "run.owned", 10],
	["untouchable", "Unberührbar", "Erreiche Runde 20, ohne Wandportal zu verwenden.", 3, "round_started", "run.round", 20, {"portal": 0, "complete_history": true}],
	["purist", "Purist", "Gewinne einen Run, ohne aktive Fähigkeiten zu kaufen.", 3, "run_completed", "", 1, {"won": true, "active_purchases": 0, "complete_history": true}],
	["minimalist", "Minimalist", "Besiege den Maschinenwurm, ohne vorher ein Upgrade zu kaufen.", 3, "boss_defeated", "", 1, {"boss": "machine_worm", "purchases": 0, "complete_history": true}],
	["full_throttle", "Vollgas!", "Sprinte insgesamt 120 Sekunden über mehrere Roguelike-Runs hinweg.", 3, "sprint_time", "total.sprint_ms", 120000],
	["apple_diet", "Apfeldiät", "Gewinne einen Run, ohne einen Apfel einzusammeln.", 3, "run_completed", "", 1, {"won": true, "apples": 0, "complete_history": true}],
	["perfect_run", "Perfekter Durchlauf", "Gewinne auf Extrem, ohne Schutzschild, Phönix oder Rückspulung einzusetzen.", 3, "run_completed", "", 1, {"won": true, "difficulty": "extreme", "protected_uses": 0, "complete_history": true}],
	["event_marathon", "Event-Marathon", "Schaffe in einem einzigen Roguelike-Run 5 freiwillig gespielte Events.", 3, "risk_event_completed", "events_completed", 5],
	["thrill_only", "Nur für den Nervenkitzel", "Schliesse ein freiwilliges Event erfolgreich ab, obwohl keine Belohnung angeboten wurde.", 3, "event_for_thrill", "", 1],
	["exterminator", "Kammerjäger", "Besiege insgesamt 50 normale Gegner.", 4, "enemy_defeated", "total.enemies", 50],
	["mass_destruction", "Massenvernichtung", "Besiege in einem Run 5 normale Gegner.", 4, "enemy_defeated", "run.enemies", 5],
	["hydra_slayer", "Hydra-Schlächter", "Besiege die Chaos-Hydra insgesamt 5-mal.", 4, "boss_defeated", "total.hydras", 5],
	["machine_breaker", "Maschinenbruch", "Besiege den Maschinenwurm auf Extrem.", 4, "boss_defeated", "", 1, {"boss": "machine_worm", "difficulty": "extreme"}],
	["was_that_intentional", "War das Absicht?", "Stirb endgültig innerhalb von 5 Sekunden nach Rundenbeginn.", 5, "player_died", "", 1, {"early_death": true}],
	["close_call", "Das war knapp!", "Überlebe einen tödlichen Treffer mit Schutzschild.", 5, "hit_received", "", 1, {"protection": "shield"}],
	["back_to_future", "Zurück in die Zukunft", "Spule in einem Run insgesamt 20 Felder zurück.", 5, "rewind_moved", "run.rewind_cells", 20],
	["double_chaos", "Doppeltes Chaos", "Habe Doppelgänger und Schlangenkönig gleichzeitig aktiv.", 5, "copies_overlap", "", 1],
	["endless_worm", "Der unendliche Wurm", "Erreiche 40 Schlangensegmente inklusive Kopf.", 5, "length_changed", "run.length", 40],
	["black_magic", "Schwarze Magie", "Vernichte in einem Run 10 normale Gegner mit Schwarzem Loch.", 5, "enemy_defeated", "run.black_hole", 10],
]

signal unlocked(id: String, details: Dictionary)
signal save_requested

const LIFETIME := ["runs", "apples", "gold", "frozen", "slow", "rewind_saves", "burrow", "ghost", "sprint_ms", "enemies", "hydras"]
var progress: Dictionary = {}
var earned: Dictionary = {}
var run: Dictionary = {}
var _watermark: Dictionary = {}
var _run_id: String = ""
var _by_event: Dictionary = {}
var _known_ids: Dictionary = {}
var _store
var _dirty: bool = false
var _notified: Dictionary = {}
var save_error: String = ""
var unlock_all: bool = false


func _init() -> void:
	for rule in RULES:
		_known_ids[rule[0]] = true
		if not _by_event.has(rule[4]): _by_event[rule[4]] = []
		_by_event[rule[4]].append(rule)


func load_profile(store) -> void:
	_store = store
	progress = {}
	earned = {}
	run = {}
	_watermark = {}
	_notified = {}
	_run_id = ""
	_dirty = false
	save_error = ""
	var profile: Dictionary = store.load_achievement_profile()
	if not store.error_message.is_empty():
		_store = null
		save_error = "Achievement-Profil konnte nicht geladen werden."
		return
	progress = profile.get("progress", {})
	earned = profile.get("earned", {})
	earned.erase("speed_is_everything")
	_watermark = profile.get("watermark", {})
	_notified = earned.duplicate()
	if not profile.is_empty(): return
	# Earlier completed runs contribute only the quantities their schema recorded.
	for entry: Dictionary in store.run_statistics_history():
		_add(progress, "runs")
		_add(progress, "apples", int(entry.get("normal_apples", 0)) + int(entry.get("gold_apples", 0)))
		_add(progress, "gold", int(entry.get("gold_apples", 0)))
		_add(progress, "enemies", int(entry.get("enemies", 0)))
		_add(progress, "slow", int(entry.get("abilities", {}).get("time_slow", 0)))
		_add(progress, "burrow", int(entry.get("abilities", {}).get("burrow", 0)))
		if bool(entry.get("won", false)): _add(progress, "hydras")
		if unlock_all: continue
		if int(entry.get("round", 0)) >= 5: earned["round_five"] = ""
		if int(entry.get("bosses", 0)) >= (2 if bool(entry.get("won", false)) else 1):
			earned["worm"] = ""
			if entry.get("difficulty") == "extreme": earned["machine_breaker"] = ""
		if bool(entry.get("won", false)):
			earned["hydra"] = ""
			if entry.get("difficulty") == "extreme": earned["extreme_win"] = ""
		if int(entry.get("gold_apples", 0)) >= 10: earned["gold_rush"] = ""
		if int(entry.get("enemies", 0)) >= 5: earned["mass_destruction"] = ""
		if entry.get("round") == 19 and not str(entry.get("cause", "")).is_empty(): earned["round_nineteen_death"] = ""
		earned["first_run"] = ""
	if not unlock_all:
		for rule in RULES:
			if str(rule[5]).begins_with("total.") and _value(rule) >= int(rule[6]): earned[rule[0]] = ""
	_notified = earned.duplicate()
	_dirty = true
	flush()


func begin(id: String, difficulty: String, saved: Dictionary = {}, complete_history: bool = true) -> void:
	_run_id = id
	run = saved.duplicate(true)
	run["difficulty"] = difficulty
	run["complete_history"] = bool(run.get("complete_history", complete_history))
	if _watermark.get("id") != id or not _watermark.get("counters") is Dictionary:
		_watermark = {"id": id, "counters": {}}


func _add(target: Dictionary, key: String, amount: int = 1) -> void:
	if amount > 0: target[key] = int(target.get(key, 0)) + amount


func _count(key: String, amount: int = 1) -> void:
	_add(run, key, amount)
	if key not in LIFETIME: return
	var water: Dictionary = _watermark.counters
	var value := int(run.get(key, 0))
	var previous := int(water.get(key, 0))
	if value <= previous: return
	_add(progress, key, value - previous)
	water[key] = value
	_dirty = true


func observe(event: StringName, details: Dictionary) -> void:
	if _run_id.is_empty(): return
	match event:
		&"risk_event_completed": _count("events_completed")
		&"round_started":
			run.round = int(details.round)
		&"apple_collected":
			_count("apples")
			if details.value == 5: _count("gold")
			if details.get("ghost", false): _count("ghost")
		&"enemy_defeated":
			_count("enemies")
			var source := str(details.get("source", ""))
			if source in ["predator", "black_hole"]: _count(source)
		&"boss_defeated":
			run["boss"] = details.id
			if details.id == "chaos_hydra": _count("hydras")
		&"ability_activated":
			match str(details.id):
				"time_slow": _count("slow")
				"burrow": _count("burrow")
				"wall_portal": _count("portal")
				"shield", "phoenix", "rewind": _count("protected_uses")
		&"upgrade_purchased":
			_count("purchases")
			if details.rarity != "common": _count("rare")
			if details.active: _count("active_purchases")
			run["owned"] = details.owned
		&"enemy_frozen": _count("frozen")
		&"enemy_shocked": _count("shocked")
		&"hit_received":
			if details.get("protection") == "rewind": _count("rewind_saves")
		&"rewind_moved": _count("rewind_cells", int(details.cells))
		&"length_changed": run["length"] = int(details.length)
		&"sprint_time":
			var seconds: float = float(run.get("sprint_seconds", 0.0)) + float(details.seconds)
			run["sprint_seconds"] = seconds
			_count("sprint_ms", floori(seconds * 1000.0 + 0.000001) - int(run.get("sprint_ms", 0)))
		&"player_died":
			run["early_death"] = float(details.get("round_seconds", INF)) <= 5.0
			run.erase("events_completed")
		&"run_completed":
			run["won"] = details.won
			_count("runs")
	var newly_unlocked := false
	for rule in _by_event.get(String(event), []):
		if is_unlocked(rule[0]) or _value(rule) < int(rule[6]): continue
		var requirements: Dictionary = rule[7] if rule.size() > 7 else {}
		var eligible: bool = true
		for key in requirements:
			var expected: Variant = requirements[key]
			var actual: Variant = details.get(key, run.get(key, 0 if expected is int else null))
			var matches: bool = (actual is int or actual is float) and float(actual) == float(expected) if expected is int else is_same(actual, expected)
			if not matches:
				eligible = false
				break
		if eligible:
			earned[rule[0]] = Time.get_datetime_string_from_system(true)
			_dirty = true
			newly_unlocked = true
	if newly_unlocked: flush()
	if _dirty: save_requested.emit()


func flush() -> void:
	if not _dirty or _store == null: return
	if not _store.save_achievement_profile({"progress": progress, "earned": earned, "watermark": _watermark}):
		save_error = "Achievement-Fortschritt konnte nicht gespeichert werden."
		return
	_dirty = false
	save_error = ""
	for rule in RULES:
		var id: String = rule[0]
		if earned.has(id) and not _notified.has(id):
			_notified[id] = true
			unlocked.emit(id, _entry(rule))


func is_unlocked(id: String) -> bool:
	return _known_ids.has(id) if unlock_all else earned.has(id)


func _value(rule: Array, current_run: Variant = null) -> int:
	var counter: String = rule[5]
	if counter.is_empty(): return 1
	var source: Dictionary = progress if counter.begins_with("total.") else (run if current_run == null else current_run)
	return int(source.get(counter.get_slice(".", 1), 0))


func _entry(rule: Array, current_run: Variant = null) -> Dictionary:
	var open := is_unlocked(rule[0])
	var hidden: bool = int(rule[3]) == 5 and not open
	var target := int(rule[6])
	var progress_value := target if open else (0 if str(rule[5]).is_empty() else mini(target, _value(rule, current_run)))
	var divisor := 1000 if rule[0] == "full_throttle" else 1
	return {"id": rule[0], "name": "???" if hidden else rule[1],
		"description": "???" if hidden else rule[2], "category": CATEGORIES[rule[3]],
		"secret": int(rule[3]) == 5, "hidden": hidden, "unlocked": open,
		"goal": 0 if hidden else target / float(divisor), "progress": 0 if hidden else progress_value / float(divisor),
		"unit": " s" if divisor == 1000 else "",
		"date": earned.get(rule[0], "")}


func entries(current_run: Variant = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for rule in RULES: result.append(_entry(rule, current_run))
	return result
