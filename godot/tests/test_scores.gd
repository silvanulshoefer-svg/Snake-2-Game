extends RefCounted
## Real SQLite files, isolated under a unique user://tests directory.
## run().passed counts completed test cases, not individual assertions.

const StoreScript = preload("res://scripts/data/score_store.gd")

var _directory: String = ""
var _failures: Array[String] = []
var _current_test: String = ""
var _stores: Array[RefCounted] = []


func run() -> Dictionary:
	_failures.clear()
	_directory = "user://tests/scores-%d-%d" % [Time.get_ticks_usec(), randi()]
	if not ClassDB.class_exists("SQLite"):
		var missing_store = StoreScript.new()
		if missing_store.open(_path("missing.sqlite3")) or missing_store.error_message.is_empty():
			_failures.append("Missing addon did not produce a usable error message.")
		_failures.append("SQLite addon unavailable; native database test cases could not run.")
		return {"passed": 0, "failures": _failures}
	var passed: int = 0
	var tests: Array[Callable] = [
		_test_empty_store, _test_persistence, _test_timestamp,
		_test_top_ten, _test_score_date_and_id_order, _test_valid_names,
		_test_invalid_names, _test_invalid_scores_and_limits,
		_test_closed_store, _test_results_are_independent,
		_test_corruption, _test_parent_is_file, _test_database_is_directory,
		_test_locked_database_and_retry, _test_legacy_import_preserves_source,
		_test_existing_target_is_not_overwritten, _test_corrupt_legacy,
		_test_missing_legacy_starts_empty, _test_legacy_source_cannot_be_target,
	]
	for test: Callable in tests:
		_current_test = str(test.get_method())
		var count_before: int = _failures.size()
		test.call()
		for store: RefCounted in _stores:
			store.call("close")
		_stores.clear()
		if count_before == _failures.size():
			passed += 1
	_cleanup(_directory)
	return {"passed": passed, "failures": _failures.duplicate()}


func _test_empty_store() -> void:
	var store = _store("empty.sqlite3")
	_expect(FileAccess.file_exists(_path("empty.sqlite3")), "Database file created")
	_expect(store.top_scores().is_empty(), "New store has no invented rows")
	_expect(store.error_message.is_empty(), "Empty ranking is a successful read")
	_expect(store.best_score() == 0 and store.error_message.is_empty(), "Empty store record is zero")


func _test_persistence() -> void:
	var store = _store("persistence.sqlite3")
	_expect(store.save_score("Robin", 12), "Save actual score")
	store.close()
	var second = _store("persistence.sqlite3")
	var rows: Array[Dictionary] = second.top_scores()
	_expect(rows.size() == 1, "One persisted row after new instance")
	if rows.size() == 1:
		_expect(rows[0]["name"] == "Robin" and rows[0]["score"] == 12, "Persisted name and score")
		_expect(int(rows[0]["id"]) > 0, "SQLite row ID returned")
	_expect(second.best_score() == 12, "Persisted record")


func _test_timestamp() -> void:
	var store = _store("timestamp.sqlite3")
	var before: float = Time.get_unix_time_from_system()
	_expect(store.save_score("Silvan", 4), "Timestamp save")
	var after: float = Time.get_unix_time_from_system()
	var rows: Array[Dictionary] = store.top_scores()
	if not _expect(rows.size() == 1, "Timestamp row exists"):
		return
	var timestamp: String = str(rows[0]["created_at"])
	var pattern: RegEx = RegEx.new()
	pattern.compile(r"\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{6}\+00:00\z")
	_expect(pattern.search(timestamp) != null, "UTC ISO timestamp has six fractional digits")
	var actual: float = float(Time.get_unix_time_from_datetime_string(timestamp.substr(0, 19)))
	actual += float(timestamp.substr(20, 6)) / 1000000.0
	_expect(actual >= before - 0.001 and actual <= after + 0.001, "Timestamp represents current UTC")


