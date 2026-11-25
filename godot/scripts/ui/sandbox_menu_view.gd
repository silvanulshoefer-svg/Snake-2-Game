extends Control
## Detached sandbox snapshots in, user intentions out. No gameplay access.

signal action_requested(action: String)

const Design = preload("res://scripts/ui/arcade_theme.gd")
const Comic = preload("res://scripts/ui/comic_ui_assets.gd")
const Board = preload("res://scripts/core/snake_board.gd")
const Rarities = preload("res://scripts/powerups/power_up_rarities.gd")
const AnimatedButton = preload("res://scripts/ui/arcade_button.gd")
const SPEEDS: Array[float] = [0.25, 0.5, 1.0, 1.5, 2.0]
const PLAYER_SPEEDS: Array[float] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
const DIFFICULTIES := [["easy", "Einfach"], ["normal", "Normal"], ["hard", "Schwer"], ["extreme", "Extrem"]]

var data: Dictionary = {}
var action_buttons: Dictionary = {}
var focus_controls: Array[Control] = []
var tabs: TabContainer
var round_buttons: Dictionary = {}
var product_controls: Dictionary = {}
var rarity_groups: Dictionary = {}
var _round_grid: GridContainer
var _title: Label
var _status: Label
var _resume: Button
var _timer_toggle: Button
var _immortal_toggle: Button
var _enemy_toggle: Button
var _speed: OptionButton
var _player_speed: OptionButton
var _length: SpinBox
var _spawn_type: OptionButton
var _spawn_count: SpinBox
var _power_items: VBoxContainer
var _round_signature: Array = []
var _product_signature: Array[String] = []
var _updating: bool = false
var _difficulty: OptionButton
var _saved_balance: SpinBox
var _length_preview: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	panel.name = "SandboxPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", Comic.stylebox("ui/panels/base.png"))
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	_title = _label(body, "SANDBOX", 24, Design.MINT, true)
	_title.name = "SandboxTitle"
	_status = _label(body, "", 12, Design.MUTED)
	_status.name = "SandboxStatus"
	tabs = TabContainer.new()
	tabs.name = "SandboxTabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 14)
	body.add_child(tabs)
	_build_rounds(_tab("Runden"))
	_build_powerups(_tab("Power-ups"))
	_build_player(_tab("Spieler"))
	_build_enemies(_tab("Gegner"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	_resume = _button(actions, "sandbox:resume", "Weiter · F1", true)
	_button(actions, "sandbox:exit", "Sandbox verlassen")
	var hint := _label(body, "F1 schliesst das Menü · Das Spiel ist hier pausiert · Kein normaler Fortschritt", 11, Design.MUTED)
	hint.name = "SandboxPauseHint"
	resized.connect(_layout)
	update_data(data)
	_layout()


func _tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.name = title + "Content"
	content.add_theme_constant_override("separation", 10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return content


func _label(parent: Node, text: String, font_size: int = 14, color: Color = Design.TEXT, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold: label.add_theme_font_override("font", Design.font(true))
	parent.add_child(label)
	return label


func _button(parent: Node, action: String, caption: String, primary: bool = false) -> Button:
	var button: Button = AnimatedButton.new()
	button.name = action.replace(":", "_")
	button.text = caption
	button.custom_minimum_size = Vector2(150, 40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 13)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		button.add_theme_stylebox_override("normal", Comic.button_style("selected", true))
	parent.add_child(button)
	button.pressed.connect(func() -> void: action_requested.emit(action))
	action_buttons[action] = button
	focus_controls.append(button)
	return button


func _flow(parent: Node) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(flow)
	return flow


func _heading(parent: Node, title: String, description: String = "") -> void:
	_label(parent, title, 18, Design.TEXT, true)
	if not description.is_empty(): _label(parent, description, 13, Design.MUTED)


func _build_rounds(parent: VBoxContainer) -> void:
	_heading(parent, "Runden-Events", "Startet Runde 1 mit dem gewählten Event.")
	var events = preload("res://scripts/roguelike/risk_events.gd")
	var choices := _flow(parent)
	for id in events.EVENTS:
		_button(choices, "sandbox:event:" + id, events.EVENTS[id][0])
	_heading(parent, "Schwierigkeit", "Eine Änderung startet die aktuelle Runde neu. Extrem bewegt die Schlange wie Schwer und macht Gegner schneller und grösser.")
	_difficulty = OptionButton.new()
	_difficulty.name = "SandboxDifficulty"
	_difficulty.custom_minimum_size = Vector2(180, 42)
	for entry in DIFFICULTIES: _difficulty.add_item(String(entry[1]))
	parent.add_child(_difficulty)
	focus_controls.append(_difficulty)
	_difficulty.item_selected.connect(func(index: int) -> void:
		if not _updating: action_requested.emit("sandbox:difficulty:" + String(DIFFICULTIES[index][0])))
	_heading(parent, "Extrem-Startlänge testen", "Gesparte Äpfel bestimmen nur die zusätzliche Startlänge der nächsten Testrunde. Käufe bleiben unbegrenzt; ohne Testwert keine Zusatzsegmente.")
	var length_controls := _flow(parent)
	_saved_balance = SpinBox.new()
	_saved_balance.name = "SandboxSavedApples"
	_saved_balance.min_value = 0
	_saved_balance.max_value = 1000000
	_saved_balance.step = 1
	_saved_balance.custom_minimum_size = Vector2(180, 40)
	length_controls.add_child(_saved_balance)
	focus_controls.append(_saved_balance.get_line_edit())
	var set_balance := _button(length_controls, "sandbox:saved_apples_apply", "Testguthaben übernehmen")
	for connection in set_balance.pressed.get_connections(): set_balance.pressed.disconnect(connection.callable)
	set_balance.pressed.connect(func() -> void: action_requested.emit("sandbox:saved_apples:%d" % int(_saved_balance.value)))
	_button(length_controls, "sandbox:saved_apples_clear", "Testwert deaktivieren")
	_length_preview = _label(parent, "", 13, Design.MINT, true)
	_length_preview.name = "SandboxStartLengthPreview"
	_heading(parent, "Direkt in eine Runde", "Reguläre Gegner und Rundendauern. Deine Sandbox-Power-ups bleiben beim Wechsel erhalten.")
	var flow := _flow(parent)
	_button(flow, "sandbox:previous", "← Vorherige Runde")
	_button(flow, "sandbox:restart", "Runde neu starten")
	_button(flow, "sandbox:next", "Nächste Runde →")
	var timer := _flow(parent)
	_timer_toggle = _button(timer, "sandbox:timer_pause", "Timer pausieren")
	_button(timer, "sandbox:timer_reset", "Timer zurücksetzen")
	_round_grid = GridContainer.new()
	_round_grid.name = "SandboxRoundGrid"
	_round_grid.columns = 2
	_round_grid.add_theme_constant_override("h_separation", 8)
	_round_grid.add_theme_constant_override("v_separation", 8)
	_round_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(_round_grid)


func _build_powerups(parent: VBoxContainer) -> void:
	_heading(parent, "Zufalls-Shop testen", "Schicksalswürfel im Katalog auf Stufe 1–3 setzen. Jeder Testshop hat einen neuen Gratis-Reroll; Käufe bleiben erhalten. Testguthaben ist vom Run getrennt.")
	var shops := _flow(parent)
	_button(shops, "sandbox:shop_test", "Testshop · 30 Äpfel")
	_button(shops, "sandbox:shop_unlimited", "Testshop · ∞ Äpfel")
	_heading(parent, "Alle Power-ups", "Apfelguthaben ∞ · Preise nur zur Orientierung · Stufe 0 deaktiviert ein Power-up.")
	var flow := _flow(parent)
	for item in [["max_all", "Alle maximieren"], ["reset_all", "Alle zurücksetzen"], ["refill_all", "Alle Ladungen auffüllen"], ["cooldown_all", "Alle Abklingzeiten löschen"], ["end_all", "Alle Effekte beenden"]]:
		_button(flow, "sandbox:" + item[0], item[1])
	_power_items = VBoxContainer.new()
	_power_items.name = "SandboxPowerUpCatalog"
	_power_items.add_theme_constant_override("separation", 12)
	parent.add_child(_power_items)


func _build_player(parent: VBoxContainer) -> void:
	_heading(parent, "Spieler", "Unsterblichkeit verbraucht weder Schildladungen noch Phönixleben. Nach dem Ausschalten gelten sofort normale Kollisionen.")
	_immortal_toggle = _button(_flow(parent), "sandbox:immortal", "Unsterblichkeit: Aus")
	_heading(parent, "Spielgeschwindigkeit", "Skaliert die Sandbox gemeinsam. Die Zeitlupe-Fähigkeit wirkt zusätzlich nur auf ihre regulären Ziele.")
	_speed = _speed_picker(parent, SPEEDS, "sandbox:speed:")
	_heading(parent, "Schlangengeschwindigkeit", "Ändert nur das Bewegungstempo der Spielerschlange.")
	_player_speed = _speed_picker(parent, PLAYER_SPEEDS, "sandbox:player_speed:")
	_heading(parent, "Schlangenlänge")
	var row := _flow(parent)
	_length = SpinBox.new()
	_length.name = "SandboxSnakeLength"
	_length.min_value = 3
	_length.max_value = Board.DEFAULT_COLUMNS * Board.DEFAULT_ROWS - 1
	_length.step = 1
	_length.custom_minimum_size = Vector2(150, 40)
	row.add_child(_length)
	focus_controls.append(_length.get_line_edit())
	var apply := _button(row, "sandbox:length_apply", "Länge übernehmen")
	# The internal button ID is useful for focus/tests; only the parameterised
	# intent is emitted to the gameplay controller.
	for connection in apply.pressed.get_connections(): apply.pressed.disconnect(connection.callable)
	apply.pressed.connect(func() -> void: action_requested.emit("sandbox:length:%d" % int(_length.value)))
	_heading(parent, "Äpfel und Ladungen", "Äpfel werden an gültigen freien Rasterpositionen erzeugt.")
	var apples := _flow(parent)
	_button(apples, "sandbox:apple", "Normalen Apfel erzeugen")
	_button(apples, "sandbox:gold_apple", "Goldenen Apfel erzeugen")
	_button(_flow(parent), "sandbox:refill_all", "Power-up-Ladungen auffüllen")


func _speed_picker(parent: Node, values: Array[float], prefix: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(150, 42)
	for value in values: picker.add_item(str(value) + "×")
	parent.add_child(picker)
	focus_controls.append(picker)
	picker.item_selected.connect(func(index: int) -> void:
		if not _updating: action_requested.emit(prefix + str(values[index])))
	return picker


func _build_enemies(parent: VBoxContainer) -> void:
	_heading(parent, "Gegner der aktuellen Runde", "Verwendet dieselben Gegner und Bosse wie Roguelike. Pausieren hält ihre Simulation an; Entfernen räumt auch ihre Angriffe auf.")
	var flow := _flow(parent)
	_enemy_toggle = _button(flow, "sandbox:enemies_pause", "Gegner pausieren")
	_button(flow, "sandbox:enemies_clear", "Gegner entfernen")
	_button(flow, "sandbox:enemies_respawn", "Rundengegner neu erzeugen")
	_heading(parent, "Einzelne Gegner erzeugen", "Bis zu acht normale Gegner insgesamt. Bei fehlendem Platz werden nur gültige Gegner erzeugt. Bosse startest du mit Runde 10 oder 20.")
	var choices := _flow(parent)
	_spawn_type = OptionButton.new()
	_spawn_type.name = "SandboxEnemyType"
	_spawn_type.custom_minimum_size = Vector2(220, 40)
	choices.add_child(_spawn_type)
	focus_controls.append(_spawn_type)
	_spawn_count = SpinBox.new()
	_spawn_count.name = "SandboxEnemyCount"
	_spawn_count.min_value = 1
	_spawn_count.max_value = 8
	_spawn_count.step = 1
	_spawn_count.value = 1
	_spawn_count.custom_minimum_size = Vector2(100, 40)
	choices.add_child(_spawn_count)
	focus_controls.append(_spawn_count.get_line_edit())
	var spawn := _button(_flow(parent), "sandbox:spawn_apply", "Ausgewählte Gegner erzeugen")
	for connection in spawn.pressed.get_connections(): spawn.pressed.disconnect(connection.callable)
	spawn.pressed.connect(func() -> void:
		if _spawn_type.selected >= 0:
			action_requested.emit("sandbox:spawn:%s:%d" % [str(_spawn_type.get_item_metadata(_spawn_type.selected)), int(_spawn_count.value)]))


func update_data(snapshot: Dictionary) -> void:
	data = snapshot.duplicate(true)
	if not is_node_ready(): return
	_updating = true
	var number: int = int(data.get("round_number", 1))
	_status.text = "RUNDE %02d · APFELGUTHABEN ∞ · %s× SPIELTEMPO · %s" % [number, str(float(data.get("game_speed", 1.0))), "TESTLAUF PAUSIERT" if bool(data.get("in_session", false)) else "RUNDE AUSWÄHLEN"]
	_resume.disabled = not bool(data.get("can_resume", false))
	_timer_toggle.text = "Timer fortsetzen" if bool(data.get("timer_paused", false)) else "Timer pausieren"
	_immortal_toggle.text = "Unsterblichkeit: " + ("Ein" if bool(data.get("immortal", false)) else "Aus")
	_enemy_toggle.text = "Gegner fortsetzen" if bool(data.get("enemies_paused", false)) else "Gegner pausieren"
	var difficulty: String = String(data.get("difficulty", "normal"))
	for index in range(DIFFICULTIES.size()):
		if String(DIFFICULTIES[index][0]) == difficulty: _difficulty.select(index)
	var test_balance: int = int(data.get("saved_apple_test_balance", -1))
	if not _saved_balance.get_line_edit().has_focus(): _saved_balance.value = maxi(0, test_balance)
	if difficulty != "extreme":
		_length_preview.text = "Zusätzliche Startsegmente gelten nur auf Extrem."
	elif test_balance < 0:
		_length_preview.text = "Kein Testwert festgelegt · 0 zusätzliche Startsegmente."
	else:
		_length_preview.text = "Gesparte Äpfel: %d → +%d Körpersegmente ab dem nächsten Rundenstart" % [test_balance, int(data.get("extra_start_segments", mini(test_balance, 477)))]
	_select_speed(_speed, SPEEDS, float(data.get("game_speed", 1.0)))
	_select_speed(_player_speed, PLAYER_SPEEDS, float(data.get("player_speed", 1.0)))
	if not _length.get_line_edit().has_focus(): _length.value = int(data.get("snake_length", 3))
	_update_rounds(data.get("rounds", []))
	_update_products(data.get("powerups", []))
	_updating = false
	_layout()


func _select_speed(picker: OptionButton, values: Array[float], selected: float) -> void:
	for index in range(values.size()):
		if is_equal_approx(values[index], selected): picker.select(index)


func _update_rounds(rounds: Array) -> void:
	if _round_signature != rounds:
		for child in _round_grid.get_children():
			_round_grid.remove_child(child)
			child.queue_free()
		for button in round_buttons.values():
			focus_controls.erase(button)
		for number in round_buttons: action_buttons.erase("sandbox:round:%d" % int(number))
		round_buttons.clear()
		_round_signature = rounds.duplicate(true)
		var previous_spawn: String = str(_spawn_type.get_item_metadata(_spawn_type.selected)) if _spawn_type.selected >= 0 else ""
		_spawn_type.clear()
		for round_data in rounds:
			var number: int = int(round_data.get("round_number", 1))
			var caption: String = "Runde %02d · %s\n%d Sekunden" % [number, str(round_data.get("enemy_name", "")), int(round_data.get("duration", 0))]
			var button := _button(_round_grid, "sandbox:round:%d" % number, caption)
			button.custom_minimum_size = Vector2(0, 65)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.tooltip_text = caption.replace("\n", " · ")
			round_buttons[number] = button
			if not bool(round_data.get("boss_round", number in [10, 20])):
				var spawn_index: int = _spawn_type.item_count
				_spawn_type.add_item(str(round_data.get("enemy_name", "")))
				_spawn_type.set_item_metadata(spawn_index, str(round_data.get("enemy_id", "")))
				if str(round_data.get("enemy_id", "")) == previous_spawn: _spawn_type.select(spawn_index)
	for number in round_buttons:
		var selected: bool = int(number) == int(data.get("round_number", 1))
		round_buttons[number].add_theme_stylebox_override("normal",
			Comic.button_style("selected" if selected else "normal", true))


func _update_products(products: Array) -> void:
	var ids: Array[String] = []
	for product in products: ids.append(str(product.get("id", "")))
	if ids != _product_signature:
		for controls in product_controls.values():
			for button in controls.buttons:
				focus_controls.erase(button)
			for action in controls.actions: action_buttons.erase(action)
			focus_controls.erase(controls.level)
		for child in _power_items.get_children():
			_power_items.remove_child(child)
			child.queue_free()
		product_controls.clear()
		rarity_groups.clear()
		_product_signature = ids
		for rarity in Rarities.ORDER:
			var group := VBoxContainer.new()
			group.name = "SandboxRarity_" + rarity
			group.add_theme_constant_override("separation", 8)
			_power_items.add_child(group)
			rarity_groups[rarity] = group
			_label(group, str(Rarities.LABELS[rarity]).to_upper(), 15, Rarities.COLORS[rarity], true)
			var count: int = 0
			for product in products:
				if str(product.get("rarity", "common")) == rarity:
					_build_product(group, product)
					count += 1
			if count == 0: _label(group, "Keine vorhandenen Power-ups dieser Seltenheit.", 12, Design.MUTED)
	for product in products:
		var id: String = str(product.get("id", ""))
		if not product_controls.has(id): continue
		var controls: Dictionary = product_controls[id]
		var level: int = int(product.get("level", 0))
		var maximum: int = int(product.get("max_level", 1))
		controls.level.select(clampi(level, 0, maximum))
		var charges: int = int(product.get("charges", -1))
		var maximum_charges: int = int(product.get("max_charges", -1))
		var state: String = "Stufe %d / %d" % [level, maximum]
		if charges >= 0: state += " · Ladungen %d%s" % [charges, "/%d" % maximum_charges if maximum_charges >= 0 else ""]
		if float(product.get("cooldown_remaining", 0.0)) > 0.0: state += " · Abklingzeit %.1f s" % float(product.cooldown_remaining)
		if int(product.get("remaining_cells", 0)) > 0: state += " · Aktiv %d Felder" % int(product.remaining_cells)
		elif float(product.get("active_remaining", 0.0)) > 0.0: state += " · Aktiv %.1f s" % float(product.active_remaining)
		if id in ["cosmic_suction", "unstoppable", "static_field", "apple_breeder", "fire_tail", "snake_king", "time_thief", "black_hole"] and level > 0: state += " · Permanent passiv"
		controls.status.text = state
		var current: String = str(product.get("current_description", "")) if level > 0 else "Nicht ausgerüstet."
		var next: String = str(product.get("next_description", product.get("description", "")))
		controls.description.text = "Aktuell: " + current + ("\nNächste Stufe: " + next if level < maximum else "\nMaximale Stufe erreicht.")
		controls.buy.text = "Kaufen · %d Äpfel" % int(product.get("next_price", product.get("price", 0))) if level == 0 else "Aufwerten · %d Äpfel" % int(product.get("next_price", product.get("price", 0)))
		controls.buy.disabled = level >= maximum or not bool(product.get("can_buy", true))
		controls.activate.disabled = level == 0 or (int(product.get("activation_key", product.get("key", 0))) == 0 and id != "burrow")
		controls.refill.disabled = level == 0 or charges < 0
		controls.end.disabled = level == 0 or id in ["cosmic_suction", "unstoppable", "static_field", "apple_breeder", "fire_tail", "snake_king", "time_thief", "black_hole"]
		for control in [controls.activate, controls.refill, controls.end, controls.cooldown]:
			control.visible = id not in ["cosmic_suction", "unstoppable", "sprint", "static_field", "apple_breeder", "fire_tail", "snake_king", "time_thief", "black_hole"]
		controls.cooldown.disabled = level == 0
		controls.reset.disabled = level == 0
		controls.max.disabled = level >= maximum


func _build_product(parent: VBoxContainer, product: Dictionary) -> void:
	var id: String = str(product.get("id", ""))
	var rarity: String = str(product.get("rarity", "common"))
	var panel := PanelContainer.new()
	panel.name = "SandboxPowerUp_" + id
	panel.add_theme_stylebox_override("panel", Comic.stylebox("ui/shop/owned_strip.png"))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	var texture: Texture2D = product.get("icon") as Texture2D
	if texture != null:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(28, 28)
		header.add_child(icon)
	else:
		var symbol: String = str(product.get("icon_glyph", ""))
		var glyph := _label(header, "◆" if symbol.is_empty() else symbol, 22, Rarities.COLORS.get(rarity, Design.MUTED))
		glyph.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		glyph.custom_minimum_size.x = 28
	_label(header, str(product.get("name", id)), 18, Design.TEXT, true)
	var status := _label(box, "", 12, Rarities.COLORS.get(rarity, Design.MUTED))
	status.name = "SandboxPowerUpStatus_" + id
	var description := _label(box, "", 13, Design.MUTED)
	var flow := _flow(box)
	var picker := OptionButton.new()
	picker.name = "SandboxPowerUpLevel_" + id
	picker.custom_minimum_size = Vector2(150, 40)
	picker.add_item("Deaktiviert · Stufe 0", 0)
	for level in range(1, int(product.get("max_level", 1)) + 1): picker.add_item("Stufe %d" % level, level)
	flow.add_child(picker)
	focus_controls.append(picker)
	picker.item_selected.connect(func(index: int) -> void:
		if not _updating: action_requested.emit("sandbox:level:%s:%d" % [id, index]))
	var controls: Dictionary = {"level": picker, "status": status, "description": description, "buttons": [], "actions": []}
	for item in [["buy", "Kaufen"], ["max", "Maximieren"], ["reset", "Zurücksetzen"], ["refill", "Ladungen auffüllen"], ["cooldown", "Abklingzeit löschen"], ["end", "Effekt beenden"], ["activate", "Aktivieren"]]:
		var action: String = "sandbox:" + item[0] + ":" + id
		var button := _button(flow, action, item[1])
		controls[item[0]] = button
		controls.buttons.append(button)
		controls.actions.append(action)
	product_controls[id] = controls


func _layout() -> void:
	if _round_grid != null:
		_round_grid.columns = 1 if size.x < 620.0 else (3 if size.x >= 1080.0 else 2)
	queue_redraw()


func _draw() -> void:
	# Only the open test menu covers the paused board; no permanent field overlay.
	draw_style_box(Comic.stylebox("ui/panels/base.png"), Rect2(Vector2.ZERO, size))
