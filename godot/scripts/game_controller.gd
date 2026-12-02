class_name SnakeGameController
extends Node
## Orchestration only: scenes, state transitions, fixed grid steps and storage.

const RulesScript = preload("res://scripts/core/snake_rules.gd")
const AudioManagerScript = preload("res://scripts/audio/audio_manager.gd")
const GravityCheckpoint = preload("res://scripts/roguelike/gravity_checkpoint.gd")
const RunCheckpoint = preload("res://scripts/data/run_checkpoint_store.gd")
const RunStatistics = preload("res://scripts/roguelike/run_statistics.gd")
const Achievements = preload("res://scripts/roguelike/achievements.gd")
const Characters = preload("res://scripts/roguelike/character_catalog.gd")
const RiskEvents = preload("res://scripts/roguelike/risk_events.gd")
var risk_events = RiskEvents.new()
var _sandbox_event := ""
const Profiles = preload("res://scripts/data/player_profiles.gd")
var active_profile: String = Profiles.PROGRESS
var _profile_generation: int = 0
var _profile_error: String = ""
var _profile_reset_pending: bool = false
var _checkpoint_base_path: String = ""
var selected_character_id: String = Characters.DEFAULT
var run_character_id: String = Characters.DEFAULT
var achievements = Achievements.new()
var _achievement_save_timer: Timer
var run_statistics = RunStatistics.new()
var _statistics_error: String = ""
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
const AbilityCatalog = preload("res://scripts/powerups/active_ability_catalog.gd")
const AppleFlight = preload("res://scripts/roguelike/apple_flight.gd")
const BurrowState = preload("res://scripts/roguelike/burrow_state.gd")
const MovementHistory = preload("res://scripts/roguelike/movement_history.gd")
const GhostSnake = preload("res://scripts/roguelike/ghost_snake.gd")
const SandboxState = preload("res://scripts/dev/sandbox_state.gd")
const STEP_SECONDS := preload("res://scripts/enemies/enemy_difficulty.gd").PLAYER_STEP_SECONDS
const EXTREME_PLAYER_SPEED: float = 1.30 # Own factor; multiplies with sprint, gravity, events.

@export var run_checkpoint_path: String = ""
@export var audio_preferences_path: String = ""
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
var movement_history = MovementHistory.new()
var ghost_snake = GhostSnake.new()
var _rewind_trails: Array = []
var enemy_view
var _enemy_food_random := RandomNumberGenerator.new()
var sandbox = SandboxState.new()
var _sandbox_in_session: bool = false
var _sandbox_return_screen: String = ""
var mode: String = "classic"
var selected_mode: String = "classic"
var _round_hud_signature: String = ""
var skin_id: String = "classic"
var _gravity_clock := 0.0
var _gravity_turn := 0
var _gravity_caster: SnakeGravityCoreEnemy
enum GravityPhase { IDLE, WARNING, TRANSFERRING, CLOSING }
var _gravity_phase := GravityPhase.IDLE
var _gravity_target := Vector2i(-1, -1)
var _gravity_entry := Vector2i(-1, -1)
var _gravity_closing_left := 0.0
var _gravity_retry_left := 0.0
var _run_background := ""
var background_id: String = "classic"
var snake_color: Color = Color("47ca91")
var background_animations: bool = true
var skin_effects: bool = true
var music_sync_effects: bool = true
var _last_rhythm: Dictionary = {}
var _enemy_presentation_serial: int = 0
var _round_hud_abilities: Dictionary = {}
var _color_preview_dirty: bool = false
var _color_refresh_queued: bool = false
var preferences_error: String = ""
const AutoAbilities = preload("res://scripts/roguelike/auto_abilities.gd")
var _auto_elapsed: float = 0.0
var skin_page: String = "gallery"
var keybind_message: String = ""
var screen: String = "main"
var difficulty: String = "normal"
var _new_run_select_difficulty := false
var _pending_run_difficulty := "normal"
var _hud_owned_levels: Dictionary = {}
var _hud_owned_items: Dictionary = {}
var _ghost_steps_in_frame: int = 2
var _magnet_seconds_in_frame: float = 0.10
var _sandbox_previous_difficulty: String = ""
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
var run_checkpoint
var _checkpoint_preview: Dictionary = {}
var _checkpoint_error: String = ""
var _checkpoint_enabled_run: bool = false
var _new_run_confirmation_pending: bool = false
var _shrink_apple_count := 0
var _extension_apples := 0
var _combo_left := 0.0
var _interest_round := 0
var _round_initial_extra: int = 0
const SHOP_ENTRY_LOCK_SECONDS: float = 0.5
var _shop_unlock_at_usec: int = 0
var _shop_lock_presented: bool = false
var _shop_closing: bool = false
var _shop_exit_session: int = -1
var audio_manager
var _quitting := false
var _previous_auto_quit := true
var _audio_return_screen: String = "settings"
var _death_audio_played: bool = false
const AUDIO_WORLDS := {"classic": "cyber", "garden": "jungle", "starlight": "space", "paper": "retro", "dusk": "volcano", "lagoon": "underwater"}
const RHYTHM_OFF := {"active": false}
const AUDIO_EFFECTS := {"frost_wave": "frost", "time_slow": "slow", "shock_wave": "shock", "rewind": "rewind", "predator": "predator", "ghost_summon": "double", "phoenix": "phoenix", "shield": "shield", "portal": "portal", "apple_grow": "apple_breeder", "black_implode": "black_hole", "enemy_destroyed": "enemy_destroyed", "galactic_enemy": "enemy_destroyed", "galactic_boss": "boss_destroyed", "cosmic_collect": "cosmic"}

var extended = preload("res://scripts/roguelike/extended_run_effects.gd").new()
var ability_pack = preload("res://scripts/roguelike/ability_pack_state.gd").new()

func _ready() -> void:
	_previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_request_quit)
	ability_pack.rng.randomize()
	board_view.ability_pack = ability_pack
	ability_pack.enemy_blast_hit.connect(func(at: Vector2i): board_view.play_ability_effect("enemy_destroyed", at))
	ability_pack.activated.connect(_on_pack_activated)
	audio_manager = AudioManagerScript.new()
	audio_manager.name = "AudioManager"
	audio_manager.automatic_processing = automatic_ticks
	add_child(audio_manager)
	audio_manager.configure(audio_preferences_path if not audio_preferences_path.is_empty() else ("user://audio.cfg" if automatic_ticks else database_path + ".audio.cfg"))
	board_view.audio_effect_requested.connect(_on_audio_effect)
	menus.ui_sound_requested.connect(_sfx)
	_enemy_food_random.randomize()
	power_up_manager.register_run_power_ups()
	enemy_view = EnemyViewScript.new()
	enemy_view.name = "Enemies"
	enemy_view.projectile_grazed.connect(board_view.floor_impact)
	board_view.add_child(enemy_view)
	router.direction_requested.connect(_on_direction)
	router.burrow_requested.connect(_on_burrow)
	router.ability_requested.connect(_on_ability)
	router.sandbox_requested.connect(_on_sandbox_toggle)
	router.pause_requested.connect(_on_pause)
	router.back_requested.connect(_on_back)
	menus.action_requested.connect(activate)
	menus.name_changed.connect(func(value: String) -> void: player_name = value)
	menus.snake_color_changed.connect(_on_color_preview)
	menus.snake_color_committed.connect(_commit_color)
	get_window().focus_exited.connect(_on_focus_exited)
	get_window().focus_entered.connect(_sync_mouse_mode)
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
	music_sync_effects = preferences.music_sync_effects
	selected_mode = preferences.game_mode
	preferences_error = preferences.error_message
	world_environment.set_animations_enabled(background_animations)
	world_environment.set_design(background_id, true)
	board_view.set_appearance(skin_id, background_id, snake_color)
	board_view.skin_effects_enabled = skin_effects
	board_view.reset_visuals(rules)
	_achievement_save_timer = Timer.new()
	_achievement_save_timer.one_shot = true
	_achievement_save_timer.wait_time = 2.0
	add_child(_achievement_save_timer)
	_achievement_save_timer.timeout.connect(achievements.flush)
	achievements.save_requested.connect(_schedule_achievement_save)
	achievements.unlocked.connect(menus.queue_achievement)
	run_statistics.event_recorded.connect(achievements.observe)
	_checkpoint_base_path = run_checkpoint_path if not run_checkpoint_path.is_empty() else ("user://roguelike_run.json" if automatic_ticks else database_path + ".run.json")
	active_profile = preferences.active_profile
	_refresh_scores()
	_load_profile_progress()
	enemy_director.enemy_defeated.connect(_record_enemy_defeat)
	enemy_director.achievement_contact.connect(_run_event)
	_refresh_checkpoint()
	_open_screen("main")

func _apply_display_layout() -> void:
	var physical_size := Vector2i(get_viewport().get_visible_rect().size)
	var gameplay: bool = screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause", "dying", "game_over", "round_complete", "victory", "sandbox_menu", "sandbox_death", "sandbox_complete"]
	display_transform = Layout.fit_transform(physical_size) if gameplay else Layout.menu_transform(physical_size)
	responsive_geometry = Layout.responsive_geometry(physical_size, _is_boss_round(), _uses_round_gameplay(), _has_extended_hud())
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
	if event is InputEventKey and menus.is_capturing_key():
		return
	if event is InputEventKey and AbilityCatalog.matches_event(AbilityCatalog.SPRINT, event) and screen == "playing" and _uses_round_gameplay():
		if not event.echo:
			extended.configure(power_up_manager)
			_hold_sprint(event.pressed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		if is_instance_valid(display_manager):
			_display_focus_guard_until = Time.get_ticks_msec() + 300
			display_manager.toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif screen == "dying" and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		board_view.skip_death()
	elif screen in ["boss_intro", "boss_finish", "final_boss_finish"] and event is InputEventKey and event.pressed and not event.echo:
		if screen == "boss_intro" and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			activate("skip_boss_intro")
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ESCAPE, KEY_P]:
			_on_pause()
			get_viewport().set_input_as_handled()

func _request_quit() -> void:
	if _quitting: return
	_quitting = true
	_save_gravity_checkpoint()
	await audio_manager.finish_playback()
	if is_inside_tree(): get_tree().quit()


func _exit_tree() -> void:
	get_tree().auto_accept_quit = _previous_auto_quit
	achievements.flush()
	_commit_color(false)
	if is_instance_valid(display_manager):
		display_manager.shutdown()
	store.close()

func _uses_round_gameplay() -> bool:
	return mode in ["roguelike", "sandbox"]

func _sandbox_immortal() -> bool:
	return mode == "sandbox" and sandbox.active and sandbox.immortal

func step_seconds() -> float:
	return _step_seconds_for_apples(rules.apple_drive_round_count)


func _step_seconds_for_apples(count: int, player_bonus: bool = true) -> float:
	var interval: float = STEP_SECONDS.get(difficulty, STEP_SECONDS.normal)
	# The shadow snake and worm use their historical pacing reference.
	if not player_bonus and _uses_round_gameplay():
		if difficulty == "hard": interval = STEP_SECONDS.normal
		elif difficulty == "extreme": interval = STEP_SECONDS.hard
	if mode == "roguelike":
		if player_bonus or run_character_id != "lightning":
			interval /= float(power_up_manager.character.get("speed", 1.0))
	if rules.apple_drive_enabled: interval = maxf(0.05, interval - count * 0.002)
	return interval

func movement_step_seconds() -> float:
	# A contact-derived multiplier has one owner and cannot accumulate. The
	# original difficulty interval remains available to every earlier actor.
	var interval: float = step_seconds() / EnemyBalance.GRAVITY_SPEED_FACTOR if _uses_round_gameplay() and gravity_active else step_seconds()
	extended.configure(power_up_manager)
	if _uses_round_gameplay() and extended.sprinting(): interval /= 1.5
	if difficulty == "extreme": interval /= EXTREME_PLAYER_SPEED
	interval /= risk_events.speed
	if sandbox.active: interval /= sandbox.player_speed
	return maxf(0.05, interval) if difficulty in ["hard", "extreme"] and _uses_round_gameplay() else interval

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


func can_access_sandbox() -> bool:
	return Profiles.allows_sandbox(active_profile)


func _open_active_store() -> bool:
	return store.open(Profiles.path_for(database_path, active_profile), _legacy_source() if active_profile == Profiles.PROGRESS else "")


func _load_profile_progress() -> void:
	_achievement_save_timer.stop()
	menus.clear_achievement_notifications()
	run_statistics.active = false
	run_statistics.data = {}
	achievements.unlock_all = can_access_sandbox()
	achievements.load_profile(store)
	var settings: Dictionary = store.profile_settings(preferences.character_id if active_profile == Profiles.PROGRESS else Characters.DEFAULT)
	_profile_generation = int(settings.get("generation", -1))
	var choice := str(settings.get("character_id", Characters.DEFAULT))
	selected_character_id = choice if Characters.available(choice, achievements) else Characters.DEFAULT
	run_checkpoint = RunCheckpoint.new(Profiles.path_for(_checkpoint_base_path, active_profile))
	_profile_reset_pending = false
	_new_run_confirmation_pending = false


func _switch_profile(id: String) -> void:
	if screen not in ["main", "profiles"] or id not in Profiles.IDS or id == active_profile: return
	if _profile_reset_pending or _new_run_confirmation_pending: return
	achievements.flush()
	if not achievements.save_error.is_empty() and achievements._dirty:
		_profile_error = achievements.save_error
		_refresh_ui()
		return
	var next_store := StoreScript.new()
	var existing_character: String = preferences.character_id if id == Profiles.PROGRESS else Characters.DEFAULT
	var opened: bool = next_store.open(Profiles.path_for(database_path, id), _legacy_source() if id == Profiles.PROGRESS else "")
	if not opened or next_store.profile_settings(existing_character).is_empty():
		next_store.close()
		_profile_error = "Das Profil konnte nicht geladen werden."
		_refresh_ui()
		return
	if not preferences.save_active_profile(id):
		next_store.close()
		_profile_error = preferences.error_message
		_refresh_ui()
		return
	_reset_power_up_run()
	round_manager.reset()
	store.close()
	store = next_store
	_store_ready = true
	active_profile = id
	_profile_error = ""
	_refresh_scores()
	_load_profile_progress()
	_refresh_checkpoint()
	_refresh_ui()


func _confirm_profile_reset() -> void:
	if not _profile_reset_pending or screen != "profiles" or active_profile != Profiles.PROGRESS: return
	_profile_reset_pending = false
	_achievement_save_timer.stop()
	if not store.reset_profile():
		_profile_error = "Der Fortschritt konnte nicht zurückgesetzt werden."
		_refresh_ui()
		return
	_reset_power_up_run()
	_profile_error = ""
	_refresh_scores()
	_load_profile_progress()
	# A generation stored in the database invalidates stale saves even if file removal fails.
	if not run_checkpoint.clear(): _profile_error = "Der Fortschritt ist zurückgesetzt. Eine alte Run-Datei wird ignoriert."
	_refresh_checkpoint()
	_refresh_ui()


func _refresh_scores() -> void:
	if not _store_ready:
		_store_ready = _open_active_store()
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

func context(include_details: bool = true) -> Dictionary:
	var data: Dictionary = {
		"active_profile": active_profile,
		"profile_error": _profile_error,
		"can_access_sandbox": can_access_sandbox(),
		"score": rules.score,
		"record": record if database_error.is_empty() else -1,
		"difficulty": difficulty,
		"player_name": player_name,
		"saved": saved,
		"message": message,
		"message_error": message_error,
		"database_error": database_error,
		"scores": entries,
		"won": round_manager.state == RoundManagerScript.State.VICTORY if _uses_round_gameplay() else rules.phase == RulesScript.Phase.WON,
		"skin_id": skin_id,
		"background_id": background_id,
		"snake_color": snake_color,
		"background_animations": background_animations,
		"skin_effects": skin_effects,
		"music_sync_effects": music_sync_effects,
		"preferences_error": preferences_error,
		"ability_keys": preferences.ability_keys.duplicate(),
		"keybind_message": keybind_message,
		"skin_page": skin_page,
		"auto_abilities": preferences.auto_abilities.duplicate(),
		"mode": mode,
		"selected_mode": selected_mode,
		"checkpoint_round": int(_checkpoint_preview.get("next_round",0)),
		"checkpoint_error": _checkpoint_error,
	}
	if include_details and is_instance_valid(audio_manager):
		data["audio"] = audio_manager.settings_snapshot()
		data["audio"]["error"] = audio_manager.last_error
	data.merge(round_manager.snapshot())
	data["pending_run_difficulty"] = _pending_run_difficulty
	if screen == "event_selection":
		data["event_offers"] = risk_events.offers
		data["event_round"] = risk_events.planned_round
	if screen in ["shop", "victory"]:
		data["event_reward_notice"] = risk_events.reward_notice
	if _uses_round_gameplay():
		data["event_hud"] = _event_hud()
	if include_details and screen == "pause" and _uses_round_gameplay():
		data["paused_abilities"] = power_up_manager.owned_snapshot()
	if include_details and screen == "profiles":
		var progress_achievements = achievements
		if active_profile != Profiles.PROGRESS:
			var progress_store := StoreScript.new()
			progress_achievements = Achievements.new()
			if progress_store.open(database_path, _legacy_source()):
				progress_achievements.load_profile(progress_store)
				progress_store.close()
		var unlocked_characters := 0
		for id in Characters.DEFINITIONS:
			if Characters.available(id, progress_achievements): unlocked_characters += 1
		data["profile_achievements"] = progress_achievements.earned.size()
		data["profile_characters"] = unlocked_characters
		data["achievement_count"] = Achievements.RULES.size()
		data["character_count"] = Characters.DEFINITIONS.size()
	if include_details and screen == "characters":
		data["character_choices"] = _character_choices()
		data["selected_character_id"] = selected_character_id
	if include_details and screen == "achievements":
		var saved_progress: Variant = _checkpoint_preview.get("achievement_run", {})
		data["achievements"] = achievements.entries(saved_progress if saved_progress is Dictionary else {})
		data["achievement_error"] = achievements.save_error
	if include_details and mode == "roguelike" and not sandbox.active and screen in ["game_over", "victory"]:
		data["run_statistics"] = run_statistics.data.duplicate(true)
		data["statistics_error"] = _statistics_error
	data.merge({"extreme_saved_apples": _extreme_saved_apples(), "extreme_extra_segments": _extreme_extra_segments()})
	if sandbox.active:
		var options: Dictionary = sandbox.snapshot()
		options.merge({"round_number": maxi(1, round_manager.round_number), "snake_length": rules.snake.cells.size(),
			"in_session": _sandbox_in_session, "can_resume": _sandbox_in_session and _sandbox_return_screen in ["playing", "boss_intro", "pause"]}, true)
		options.merge({"difficulty": difficulty, "saved_apple_test_balance": sandbox.saved_apple_test_balance,
			"extra_start_segments": _extreme_extra_segments()}, true)
		# The full testing catalog is needed only while its paused panel is open.
		# Running HUD updates must not rebuild 20 enemy previews every frame.
		if screen == "sandbox_menu":
			options["rounds"] = sandbox.rounds_snapshot(background_id)
			options["powerups"] = power_up_manager.sandbox_catalog(maxi(1, round_manager.round_number))
			for item in options["powerups"]:
				if String(item.id) == PowerUpManager.BURROW:
					# Graben's real charges belong to the existing depth-history
					# model, never to a duplicate inventory counter in the test UI.
					item["charges"] = burrow.remaining_uses
					item["max_charges"] = burrow.max_uses
					item["effect_active"] = burrow.active
					item["active_remaining"] = burrow.remaining_seconds
					item["remaining_cells"] = burrow.remaining_cells
		data["sandbox"] = options
		data["balance_text"] = "∞"
		data["unlimited_balance"] = true
	if _uses_round_gameplay():
		if include_details: data["shop"] = power_up_manager.shop_snapshot()
		data["shop_entry_locked"] = _shop_entry_locked()
		data["abilities"] = _ability_snapshot(true)
	if _is_boss_round():
		data.merge(_boss_hud_context())
	if is_instance_valid(display_manager):
		data.merge(display_manager.snapshot())
	return data

