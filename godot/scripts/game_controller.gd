class_name SnakeGameController
extends Node
## Orchestration only: scenes, state transitions, fixed grid steps and storage.

const RulesScript = preload("res://scripts/core/snake_rules.gd")
const StoreScript = preload("res://scripts/data/score_store.gd")
const PreferencesScript = preload("res://scripts/data/preferences_store.gd")
const AppearanceCatalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const DisplayManagerScript = preload("res://scripts/presentation/display_manager.gd")
const RoundManagerScript = preload("res://scripts/roguelike/round_manager.gd")
const EnemyDirectorScript = preload("res://scripts/enemies/enemy_director.gd")
const EnemyViewScript = preload("res://scripts/presentation/enemy_view.gd")
const EnemyBalance = preload("res://scripts/enemies/enemy_balance.gd")
const BossBalance = preload("res://scripts/enemies/boss_balance.gd")
const HydraBalance = preload("res://scripts/enemies/hydra_balance.gd")
const ControlEffects = preload("res://scripts/roguelike/control_effects.gd")
const PowerUpManager = preload("res://scripts/powerups/power_up_manager.gd")
const AppleFlight = preload("res://scripts/roguelike/apple_flight.gd")
const BurrowState = preload("res://scripts/roguelike/burrow_state.gd")
# ROUND_TEST_TOOLS: temporary helper; remove this preload and the action hook.
const RoundTestTools = preload("res://scripts/dev/round_test_tools.gd")
const STEP_SECONDS := {"easy": 0.18, "normal": 0.12, "hard": 0.075}

@export var database_path: String = "user://highscores.sqlite3"
@export var import_legacy_scores: bool = true
@export var legacy_path_override: String = ""
@export var automatic_ticks: bool = true
@export var preferences_path: String = "user://appearance.cfg"
@export var display_preferences_path: String = "user://display.cfg"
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
var power_up_manager = PowerUpManager.new()
var apple_flight = AppleFlight.new()
var burrow = BurrowState.new()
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
var gravity_active: bool = false
var control_effects = ControlEffects.new()
var frost_remaining: float:
	get: return control_effects.frost_remaining
	set(value): control_effects.frost_remaining = value
var web_remaining: float:
	get: return control_effects.web_remaining
	set(value): control_effects.web_remaining = value
var _store_ready: bool = false
var _ignore_frame_time: bool = false
var display_transform := Transform2D.IDENTITY
var display_manager
var responsive_geometry: Dictionary = {}
var _display_focus_guard_until: int = 0
var _display_focus_check_pending: bool = false
var boss_intro_remaining: float = 0.0
var _pause_return_screen: String = "playing"
var _boss_finish_remaining: float = 0.0
var _boss_finish_snapshot: Dictionary = {}
var _shop_closing: bool = false
var _shop_exit_session: int = -1

func _ready() -> void:
	_enemy_food_random.randomize()
	power_up_manager.register_run_power_ups()
	enemy_view = EnemyViewScript.new()
	enemy_view.name = "Enemies"
	board_view.add_child(enemy_view)
	router.direction_requested.connect(_on_direction)
	router.burrow_requested.connect(_on_burrow)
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
	display_manager = DisplayManagerScript.new()
	add_child(display_manager)
	display_manager.changed.connect(_on_display_changed)
	# Automated scene fixtures disable automatic ticks; they never read or
	# write the player's display settings or switch the real desktop window.
	display_manager.initialize(get_window() if automatic_ticks else null, display_preferences_path)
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
	var gameplay: bool = screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause", "dying", "game_over", "round_complete", "victory"]
	display_transform = Layout.fit_transform(physical_size) if gameplay else Layout.menu_transform(physical_size)
	responsive_geometry = Layout.responsive_geometry(physical_size, _is_boss_round())
	world_environment.transform = display_transform
	board_view.transform = responsive_geometry["board_transform"] if gameplay else display_transform * Transform2D(0.0, Layout.CONTENT_ORIGIN)
	interface_layer.transform = display_transform
	board_view.set_display_scale(board_view.transform.x.x)
	var ui_board: Rect2 = responsive_geometry["board"] if gameplay else Layout.BOARD_RECT
	world_environment.set_geometry(Layout.canvas_rect(physical_size, display_transform),
		Rect2(ui_board.position + Layout.CONTENT_ORIGIN, ui_board.size))
	var menu_canvas: Rect2 = Layout.canvas_rect(physical_size, display_transform)
	menu_canvas.position -= Layout.CONTENT_ORIGIN
	menus.set_viewport_layout(menu_canvas, ui_board)