func _test_top_ten() -> void:
	var store = _store("top.sqlite3")
	for score: int in range(15):
		_expect(store.save_score("Player_%d" % score, score), "Save ranking score")
	var rows: Array[Dictionary] = store.top_scores()
	_expect(rows.size() == 10, "Default ranking contains ten scores")
	for index: int in range(rows.size()):
		_expect(rows[index]["score"] == 14 - index, "Ranking is descending")
	_expect(store.top_scores(3).size() == 3, "Explicit ranking limit")
	_expect(store.top_scores(20).size() == 15, "Limit larger than available rows")
	_expect(store.best_score() == 14, "Highest score")


func _test_score_date_and_id_order() -> void:
	var store = _store("ties.sqlite3")
	var database: Object = _raw("ties.sqlite3")
	if database == null:
		return
	for row: Array in [
		["Newer", 10, "2026-10-23T15:00:00.000001+00:00"],
		["Older", 10, "2026-10-22T15:00:00.000001+00:00"],
		["SameTime", 10, "2026-10-22T15:00:00.000001+00:00"],
		["Highest", 11, "2026-10-23T16:00:00.000001+00:00"],
	]:
		_expect(bool(database.call("query_with_bindings",
			"INSERT INTO highscores(name, score, created_at) VALUES (?, ?, ?)", row)), "Prepare tie row")
	database.call("close_db")
	var expected: Array[String] = ["Highest", "Older", "SameTime", "Newer"]
	for repetition: int in range(3):
		var rows: Array[Dictionary] = store.top_scores()
		_expect(rows.size() == expected.size(), "All tie rows returned")
		for index: int in range(mini(rows.size(), expected.size())):
			_expect(rows[index]["name"] == expected[index], "Stable score/date/ID order, pass %d" % repetition)


func _test_valid_names() -> void:
	var store = _store("names.sqlite3")
	for value: String in ["  Robin Silvan  ", "René-雪_42", "A".repeat(16), "_", "DROP TABLE"]:
		_expect(store.save_score(value, 0), "Valid Unicode/space/underscore name: %s" % value)
	var names: Array[String] = []
	for row: Dictionary in store.top_scores():
		names.append(str(row["name"]))
	_expect(names.has("Robin Silvan"), "Normal spaces trimmed")
	_expect(names.has("René-雪_42"), "Unicode unchanged")
	_expect(names.has("DROP TABLE"), "SQL words are stored as a bound value")


func _test_invalid_names() -> void:
	var store = _store("invalid_names.sqlite3")
	for value: String in ["", "   ", "A".repeat(17), "O'Neil", "X;DROP TABLE", "Snake🐍", "Ro\nbin", "\tRobin", "Silvan\r", "Robin" + String.chr(1)]:
		_expect(not store.save_score(value, 5), "Reject invalid name")
		_expect(not store.error_message.is_empty(), "Invalid name has usable error")
	_expect(store.top_scores().is_empty(), "Invalid names created no rows")
	_expect(store.save_score("Still_works", 1), "Validation does not damage the table")


func _test_invalid_scores_and_limits() -> void:
	var store = _store("invalid_scores.sqlite3")
	_expect(not store.save_score("Robin", -1), "Negative score rejected")
	_expect(not store.error_message.is_empty(), "Negative score error")
	_expect(store.save_score("Zero", 0), "Zero score supported")
	_expect(store.save_score("Maximum", 9223372036854775807), "64-bit integer score supported")
	_expect(store.best_score() == 9223372036854775807, "Maximum score preserved without float conversion")
	for limit: int in [0, -1]:
		_expect(store.top_scores(limit).is_empty(), "Invalid limit has no rows")
		_expect(not store.error_message.is_empty(), "Invalid limit is explicitly reported")


func _test_closed_store() -> void:
	var store = StoreScript.new()
	_expect(not store.save_score("Robin", 1), "Save on closed store fails")
	_expect(not store.error_message.is_empty(), "Closed save error")
	_expect(store.top_scores().is_empty() and not store.error_message.is_empty(), "Closed ranking is an error")
	_expect(store.best_score() == -1 and not store.error_message.is_empty(), "Closed record is not a fake zero")
	_expect(store.open(_path("closed.sqlite3")), "Open after closed-operation failures")
	store.close()
	_expect(store.best_score() == -1, "Closed connection cannot read")


