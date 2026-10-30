extends RefCounted
## TEMPORARY test helper. Set ENABLED=false to hide and disable it.
## Removal: delete the ROUND_TEST_TOOLS blocks in SnakeMenus/GameController,
## this file (+ UID), and its dedicated test suite/runner registration.

const ENABLED: bool = true
const Schedule = preload("res://scripts/roguelike/round_schedule.gd")
const ACTION_PREFIX: String = "test_round:"


static func add_menu_entry(menus) -> void:
	if not ENABLED:
		return
	var button: Button = menus._button(menus._content, "test_round_picker", "Teststart: Runde wählen", 40)
	menus._place(button, Rect2(180, 608, 376, 40))
	button.tooltip_text = "Temporäre Testhilfe: Roguelike direkt in einer Runde starten."
	# Keep this local action out of the production controller's menu actions.
	button.pressed.connect(func() -> void: open_picker(menus))


static func open_picker(menus) -> void:
	if not ENABLED or menus._screen != "main" or menus.has_node("RoundTestPicker"):
		return
	var dialog := ConfirmationDialog.new()
	dialog.name = "RoundTestPicker"
	dialog.title = "Teststart – Roguelike"
	dialog.ok_button_text = "Testrunde starten"
	dialog.cancel_button_text = "Abbrechen"
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	dialog.add_child(content)
	var info := Label.new()
	info.text = "Temporäre Testhilfe · frische Schlange, Guthaben 0"
	content.add_child(info)
	var picker := OptionButton.new()
	picker.name = "RoundChoice"
	for number in range(1, Schedule.ROUND_COUNT + 1):
		picker.add_item("Runde %d · %d Sekunden" % [number, int(Schedule.duration_for(number))], number)
	content.add_child(picker)
	menus.add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		var action: String = ACTION_PREFIX + str(picker.get_selected_id())
		# Let the native dialog finish its callback before rebuilding the menu.
		menus.action_requested.emit.call_deferred(action)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(460, 170))
	picker.grab_focus()


static func handle_action(app, action: String) -> bool:
	if not action.begins_with(ACTION_PREFIX):
		return false
	var value: String = action.trim_prefix(ACTION_PREFIX)
	if not ENABLED or app.screen != "main" or not value.is_valid_int():
		return true
	var number: int = value.to_int()
	if number < 1 or number > Schedule.ROUND_COUNT:
		return true
	# All temporary access to the round manager's internal start boundary stays
	# here. No skipped-round rewards, saved settings or production API changes.
	app.mode = "roguelike"
	app._reset_power_up_run()
	app.round_manager.start_run()
	app.round_manager._begin_round(number)
	app._start_roguelike_round()
	return true