func _on_display_changed() -> void:
	_apply_display_layout()
	if screen == "graphics":
		_refresh_ui()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		if is_instance_valid(display_manager):
			_display_focus_guard_until = Time.get_ticks_msec() + 300
			display_manager.toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif screen in ["boss_intro", "boss_finish", "final_boss_finish"] and event is InputEventKey and event.pressed and not event.echo:
		if screen == "boss_intro" and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			activate("skip_boss_intro")
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ESCAPE, KEY_P]:
			_on_pause()
			get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	_commit_color(false)
	if is_instance_valid(display_manager):
		display_manager.shutdown()
	store.close()

func step_seconds() -> float:
	return float(STEP_SECONDS.get(difficulty, 0.12))

func movement_step_seconds() -> float:
	# A contact-derived multiplier has one owner and cannot accumulate. The
	# original difficulty interval remains available to every earlier actor.
	return step_seconds() / EnemyBalance.GRAVITY_SPEED_FACTOR if mode == "roguelike" and gravity_active else step_seconds()

func _set_gravity_active(active: bool) -> void:
	if gravity_active == active:
		return
	var previous_interval: float = movement_step_seconds()
	gravity_active = active
	# Preserve progress along the current raster edge, including activation
	# and expiry between two steps. Never edit or replay the input queue.
	elapsed *= movement_step_seconds() / previous_interval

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
	if mode == "roguelike":
		data["shop"] = power_up_manager.shop_snapshot()
		data["abilities"] = _ability_snapshot()
	if _is_boss_round():
		var boss_phase: int = 1 if round_manager.remaining_seconds > 40.0 else (2 if round_manager.remaining_seconds > 20.0 else 3)
		data.merge({"boss_name": "CHAOS-HYDRA" if _is_hydra_round() else "MASCHINENWURM", "boss_phase": boss_phase,
			"boss_title": "FINAL BOSS" if _is_hydra_round() else "BOSS",
			"boss_phase_labels": ["ERWACHEN", "CHAOS", "TOTALES CHAOS"] if _is_hydra_round() else ["JÄGER", "LASER", "ÜBERLASTUNG"],
			"boss_progress": clampf(round_manager.remaining_seconds / _boss_duration_seconds(), 0.0, 1.0),
			"boss_intro_progress": 1.0 - boss_intro_remaining / _boss_intro_seconds(),
			"final_boss_victory": _is_hydra_round() and round_manager.state == RoundManagerScript.State.VICTORY})
	if is_instance_valid(display_manager):
		data.merge(display_manager.snapshot())
	return data

func _is_machine_worm_round() -> bool:
	return mode == "roguelike" and round_manager.round_number == BossBalance.ROUND_NUMBER

func _is_hydra_round() -> bool:
	return mode == "roguelike" and round_manager.round_number == HydraBalance.ROUND_NUMBER

func _is_boss_round() -> bool:
	return _is_machine_worm_round() or _is_hydra_round()

func _boss_intro_seconds() -> float:
	return HydraBalance.INTRO_SECONDS if _is_hydra_round() else BossBalance.INTRO_SECONDS

func _boss_finish_seconds() -> float:
	return HydraBalance.FINISH_SECONDS if _is_hydra_round() else BossBalance.FINISH_SECONDS

func _boss_duration_seconds() -> float:
	return HydraBalance.DURATION_SECONDS if _is_hydra_round() else BossBalance.DURATION_SECONDS

func _refresh_ui() -> void:
	menus.show_screen(screen, context())
	_round_hud_signature = ""

