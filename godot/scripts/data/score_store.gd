class_name GodotScoreStore
extends RefCounted
## SQLite storage for Godot. The native extension is resolved at runtime.
## Failed reads have error_message set; best_score additionally returns -1.

const SCHEMA := """CREATE TABLE IF NOT EXISTS highscores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 16),
    score INTEGER NOT NULL CHECK(score >= 0),
    created_at TEXT NOT NULL
)"""
const RUN_SCHEMA := "CREATE TABLE IF NOT EXISTS roguelike_runs (run_id TEXT PRIMARY KEY, statistics TEXT NOT NULL)"
const ACHIEVEMENT_SCHEMA := "CREATE TABLE IF NOT EXISTS achievement_profile (id INTEGER PRIMARY KEY CHECK(id = 1), data TEXT NOT NULL)"
const PROFILE_SCHEMA := "CREATE TABLE IF NOT EXISTS profile_settings (id INTEGER PRIMARY KEY CHECK(id = 1), character_id TEXT NOT NULL, generation INTEGER NOT NULL DEFAULT 0)"

var error_message: String = ""
var _database: Object = null
var _name_pattern: RegEx = RegEx.new()


func _init() -> void:
	_name_pattern.compile(r"\A[\p{L}\p{N} _-]{1,16}\z")


func open(path: String = "user://highscores.sqlite3", legacy_path: String = "") -> bool:
	close()
	if not error_message.is_empty():
		return false
	if path.is_empty():
		return _fail("Der Pfad der Highscore-Datenbank fehlt.")
	if not ClassDB.class_exists("SQLite") or not ClassDB.can_instantiate("SQLite"):
		return _fail("Die SQLite-Erweiterung fehlt. Bitte godot-sqlite v4.8 installieren.")
	var absolute_path: String = ProjectSettings.globalize_path(path)
	var legacy_absolute: String = ProjectSettings.globalize_path(legacy_path) if not legacy_path.is_empty() else ""
	if not legacy_absolute.is_empty():
		var target_comparison: String = absolute_path.simplify_path()
		var source_comparison: String = legacy_absolute.simplify_path()
		if OS.get_name() == "Windows":
			target_comparison = target_comparison.to_lower()
			source_comparison = source_comparison.to_lower()
		if target_comparison == source_comparison:
			return _fail("Quelle und Ziel der Highscore-Übernahme müssen verschiedene Dateien sein.")
		# Resolve actual file identity as well: junction/symlink/hardlink aliases
		# must never turn the protected legacy source into the writable target.
		if FileAccess.file_exists(absolute_path) and FileAccess.file_exists(legacy_absolute):
			var source_directory: DirAccess = DirAccess.open(legacy_absolute.get_base_dir())
			if source_directory == null:
				return _fail("Der bisherige Highscore-Ordner konnte nicht sicher geprüft werden.")
			if source_directory.is_equivalent(absolute_path, legacy_absolute):
				return _fail("Die Highscore-Zieldatei verweist auf die geschützte Quelldatei.")
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	if directory_error != OK:
		return _fail("Der Highscore-Ordner konnte nicht erstellt werden: %s" % error_string(directory_error))
	if not FileAccess.file_exists(absolute_path) and not legacy_path.is_empty():
		if FileAccess.file_exists(legacy_absolute) and not _import_legacy(legacy_absolute, absolute_path):
			return false
	_database = _new_database(absolute_path)
	if _database == null:
		return false
	if not bool(_database.call("open_db")):
		var detail: String = str(_database.get("error_message"))
		_close_internal()
		return _fail("Die Highscore-Datenbank konnte nicht geöffnet werden. %s" % detail)
	if not _query("PRAGMA busy_timeout = 1000") or not _query(SCHEMA):
		_close_internal()
		return false
	# Fail visibly for an incompatible existing table instead of replacing it.
	if not _query("SELECT id, name, score, created_at FROM highscores LIMIT 0"):
		_close_internal()
		return false
	return true


