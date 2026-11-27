extends RefCounted
## Run-owned offers and rewards. Spatial effects belong to the active round.

const EVENTS := {
	"speed": ["Geschwindigkeitschaos", "Dein Tempo ändert sich alle 2–4 Sekunden.", "sprint", Color("ffbb63")],
	"ice": ["Eissturm", "Richtungswechsel kommen 0,15 Sekunden später an.", "frost_wave", Color("a5eeff")],
	"holes": ["Zerfallende Plattformen", "Verlassene Felder brechen auf, sobald dein Schwanz vorbei ist.", "burrow", Color("edbb87")],
	"inverted": ["Verkehrte Welt", "Links wird rechts, oben wird unten! Überlebe eine Runde mit invertierter Steuerung.", "rewind", Color("ca8dff")],
	"psyche": ["Psychedelisches Chaos", "Regenbogenwellen und Muster verändern das Spielfeldbild.", "cosmic_suction", Color("f1a4ff")],
	"lava": ["Vulkanausbruch", "Eine Lavafront teilt das Feld nach 4 Sekunden in kurzen Runden, sonst nach 10. Auch dein Schwanz ist gefährdet.", "fire_tail", Color("ff9564")],
}
const REWARDS := ["+20 Äpfel", "Gratisangebot im Shop", "Vorhandene Fähigkeit +1 Stufe",
	"Zufällige Fähigkeit", "Ein Phönix-Schutz für zwei Runden", "Keine Belohnung"]
const NONE := 5
const BOSS_EVENTS := ["speed", "ice", "psyche", "inverted"]
const EXTREME_SPEEDS := [0.60, 0.75, 1.30, 1.55]
var extreme_speed := false
var accelerating := false
const SPEEDS := [0.75, 0.85, 1.15, 1.30]

const Checkpoint = preload("res://scripts/data/run_checkpoint_store.gd")
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")

var rng := RandomNumberGenerator.new()
var planned_round := 0
var offers: Array[Dictionary] = []
var choice := -2 # -2 awaits a decision, -1 skips
var presented := false
var reward_notice := ""
var phoenix_until := 0
var event_id := ""
var age := 0.0
var speed := 1.0
var speed_at := 0.0
var speed_changed_at := 0.0
var selected_reward := -1
var warning_bonus := 0.0
var cracking: Dictionary = {}
var holes: Dictionary = {}
var rebuilt: Dictionary = {}
var lava: Dictionary = {}
var fault: Array[Vector2i] = []
var lava_start := 10.0
var next_lava := 10.0
var horizontal := false
var split := 0


func reset() -> void:
	planned_round = 0
	offers.clear()
	choice = -2
	presented = false
	reward_notice = ""
	phoenix_until = 0
	clear_active()


func prepare(number: int, chance: float = 0.20) -> void:
	if number == planned_round: return
	planned_round = number
	offers.clear()
	choice = -2
	presented = false
	if number <= 1 or rng.randf() >= chance: return
	var ids: Array = BOSS_EVENTS.duplicate() if Schedule.is_boss_round(number) else EVENTS.keys()
	for index in range(2):
		var chosen: String = ids.pop_at(rng.randi_range(0, ids.size() - 1))
		offers.append({"id": chosen, "reward": rng.randi_range(0, REWARDS.size() - 1)})


func start(id: String, reward: int, rules, interval: float = 0.12, extreme: bool = false, round_seconds: float = INF) -> void:
	clear_active()
	event_id = id
	extreme_speed = extreme
	selected_reward = reward
	if id == "speed": _change_speed()
	if id != "lava": return
	lava_start = 4.0 if round_seconds <= 20.0 else 10.0
	next_lava = lava_start
	var best_score := -INF
	var occupied := {}
	var length: int = rules.snake.cells.size()
	for index in range(length):
		occupied[rules.snake.cells[index]] = (length - index) * interval
	for across_rows in [false, true]:
		var across: int = rules.board.rows if across_rows else rules.board.columns
		var along: int = rules.board.columns if across_rows else rules.board.rows
		var delay := _lava_step_delay(along, length, interval)
		for offset in range(-2, 3):
			var axis := clampi(floori(across * 0.5) + offset, 1, across - 2)
			for reverse in [false, true]:
				var path: Array[Vector2i] = []
				var clearance := INF
				for index in range(along):
					var coordinate := along - 1 - index if reverse else index
					var tile := Vector2i(coordinate, axis) if across_rows else Vector2i(axis, coordinate)
					path.append(tile)
					if occupied.has(tile):
						clearance = minf(clearance, lava_start + delay * index - float(occupied[tile]))
				# Prefer routes the current body can clear before the front arrives.
				# Randomize among safe choices and keep the best fallback on a crowded board.
				var score := minf(clearance, 2.0) + rng.randf() * 0.5
				if score <= best_score: continue
				best_score = score
				horizontal = across_rows
				split = axis
				fault = path


func clear_active() -> void:
	event_id = ""
	selected_reward = -1
	age = 0.0
	speed = 1.0
	speed_at = 0.0
	cracking.clear()
	holes.clear()
	rebuilt.clear()
	lava.clear()
	fault.clear()
	lava_start = 10.0
	next_lava = lava_start


