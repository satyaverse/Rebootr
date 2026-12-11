extends Area2D

@export var respawn_offset: Vector2 = Vector2(0, 20)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	SaveManager.set_checkpoint(global_position + respawn_offset)
	get_tree().call_group("orb", "set_charging", true)
	body.set_charging(true)                 # tampilkan label
	body.set_sitting(true)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	get_tree().call_group("orb", "set_charging", false)
	body.set_charging(false)
	body.full_charging(false)
	body.set_sitting(false)
