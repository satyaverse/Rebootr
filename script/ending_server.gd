extends Area2D

# Tiga quest awal (power, circuit, network).
# Fase passkey baru muncul setelah semuanya selesai.
@export var quest_syarat: Array[QuestData] = []

# Quest ke-4 (passkey).
@export var quest_passkey: QuestData

# Dialog saat belum semua quest awal selesai.
@export var dialog_rusak: DialogData

# Dialog saat tiga quest awal selesai tapi quest passkey belum.
@export var dialog_passkey: DialogData

# Dialog saat semua quest selesai, diputar sebelum ending.
@export var dialog_ending: DialogData

# Scene ending. Kosong = hanya dialog.
@export_file("*.tscn") var ending_scene: String

# Flag perkembangan server (bisa diatur melalui Inspector).
@export_group("Server Flags")
@export var flag_rusak: String = "server_damaged"
@export var flag_passkey: String = "server_needs_passkey"
@export var flag_restored: String = "server_restored"

var _player: Node2D = null
var _bubble_on := false
var _busy := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_process_unhandled_input(false)


func _awal_selesai() -> bool:
	if quest_syarat.is_empty():
		return false

	for q in quest_syarat:
		if q == null or not GameState.quest_selesai(q.id):
			return false

	return true


func _passkey_selesai() -> bool:
	return quest_passkey != null and GameState.quest_selesai(quest_passkey.id)


# ---------------- SENSOR PLAYER ----------------

func _update_bubble() -> void:
	var want := _player != null and not _busy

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


# ---------------- INTERAKSI ----------------

func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _busy:
		return

	if not event.is_action_pressed("interact"):
		return

	if GameState.sedang_dialog or GameState.sedang_inventory:
		return

	if _player.is_sleeping:
		return

	get_viewport().set_input_as_handled()
	_interaksi()


func _interaksi() -> void:
	_busy = true
	_update_bubble()

	if not _awal_selesai():
		await _putar_dialog(dialog_rusak)
		GameState.set_flag(flag_rusak)

	elif not _passkey_selesai():
		await _putar_dialog(dialog_passkey)
		GameState.set_flag(flag_passkey)

	else:
		await _putar_dialog(dialog_ending)
		GameState.set_flag(flag_restored)

		if ending_scene != "" and ResourceLoader.exists(ending_scene):
			SceneTransition.change_scene(ending_scene, "")
			return

	await get_tree().process_frame
	_busy = false
	_update_bubble()

func _nyalakan(f: String) -> void:
	if f != "":
		GameState.set_flag(f)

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
