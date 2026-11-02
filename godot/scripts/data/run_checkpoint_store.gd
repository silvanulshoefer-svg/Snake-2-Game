extends RefCounted
## Separate run checkpoint, never a highscore/settings or live-round snapshot.
const VERSION: int = 1
const MAX_BYTES: int = 262144
var path: String
var error_message: String = ""

func _init(file_path: String = "user://roguelike_run.json") -> void:
	path = file_path

func save(payload: Dictionary) -> bool:
	error_message = ""
	var data: String = JSON.stringify(payload)
	var envelope: String = JSON.stringify({"version": VERSION, "data": data, "sha256": data.sha256_text()})
	if envelope.to_utf8_buffer().size() > MAX_BYTES: return _fail("Speicherstand zu gross.")
	var absolute: String = ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK: return _fail("Speicherordner nicht verfügbar.")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null: return _fail("Run konnte nicht gespeichert werden.")
	file.store_string(envelope)
	file.flush()
	var result: Error = file.get_error()
	file.close()
	if result != OK: return _fail("Run konnte nicht vollständig geschrieben werden.")
	# Keep the previous committed file if a crash happens before replacement.
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak") and DirAccess.remove_absolute(absolute + ".bak") != OK: return _fail("Sicherung konnte nicht ersetzt werden.")
		if DirAccess.rename_absolute(absolute, absolute + ".bak") != OK: return _fail("Speicherstand konnte nicht gesichert werden.")
	if DirAccess.rename_absolute(absolute + ".tmp", absolute) != OK: return _fail("Speicherstand konnte nicht übernommen werden.")
	return true

func load_checkpoint() -> Dictionary:
	error_message = ""
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null or file.get_length() > MAX_BYTES: continue
		var parser := JSON.new()
		var parse_error: Error = parser.parse(file.get_as_text())
		file.close()
		if parse_error != OK: continue
		var parsed: Variant = parser.data
		if not parsed is Dictionary or parsed.get("version") != VERSION or not parsed.get("data") is String or not parsed.get("sha256") is String: continue
		if parsed.data.sha256_text() != parsed.sha256: continue
		var payload_parser := JSON.new()
		if payload_parser.parse(parsed.data) != OK: continue
		var payload: Variant = payload_parser.data
		if payload is Dictionary: return payload
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		error_message = "Gespeicherter Run ist ungültig oder nicht kompatibel."
	return {}

func clear() -> bool:
	error_message = ""
	# A tombstone is committed before removal, so a crash cannot revive .bak.
	if not save({"ended": true}): return false
	var absolute: String = ProjectSettings.globalize_path(path)
	for suffix in [".bak", ".tmp", ""]:
		if FileAccess.file_exists(path + suffix) and DirAccess.remove_absolute(absolute + suffix) != OK:
			return _fail("Beendeter Run konnte nicht vollständig entfernt werden.")
	return true

func _fail(message: String) -> bool:
	error_message = message
	return false

static func integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= low and float(value) <= high

static func rng_text(value: Variant) -> bool:
	return value is String and value.is_valid_int() and str(value.to_int()) == value