func _open_screen(next: String, preserve_motion: bool = false) -> void:
	if next not in ["playing", "pause"]:
		_cancel_apple_flight()
	screen = next
	if not preserve_motion:
		elapsed = 0.0
	_ignore_frame_time = true
	message = ""
	message_error = false
	router.playing = screen == "playing"
	router.paused = screen == "pause"
	board_view.visible = screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause", "dying", "game_over", "round_complete", "victory"]
	board_view.animate_effects = screen in ["playing", "dying"]
	board_view.set_animations_paused(screen not in ["playing", "dying"])
	enemy_view.set_animations_paused(screen not in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "dying"])
	menus.set_animations_paused(screen == "pause")
	world_environment.set_suspended(screen in ["pause", "game_over", "round_complete", "boss_finish", "final_boss_finish", "shop", "victory"])
	if screen not in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause"]:
		_clear_enemies()
	_present_enemies()
	_refresh_ui()
	_apply_display_layout()

func _start_round() -> void:
	_clear_enemies()
	_reset_power_up_run()
	mode = "classic"
	round_manager.reset()
	rules.golden_chance = 0.0
	rules.start_round()
	burrow.reset(0, rules.snake.cells.size())
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("playing")

func _start_roguelike_run() -> void:
	mode = "roguelike"
	_reset_power_up_run()
	round_manager.start_run()
	_start_roguelike_round()

func _start_roguelike_round() -> void:
	# The run owns its wallet; the unchanged Snake model owns each fresh board.
	_clear_enemy_status()
	_clear_boss_presentation()
	_cancel_apple_flight()
	rules.golden_chance = power_up_manager.golden_apple_chance()
	rules.start_round()
	burrow.reset(power_up_manager.burrow_level(), rules.snake.cells.size())
	_sync_burrow_rules()
	enemy_director.player_step_seconds = step_seconds()
	enemy_director.start_round(round_manager.round_number, rules)
	power_up_manager.on_round_started(round_manager.round_number)
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_present_power_ups()
	if _is_boss_round():
		boss_intro_remaining = _boss_intro_seconds()
		rules.clear_turns()
		_open_screen("boss_intro")
	else:
		_open_screen("playing")

func _clear_boss_presentation() -> void:
	boss_intro_remaining = 0.0
	_boss_finish_remaining = 0.0
	_boss_finish_snapshot.clear()
	_pause_return_screen = "playing"

func _advance_boss_intro(seconds: float) -> void:
	if screen != "boss_intro" or not is_finite(seconds) or seconds <= 0.0:
		return
	boss_intro_remaining = maxf(0.0, boss_intro_remaining - seconds)
	menus.update_boss_intro(1.0 - boss_intro_remaining / _boss_intro_seconds())
	_present_enemies()
	if boss_intro_remaining <= 0.000000001:
		_begin_boss_fight()

func _begin_boss_fight() -> void:
	if screen != "boss_intro" or not _is_boss_round():
		return
	boss_intro_remaining = 0.0
	rules.clear_turns()
	enemy_director.begin_boss_fight(rules)
	_ensure_enemy_safe_food()
	board_view.reset_visuals(rules)
	_present_power_ups()
	_open_screen("playing")

func _restart_current_mode() -> void:
	if mode == "roguelike":
		_start_roguelike_run()
	else:
		_start_round()

func _main_menu() -> void:
	_commit_color(false)
	_reset_power_up_run()
	round_manager.reset()
	mode = "classic"
	rules.phase = RulesScript.Phase.MENU
	rules.clear_turns()
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("main")

func _reset_power_up_run() -> void:
	burrow.reset()
	rules.segment_underground.clear()
	_cancel_apple_flight()
	_shop_closing = false
	_shop_exit_session = -1
	power_up_manager.reset_run()

func _open_shop() -> void:
	if mode != "roguelike" or round_manager.state != RoundManagerScript.State.ROUND_COMPLETE:
		return
	if screen == "shop":
		return
	# One manager session owns the fixed offers and the existing run wallet.
	# Clearing presentation before opening removes even harmless boss remnants.
	power_up_manager.open_shop(round_manager.round_number, round_manager.wallet)
	_shop_closing = false
	_shop_exit_session = -1
	_open_screen("shop")

