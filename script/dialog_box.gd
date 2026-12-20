extends CanvasLayer

signal selesai

@onready var label_nama: Label = $Panel/VBoxContainer/NamaNPC
@onready var teks: RichTextLabel = $Panel/VBoxContainer/IsiDialog

var _data: Array = []
var _index := 0


func _ready() -> void:
	visible = false
	var box: Control = $Panel/VBoxContainer
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.offset_left = 8     # margin kiri
	box.offset_right = -8   # margin kanan (harus negatif)
	box.offset_top = 4    # margin atas (positif = turun)
	teks.add_theme_constant_override("line_separation", -4)


func mulai(data: Array) -> void:
	if data.is_empty():
		return
	_data = data
	_index = 0
	GameState.sedang_dialog = true
	visible = true
	_tampilkan()


func _tampilkan() -> void:
	var baris = _data[_index]
	label_nama.text = _isi_nama(baris["nama"])
	teks.text = _isi_nama(baris["teks"])


func _isi_nama(t: String) -> String:
	var nama := SaveManager.player_name
	if nama == "":
		nama = "Player"
	return t.replace("{nama}", nama)


func tutup() -> void:
	visible = false
	GameState.sedang_dialog = false
	selesai.emit()


func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_index += 1
	if _index < _data.size():
		_tampilkan()
	else:
		tutup()
