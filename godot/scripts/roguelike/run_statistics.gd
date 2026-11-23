extends RefCounted
## Run counters and an event stream for future achievement rules.

signal event_recorded(event: StringName, details: Dictionary)

const COUNTERS := ["normal_apples", "gold_apples", "earned", "enemies", "bosses",
	"manual", "automatic", "hits"]
var data: Dictionary = {}
var active: bool = false


static func checkpoint_id(checkpoint: Dictionary) -> String:
	var saved: Variant = checkpoint.get("statistics")
	if saved is Dictionary and saved.get("id") is String and not saved.id.is_empty():
		return saved.id
	return ("%s:%s:%s" % [checkpoint.get("rules_random"), checkpoint.get("extended_random"),
		checkpoint.get("next_round")]).sha256_text()


static func _nonnegative(value: Variant) -> float:
	return maxf(0.0, float(value)) if (value is int or value is float) and is_finite(float(value)) else 0.0


func begin(difficulty: String, world: String, saved: Dictionary = {}, legacy: Dictionary = {}, character_id: String = "classic") -> void:
	var id := checkpoint_id(legacy) if not legacy.is_empty() else Crypto.new().generate_random_bytes(16).hex_encode()
	data = {"id": id, "difficulty": difficulty, "world": str(saved.get("world", world)), "character_id": character_id,
		"round": maxi(1, int(_nonnegative(saved.get("round", 1)))), "seconds": _nonnegative(saved.get("seconds", 0)),
		"partial": bool(saved.get("partial", false)) or (saved.is_empty() and not legacy.is_empty()),
		"abilities": {}, "cause": "", "won": false}
	for key in COUNTERS:
		data[key] = int(_nonnegative(saved.get(key, data.get(key, 0))))
	if saved.get("abilities") is Dictionary:
		for ability in saved.abilities:
			data.abilities[ability] = int(_nonnegative(saved.abilities[ability]))
	active = true


func record(event: StringName, details: Dictionary = {}) -> void:
	if not active: return
	match event:
		&"apple_collected":
			data["gold_apples" if details.value == 5 else "normal_apples"] += 1
			data.earned += details.value
		&"enemy_defeated": data.enemies += 1
		&"boss_defeated": data.bosses += 1
		&"ability_activated":
			data["automatic" if details.automatic else "manual"] += 1
			data.abilities[details.id] = int(data.abilities.get(details.id, 0)) + 1
		&"hit_received": data.hits += 1
		&"round_started": data.round = details.round
		&"player_died": data.cause = details.cause
		&"run_completed": data.won = details.won
	event_recorded.emit(event, details.duplicate(true))


static func totals(runs: Array[Dictionary]) -> Dictionary:
	var result := {"runs": runs.size(), "wins": 0, "seconds": 0.0, "best_seconds": 0.0,
		"highest_round": 0, "death_causes": {}, "abilities": {}}
	for key in COUNTERS: result[key] = 0
	for run in runs:
		result.wins += int(run.get("won", false))
		result.seconds += float(run.get("seconds", 0))
		result.best_seconds = maxf(result.best_seconds, float(run.get("seconds", 0)))
		result.highest_round = maxi(result.highest_round, int(run.get("round", 0)))
		for key in COUNTERS: result[key] += int(run.get(key, 0))
		var cause := str(run.get("cause", ""))
		if not cause.is_empty(): result.death_causes[cause] = int(result.death_causes.get(cause, 0)) + 1
		for id in run.get("abilities", {}):
			result.abilities[id] = int(result.abilities.get(id, 0)) + int(run.abilities[id])
	result["apples"] = result.normal_apples + result.gold_apples
	return result
