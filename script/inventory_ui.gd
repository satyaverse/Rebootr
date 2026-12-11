extends CanvasLayer

const CLOSE_SIZE := 24.0
const CLOSE_MARGIN := 4.0

enum Mode { BROWSE, MENU, MOVE, CONFIRM, QUANTITY }
const ACTIONS := ["Use", "Move", "Drop"]   # daftar lengkap, yang tampil disaring per item
const CONFIRM_OPTIONS := ["Cancel", "Confirm"]
const INFO_SIZE := Vector2(300, 300)    # ukuran panel, fixed
const INFO_ICON_SIZE := Vector2(96, 96)

const INFO_MARGIN := 24.0
enum InfoSide { LEFT, CENTER, RIGHT }
const INFO_SIDE := InfoSide.LEFT

@export var inventory: Inventory
@export var slot_scene: PackedScene

@onready var grid: GridContainer = $Panel/MarginContainer/GridContainer

var close_button: Button
var enabled: bool = true
var selected_index: int = 0
var slot_nodes: Array = []
var mode: Mode = Mode.BROWSE
var menu_index: int = 0
var menu_actions: Array = []    # aksi yang tampil untuk item terpilih
var move_from: int = -1
var menu_panel: PanelContainer
var menu_labels: Array = []
var confirm_panel: PanelContainer
var confirm_title: Label
var confirm_labels: Array = []
var confirm_index: int = 0
var qty_panel: PanelContainer
var backdrop: Control
var qty_title: Label
var qty_label: Label
var qty_edit: LineEdit
var qty_value: int = 1
var qty_limit: int = 1
var move_qty: int = 1

var info_panel: PanelContainer
var info_icon: TextureRect
var info_name: Label
var info_desc: Label

var _glow_pending := false

func _ready() -> void:
	visible = false
	for i in inventory.size:
		var slot = slot_scene.instantiate()
		grid.add_child(slot)
		slot_nodes.append(slot)
		slot.tapped.connect(_on_slot_tapped.bind(i))
	_build_backdrop()
	_build_info()
	_build_menu()
	_build_confirm()
	_build_qty()
	_build_close_button()
	inventory.inventory_changed.connect(_refresh)
	_refresh()
	call_deferred("_load_saved")


func _load_saved() -> void:
	SaveManager.apply_inventory()
	_refresh()


func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", _popup_style())
	var box := VBoxContainer.new()
	menu_panel.add_child(box)
	for i in ACTIONS.size():
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.custom_minimum_size = Vector2(0, 28)   # area ketuk lebih tinggi untuk jari
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.gui_input.connect(_on_menu_label_input.bind(i))
		box.add_child(l)
		menu_labels.append(l)
	menu_panel.visible = false
	add_child(menu_panel)


func _build_confirm() -> void:
	confirm_panel = PanelContainer.new()
	confirm_panel.add_theme_stylebox_override("panel", _popup_style())
	var box := VBoxContainer.new()
	confirm_panel.add_child(box)
	confirm_title = Label.new()
	box.add_child(confirm_title)
	for i in CONFIRM_OPTIONS.size():
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.custom_minimum_size = Vector2(0, 28)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.gui_input.connect(_on_confirm_label_input.bind(i))
		box.add_child(l)
		confirm_labels.append(l)
	confirm_panel.visible = false
	add_child(confirm_panel)

func _build_qty() -> void:
	qty_panel = PanelContainer.new()
	qty_panel.add_theme_stylebox_override("panel", _popup_style())
	var box := VBoxContainer.new()
	qty_panel.add_child(box)

	qty_title = Label.new()
	qty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty_title.add_theme_font_size_override("font_size", 12)
	box.add_child(qty_title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_qty_button("-", _qty_step.bind(-1)))
	qty_edit = LineEdit.new()
	qty_edit.custom_minimum_size = Vector2(56, 28)
	qty_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	qty_edit.max_length = 4
	qty_edit.select_all_on_focus = true
	qty_edit.add_theme_font_size_override("font_size", 14)
	qty_edit.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	qty_edit.text_changed.connect(_on_qty_text_changed)
	qty_edit.text_submitted.connect(_on_qty_submitted)
	row.add_child(qty_edit)

	qty_label = Label.new()
	qty_label.custom_minimum_size = Vector2(50, 0)
	qty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(qty_label)
	row.add_child(_qty_button("+", _qty_step.bind(1)))

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row2)
	row2.add_child(_qty_button("Max", _qty_to_max))
	row2.add_child(_qty_button("Cancel", _cancel_mode))
	row2.add_child(_qty_button("OK", _confirm_qty))

	qty_panel.visible = false
	add_child(qty_panel)


