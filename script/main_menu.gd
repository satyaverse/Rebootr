extends Control

enum Mode { NEW, CONTINUE }

@onready var new_game_button: Button = $CenterContainer/VBoxContainer/NewGameButton
@onready var continue_button: Button = $CenterContainer/VBoxContainer/ContinueButton
@onready var exit_button: Button = $CenterContainer/VBoxContainer/ExitButton
@onready var menu_box: Control = $CenterContainer

const FIRST_SCENE := "res://scene/map_0.tscn"  # ganti sesuai scene pertama

var _panel: Control = null
var _panel_buttons: Array[Button] = []
var _name_edit: LineEdit = null

func _ready() -> void:
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	continue_button.disabled = not _any_slot_exists()
	_focus_main_menu()


func _any_slot_exists() -> bool:
	for n in range(1, SaveManager.SLOT_COUNT + 1):
		if SaveManager.slot_exists(n):
			return true
	return false


func _focus_main_menu() -> void:
	if continue_button.disabled:
		new_game_button.grab_focus()
	else:
		continue_button.grab_focus()


func _input(event: InputEvent) -> void:
	# Esc menutup panel slot
	if event.is_action_pressed("ui_cancel") and _panel != null:
		_close_panel()
		get_viewport().set_input_as_handled()
		return

	# Saat mengetik nama, jangan rebut tombol E / W / S dari LineEdit
	if _name_edit != null:
		return
		
	# E (action "interact") menekan tombol yang sedang fokus
	if event.is_action_pressed("interact") and not event.is_echo():
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and not focused.disabled:
			focused.pressed.emit()
		get_viewport().set_input_as_handled()
		return

	# W / S untuk pindah fokus
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_W:
				_move_focus(-1)
				get_viewport().set_input_as_handled()
			KEY_S:
				_move_focus(1)
				get_viewport().set_input_as_handled()


func _move_focus(direction: int) -> void:
	var source: Array = _panel_buttons if _panel != null \
			else [new_game_button, continue_button, exit_button]
	var buttons: Array[Button] = []
	for b in source:
		if not b.disabled:
			buttons.append(b)
	if buttons.is_empty():
		return

	var current := buttons.find(get_viewport().gui_get_focus_owner())
	if current == -1:
		buttons[0].grab_focus()
		return
	buttons[(current + direction + buttons.size()) % buttons.size()].grab_focus()


# ---------------- TOMBOL MENU UTAMA ----------------

func _on_new_game_pressed() -> void:
	_show_slots(Mode.NEW)


func _on_continue_pressed() -> void:
	_show_slots(Mode.CONTINUE)


func _on_exit_pressed() -> void:
	get_tree().quit()


# ---------------- PANEL SLOT ----------------

func _build_panel(title_text: String) -> VBoxContainer:
	_remove_panel()
	menu_box.visible = false

	_panel = Control.new()
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	
	var close := Button.new()
	close.text = "X"
	close.add_theme_font_size_override("font_size", 8)
	close.focus_mode = Control.FOCUS_NONE   # supaya tidak ikut urutan W/S
	close.custom_minimum_size = Vector2(20, 20)
	_panel.add_child(close)
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	close.pressed.connect(_on_close_pressed)
	
	return box

func _remove_panel() -> void:
	if _panel != null:
		remove_child(_panel)   # lepas sekarang juga, bukan nunggu akhir frame
		_panel.queue_free()
		_panel = null
	_panel_buttons.clear()
	_name_edit = null

func _add_panel_button(box: VBoxContainer, text: String, is_disabled: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = is_disabled
	b.custom_minimum_size = Vector2(320, 60)   # besar, enak disentuh
	b.add_theme_font_size_override("font_size", 16)
	box.add_child(b)
	_panel_buttons.append(b)
	return b


func _focus_first_panel_button() -> void:
	for b in _panel_buttons:
		if not b.disabled:
			b.grab_focus()
			return


func _close_panel() -> void:
	_remove_panel()
	menu_box.visible = true
	_focus_main_menu()

func _on_close_pressed() -> void:
	_close_panel()

func _show_slots(mode: Mode) -> void:
	var title_text := "New Game" if mode == Mode.NEW else "Continue Game"
	var box := _build_panel(title_text)

	for n in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.slot_info(n)
		var text := "Empty"
		if info["exists"]:
			var nama: String = info["name"] if info["name"] != "" else "(tanpa nama)"
			text = "%s  (%s)" % [nama, _format_time(info["play_time"])]
		var is_disabled: bool = (mode == Mode.CONTINUE and not info["exists"])
		var b := _add_panel_button(box, text, is_disabled)
		b.pressed.connect(_on_slot_pressed.bind(n, mode))

	_focus_first_panel_button()


func _show_confirm(n: int) -> void:
	var box := _build_panel("Game exist. Replace?")

	var yes := _add_panel_button(box, "Proceed", false)
	yes.custom_minimum_size = Vector2(80, 32)
	yes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	yes.pressed.connect(_show_name_input.bind(n))

	var no := _add_panel_button(box, "Cancel", false)
	no.custom_minimum_size = Vector2(80, 32)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(_show_slots.bind(Mode.NEW))
	no.grab_focus()   # fokus awal di Cancel supaya tidak kepencet tidak sengaja


func _format_time(seconds: float) -> String:
	var total_min := floori(seconds / 60.0)
	var h := floori(float(total_min) / 60.0)
	var m := total_min % 60
	return "%d H %02d m" % [h, m]


func _on_slot_pressed(n: int, mode: Mode) -> void:
	if mode == Mode.CONTINUE:
		_continue_slot(n)
	elif SaveManager.slot_exists(n):
		_show_confirm(n)
	else:
		_show_name_input(n)


# ---------------- MULAI GAME ----------------

func _reset_game_state() -> void:
	GameState.orb_health = -1.0
	GameState.player_facing = ""
	GameState.player_flip_h = false
	GameState.spawn_point = ""
	GameState.sedang_dialog = false
	GameState.sedang_inventory = false


func _show_name_input(n: int) -> void:
	var box := _build_panel("What is your Name ?")

	var edit := LineEdit.new()
	edit.placeholder_text = "Name"
	edit.max_length = 12
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size = Vector2(240, 32)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(edit)
	_name_edit = edit

	var ok := _add_panel_button(box, "OK", true)   # mati sampai ada isi
	ok.custom_minimum_size = Vector2(80, 32)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(_confirm_name.bind(n))

	edit.text_changed.connect(func(t: String) -> void:
		ok.disabled = t.strip_edges() == "")
	edit.text_submitted.connect(func(_t: String) -> void:
		if not ok.disabled:
			_confirm_name(n))
	edit.grab_focus()


func _confirm_name(n: int) -> void:
	var nama := _name_edit.text.strip_edges()
	if nama == "":
		return
	_start_new(n, nama)


func _start_new(n: int, new_name: String) -> void:
	SaveManager.start_new_slot(n, new_name)
	_reset_game_state()
	SceneTransition.change_scene(FIRST_SCENE, "")

func _continue_slot(n: int) -> void:
	SaveManager.select_slot(n)
	_reset_game_state()
	if SaveManager.has_checkpoint and ResourceLoader.exists(SaveManager.scene_path):
		SaveManager.respawning = true   # supaya posisi checkpoint diterapkan
		SceneTransition.change_scene(SaveManager.scene_path, "")
	else:
		# Slot ada tapi belum pernah charge checkpoint
		SceneTransition.change_scene(FIRST_SCENE, "")