func _buy_shop_offer(session_id: int, slot: int) -> void:
	if screen != "shop" or mode != "roguelike" or _shop_closing:
		return
	power_up_manager.purchase(session_id, slot)
	menus.update_shop_context(context())

func _leave_shop() -> void:
	if screen != "shop" or mode != "roguelike" or _shop_closing or round_manager.state != RoundManagerScript.State.ROUND_COMPLETE:
		return
	var session: Dictionary = power_up_manager.shop_snapshot()
	if not bool(session.get("active", false)):
		return
	_shop_closing = true
	_shop_exit_session = int(session["session_id"])
	var finished: Callable = _finish_shop_exit.bind(_shop_exit_session)
	if not menus.close_shop(finished):
		finished.call()

func _finish_shop_exit(session_id: int) -> void:
	# A delayed UI callback must never start a round after Main/restart/reset.
	if screen != "shop" or not _shop_closing or session_id != _shop_exit_session:
		return
	if not power_up_manager.close_shop(session_id):
		_shop_closing = false
		return
	_shop_closing = false
	_shop_exit_session = -1
	if round_manager.start_next_round():
		_start_roguelike_round()

func activate(action: String) -> void:
	# ROUND_TEST_TOOLS
	if RoundTestTools.handle_action(self, action):
		return
	# Native buttons emit identifiers; screen checks also reject stale events.
	match screen:
		"boss_finish", "final_boss_finish":
			if action == "pause":
				_on_pause()
		"boss_intro":
			if action == "skip_boss_intro":
				_begin_boss_fight()
			elif action == "pause":
				_on_pause()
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
		"shop":
			if action == "next_round":
				_leave_shop()
			elif action.begins_with("shop_buy:"):
				var parts: PackedStringArray = action.split(":")
				if parts.size() == 3 and parts[1].is_valid_int() and parts[2].is_valid_int():
					_buy_shop_offer(int(parts[1]), int(parts[2]))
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
		"graphics":
			if action == "settings":
				_open_screen("settings")
			elif action.begins_with("display_mode:"):
				display_manager.set_mode(action.trim_prefix("display_mode:"))
			elif action.begins_with("resolution:"):
				var dimensions: PackedStringArray = action.trim_prefix("resolution:").split("x")
				if dimensions.size() == 2 and dimensions[0].is_valid_int() and dimensions[1].is_valid_int():
					display_manager.set_resolution(Vector2i(int(dimensions[0]), int(dimensions[1])))
			elif action in ["vsync:on", "vsync:off"]:
				display_manager.set_vsync(action == "vsync:on")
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
			elif action == "graphics":
				_commit_color(false)
				_open_screen("graphics")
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
		if mode == "roguelike":
			control_effects.request_turn(rules, direction)
		else:
			rules.request_turn(direction)


func _on_burrow() -> void:
	if mode != "roguelike" or screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or round_manager.state != RoundManagerScript.State.RUNNING:
		return
	burrow.configure(power_up_manager.burrow_level(), rules.snake.cells.size())
	if not burrow.activate(rules.snake.cells): return
	# Surface statuses cannot slow or bind the underground head. Keep accepted
	# turns in the one existing queue; only retire their surface delay metadata.
	control_effects.clear_surface_status()
	_set_gravity_active(false)
	_sync_burrow_rules()
	_present_power_ups()
	_update_round_hud()

func _on_pause() -> void:
	if screen in ["boss_finish", "final_boss_finish"]:
		# The round is already complete; pause only its harmless presentation.
		_pause_return_screen = screen
		_open_screen("pause", true)
	elif screen == "pause" and _pause_return_screen in ["boss_finish", "final_boss_finish"]:
		_open_screen(_pause_return_screen, true)
	elif screen in ["playing", "boss_intro"]:
		_pause_return_screen = screen
		if mode == "roguelike" and not round_manager.pause():
			return
		rules.toggle_pause()
		control_effects.clear_pending(rules)
		_open_screen("pause", true)
	elif screen == "pause":
		if mode == "roguelike" and not round_manager.resume():
			return
		rules.toggle_pause()
		_open_screen(_pause_return_screen, true)