func _test_results_are_independent() -> void:
	var store = _store("independent.sqlite3")
	_expect(store.save_score("Robin", 4), "Save independent result")
	var original: Array[Dictionary] = store.top_scores()
	store.best_score()
	_expect(original.size() == 1, "Subsequent query does not clear returned results")
	if original.size() == 1:
		original[0]["name"] = "Changed"
		_expect(store.top_scores()[0]["name"] == "Robin", "Returned dictionaries cannot alter database results")


func _test_corruption() -> void:
	var path: String = _path("corrupt.sqlite3")
	_write_file(path, "This is not a SQLite database.")
	var original_hash: String = FileAccess.get_sha256(path)
	var store = StoreScript.new()
	_expect(not store.open(path), "Corrupt database rejected")
	_expect(not store.error_message.is_empty(), "Corruption has a usable error")
	_expect(FileAccess.get_sha256(path) == original_hash, "Corrupt database not reset")
	_expect(store.best_score() == -1, "No fake score after failed open")


func _test_parent_is_file() -> void:
	var path: String = _path("blocker")
	_write_file(path, "keep me")
	var store = StoreScript.new()
	_expect(not store.open(path + "/scores.sqlite3"), "A file cannot be used as parent directory")
	_expect(not store.error_message.is_empty(), "Directory error has message")
	_expect(FileAccess.get_file_as_string(path) == "keep me", "Blocking file preserved")


func _test_database_is_directory() -> void:
	var store = StoreScript.new()
	_expect(not store.open(_directory), "Directory cannot be opened as database")
	_expect(not store.error_message.is_empty(), "Database path error has message")


func _test_locked_database_and_retry() -> void:
	var store = _store("locked.sqlite3")
	_expect(store.save_score("Robin", 5), "Initial locked-database score")
	var locker: Object = _raw("locked.sqlite3")
	if locker == null:
		return
	_expect(bool(locker.call("query", "BEGIN EXCLUSIVE")), "Acquire exclusive SQLite lock")
	_expect(not store.save_score("Silvan", 8), "Locked write fails")
	_expect(not store.error_message.is_empty(), "Locked write reported")
	_expect(store.top_scores().is_empty() and not store.error_message.is_empty(), "Locked read reported")
	_expect(store.best_score() == -1 and not store.error_message.is_empty(), "Locked record is not fake zero")
	locker.call("query", "ROLLBACK")
	locker.call("close_db")
	_expect(store.save_score("Silvan", 8), "Save can be retried after unlocking")
	_expect(store.best_score() == 8, "Retried score persisted")
	_expect(store.top_scores().size() == 2, "Retry did not duplicate scores")


func _test_legacy_import_preserves_source() -> void:
	var legacy = _store("legacy_source.sqlite3")
	_expect(legacy.save_score("Robin", 11), "Legacy row one")
	_expect(legacy.save_score("Silvan", 7), "Legacy row two")
	var expected: Array[Dictionary] = legacy.top_scores()
	legacy.close()
	var original_hash: String = FileAccess.get_sha256(_path("legacy_source.sqlite3"))
	var destination = StoreScript.new()
	_stores.append(destination)
	_expect(destination.open(_path("imported.sqlite3"), _path("legacy_source.sqlite3")), "Import legacy read-only backup")
	_expect(destination.top_scores() == expected, "Legacy IDs, names, scores and timestamps preserved")
	_expect(destination.save_score("New", 12), "Imported target is writable")
	destination.close()
	_expect(FileAccess.get_sha256(_path("legacy_source.sqlite3")) == original_hash, "Legacy SHA-256 unchanged after target save")
	var source_again = _store("legacy_source.sqlite3")
	_expect(source_again.top_scores() == expected, "Legacy rows unchanged")


func _test_existing_target_is_not_overwritten() -> void:
	var source = _store("other_source.sqlite3")
	_expect(source.save_score("Legacy", 99), "Prepare unrelated legacy")
	source.close()
	var existing = _store("existing.sqlite3")
	_expect(existing.save_score("Existing", 3), "Prepare existing target")
	existing.close()
	var before: String = FileAccess.get_sha256(_path("existing.sqlite3"))
	_expect(existing.open(_path("existing.sqlite3"), _path("other_source.sqlite3")), "Existing target can reopen")
	var rows: Array[Dictionary] = existing.top_scores()
	_expect(rows.size() == 1 and rows[0]["name"] == "Existing", "Existing target takes precedence over legacy")
	existing.close()
	_expect(FileAccess.get_sha256(_path("existing.sqlite3")) == before, "Existing target not overwritten")


