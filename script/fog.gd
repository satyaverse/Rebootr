extends CanvasLayer

@export_group("Tampilan")
@export var fog_color := Color(0.85, 0.87, 0.9, 1.0)
@export_range(0.0, 1.0) var density := 0.5
@export_range(0.0, 1.0) var threshold := 0.35
@export var tile_size := 1024.0

@export_group("Kecepatan")
@export var speed_a := Vector2(0.010, 0.004)
@export var speed_b := Vector2(-0.006, 0.008)

@onready var rect: ColorRect = $FogRect

var _mat: ShaderMaterial


func _ready() -> void:
	var src := rect.material as ShaderMaterial
	if src == null:
		push_warning("FogRect belum punya ShaderMaterial")
		set_process(false)
		return
	# Salinan sendiri per instance, supaya tidak bocor ke map lain
	_mat = src.duplicate() as ShaderMaterial
	rect.material = _mat
	_apply()


func _apply() -> void:
	_mat.set_shader_parameter("fog_color", fog_color)
	_mat.set_shader_parameter("density", density)
	_mat.set_shader_parameter("threshold", threshold)
	_mat.set_shader_parameter("tile_size", tile_size)
	_mat.set_shader_parameter("speed_a", speed_a)
	_mat.set_shader_parameter("speed_b", speed_b)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	_mat.set_shader_parameter("cam_pos", camera.get_screen_center_position())
	_mat.set_shader_parameter("cam_zoom", camera.zoom.x)
	_mat.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