func _qty_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(36, 28)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(callback)
	return b

func _build_backdrop() -> void:
	backdrop = Control.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.visible = false
	backdrop.gui_input.connect(_on_backdrop_input)
	add_child(backdrop)


func _sync_backdrop() -> void:
	backdrop.visible = visible and (mode == Mode.MENU or mode == Mode.CONFIRM or mode == Mode.QUANTITY)


func _on_backdrop_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var hit := -1
	for i in slot_nodes.size():
		if slot_nodes[i].get_global_rect().has_point(event.position):
			hit = i
			break
	_cancel_mode()
	if hit >= 0:
		selected_index = hit
		_refresh()

func _build_info() -> void:
	info_panel = PanelContainer.new()
	info_panel.custom_minimum_size = INFO_SIZE
	info_panel.size = INFO_SIZE
	info_panel.clip_contents = true
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# --- latar transparan ---
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.3, 0.2, 0.9)    # angka terakhir = transparansi
	style.set_corner_radius_all(8)
	
	# --- Outline ---
	style.set_border_width_all(1)                       # tebal garis (piksel)
	style.border_color = Color(1, 1, 1, 0.8)
	
	info_panel.add_theme_stylebox_override("panel", style)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 12)
	info_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	# Gambar: ukuran kotak tetap, gambar diskalakan masuk ke dalamnya
	info_icon = TextureRect.new()
	info_icon.custom_minimum_size = INFO_ICON_SIZE
	info_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	info_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	info_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(info_icon)

	info_name = Label.new()
	info_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_name.add_theme_color_override("font_color", Color.WHITE)
	info_name.add_theme_font_size_override("font_size", 18)
	box.add_child(info_name)

	info_desc = Label.new()
	info_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_desc.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	info_desc.max_lines_visible = 4     # maksimal 4 baris, sisanya dipotong
	info_desc.add_theme_font_size_override("font_size", 12)
	info_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info_desc.custom_minimum_size.x = INFO_SIZE.x - 24
	box.add_child(info_desc)

	info_panel.visible = false
	add_child(info_panel)

func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return

	if event.is_action_pressed("toggle_inventory"):
		if not visible:
			var p := _player()
			if GameState.sedang_dialog or (p and p.is_sleeping):
				return
			toggle()
		elif mode != Mode.BROWSE:
			_cancel_mode()      # Tab saat menu/move/konfirmasi = batal
		else:
			toggle()            # Tab saat browse = tutup
		get_viewport().set_input_as_handled()
		return

	if not visible:
		return

	var handled := false
	match mode:
		Mode.BROWSE: handled = _input_browse(event)
		Mode.MENU: handled = _input_menu(event)
		Mode.MOVE: handled = _input_move(event)
		Mode.CONFIRM: handled = _input_confirm(event)
		Mode.QUANTITY: handled = _input_qty(event)
	if handled:
		get_viewport().set_input_as_handled()


func _dir(event: InputEvent) -> Vector2i:
	if event.is_action_pressed("move_left"): return Vector2i(-1, 0)
	if event.is_action_pressed("move_right"): return Vector2i(1, 0)
	if event.is_action_pressed("move_up"): return Vector2i(0, -1)
	if event.is_action_pressed("move_down"): return Vector2i(0, 1)
	return Vector2i.ZERO


func _row_of(index: int) -> int:
	return floori(float(index) / float(grid.columns))


func _move_cursor(dir: Vector2i) -> void:
	var cols := grid.columns
	var total := inventory.size
	if dir.x != 0:
		var n := selected_index + dir.x
		if n >= 0 and n < total and _row_of(n) == _row_of(selected_index):
			selected_index = n
	elif dir.y != 0:
		var n := selected_index + dir.y * cols
		if n >= 0 and n < total:
			selected_index = n

