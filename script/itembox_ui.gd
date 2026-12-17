extends CanvasLayer

signal closed

const SLOT_SCENE := preload("res://scene/slot.tscn")
const COLUMNS := 5
const SIDE_MARGIN := 24.0
const CRATE_OFFSET_Y := -170.0    # panel crate (kiri): negatif = naik, positif = turun
const PLAYER_OFFSET_Y := 0.0      # panel inventory (kanan)
const CLOSE_SIZE := 24.0
const CLOSE_MARGIN := 4.0
const MESSAGE_TIME := 1.5
const QTY_BIG_STEP := 10          # atas/bawah = tambah/kurang sebanyak ini
const QTY_START_MAX := false      # true = jumlah awal langsung maksimal, false = mulai dari 1

enum Pane { CRATE, PLAYER }
enum Mode { BROWSE, QUANTITY, MOVE }

var crate_inv: Inventory
var player_inv: Inventory
var crate_slots: Array = []
var player_slots: Array = []
var side: Pane = Pane.PLAYER
var index: int = 0
var mode: Mode = Mode.BROWSE

var _src_side: Pane = Pane.PLAYER   # asal item yang sedang dipindah
var _src_index: int = 0
var _move_qty: int = 1

var _root: Control
var _crate_title: Label
var _player_title: Label
var _crate_grid: GridContainer
var _player_grid: GridContainer
var _tip: PanelContainer
var _tip_label: Label
var _qty_panel: PanelContainer
var _qty_title: Label
var _qty_label: Label
var _qty_edit: LineEdit
var _qty := 1
var _qty_max := 1
var _msg := ""
var _msg_token := 0
var _opened_frame := -1
var _opened_ms := 0
var _tip_armed := false   # false = label nama disembunyikan sampai pemain menekan arah
var _backdrop: Control


func _ready() -> void:
	layer = 55
	visible = false

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var left := _build_side(true)
	_crate_title = left[0]
	_crate_grid = left[1]
	var right := _build_side(false)
	_player_title = right[0]
	_player_grid = right[1]

	_build_backdrop()   # di atas slot, di bawah popup
	_build_tip()
	_build_qty()
	_build_close_button()


# ---------------- BUILD UI ----------------

func _build_side(left: bool) -> Array:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ax := 0.0 if left else 1.0
	panel.anchor_left = ax
	panel.anchor_right = ax
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	var ox := SIDE_MARGIN if left else -SIDE_MARGIN
	panel.offset_left = ox
	panel.offset_right = ox
	var oy := CRATE_OFFSET_Y if left else PLAYER_OFFSET_Y
	panel.offset_top = oy
	panel.offset_bottom = oy
	panel.grow_horizontal = Control.GROW_DIRECTION_END if left else Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END if left else Control.GROW_DIRECTION_BOTH

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title.add_theme_constant_override("outline_size", 4)
	box.add_child(title)

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	box.add_child(grid)

	_root.add_child(panel)
	return [title, grid]


# Penangkap ketukan di luar popup jumlah. Hanya aktif saat mode QUANTITY.
func _build_backdrop() -> void:
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	_root.add_child(_backdrop)


func _build_tip() -> void:
	_tip = PanelContainer.new()
	_tip.add_theme_stylebox_override("panel", _popup_style())
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false

	_tip_label = Label.new()
	_tip_label.add_theme_font_size_override("font_size", 12)
	_tip.add_child(_tip_label)
	_root.add_child(_tip)


func _build_qty() -> void:
	_qty_panel = PanelContainer.new()
	_qty_panel.add_theme_stylebox_override("panel", _popup_style())
	_qty_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_qty_panel.visible = false

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty_panel.add_child(box)

	_qty_title = Label.new()
	_qty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_title.add_theme_font_size_override("font_size", 12)
	box.add_child(_qty_title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	row.add_child(_qty_button("-", _qty_step.bind(-1)))

	_qty_edit = LineEdit.new()
	_qty_edit.custom_minimum_size = Vector2(56, 28)
	_qty_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_qty_edit.max_length = 4
	_qty_edit.select_all_on_focus = true
	_qty_edit.add_theme_font_size_override("font_size", 14)
	_qty_edit.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	_qty_edit.text_changed.connect(_on_qty_text_changed)
	_qty_edit.text_submitted.connect(_on_qty_submitted)
	row.add_child(_qty_edit)

	_qty_label = Label.new()
	_qty_label.custom_minimum_size = Vector2(50, 0)
	_qty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_qty_label)

	row.add_child(_qty_button("+", _qty_step.bind(1)))

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row2)
	row2.add_child(_qty_button("Max", _qty_to_max))
	row2.add_child(_qty_button("Cancel", _cancel_quantity))
	row2.add_child(_qty_button("OK", _confirm_quantity))

	_root.add_child(_qty_panel)