func _on_back() -> void:
	if screen in ["pause", "boss_intro", "boss_finish", "final_boss_finish"]:
		_on_pause()
	elif screen in ["skins", "graphics"]:
		_open_screen("settings")
	elif screen in ["modes", "settings", "highscores", "game_over", "round_complete", "shop", "victory"]:
		_main_menu()

func _on_focus_exited() -> void:
	if screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish"]:
		if Time.get_ticks_msec() < _display_focus_guard_until:
			# Native mode changes may briefly recreate/focus the window. Recheck
			# real focus afterwards; an actual switch to another app still pauses.
			if not _display_focus_check_pending:
				_display_focus_check_pending = true
				_check_focus_after_display_change()
		else:
			_on_pause()

func _check_focus_after_display_change() -> void:
	while Time.get_ticks_msec() < _display_focus_guard_until:
		await get_tree().create_timer(0.1).timeout
	_display_focus_check_pending = false
	if screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish"] and not get_window().has_focus():
		_on_pause()

func advance(seconds: float) -> void:
	if screen == "boss_intro":
		_advance_boss_intro(seconds)
		return
	if screen in ["boss_finish", "final_boss_finish"]:
		if is_finite(seconds) and seconds > 0.0:
			_boss_finish_remaining = maxf(0.0, _boss_finish_remaining - seconds)
			if _boss_finish_remaining <= 0.000000001:
				if screen == "final_boss_finish":
					_open_screen("victory")
				else:
					_open_shop()
			else:
				_present_enemies()
		return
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
	rules.golden_chance = power_up_manager.golden_apple_chance()
	_apply_enemy_status()
	# The clock consumes full real time. Movement and enemy attacks retain the
	# one-step hitch cap; web hold/immunity also consume the real-time remainder.
	var simulation: float = minf(seconds, movement_step_seconds()) if rules.phase == RulesScript.Phase.RUNNING else 0.0
	var consumed: float = 0.0
	var moved: bool = false
	var gravity_in_frame: bool = gravity_active
	if enemy_director.hits_snake(rules.enemy_contact_cells()):
		if _fail_from_enemy(): return
	_apply_enemy_pickups()
	_try_claim_magnet_food()
	while consumed < simulation:
		var slice: float = minf(simulation - consumed, round_manager.remaining_seconds)
		if not moved and not control_effects.movement_stopped():
			slice = minf(slice, maxf(0.0, movement_step_seconds() - elapsed))
		if enemy_director.enemy != null:
			slice = minf(slice, maxf(0.000000001, float(enemy_director.snapshot()["phase_left"])))
		if frost_remaining > 0.0:
			slice = minf(slice, frost_remaining)
		if web_remaining > 0.0:
			slice = minf(slice, web_remaining)
		slice = minf(slice, power_up_manager.next_effect_boundary())
		slice = minf(slice, burrow.next_boundary())
		if slice > 0.0:
			var was_stopped: bool = control_effects.movement_stopped()
			var timed_emergence: bool = _advance_power_up_time(slice)
			round_manager.advance_time(slice)
			consumed += slice
			# At exactly 00:00 the completed round owns the boundary.
			if _finish_timed_round():
				return
			if timed_emergence and _check_burrow_emergence(): return
			if not was_stopped:
				elapsed += slice
			_advance_enemy_status(slice)
			enemy_director.player_step_seconds = step_seconds()
			var previous_food: Vector2i = rules.food
			var events: Dictionary = enemy_director.advance_time(slice, rules, _round_elapsed_seconds(), was_stopped, power_up_manager.can_absorb("enemy"))
			if bool(events.get("food_stolen", false)):
				_present_enemies()
				enemy_view.play_food_feedback(previous_food)
				_relocate_enemy_food(true)
			_ensure_enemy_safe_food()
			if bool(events.get("lethal", false)) or enemy_director.hits_snake(rules.enemy_contact_cells()):
				if _fail_from_enemy(): return
			_apply_enemy_pickups()
			_apply_enemy_status()
		if not moved and not control_effects.movement_stopped() and elapsed + 0.000000001 >= movement_step_seconds():
			elapsed = maxf(0.0, elapsed - movement_step_seconds())
			moved = true
			var previous: Array[Vector2i] = rules.snake.cells.duplicate()
			var old_score: int = rules.score
			var step_result: Dictionary = control_effects.step(rules, {
				"wall_portal": power_up_manager.portal_available(),
				"self_protection": power_up_manager.can_absorb("self"),
				"underground": burrow.active})
			var emerged: bool = false
			if rules.phase != RulesScript.Phase.GAME_OVER and not bool(step_result.get("self_blocked", false)):
				emerged = burrow.after_move(previous, rules.snake.cells)
				_sync_burrow_rules()
			if bool(step_result.get("portal_used", false)):
				power_up_manager.use_portal()
				board_view.play_portal(step_result["from"], step_result["to"], rules.snake.direction)
			if bool(step_result.get("self_blocked", false)):
				var shield_hit: Dictionary = power_up_manager.absorb_collision("self")
				if bool(shield_hit.get("consumed", false)): board_view.play_shield_effect("hit")
			_ensure_enemy_safe_food()
			if bool(step_result.get("self_blocked", false)):
				board_view.hold_grid_pose(rules)
			else:
				board_view.advance_step(previous, rules, int(step_result.get("apple_value", 0)))
			if rules.score == old_score + 1:
				round_manager.collect_apple(int(step_result.get("apple_value", 1)))
				menus.pulse_score()
			if rules.phase == RulesScript.Phase.GAME_OVER:
				round_manager.fail_run()
				power_up_manager.on_round_ended(round_manager.round_number)
				_open_screen("dying")
				board_view.present(rules, 1.0)
				board_view.start_death(death_duration)
				return
			if emerged and _check_burrow_emergence(): return
			if enemy_director.hits_snake(rules.enemy_contact_cells()):
				if _fail_from_enemy(): return
			_apply_enemy_pickups()
			_apply_enemy_status()
		elif slice <= 0.0:
			break
		gravity_in_frame = gravity_in_frame or gravity_active
		if moved and gravity_in_frame:
			# Entering a faster field after the frame's one allowed Snake step
			# must not bank multiple future steps during a slow/stalled frame.
			elapsed = minf(elapsed, movement_step_seconds())
	var timed_emergence: bool = _advance_power_up_time(minf(maxf(0.0, seconds - consumed), round_manager.remaining_seconds))
	round_manager.advance_time(maxf(0.0, seconds - consumed))
	if _finish_timed_round():
		return
	if timed_emergence and _check_burrow_emergence(): return
	# No Snake catch-up after a stalled frame, but the promised hold duration
	# still consumes the full active time counted by the round clock.
	control_effects.advance_web_time(maxf(0.0, seconds - consumed))
	enemy_director.synchronize_round_time(_round_elapsed_seconds(), rules)
	_advance_magnet(minf(seconds, 0.10))
	_update_round_hud()
	_present_enemies()
	_present_power_ups()