func _boss_hud_context() -> Dictionary:
	var hydra: bool = _is_hydra_round()
	var boss_phase: int = 1 if round_manager.remaining_seconds > 40.0 else (2 if round_manager.remaining_seconds > 20.0 else 3)
	if (sandbox.active or difficulty == "extreme") and enemy_director.enemy != null:
		boss_phase = clampi(int(enemy_director.enemy.boss_phase), 1, 3)
	return {"boss_name": "CHAOS-HYDRA" if hydra else "MASCHINENWURM", "boss_phase": boss_phase,
		"boss_title": "FINAL BOSS" if hydra else "BOSS",
		"boss_phase_labels": ["ERWACHEN", "CHAOS", "TOTALES CHAOS"] if hydra else ["JÄGER", "LASER", "ÜBERLASTUNG"],
		"boss_progress": clampf(round_manager.remaining_seconds / _boss_duration_seconds(), 0.0, 1.0),
		"boss_intro_progress": 1.0 - boss_intro_remaining / _boss_intro_seconds(),
		"final_boss_victory": hydra and round_manager.state == RoundManagerScript.State.VICTORY}

func _is_machine_worm_round() -> bool:
	return _uses_round_gameplay() and round_manager.round_number == BossBalance.ROUND_NUMBER

func _is_hydra_round() -> bool:
	return _uses_round_gameplay() and round_manager.round_number == HydraBalance.ROUND_NUMBER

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
	if next in ["dying", "sandbox_death", "main", "shop", "victory", "sandbox_complete", "boss_finish", "final_boss_finish"]:
		_clear_active_event()
	if next in ["dying", "shop", "victory", "sandbox_complete", "boss_finish", "final_boss_finish"]:
		_reset_gravity_transfer()
		ability_pack.clear_transients()
	var previous_screen: String = screen
	if next == "shop" and previous_screen != "shop":
		_shop_unlock_at_usec = Time.get_ticks_usec() + int(SHOP_ENTRY_LOCK_SECONDS * 1000000.0)
		_shop_lock_presented = true
	if next != "playing": _hold_sprint(false)
	if next not in ["playing", "pause", "sandbox_menu", "audio"]:
		_cancel_apple_flight()
	screen = next
	_sync_mouse_mode()
	if next == "playing" and not preserve_motion: _auto_elapsed = 0.0
	if not preserve_motion:
		elapsed = 0.0
	_ignore_frame_time = true
	message = ""
	message_error = false
	router.playing = screen == "playing"
	router.paused = screen == "pause"
	router.sandbox_enabled = sandbox.active
	board_view.visible = screen in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause", "dying", "game_over", "round_complete", "victory", "sandbox_menu", "sandbox_death", "sandbox_complete"]
	board_view.floor_animation_enabled = background_animations
	board_view.animate_effects = screen in ["playing", "dying"]
	board_view.set_animations_paused(screen not in ["playing", "dying"])
	enemy_view.set_animations_paused(screen not in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "dying"] or (sandbox.active and sandbox.enemies_paused))
	menus.set_animations_paused(screen in ["pause", "sandbox_menu"])
	world_environment.set_suspended(screen in ["pause", "game_over", "round_complete", "boss_finish", "final_boss_finish", "shop", "victory", "sandbox_menu", "sandbox_death", "sandbox_complete"] or (screen == "audio" and _audio_return_screen == "pause"))
	if screen not in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "pause", "sandbox_menu", "audio"]:
		_clear_enemies()
	_sync_audio_screen(previous_screen)
	_present_enemies()
	_refresh_ui()
	_apply_display_layout()
	_sync_sandbox_presentation()

func _start_round() -> void:
	_reset_death_audio()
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
	board_view.signal_round_start()
	_sfx("round_start")

func _start_roguelike_run() -> void:
	if run_checkpoint != null and not run_checkpoint.clear():
		_checkpoint_error = run_checkpoint.error_message
		_refresh_ui()
		return
	_checkpoint_preview.clear()
	mode = "roguelike"
	_reset_power_up_run()
	run_character_id = selected_character_id if Characters.available(selected_character_id, achievements) else Characters.DEFAULT
	power_up_manager.start_character(run_character_id)
	_apply_character_rules()
	_checkpoint_enabled_run = true
	round_manager.start_run()
	_statistics_error = ""
	run_statistics.begin(difficulty, background_id, {}, {}, run_character_id)
	achievements.begin(run_statistics.data.id, difficulty)
	risk_events.prepare(1, _voluntary_event_chance())
	_start_roguelike_round()

func _start_roguelike_round(restoring := false) -> void:
	_reset_gravity_transfer()
	rules.apple_drive_round_count = 0
	_combo_left = 0.0
	ability_pack.clear_transients()
	_sync_ability_pack()
	if not restoring: _run_event(&"round_started", {"round": round_manager.round_number})
	_reset_death_audio()
	# Each fresh board starts from the existing base length, never last round's body.
	_clear_enemy_status()
	_clear_boss_presentation()
	_cancel_apple_flight()
	rules.golden_chance = power_up_manager.golden_apple_chance()
	_round_initial_extra = _extreme_extra_segments()
	rules.start_round(_round_initial_extra, _character_base_length())
	if _interest_round != round_manager.round_number:
		_interest_round = round_manager.round_number
		var level: int = power_up_manager.ability_level("zinseszins")
		var percent: int = [0, 10, 20, 33][clampi(level, 0, 3)]
		var balance: int = round_manager.wallet.balance
		@warning_ignore("integer_division")
		round_manager.wallet.balance += (balance / 100) * percent + ((balance % 100) * percent / 100)
	_report_achievement_length()
	extended.begin_round()
	extended.configure(power_up_manager)
	burrow.reset(power_up_manager.burrow_level(), rules.snake.cells.size())
	_sync_burrow_rules()
	enemy_director.player_step_seconds = _step_seconds_for_apples(rules.apple_drive_round_count, false)
	enemy_director.set_difficulty(difficulty)
	enemy_director.start_round(round_manager.round_number, rules)
	power_up_manager.on_round_started(round_manager.round_number)
	movement_history.reset(rules, burrow)
	ghost_snake.reset()
	_rewind_trails.clear()
	saved = false
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	board_view.signal_round_start()
	if not restoring: _start_selected_event()
	ability_pack.prepare_gates(rules, enemy_director, _event_portal_hazards())
	_present_power_ups()
	if _is_boss_round():
		boss_intro_remaining = _boss_intro_seconds()
		rules.clear_turns()
		_open_screen("boss_intro")
	else:
		_open_screen("playing")
	_sfx("round_start")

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
	movement_history.reset(rules, burrow)
	_ensure_enemy_safe_food()
	board_view.reset_visuals(rules)
	_present_power_ups()
	_open_screen("playing")

func _restart_current_mode() -> void:
	if sandbox.active:
		_start_sandbox_round(maxi(1, round_manager.round_number))
	elif _uses_round_gameplay():
		_request_new_run()
	else:
		_start_round()

func _main_menu() -> void:
	_save_gravity_checkpoint()
	_save_shop_checkpoint()
	achievements.flush()
	_refresh_checkpoint()
	_commit_color(false)
	_reset_power_up_run()
	round_manager.reset()
	mode = "classic"
	rules.phase = RulesScript.Phase.MENU
	rules.clear_turns()
	menus.reset_feedback()
	board_view.reset_visuals(rules)
	_open_screen("main")

func _apply_run_background(id: String) -> void:
	_run_background = id
	var world := id if not id.is_empty() else background_id
	world_environment.set_design(world)
	board_view.set_appearance(skin_id, world, snake_color)


func _reset_power_up_run() -> void:
	if not _run_background.is_empty(): _apply_run_background("")
	_clear_active_event()
	risk_events.reset()
	_sandbox_event = ""
	ability_pack.reset()
	rules.apple_promotion = Callable()
	rules.apple_drive_enabled = false
	board_view.apple_drive_enabled = false
	rules.compact_level = 0
	rules.apple_drive_count = 0
	rules.apple_drive_round_count = 0
	rules.own_apple_sequence = 0
	_shrink_apple_count = 0
	_extension_apples = 0
	_combo_left = 0.0
	_interest_round = 0
	rules.projectile_intercept = Callable()
	run_statistics.active = false
	_checkpoint_enabled_run = false
	extended.reset()
	if sandbox.active and not _sandbox_previous_difficulty.is_empty():
		difficulty = _sandbox_previous_difficulty
	_sandbox_previous_difficulty = ""
	sandbox.reset()
	_sandbox_in_session = false
	_sandbox_return_screen = ""
	enemy_director.set_sandbox_enabled(false)
	_sync_sandbox_presentation()
	movement_history.reset()
	ghost_snake.reset()
	_rewind_trails.clear()
	burrow.reset()
	rules.segment_underground.clear()
	_cancel_apple_flight()
	_shop_closing = false
	_shop_exit_session = -1
	power_up_manager.reset_run()
	run_character_id = Characters.DEFAULT
	_apply_character_rules()


func _apply_character_rules() -> void:
	var modifiers: Dictionary = power_up_manager.character
	rules.apple_growth = int(modifiers.get("growth", 1))
	burrow.bonus_uses = int(modifiers.get("burrow_extra", 0))
	burrow.distance_multiplier = float(modifiers.get("burrow_distance", 1.0))


func _character_base_length(character_id: String = "") -> int:
	var modifiers: Dictionary = power_up_manager.character if character_id.is_empty() else Characters.get_character(character_id)
	return RulesScript.INITIAL_LENGTH + int(modifiers.get("length_delta", 0))


func _character_choices() -> Array[Dictionary]:
	var conditions: Dictionary = {}
	for entry in achievements.entries(): conditions[entry.id] = entry
	var choices: Array[Dictionary] = []
	for id in Characters.DEFINITIONS:
		var definition: Dictionary = Characters.DEFINITIONS[id]
		var achievement: Dictionary = conditions.get(definition.get("achievement", ""), {})
		var requirement := ""
		if not achievement.is_empty():
			requirement = "Ein geheimes Achievement freischalten." if achievement.hidden else "%s · %s" % [achievement.name, achievement.description]
		choices.append({"id": id, "name": definition.name, "text": definition.text, "color": definition.color,
			"portrait": definition.get("portrait", null), "unlocked": Characters.available(id, achievements), "requirement": requirement})
	return choices

func _open_shop() -> void:
	if mode != "roguelike" or round_manager.state != RoundManagerScript.State.ROUND_COMPLETE:
		return
	if screen == "shop":
		return
	# One manager session owns the fixed offers and the existing run wallet.
	# Clearing presentation before opening removes even harmless boss remnants.
	risk_events.prepare(round_manager.round_number + 1, _voluntary_event_chance())
	power_up_manager.open_shop(round_manager.round_number, round_manager.wallet)
	_shop_closing = false
	_shop_exit_session = -1
	_open_screen("shop")
	_save_shop_checkpoint()

func _buy_shop_offer(session_id: int, slot: int) -> void:
	if screen != "shop" or mode not in ["roguelike", "sandbox"] or _shop_closing:
		return
	var offers: Array = power_up_manager.shop_snapshot().get("offers", [])
	var offer: Dictionary = offers[slot] if slot >= 0 and slot < offers.size() else {}
	var result: Dictionary = power_up_manager.purchase(session_id, slot)
	if result.ok:
		_sync_ability_pack()
		var id := str(offer.get("id", ""))
		var definition = power_up_manager._definitions.get(id)
		if definition != null:
			_run_event(&"upgrade_purchased", {"rarity": definition.rarity,
				"active": Characters.active_ability(id, definition),
				"owned": power_up_manager.owned_snapshot().size(), "luck_maxed": id == "luck" and power_up_manager.ability_level(id) == 3})
		_sfx("upgrade" if int(offer.get("upgrade_level", 1)) > 1 else "purchase")
		_sfx(_audio_power_up(String(offer.get("id", ""))))
		_save_shop_checkpoint()
	menus.update_shop_context(context())

func _reroll_shop(session_id: int) -> void:
	if screen != "shop" or mode not in ["roguelike", "sandbox"] or _shop_closing: return
	var result: Dictionary = power_up_manager.reroll(session_id)
	if result.success:
		_sfx("reroll")
		_save_shop_checkpoint()
	menus.update_shop_context(context())


func _shop_entry_locked() -> bool:
	return Time.get_ticks_usec() < _shop_unlock_at_usec


func _leave_shop() -> void:
	if _shop_entry_locked(): return
	if screen == "shop" and sandbox.active and not _shop_closing:
		power_up_manager.close_shop(int(power_up_manager.shop_snapshot().session_id))
		_open_screen("sandbox_menu", true)
		return
	if screen != "shop" or mode != "roguelike" or _shop_closing or round_manager.state != RoundManagerScript.State.ROUND_COMPLETE:
		return
	var session: Dictionary = power_up_manager.shop_snapshot()
	if not bool(session.get("active", false)):
		return
	_save_shop_checkpoint()
	_shop_closing = true
	_shop_exit_session = int(session["session_id"])
	var finished: Callable = _finish_shop_exit.bind(_shop_exit_session)
	if not menus.close_shop(finished):
		finished.call()

func _finish_shop_exit(session_id: int) -> void:
	# A delayed UI callback must never start a round after Main/restart/reset.
	if screen != "shop" or not _shop_closing or session_id != _shop_exit_session:
		return
	_shop_closing = false
	_shop_exit_session = -1
	risk_events.prepare(round_manager.round_number + 1, _voluntary_event_chance())
	if not risk_events.offers.is_empty() and risk_events.choice == -2:
		risk_events.presented = true
		_open_screen("event_selection")
		_save_shop_checkpoint()
	else:
		_enter_event_round()


func _enter_event_round() -> void:
	if difficulty == "extreme" and mode == "roguelike":
		var upcoming: int = round_manager.round_number + (1 if round_manager.state == RoundManagerScript.State.ROUND_COMPLETE else 0)
		risk_events.prepare(upcoming, _voluntary_event_chance())
		if not risk_events.offers.is_empty() and risk_events.choice < 0:
			risk_events.presented = true
			_open_screen("event_selection")
			_save_shop_checkpoint()
			return
	if round_manager.state == RoundManagerScript.State.ROUND_COMPLETE:
		var shop: Dictionary = power_up_manager.shop_snapshot()
		if not power_up_manager.close_shop(int(shop.session_id)) or not round_manager.start_next_round(): return
	risk_events.reward_notice = ""
	_start_roguelike_round()

