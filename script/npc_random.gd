extends CharacterBody2D

## Daftar dialog. Tiap interaksi dipilih satu secara acak.
@export var dialog_acak: Array[DialogData] = []
## Flag yang dinyalakan setelah dialog NPC ini selesai diputar. Kosong = tidak ada flag.
@export var flag_setelah_bicara := ""

@export var frames: SpriteFrames
@export var animasi_default: StringName = &"idle"
## Balik gambar NPC secara horizontal (hadap kiri/kanan).
@export var flip_h := false
## Material (shader) khusus NPC ini. Kosong = pakai material bawaan scene.
@export var material_sprite: Material

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var player_dekat := false
var player: Node = null
var _terakhir := -1   # indeks dialog yang terakhir dipakai


func _ready() -> void:
	add_to_group("npc")
	add_to_group("shadeable")
	if frames:
		sprite.sprite_frames = frames
	sprite.play(animasi_default)
	sprite.flip_h = flip_h
	if material_sprite != null:
		sprite.material = material_sprite.duplicate()
	$AreaInteraksi.body_entered.connect(_on_body_entered)
	$AreaInteraksi.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_dekat = true
		player = body
		if not GameState.sedang_dialog:
			player.request_bubble(self, "chat")


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_dekat = false
		body.release_bubble(self)
		player = null


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if not player_dekat or GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _pilih_dialog() == null:
		return
	get_viewport().set_input_as_handled()
	mulai_dialog()


# Pilih satu dialog acak yang barisnya tidak kosong, hindari yang sama dua kali berturut-turut.
func _pilih_dialog() -> DialogData:
	var kandidat: Array[int] = []
	for i in dialog_acak.size():
		var d := dialog_acak[i]
		if d != null and not d.baris.is_empty():
			kandidat.append(i)
	if kandidat.is_empty():
		return null
	if kandidat.size() > 1:
		kandidat.erase(_terakhir)
	_terakhir = kandidat[randi() % kandidat.size()]
	return dialog_acak[_terakhir]


func _putar_dialog(d: DialogData) -> bool:
	if d == null:
		return false
	var data := []
	for b in d.baris:
		if b == null:
			continue
		data.append({"nama": b.nama, "teks": b.teks})
	if data.is_empty():
		return false
	DialogBox.mulai(data)
	await DialogBox.selesai
	return true


func mulai_dialog() -> bool:
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return false
	var d := _pilih_dialog()
	if d == null:
		return false

	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player != null:
		player.release_bubble(self)

	var ada := await _putar_dialog(d)
	if ada and flag_setelah_bicara != "":
		GameState.set_flag(flag_setelah_bicara)

	await get_tree().process_frame
	if player_dekat and player != null:
		player.request_bubble(self, "chat")
	return true