func _advance_power_up_time(seconds: float) -> bool:
	if power_up_manager.advance_gameplay(seconds):
		board_view.play_shield_effect("recharge")
	var emerged: bool = burrow.advance_time(seconds, rules.snake.cells)
	if emerged: _sync_burrow_rules()
	return emerged


func _present_power_ups() -> void:
	board_view.set_burrow_state(burrow.snapshot() if mode == "roguelike" else {})
	board_view.set_power_up_state(_ability_snapshot() if mode == "roguelike" else {})


func _ability_snapshot() -> Dictionary:
	var result: Dictionary = power_up_manager.ability_snapshot()
	result.merge(burrow.hud_snapshot(), true)
	return result


func _sync_burrow_rules() -> void:
	rules.segment_underground.assign(burrow.depths if burrow.level > 0 else [])
	if is_instance_valid(board_view): board_view.set_burrow_state(burrow.snapshot())


func _check_burrow_emergence() -> bool:
	var head_only: Array[Vector2i] = [rules.snake.head]
	if enemy_director.hits_snake(head_only):
		return _fail_from_enemy(true)
	return false


func _try_claim_magnet_food() -> void:
	if burrow.active: return
	if apple_flight.active or rules.food_in_flight or rules.food == Vector2i(-1, -1): return
	var radius: float = power_up_manager.magnet_radius()
	if radius <= 0.0 or Vector2(rules.food).distance_to(Vector2(rules.snake.head)) > radius: return
	var claimed: Dictionary = rules.claim_food()
	if claimed.is_empty(): return
	var origin: Vector2 = Layout.BOARD_RECT.position + (Vector2(claimed.cell) + Vector2(0.5, 0.5)) * Layout.CELL_SIZE
	apple_flight.start(origin, bool(claimed.golden))
	board_view.set_apple_flight(apple_flight.snapshot())