func activate(action: String) -> void:
	if screen == "event_selection":
		if not action.begins_with("event:"): return
		var value := action.trim_prefix("event:")
		if not value.is_valid_int(): return
		var selected := value.to_int()
		if selected < (-1 if difficulty != "extreme" else 0) or selected >= risk_events.offers.size(): return
		risk_events.choice = selected
		var saved_choice: bool = _save_shop_checkpoint()
		if not saved_choice:
			risk_events.choice = -2
			_refresh_ui()
			return
		_enter_event_round()
		return
	if action.begins_with("audio:"):
		if screen == "audio": _set_audio_option(action)
		return
	if screen == "audio" and action == "audio_back":
		_sfx("ui_confirm")
		_open_screen(_audio_return_screen, true)
		return
	if action == "audio" and screen in ["settings", "pause"]:
		_audio_return_screen = screen
		_sfx("ui_confirm")
		_open_screen("audio", true)
		return
	if not action.begins_with("sandbox:") and not action.begins_with("shop_buy:") and not action.begins_with("shop_reroll:"):
		_sfx("ui_confirm")
	if action in ["confirm_new_run", "cancel_new_run"]:
		if not _new_run_confirmation_pending: return
		_new_run_confirmation_pending = false
		if action == "confirm_new_run": _choose_or_start_new_run()
		return
	if action.begins_with("profile:"):
		_switch_profile(action.trim_prefix("profile:"))
		return
	if action == "confirm_profile_reset":
		_confirm_profile_reset()
		return
	if action == "cancel_profile_reset":
		_profile_reset_pending = false
		return
	if action.begins_with("sandbox:"):
		_handle_sandbox_action(action)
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
		"run_difficulty":
			if action == "back":
				_open_screen("main")
			elif action == "start_selected_run":
				difficulty = _pending_run_difficulty
				_start_roguelike_run()
			elif action.begins_with("run:") and STEP_SECONDS.has(action.trim_prefix("run:")):
				_pending_run_difficulty = action.trim_prefix("run:")
				_open_screen("run_difficulty")
		"main":
			match action:
				"play":
					if selected_mode == "roguelike":
						_request_new_run(true)
					else:
						_start_round()
				"continue_run": _continue_saved_run()
				"modes": _open_screen("modes")
				"scores":
					_refresh_scores()
					_open_screen("highscores")
				"skins":
					skin_page = "gallery"
					_open_screen("skins")
				"achievements": _open_screen("achievements")
				"characters": _open_screen("characters")
				"profiles": _open_screen("profiles")
				"settings": _open_screen("settings")
				"quit": _request_quit()
		"achievements":
			if action == "main": _main_menu()
		"profiles":
			if action == "main" and not _profile_reset_pending: _main_menu()
			if action == "reset_progress" and active_profile == Profiles.PROGRESS and not _profile_reset_pending:
				_profile_reset_pending = true
				menus.confirm_profile_reset()
		"characters":
			if action == "main": _main_menu()
			elif action.begins_with("character:"):
				var id: String = action.trim_prefix("character:")
				if Characters.available(id, achievements):
					selected_character_id = id
					preferences_error = "" if _profile_generation >= 0 and store.save_profile_character(id) else "Die Charakterwahl konnte nicht gespeichert werden."
					menus.update_character_selection(id, preferences_error)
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
			elif action.begins_with("shop_reroll:"):
				var parts: PackedStringArray = action.split(":")
				if parts.size() == 2 and parts[1].is_valid_int(): _reroll_shop(int(parts[1]))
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
			elif action.begins_with("background:"):
				_select_appearance(skin_id, action.trim_prefix("background:"))
			elif action.begins_with("color:"):
				var id := action.trim_prefix("color:")
				if AppearanceCatalog.COLOR_PRESETS.has(id):
					_on_color_preview(AppearanceCatalog.COLOR_PRESETS[id]["color"])
					_commit_color()
			elif action in ["skins:gallery", "skins:worlds", "skins:color"]:
				_commit_color(false)
				skin_page = action.trim_prefix("skins:")
				_refresh_ui()
			elif action == "main":
				_commit_color(false)
				_main_menu()
		"graphics":
			if action == "settings":
				_open_screen("settings")
			elif action == "music_sync_effects":
				music_sync_effects = not music_sync_effects
				preferences.save_music_sync_effects(music_sync_effects)
				preferences_error = preferences.error_message
				_update_music_visuals()
				_refresh_ui()
			elif action.begins_with("display_mode:"):
				display_manager.set_mode(action.trim_prefix("display_mode:"))
			elif action.begins_with("resolution:"):
				var dimensions: PackedStringArray = action.trim_prefix("resolution:").split("x")
				if dimensions.size() == 2 and dimensions[0].is_valid_int() and dimensions[1].is_valid_int():
					display_manager.set_resolution(Vector2i(int(dimensions[0]), int(dimensions[1])))
			elif action in ["vsync:on", "vsync:off"]:
				display_manager.set_vsync(action == "vsync:on")
		"settings":
			if action in ["easy", "normal", "hard", "extreme"]:
				difficulty = action
				_refresh_ui()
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
			elif action == "ability_keys":
				keybind_message = ""
				_open_screen("ability_keys")
			elif action == "graphics":
				_commit_color(false)
				_open_screen("graphics")
			elif action == "main":
				_main_menu()
		"ability_keys":
			if action.begins_with("bind_select:"):
				var id: String = action.trim_prefix("bind_select:")
				if id in AbilityCatalog.BINDABLE_IDS:
					menus.begin_key_capture(id)
			elif action.begins_with("bind_set:"):
				var parts: PackedStringArray = action.split(":")
				if parts.size() == 3 and parts[1] in AbilityCatalog.BINDABLE_IDS and parts[2].is_valid_int():
					var saved: bool = preferences.save_ability_key(parts[1], int(parts[2]))
					keybind_message = "Taste gespeichert." if saved else preferences.error_message
					_refresh_ui()
			elif action.begins_with("auto_toggle:"):
				var id: String = action.trim_prefix("auto_toggle:")
				if id in AbilityCatalog.AUTO_IDS:
					var persisted: bool = preferences.toggle_auto(id)
					keybind_message = "" if persisted else preferences.error_message
					_refresh_ui()
			elif action == "bind_reset":
				var reset_saved: bool = preferences.reset_ability_keys()
				keybind_message = "Standardbelegung wiederhergestellt." if reset_saved else preferences.error_message
				_refresh_ui()
			elif action == "settings":
				keybind_message = ""
				_open_screen("settings")

func _select_appearance(next_skin: String, next_background: String) -> void:
	if not AppearanceCatalog.valid_skin(next_skin) or not AppearanceCatalog.valid_background(next_background):
		return
	skin_id = AppearanceCatalog.canonical_skin_id(next_skin)
	background_id = next_background
	# Preview changes immediately, even if persistence is temporarily unavailable.
	board_view.set_appearance(skin_id, background_id, snake_color)
	world_environment.set_design(background_id)
	preferences.save_selection(skin_id, background_id, snake_color, background_animations, skin_effects)
	_color_preview_dirty = false
	preferences_error = preferences.error_message
	_refresh_ui()

func _on_color_preview(color: Color) -> void:
	if screen != "skins" or skin_page != "color" or not PreferencesScript.valid_snake_color(color):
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
	if refresh_ui and screen == "skins" and not _color_refresh_queued:
		# ColorPickerButton is still inside its native close callback. Removing
		# it from the scene synchronously can invalidate the popup's tree access.
		_color_refresh_queued = true
		_refresh_after_color_commit.call_deferred()

func _refresh_after_color_commit() -> void:
	_color_refresh_queued = false
	if is_inside_tree() and screen == "skins":
		_refresh_ui()

func _save_score() -> void:
	if mode != "classic":
		return
	if saved:
		return
	if not _store_ready:
		_store_ready = _open_active_store()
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
	if screen == "playing" and not movement_history.rewinding:
		if _uses_round_gameplay():
			if risk_events.event_id == "inverted": direction = -direction
			if control_effects.request_turn(rules, direction): _auto_elapsed = 0.0
		else:
			rules.request_turn(direction)


func _on_burrow() -> void:
	if not _uses_round_gameplay() or screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or round_manager.state != RoundManagerScript.State.RUNNING or movement_history.rewinding:
		return
	burrow.configure(power_up_manager.burrow_level(), rules.snake.cells.size())
	if not burrow.activate(rules.snake.cells): return
	_record_ability("burrow")
	_sfx("burrow")
	# Surface statuses cannot slow or bind the underground head. Keep accepted
	# turns in the one existing queue; only retire their surface delay metadata.
	control_effects.clear_surface_status()
	_set_gravity_active(false)
	_sync_burrow_rules()
	movement_history.record(rules, burrow)
	_present_power_ups()
	_update_round_hud()


func _on_ability(requested: StringName) -> void:
	_activate_ability(String(requested))


func _activate_ability(id: String, automatic: bool = false) -> bool:
	if not _uses_round_gameplay() or screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or round_manager.state != RoundManagerScript.State.RUNNING or movement_history.rewinding:
		return false
	if not power_up_manager.can_activate_ability(id): return false
	var config: Dictionary = power_up_manager.ability_config(id)
	var path: Array[Dictionary] = []
	var spawn: Array[Vector2i] = []
	if id == PowerUpManager.REWIND:
		movement_history.record(rules, burrow)
		var safe: Callable = _auto_rewind_pose_is_safe if automatic else _rewind_pose_is_safe
		path = movement_history.plan(int(config.distance), rules.snake.cells.size(), safe)
		if path.is_empty(): return false
	elif id == PowerUpManager.DOUBLE:
		spawn = ghost_snake.find_spawn(rules, enemy_director.danger_cells())
		if spawn.is_empty(): return false
	if not power_up_manager.activate_ability(id, automatic): return false
	_record_ability(id, automatic)
	if id == PowerUpManager.REWIND and not automatic and _manual_rewind_prevents_collision():
		_run_event(&"hit_received", {"protection": "rewind"})
	match id:
		PowerUpManager.FROST:
			enemy_director.apply_frost(rules.snake.head, float(config.radius), float(config.duration))
			board_view.play_ability_effect(id, rules.snake.head, float(config.radius))
		PowerUpManager.SLOW:
			enemy_director.set_time_slow(true)
			board_view.play_ability_effect(id, rules.snake.head)
		PowerUpManager.SHOCK:
			var hits: Dictionary = enemy_director.apply_shockwave(rules.snake.head, float(config.radius), float(config.duration))
			board_view.play_ability_effect(id, rules.snake.head, float(config.radius))
			for cell in hits.get("destroyed_cells", []): board_view.play_ability_effect("projectile_destroyed", cell)
		PowerUpManager.REWIND:
			movement_history.begin(path)
			control_effects.clear_pending(rules)
			_rewind_trails.clear()
			board_view.play_ability_effect(id, rules.snake.head)
			_present_rewind()
		PowerUpManager.PREDATOR:
			enemy_director.set_predator(true)
			_resolve_predator_contact()
			board_view.play_ability_effect(id, rules.snake.head)
		PowerUpManager.DOUBLE:
			ghost_snake.start(spawn, float(config.duration), step_seconds(), float(config.speed_multiplier))
			_report_helper_overlap()
			board_view.play_ability_effect("ghost_summon", spawn[0])
			_collect_ghost_food(spawn[0], rules.food_generation)
	_present_power_ups()
	_present_enemies()
	_update_round_hud()
	return true

func _on_pause() -> void:
	if sandbox.active and screen == "sandbox_menu":
		_resume_sandbox()
		return
	if screen in ["boss_finish", "final_boss_finish"]:
		# The round is already complete; pause only its harmless presentation.
		_pause_return_screen = screen
		_open_screen("pause", true)
	elif screen == "pause" and _pause_return_screen in ["boss_finish", "final_boss_finish"]:
		_open_screen(_pause_return_screen, true)
	elif screen in ["playing", "boss_intro"]:
		_pause_return_screen = screen
		if _uses_round_gameplay() and not round_manager.pause():
			return
		rules.toggle_pause()
		control_effects.clear_pending(rules)
		_open_screen("pause", true)
	elif screen == "pause":
		if _uses_round_gameplay() and not round_manager.resume():
			return
		rules.toggle_pause()
		_open_screen(_pause_return_screen, true)

func _on_back() -> void:
	if screen == "audio":
		_open_screen(_audio_return_screen, true)
		return
	if sandbox.active and screen == "sandbox_menu":
		if _sandbox_in_session and not _sandbox_return_screen.is_empty(): _resume_sandbox()
		else: _main_menu()
		return
	if sandbox.active and screen in ["sandbox_death", "sandbox_complete"]:
		_open_sandbox_panel()
		return
	if screen in ["pause", "boss_intro", "boss_finish", "final_boss_finish"]:
		_on_pause()
	elif screen == "skins":
		_commit_color(false)
		_main_menu()
	elif screen in ["graphics", "ability_keys"]:
		_open_screen("settings")
	elif screen == "profiles" and not _profile_reset_pending:
		_main_menu()
	elif screen in ["modes", "settings", "highscores", "achievements", "characters", "game_over", "round_complete", "shop", "event_selection", "victory", "run_difficulty"]:
		_main_menu()

func _sync_mouse_mode() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if screen == "playing" and not _uses_round_gameplay() else Input.MOUSE_MODE_VISIBLE)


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
	if is_instance_valid(audio_manager) and not automatic_ticks: audio_manager.advance(seconds)
	if sandbox.active:
		seconds *= sandbox.game_speed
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
	if _uses_round_gameplay():
		_advance_roguelike(seconds)
		return
	if screen != "playing" or rules.phase != RulesScript.Phase.RUNNING:
		return
	elapsed += minf(maxf(seconds, 0.0), step_seconds())
	if elapsed >= step_seconds():
		elapsed -= step_seconds()
		var previous: Array[Vector2i] = rules.snake.cells.duplicate()
		var old_score: int = rules.score
		var classic_step: Dictionary = rules.step()
		board_view.advance_step(previous, rules, int(rules.score > old_score), step_seconds())
		if rules.phase == RulesScript.Phase.GAME_OVER:
			_open_screen("dying")
			board_view.present(rules, 1.0)
			var cause := "self" if rules.board.contains(classic_step.get("to", rules.snake.head)) else "wall"
			board_view.start_death(death_duration, cause)
		elif rules.phase == RulesScript.Phase.WON:
			_sfx("round_complete")
			_refresh_scores()
			_open_screen("game_over")
			menus.pulse_score()
		elif rules.score != old_score:
			_sfx("apple")
			_refresh_ui()
			menus.pulse_score(board_view.bite_strength)

