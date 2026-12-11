extends Area2D

@export var respawn_offset: Vector2 = Vector2(0, 20)

var _player: Node2D = null
var _player_inside := false
var _charging := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	_player_inside = true
	if not _charging:
		body.request_bubble(self, "charge")


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = false
	_stop_charging()
	body.release_bubble(self)
	_player = null

func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside or _charging:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return

	get_viewport().set_input_as_handled()
	_start_charging()


func _start_charging() -> void:
	_charging = true
	GameState.intro_neko_selesai = true
	_player.release_bubble(self)
	SaveManager.set_checkpoint(global_position + respawn_offset)
	get_tree().call_group("orb", "set_charging", true)
	_player.set_charging(true)


func _stop_charging() -> void:
	if not _charging:
		return
	_charging = false
	get_tree().call_group("orb", "set_charging", false)
	if _player:
		_player.set_charging(false) 