func _advance_magnet(seconds: float) -> void:
	if screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or burrow.active: return
	board_view.present(rules, elapsed / movement_step_seconds())
	_try_claim_magnet_food()
	if not apple_flight.active: return
	var head: Vector2 = board_view.visual_positions()[0]
	var golden: bool = apple_flight.golden
	if apple_flight.advance(seconds, head, Layout.CELL_SIZE, movement_step_seconds()):
		var value: int = rules.collect_claimed_food()
		if value > 0:
			round_manager.collect_apple(value)
			board_view.play_apple_collection(golden)
			menus.pulse_score()
			_ensure_enemy_safe_food()
	board_view.set_apple_flight(apple_flight.snapshot())
	board_view.present(rules, elapsed / movement_step_seconds())


func _cancel_apple_flight() -> void:
	apple_flight.reset()
	rules.cancel_food_flight()
	if is_instance_valid(board_view): board_view.set_apple_flight({})

func _round_elapsed_seconds() -> float:
	return round_manager.Schedule.duration_for(round_manager.round_number) - round_manager.remaining_seconds

func _advance_enemy_status(seconds: float) -> void:
	control_effects.advance_time(seconds, rules)

func _apply_enemy_status() -> void:
	if mode == "roguelike" and screen == "playing" and rules.phase == RulesScript.Phase.RUNNING:
		if burrow.active: return
		var was_stopped: bool = control_effects.movement_stopped()
		var contacts: Dictionary = enemy_director.status_at(rules.snake.head)
		_set_gravity_active(bool(contacts.get("gravity", false)))
		control_effects.apply_contacts(rules, contacts)
		if not was_stopped and control_effects.movement_stopped():
			board_view.hold_grid_pose(rules)

func _clear_enemy_status() -> void:
	control_effects.clear(rules)
	_set_gravity_active(false)

func _apply_enemy_pickups() -> void:
	if mode != "roguelike" or screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or burrow.active:
		return
	var contact: Dictionary = enemy_director.resolve_head_contact(rules)
	var penalty: int = int(contact.get("apple_penalty", 0))
	if penalty > 0:
		# The actor removes the decoy before reporting it. Repeated checks in the
		# same frame cannot charge again, and the existing wallet rejects overdrafts.
		round_manager.wallet.try_spend(penalty)
		_update_round_hud()

func _ensure_enemy_safe_food() -> void:
	if rules.phase == RulesScript.Phase.WON or rules.food_in_flight:
		return
	if rules.food == Vector2i(-1, -1) or enemy_director.reserved_cells().has(rules.food):
		_relocate_enemy_food()

func _relocate_enemy_food(new_apple: bool = false) -> void:
	if rules.food_in_flight: return
	var occupied: Array[Vector2i] = rules.snake.cells.duplicate()
	occupied.append_array(enemy_director.reserved_cells())
	var free: Array[Vector2i] = rules.board.free_cells(occupied)
	# If an almost full board has no safe food cell, wait for a free cell on
	# the next active tick. Enemy occupancy never grants a false full-board win.
	rules.place_food(free, new_apple or rules.food == Vector2i(-1, -1))

