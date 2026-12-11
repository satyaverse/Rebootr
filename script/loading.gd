extends Control

@onready var progress_bar = $CenterContainer/VBoxContainer/ProgressBar

func _ready():
	progress_bar.value = 0
	await get_tree().process_frame
	load_game()

func load_game():
	var scene_path = "res://scene/main_menu.tscn"

	ResourceLoader.load_threaded_request(scene_path)

	var tween = create_tween()
	tween.tween_property(progress_bar, "value", 100, 2.0)

	# Beri kesempatan shader dan scene dirender
	await get_tree().process_frame

	while ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame

	await tween.finished

	var scene = ResourceLoader.load_threaded_get(scene_path)
	get_tree().change_scene_to_packed(scene)
