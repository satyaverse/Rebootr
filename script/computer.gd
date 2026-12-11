extends Area2D

@export var data: ComputerData
@export var bubble_name := "finding"

## Dialog yang diputar SEBELUM komputer terbuka. Kosong = langsung buka.
@export var dialog_sebelum: DialogData
## Dialog yang diputar SESUDAH komputer ditutup. Kosong = tidak ada.
@export var dialog_sesudah: DialogData

var _player_inside := false
var _player: Node2D = null
var _sibuk := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		_player = body
		if not _sibuk:
			body.show_bubble(bubble_name)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		body.hide_bubble()
		_player = null


func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside or _sibuk:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog:
		return
	if data == null:
		push_warning("Komputer '%s': Data belum diisi" % name)
		return

	get_viewport().set_input_as_handled()
	_mulai()


func _mulai() -> void:
	_sibuk = true
	if _player:
		_player.hide_bubble()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

	# 1. Dialog sebelum
	if await _putar_dialog(dialog_sebelum):
		await get_tree().process_frame

	# 2. Buka komputer, tunggu sampai ditutup
	ComputerUi.open(data)
	await ComputerUi.closed

	# 3. Dialog sesudah
	if dialog_sesudah != null:
		await get_tree().process_frame
		await _putar_dialog(dialog_sesudah)

	_sibuk = false
	await get_tree().process_frame
	if _player_inside and _player:
		_player.show_bubble(bubble_name)


## Memutar DialogData lewat DialogBox. Mengembalikan false kalau kosong.
func _putar_dialog(d: DialogData) -> bool:
	if d == null:
		return false
	var baris := []
	for b in d.baris:
		if b == null:
			continue
		baris.append({"nama": b.nama, "teks": b.teks})
	if baris.is_empty():
		return false
	DialogBox.mulai(baris)
	await DialogBox.selesai
	return true
