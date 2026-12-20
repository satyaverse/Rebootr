extends CanvasLayer

const BOOK_PATH := "res://journal_book.tres"   # ganti kalau file .tres nanti disimpan di tempat lain
const CLOSE_SIZE := 24.0
const CLOSE_MARGIN := 4.0
const PANEL_MARGIN := 32
const WARNA := Color(0.9, 0.85, 0.7)

var _book: JournalBook
var _quests: Array = []            # JournalQuest, urutan sama dengan _buttons
var _buttons: Array[Button] = []
var _index := 0
var _terbuka: JournalQuest = null  # quest yang sedang dibuka (satu saja)
var _opened_frame := -1
var _opened_ms := 0

var _root: Control
var _title: Label
var _scroll: ScrollContainer
var _list_box: VBoxContainer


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
	_title.text = "Journal"
	_title.add_theme_color_override("font_color", WARNA)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(_title)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list_box)

	_build_close_button(panel)


func _build_close_button(panel: Control) -> void:
	var b := Button.new()
	b.text = "X"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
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
	style.bg_color = Color(0.1, 0.1, 0.1, 0.7)
	style.set_corner_radius_all(6)
	style.set_border_width_all(1)
	style.border_color = WARNA
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 24
	style.content_margin_bottom = 12
	return style


# ---------------- BUKA / TUTUP ----------------

func open() -> void:
	if visible or GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if not ResourceLoader.exists(BOOK_PATH):
		push_warning("JournalUi: file '%s' tidak ditemukan" % BOOK_PATH)
		return
	_book = load(BOOK_PATH) as JournalBook
	if _book == null:
		push_warning("JournalUi: '%s' bukan resource JournalBook" % BOOK_PATH)
		return

	_terbuka = null
	_index = 0
	_opened_frame = Engine.get_process_frames()
	_opened_ms = Time.get_ticks_msec()
	GameState.sedang_dialog = true
	visible = true
	var p := get_tree().get_first_node_in_group("player")
	if p:
		p.velocity = Vector2.ZERO
	_rebuild()


func close() -> void:
	if not visible:
		return
	visible = false
	GameState.sedang_dialog = false


# ---------------- TAMPILAN ----------------

func _rebuild() -> void:
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_buttons.clear()
	_quests.clear()

	_tambah_bagian("Aktif", _book.daftar_aktif(), false)
	_tambah_bagian("Selesai", _book.daftar_selesai(), true)

	if not _buttons.is_empty():
		_index = clampi(_index, 0, _buttons.size() - 1)
		_buttons[_index].grab_focus()
		_scroll_ke.call_deferred(_buttons[_index])


func _tambah_bagian(_judul_bagian: String, daftar: Array[JournalQuest], selesai: bool) -> void:
	
	if daftar.is_empty():
		return

	for q in daftar:
		var i := _buttons.size()
		var terbuka := (q == _terbuka)

		var b := Button.new()
		b.text = ("▾  " if terbuka else "▸  ") + q.judul + ("  (cleared)" if selesai else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 20)
		var kosong_style := StyleBoxEmpty.new()
		kosong_style.content_margin_left = 12
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, kosong_style)
		var warna := Color(WARNA, 0.55) if selesai else WARNA
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", warna)
		b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_pressed_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_focus_color", Color(1, 0.9, 0.3))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		b.add_theme_constant_override("outline_size", 3)
		b.pressed.connect(_on_header_pressed.bind(i))
		_list_box.add_child(b)
		_buttons.append(b)
		_quests.append(q)

		if terbuka:
			_list_box.add_child(_buat_isi(q, selesai))


func _buat_isi(q: JournalQuest, selesai: bool) -> Control:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 24)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_bottom", 8)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)

	var teks := q.daftar_teks()
	for k in teks.size():
		var l := Label.new()
		l.text = "•  " + _isi_nama(teks[k])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 10)
		# Paragraf terbaru terang (hanya quest aktif), sisanya redup
		var terbaru := (k == teks.size() - 1) and not selesai
		l.modulate = Color(1, 1, 1, 1.0) if terbaru else Color(1, 1, 1, 0.6)
		box.add_child(l)
	return pad


func _isi_nama(t: String) -> String:
	var nama := SaveManager.player_name
	if nama == "":
		nama = "Player"
	return t.replace("{nama}", nama)


func _scroll_ke(c: Control) -> void:
	if is_instance_valid(c):
		_scroll.ensure_control_visible(c)


func _on_header_pressed(i: int) -> void:
	if Time.get_ticks_msec() - _opened_ms < 300:
		return
	_index = i
	_toggle(i)


func _toggle(i: int) -> void:
	if i < 0 or i >= _quests.size():
		return
	var q: JournalQuest = _quests[i]
	_terbuka = null if _terbuka == q else q
	_rebuild()


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("toggle_journal"):
			open()
			if visible:
				get_viewport().set_input_as_handled()
		return

	if Engine.get_process_frames() == _opened_frame:
		return

	if event.is_action_pressed("ui_cancel") \
			or event.is_action_pressed("toggle_inventory") \
			or event.is_action_pressed("toggle_journal"):
		close()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("move_up"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not _buttons.is_empty():
		_toggle(_index)
		get_viewport().set_input_as_handled()


func _move(d: int) -> void:
	if _buttons.is_empty():
		return
	_index = (_index + d + _buttons.size()) % _buttons.size()
	_buttons[_index].grab_focus()
	_scroll_ke(_buttons[_index])
