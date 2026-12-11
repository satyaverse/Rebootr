extends CanvasLayer

signal closed

const CLOSE_SIZE := 24.0
const CLOSE_MARGIN := 4.0
const PANEL_MARGIN := 32          # jarak panel dari tepi layar

var _data: ComputerData
var _entries: Array = []          # LogData yang tampil
var _buttons: Array[Button] = []
var _index := 0
var _reading := false
var _opened_frame := -1
var _opened_ms := 0

var _root: Control
var _title: Label
var _list_view: Control
var _list_box: VBoxContainer
var _read_view: Control
var _read_title: Label
var _read_meta: Label
var _read_body: Label


func _ready() -> void:
	layer = 55
	visible = false

	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, PANEL_MARGIN)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	margin.add_child(panel)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 20)
	panel.add_child(main)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(_title)

	# ---- tampilan daftar ----
	_list_view = ScrollContainer.new()
	_list_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(_list_view)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 2)
	_list_view.add_child(_list_box)

	# ---- tampilan baca ----
	var read := VBoxContainer.new()
	read.size_flags_vertical = Control.SIZE_EXPAND_FILL
	read.add_theme_constant_override("separation", 6)
	read.visible = false
	main.add_child(read)
	_read_view = read

	_read_title = Label.new()
	_read_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	read.add_child(_read_title)

	_read_meta = Label.new()
	_read_meta.modulate = Color(1, 1, 1, 0.6)
	_read_meta.add_theme_font_size_override("font_size", 10) #size pengirim | waktu
	read.add_child(_read_meta)
	
	var spacer_meta := Control.new()
	spacer_meta.custom_minimum_size = Vector2(0, 20)   # tinggi jarak tambahan dengan isi
	read.add_child(spacer_meta)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	read.add_child(scroll)

	_read_body = Label.new()
	_read_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_read_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_read_body.add_theme_font_size_override("font_size", 10)
	_read_body.add_theme_constant_override("line_spacing", 0)
	scroll.add_child(_read_body)

	var back := Button.new()
	back.text = "< Back"
	back.focus_mode = Control.FOCUS_NONE
	back.size_flags_horizontal = Control.SIZE_SHRINK_END   # rata kanan
	back.custom_minimum_size = Vector2(0, 24)

	# Tanpa kotak: semua kondisi memakai style kosong
	var kosong := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		back.add_theme_stylebox_override(st, kosong)

	back.add_theme_font_size_override("font_size", 14)
	back.add_theme_color_override("font_color", Color(1, 1, 1))
	back.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.3))
	back.add_theme_color_override("font_pressed_color", Color(1, 0.9, 0.3))
	back.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	back.add_theme_constant_override("outline_size", 3)

	back.pressed.connect(_on_back_pressed)
	read.add_child(back)

	_build_close_button(panel)


func _build_close_button(panel: Control) -> void:
	var b := Button.new()
	b.text = "X"
	b.focus_mode = Control.FOCUS_NONE
	b.top_level = false
	b.add_theme_font_size_override("font_size", 12)

	# Tanpa kotak, hanya huruf X
	var kosong := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, kosong)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.3))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.9, 0.3))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	b.add_theme_constant_override("outline_size", 3)

	b.pressed.connect(close)
	_root.add_child(b)

	# Posisi mengikuti pojok kanan atas PANEL, bukan layar
	var atur := func() -> void:
		var r: Rect2 = panel.get_global_rect()
		b.size = Vector2(CLOSE_SIZE, CLOSE_SIZE)
		b.global_position = Vector2(
			r.position.x + r.size.x - CLOSE_SIZE - CLOSE_MARGIN,
			r.position.y + CLOSE_MARGIN)
	panel.resized.connect(atur)
	panel.item_rect_changed.connect(atur)
	visibility_changed.connect(func() -> void:
		if visible:
			atur.call_deferred())

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 1)
	style.set_corner_radius_all(6)
	style.set_border_width_all(1)
	style.border_color = Color(1, 1, 1, 0.5)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 24
	style.content_margin_bottom = 12
	return style


# ---------------- BUKA / TUTUP ----------------

func open(data: ComputerData) -> void:
	if visible or data == null:
		return
	_data = data

	_entries.clear()
	for l in data.logs:
		if l == null:
			continue
		if l.quest_syarat == null or GameState.quest_selesai(l.quest_syarat.id):
			_entries.append(l)

	_title.text = data.judul_komputer
	_index = 0
	_opened_frame = Engine.get_process_frames()
	_opened_ms = Time.get_ticks_msec()
	GameState.sedang_dialog = true
	visible = true
	var p := get_tree().get_first_node_in_group("player")
	if p:
		p.velocity = Vector2.ZERO
	_show_list()


func close() -> void:
	if not visible:
		return
	visible = false
	GameState.sedang_dialog = false
	closed.emit()


# ---------------- TAMPILAN ----------------

func _show_list() -> void:
	_reading = false
	_read_view.visible = false
	_list_view.visible = true

	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_buttons.clear()

	if _entries.is_empty():
		var empty := Label.new()
		empty.text = "Empty"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list_box.add_child(empty)
		return

	for i in _entries.size():
		var l: LogData = _entries[i]
		var b := Button.new()
		b.text = l.judul if l.pengirim == "" else "%s  -  %s" % [l.judul, l.pengirim]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 20)   # tinggi tiap baris log

		# Tanpa kotak: semua kondisi memakai style kosong
		var kosong := StyleBoxEmpty.new()
		kosong.content_margin_left = 12
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, kosong)

		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color(1, 1, 1))
		b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_pressed_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_focus_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		b.add_theme_constant_override("outline_size", 3)

		b.pressed.connect(_on_entry_pressed.bind(i))
		_list_box.add_child(b)
		_buttons.append(b)

	_index = clampi(_index, 0, _buttons.size() - 1)
	_buttons[_index].grab_focus()

func _open_log(i: int) -> void:
	if i < 0 or i >= _entries.size():
		return
	var l: LogData = _entries[i]
	_index = i
	_reading = true
	_list_view.visible = false
	_read_view.visible = true
	_read_title.text = _isi_nama(l.judul)
	var meta := ""
	if l.pengirim != "":
		meta = l.pengirim
	if l.tanggal != "":
		meta = l.tanggal if meta == "" else "%s  |  %s" % [meta, l.tanggal]
	_read_meta.text = _isi_nama(meta)
	_read_meta.visible = meta != ""
	_read_body.text = _isi_nama(l.isi)
	# Flag menyala saat minimal satu pesan dibuka
	GameState.set_flag(_data.flag_id)

func _isi_nama(t: String) -> String:
	var nama := SaveManager.player_name
	if nama == "":
		nama = "Player"
	return t.replace("{nama}", nama)

func _on_entry_pressed(i: int) -> void:
	if Time.get_ticks_msec() - _opened_ms < 300:
		return
	_open_log(i)


func _on_back_pressed() -> void:
	_show_list()


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Engine.get_process_frames() == _opened_frame:
		return

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_inventory"):
		if _reading:
			_show_list()
		else:
			close()
		get_viewport().set_input_as_handled()
		return

	if _reading:
		return

	if event.is_action_pressed("move_up"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not _buttons.is_empty():
		_open_log(_index)
		get_viewport().set_input_as_handled()


func _move(d: int) -> void:
	if _buttons.is_empty():
		return
	_index = (_index + d + _buttons.size()) % _buttons.size()
	_buttons[_index].grab_focus()