func _qty_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(36, 28)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(callback)
	return b


func _build_close_button() -> void:
	var b := Button.new()
	b.text = "X"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 10)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.3, 0.3, 0.2, 0.9)
	normal.set_corner_radius_all(6)
	normal.set_border_width_all(1)
	normal.border_color = Color(1, 1, 1, 0.5)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.5, 0.3, 0.25, 0.95)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)

	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -(CLOSE_SIZE + CLOSE_MARGIN)
	b.offset_right = -CLOSE_MARGIN
	b.offset_top = CLOSE_MARGIN
	b.offset_bottom = CLOSE_MARGIN + CLOSE_SIZE
	b.pressed.connect(close)
	_root.add_child(b)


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


func _rebuild_grid(grid: GridContainer, nodes: Array, count: int, pane: Pane) -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	nodes.clear()
	for i in count:
		var slot = SLOT_SCENE.instantiate()
		grid.add_child(slot)
		nodes.append(slot)
		slot.tapped.connect(_on_slot_tapped.bind(pane, i))


# ---------------- BUKA / TUTUP ----------------

func open(crate: Inventory, title: String) -> void:
	if visible:
		return
	crate_inv = crate
	player_inv = InventoryUi.inventory
	_crate_title.text = title
	_player_title.text = "Inventory"
	_rebuild_grid(_crate_grid, crate_slots, crate_inv.size, Pane.CRATE)
	_rebuild_grid(_player_grid, player_slots, player_inv.size, Pane.PLAYER)

	side = Pane.CRATE
	index = 0
	mode = Mode.BROWSE
	_qty_panel.visible = false
	_backdrop.visible = false
	_msg = ""
	_tip_armed = true

	if not crate_inv.inventory_changed.is_connected(_refresh):
		crate_inv.inventory_changed.connect(_refresh)
	if not player_inv.inventory_changed.is_connected(_refresh):
		player_inv.inventory_changed.connect(_refresh)

	_opened_frame = Engine.get_process_frames()   # abaikan input di frame yang sama
	_opened_ms = Time.get_ticks_msec()            # abaikan klik sisa dari tombol interact
	GameState.sedang_dialog = true
	visible = true
	var p := get_tree().get_first_node_in_group("player")
	if p:
		p.velocity = Vector2.ZERO
	_refresh()


func close() -> void:
	if not visible:
		return
	_qty_edit.release_focus()
	visible = false
	mode = Mode.BROWSE
	_qty_panel.visible = false
	_backdrop.visible = false
	_tip.visible = false
	GameState.sedang_dialog = false
	if crate_inv != null and crate_inv.inventory_changed.is_connected(_refresh):
		crate_inv.inventory_changed.disconnect(_refresh)
	if player_inv != null and player_inv.inventory_changed.is_connected(_refresh):
		player_inv.inventory_changed.disconnect(_refresh)
	crate_inv = null
	_msg_token += 1
	closed.emit()


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Engine.get_process_frames() == _opened_frame:
		return

	if mode == Mode.QUANTITY:
		_input_quantity(event)
		return

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_inventory"):
		if mode == Mode.MOVE:
			_cancel_move()   # Esc/Tab saat pilih tujuan = batal pindah
		else:
			close()
		get_viewport().set_input_as_handled()
		return

	var d := _dir(event)
	if d != Vector2i.ZERO:
		_tip_armed = true
		_move_cursor(d)
		_refresh()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact"):
		if mode == Mode.MOVE:
			_do_move()
		else:
			_start_pick()
		get_viewport().set_input_as_handled()


func _input_quantity(event: InputEvent) -> void:
	var handled := true
	var dg := _typed_digit(event)
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_inventory"):
		_cancel_quantity()
	elif event.is_action_pressed("interact"):
		_confirm_quantity()
	elif dg >= 0:
		# digit pertama menggantikan angka yang tampil, lalu kolom memegang fokus
		_qty_edit.grab_focus()
		_qty_edit.text = str(dg)
		_qty_edit.caret_column = 1
		_on_qty_text_changed(_qty_edit.text)
	else:
		var d := _dir(event)
		if d.x != 0:
			_set_qty(_qty + d.x)
		elif d.y != 0:
			_set_qty(_qty - d.y * QTY_BIG_STEP)   # atas = tambah, bawah = kurang
		else:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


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


func _dir(event: InputEvent) -> Vector2i:
	if event.is_action_pressed("move_left"): return Vector2i(-1, 0)
	if event.is_action_pressed("move_right"): return Vector2i(1, 0)
	if event.is_action_pressed("move_up"): return Vector2i(0, -1)
	if event.is_action_pressed("move_down"): return Vector2i(0, 1)
	return Vector2i.ZERO


func _inv_of(p: Pane) -> Inventory:
	return crate_inv if p == Pane.CRATE else player_inv