func _change_speed() -> void:
	var possibilities := (EXTREME_SPEEDS if extreme_speed else SPEEDS).duplicate()
	var previous := speed
	possibilities.erase(speed)
	speed = possibilities[rng.randi_range(0, possibilities.size() - 1)]
	accelerating = speed > previous
	speed_changed_at = age
	speed_at = age + rng.randf_range(2.0, 4.0)


func boundary() -> float:
	if event_id == "speed": return maxf(0.000001, speed_at - age)
	if event_id == "lava" and lava.size() < fault.size(): return maxf(0.000001, next_lava - age)
	return INF


func advance(seconds: float, rules, interval: float) -> void:
	if event_id.is_empty(): return
	age += seconds
	match event_id:
		"speed":
			if age + 0.000001 >= speed_at: _change_speed()
		"holes":
			for cell in holes.keys():
				if age >= holes[cell]:
					holes.erase(cell)
					rebuilt[cell] = age + 0.24
			for cell in rebuilt.keys():
				if age >= rebuilt[cell]: rebuilt.erase(cell)
			_open_vacant(rules.snake.cells)
		"lava":
			if lava.size() < fault.size() and age + 0.000001 >= next_lava:
				lava[fault[lava.size()]] = true
				# Longer bodies get more time as the announced front approaches.
				next_lava = age + _lava_step_delay(fault.size(), rules.snake.cells.size(), interval)


func _lava_step_delay(line_length: int, snake_length: int, interval: float) -> float:
	return maxf(8.0, snake_length * interval) / float(maxi(1, line_length - 1))


func departed(cell: Vector2i, rules, underground: bool) -> void:
	if event_id != "holes" or underground or not rules.board.contains(cell) or holes.has(cell): return
	cracking[cell] = age + 0.24 + warning_bonus
	_open_vacant(rules.snake.cells)


func _open_vacant(cells: Array[Vector2i]) -> void:
	if cracking.is_empty(): return
	var occupied := {}
	for cell in cells: occupied[cell] = true
	for cell in cracking.keys():
		if age >= cracking[cell] and not occupied.has(cell):
			cracking.erase(cell)
			holes[cell] = age + 4.0


func hit(cells: Array[Vector2i]) -> bool:
	if event_id == "lava":
		for cell in cells:
			if lava.has(cell): return true
	elif event_id == "holes" and not cells.is_empty():
		return holes.has(cells[0])
	return false


func food_allowed(cell: Vector2i, head: Vector2i) -> bool:
	if holes.has(cell) or lava.has(cell): return false
	if fault.is_empty() or lava.size() < fault.size(): return true
	var index: int = cell.y if horizontal else cell.x
	var player: int = head.y if horizontal else head.x
	return player == split or (index < split) == (player < split)


func hud() -> String:
	if event_id.is_empty(): return ""
	var text: String = EVENTS[event_id][0]
	match event_id:
		"inverted": text += " · ↑↔↓  ←↔→"
		"speed": text += " · %.2f×" % speed
		"lava":
			text += " · Ausbruch in %d s" % ceili(lava_start - age) if age < lava_start else " · Lavafront %d/%d" % [lava.size(), fault.size()]
	if selected_reward >= 0: text += "   |   " + REWARDS[selected_reward]
	return text


func checkpoint() -> Dictionary:
	return {"round": planned_round, "offers": offers.duplicate(true), "choice": choice, "presented": presented,
		"phoenix": phoenix_until, "notice": reward_notice, "rng": str(rng.state)}


static func valid_checkpoint(data: Variant, next_round: int) -> bool:
	if not data is Dictionary or not data.get("offers") is Array or not data.get("rng") is String: return false
	if not data.rng.is_valid_int() or not data.get("notice", "") is String or not data.get("presented", false) is bool: return false
	if not Checkpoint.integer(data.get("round"), 0, next_round) or int(data.round) not in [0, next_round]: return false
	if not Checkpoint.integer(data.get("phoenix"), 0, 20): return false
	var entries: Array = data.offers
	if entries.size() not in [0, 2] or not Checkpoint.integer(data.get("choice"), -2, entries.size() - 1): return false
	if not entries.is_empty() and int(data.round) == 0: return false
	var seen := {}
	for offer: Variant in entries:
		if not offer is Dictionary or not EVENTS.has(offer.get("id")) or seen.has(offer.id): return false
		if Schedule.is_boss_round(next_round) and offer.id not in BOSS_EVENTS: return false
		if not Checkpoint.integer(offer.get("reward"), 0, REWARDS.size() - 1): return false
		seen[offer.id] = true
	return true


func restore(data: Dictionary) -> void:
	planned_round = int(data.round)
	offers.clear()
	for offer: Dictionary in data.offers:
		offers.append({"id": String(offer.id), "reward": int(offer.reward)})
	choice = int(data.choice)
	presented = data.get("presented", false)
	phoenix_until = int(data.phoenix)
	reward_notice = data.get("notice", "")
	rng.state = data.rng.to_int()