func _on_slot_tapped(i: int) -> void:
	if not visible:
		return
	match mode:
		Mode.BROWSE:
			if i == selected_index:
				if inventory.slots[i] != null:
					_open_menu()
			else:
				selected_index = i
				_refresh()
		Mode.MOVE:
			if i == selected_index:
				_do_move()
			else:
				selected_index = i
				_refresh()
		Mode.QUANTITY:
			_cancel_mode()
			selected_index = i
			_refresh()
		Mode.MENU:
			_cancel_mode()
			selected_index = i
			_refresh()
		Mode.CONFIRM:
			_cancel_mode()
			selected_index = i
			_refresh()
			
			
# ---------- BROWSE ----------
func _input_browse(event: InputEvent) -> bool:
	var d := _dir(event)
	if d != Vector2i.ZERO:
		_move_cursor(d)
		_refresh()
		return true
	if event.is_action_pressed("interact"):
		if inventory.slots[selected_index] != null:
			_open_menu()
		return true
	return false


# ---------- MENU ----------
func _input_menu(event: InputEvent) -> bool:
	var d := _dir(event)
	if d.y != 0:
		menu_index = wrapi(menu_index + d.y, 0, menu_actions.size())
		_update_menu()
		return true
	if event.is_action_pressed("interact"):
		_confirm_option()
		return true
	return d != Vector2i.ZERO

func _on_menu_label_input(event: InputEvent, i: int) -> void:
	if mode != Mode.MENU:
		return
	if i >= menu_actions.size():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		menu_index = i
		_confirm_option()

func _place_above_slot(panel: PanelContainer) -> void:
	panel.reset_size()
	var vp := get_viewport().get_visible_rect().size
	var slot: Control = slot_nodes[selected_index]
	var x := slot.global_position.x + (slot.size.x - panel.size.x) / 2.0
	var y := slot.global_position.y - panel.size.y + 8.0
	if y < 0.0:
		y = slot.global_position.y + slot.size.y - 8.0   # tidak muat di atas: taruh di bawah slot
	x = clampf(x, 0.0, maxf(vp.x - panel.size.x, 0.0))
	y = clampf(y, 0.0, maxf(vp.y - panel.size.y, 0.0))
	panel.position = Vector2(x, y)

# Aksi yang tampil untuk item terpilih. Move selalu ada.
func _build_actions(item: ItemData) -> Array:
	var out: Array = []
	if item.can_use:
		out.append("Use")
	out.append("Move")
	if item.can_drop:
		out.append("Drop")
	return out


func _open_menu() -> void:
	var s = inventory.slots[selected_index]
	if s == null:
		return
	menu_actions = _build_actions(s.item)
	mode = Mode.MENU
	menu_index = 0
	menu_panel.visible = true
	_update_menu()
	_place_above_slot(menu_panel)


func _update_menu() -> void:
	var s = inventory.slots[selected_index]
	var is_quest: bool = s != null and s.item.is_quest
	for i in menu_labels.size():
		if i >= menu_actions.size():
			menu_labels[i].visible = false
			continue
		menu_labels[i].visible = true
		var text: String = menu_actions[i]
		if text == "Drop" and is_quest:
			text += " (quest)"
		menu_labels[i].text = ("> " if i == menu_index else "   ") + text
	_sync_backdrop()

func _confirm_option() -> void:
	match menu_actions[menu_index]:
		"Use":
			_use_selected()
			_cancel_mode()
		"Move":
			var s = inventory.slots[selected_index]
			move_from = selected_index
			menu_panel.visible = false
			if s != null and s.amount > 1:
				_open_qty(s)
			else:
				move_qty = 1
				mode = Mode.MOVE
				_refresh()
		"Drop":
			var s = inventory.slots[selected_index]
			if s != null and not s.item.is_quest and s.item.can_drop:
				_open_confirm()

func _open_qty(s) -> void:
	mode = Mode.QUANTITY
	qty_limit = s.amount
	qty_value = s.amount    # awal = semua, jadi OK langsung = Move seperti biasa
	qty_title.text = "Move %s" % s.item.display_name
	qty_panel.visible = true
	_update_qty()


