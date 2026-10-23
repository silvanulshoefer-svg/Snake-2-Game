class_name SnakeGameController
extends Node
## Orchestration only: scenes, state transitions, fixed grid steps and storage.

const RulesScript = preload("res://scripts/core/snake_rules.gd")
const StoreScript = preload("res://scripts/data/score_store.gd")
const STEP_SECONDS := {"easy": 0.18, "normal": 0.12, "hard": 0.075}

@export var database_path: String = "user://highscores.sqlite3"
@export var import_legacy_scores: bool = true
@export var legacy_path_override: String = ""
@export var automatic_ticks: bool = true

@onready var router = $Input
@onready var board_view = $BoardView
@onready var menus = $Interface/Menus

var rules = RulesScript.new()
var store = StoreScript.new()
var screen: String = "main"
var difficulty: String = "normal"
var player_name: String = ""
var saved: bool = false
var record: int = 0
var entries: Array[Dictionary] = []
var message: String = ""
var message_error: bool = false
var database_error: String = ""
var elapsed: float = 0.0
var _store_ready: bool = false
var _ignore_frame_time: bool = false

func _ready() -> void:
	router.direction_requested.connect(_on_direction)
	router.pause_requested.connect(_on_pause)
	router.back_requested.connect(_on_back)
	menus.action_requested.connect(activate)
	menus.name_changed.connect(func(value: String) -> void: player_name = value)
	get_window().focus_exited.connect(_on_focus_exited)
	board_view.reset_visuals(rules)
	_refresh_scores()
	_open_screen("main")

func _exit_tree() -> void:
	store.close()

func step_seconds() -> float:
	return float(STEP_SECONDS.get(difficulty, 0.12))

func _legacy_source() -> String:
	if not import_legacy_scores:
		return ""
	if not legacy_path_override.is_empty():
		return legacy_path_override
	# The old database is only a first-run, read-only import source.
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	return root.path_join("data/highscores.sqlite3")

func _refresh_scores() -> void:
	if not _store_ready:
		_store_ready = store.open(database_path, _legacy_source())
	if not _store_ready:
		_database_failed()
		return
	var loaded: Array[Dictionary] = store.top_scores()
	if not store.error_message.is_empty():
		_database_failed()
		return
	var best: int = store.best_score()
	if best < 0:
		_database_failed()
		return
	entries = loaded
	record = best
	database_error = ""

func _database_failed() -> void:
	entries = []
	database_error = "Highscores nicht verfügbar. Spielen bleibt möglich; später erneut versuchen."

func context() -> Dictionary:
	return {
		"score": rules.score,
		"record": record if database_error.is_empty() else -1,
		"difficulty": difficulty,
		"player_name": player_name,
		"saved": saved,
		"message": message,
		"message_error": message_error,
		"database_error": database_error,
		"scores": entries,
		"won": rules.phase == RulesScript.Phase.WON,
	}

func _refresh_ui() -> void:
	menus.show_screen(screen, context())

func _open_screen(next: String) -> void:
	screen = next
	elapsed = 0.0
	_ignore_frame_time = true
	message = ""
	message_error = false
	router.playing = screen == "playing"
	router.paused = screen == "pause"
	board_view.visible = screen in ["playing", "pause", "game_over"]
	board_view.animate_effects = screen == "playing"
	_refresh_ui()

func _start_round() -> void:
	rules.start_round()
	saved = false
	board_view.reset_visuals(rules)
	_open_screen("playing")

func _main_menu() -> void:
	rules.phase = RulesScript.Phase.MENU
	board_view.reset_visuals(rules)
	_open_screen("main")

func activate(action: String) -> void:
	# Native buttons emit identifiers; screen checks also reject stale events.
	match screen:
		"main":
			match action:
				"play": _start_round()
				"scores":
					_refresh_scores()
					_open_screen("highscores")
				"settings": _open_screen("settings")
				"quit": get_tree().quit()
		"pause":
			match action:
				"resume": _on_pause()
				"restart": _start_round()
				"main": _main_menu()
		"game_over":
			match action:
				"save": _save_score()
				"restart": _start_round()
				"main": _main_menu()
		"highscores":
			if action == "main":
				_main_menu()
		"settings":
			if action in ["easy", "normal", "hard"]:
				difficulty = action
				_refresh_ui()
			elif action == "main":
				_main_menu()

func _save_score() -> void:
	if saved:
		return
	if not _store_ready:
		_store_ready = store.open(database_path, _legacy_source())
	if not _store_ready or not store.save_score(player_name, rules.score):
		message = store.error_message
		message_error = true
	else:
		saved = true
		player_name = player_name.strip_edges()
		_refresh_scores()
		message = "Dein Ergebnis wurde gespeichert."
		message_error = false
	_refresh_ui()

func _on_direction(direction: Vector2i) -> void:
	if screen == "playing":
		rules.request_turn(direction)

func _on_pause() -> void:
	if screen == "playing":
		rules.toggle_pause()
		_open_screen("pause")
	elif screen == "pause":
		rules.toggle_pause()
		board_view.reset_visuals(rules)
		_open_screen("playing")

func _on_back() -> void:
	if screen == "pause":
		_on_pause()
	elif screen in ["settings", "highscores", "game_over"]:
		_main_menu()

func _on_focus_exited() -> void:
	if screen == "playing":
		_on_pause()

func advance(seconds: float) -> void:
	if screen != "playing" or rules.phase != RulesScript.Phase.RUNNING:
		elapsed = 0.0
		return
	elapsed += minf(maxf(seconds, 0.0), step_seconds())
	if elapsed >= step_seconds():
		elapsed -= step_seconds()
		var previous: Array[Vector2i] = rules.snake.cells.duplicate()
		var old_score: int = rules.score
		rules.step()
		board_view.advance_step(previous, rules)
		if rules.phase in [RulesScript.Phase.GAME_OVER, RulesScript.Phase.WON]:
			_refresh_scores()
			_open_screen("game_over")
		elif rules.score != old_score:
			_refresh_ui()

func _process(delta: float) -> void:
	if automatic_ticks:
		advance(0.0 if _ignore_frame_time else delta)
	_ignore_frame_time = false
	var alpha: float = elapsed / step_seconds() if screen == "playing" else 1.0
	board_view.present(rules, alpha)
