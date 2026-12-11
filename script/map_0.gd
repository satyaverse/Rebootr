extends Node2D

## Centang kalau map ini ingin mengatur batas kamera sendiri
@export var override_camera_limit := false
@export var map_rect := Rect2i(-250, -200, 500, 400)
@export var map_title := ""

@onready var player: Node2D = $world/player
@onready var neko = $world/NPC

func _ready() -> void:
	# Dipanggil paling akhir supaya tidak tertimpa SaveManager di Player
	call_deferred("_place_player")

	_intro_neko()   # <- baru, tanpa await

	if not override_camera_limit:
		return  # biarkan batas bawaan di Player

	await get_tree().process_frame
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return

	var view := get_viewport_rect().size / camera.zoom
	var rect := Rect2(map_rect)

	if rect.size.x < view.x:
		var cx := rect.position.x + rect.size.x / 2.0
		camera.limit_left = int(cx - view.x / 2.0)
		camera.limit_right = int(cx + view.x / 2.0)
	else:
		camera.limit_left = int(rect.position.x)
		camera.limit_right = int(rect.end.x)

	if rect.size.y < view.y:
		var cy := rect.position.y + rect.size.y / 2.0
		camera.limit_top = int(cy - view.y / 2.0)
		camera.limit_bottom = int(cy + view.y / 2.0)
	else:
		camera.limit_top = int(rect.position.y)
		camera.limit_bottom = int(rect.end.y)

	camera.reset_smoothing()

func _intro_neko() -> void:
	if GameState.intro_neko_selesai:
		return

	InventoryUi.enabled = false

	await get_tree().create_timer(0.5).timeout

	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.placed_by_checkpoint:
		GameState.intro_neko_selesai = true
		InventoryUi.enabled = true
		return

	var berhasil := false
	var coba := 0
	while not berhasil and coba < 20:
		berhasil = await neko.mulai_dialog()
		if not berhasil:
			coba += 1
			await get_tree().create_timer(0.25).timeout

	if berhasil:
		GameState.intro_neko_selesai = true
		SaveManager.save_intro_flag()
	else:
		push_warning("Intro Neko gagal dimulai setelah %d percobaan" % coba)
	InventoryUi.enabled = true

func _place_player() -> void:
	if GameState.spawn_point == "":
		return
	if player == null:
		GameState.spawn_point = ""
		return
	if player.placed_by_checkpoint:
		GameState.spawn_point = ""
		return
	if has_node(GameState.spawn_point):
		player.global_position = get_node(GameState.spawn_point).global_position
	else:
		push_warning("Marker '%s' tidak ditemukan di map ini" % GameState.spawn_point)
	GameState.spawn_point = ""