func save_score(player_name: String, score: int) -> bool:
	error_message = ""
	if not _ensure_open():
		return false
	var trimmed_name: String = _trim_spaces(player_name)
	if trimmed_name.length() < 1 or trimmed_name.length() > 16:
		return _fail("Der Spielername muss 1 bis 16 Zeichen enthalten.")
	if _name_pattern.search(trimmed_name) == null:
		return _fail("Der Spielername darf nur Buchstaben, Zahlen, Leerzeichen, _ und - enthalten.")
	if score < 0:
		return _fail("Der Punktestand muss eine nichtnegative ganze Zahl sein.")
	return _query(
		"INSERT INTO highscores (name, score, created_at) VALUES (?, ?, ?)",
		[trimmed_name, score, _utc_timestamp()]
	)


func top_scores(limit: int = 10) -> Array[Dictionary]:
	error_message = ""
	var result: Array[Dictionary] = []
	if not _ensure_open():
		return result
	if limit < 1:
		_fail("Die Anzahl der Highscores muss eine positive ganze Zahl sein.")
		return result
	if not _query(
		"SELECT id, name, score, created_at FROM highscores ORDER BY score DESC, created_at ASC, id ASC LIMIT ?",
		[limit]
	):
		return result
	var rows: Array = _database.get("query_result")
	for row: Dictionary in rows:
		result.append(row.duplicate(true))
	return result


func best_score() -> int:
	error_message = ""
	if not _ensure_open() or not _query("SELECT MAX(score) AS best FROM highscores"):
		return -1
	var rows: Array = _database.get("query_result")
	if rows.is_empty():
		_fail("Die Datenbank lieferte kein gültiges Rekordergebnis.")
		return -1
	return 0 if rows[0]["best"] == null else int(rows[0]["best"])


func save_run_statistics(statistics: Dictionary) -> bool:
	error_message = ""
	return _ensure_open() and _query(RUN_SCHEMA) and _query(
		"INSERT INTO roguelike_runs (run_id, statistics) VALUES (?, ?) ON CONFLICT(run_id) DO NOTHING",
		[statistics.id, JSON.stringify(statistics)])


func run_statistics_history() -> Array[Dictionary]:
	error_message = ""
	var runs: Array[Dictionary] = []
	if _ensure_open() and _query(RUN_SCHEMA) and _query("SELECT statistics FROM roguelike_runs"):
		for row: Dictionary in _database.get("query_result"):
			var stats: Variant = JSON.parse_string(row.statistics)
			if stats is Dictionary: runs.append(stats)
	return runs


func has_run_statistics(id: String) -> bool:
	return _ensure_open() and _query(RUN_SCHEMA) and _query(
		"SELECT 1 FROM roguelike_runs WHERE run_id = ?", [id]) and not _database.get("query_result").is_empty()


func load_achievement_profile() -> Dictionary:
	error_message = ""
	if not _ensure_open() or not _query(ACHIEVEMENT_SCHEMA) or not _query("SELECT data FROM achievement_profile WHERE id = 1"):
		return {}
	var rows: Array = _database.get("query_result")
	if rows.is_empty(): return {}
	var data: Variant = JSON.parse_string(rows[0].data)
	if data is Dictionary and data.get("progress") is Dictionary and data.get("earned") is Dictionary and data.get("watermark") is Dictionary:
		return data
	error_message = "Achievement-Profil ist ungültig."
	return {}


func save_achievement_profile(profile: Dictionary) -> bool:
	error_message = ""
	return _ensure_open() and _query(ACHIEVEMENT_SCHEMA) and _query(
		"INSERT INTO achievement_profile (id, data) VALUES (1, ?) ON CONFLICT(id) DO UPDATE SET data = excluded.data",
		[JSON.stringify(profile)])


func profile_settings(previous_character: String = "classic") -> Dictionary:
	error_message = ""
	if not _ensure_open() or not _query(PROFILE_SCHEMA) or not _query(
			"INSERT INTO profile_settings (id, character_id) VALUES (1, ?) ON CONFLICT(id) DO NOTHING", [previous_character]):
		return {}
	if not _query("SELECT character_id, generation FROM profile_settings WHERE id = 1"): return {}
	var rows: Array = _database.get("query_result")
	return rows[0].duplicate() if not rows.is_empty() else {}


func save_profile_character(id: String) -> bool:
	error_message = ""
	return _ensure_open() and _query("UPDATE profile_settings SET character_id = ? WHERE id = 1", [id])


