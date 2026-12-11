extends Area2D

@export var dark_color: Color = Color(0.3, 0.3, 0.4)
@export var fade_time: float = 0.3

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.is_in_group("npc"):
		create_tween().tween_property(body, "modulate", dark_color, fade_time)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		create_tween().tween_property(body, "modulate", Color.WHITE, fade_time)