func _advance_roguelike(seconds: float) -> void:
	ability_pack.chain_checked = false
	if screen != "playing" or round_manager.state != RoundManagerScript.State.RUNNING:
		return
	if not is_finite(seconds) or seconds <= 0.0:
		return
	_ghost_steps_in_frame = 2
	_magnet_seconds_in_frame = minf(seconds, 0.10)
	rules.golden_chance = power_up_manager.golden_apple_chance()
	enemy_director.set_unstoppable(_unstoppable())
	_configure_extended_enemies()
	_apply_enemy_status()
	# The clock consumes full real time. Movement and enemy attacks retain the
	# one-step hitch cap; web hold/immunity also consume the real-time remainder.
	var simulation: float = minf(seconds, movement_step_seconds()) if rules.phase == RulesScript.Phase.RUNNING else 0.0
	var consumed: float = 0.0
	var moved: bool = false
	var gravity_in_frame: bool = gravity_active
	enemy_director.set_time_slow(power_up_manager.ability_active(PowerUpManager.SLOW))
	enemy_director.set_predator(power_up_manager.ability_active(PowerUpManager.PREDATOR))
	_resolve_predator_contact()
	if _check_event_contact(): return
	if _actual_enemy_contact():
		if _fail_from_enemy(): return
	else:
		_update_auto_abilities(seconds)
	_apply_enemy_pickups()
	_try_claim_magnet_food()
	while consumed < simulation:
		enemy_director.set_time_slow(power_up_manager.ability_active(PowerUpManager.SLOW))
		enemy_director.set_predator(power_up_manager.ability_active(PowerUpManager.PREDATOR))
		var slice: float = minf(simulation - consumed, round_manager.remaining_seconds)
		if not moved and not control_effects.movement_stopped() and not movement_history.rewinding:
			slice = minf(slice, maxf(0.0, movement_step_seconds() - elapsed))
		if enemy_director.enemy != null and (not sandbox.active or not sandbox.enemies_paused):
			slice = minf(slice, maxf(0.000000001, enemy_director.next_update_boundary()))
			if not movement_history.rewinding:
				slice = minf(slice, _gravity_boundary())
		if frost_remaining > 0.0:
			slice = minf(slice, frost_remaining)
		if web_remaining > 0.0:
			slice = minf(slice, web_remaining)
		slice = minf(slice, power_up_manager.next_effect_boundary())
		slice = minf(slice, extended.boundary(power_up_manager))
		if not ability_pack.levels.is_empty(): slice = minf(slice, ability_pack.next_boundary())
		slice = minf(slice, burrow.next_boundary())
		slice = minf(slice, movement_history.next_boundary())
		slice = minf(slice, risk_events.boundary())
		if slice > 0.0:
			if run_statistics.active and not sandbox.active: run_statistics.data.seconds += slice
			var movement_interval_before: float = movement_step_seconds()
			var was_stopped: bool = control_effects.movement_stopped()
			var was_rewinding: bool = movement_history.rewinding
			var timed_emergence: bool = _advance_power_up_time(slice)
			_advance_risk_event(slice)
			if not sandbox.active or (not sandbox.timer_paused and not sandbox.timer_disabled): round_manager.advance_time(slice)
			consumed += slice
			# At exactly 00:00 the completed round owns the boundary.
			if _finish_timed_round():
				return
			if _check_event_contact(): return
			if timed_emergence and _check_burrow_emergence(): return
			if not was_stopped and not was_rewinding:
				elapsed += slice * movement_step_seconds() / movement_interval_before
			if was_rewinding: moved = true
			_advance_enemy_status(slice)
			enemy_director.player_step_seconds = _step_seconds_for_apples(rules.apple_drive_round_count, false)
			var previous_food: Vector2i = rules.food
			enemy_director.set_predator(power_up_manager.ability_active(PowerUpManager.PREDATOR))
			var protected: bool = _unstoppable() or _sandbox_immortal() or ability_pack.shedding_grace > 0.0 or power_up_manager.can_absorb("enemy") or movement_history.rewinding or was_rewinding or power_up_manager.phoenix_protected()
			var events: Dictionary = {}
			if not sandbox.active or not sandbox.enemies_paused:
				events = enemy_director.advance_time(slice, rules, _round_elapsed_seconds(), was_stopped or control_effects.movement_stopped(), protected)
			if not movement_history.rewinding:
				_advance_gravity_jump(slice, not sandbox.active or not sandbox.enemies_paused)
			_play_galactic_destruction(events.get("galactic_destroyed", []))
			for event in events.get("black_destroyed", []): board_view.play_ability_effect("black_implode", event.cell)
			for defeated in events.get("defeated", []):
				board_view.play_ability_effect("enemy_destroyed", defeated.get("cell", rules.snake.head))
			if bool(events.get("food_stolen", false)):
				_present_enemies()
				enemy_view.play_food_feedback(previous_food)
				_relocate_enemy_food(true)
			_ensure_enemy_safe_food()
			_resolve_predator_contact()
			_check_ghost_contact()
			if bool(events.get("lethal", false)) or _actual_enemy_contact():
				if _fail_from_enemy(): return
			_apply_enemy_pickups()
			_apply_enemy_status()
			_advance_ghost(slice)
			if difficulty == "extreme": _advance_frame_magnet(slice)
		if not moved and not movement_history.rewinding and not control_effects.movement_stopped() and elapsed + 0.000000001 >= movement_step_seconds():
			elapsed = maxf(0.0, elapsed - movement_step_seconds())
			moved = true
			var previous: Array[Vector2i] = rules.snake.cells.duplicate()
			var old_score: int = rules.score
			var departed_underground: bool = burrow.active or (not rules.segment_underground.is_empty() and rules.segment_underground[0])
			var step_result: Dictionary = control_effects.step(rules, {
				"wall_portal": _unstoppable() or power_up_manager.portal_available(),
				"lethal_self": _unstoppable(),
				"self_protection": power_up_manager.can_absorb("self"),
				"revival_protection": power_up_manager.phoenix_protected(),
				"wall_protection": power_up_manager.phoenix_protected() or ability_pack.shedding_grace > 0.0,
				"underground": burrow.active, "safe_collision_movement": _sandbox_immortal(),
				"active_collision_protection": ability_pack.shedding_grace > 0.0 or power_up_manager.phoenix_protected()
					or (not burrow.active and power_up_manager.shield_protects("self")),
				"try_shedding": _try_shedding if not power_up_manager.phoenix_protected() and not power_up_manager.shield_protects("self") else Callable(),
				"gravity_exit": _gravity_step_exit(),
				"wormhole": _wormhole_exit if not ability_pack.gates.is_empty() and _gravity_phase < GravityPhase.TRANSFERRING else Callable(),
				"before_lethal": _try_auto_rewind})
			if bool(step_result.get("rewind_started", false)):
				_run_event(&"hit_received", {"protection": "rewind"})
				return
			var emerged: bool = false
			var blocked_step: bool = bool(step_result.get("self_blocked", false)) or bool(step_result.get("wall_blocked", false))
			if bool(step_result.get("safe_repositioned", false)):
				_update_gravity_transfer()
				var surface_depths: Array[bool] = []
				surface_depths.resize(rules.snake.cells.size())
				burrow.restore_depth_pose(surface_depths, rules.snake.cells)
				_sync_burrow_rules()
				movement_history.reset(rules, burrow)
				board_view.hold_grid_pose(rules)
			if rules.phase != RulesScript.Phase.GAME_OVER and not blocked_step and not bool(step_result.get("safe_repositioned", false)):
				emerged = burrow.after_move(previous, rules.snake.cells)
				_sync_burrow_rules()
				if power_up_manager.ability_level(PowerUpManager.REWIND) > 0 or power_up_manager.ability_level(PowerUpManager.PHOENIX) > 0:
					movement_history.record(rules, burrow)
			if bool(step_result.get("portal_used", false)):
				if not _unstoppable():
					if power_up_manager.use_portal():
						_record_ability("wall_portal", true)
						_run_event(&"hit_received", {"protection": "wall_portal"})
				else: board_view.play_ability_effect("galactic_wall", step_result["from"])
				board_view.play_portal(step_result["from"], step_result["to"], rules.snake.direction)
			if bool(step_result.get("self_blocked", false)) and not step_result.get("protected_self_blocked", false) and not _sandbox_immortal() and not power_up_manager.phoenix_protected():
				var shield_hit: Dictionary = power_up_manager.absorb_collision("self")
				_record_shield_hit(shield_hit)
			_ensure_enemy_safe_food()
			if blocked_step or bool(step_result.get("safe_repositioned", false)):
				board_view.hold_grid_pose(rules)
			else:
				board_view.advance_step(previous, rules, int(step_result.get("apple_value", 0)), movement_step_seconds())
				if rules.phase != RulesScript.Phase.GAME_OVER:
					if step_result.has("gravity_entry"):
						_begin_gravity_transfer(step_result.gravity_entry)
					_update_gravity_transfer()
				if step_result.has("wormhole_entry") and rules.phase != RulesScript.Phase.GAME_OVER:
					ability_pack.use_gate()
					var aperture: String = "wormhole_portal_a" if ability_pack.gate_index(rules.snake.head) == 0 else "wormhole_portal_b"
					ability_pack.effect(aperture, rules.snake.head, 60.0)
					_record_ability("wormhole", true)
				if ability_pack.ready("bomb_tail") and not rules.snake.cells.has(previous[-1]):
					ability_pack.leave_tail(previous[-1])
				if rules.snake.cells.size() != previous.size(): _report_achievement_length()
				if rules.snake.head != previous[0]:
					risk_events.departed(previous[0], rules, departed_underground)
					extended.leave_cell(previous[0], power_up_manager)
					if power_up_manager.ability_level("fire_tail") > 0: _sfx("fire_tail")
			if rules.score == old_score + 1:
				_credit_real_apple(int(step_result.get("apple_value", 1)), false, bool(step_result.get("apple_duplicate", false)))
				if screen != "playing": return
				menus.pulse_score(board_view.bite_strength)
			if sandbox.active and rules.phase == RulesScript.Phase.WON:
				# The shared full-board rule is a successful test outcome even
				# when the user disabled the timer, never a permanently stuck run.
				round_manager.state = RoundManagerScript.State.VICTORY if round_manager.round_number == 20 else RoundManagerScript.State.ROUND_COMPLETE
				_finish_timed_round()
				return
			if rules.phase == RulesScript.Phase.GAME_OVER:
				var cause := "self" if rules.board.contains(step_result.get("to", rules.snake.head)) else "wall"
				if (_unstoppable() and bool(step_result.get("self_collision", false))) or not _try_phoenix():
					extended.reset()
					power_up_manager.clear_galactic_on_death()
					_present_power_ups()
					round_manager.fail_run()
					_finish_run_statistics(false, cause)
					power_up_manager.on_round_ended(round_manager.round_number)
					_open_screen("dying")
					board_view.present(rules, 1.0)
					board_view.start_death(death_duration, cause)
					return
			if _check_event_contact(): return
			if emerged and _check_burrow_emergence(): return
			_resolve_predator_contact()
			if _actual_enemy_contact():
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
	var remainder: float = round_manager.active_time_budget(maxf(0.0, seconds - consumed))
	if run_statistics.active and not sandbox.active: run_statistics.data.seconds += remainder
	var timed_emergence: bool = _advance_power_up_time(remainder)
	var enemies_running: bool = not sandbox.active or not sandbox.enemies_paused
	if enemies_running: enemy_director.advance_effect_time(remainder)
	if remainder > 0.0 and not movement_history.rewinding:
		_advance_gravity_jump(remainder, enemies_running)
	if not sandbox.active or (not sandbox.timer_paused and not sandbox.timer_disabled): round_manager.advance_time(maxf(0.0, seconds - consumed))
	if _finish_timed_round(): return
	if timed_emergence and _check_burrow_emergence(): return
	if _check_event_contact(): return
	if not movement_history.rewinding and _actual_enemy_contact():
		if _fail_from_enemy(): return
	_advance_ghost(remainder)
	if difficulty == "extreme": _advance_frame_magnet(remainder)
	# No Snake catch-up after a stalled frame, but the promised hold duration
	# still consumes the full active time counted by the round clock.
	control_effects.advance_web_time(maxf(0.0, seconds - consumed))
	if not sandbox.active or not sandbox.enemies_paused: enemy_director.synchronize_round_time(_round_elapsed_seconds(), rules)
	if difficulty != "extreme": _advance_magnet(seconds if _cosmic() else minf(seconds, 0.10))
	enemy_director.set_time_slow(power_up_manager.ability_active(PowerUpManager.SLOW))
	enemy_director.set_predator(power_up_manager.ability_active(PowerUpManager.PREDATOR))
	_update_round_hud()
	_present_enemies()
	_present_power_ups()


func _advance_power_up_time(seconds: float) -> bool:
	_combo_left = maxf(0.0, _combo_left - seconds)
	if not ability_pack.levels.is_empty():
		var level: int = ability_pack.levels.get("wormhole", 0)
		if level > 0 and ability_pack.gate_retry <= seconds and (ability_pack.gates.is_empty() or ability_pack.gate_layout_level != level):
			ability_pack.advance(seconds, rules, enemy_director, _event_portal_hazards())
		else:
			ability_pack.advance(seconds, rules, enemy_director)
	var interval_before: float = movement_step_seconds()
	if run_statistics.active and not sandbox.active and not control_effects.movement_stopped() and not movement_history.rewinding:
		var sprint_seconds: float = extended.active_sprint_seconds(seconds)
		if sprint_seconds > 0.0: _run_event(&"sprint_time", {"seconds": sprint_seconds})
	for event in extended.advance(seconds, power_up_manager, rules, enemy_director):
		board_view.play_ability_effect(event.kind, event.cell)
	if interval_before > 0: elapsed *= movement_step_seconds() / interval_before
	_configure_extended_enemies()
	if power_up_manager.advance_gameplay(seconds):
		board_view.play_shield_effect("recharge")
	var emerged: bool = burrow.advance_time(seconds, rules.snake.cells)
	if emerged:
		_sync_burrow_rules()
		if not movement_history.rewinding: movement_history.record(rules, burrow)
	_advance_rewind(seconds)
	return emerged


func _auto_ready(id: String) -> bool:
	return preferences.auto_enabled(id) and power_up_manager.can_activate_ability(id)


func _try_auto_rewind() -> bool:
	return not power_up_manager.auto_rewind_used and not _sandbox_immortal() and not power_up_manager.phoenix_protected() \
		and _auto_ready(PowerUpManager.REWIND) and _activate_ability(PowerUpManager.REWIND, true)


func _auto_rewind_pose_is_safe(pose: Dictionary) -> bool:
	if not _rewind_pose_is_safe(pose): return false
	var next: Vector2i = pose.cells[0] + pose.direction
	if not rules.board.contains(next):
		if not _unstoppable() and not power_up_manager.portal_available(): return false
		next = Vector2i(posmod(next.x, rules.board.columns), posmod(next.y, rules.board.rows))
	var body: Array = pose.cells
	var grows: bool = rules.pending_growth_count() > 0 or (next == rules.food and not rules.food_in_flight) or rules.extra_at(next) >= 0
	var index: int = body.find(next)
	if index >= 0 and (grows or index != body.size() - 1): return false
	var contact: Array[Vector2i] = [next]
	return not enemy_director.hits_snake(contact)


func _update_auto_abilities(seconds: float) -> void:
	if movement_history.rewinding or rules.phase != RulesScript.Phase.RUNNING: return
	_auto_elapsed -= seconds
	if _auto_elapsed > 0.0: return
	var step := movement_step_seconds()
	_auto_elapsed = clampf(step * 0.75, 0.04, 0.12)
	if not _unstoppable() and not _sandbox_immortal() and not (sandbox.active and sandbox.enemies_paused):
		var available: Dictionary = {}
		for id in [PowerUpManager.FROST, PowerUpManager.SHOCK, PowerUpManager.SLOW, PowerUpManager.PREDATOR]:
			if _auto_ready(id): available[id] = power_up_manager.ability_config(id)
		if not available.is_empty():
			var first_step := maxf(0.0, step - elapsed) + web_remaining
			var path := AutoAbilities.player_path(rules, step, first_step, control_effects.forecast_turn_delays(),
				burrow.active, power_up_manager.portal_available())
			var decision: String = AutoAbilities.choose(enemy_director.snapshot(true), path, rules.snake.head,
				available, burrow.active, power_up_manager.ability_effect_remaining(PowerUpManager.PREDATOR),
				power_up_manager.ability_active(PowerUpManager.SLOW))
			if not decision.is_empty() and _activate_ability(decision, true): return
	if _auto_ready(PowerUpManager.DOUBLE) and not ghost_snake.active:
		var has_food: bool = rules.board.contains(rules.food) and not rules.food_in_flight
		for apple in rules.extra_food:
			if not bool(apple.get("claimed", false)): has_food = true
		var duration: float = float(power_up_manager.ability_config(PowerUpManager.DOUBLE).duration)
		if has_food and (round_manager.remaining_seconds >= duration * 0.5 or (sandbox.active and (sandbox.timer_paused or sandbox.timer_disabled))):
			_activate_ability(PowerUpManager.DOUBLE, true)


func _rewind_pose_is_safe(pose: Dictionary) -> bool:
	if not pose.depths.is_empty() and bool(pose.depths[0]) and not burrow.active: return false
	# A timed dig can end during the replay, and crossing an earlier surface
	# pose retires the current tunnel. Judge the destination's actual depth.
	var projected: Dictionary = pose.duplicate(true)
	var keeps_tunnel: bool = burrow.active and bool(pose.get("continuous_underground", false))
	if burrow.level == 4 and burrow.remaining_seconds <= float(pose.get("rewind_seconds", 0.0)) + 0.000000001:
		keeps_tunnel = false
	if not keeps_tunnel and not projected.depths.is_empty(): projected.depths[0] = false
	return _pose_is_safe(projected)


func _pose_is_safe(pose: Dictionary, force_surface: bool = false, hazards: Dictionary = {}) -> bool:
	var cells: Array[Vector2i] = pose.cells
	if cells.size() != rules.snake.cells.size(): return false
	var seen: Dictionary = {}
	var surface: Array[Vector2i] = []
	for index in range(cells.size()):
		var cell: Vector2i = cells[index]
		if not rules.board.contains(cell) or seen.has(cell): return false
		seen[cell] = true
		if force_surface or index >= pose.get("depths", []).size() or not bool(pose.depths[index]):
			if hazards.has(cell) or risk_events.lava.has(cell) or (index == 0 and risk_events.holes.has(cell)): return false
			surface.append(cell)
	return not enemy_director.hits_snake(surface)


func _restore_movement_pose(pose: Dictionary) -> void:
	rules.snake.cells.assign(pose.cells)
	rules.snake.direction = pose.direction
	burrow.restore_depth_pose(pose.depths, rules.snake.cells)
	_sync_burrow_rules()


func _advance_rewind(seconds: float) -> void:
	if not movement_history.rewinding: return
	var crossed := 0
	for pose in movement_history.advance(seconds):
		if pose.cells[0] != rules.snake.head: crossed += 1
		_rewind_trails.push_front(rules.snake.cells.duplicate())
		if _rewind_trails.size() > 3: _rewind_trails.pop_back()
		_restore_movement_pose(pose)
	if crossed > 0: _run_event(&"rewind_moved", {"cells": crossed})
	if movement_history.rewinding:
		_present_rewind()
	else:
		power_up_manager.end_ability(PowerUpManager.REWIND)
		control_effects.clear(rules)
		elapsed = 0.0
		board_view.hold_grid_pose(rules)
		_update_gravity_transfer()
		movement_history.reset(rules, burrow)
		_rewind_trails.clear()


func _present_rewind() -> void:
	if movement_history.rewinding:
		board_view.present_rewind(rules, movement_history.next_pose(), movement_history.progress())


func _advance_ghost(seconds: float) -> void:
	if not ghost_snake.active and ghost_snake.fade <= 0.0: return
	var was_active: bool = ghost_snake.active
	var at: Vector2i = ghost_snake.cells[0] if not ghost_snake.cells.is_empty() else rules.snake.head
	var searches_before: int = ghost_snake.searches
	for pickup in ghost_snake.advance(seconds, rules, enemy_director.danger_cells(), _ghost_steps_in_frame if difficulty == "extreme" else 2):
		if pickup.has("extra_id"):
			var value: int = rules.collect_extra(int(pickup.extra_id), false)
			if value > 0: _credit_real_apple(value, true, rules.last_apple_duplicate)
		else: _collect_ghost_food(pickup.cell, int(pickup.generation))
		if screen != "playing": return
	if difficulty == "extreme": _ghost_steps_in_frame = maxi(0, _ghost_steps_in_frame - (ghost_snake.searches - searches_before))
	if was_active and not ghost_snake.active:
		power_up_manager.end_ability(PowerUpManager.DOUBLE)
		board_view.play_ability_effect("ghost_dissolve", at)


func _advance_frame_magnet(seconds: float) -> void:
	# Preserve Extrem's existing flight budget independently of the retired clock bonus.
	var portion: float = seconds if _cosmic() else minf(seconds, _magnet_seconds_in_frame)
	_magnet_seconds_in_frame = maxf(0.0, _magnet_seconds_in_frame - portion)
	_advance_magnet(portion)


func _check_ghost_contact() -> void:
	if not ghost_snake.active: return
	if ghost_snake.check_contact(enemy_director.danger_cells()):
		power_up_manager.end_ability(PowerUpManager.DOUBLE)
		board_view.play_ability_effect("ghost_dissolve", ghost_snake.cells[0])


