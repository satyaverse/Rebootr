extends Node2D

@export_group("Warna")
@export var warna: Color = Color.WHITE

@export_group("Ukuran")
@export var core_size: float = 0.08    # 256px x 0.08 = sekitar 20px
@export var glow_size: float = 0.35    # 256px x 0.35 = sekitar 90px

@export_group("Denyut")
@export var pulse_speed: float = 1.5
@export var scale_min: float = 0.9
@export var scale_max: float = 1.15
@export var glow_alpha_min: float = 0.4
@export var glow_alpha_max: float = 1.0

@onready var core: Sprite2D = $Core
@onready var glow: Sprite2D = $Glow

var _time := 0.0


func _ready() -> void:
	# Fase acak supaya beberapa jamur tidak berdenyut serempak
	_time = randf() * TAU

	core.texture = _make_texture(0.7)   # tengah solid, tepi memudar
	glow.texture = _make_texture(0.0)   # memudar dari tengah ke tepi

	# Glow additive dan tidak terpengaruh gelapnya scene
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = glow_mat

	var core_mat := CanvasItemMaterial.new()
	core_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	core.material = core_mat

	core.modulate = warna
	core.scale = Vector2.ONE * core_size
	glow.scale = Vector2.ONE * glow_size


func _process(delta: float) -> void:
	_time += delta
	var t := (sin(_time * pulse_speed) + 1.0) * 0.5
	var s := lerpf(scale_min, scale_max, t)
	core.scale = Vector2.ONE * core_size * s
	glow.scale = Vector2.ONE * glow_size * s
	glow.modulate = Color(warna.r, warna.g, warna.b, lerpf(glow_alpha_min, glow_alpha_max, t))


func _make_texture(solid_until: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, solid_until, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])

	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex
