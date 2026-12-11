extends CanvasLayer

const MENU_SCENE := "res://scene/main_menu.tscn"  # sesuaikan path

const COLOR_NORMAL := Color(1, 1, 1, 0.6)
const COLOR_FOCUS := Color(1, 0.85, 0.3)  # warna tombol yang sedang dipilih

@onready var dialog: ConfirmationDialog = $ExitDialog

var overlay: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	get_tree().quit_on_go_back = false
	get_tree().root.go_back_requested.connect(_on_go_back)

	dialog.confirmed.connect(_on_confirmed)
	dialog.canceled.connect(_on_canceled)
	dialog.close_requested.connect(_on_canceled)
	dialog.window_input.connect(_on_dialog_input)
	dialog.visibility_changed.connect(_on_dialog_visibility_changed)

	_setup_overlay()
	_setup_label()
	_setup_style()


# Latar gelap semi-transparan supaya teks tetap terbaca
func _setup_overlay() -> void:
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	move_child(overlay, 0)  # di belakang dialog


func _setup_label() -> void:
	var label := dialog.get_label()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)


# Hilangkan tampilan window, sisakan teks saja
func _setup_style() -> void:
	dialog.borderless = true

	var empty := StyleBoxEmpty.new()
	dialog.add_theme_stylebox_override("panel", empty)
	dialog.add_theme_stylebox_override("embedded_border", empty)
	dialog.add_theme_stylebox_override("embedded_unfocused_border", empty)

	for button in [dialog.get_ok_button(), dialog.get_cancel_button()]:
		button.flat = true
		button.add_theme_stylebox_override("normal", empty)
		button.add_theme_stylebox_override("hover", empty)
		button.add_theme_stylebox_override("pressed", empty)
		button.add_theme_stylebox_override("focus", empty)
		button.add_theme_font_size_override("font_size", 24)
		button.add_theme_color_override("font_color", COLOR_NORMAL)
		button.add_theme_color_override("font_hover_color", COLOR_FOCUS)
		button.add_theme_color_override("font_focus_color", COLOR_FOCUS)
		button.add_theme_color_override("font_pressed_color", COLOR_FOCUS)


func _on_dialog_visibility_changed() -> void:
	overlay.visible = dialog.visible


func _on_dialog_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var ok_button := dialog.get_ok_button()
	var cancel_button := dialog.get_cancel_button()

	# Tentukan mana yang di kiri dan kanan (urutan bisa beda antar platform)
	var left := ok_button
	var right := cancel_button
	if ok_button.global_position.x > cancel_button.global_position.x:
		left = cancel_button
		right = ok_button

	if event.is_action_pressed("interact"):
		var focused := dialog.gui_get_focus_owner()
		if focused is BaseButton:
			focused.pressed.emit()
		dialog.set_input_as_handled()
		return
	
	match event.keycode:
		KEY_A:
			left.grab_focus()
			dialog.set_input_as_handled()
		KEY_D:
			right.grab_focus()
			dialog.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if dialog.visible:
		return
	if _show_exit_dialog():
		get_viewport().set_input_as_handled()


func _show_exit_dialog() -> bool:
	if dialog.visible:
		return false

	# Jangan aktif di start menu
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path == MENU_SCENE:
		return false

	get_tree().paused = true
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()  # default ke "Batal" agar tidak salah keluar
	return true
	
func _on_go_back() -> void:
	print("BACK diterima")
	_show_exit_dialog()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_go_back()

func _on_confirmed() -> void:
	get_tree().paused = false
	get_tree().quit()
	# Atau kembali ke menu:
	# get_tree().change_scene_to_file(MENU_SCENE)


func _on_canceled() -> void:
	get_tree().paused = false