func _collect_ghost_food(cell: Vector2i, generation: int) -> void:
	var value: int = rules.collect_ghost_food(cell, generation)
	if value <= 0: return
	_credit_real_apple(value, true)
	if screen != "playing": return
	board_view.play_apple_collection(value == 5, Layout.cell_center(cell))
	menus.pulse_score()
	_ensure_enemy_safe_food()
	_update_round_hud()


func _resolve_predator_contact() -> void:
	if power_up_manager.passive_owned("black_hole") and not _unstoppable():
		for event in enemy_director.resolve_black_hole_contact(rules.snake.cells): board_view.play_ability_effect("black_implode", event.cell)
	if _unstoppable():
		enemy_director.set_unstoppable(true)
		_play_galactic_destruction(enemy_director.resolve_unstoppable_contact(rules.snake.cells))
		return
	if not power_up_manager.ability_active(PowerUpManager.PREDATOR): return
	for defeated in enemy_director.resolve_predator_contact(rules.enemy_contact_cells()):
		board_view.play_ability_effect("enemy_destroyed", defeated.get("cell", rules.snake.head))


func _revival_direction(pose: Dictionary, danger: Dictionary) -> Vector2i:
	var candidates: Array[Vector2i] = [pose.direction]
	for heading in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if heading not in candidates: candidates.append(heading)
	for heading in candidates:
		var next: Vector2i = pose.cells[0] + heading
		if not rules.board.contains(next) and power_up_manager.portal_available():
			next = Vector2i(posmod(next.x, rules.board.columns), posmod(next.y, rules.board.rows))
		var occupied: Array = pose.cells.duplicate()
		var growing: bool = rules.pending_growth_count() > 0 or (next == rules.food and not rules.food_in_flight)
		if not growing: occupied.pop_back()
		if rules.board.contains(next) and next not in occupied and not danger.has(next) and not risk_events.lava.has(next) and not risk_events.holes.has(next): return heading
	return Vector2i.ZERO


func _find_revival_pose() -> Dictionary:
	var danger: Dictionary = {}
	for cell in enemy_director.danger_cells(): danger[cell] = true
	for pose in movement_history.recent_poses(rules.snake.cells.size()):
		if not _pose_is_safe(pose, true, danger): continue
		var heading: Vector2i = _revival_direction(pose, danger)
		if heading != Vector2i.ZERO:
			pose.direction = heading
			pose.depths.fill(false)
			return pose
	# Search valid translations of the complete current body, retaining length
	# and the existing wrapped edges. This runs only for a genuinely lethal hit.
	var empty: Array[Vector2i] = []
	var heads: Array[Vector2i] = rules.board.free_cells(empty)
	heads.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(rules.snake.head) < b.distance_squared_to(rules.snake.head))
	for head in heads:
		var cells: Array[Vector2i] = []
		var depths: Array[bool] = []
		for cell in rules.snake.cells:
			var translated: Vector2i = cell + head - rules.snake.head
			cells.append(Vector2i(posmod(translated.x, rules.board.columns), posmod(translated.y, rules.board.rows)))
			depths.append(false)
		var pose: Dictionary = {"cells": cells, "depths": depths, "direction": rules.snake.direction}
		if not _pose_is_safe(pose, true, danger): continue
		var heading: Vector2i = _revival_direction(pose, danger)
		if heading != Vector2i.ZERO:
			pose.direction = heading
			return pose
	return {}


func _try_phoenix() -> bool:
	var temporary: bool = risk_events.phoenix_until >= round_manager.round_number and risk_events.phoenix_until > 0
	if not temporary and not power_up_manager.phoenix_available(): return false
	var pose: Dictionary = _find_revival_pose()
	if pose.is_empty(): return false
	if temporary:
		var checkpoint: Dictionary = run_checkpoint.load_checkpoint() if _checkpoint_enabled_run and run_checkpoint != null else {}
		if checkpoint.get("risk_events") is Dictionary:
			checkpoint.risk_events.phoenix = 0
			if not run_checkpoint.save(checkpoint):
				_checkpoint_error = run_checkpoint.error_message
				temporary = false
		if temporary:
			risk_events.phoenix_until = 0
			power_up_manager.event_phoenix_grace = 0.15
	if not temporary and not power_up_manager.consume_phoenix(): return false
	_record_ability("phoenix", true)
	_run_event(&"hit_received", {"protection": "phoenix"})
	rules.phase = RulesScript.Phase.RUNNING
	control_effects.clear(rules)
	_restore_movement_pose(pose)
	elapsed = 0.0
	board_view.hold_grid_pose(rules)
	movement_history.reset(rules, burrow)
	board_view.play_ability_effect("phoenix", rules.snake.head)
	_present_power_ups()
	_update_round_hud()
	return true


func _present_power_ups() -> void:
	var state: Dictionary = {}
	if _uses_round_gameplay():
		state = power_up_manager.board_effects_snapshot()
		state["extended"] = extended.snapshot(power_up_manager, rules, false)
	board_view.set_burrow_state(burrow.snapshot() if _uses_round_gameplay() else {})
	board_view.set_power_up_state(state)
	if _uses_round_gameplay():
		state["ghost"] = ghost_snake.snapshot()
		state["rewind_active"] = movement_history.rewinding
		state["rewind_trails"] = _rewind_trails.duplicate(true)
	# Active artwork does not consume extended flames/apples/decoys. The
	# passive view already owns that detached snapshot through its shallow copy.
	state.erase("extended")
	board_view.set_new_ability_state(state)


func _ability_snapshot(hud_only: bool = false) -> Dictionary:
	var result: Dictionary = power_up_manager.ability_snapshot()
	result["auto_abilities"] = preferences.auto_abilities.duplicate()
	result["extended"] = extended.hud_snapshot(power_up_manager) if hud_only else extended.snapshot(power_up_manager, rules)
	if not ability_pack.levels.is_empty():
		var status: Dictionary = ability_pack.hud_state()
		for id in ability_pack.levels:
			var definition = power_up_manager._definitions[id]
			result.extended.products.append({"id": id, "icon": definition.icon, "name": definition.display_name,
				"level": ability_pack.levels[id], "rarity": definition.rarity, "status": status.get(id, "")})
	if hud_only:
		var levels := {}
		for id in power_up_manager._owned:
			levels[id] = power_up_manager._owned[id].level
		if levels != _hud_owned_levels:
			_hud_owned_levels = levels
			_hud_owned_items = {}
			for item in power_up_manager.owned_snapshot():
				item.description = power_up_manager._definitions[item.id].description_for_level(int(item.level))
				_hud_owned_items[item.id] = item
		result.hud_owned = _hud_owned_items
		result.wormhole_cooldown = ability_pack.gate_cooldown
		result.event_phoenix_rounds = maxi(0, risk_events.phoenix_until - round_manager.round_number + 1)
	result.merge(burrow.hud_snapshot(), true)
	return result


func _sync_burrow_rules() -> void:
	rules.segment_underground.assign(burrow.depths if burrow.level > 0 else [])
	if is_instance_valid(board_view): board_view.set_burrow_state(burrow.snapshot())


func _check_burrow_emergence() -> bool:
	enemy_director.intercept_projectiles(rules)
	var head_only: Array[Vector2i] = [rules.snake.head]
	if enemy_director.hits_snake(head_only):
		return _fail_from_enemy(true)
	return false


func _try_claim_magnet_food() -> void:
	if (burrow.active or movement_history.rewinding) and not _cosmic(): return
	if apple_flight.active or rules.food_in_flight or rules.food == Vector2i(-1, -1): return
	var radius: float = power_up_manager.magnet_radius()
	var segment: int = 0
	if not _cosmic() and (radius <= 0.0 or Vector2(rules.food).distance_to(Vector2(rules.snake.head)) > radius):
		# The head stays the main collector; only otherwise may a segment pull.
		segment = AppleFlight.segment_magnet_target(rules, power_up_manager.segment_magnet_radius(), rules.food)
		if segment <= 0: return
	var claimed: Dictionary = rules.claim_food()
	if claimed.is_empty(): return
	var origin: Vector2 = Layout.BOARD_RECT.position + (Vector2(claimed.cell) + Vector2(0.5, 0.5)) * Layout.CELL_SIZE
	apple_flight.start(origin, bool(claimed.golden), _cosmic())
	apple_flight.segment = segment
	board_view.set_apple_flight(apple_flight.snapshot())


func _advance_magnet(seconds: float) -> void:
	if screen == "playing" and rules.phase == RulesScript.Phase.RUNNING and (not rules.extra_food.is_empty() or not extended.flights.is_empty()):
		var before_extra := step_seconds()
		var collected: Array[Dictionary] = extended.advance_extra_apples(seconds, power_up_manager, rules, board_view.visual_head_position(), burrow.active or movement_history.rewinding)
		elapsed *= step_seconds() / before_extra
		for apple in collected:
			_credit_real_apple(int(apple.value), false, bool(apple.duplicate))
			if screen != "playing": return
			board_view.play_apple_collection(bool(apple.golden))
			if _cosmic(): board_view.play_ability_effect("cosmic_collect", rules.snake.head)
	if screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or ((burrow.active or movement_history.rewinding) and not _cosmic()): return
	board_view.present(rules, elapsed / movement_step_seconds())
	_try_claim_magnet_food()
	if not apple_flight.active: return
	apple_flight.cosmic = _cosmic()
	var head: Vector2 = AppleFlight.magnet_target_position(rules, apple_flight.segment, board_view.visual_head_position())
	if apple_flight.advance(seconds, head, Layout.CELL_SIZE, movement_step_seconds()):
		var before_claim := step_seconds()
		var value: int = rules.collect_claimed_food(power_up_manager.COSMIC_MAX_LENGTH if _cosmic() else 0)
		if value > 0:
			elapsed *= step_seconds() / before_claim
			_credit_real_apple(value)
			if screen != "playing": return
			board_view.play_apple_collection(value == 5)
			if _cosmic(): board_view.play_ability_effect("cosmic_collect", rules.snake.head)
			menus.pulse_score()
			_ensure_enemy_safe_food()
	# Claim the successor immediately, but never recursively advance/collect it.
	if _cosmic() and not apple_flight.active: _try_claim_magnet_food()
	board_view.set_apple_flight(apple_flight.snapshot())
	board_view.present(rules, elapsed / movement_step_seconds())


func _cancel_apple_flight() -> void:
	apple_flight.reset()
	rules.cancel_food_flight()
	if is_instance_valid(board_view): board_view.set_apple_flight({})

func _round_elapsed_seconds() -> float:
	if difficulty == "extreme": return round_manager.elapsed_round_seconds()
	return round_manager.Schedule.duration_for(round_manager.round_number) - round_manager.remaining_seconds

func _advance_enemy_status(seconds: float) -> void:
	control_effects.advance_time(seconds, rules)

func _apply_enemy_status() -> void:
	if _unstoppable():
		if frost_remaining > 0.0 or control_effects.movement_stopped(): control_effects.clear(rules)
		_set_gravity_active(false)
		return
	if _uses_round_gameplay() and screen == "playing" and rules.phase == RulesScript.Phase.RUNNING:
		if burrow.active or movement_history.rewinding: return
		var was_stopped: bool = control_effects.movement_stopped()
		var contacts: Dictionary = enemy_director.status_at(rules.snake.head, rules.enemy_contact_cells())
		_set_gravity_active(bool(contacts.get("gravity", false)))
		control_effects.apply_contacts(rules, contacts)
		if not was_stopped and control_effects.movement_stopped():
			board_view.floor_impact(Layout.cell_center(rules.snake.head), 0.95)
			board_view.hold_grid_pose(rules)

func _clear_enemy_status() -> void:
	control_effects.clear(rules)
	_set_gravity_active(false)

func _apply_enemy_pickups() -> void:
	if not _uses_round_gameplay() or screen != "playing" or rules.phase != RulesScript.Phase.RUNNING or burrow.active or movement_history.rewinding:
		return
	var contact: Dictionary = enemy_director.resolve_head_contact(rules)
	var penalty: int = int(contact.get("apple_penalty", 0))
	if penalty > 0:
		# The actor removes the decoy before reporting it. Repeated checks in the
		# same frame cannot charge again, and the existing wallet rejects overdrafts.
		if not sandbox.active and not _unstoppable(): round_manager.wallet.try_spend(penalty)
		_update_round_hud()

func _ensure_enemy_safe_food() -> void:
	if rules.phase == RulesScript.Phase.WON or rules.food_in_flight:
		return
	var hydra_round := _is_hydra_round()
	if rules.food == Vector2i(-1, -1) or not _event_food_allowed(rules.food) or enemy_director.is_cell_reserved(rules.food, hydra_round):
		_relocate_enemy_food()


func _relocate_enemy_food(new_apple: bool = false) -> void:
	if rules.food_in_flight: return
	var occupied: Array[Vector2i] = rules.snake.cells.duplicate()
	var reserved: Array[Vector2i] = enemy_director.reserved_cells()
	occupied.append_array(reserved)
	if ghost_snake.active: occupied.append_array(ghost_snake.cells)
	var free: Array[Vector2i] = rules.board.free_cells(occupied)
	if _uses_round_gameplay() and round_manager.round_number == HydraBalance.ROUND_NUMBER:
		for actor in enemy_director.actors:
			if not actor is SnakeChaosHydraBoss: continue
			var hazards: Array[Vector2i] = actor.reserved_cells()
			var near_hazards := {}
			for hazard in hazards:
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var offset := Vector2i(dx, dy)
						if offset.length_squared() <= SnakeChaosHydraBoss.HAZARD_FOOD_RADIUS_SQUARED:
							near_hazards[hazard + offset] = true
			var blocked := {}
			for spot in reserved:
				blocked[spot] = true
			blocked.erase(rules.snake.head)
			var reachable := {}
			for spot in preload("res://scripts/enemies/worm_navigation.gd").flood(
					rules.snake.head, blocked, rules.board.columns, rules.board.rows):
				reachable[spot] = true
			free = free.filter(func(spot: Vector2i) -> bool:
				return reachable.has(spot) and not near_hazards.has(spot))
			break
	# If an almost full board has no safe food cell, wait for a free cell on
	# the next active tick. Enemy occupancy never grants a false full-board win.
	rules.place_food(free, new_apple or rules.food == Vector2i(-1, -1))

func _fail_from_enemy(ignore_shield: bool = false, event_hazard: String = "") -> bool:
	if _unstoppable() and event_hazard.is_empty():
		_resolve_predator_contact()
		return false
	if screen != "playing" or not _uses_round_gameplay():
		return false
	if _sandbox_immortal() or movement_history.rewinding or power_up_manager.phoenix_protected(): return false
	if ability_pack.shedding_grace > 0.0 or (not ignore_shield and power_up_manager.shield_protects("enemy")):
		return false
	if _try_shedding():
		return false
	if _try_auto_rewind():
		_run_event(&"hit_received", {"protection": "rewind"})
		return true
	var shield_hit: Dictionary = {"blocked": false} if ignore_shield else power_up_manager.absorb_collision("enemy")
	if bool(shield_hit.get("blocked", false)):
		_record_shield_hit(shield_hit)
		_present_power_ups()
		return false
	if _try_phoenix(): return false
	var impacts: Array[Vector2i] = []
	for segment in rules.enemy_contact_cells():
		var one_cell: Array[Vector2i] = [segment]
		if enemy_director.hits_snake(one_cell):
			impacts.append(segment)
	if impacts.is_empty():
		impacts.append(rules.snake.head)
	rules.phase = RulesScript.Phase.GAME_OVER
	rules.clear_turns()
	extended.reset()
	power_up_manager.clear_galactic_on_death()
	_present_power_ups()
	round_manager.fail_run()
	var cause: String = enemy_director.collision_source(rules.enemy_contact_cells()) if event_hazard.is_empty() else event_hazard
	_finish_run_statistics(false, cause)
	power_up_manager.on_round_ended(round_manager.round_number)
	_open_screen("dying")
	enemy_view.play_collision_feedback(impacts)
	board_view.present(rules, 1.0)
	var material: String = enemy_view.impact_material(impacts[0], cause) if event_hazard.is_empty() else event_hazard
	board_view.start_death(death_duration, material, impacts[0])
	return true

func _clear_enemies() -> void:
	_reset_gravity_transfer()
	movement_history.reset()
	ghost_snake.reset()
	_rewind_trails.clear()
	_clear_enemy_status()
	_clear_boss_presentation()
	enemy_director.clear()
	if is_instance_valid(enemy_view):
		enemy_view.clear()

func _present_enemies() -> void:
	_enemy_presentation_serial += 1
	if not is_instance_valid(enemy_view):
		return
	enemy_view.player_cell = rules.snake.head if screen == "playing" else Vector2i(-100, -100)
	var finish_visible: bool = screen in ["boss_finish", "final_boss_finish"] or (screen == "pause" and _pause_return_screen in ["boss_finish", "final_boss_finish"])
	if finish_visible and _boss_finish_remaining > 0.0 and not _boss_finish_snapshot.is_empty():
		var snapshot: Dictionary = _boss_finish_snapshot.duplicate(true)
		snapshot["finish_progress"] = 1.0 - _boss_finish_remaining / _boss_finish_seconds()
		for actor in snapshot.get("actors", []):
			actor["finish_progress"] = snapshot["finish_progress"]
		enemy_view.present(snapshot, background_id, true)
	elif _uses_round_gameplay() and screen in ["playing", "boss_intro", "pause", "sandbox_menu"]:
		var snapshot: Dictionary = enemy_director.snapshot(false, true)
		# Public phase_left is the earliest attack/field boundary. Presentation
		# needs the actor's movement clock, without changing that scheduling API.
		var actor_states: Array = snapshot.get("actors", [])
		for index in range(mini(actor_states.size(), enemy_director.actors.size())):
			actor_states[index]["_motion"] = {"left": float(enemy_director.actors[index].phase_left)}
		if _is_boss_round():
			snapshot["intro_progress"] = 1.0 - boss_intro_remaining / _boss_intro_seconds()
			for actor in snapshot.get("actors", []):
				actor["intro_progress"] = snapshot["intro_progress"]
		enemy_view.present(snapshot, background_id, true)
	elif screen != "dying":
		enemy_view.clear()