func _test_corrupt_legacy() -> void:
	var source_path: String = _path("bad_legacy.sqlite3")
	_write_file(source_path, "Broken legacy contents")
	var before: String = FileAccess.get_sha256(source_path)
	var store = StoreScript.new()
	_expect(not store.open(_path("bad_import.sqlite3"), source_path), "Corrupt legacy fails without empty replacement")
	_expect(not store.error_message.is_empty(), "Corrupt import reported")
	_expect(not FileAccess.file_exists(_path("bad_import.sqlite3")), "Failed import does not create target")
	_expect(FileAccess.get_sha256(source_path) == before, "Corrupt legacy source unchanged")


func _test_missing_legacy_starts_empty() -> void:
	var store = StoreScript.new()
	_stores.append(store)
	_expect(store.open(_path("no_legacy_target.sqlite3"), _path("does_not_exist.sqlite3")), "Absent optional legacy permits new store")
	_expect(store.top_scores().is_empty() and store.error_message.is_empty(), "New store is actually empty")


func _test_legacy_source_cannot_be_target() -> void:
	var source = _store("same_source.sqlite3")
	_expect(source.save_score("Original", 9), "Prepare protected source")
	source.close()
	var source_path: String = _path("same_source.sqlite3")
	var before: String = FileAccess.get_sha256(source_path)
	var aliases: Array[String] = [
		source_path,
		ProjectSettings.globalize_path(source_path),
		_directory + "/./same_source.sqlite3",
	]
	if OS.get_name() == "Windows":
		aliases.append(ProjectSettings.globalize_path(source_path).to_upper())
	for alias: String in aliases:
		_expect(not source.open(alias, source_path), "Identical source/alias and target rejected")
		_expect(not source.error_message.is_empty(), "Unsafe source/target path has usable error")
		_expect(not source.save_score("Forbidden", 10), "Rejected source cannot subsequently be written")
	_expect(FileAccess.get_sha256(source_path) == before, "Identical-path source unchanged")
	# Byte-identical independent files are valid targets, unlike filesystem aliases.
	var independent_path: String = _path("independent_copy.sqlite3")
	_expect(DirAccess.copy_absolute(ProjectSettings.globalize_path(source_path),
		ProjectSettings.globalize_path(independent_path)) == OK, "Prepare independent copy")
	_expect(source.open(independent_path, source_path), "Independent copy is not a source alias")
	_expect(source.save_score("New", 10), "Independent target can be written")
	source.close()
	_expect(FileAccess.get_sha256(source_path) == before, "Writing independent copy preserves legacy hash")


func _store(file_name: String) -> RefCounted:
	var store = StoreScript.new()
	_stores.append(store)
	_expect(store.open(_path(file_name)), "Open test database: " + store.error_message)
	return store


func _raw(file_name: String) -> Object:
	var database: Object = ClassDB.instantiate("SQLite")
	database.set("path", _path(file_name))
	database.set("default_extension", "")
	database.set("verbosity_level", 0)
	if not bool(database.call("open_db")):
		_expect(false, "Open native test connection")
		return null
	return database


func _path(file_name: String) -> String:
	return _directory.path_join(file_name)


func _expect(condition: bool, description: String) -> bool:
	if not condition:
		_failures.append("%s: %s" % [_current_test, description])
	return condition


func _write_file(path: String, contents: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_expect(false, "Create test fixture")
		return
	file.store_string(contents)
	file.close()


func _cleanup(path: String) -> void:
	# Only paths below this run's freshly generated directory may be removed.
	if path != _directory and not path.begins_with(_directory + "/"):
		_failures.append("Refused cleanup outside isolated test directory.")
		return
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return
	for file_name: String in directory.get_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path.path_join(file_name)))
	for child: String in directory.get_directories():
		_cleanup(path.path_join(child))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