func _row_of(i: int) -> int:
	return floori(float(i) / float(COLUMNS))


func _move_cursor(dir: Vector2i) -> void:
	var inv := _inv_of(side)
	var total := inv.size

	if dir.y != 0:
		var nv := index + dir.y * COLUMNS
		if nv >= 0 and nv < total:
			index = nv
		return

	# Horizontal: geser dalam baris, kalau mentok lompat ke grid sebelah
	var n := index + dir.x
	if n >= 0 and n < total and _row_of(n) == _row_of(index):
		index = n
		return

	var other_side: Pane
	var target_col: int
	if side == Pane.PLAYER and dir.x < 0:
		other_side = Pane.CRATE
		target_col = COLUMNS - 1
	elif side == Pane.CRATE and dir.x > 0:
		other_side = Pane.PLAYER
		target_col = 0
	else:
		return

	var other := _inv_of(other_side)
	var last_row := _row_of(other.size - 1)
	var row := mini(_row_of(index), last_row)
	index = mini(row * COLUMNS + target_col, other.size - 1)
	side = other_side


# ---------------- SENTUH / KLIK ----------------

# BROWSE: ketuk slot = pilih, ketuk lagi = mulai pindah.
# MOVE: ketuk slot = pindah kursor, ketuk lagi = pindahkan ke situ.
# Ketuk slot asal saat MOVE = batal.
func _on_slot_tapped(pane: Pane, i: int) -> void:
	if not visible or crate_inv == null:
		return
	if Time.get_ticks_msec() - _opened_ms < 300:
		return
	if mode == Mode.QUANTITY:
		return
	_tip_armed = true
	if pane == side and i == index:
		if mode == Mode.MOVE:
			_do_move()
		else:
			_start_pick()
	else:
		side = pane
		index = i
		_refresh()


# Ketuk di luar popup jumlah = batal. Kalau yang diketuk slot, kursor pindah ke slot itu.
func _on_backdrop_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var hit_side: int = -1
	var hit_index: int = -1
	for p in [Pane.CRATE, Pane.PLAYER]:
		var nodes: Array = crate_slots if p == Pane.CRATE else player_slots
		for i in nodes.size():
			if nodes[i].get_global_rect().has_point(event.position):
				hit_side = p
				hit_index = i
	_cancel_quantity()
	if hit_index >= 0:
		side = hit_side as Pane
		index = hit_index
		_tip_armed = true
		_refresh()


func _sync_backdrop() -> void:
	_backdrop.visible = visible and mode == Mode.QUANTITY


# ---------------- PINDAH ITEM ----------------

# Pilih item di slot terpilih: popup jumlah kalau lebih dari 1, lalu pilih tujuan.
func _start_pick() -> void:
	var s = _inv_of(side).slots[index]
	if s == null:
		return

	_src_side = side
	_src_index = index

	if s.amount <= 1:
		_transfer_item(1)
		return

	mode = Mode.QUANTITY
	_qty_max = s.amount
	_qty = _qty_max if QTY_START_MAX else 1
	_qty_title.text = "Move %s" % s.item.display_name
	_qty_panel.visible = true
	_refresh()
	_update_qty()
	
	
func _begin_move(amount: int) -> void:
	_move_qty = amount
	mode = Mode.MOVE
	_tip_armed = true
	_refresh()


func _cancel_move() -> void:
	mode = Mode.BROWSE
	side = _src_side
	index = _src_index
	_refresh()


func _do_move() -> void:
	if side == _src_side and index == _src_index:
		_cancel_move()   # ketuk/E di slot asal = batal
		return
	var from_inv := _inv_of(_src_side)
	var to_inv := _inv_of(side)
	if from_inv.slots[_src_index] == null:
		_cancel_move()
		return
	if from_inv.move_to(_src_index, to_inv, index, _move_qty):
		mode = Mode.BROWSE
		_refresh()
	else:
		_flash("Tidak bisa dipindah ke sini")

# ---------------- POPUP JUMLAH ----------------

func _set_qty(v: int) -> void:
	_qty = clampi(v, 1, _qty_max)
	_update_qty()


func _qty_step(d: int) -> void:
	if mode != Mode.QUANTITY:
		return
	_qty_edit.release_focus()
	_set_qty(_qty + d)


func _qty_to_max() -> void:
	if mode != Mode.QUANTITY:
		return
	_qty_edit.release_focus()
	_set_qty(_qty_max)


func _update_qty() -> void:
	_qty_label.text = "/ %d" % _qty_max
	_qty_edit.text = str(_qty)
	_qty_edit.caret_column = _qty_edit.text.length()
	_place_center(_qty_panel)
	_sync_backdrop()