func _finish_timed_round() -> bool:
	if round_manager.state not in [RoundManagerScript.State.ROUND_COMPLETE, RoundManagerScript.State.VICTORY]:
		return false
	if screen != "playing":
		return false
	_sfx("round_complete")
	if _is_boss_round(): _sfx("boss_destroyed")
	rules.clear_turns()
	rules.phase = RulesScript.Phase.PAUSED
	board_view.present(rules, 1.0)
	power_up_manager.on_round_ended(round_manager.round_number)
	if sandbox.active:
		if not risk_events.event_id.is_empty(): _cycle_run_background()
		_clear_active_event()
		_open_screen("sandbox_complete")
		return true
	if _is_boss_round():
		_run_event(&"boss_defeated", {"id": "chaos_hydra" if _is_hydra_round() else "machine_worm"})
	var bounty_level: int = power_up_manager.ability_level("snake_bounty")
	_complete_risk_event()
	if bounty_level > 0:
		@warning_ignore("integer_division")
		var bonus: int = maxi(0, rules.snake.cells.size() - 1) / (6 - bounty_level)
		round_manager.wallet.balance += bonus
		var notice := "Schlangenprämie: +%d Äpfel" % bonus
		risk_events.reward_notice = notice if risk_events.reward_notice.is_empty() else risk_events.reward_notice + " · " + notice
	_clear_active_event()
	_run_event(&"round_completed", {"round": round_manager.round_number})
	if round_manager.state == RoundManagerScript.State.VICTORY: _finish_run_statistics(true)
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
	if not _uses_round_gameplay():
		return
	var data: Dictionary = round_manager.snapshot()
	data["abilities"] = _ability_snapshot(true)
	data["event_hud"] = _event_hud()
	if _is_boss_round():
		data.merge(_boss_hud_context())
		menus.update_round_hud(data)
		return
	var signature: String = "%s/%s/%s/%s" % [data["round_number"], data["time_text"], data["round_apples"], data["balance"]]
	signature += str(data.event_hud)
	var abilities: Dictionary = data.get("abilities", {})
	if signature != _round_hud_signature or abilities != _round_hud_abilities:
		_round_hud_signature = signature
		_round_hud_abilities = abilities
		menus.update_round_hud(data)

func _on_death_finished() -> void:
	if screen != "dying" or rules.phase != RulesScript.Phase.GAME_OVER:
		return
	if mode == "classic":
		_refresh_scores()
	_open_screen("sandbox_death" if sandbox.active else "game_over")

func _process(delta: float) -> void:
	if screen == "shop" and _shop_lock_presented and not _shop_entry_locked():
		_shop_lock_presented = false
		menus.update_shop_context(context())
	var presented_before: int = _enemy_presentation_serial
	if automatic_ticks:
		advance(0.0 if _ignore_frame_time else delta)
	_ignore_frame_time = false
	_update_music_visuals()
	board_view.lightning_runner = run_character_id == "lightning" and _uses_round_gameplay()
	var alpha: float = elapsed / movement_step_seconds() if screen in ["playing", "pause", "sandbox_menu"] and rules.phase != RulesScript.Phase.WON else 1.0
	if movement_history.rewinding: _present_rewind()
	else: board_view.present(rules, alpha)
	# Screen transitions and Sandbox edits present their own frozen pose.
	if presented_before == _enemy_presentation_serial and screen in ["playing", "boss_intro"] and _uses_round_gameplay():
		_present_enemies()

func _update_music_visuals() -> void:
	if not is_instance_valid(audio_manager): return
	# Pause holds the rendered pose. Resume samples the real music position anew;
	# no visual clock accumulates an offset while the game is stopped.
	if screen == "pause" or (screen == "audio" and _audio_return_screen == "pause"): return
	var rhythm: Dictionary = audio_manager.rhythm_snapshot()
	if not music_sync_effects:
		rhythm["active"] = false
		rhythm["pulse"] = 0.0
		rhythm["downbeat"] = 0.0
		rhythm["half_pulse"] = 0.0
		rhythm["bass_pulse"] = 0.0
	_last_rhythm = rhythm
	board_view.set_rhythm_state(rhythm)
	if is_instance_valid(enemy_view): enemy_view.set_rhythm_state(rhythm if skin_effects else RHYTHM_OFF)
	# Covered/frozen world layers retain their pose; the shop has its own accent.
	if not world_environment.suspended: world_environment.set_rhythm_state(rhythm)
	menus.set_rhythm_state(rhythm)


func _start_sandbox() -> void:
	if not can_access_sandbox() or screen not in ["main", "modes"]: return
	var previous_difficulty: String = difficulty
	_clear_enemies()
	_reset_power_up_run()
	round_manager.reset()
	sandbox.start()
	_sandbox_previous_difficulty = previous_difficulty
	mode = "sandbox"
	if selected_character_id == Characters.EVENT_MAGNET:
		run_character_id = selected_character_id
		power_up_manager.start_character(run_character_id)
	power_up_manager.set_sandbox_enabled(true)
	enemy_director.set_sandbox_enabled(true)
	rules.phase = RulesScript.Phase.MENU
	rules.clear_turns()
	_open_screen("sandbox_menu")


func _start_sandbox_round(number: int) -> void:
	if not can_access_sandbox() or not sandbox.active or not sandbox.set_round_number(number): return
	if not round_manager.start_test_round(number): return
	power_up_manager.sandbox_begin_round(number)
	_sandbox_in_session = true
	_sandbox_return_screen = "playing"
	_start_roguelike_round()


func _on_sandbox_toggle() -> void:
	if not can_access_sandbox() or not sandbox.active: return
	if screen == "sandbox_menu": _resume_sandbox()
	elif screen in ["playing", "boss_intro", "pause", "dying", "sandbox_death", "sandbox_complete"]:
		_open_sandbox_panel()


func _open_sandbox_panel() -> void:
	if not can_access_sandbox() or not sandbox.active: return
	if screen != "sandbox_menu":
		_sandbox_return_screen = screen
		if screen in ["playing", "boss_intro"]:
			round_manager.pause()
			if rules.phase == RulesScript.Phase.RUNNING: rules.toggle_pause()
		control_effects.clear_pending(rules)
		_open_screen("sandbox_menu", true)
	else:
		menus.update_sandbox_context(context())


func _resume_sandbox() -> void:
	if not can_access_sandbox() or not sandbox.active or screen != "sandbox_menu" or not _sandbox_in_session: return
	if _sandbox_return_screen not in ["playing", "boss_intro", "pause", "dying", "sandbox_death", "sandbox_complete"]: return
	if _sandbox_return_screen in ["playing", "boss_intro"]:
		round_manager.resume()
		if rules.phase == RulesScript.Phase.PAUSED: rules.toggle_pause()
	_open_screen(_sandbox_return_screen, true)


func _sync_sandbox_presentation() -> void:
	var speed: float = sandbox.game_speed if sandbox.active else 1.0
	if is_instance_valid(board_view): board_view.animation_speed = speed
	if is_instance_valid(enemy_view):
		enemy_view.animation_speed = speed
		enemy_view.set_animations_paused(screen not in ["playing", "boss_intro", "boss_finish", "final_boss_finish", "dying"] or (sandbox.active and sandbox.enemies_paused))
	if is_instance_valid(world_environment): world_environment.animation_speed = speed


func _handle_sandbox_action(action: String) -> void:
	if not can_access_sandbox(): return
	var parts: PackedStringArray = action.split(":")
	if parts.size() < 2: return
	var command: String = parts[1]
	if command == "open" and screen in ["main", "modes"]:
		_start_sandbox()
		return
	if not sandbox.active or mode != "sandbox": return
	if command in ["open", "select"]:
		if screen in ["sandbox_menu", "sandbox_death", "sandbox_complete", "playing", "boss_intro", "pause"]:
			_open_sandbox_panel()
			if command == "select" and is_instance_valid(menus.sandbox_view): menus.sandbox_view.tabs.current_tab = 0
		return
	if screen not in ["sandbox_menu", "sandbox_death", "sandbox_complete"]: return
	if command == "event" and parts.size() == 3 and RiskEvents.EVENTS.has(parts[2]):
		_sandbox_event = parts[2]
		_start_sandbox_round(1)
		return
	match command:
		"exit":
			_main_menu()
			return
		"resume":
			_resume_sandbox()
			return
		"round":
			_sandbox_event = ""
			if parts.size() == 3 and parts[2].is_valid_int(): _start_sandbox_round(int(parts[2]))
			return
		"restart":
			_start_sandbox_round(maxi(1, round_manager.round_number))
			return
		"next":
			_start_sandbox_round(mini(20, maxi(1, round_manager.round_number + 1)))
			return
		"previous":
			_start_sandbox_round(maxi(1, round_manager.round_number - 1))
			return
	if screen != "sandbox_menu": return
	if command in ["shop_test", "shop_unlimited"]:
		power_up_manager.open_sandbox_shop(clampi(round_manager.round_number, 1, 19), 30 if command == "shop_test" else -1)
		_shop_closing = false
		_open_screen("shop", true)
		return
	match command:
		"immortal": sandbox.set_immortal(not sandbox.immortal)
		"difficulty":
			if parts.size() == 3 and parts[2] in ["easy", "normal", "hard", "extreme"]:
				difficulty = parts[2]
				if _sandbox_in_session:
					_start_sandbox_round(maxi(1, round_manager.round_number))
					return
		"saved_apples":
			if parts.size() == 3 and parts[2].is_valid_int(): sandbox.set_saved_apple_test_balance(int(parts[2]))
		"saved_apples_clear":
			sandbox.set_saved_apple_test_balance(-1)
		"timer_pause": sandbox.set_timer_paused(not sandbox.timer_paused)
		"timer_disable": sandbox.set_timer_disabled(not sandbox.timer_disabled)
		"timer_reset": round_manager.reset_round_timer()
		"speed":
			if parts.size() == 3 and parts[2].is_valid_float(): sandbox.set_game_speed(float(parts[2]))
		"player_speed":
			if parts.size() == 3 and parts[2].is_valid_float():
				var previous: float = movement_step_seconds()
				if sandbox.set_player_speed(float(parts[2])): elapsed *= movement_step_seconds() / previous
		"length":
			if parts.size() == 3 and parts[2].is_valid_int(): _sandbox_set_length(int(parts[2]))
		"apple", "gold_apple": _sandbox_spawn_apple(command == "gold_apple")
		"enemies_pause": sandbox.set_enemies_paused(not sandbox.enemies_paused)
		"enemies_clear":
			enemy_director.clear()
			enemy_view.clear()
			_clear_enemy_status()
		"enemies_respawn":
			if _sandbox_in_session:
				enemy_director.start_round(round_manager.round_number, rules)
				if _is_boss_round() and _sandbox_return_screen != "boss_intro": enemy_director.begin_boss_fight(rules)
				_ensure_enemy_safe_food()
		"spawn":
			if _sandbox_in_session and parts.size() == 4 and parts[3].is_valid_int():
				enemy_director.spawn_existing(parts[2], int(parts[3]), rules)
				_ensure_enemy_safe_food()
		"max_all":
			for item in power_up_manager.sandbox_catalog(maxi(1, round_manager.round_number)):
				_sandbox_set_level(String(item.id), int(item.max_level))
		"reset_all":
			_sandbox_end_runtime()
			ability_pack.reset()
			for id in power_up_manager.registered_ids(): power_up_manager.sandbox_set_level(String(id), 0)
			burrow.reset(0, rules.snake.cells.size())
		"refill_all":
			power_up_manager.sandbox_refill()
			burrow.reset(power_up_manager.burrow_level(), rules.snake.cells.size())
			_refill_drone()
		"cooldown_all": power_up_manager.sandbox_reset_cooldown()
		"end_all": _sandbox_end_runtime()
		"level", "buy", "max", "reset", "refill", "cooldown", "end", "activate":
			if parts.size() >= 3:
				var id: String = parts[2]
				match command:
					"level":
						if parts.size() == 4 and parts[3].is_valid_int(): _sandbox_set_level(id, int(parts[3]))
					"buy": _sandbox_set_level(id, power_up_manager.ability_level(id) + 1)
					"max":
						for item in power_up_manager.sandbox_catalog(maxi(1, round_manager.round_number)):
							if String(item.id) == id: _sandbox_set_level(id, int(item.max_level))
					"reset": _sandbox_set_level(id, 0)
					"refill":
						power_up_manager.sandbox_refill(id)
						if id == PowerUpManager.BURROW: burrow.reset(power_up_manager.burrow_level(), rules.snake.cells.size())
						if id == "shield_drone": _refill_drone()
					"cooldown": power_up_manager.sandbox_reset_cooldown(id)
					"end": _sandbox_end_runtime(id)
					"activate": _sandbox_activate(id)
	_sync_burrow_rules()
	rules.golden_chance = power_up_manager.golden_apple_chance()
	_sync_ability_pack()
	_sync_sandbox_presentation()
	_present_power_ups()
	_present_enemies()
	menus.update_sandbox_context(context())


func _sandbox_set_level(id: String, level: int) -> void:
	if not power_up_manager.sandbox_set_level(id, level): return
	if level > 0: _sfx(_audio_power_up(id))
	_sandbox_end_runtime(id)
	if id == PowerUpManager.BURROW: burrow.reset(level, rules.snake.cells.size())


func _sandbox_end_runtime(id: String = "") -> void:
	power_up_manager.sandbox_end_effect(id)
	enemy_director.sandbox_end_effect(id)
	if id.is_empty() or id == PowerUpManager.BURROW:
		var surface: Array[bool] = []
		surface.resize(rules.snake.cells.size())
		burrow.restore_depth_pose(surface, rules.snake.cells)
	if id.is_empty() or id == PowerUpManager.REWIND:
		movement_history.reset(rules, burrow)
		_rewind_trails.clear()
		board_view.hold_grid_pose(rules)
	if id.is_empty() or id == PowerUpManager.DOUBLE: ghost_snake.reset()
	if id.is_empty() or id in [PowerUpManager.MAGNET, PowerUpManager.SEGMENT_MAGNET]: _cancel_apple_flight()


func _sandbox_activate(id: String) -> void:
	if not _sandbox_in_session or _sandbox_return_screen not in ["playing", "pause"]: return
	# Use the real activation path while the panel remains paused. Its effects
	# become visible immediately and only start consuming time after Resume.
	var previous_rule_phase: int = rules.phase
	var previous_round_state = round_manager.state
	screen = "playing"
	rules.phase = RulesScript.Phase.RUNNING
	round_manager.state = RoundManagerScript.State.RUNNING
	if id == PowerUpManager.BURROW: _on_burrow()
	else: _on_ability(StringName(id))
	screen = "sandbox_menu"
	rules.phase = previous_rule_phase
	round_manager.state = previous_round_state


func _sandbox_set_length(length: int) -> void:
	if not _sandbox_in_session: return
	if not rules.reconfigure_length(length): return
	_sandbox_end_runtime()
	_sync_burrow_rules()
	if rules.food in rules.snake.cells: _relocate_enemy_food()
	board_view.hold_grid_pose(rules)


func _sandbox_spawn_apple(golden: bool) -> void:
	if not _sandbox_in_session: return
	var occupied: Array[Vector2i] = rules.snake.cells.duplicate()
	occupied.append_array(enemy_director.reserved_cells())
	if ghost_snake.active: occupied.append_array(ghost_snake.cells)
	var free: Array[Vector2i] = rules.board.free_cells(occupied)
	if free.is_empty(): return
	_cancel_apple_flight()
	rules.place_food(free, true)
	rules.food_golden = golden
	board_view.present(rules, 1.0)




func _extreme_saved_apples() -> int:
	if difficulty not in ["hard", "extreme"] or not _uses_round_gameplay(): return 0
	return maxi(0, sandbox.saved_apple_test_balance if sandbox.active else round_manager.wallet.balance)


func _extreme_extra_segments() -> int:
	return mini(_extreme_saved_apples(), maxi(0, rules.board.columns * rules.board.rows - _character_base_length()))


func _cosmic() -> bool:
	return _uses_round_gameplay() and power_up_manager.passive_owned(PowerUpManager.COSMIC)


func _unstoppable() -> bool:
	return _uses_round_gameplay() and power_up_manager.passive_owned(PowerUpManager.UNSTOPPABLE)


func _play_galactic_destruction(events: Array) -> void:
	for event in events:
		board_view.play_ability_effect("galactic_boss" if bool(event.get("boss", false)) else "galactic_enemy", event.cell)


func _credit_real_apple(value: int, ghost: bool = false, duplicate: bool = false) -> void:
	if not round_manager.collect_apple(value): return
	if not ghost:
		_apply_apple_passives()

	var shrink_level: int = power_up_manager.ability_level("schrumpfkur")
	if not ghost and shrink_level > 0:
		_shrink_apple_count += 1
		if _shrink_apple_count >= 6 - shrink_level:
			_shrink_apple_count = 0
			if rules.shrink_tail(1, mini(RulesScript.INITIAL_LENGTH, _character_base_length())) > 0:
				burrow._ensure_length(rules.snake.cells.size())
				_sync_burrow_rules()
				board_view.sync_shrink(rules)
				_report_achievement_length()
	if not duplicate and ability_pack.levels.has("apple_duplicator"):
		ability_pack.duplicate_apple(rules, enemy_director)
	_run_event(&"apple_collected", {"value": value, "ghost": ghost})
	_sfx("apple_gold" if value == 5 else "apple")
	var helper_count: int = extended.decoys.size()
	var event: Dictionary = extended.collected(power_up_manager, rules, enemy_director)
	if extended.decoys.size() > helper_count:
		_sfx("snake_king")
		_report_helper_overlap()
	if not _is_boss_round() and float(event.time_cut) > 0:
		_sfx("time_thief")
		round_manager.reduce_time(float(event.time_cut))
		board_view.play_ability_effect("time_cut", rules.snake.head, 0, {"seconds": event.time_cut})
		menus.pulse_round_time()
		menus.pulse_score()
		_update_round_hud()
		_finish_timed_round()

