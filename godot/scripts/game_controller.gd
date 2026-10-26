class_name SnakeGameController
extends Node
## Orchestration only: scenes, state transitions, fixed grid steps and storage.

const RulesScript = preload("res://scripts/core/snake_rules.gd")
const StoreScript = preload("res://scripts/data/score_store.gd")
const PreferencesScript = preload("res://scripts/data/preferences_store.gd")
const AppearanceCatalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const RoundManagerScript = preload("res://scripts/roguelike/round_manager.gd")
const EnemyDirectorScript = preload("res://scripts/enemies/enemy_director.gd")
const EnemyViewScript = preload("res://scripts/presentation/enemy_view.gd")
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
var round_manager = RoundManagerScript.new()
var enemy_director = EnemyDirectorScript.new()
var enemy_view
var _enemy_food_random := RandomNumberGenerator.new()
var mode: String = "classic"
var selected_mode: String = "classic"
var _round_hud_signature: String = ""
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
	_enemy_food_random.randomize()
	enemy_view = EnemyViewScript.new()
	enemy_view.name = "Enemies"
	board_view.add_child(enemy_view)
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
	selected_mode = preferences.game_mode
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
	var data: Dictionary = {
		"score": rules.score,
		"record": record if database_error.is_empty() else -1,
		"difficulty": difficulty,
		"player_name": player_name,
		"saved": saved,
		"message": message,
		"message_error": message_error,
		"database_error": database_error,
		"scores": entries,
		"won": round_manager.state == RoundManagerScript.State.VICTORY if mode == "roguelike" else rules.phase == RulesScript.Phase.WON,
		"skin_id": skin_id,
		"background_id": background_id,
		"snake_color": snake_color,
		"background_animations": background_animations,
		"skin_effects": skin_effects,
		"preferences_error": preferences_error,
		"mode": mode,
		"selected_mode": selected_mode,
	}
	data.merge(round_manager.snapshot())
	return data

func _refresh_ui() -> void:
	menus.show_screen(screen, context())
	_round_hud_signature = ""

func _open_screen(next: String, preserve_motion: bool = false) -> void:
	screen = next
	if not preserve_motion:
		elapsed = 0.0
	_ignore_frame_time = true
	message = ""
	message_error = false
	router.playing = screen == "playing"
	router.paused = screen == "pause"
	board_view.visible = screen in ["playing", "pause", "dying", "game_over", "round_complete", "victory"]
	board_view.animate_effects = screen in ["playing", "dying"]
	board_view.set_animations_paused(screen not in ["playing", "dying"])
	menus.set_animations_paused(screen == "pause")
	world_environment.set_suspended(screen in ["pause", "game_over", "round_complete", "victory"])
	if screen not in ["playing", "pause"]:
		_clear_enemies()
	_present_enemies()
	_refresh_ui()

func _start_round() -> void:
	_clear_enemies()
	mode = "classic"
	round_manager.reset()
	rules.start_round()
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("playing")

func _start_roguelike_run() -> void:
	mode = "roguelike"
	round_manager.start_run()
	_start_roguelike_round()

func _start_roguelike_round() -> void:
	# The run owns its wallet; the unchanged Snake model owns each fresh board.
	rules.start_round()
	enemy_director.start_round(round_manager.round_number, rules)
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("playing")

func _restart_current_mode() -> void:
	if mode == "roguelike":
		_start_roguelike_run()
	else:
		_start_round()