func _update_qty() -> void:
	qty_label.text = "/ %d" % qty_limit
	qty_edit.text = str(qty_value)
	qty_edit.caret_column = qty_edit.text.length()
	_place_above_slot(qty_panel)
	_sync_backdrop()

func _set_qty(v: int) -> void:
	qty_value = clampi(v, 1, qty_limit)
	_update_qty()


func _qty_step(d: int) -> void:
	_set_qty(qty_value + d)


func _qty_to_max() -> void:
	_set_qty(qty_limit)

func _on_qty_text_changed(t: String) -> void:
	var digits := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits == "":
		qty_edit.text = ""
		return   # kosong sementara, nilai lama dipakai sampai ada angka
	qty_value = clampi(int(digits), 1, qty_limit)
	var fixed := str(qty_value)
	if qty_edit.text != fixed:
		qty_edit.text = fixed
		qty_edit.caret_column = fixed.length()


func _on_qty_submitted(_t: String) -> void:
	qty_edit.release_focus()
	if qty_edit.text == "":
		qty_edit.text = str(qty_value)
	_confirm_qty()


func _typed_digit(event: InputEvent) -> int:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return -1
	var k: int = ke.keycode
	if k >= KEY_0 and k <= KEY_9:
		return k - KEY_0
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return k - KEY_KP_0
	return -1

func _confirm_qty() -> void:
	if qty_edit != null:
		qty_edit.release_focus()
	move_qty = qty_value
	qty_panel.visible = false
	mode = Mode.MOVE
	_refresh()

func _input_qty(event: InputEvent) -> bool:
	var dg := _typed_digit(event)
	if dg >= 0:
		qty_edit.grab_focus()
		qty_edit.text = str(dg)
		_on_qty_text_changed(qty_edit.text)
		return true
	if event.is_action_pressed("ui_cancel"):
		_cancel_mode()
		return true
	if event.is_action_pressed("interact"):
		_confirm_qty()
		return true
	var d := _dir(event)
	if d.x != 0:
		_set_qty(qty_value + d.x)          # kiri/kanan = 1
		return true
	if d.y != 0:
		_set_qty(qty_value - d.y * 5)      # atas = +5, bawah = -5
		return true
	return false

# ---------- KONFIRMASI DROP ----------
func _open_confirm() -> void:
	mode = Mode.CONFIRM
	confirm_index = 0   # Batal jadi pilihan awal, biar aman kalau asal tekan
	menu_panel.visible = false
	var s = inventory.slots[selected_index]
	confirm_title.text = "Drop %s?" % s.item.display_name
	confirm_panel.visible = true
	_update_confirm()
	_place_above_slot(confirm_panel)


func _update_confirm() -> void:
	for i in confirm_labels.size():
		confirm_labels[i].text = ("> " if i == confirm_index else "   ") + CONFIRM_OPTIONS[i]
	_sync_backdrop()

func _input_confirm(event: InputEvent) -> bool:
	var d := _dir(event)
	if d.y != 0:
		confirm_index = wrapi(confirm_index + d.y, 0, CONFIRM_OPTIONS.size())
		_update_confirm()
		return true
	if event.is_action_pressed("interact"):
		if confirm_index == 1:
			_drop_selected()
		_cancel_mode()
		return true
	return d != Vector2i.ZERO

func _on_confirm_label_input(event: InputEvent, i: int) -> void:
	if mode != Mode.CONFIRM:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		confirm_index = i
		if confirm_index == 1:
			_drop_selected()
		_cancel_mode()

# ---------- MOVE ----------
func _input_move(event: InputEvent) -> bool:
	var d := _dir(event)
	if d != Vector2i.ZERO:
		_move_cursor(d)
		_refresh()
		return true
	if event.is_action_pressed("interact"):
		_do_move()
		return true
	return false

func _do_move() -> void:
	if selected_index == move_from:
		_cancel_mode()
		return
	if inventory.move_amount(move_from, selected_index, move_qty):
		SaveManager.save_now()
		_cancel_mode()
	# kalau ditolak (sebagian ke item beda), tetap di mode Move supaya bisa pilih slot lain

func _cancel_mode() -> void:
	if qty_edit != null:
		qty_edit.release_focus()
	mode = Mode.BROWSE
	move_from = -1
	menu_panel.visible = false
	confirm_panel.visible = false
	qty_panel.visible = false
	move_qty = 1
	_refresh()


