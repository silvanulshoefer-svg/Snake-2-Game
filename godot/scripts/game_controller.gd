class_name SnakeGameController
extends Node
## Orchestration only: scenes, state transitions, fixed grid steps and storage.

const RulesScript = preload("res://scripts/core/snake_rules.gd")
const StoreScript = preload("res://scripts/data/score_store.gd")
const PreferencesScript = preload("res://scripts/data/preferences_store.gd")
const AppearanceCatalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const STEP_SECONDS := {"easy": 0.18, "normal": 0.12, "hard": 0.075}

@export var database_path: String = "user://highscores.sqlite3"
@export var import_legacy_scores: bool = true
@export var legacy_path_override: String = ""
@export var automatic_ticks: bool = true
@export var preferences_path: String = "user://appearance.cfg"
@export_range(0.05, 3.0, 0.05) var death_duration: float = 1.0

@onready var router = $Input
@onready var board_view = $BoardView
@onready var menus = $Interface/Menus
@onready var world_environment = $WorldEnvironment
@onready var interface_layer: CanvasLayer = $Interface

var rules = RulesScript.new()
var store = StoreScript.new()
var preferences = PreferencesScript.new()
var skin_id: String = "classic"
var background_id: String = "classic"
var snake_color: Color = Color("47ca91")
var background_animations: bool = true
var skin_effects: bool = true
var _color_preview_dirty: bool = false
var _color_refresh_queued: bool = false
var preferences_error: String = ""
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
var display_transform := Transform2D.IDENTITY

func _ready() -> void:
	router.direction_requested.connect(_on_direction)
	router.pause_requested.connect(_on_pause)
	router.back_requested.connect(_on_back)
	menus.action_requested.connect(activate)
	menus.name_changed.connect(func(value: String) -> void: player_name = value)
	menus.snake_color_changed.connect(_on_color_preview)
	menus.snake_color_committed.connect(_commit_color)
	get_window().focus_exited.connect(_on_focus_exited)
	board_view.death_finished.connect(_on_death_finished)
	world_environment.theme_weights_changed.connect(board_view.set_environment_weights)
	get_viewport().size_changed.connect(_apply_display_layout)
	_apply_display_layout()
	preferences.load_preferences(preferences_path)
	skin_id = preferences.skin_id
	background_id = preferences.background_id
	snake_color = preferences.snake_color
	background_animations = preferences.background_animations
	skin_effects = preferences.skin_effects
	preferences_error = preferences.error_message
	world_environment.set_animations_enabled(background_animations)
	world_environment.set_design(background_id, true)
	board_view.set_appearance(skin_id, background_id, snake_color)
	board_view.skin_effects_enabled = skin_effects
	board_view.reset_visuals(rules)
	_refresh_scores()
	_open_screen("main")

func _apply_display_layout() -> void:
	var physical_size := Vector2i(get_viewport().get_visible_rect().size)
	display_transform = Layout.fit_transform(physical_size)
	world_environment.transform = display_transform
	board_view.transform = display_transform * Transform2D(0.0, Layout.CONTENT_ORIGIN)
	interface_layer.transform = display_transform
	board_view.set_display_scale(display_transform.x.x)
	world_environment.set_geometry(Layout.canvas_rect(physical_size, display_transform), Layout.GLOBAL_BOARD_RECT)

func _exit_tree() -> void:
	_commit_color(false)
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
		"skin_id": skin_id,
		"background_id": background_id,
		"snake_color": snake_color,
		"background_animations": background_animations,
		"skin_effects": skin_effects,
		"preferences_error": preferences_error,
	}

func _refresh_ui() -> void:
	menus.show_screen(screen, context())

func _open_screen(next: String, preserve_motion: bool = false) -> void:
	screen = next
	if not preserve_motion:
		elapsed = 0.0
	_ignore_frame_time = true
	message = ""
	message_error = false
	router.playing = screen == "playing"
	router.paused = screen == "pause"
	board_view.visible = screen in ["playing", "pause", "dying", "game_over"]
	board_view.animate_effects = screen in ["playing", "dying"]
	board_view.set_animations_paused(screen not in ["playing", "dying"])
	menus.set_animations_paused(screen == "pause")
	world_environment.set_suspended(screen in ["pause", "game_over"])
	_refresh_ui()

func _start_round() -> void:
	rules.start_round()
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("playing")