func _main_menu() -> void:
	_commit_color(false)
	round_manager.reset()
	mode = "classic"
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
				"play":
					if selected_mode == "roguelike":
						_start_roguelike_run()
					else:
						_start_round()
				"modes": _open_screen("modes")
				"scores":
					_refresh_scores()
					_open_screen("highscores")
				"settings": _open_screen("settings")
				"quit": get_tree().quit()
		"modes":
			if action.begins_with("mode:"):
				var next_mode: String = action.trim_prefix("mode:")
				if PreferencesScript.valid_game_mode(next_mode):
					selected_mode = next_mode
					preferences.save_game_mode(selected_mode)
					preferences_error = preferences.error_message
					_main_menu()
			elif action == "main":
				_main_menu()
		"pause":
			match action:
				"resume": _on_pause()
				"restart": _restart_current_mode()
				"main": _main_menu()
		"game_over":
			match action:
				"save": _save_score()
				"restart": _restart_current_mode()
				"main": _main_menu()
		"round_complete":
			if mode == "roguelike" and action == "next_round":
				if round_manager.start_next_round():
					_start_roguelike_round()
			elif action == "main":
				_main_menu()
		"victory":
			match action:
				"restart": _restart_current_mode()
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
	if mode != "classic":
		return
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
		if mode == "roguelike" and not round_manager.pause():
			return
		rules.toggle_pause()
		_open_screen("pause", true)
	elif screen == "pause":
		if mode == "roguelike" and not round_manager.resume():
			return
		rules.toggle_pause()
		_open_screen("playing", true)

func _on_back() -> void:
	if screen == "pause":
		_on_pause()
	elif screen == "skins":
		_open_screen("settings")
	elif screen in ["modes", "settings", "highscores", "game_over", "round_complete", "victory"]:
		_main_menu()

func _on_focus_exited() -> void:
	if screen == "playing":
		_on_pause()

func advance(seconds: float) -> void:
	if mode == "roguelike":
		_advance_roguelike(seconds)
		return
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

func _advance_roguelike(seconds: float) -> void:
	if screen != "playing" or round_manager.state != RoundManagerScript.State.RUNNING:
		return
	if not is_finite(seconds) or seconds <= 0.0:
		return
	# Resolve the first due movement chronologically against the deadline.
	# A step exactly at 00:00 belongs to the completed round and is not executed.
	var until_step: float = maxf(0.0, step_seconds() - elapsed)
	# Keep enemy actions in the same bounded simulation as Snake movement.
	# The round clock still consumes all real time; a stalled frame must not
	# silently skip an entire warning and execute multiple unseen attacks.
	var simulation_seconds: float = minf(seconds, step_seconds())
	if rules.phase == RulesScript.Phase.RUNNING and seconds >= until_step and until_step < round_manager.remaining_seconds:
		var before_step: float = minf(until_step, simulation_seconds)
		if _advance_enemy_interval(until_step, before_step):
			return
		elapsed = maxf(0.0, minf(seconds, step_seconds()) - until_step)
		var previous: Array[Vector2i] = rules.snake.cells.duplicate()
		var old_score: int = rules.score
		rules.step()
		_ensure_enemy_safe_food()
		board_view.advance_step(previous, rules)
		if rules.score == old_score + 1:
			round_manager.collect_apple()
			menus.pulse_score()
		if rules.phase == RulesScript.Phase.GAME_OVER:
			round_manager.fail_run()
			_open_screen("dying")
			board_view.present(rules, 1.0)
			board_view.start_death(death_duration)
			return
		if enemy_director.hits_snake(rules.snake.cells):
			_fail_from_enemy()
			return
		if _advance_enemy_interval(maxf(0.0, seconds - until_step), maxf(0.0, simulation_seconds - before_step)):
			return
	else:
		if rules.phase == RulesScript.Phase.RUNNING:
			elapsed += minf(seconds, step_seconds())
		# A filled board remains alive until its round's timer expires. It must
		# not become a classic full-board victory or stop the independent clock.
		if _advance_enemy_interval(seconds, simulation_seconds if rules.phase == RulesScript.Phase.RUNNING else 0.0):
			return
	_update_round_hud()
	_present_enemies()

