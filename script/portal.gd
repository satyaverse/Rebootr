extends Area2D

@export_file("*.tscn") var target_scene: String
@export var target_spawn := ""
@export var target_name := ""
## Kosong = portal biasa. Terisi = terkunci sampai flag ini menyala (misal dari komputer).
@export var flag_syarat := ""
## Terkunci sampai quest ini selesai. Kosong = tanpa syarat quest. Boleh dipakai bersama flag.
@export var quest_syarat: QuestData
## Dialog yang diputar saat portal terkunci. Kosong = diam saja.
@export var dialog_terkunci: DialogData

var _player_inside := false
var _player: Node2D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _terbuka() -> bool:
	if flag_syarat != "" and not GameState.has_flag(flag_syarat):
		return false
	if quest_syarat != null and not GameState.quest_selesai(quest_syarat.id):
		return false
	return true

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		_player = body
		body.show_bubble("enter")


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		body.hide_bubble()             # <- TEMPAT 2: bubble hilang saat keluar area
		_player = null

func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog:
		return
	if target_scene == "":
		push_warning("Portal '%s': Target Scene belum diisi" % name)
		return
	if not _terbuka():
		get_viewport().set_input_as_handled()
		_dialog_terkunci()
		return

	get_viewport().set_input_as_handled()
	_player_inside = false

	if _player:
		_player.hide_bubble()
	
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

	GameState.spawn_point = target_spawn
	SceneTransition.change_scene(target_scene, target_name)

func _dialog_terkunci() -> void:
	if dialog_terkunci == null:
		return
	var data := []
	for b in dialog_terkunci.baris:
		if b == null:
			continue
		data.append({"nama": b.nama, "teks": b.teks})
	if data.is_empty():
		return

	if _player:
		_player.hide_bubble()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

	DialogBox.mulai(data)
	await DialogBox.selesai

	await get_tree().process_frame
	if _player_inside and _player:
		_player.show_bubble("enter")