func _main_menu() -> void:
	_commit_color(false)
	rules.phase = RulesScript.Phase.MENU
	rules.clear_turns()
	menus.reset_feedback()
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
		"skins":
			if action.begins_with("skin:"):
				_select_appearance(action.trim_prefix("skin:"), background_id)
			elif action == "settings":
				_open_screen("settings")
		"settings":
			if action in ["easy", "normal", "hard"]:
				difficulty = action
				_refresh_ui()
			elif action.begins_with("skin:"):
				_select_appearance(action.trim_prefix("skin:"), background_id)
			elif action.begins_with("background:"):
				_select_appearance(skin_id, action.trim_prefix("background:"))
			elif action.begins_with("color:"):
				var identifier: String = action.trim_prefix("color:")
				if AppearanceCatalog.COLOR_PRESETS.has(identifier):
					_on_color_preview(AppearanceCatalog.COLOR_PRESETS[identifier]["color"])
					_commit_color()
			elif action == "background_animations":
				background_animations = not background_animations
				world_environment.set_animations_enabled(background_animations)
				preferences.save_selection(skin_id, background_id, snake_color, background_animations, skin_effects)
				_color_preview_dirty = false
				preferences_error = preferences.error_message
				_refresh_ui()
			elif action == "skin_effects":
				skin_effects = not skin_effects
				board_view.skin_effects_enabled = skin_effects
				preferences.save_selection(skin_id, background_id, snake_color, background_animations, skin_effects)
				_color_preview_dirty = false
				preferences_error = preferences.error_message
				_refresh_ui()
			elif action == "skins":
				_commit_color(false)
				_open_screen("skins")
			elif action == "main":
				_main_menu()

func _select_appearance(next_skin: String, next_background: String) -> void:
	if not AppearanceCatalog.valid_skin(next_skin) or not AppearanceCatalog.valid_background(next_background):
		return
	skin_id = next_skin
	background_id = next_background
	# Preview changes immediately, even if persistence is temporarily unavailable.
	board_view.set_appearance(skin_id, background_id, snake_color)
	world_environment.set_design(background_id)
	preferences.save_selection(skin_id, background_id, snake_color, background_animations, skin_effects)
	_color_preview_dirty = false
	preferences_error = preferences.error_message
	_refresh_ui()

func _on_color_preview(color: Color) -> void:
	if screen != "settings" or not PreferencesScript.valid_snake_color(color):
		return
	snake_color = Color(color, 1.0)
	_color_preview_dirty = true
	board_view.set_appearance(skin_id, background_id, snake_color)
	# Keep the native colour-picker popup alive during dragging.
	menus.set_preview_color(snake_color)

func _commit_color(refresh_ui: bool = true) -> void:
	if not _color_preview_dirty:
		return
	preferences.save_selection(skin_id, background_id, snake_color, background_animations, skin_effects)
	preferences_error = preferences.error_message
	_color_preview_dirty = false
	if refresh_ui and screen == "settings" and not _color_refresh_queued:
		# ColorPickerButton is still inside its native close callback. Removing
		# it from the scene synchronously can invalidate the popup's tree access.
		_color_refresh_queued = true
		_refresh_after_color_commit.call_deferred()

func _refresh_after_color_commit() -> void:
	_color_refresh_queued = false
	if is_inside_tree() and screen == "settings":
		_refresh_ui()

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
		_open_screen("pause", true)
	elif screen == "pause":
		rules.toggle_pause()
		_open_screen("playing", true)

func _on_back() -> void:
	if screen == "pause":
		_on_pause()
	elif screen == "skins":
		_open_screen("settings")
	elif screen in ["settings", "highscores", "game_over"]:
		_main_menu()

func _on_focus_exited() -> void:
	if screen == "playing":
		_on_pause()

func advance(seconds: float) -> void:
	if screen != "playing" or rules.phase != RulesScript.Phase.RUNNING:
		return
	elapsed += minf(maxf(seconds, 0.0), step_seconds())
	if elapsed >= step_seconds():
		elapsed -= step_seconds()
		var previous: Array[Vector2i] = rules.snake.cells.duplicate()
		var old_score: int = rules.score
		rules.step()
		board_view.advance_step(previous, rules)
		if rules.phase == RulesScript.Phase.GAME_OVER:
			_open_screen("dying")
			board_view.present(rules, 1.0)
			board_view.start_death(death_duration)
		elif rules.phase == RulesScript.Phase.WON:
			_refresh_scores()
			_open_screen("game_over")
			menus.pulse_score()
		elif rules.score != old_score:
			_refresh_ui()
			menus.pulse_score()

func _on_death_finished() -> void:
	if screen != "dying" or rules.phase != RulesScript.Phase.GAME_OVER:
		return
	_refresh_scores()
	_open_screen("game_over")

func _process(delta: float) -> void:
	if automatic_ticks:
		advance(0.0 if _ignore_frame_time else delta)
	_ignore_frame_time = false
	var alpha: float = elapsed / step_seconds() if screen in ["playing", "pause"] else 1.0
	board_view.present(rules, alpha)
