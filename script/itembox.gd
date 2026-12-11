extends Area2D

## Id crate. Kosong = pakai nama node. Jangan rename setelah ada save.
@export var crate_id: String = ""
@export var slot_count := 30
@export var crate_title := "Crate"
## Isi awal crate (misalnya hadiah Aurum). Dipakai hanya kalau crate belum pernah disimpan.
@export var initial_items: Array[LootEntry] = []

var inventory: Inventory
var _key := ""
var _player: Node2D = null
var _bubble_on := false
var _open := false


func _ready() -> void:
	if crate_id == "":
		crate_id = str(name)
	_key = SaveManager.crate_key(crate_id)

	inventory = Inventory.new()
	inventory.size = slot_count
	if SaveManager.crates.has(_key):
		# Pernah disimpan: data save jadi sumber kebenaran (termasuk kalau sudah dikosongkan)
		inventory.from_data(SaveManager.get_crate(_key))
	else:
		# Belum pernah disimpan: isi dari Inspector
		_fill_initial()
	# Sambungkan SETELAH load, supaya load tidak dianggap perubahan
	inventory.inventory_changed.connect(_on_inventory_changed)

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_process_unhandled_input(false)


func _fill_initial() -> void:
	for e in initial_items:
		if e == null or e.item == null or e.amount <= 0:
			continue
		var sisa := inventory.add_item(e.item, e.amount)
		if sisa > 0:
			push_warning("Crate '%s': %s tidak muat (%d sisa). Tambah slot_count." % [crate_id, e.item.display_name, sisa])


func _exit_tree() -> void:
	if _open:
		ItemboxUi.close()

func _on_inventory_changed() -> void:
	SaveManager.set_crate(_key, inventory.to_data())


# ---------------- SENSOR PLAYER ----------------

func _update_bubble() -> void:
	var want := _player != null and not _open
	if want and not _bubble_on:
		_player.request_bubble(self, "finding")
		_bubble_on = true
	elif not want and _bubble_on:
		if _player:
			_player.release_bubble(self)
		_bubble_on = false


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	_player = area.get_parent()
	set_process_unhandled_input(true)
	_update_bubble()


func _on_area_exited(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	if _bubble_on and _player:
		_player.release_bubble(self)
	_bubble_on = false
	_player = null
	set_process_unhandled_input(false)


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _open:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return
	_open_ui()
	get_viewport().set_input_as_handled()


func _open_ui() -> void:
	_open = true
	_update_bubble()
	ItemboxUi.closed.connect(_on_ui_closed, CONNECT_ONE_SHOT)
	ItemboxUi.open(inventory, crate_title)


func _on_ui_closed() -> void:
	_open = false
	_update_bubble()
