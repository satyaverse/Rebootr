extends Area2D

@export var pickup_id: String = ""         # WAJIB unik per item di satu map
@export var item: ItemData
@export var amount: int = 1
@export var auto_pickup := false
@export var respawn_minutes := 5.0         # diabaikan untuk item quest
@export var world_size := 20.0
@export var sprite_lift := 0.5

@onready var sprite: Sprite2D = $Sprite2D

var _player: Node2D = null
var _key := ""


func _ready() -> void:
	if pickup_id == "":
		push_warning("Pickup Id kosong, item muncul lagi tiap map dimuat: " + str(get_path()))
	else:
		_key = SaveManager.pickup_key(self)
		if not SaveManager.pickup_available(_key, respawn_minutes * 60.0):
			queue_free()
			return

	_apply_sprite()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _apply_sprite() -> void:
	if item == null or item.icon == null:
		return
	var tex: Texture2D = item.icon
	sprite.texture = tex
	sprite.centered = true
	var longest := maxf(tex.get_width(), tex.get_height())
	var s := world_size / longest
	sprite.scale = Vector2.ONE * s
	sprite.position = Vector2(0, -tex.get_height() * s * sprite_lift)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	if auto_pickup:
		_collect()
	else:
		body.request_bubble(self, "finding")


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	body.release_bubble(self)
	_player = null


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or auto_pickup:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return
	get_viewport().set_input_as_handled()
	_collect()


func _collect() -> void:
	if item == null:
		return
	var sisa: int = InventoryUi.inventory.add_item(item, amount)
	if sisa == 0:
		if _key != "":
			SaveManager.mark_picked(_key, item.is_quest)
		else:
			SaveManager.save_now()
		if _player:
			_player.release_bubble(self)
		queue_free()
	else:
		amount = sisa
		print("Inventory penuh")