func _fail_from_enemy(ignore_shield: bool = false) -> bool:
	if screen != "playing" or mode != "roguelike":
		return false
	var shield_hit: Dictionary = {"blocked": false} if ignore_shield else power_up_manager.absorb_collision("enemy")
	if bool(shield_hit.get("blocked", false)):
		if bool(shield_hit.get("consumed", false)): board_view.play_shield_effect("hit")
		_present_power_ups()
		return false
	var impacts: Array[Vector2i] = []
	for segment in rules.enemy_contact_cells():
		var one_cell: Array[Vector2i] = [segment]
		if enemy_director.hits_snake(one_cell):
			impacts.append(segment)
	if impacts.is_empty():
		impacts.append(rules.snake.head)
	rules.phase = RulesScript.Phase.GAME_OVER
	rules.clear_turns()
	round_manager.fail_run()
	power_up_manager.on_round_ended(round_manager.round_number)
	_open_screen("dying")
	enemy_view.play_collision_feedback(impacts)
	board_view.present(rules, 1.0)
	board_view.start_death(death_duration)
	return true

func _clear_enemies() -> void:
	_clear_enemy_status()
	_clear_boss_presentation()
	enemy_director.clear()
	if is_instance_valid(enemy_view):
		enemy_view.clear()

func _present_enemies() -> void:
	if not is_instance_valid(enemy_view):
		return
	var finish_visible: bool = screen in ["boss_finish", "final_boss_finish"] or (screen == "pause" and _pause_return_screen in ["boss_finish", "final_boss_finish"])
	if finish_visible and _boss_finish_remaining > 0.0 and not _boss_finish_snapshot.is_empty():
		var snapshot: Dictionary = _boss_finish_snapshot.duplicate(true)
		snapshot["finish_progress"] = 1.0 - _boss_finish_remaining / _boss_finish_seconds()
		for actor in snapshot.get("actors", []):
			actor["finish_progress"] = snapshot["finish_progress"]
		enemy_view.present(snapshot, background_id)
	elif mode == "roguelike" and screen in ["playing", "boss_intro", "pause"]:
		var snapshot: Dictionary = enemy_director.snapshot()
		# Public phase_left is the earliest attack/field boundary. Presentation
		# needs the actor's movement clock, without changing that scheduling API.
		var actor_states: Array = snapshot.get("actors", [])
		for index in range(mini(actor_states.size(), enemy_director.actors.size())):
			actor_states[index]["_motion"] = {"left": float(enemy_director.actors[index].phase_left)}
		if _is_boss_round():
			snapshot["intro_progress"] = 1.0 - boss_intro_remaining / _boss_intro_seconds()
			for actor in snapshot.get("actors", []):
				actor["intro_progress"] = snapshot["intro_progress"]
		enemy_view.present(snapshot, background_id)
	elif screen != "dying":
		enemy_view.clear()

func _finish_timed_round() -> bool:
	if round_manager.state not in [RoundManagerScript.State.ROUND_COMPLETE, RoundManagerScript.State.VICTORY]:
		return false
	if screen != "playing":
		return false
	rules.clear_turns()
	rules.phase = RulesScript.Phase.PAUSED
	board_view.present(rules, 1.0)
	power_up_manager.on_round_ended(round_manager.round_number)
	var finished_boss: Dictionary = {}
	if _is_boss_round() and enemy_director.enemy != null:
		enemy_director.enemy.finish()
		finished_boss = enemy_director.snapshot()
	if _is_hydra_round():
		# All model hazards end at 00:00. Only a bounded visual pose remains;
		# the manager stays VICTORY throughout the dissolving finale and pause.
		_clear_enemies()
		_boss_finish_snapshot = finished_boss
		_boss_finish_remaining = HydraBalance.FINISH_SECONDS
		_open_screen("final_boss_finish")
		return true
	if _is_machine_worm_round() and not finished_boss.is_empty():
		_clear_enemies()
		_boss_finish_snapshot = finished_boss
		_boss_finish_remaining = BossBalance.FINISH_SECONDS
		_open_screen("boss_finish")
	else:
		_open_shop()
	return true

func _update_round_hud() -> void:
	if mode != "roguelike":
		return
	var data: Dictionary = context()
	if _is_boss_round():
		menus.update_round_hud(data)
		return
	var signature: String = "%s/%s/%s/%s/%s" % [data["round_number"], data["time_text"], data["round_apples"], data["balance"], str(data.get("abilities", {}))]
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
	var alpha: float = elapsed / movement_step_seconds() if screen in ["playing", "pause"] and rules.phase != RulesScript.Phase.WON else 1.0
	board_view.present(rules, alpha)
	_present_enemies()