func reset_profile() -> bool:
	error_message = ""
	if not _ensure_open() or not _query("BEGIN IMMEDIATE"): return false
	if (_query(RUN_SCHEMA) and _query(ACHIEVEMENT_SCHEMA) and _query("DELETE FROM roguelike_runs")
			and _query("DELETE FROM achievement_profile") and _query("DELETE FROM highscores")
			and _query("UPDATE profile_settings SET character_id = 'classic', generation = generation + 1 WHERE id = 1")
			and _query("COMMIT")):
		return true
	var detail := error_message
	_query("ROLLBACK")
	error_message = detail
	return false


func close() -> void:
	error_message = ""
	if _database != null:
		if not bool(_database.call("close_db")):
			_fail("Die Highscore-Datenbank konnte nicht geschlossen werden.")
		_database = null


func _new_database(path: String, read_only: bool = false) -> Object:
	var database: Object = ClassDB.instantiate("SQLite")
	if database == null:
		_fail("Die SQLite-Erweiterung konnte nicht gestartet werden.")
		return null
	database.set("path", path)
	database.set("default_extension", "")
	database.set("read_only", read_only)
	database.set("verbosity_level", 0)
	return database


func _query(statement: String, bindings: Array = []) -> bool:
	if not bool(_database.call("query_with_bindings", statement, bindings)):
		return _fail("Highscore-Datenbankfehler: %s" % str(_database.get("error_message")))
	return true


func _ensure_open() -> bool:
	if _database == null:
		return _fail("Die Highscore-Datenbank ist nicht geöffnet.")
	return true


func _close_internal() -> void:
	# Preserve the operation's useful error instead of replacing it with close().
	if _database != null:
		_database.call("close_db")
		_database = null


func _import_legacy(source_path: String, destination_path: String) -> bool:
	var original_hash: String = FileAccess.get_sha256(source_path)
	if original_hash.is_empty():
		return _fail("Die bisherige Highscore-Datei konnte nicht gelesen werden.")
	var source: Object = _new_database(source_path, true)
	if source == null:
		return false
	if not bool(source.call("open_db")):
		source = null
		return _fail("Die bisherige SQLite-Datenbank konnte nicht schreibgeschützt geöffnet werden.")
	# The legacy source is never opened for writing or restored into.
	var valid: bool = bool(source.call("query", "PRAGMA quick_check"))
	var checks: Array = source.get("query_result")
	if not valid or checks.is_empty() or str(checks[0].get("quick_check", "")) != "ok":
		source.call("close_db")
		return _fail("Die bisherige Highscore-Datenbank ist beschädigt; sie wurde nicht verändert.")
	var temporary_path: String = destination_path + ".import-%d.tmp" % Time.get_ticks_usec()
	var copied: bool = bool(source.call("backup_to", temporary_path))
	source.call("close_db")
	if not copied or original_hash != FileAccess.get_sha256(source_path):
		_remove_temporary(temporary_path)
		return _fail("Die Highscore-Übernahme ist fehlgeschlagen; die Quelldatei wurde nicht überschrieben.")
	# Check again immediately before publishing the complete backup.
	if FileAccess.file_exists(destination_path):
		_remove_temporary(temporary_path)
		return true
	var rename_error: Error = DirAccess.rename_absolute(temporary_path, destination_path)
	if rename_error != OK:
		_remove_temporary(temporary_path)
		return _fail("Die übernommene Highscore-Datei konnte nicht bereitgestellt werden: %s" % error_string(rename_error))
	return true


func _remove_temporary(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _trim_spaces(value: String) -> String:
	while value.begins_with(" "):
		value = value.substr(1)
	while value.ends_with(" "):
		value = value.substr(0, value.length() - 1)
	return value


static func _utc_timestamp() -> String:
	var unix_time: float = Time.get_unix_time_from_system()
	var seconds: int = floori(unix_time)
	var microseconds: int = roundi((unix_time - float(seconds)) * 1000000.0)
	if microseconds >= 1000000:
		seconds += 1
		microseconds = 0
	return "%s.%06d+00:00" % [Time.get_datetime_string_from_unix_time(seconds), microseconds]


func _fail(message: String) -> bool:
	error_message = message
	return false