# ---------- AKSI ITEM ----------
func _use_selected() -> void:
	var s = inventory.slots[selected_index]
	if s == null:
		return
	var item: ItemData = s.item
	if not item.can_use:
		return
	if item.orb_refill <= 0.0:
		print("Item ini tidak bisa dipakai")
		return
	get_tree().call_group("orb", "refill", item.orb_refill)
	inventory.remove_at(selected_index, 1)
	_glow_pending = true
	SaveManager.save_now()


func _drop_selected() -> bool:
	var s = inventory.slots[selected_index]
	if s == null or s.item.is_quest or not s.item.can_drop:
		return false
	inventory.remove_at(selected_index, s.amount)   # item langsung hilang
	SaveManager.save_now()
	return true


# ---------- TAMPILAN ----------
func toggle() -> void:
	visible = not visible
	GameState.sedang_inventory = visible
	mode = Mode.BROWSE
	move_from = -1
	menu_panel.visible = false
	confirm_panel.visible = false
	qty_panel.visible = false
	var p := _player()
	if p:
		p.velocity = Vector2.ZERO
	if not visible and _glow_pending:
		_glow_pending = false
		if p and p.has_method("glow_flash"):
			p.glow_flash(Color(1, 0.9, 0.3))
	if visible:
		selected_index = 0
	_refresh()


func _refresh() -> void:
	var n: int = mini(slot_nodes.size(), inventory.slots.size())
	for i in n:
		slot_nodes[i].set_slot(inventory.slots[i])
		slot_nodes[i].set_selected(visible and i == selected_index)
		slot_nodes[i].set_moving(mode == Mode.MOVE and i == move_from)
	_update_info()
	_sync_backdrop()
		
func _update_info() -> void:
	var s = inventory.slots[selected_index] if visible else null
	if s == null:
		info_panel.visible = false
		return
	info_icon.texture = s.item.icon
	info_name.text = s.item.display_name
	info_desc.text = s.item.description
	info_panel.visible = true
	_place_info()
	await get_tree().process_frame
	_place_info()

func _place_info() -> void:
	var vp := get_viewport().get_visible_rect().size
	info_panel.size = INFO_SIZE
	var x: float
	match INFO_SIDE:
		InfoSide.LEFT:
			x = INFO_MARGIN
		InfoSide.RIGHT:
			x = vp.x - INFO_SIZE.x - INFO_MARGIN
		_:
			x = (vp.x - INFO_SIZE.x) / 2.0
	var y := (vp.y - INFO_SIZE.y) / 2.0      # tengah layar secara vertikal
	info_panel.position = Vector2(x, y)

func _popup_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.3, 0.2, 1)
	style.set_corner_radius_all(6)
	style.set_border_width_all(1)
	style.border_color = Color(1, 1, 1, 0.5)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
	
func _build_close_button() -> void:
	close_button = Button.new()
	close_button.text = "X"
	close_button.focus_mode = Control.FOCUS_NONE   # supaya tombol interact tidak ikut menekannya
	close_button.add_theme_font_size_override("font_size", 10)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.3, 0.3, 0.2, 0.9)
	normal.set_corner_radius_all(6)
	normal.set_border_width_all(1)
	normal.border_color = Color(1, 1, 1, 0.5)

	var hover := normal.duplicate()
	hover.bg_color = Color(0.5, 0.3, 0.25, 0.95)   # kemerahan saat disentuh/hover

	close_button.add_theme_stylebox_override("normal", normal)
	close_button.add_theme_stylebox_override("hover", hover)
	close_button.add_theme_stylebox_override("pressed", hover)

	# Pojok kanan atas layar
	close_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_button.offset_left = -(CLOSE_SIZE + CLOSE_MARGIN)
	close_button.offset_right = -CLOSE_MARGIN
	close_button.offset_top = CLOSE_MARGIN
	close_button.offset_bottom = CLOSE_MARGIN + CLOSE_SIZE

	close_button.pressed.connect(_on_close_pressed)
	add_child(close_button)


func _on_close_pressed() -> void:
	if visible:
		toggle()    # toggle() sudah mereset mode dan menyembunyikan semua popup