func _apply_apple_passives() -> void:
	var extension: int = power_up_manager.ability_level("verlaengerung")
	if extension > 0:
		_extension_apples += 1
		if _extension_apples >= 6 - extension:
			_extension_apples = 0
			rules._queue_apple_growth(power_up_manager.COSMIC_MAX_LENGTH if _cosmic() else 0, 1)
	var combo: int = power_up_manager.ability_level("apfelcombo")
	if combo <= 0: return
	if _combo_left > 0.0:
		var bonus: int = [1, 3, 5][combo - 1]
		round_manager.wallet.balance += bonus
		_combo_left = 0.0
		board_view.play_ability_effect("apple_combo", rules.snake.head, 0, {"bonus": bonus})
	else:
		_combo_left = 1.5
		board_view.play_ability_effect("combo_ready", rules.snake.head)


func _configure_extended_enemies() -> void:
	var field: Dictionary = power_up_manager.more_config("static_field")
	enemy_director.configure_extended(rules, float(field.get("radius", 0)), float(field.get("slow", 0)), extended.flames, float(power_up_manager.more_config("fire_tail").get("stun", 0)), extended.decoys, power_up_manager.passive_owned("black_hole"))


func _has_extended_hud() -> bool:
	if not _uses_round_gameplay(): return false
	for id in PowerUpManager.MORE_IDS + PowerUpManager.NEW_PASSIVES:
		if power_up_manager.ability_level(id) > 0: return true
	return false

func _hold_sprint(pressed: bool) -> void:
	var old_interval: float = movement_step_seconds()
	var was_sprinting: bool = extended.sprinting()
	extended.hold(pressed)
	if not was_sprinting and extended.sprinting():
		_record_ability("sprint")
		_sfx("sprint")
	if old_interval > 0: elapsed *= movement_step_seconds() / old_interval
	if was_sprinting != extended.sprinting(): _auto_elapsed = 0.0


func _sfx(id: String) -> void:
	if not id.is_empty() and is_instance_valid(audio_manager): audio_manager.play_sfx(id)

func _on_audio_effect(kind: String) -> void:
	_sfx(String(AUDIO_EFFECTS.get(kind, "")))

func _audio_power_up(id: String) -> String:
	return String({"cosmic_suction": "cosmic", "apple_magnet": "magnet", "doppelganger": "double", "frost_wave": "frost", "time_slow": "slow", "shock_wave": "shock", "wall_portal": "portal", "fate_dice": "reroll"}.get(id, id))

func _sync_audio_screen(previous: String) -> void:
	if not is_instance_valid(audio_manager): return
	if screen in ["pause", "audio"]: return
	if screen == "sandbox_menu" and _sandbox_in_session: return
	var music: String = "menu"
	if screen == "shop" or screen in ["boss_finish", "final_boss_finish"]: music = "shop"
	elif screen in ["playing", "boss_intro"]:
		music = "boss20" if _is_hydra_round() else ("boss10" if _is_machine_worm_round() else String(AUDIO_WORLDS.get(background_id, "cyber")))
	audio_manager.set_music(music)
	if screen == "shop" and previous != "shop": _sfx("shop_open")
	elif screen == "boss_intro" and previous != "pause": _sfx("boss_spawn")
	elif screen == "dying" and rules.phase == RulesScript.Phase.GAME_OVER and not _death_audio_played:
		_death_audio_played = true
		audio_manager.duck_music_for_death()
		_sfx("death")

func _reset_death_audio() -> void:
	_death_audio_played = false
	if is_instance_valid(audio_manager): audio_manager.reset_music_duck()

func _set_audio_option(action: String) -> void:
	var parts: PackedStringArray = action.split(":")
	if parts.size() != 3 or not is_instance_valid(audio_manager): return
	var key: String = parts[1]
	if key in ["master", "music", "sfx"] and parts[2].is_valid_float():
		audio_manager.set_setting(key, float(parts[2]))
	elif key in ["music_muted", "sfx_muted"] and parts[2] in ["true", "false"]:
		audio_manager.set_setting(key, parts[2] == "true")
	else: return
	menus.update_audio_context(context())


func _request_new_run(select_difficulty: bool = false) -> void:
	_new_run_select_difficulty = select_difficulty
	_refresh_checkpoint()
	var unreadable_file: bool = not _checkpoint_error.is_empty() and run_checkpoint != null and (FileAccess.file_exists(run_checkpoint.path) or FileAccess.file_exists(run_checkpoint.path + ".bak"))
	if not _checkpoint_preview.is_empty() or unreadable_file:
		_new_run_confirmation_pending = true
		menus.confirm_new_run()
	else: _choose_or_start_new_run()


func _choose_or_start_new_run() -> void:
	if _new_run_select_difficulty:
		_pending_run_difficulty = difficulty if STEP_SECONDS.has(difficulty) else "normal"
		_open_screen("run_difficulty")
	else:
		_start_roguelike_run()


func _valid_checkpoint(data: Dictionary) -> bool:
	if not _checkpoint_matches_profile(data): return false
	if not data.get("difficulty") in ["easy", "normal", "hard", "extreme"]: return false
	var character: Variant = data.get("character_id", Characters.DEFAULT)
	if not Characters.valid(character): return false
	if not data.get("first_event", false) is bool or not RunCheckpoint.integer(data.get("next_round"), 1, 20): return false
	if data.has("risk_events") and not RiskEvents.valid_checkpoint(data.risk_events, int(data.next_round)): return false
	if data.get("first_event", false) == true:
		return (data.get("next_round") == 1 and data.has("risk_events") and data.risk_events.offers.size() == 2
			and data.get("statistics") is Dictionary and RunCheckpoint.rng_text(data.get("rules_random")))
	var base_length := _character_base_length(character)
	for key in ["balance", "total_apples", "round_apples", "score", "king_apples"]:
		if not RunCheckpoint.integer(data.get(key),0,1000000000): return false
	if not RunCheckpoint.integer(data.get("next_round"),2,20) or not RunCheckpoint.integer(data.get("snake_length"),base_length,rules.board.columns*rules.board.rows): return false
	if not RunCheckpoint.integer(data.get("initial_extra"),0,rules.board.columns*rules.board.rows-base_length): return false
	if not RunCheckpoint.integer(data.get("pending_growth"),0,rules.board.columns*rules.board.rows): return false
	if not RunCheckpoint.rng_text(data.get("rules_random")) or not RunCheckpoint.rng_text(data.get("extended_random")): return false
	if not data.get("shop") is Dictionary or data.shop.get("completed_round") != data.next_round-1: return false
	var candidate = PowerUpManager.new(0)
	candidate._definitions = power_up_manager._definitions
	if not candidate.restore_checkpoint(data.shop,RoundManagerScript.Wallet.new(),character): return false
	for key in ["apple_drive_count", "own_apple_sequence", "shrink_apple_count", "extension_apples"]:
		if not RunCheckpoint.integer(data.get(key, 0), 0, 1000000000): return false
	var capacity: float = float(candidate.more_config("sprint").get("duration",0))
	if not (data.get("stamina") is int or data.get("stamina") is float) or not is_finite(float(data.stamina)) or data.stamina < 0 or data.stamina > capacity: return false
	return true


func _checkpoint_matches_profile(data: Dictionary) -> bool:
	return (_profile_generation >= 0 and data.get("profile_generation", 0) == _profile_generation
		and data.get("profile_id", Profiles.PROGRESS) == active_profile)


func _refresh_checkpoint() -> void:
	if run_checkpoint == null: return
	var data: Dictionary = run_checkpoint.load_checkpoint()
	if not _checkpoint_matches_profile(data): data = {}
	_checkpoint_preview = data if _valid_checkpoint(data) else {}
	if _checkpoint_preview.has("gravity_runtime") and (int(data.next_round) != 18 or GravityCheckpoint.decode(data.gravity_runtime, rules.board).is_empty()):
		_checkpoint_preview.erase("gravity_runtime")
	_checkpoint_error = run_checkpoint.error_message
	if not _checkpoint_preview.is_empty() and _store_ready and store.has_run_statistics(RunStatistics.checkpoint_id(data)):
		_checkpoint_preview.clear()
		if not run_checkpoint.clear(): _checkpoint_error = run_checkpoint.error_message
		return
	if not data.is_empty() and not data.get("ended",false) and _checkpoint_preview.is_empty():
		_checkpoint_error = "Gespeicherter Run ist ungültig oder nicht kompatibel."


func _save_shop_checkpoint() -> bool:
	if run_checkpoint == null or not _checkpoint_enabled_run or mode != "roguelike" or sandbox.active or screen not in ["shop", "event_selection"] or round_manager.state != RoundManagerScript.State.ROUND_COMPLETE: return false
	extended.configure(power_up_manager)
	var shop: Dictionary = power_up_manager.checkpoint_state()
	if shop.is_empty(): return false
	var data: Dictionary = {"difficulty": difficulty, "next_round": round_manager.round_number+1,
		"balance": round_manager.wallet.balance, "total_apples": round_manager.wallet.total_collected,
		"round_apples": round_manager.round_apples, "score": rules.score,
		"snake_length": rules.snake.cells.size(), "initial_extra": _round_initial_extra,
		"pending_growth": rules.pending_growth_count(), "king_apples": extended.apple_count,
		"stamina": extended.stamina, "shop": shop,
		"rules_random": str(rules._random.state), "extended_random": str(extended._random.state)}
	data["statistics"] = run_statistics.data.duplicate(true)
	data["ability_pack"] = ability_pack.checkpoint()
	data["apple_drive_count"] = rules.apple_drive_count
	data["own_apple_sequence"] = rules.own_apple_sequence
	data["shrink_apple_count"] = _shrink_apple_count
	data["extension_apples"] = _extension_apples
	data["run_background"] = background_id if _run_background.is_empty() else _run_background
	data["risk_events"] = risk_events.checkpoint()
	data["character_id"] = run_character_id
	data["profile_generation"] = _profile_generation
	data["profile_id"] = active_profile
	data["achievement_run"] = achievements.run.duplicate(true)
	achievements.flush()
	if not _valid_checkpoint(data):
		_checkpoint_error = "Runzustand konnte nicht sicher gespeichert werden."
		return false
	if run_checkpoint.save(data):
		_checkpoint_preview = data.duplicate(true)
		_checkpoint_error = ""
		return true
	_checkpoint_error = run_checkpoint.error_message
	return false


func _continue_saved_run() -> void:
	if screen != "main": return
	_refresh_checkpoint()
	if _checkpoint_preview.is_empty():
		_refresh_ui()
		return
	var data: Dictionary = _checkpoint_preview.duplicate(true)
	_reset_power_up_run()
	if AppearanceCatalog.valid_background(str(data.get("run_background", ""))): _apply_run_background(data.run_background)
	mode = "roguelike"; difficulty = data.difficulty
	if data.get("risk_events") is Dictionary: risk_events.restore(data.risk_events)
	if data.get("first_event", false):
		_restore_first_event(data)
		return
	round_manager.reset()
	round_manager.round_number = int(data.next_round)-1
	_interest_round = round_manager.round_number
	round_manager.completed_rounds = round_manager.round_number
	round_manager.state = RoundManagerScript.State.ROUND_COMPLETE
	round_manager.wallet.balance = int(data.balance)
	round_manager.wallet.total_collected = int(data.total_apples)
	round_manager.round_apples = int(data.round_apples)
	run_character_id = str(data.get("character_id", Characters.DEFAULT))
	if not power_up_manager.restore_checkpoint(data.shop,round_manager.wallet,run_character_id): return
	_sync_ability_pack()
	if data.get("ability_pack") is Dictionary: ability_pack.restore(data.ability_pack)
	rules.apple_drive_count = int(data.get("apple_drive_count", 0))
	rules.own_apple_sequence = int(data.get("own_apple_sequence", 0))
	_shrink_apple_count = int(data.get("shrink_apple_count", 0))
	_extension_apples = clampi(int(data.get("extension_apples", 0)), 0, 4)
	_apply_character_rules()
	var stats: Variant = data.get("statistics", {})
	run_statistics.begin(difficulty, background_id, stats if stats is Dictionary else {}, data, run_character_id)
	run_statistics.data.round = round_manager.round_number
	var achievement_save: Variant = data.get("achievement_run")
	achievements.begin(run_statistics.data.id, difficulty,
		achievement_save if achievement_save is Dictionary else {}, achievement_save is Dictionary)
	_statistics_error = ""
	var base_length := _character_base_length()
	rules.start_round(int(data.snake_length) - base_length, base_length)
	rules._pending_growth = int(data.pending_growth)
	rules.score = int(data.score); rules.phase = RulesScript.Phase.PAUSED
	rules._random.state = data.rules_random.to_int()
	_round_initial_extra = int(data.initial_extra)
	extended.configure(power_up_manager)
	extended.stamina = float(data.stamina); extended.apple_count = int(data.king_apples)
	extended._random.state = data.extended_random.to_int()
	_checkpoint_enabled_run = true
	board_view.reset_visuals(rules)
	if data.has("gravity_runtime"):
		var runtime := GravityCheckpoint.decode(data.gravity_runtime, rules.board)
		if not runtime.is_empty() and power_up_manager.close_shop(int(power_up_manager.shop_snapshot().session_id)) and round_manager.start_next_round():
			_interest_round = 18
			_start_roguelike_round(true)
			_restore_gravity_runtime(runtime, data)
			return
	_open_screen("shop")
	if risk_events.choice >= -1:
		_enter_event_round()
	elif risk_events.presented and not risk_events.offers.is_empty():
		_open_screen("event_selection")



func _save_gravity_checkpoint() -> bool:
	if not _checkpoint_enabled_run or mode != "roguelike" or round_manager.round_number != 18:
		return false
	if screen not in ["playing", "pause", "audio"] or run_checkpoint == null: return false
	var data: Dictionary = run_checkpoint.load_checkpoint()
	if not _valid_checkpoint(data) or int(data.next_round) != 18: return false
	data["gravity_runtime"] = GravityCheckpoint.encode(self)
	data["statistics"] = run_statistics.data.duplicate(true)
	data["achievement_run"] = achievements.run.duplicate(true)
	return run_checkpoint.save(data)


func _restore_gravity_runtime(runtime: Dictionary, data: Dictionary) -> void:
	GravityCheckpoint.apply(self, runtime)
	run_statistics.data = data.statistics.duplicate(true)
	achievements.begin(run_statistics.data.id, difficulty, data.get("achievement_run", {}), true)
	if _gravity_phase == GravityPhase.WARNING:
		var owner: int = runtime.owner
		if owner >= 0 and owner < enemy_director.actors.size():
			_gravity_caster = enemy_director.actors[owner]
			_gravity_caster.player_target = _gravity_target
			_gravity_caster.target_warning_left = maxf(0.0, _gravity_period() - _gravity_clock)
		else:
			_gravity_phase = GravityPhase.IDLE
	if risk_events.event_id in ["lava", "holes"]: rules.food_filter = _event_food_allowed
	board_view.reset_visuals(rules)
	board_view.event_remaining = round_manager.remaining_seconds
	board_view.risk_event = risk_events if not risk_events.event_id.is_empty() else null
	if _gravity_phase >= GravityPhase.TRANSFERRING:
		var opacity := _gravity_closing_left / 0.25 if _gravity_phase == GravityPhase.CLOSING else 1.0
		board_view.set_gravity_portals(_gravity_entry, _gravity_target, opacity)
	board_view.set_apple_flight(apple_flight.snapshot())
	_sync_burrow_rules()
	_configure_extended_enemies()
	_present_power_ups()
	_present_enemies()
	_refresh_ui()

func _run_event(event: StringName, details: Dictionary = {}) -> void:
	if mode == "roguelike" and not sandbox.active:
		run_statistics.record(event, details)


func _sync_ability_pack() -> void:
	rules.apple_drive_enabled = power_up_manager.ability_level("apple_drive") > 0
	board_view.apple_drive_enabled = rules.apple_drive_enabled
	rules.compact_level = power_up_manager.ability_level("kompakter_koerper")
	rules.growth_boost_level = power_up_manager.ability_level("wachstumsschub")
	rules.golden_chance = power_up_manager.golden_apple_chance()
	var warning: float = [0.0, 0.15, 0.25, 0.40][power_up_manager.ability_level("fruehwarnsystem")]
	enemy_director.set_warning_bonus(warning)
	risk_events.warning_bonus = warning
	ability_pack.configure(power_up_manager)
	rules.apple_promotion = ability_pack.promote if ability_pack.levels.has("golden_harvest") else Callable()
	rules.projectile_intercept = _intercept_hostile_projectile if ability_pack.levels.has("shield_drone") else Callable()


func _refill_drone() -> void:
	if ability_pack.levels.has("shield_drone"):
		ability_pack.drone_charges = ability_pack.levels.shield_drone
		ability_pack.clocks.erase("shield_drone")


func _on_pack_activated(id: String) -> void:
	_record_ability(id, true)