func _on_qty_text_changed(t: String) -> void:
	var digits := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits == "":
		_qty_edit.text = ""
		return   # kosong sementara, nilai lama dipakai sampai ada angka
	_qty = clampi(int(digits), 1, _qty_max)
	var fixed := str(_qty)
	if _qty_edit.text != fixed:
		_qty_edit.text = fixed
		_qty_edit.caret_column = fixed.length()


func _on_qty_submitted(_t: String) -> void:
	_qty_edit.release_focus()
	if _qty_edit.text == "":
		_qty_edit.text = str(_qty)
	_confirm_quantity()


# OK: jumlah dipilih, lanjut pilih slot tujuan.
func _confirm_quantity() -> void:
	if mode != Mode.QUANTITY:
		return

	_qty_edit.release_focus()
	_qty_panel.visible = false
	mode = Mode.BROWSE
	_transfer_item(_qty)


func _cancel_quantity() -> void:
	_qty_edit.release_focus()
	mode = Mode.BROWSE
	_qty_panel.visible = false
	_refresh()


# ---------------- TAMPILAN ----------------

func _refresh() -> void:
	if not visible or crate_inv == null or player_inv == null:
		return
	_apply(crate_slots, crate_inv, Pane.CRATE)
	_apply(player_slots, player_inv, Pane.PLAYER)
	_update_info()
	_sync_backdrop()


func _apply(nodes: Array, inv: Inventory, p: Pane) -> void:
	var n: int = mini(nodes.size(), inv.slots.size())
	for i in n:
		var here: bool = p == side and i == index
		var is_src: bool = mode != Mode.BROWSE and p == _src_side and i == _src_index
		nodes[i].set_slot(inv.slots[i])
		nodes[i].set_selected(here)
		nodes[i].set_moving(is_src)


func _update_info() -> void:
	var text := ""
	if mode == Mode.QUANTITY:
		text = ""   # popup jumlah sedang tampil
	elif _msg != "":
		text = _msg
	elif mode == Mode.MOVE:
		text = "Moving"
	elif _tip_armed:
		var s = _inv_of(side).slots[index]
		if s != null:
			text = s.item.display_name
	if text == "":
		_tip.visible = false
		return
	_tip_label.text = text
	_tip.visible = true
	_place_above(_tip)
	await get_tree().process_frame   # ukuran label baru benar setelah 1 frame
	if visible and _tip.visible:
		_place_above(_tip)


func _place_above(panel: Control) -> void:
	if not visible:
		return
	var nodes: Array = crate_slots if side == Pane.CRATE else player_slots
	if index >= nodes.size():
		return
	var slot: Control = nodes[index]
	panel.reset_size()
	var vp := get_viewport().get_visible_rect().size
	var x := slot.global_position.x + (slot.size.x - panel.size.x) / 2.0
	var y := slot.global_position.y - panel.size.y + 8
	x = clampf(x, 0.0, maxf(vp.x - panel.size.x, 0.0))
	panel.position = Vector2(x, maxf(y, 0.0))


func _place_center(panel: Control) -> void:
	panel.reset_size()
	var vp := get_viewport().get_visible_rect().size
	panel.position = ((vp - panel.size) / 2.0).round()


func _flash(text: String) -> void:
	_msg = text
	_msg_token += 1
	_update_info()
	get_tree().create_timer(MESSAGE_TIME).timeout.connect(_clear_flash.bind(_msg_token))


func _clear_flash(token: int) -> void:
	if token != _msg_token:
		return
	_msg = ""
	if visible and crate_inv != null:
		_update_info()

func _transfer_item(amount: int) -> void:
	var from_inv := _inv_of(_src_side)
	var to_side := Pane.CRATE if _src_side == Pane.PLAYER else Pane.PLAYER
	var to_inv := _inv_of(to_side)

	var source = from_inv.slots[_src_index]
	if source == null:
		_refresh()
		return

	var item: ItemData = source.item

	# Pastikan seluruh jumlah bisa ditampung sebelum memindahkan.
	if not to_inv.can_fit(item, amount):
		_flash("Inventory Full")
		_refresh()
		return

	var remaining := amount

	# Prioritas pertama: stack dengan item sejenis.
	for i in to_inv.slots.size():
		var target = to_inv.slots[i]
		if target == null or target.item != item:
			continue

		var space: int = item.max_stack - target.amount
		var qty: int = mini(remaining, space)

		if qty > 0:
			from_inv.move_to(_src_index, to_inv, i, qty)
			remaining -= qty

		if remaining <= 0:
			break

	# Prioritas kedua: slot kosong.
	for i in to_inv.slots.size():
		if remaining <= 0:
			break
		if to_inv.slots[i] != null:
			continue

		var qty: int = mini(remaining, item.max_stack)
		from_inv.move_to(_src_index, to_inv, i, qty)
		remaining -= qty

	mode = Mode.BROWSE
	_refresh()
