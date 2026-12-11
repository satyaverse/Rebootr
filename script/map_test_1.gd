extends Node2D

@onready var player: Node2D = $world/player


func _ready() -> void:
	_place_player()


func _place_player() -> void:
	if GameState.spawn_point == "":
		return
	if has_node(GameState.spawn_point):
		player.global_position = get_node(GameState.spawn_point).global_position
	GameState.spawn_point = ""