func _intercept_hostile_projectile(cell: Vector2i) -> bool:
	if _unstoppable() or _sandbox_immortal() or ability_pack.shedding_grace > 0.0 or not ability_pack.intercept(cell): return false
	_record_ability("shield_drone", true)
	_run_event(&"hit_received", {"protection": "shield_drone"})
	return true


func _actual_enemy_contact() -> bool:
	enemy_director.intercept_projectiles(rules)
	return enemy_director.hits_snake(rules.enemy_contact_cells())


func _try_shedding() -> bool:
	var level: int = ability_pack.levels.get("shedding", 0)
	var cost := 10 - level
	if level == 0 or ability_pack.shedding_grace > 0.0 or rules.snake.cells.size() <= cost:
		return false
	var length: int = rules.snake.cells.size() - cost
	var fragments: Array[Vector2i] = rules.snake.cells.slice(length)
	rules.snake.cells.resize(length)
	burrow._ensure_length(length)
	_sync_burrow_rules()
	board_view.sync_shrink(rules)
	ability_pack.shedding_grace = 1.5
	for cell in fragments:
		ability_pack.effect("shedding_fragment", cell, 34.0)
	_record_ability("shedding", true)
	_run_event(&"hit_received", {"protection": "shedding"})
	return true


func _gravity_period() -> float:
	return 4.0 if difficulty == "extreme" else 5.0


func _gravity_boundary() -> float:
	if _gravity_retry_left > 0.0: return _gravity_retry_left
	if _gravity_phase == GravityPhase.CLOSING: return maxf(0.000001, _gravity_closing_left)
	if _gravity_phase == GravityPhase.TRANSFERRING or _gravity_clock >= _gravity_period(): return INF
	if _gravity_phase == GravityPhase.WARNING: return _gravity_period() - _gravity_clock
	var until_warning := _gravity_period() - SnakeGravityCoreEnemy.TARGET_WARNING - _gravity_clock
	return until_warning if until_warning > 0.000001 else INF


func _clear_gravity_warning() -> void:
	if _gravity_caster != null:
		_gravity_caster.player_target = Vector2i(-1, -1)
		_gravity_caster.target_warning_left = 0.0
	_gravity_caster = null


func _reset_gravity_transfer() -> void:
	_clear_gravity_warning()
	_gravity_phase = GravityPhase.IDLE
	_gravity_clock = 0.0
	_gravity_turn = 0
	_gravity_retry_left = 0.0
	_gravity_closing_left = 0.0
	_gravity_target = Vector2i(-1, -1)
	_gravity_entry = Vector2i(-1, -1)
	if is_instance_valid(board_view):
		board_view.set_gravity_portals(Vector2i(-1, -1), Vector2i(-1, -1), 0.0)


func _gravity_obstacles() -> Dictionary:
	var blocked := {}
	for at in enemy_director.reserved_cells(): blocked[at] = true
	for at in enemy_director.danger_cells(): blocked[at] = true
	for at in _event_portal_hazards(): blocked[at] = true
	for at in risk_events.cracking: blocked[at] = true
	for at in risk_events.fault: blocked[at] = true
	for at in rules.snake.cells: blocked[at] = true
	blocked[rules.food] = true
	for apple in rules.extra_food: blocked[apple.cell] = true
	return blocked


func _safe_gravity_destination(target: Vector2i, blocked: Dictionary) -> bool:
	var head: Vector2i = rules.snake.head
	var gap: Vector2i = (target - head).abs()
	if gap.x + gap.y <= 1 or gap.x == rules.board.columns - 1 or gap.y == rules.board.rows - 1:
		return false
	if blocked.has(target): return false
	var at := target
	var queue: Array[Vector2i] = rules.queued_turns()
	var facing: Vector2i = rules.snake.direction
	var first_turn := 0
	if not queue.is_empty():
		if control_effects.turn_ready():
			facing = queue[0]
			first_turn = 1
		elif blocked.has(target + facing):
			return false
	for i in range(first_turn, first_turn + 2):
		if i < queue.size(): facing = queue[i]
		at += facing
		if not rules.board.contains(at) or blocked.has(at) or at == target: return false
	return true


func _advance_gravity_jump(seconds: float, enemies_running := true) -> void:
	if _gravity_phase == GravityPhase.CLOSING:
		_gravity_closing_left = maxf(0.0, _gravity_closing_left - seconds)
		board_view.set_gravity_portals(_gravity_entry, _gravity_target, _gravity_closing_left / 0.25)
		if _gravity_closing_left <= 0.000001:
			_gravity_phase = GravityPhase.IDLE
			_gravity_target = Vector2i(-1, -1)
			_gravity_entry = Vector2i(-1, -1)
	if not enemies_running: return
	if _gravity_phase < GravityPhase.TRANSFERRING and round_manager.round_number != 18 and not sandbox.active: return
	var cores: Array[SnakeGravityCoreEnemy] = []
	for actor in enemy_director.actors:
		if actor is SnakeGravityCoreEnemy:
			cores.append(actor)
	if cores.is_empty(): return
	var period := _gravity_period()
	_gravity_clock = minf(period, _gravity_clock + seconds)
	if _gravity_phase >= GravityPhase.TRANSFERRING: return
	if _gravity_phase == GravityPhase.WARNING:
		# The owner only presents the marker. Its own movement, stun and
		# relocation timers do not control the shared countdown.
		if _gravity_caster not in cores:
			_clear_gravity_warning()
			_gravity_phase = GravityPhase.IDLE
			_gravity_retry_left = 0.3
		else:
			_gravity_caster.target_warning_left = maxf(0.0, period - _gravity_clock)
		return
	_gravity_retry_left = maxf(0.0, _gravity_retry_left - seconds)
	if _gravity_retry_left > 0.0 or _gravity_clock + 0.000001 < period - SnakeGravityCoreEnemy.TARGET_WARNING:
		return
	if burrow.active or _snake_has_portal_gap():
		_gravity_retry_left = 0.12
		return
	var caster: SnakeGravityCoreEnemy
	for offset in cores.size():
		var candidate := cores[(_gravity_turn + offset) % cores.size()]
		if candidate.phase in ["active", "teleport_warning"] and not candidate.ability_defeated and enemy_director.ability_status.factor(candidate) > 0.0:
			caster = candidate
			_gravity_turn += offset
			break
	if caster == null:
		_gravity_retry_left = 0.3
		return
	var blocked := _gravity_obstacles()
	var interior := Vector2i(rules.board.columns - 6, rules.board.rows - 6)
	var count := interior.x * interior.y if interior.x > 0 and interior.y > 0 else 0
	if count > 0:
		var start := _enemy_food_random.randi_range(0, count - 1)
		for i in count:
			var index := (start + i) % count
			@warning_ignore("integer_division")
			var target := Vector2i(3 + index % interior.x, 3 + index / interior.x)
			if not _safe_gravity_destination(target, blocked): continue
			_gravity_caster = caster
			_gravity_target = target
			_gravity_phase = GravityPhase.WARNING
			_gravity_clock = period - SnakeGravityCoreEnemy.TARGET_WARNING
			caster.player_target = target
			caster.target_warning_left = SnakeGravityCoreEnemy.TARGET_WARNING
			return
	_gravity_retry_left = 0.5


func _snake_has_portal_gap() -> bool:
	var cells: Array[Vector2i] = rules.snake.cells
	for i in range(1, cells.size()):
		var gap := cells[i] - cells[i - 1]
		if absi(gap.x) + absi(gap.y) > 1: return true
	return false


func _gravity_step_exit() -> Vector2i:
	if _gravity_phase != GravityPhase.WARNING or _gravity_clock + 0.000001 < _gravity_period():
		return Vector2i(-1,-1)
	if sandbox.active and sandbox.enemies_paused or burrow.active or _snake_has_portal_gap():
		return Vector2i(-1,-1)
	if _safe_gravity_destination(_gravity_target, _gravity_obstacles()):
		return _gravity_target
	_clear_gravity_warning()
	_gravity_target = Vector2i(-1,-1)
	_gravity_phase = GravityPhase.IDLE
	_gravity_retry_left = 0.3
	return Vector2i(-1,-1)


func _begin_gravity_transfer(origin: Vector2i) -> void:
	_clear_gravity_warning()
	_gravity_entry = origin
	_gravity_phase = GravityPhase.TRANSFERRING
	_gravity_turn += 1
	_gravity_clock = 0.0
	board_view.set_gravity_portals(origin, _gravity_target, 1.0)
	board_view.play_activation_accent("gravity_jump", origin)
	board_view.play_activation_accent("gravity_arrive", _gravity_target)


func _update_gravity_transfer() -> void:
	if _gravity_phase != GravityPhase.TRANSFERRING: return
	var cells: Array[Vector2i] = rules.snake.cells
	for i in range(1, cells.size()):
		if cells[i - 1] == _gravity_target and cells[i] == _gravity_entry:
			return
	_gravity_phase = GravityPhase.CLOSING
	_gravity_closing_left = 0.25
	# History created while split must not reopen a completed portal on rewind.
	movement_history.reset(rules, burrow)


func _event_portal_hazards() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(risk_events.lava.keys())
	cells.append_array(risk_events.holes.keys())
	return cells


func _wormhole_exit(entry: Vector2i, heading: Vector2i) -> Vector2i:
	var exit: Vector2i = ability_pack.exit_for(entry, heading, rules, enemy_director)
	if risk_events.lava.has(exit) or risk_events.holes.has(exit) or risk_events.lava.has(exit + heading) or risk_events.holes.has(exit + heading):
		return entry
	return exit


func _schedule_achievement_save() -> void:
	if _achievement_save_timer.is_stopped(): _achievement_save_timer.start()


func _record_ability(id: String, automatic: bool = false) -> void:
	board_view.play_activation_accent(id, rules.snake.head)
	_run_event(&"ability_activated", {"id": id, "automatic": automatic})


func _record_enemy_defeat(id: String, source: String) -> void:
	_run_event(&"enemy_defeated", {"id": id, "source": source})


func _report_helper_overlap() -> void:
	if ghost_snake.active and not extended.decoys.is_empty(): _run_event(&"copies_overlap")


func _report_achievement_length() -> void:
	_run_event(&"length_changed", {"length": rules.snake.cells.size()})


func _manual_rewind_prevents_collision() -> bool:
	if not run_statistics.active or sandbox.active or power_up_manager.phoenix_protected(): return false
	var step := movement_step_seconds()
	var first := maxf(0.0, step - elapsed) + web_remaining
	var frames := AutoAbilities.player_path(rules, step, first, control_effects.forecast_turn_delays(),
		burrow.active, _unstoppable() or power_up_manager.portal_available())
	if frames.size() < 2: return false
	var next: Dictionary = frames[1].cells
	if next.is_empty() and not burrow.active: return not power_up_manager.can_absorb("self")
	if power_up_manager.can_absorb("enemy"): return false
	var contacts: Array[Vector2i] = []
	contacts.assign(next.keys())
	return enemy_director.hits_snake(contacts)


func _record_shield_hit(hit: Dictionary) -> void:
	if not bool(hit.get("consumed", false)): return
	_record_ability("shield", true)
	_run_event(&"hit_received", {"protection": "shield"})
	board_view.play_shield_effect("hit")


func _finish_run_statistics(won: bool, cause: String = "") -> void:
	if sandbox.active or mode != "roguelike" or not run_statistics.active: return
	if not won:
		_run_event(&"hit_received", {"cause": cause})
		_run_event(&"player_died", {"cause": cause, "round_seconds": round_manager.elapsed_round_seconds()})
	_run_event(&"run_completed", {"won": won})
	achievements.flush()
	run_statistics.active = false
	if not _store_ready: _refresh_scores()
	if not _store_ready or not store.save_run_statistics(run_statistics.data):
		_statistics_error = "Gesamtstatistik konnte nicht gespeichert werden."
		return
	_end_checkpoint()


func lifetime_statistics() -> Dictionary:
	return RunStatistics.totals(store.run_statistics_history())


func _end_checkpoint() -> void:
	if not _checkpoint_enabled_run or mode != "roguelike" or sandbox.active or run_checkpoint == null: return
	_checkpoint_enabled_run = false
	if not run_checkpoint.clear(): _checkpoint_error = run_checkpoint.error_message
	_checkpoint_preview.clear()

func _voluntary_event_chance() -> float:
	return float(Characters.get_character(run_character_id).get("event_chance", 0.20))


func _start_selected_event() -> void:
	_clear_active_event()
	var id := _sandbox_event if sandbox.active else ""
	var reward := -1
	if not sandbox.active and risk_events.planned_round == round_manager.round_number and risk_events.choice >= 0:
		var selected: Dictionary = risk_events.offers[risk_events.choice]
		id = selected.id
		reward = int(selected.reward)
	if id.is_empty() or (_is_boss_round() and id not in RiskEvents.BOSS_EVENTS): return
	risk_events.start(id, reward, rules, movement_step_seconds(), difficulty == "extreme", round_manager.remaining_seconds)
	control_effects.event_turn_delay = 0.15 if id == "ice" else 0.0
	if id in ["lava", "holes"]: rules.food_filter = _event_food_allowed
	board_view.event_remaining = round_manager.remaining_seconds
	board_view.risk_event = risk_events


func _clear_active_event() -> void:
	if risk_events.event_id == "lava" and is_instance_valid(board_view) and responsive_geometry.has("board_transform"):
		board_view.transform = responsive_geometry.board_transform
	risk_events.clear_active()
	control_effects.event_turn_delay = 0.0
	rules.food_filter = Callable()
	power_up_manager.event_phoenix_grace = 0.0
	if is_instance_valid(board_view):
		board_view.risk_event = null
		board_view.queue_redraw()


func _advance_risk_event(seconds: float) -> void:
	if risk_events.event_id.is_empty(): return
	var old_speed: float = risk_events.speed
	risk_events.advance(seconds, rules, movement_step_seconds())
	board_view.event_remaining = round_manager.remaining_seconds
	if old_speed != risk_events.speed:
		elapsed *= old_speed / risk_events.speed
	if risk_events.event_id == "lava" and background_animations and responsive_geometry.has("board_transform"):
		var base: Transform2D = responsive_geometry.board_transform
		var time: float = risk_events.age
		var tremor := minf(time * 0.23, 2.1) * clampf(risk_events.lava_start + 1.0 - time, 0.0, 1.0)
		board_view.position = base.origin + Vector2(sin(time * 21.0), cos(time * 19.0)) * tremor
	board_view.queue_redraw()
	if risk_events.event_id in ["lava", "holes"]:
		if not _event_food_allowed(rules.food): _ensure_enemy_safe_food()
		for index in range(rules.extra_food.size() - 1, -1, -1):
			if not rules.extra_food[index].get("claimed", false) and not _event_food_allowed(rules.extra_food[index].cell):
				rules.extra_food.remove_at(index)


func _check_event_contact() -> bool:
	if risk_events.event_id not in ["holes", "lava"]: return false
	var cells: Array[Vector2i] = rules.enemy_contact_cells()
	if risk_events.event_id == "holes" and (burrow.active or rules.segment_underground.size() > 0 and rules.segment_underground[0]):
		return false
	return risk_events.hit(cells) and _fail_from_enemy(false, risk_events.event_id)


func _event_food_allowed(cell: Vector2i) -> bool:
	return risk_events.food_allowed(cell, rules.snake.head)


func _event_hud() -> String:
	var result: String = risk_events.hud()
	if risk_events.phoenix_until >= round_manager.round_number and risk_events.phoenix_until > 0:
		if not result.is_empty(): result += "   |   "
		var remaining: int = risk_events.phoenix_until - round_manager.round_number + 1
		result += "Phönix-Schutz · diese Runde" if remaining == 1 else "Phönix-Schutz · %d Runden" % remaining
	return result


func _cycle_run_background() -> void:
	var worlds: Array = AppearanceCatalog.BACKGROUND_IDS.duplicate()
	worlds.erase(background_id if _run_background.is_empty() else _run_background)
	_apply_run_background(str(worlds.pick_random()))


func _complete_risk_event() -> void:
	if risk_events.phoenix_until == round_manager.round_number: risk_events.phoenix_until = 0
	if risk_events.event_id.is_empty() or risk_events.selected_reward < 0: return
	_cycle_run_background()
	_run_event(&"risk_event_completed")
	var reward: int = risk_events.selected_reward
	risk_events.selected_reward = -1
	var notice: String = RiskEvents.REWARDS[reward]
	match reward:
		0:
			round_manager.wallet.balance += 20
		1:
			if power_up_manager.event_voucher or power_up_manager.event_candidates().is_empty():
				notice = _event_reward_apples()
			else:
				power_up_manager.event_voucher = true
		2, 3:
			notice = power_up_manager.grant_event_upgrade(risk_events.rng, reward == 2, round_manager.round_number + 1)
			if notice.is_empty(): notice = _event_reward_apples()
		4:
			risk_events.phoenix_until = mini(20, round_manager.round_number + 2)
		RiskEvents.NONE:
			if active_profile == Profiles.PROGRESS:
				_run_event(&"event_for_thrill")
				achievements.flush()
	risk_events.reward_notice = "Event geschafft · " + notice


func _event_reward_apples() -> String:
	round_manager.wallet.balance += 20
	return RiskEvents.REWARDS[0]


func _restore_first_event(data: Dictionary) -> void:
	rules._random.state = data.rules_random.to_int()
	run_character_id = data.character_id
	power_up_manager.start_character(run_character_id)
	_apply_character_rules()
	round_manager.start_run()
	run_statistics.begin(difficulty, background_id, data.statistics, data, run_character_id)
	achievements.begin(run_statistics.data.id, difficulty)
	_checkpoint_enabled_run = true
	risk_events.reset()
	risk_events.prepare(1, _voluntary_event_chance())
	_start_roguelike_round()
