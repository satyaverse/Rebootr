extends Area2D

## Judul panel mix.
@export var judul := "Lab"
## Buku resep global (recipe_book.tres). Pasang file yang sama di semua stasiun.
@export var buku: RecipeBook
## Resep tambahan khusus stasiun ini (opsional). Digabung dengan isi buku.
@export var resep_khusus: Array[RecipeData] = []

var _player: Node2D = null
var _open := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_process_unhandled_input(false)


func _exit_tree() -> void:
	if _open:
		MixUi.close()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	set_process_unhandled_input(true)
	if not _open:
		_player.request_bubble(self, "finding")


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	body.release_bubble(self)
	_player = null
	set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _open:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return
	get_viewport().set_input_as_handled()
	_buka()


func _buka() -> void:
	_open = true
	_player.release_bubble(self)

	var daftar: Array[RecipeData] = []
	if buku != null:
		daftar.append_array(buku.resep)
	daftar.append_array(resep_khusus)
	print("LAB: jumlah resep = ", daftar.size(), ", buku = ", buku)

	MixUi.closed.connect(_on_ui_closed, CONNECT_ONE_SHOT)
	MixUi.open(daftar, judul)


func _on_ui_closed() -> void:
	_open = false
	if _player != null:
		_player.request_bubble(self, "finding")