func _advance_enemy_interval(real_seconds: float, simulation_seconds: float) -> bool:
	var simulated: float = minf(real_seconds, simulation_seconds)
	# Existing contact occurred before any time in this interval, even when
	# its end would also cross the round deadline.
	if enemy_director.hits_snake(rules.snake.cells):
		_fail_from_enemy()
		return true
	var consumed: float = 0.0
	while consumed < simulated:
		var slice: float = minf(simulated - consumed, round_manager.remaining_seconds)
		if enemy_director.enemy != null:
			# Resolve an enemy phase/move before a later deadline. Otherwise a
			# bomb exploding 1 ms before expiry could disappear without contact.
			slice = minf(slice, maxf(0.000000001, float(enemy_director.snapshot()["phase_left"])))
		if slice <= 0.0 or consumed + slice <= consumed:
			break
		round_manager.advance_time(slice)
		consumed += slice
		if _finish_timed_round():
			return true
		var events: Dictionary = enemy_director.advance_time(slice, rules)
		if bool(events.get("food_stolen", false)):
			_relocate_enemy_food()
		_ensure_enemy_safe_food()
		if bool(events.get("lethal", false)) or enemy_director.hits_snake(rules.snake.cells):
			_fail_from_enemy()
			return true
	round_manager.advance_time(maxf(0.0, real_seconds - consumed))
	return _finish_timed_round()

func _ensure_enemy_safe_food() -> void:
	if rules.phase == RulesScript.Phase.WON:
		return
	if rules.food == Vector2i(-1, -1) or enemy_director.reserved_cells().has(rules.food):
		_relocate_enemy_food()

func _relocate_enemy_food() -> void:
	var occupied: Array[Vector2i] = rules.snake.cells.duplicate()
	occupied.append_array(enemy_director.reserved_cells())
	var free: Array[Vector2i] = rules.board.free_cells(occupied)
	# If an almost full board has no safe food cell, wait for a free cell on
	# the next active tick. Enemy occupancy never grants a false full-board win.
	rules.food = free[_enemy_food_random.randi_range(0, free.size() - 1)] if not free.is_empty() else Vector2i(-1, -1)

func _fail_from_enemy() -> void:
	if screen != "playing" or mode != "roguelike":
		return
	rules.phase = RulesScript.Phase.GAME_OVER
	rules.clear_turns()
	round_manager.fail_run()
	_open_screen("dying")
	board_view.present(rules, 1.0)
	board_view.start_death(death_duration)

func _clear_enemies() -> void:
	enemy_director.clear()
	if is_instance_valid(enemy_view):
		enemy_view.clear()

func _present_enemies() -> void:
	if not is_instance_valid(enemy_view):
		return
	if mode == "roguelike" and screen in ["playing", "pause"]:
		enemy_view.present(enemy_director.snapshot(), background_id)
	else:
		enemy_view.clear()

func _finish_timed_round() -> bool:
	if round_manager.state not in [RoundManagerScript.State.ROUND_COMPLETE, RoundManagerScript.State.VICTORY]:
		return false
	rules.clear_turns()
	rules.phase = RulesScript.Phase.PAUSED
	board_view.present(rules, 1.0)
	_open_screen("victory" if round_manager.state == RoundManagerScript.State.VICTORY else "round_complete")
	return true

func _update_round_hud() -> void:
	if mode != "roguelike":
		return
	var data: Dictionary = context()
	var signature: String = "%s/%s/%s/%s" % [data["round_number"], data["time_text"], data["round_apples"], data["balance"]]
	if signature != _round_hud_signature:
		_round_hud_signature = signature
		menus.update_round_hud(data)

func _on_death_finished() -> void:
	if screen != "dying" or rules.phase != RulesScript.Phase.GAME_OVER:
		return
	if mode == "classic":
		_refresh_scores()
	_open_screen("game_over")

func _process(delta: float) -> void:
	if automatic_ticks:
		advance(0.0 if _ignore_frame_time else delta)
	_ignore_frame_time = false
	var alpha: float = elapsed / step_seconds() if screen in ["playing", "pause"] and rules.phase != RulesScript.Phase.WON else 1.0
	board_view.present(rules, alpha)
	_present_enemies()
