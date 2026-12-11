extends Node2D

@export_group("Pulse")
@export var pulse_speed: float = 2.0
@export var scale_min: float = 0.9
@export var scale_max: float = 1.15
@export var glow_alpha_min: float = 0.5
@export var glow_alpha_max: float = 1.0

@export_group("Size")
@export var core_size: float = 0.25   # 256px x 0.25 = 64px
@export var glow_size: float = 0.7

@export_group("Follow")
@export var side_offset: float = 25.0   # jarak orb ke kiri/kanan karakter
@export var faces_right_when_flipped: bool = true  # matikan kalau sisinya terbalik
@export var hide_when_facing_up: bool = true       # sembunyi saat terlihat punggung

@export_group("Health")
@export var max_health: float = 100.0
@export var duration_seconds: float = 600.0   # 10 menit
@export var color_full: Color = Color(0.2, 1.0, 0.2)
@export var color_half: Color = Color(1.0, 0.85, 0.1)
@export var color_low: Color = Color(1.0, 0.15, 0.15)
@export var charge_rate_percent: float = 10.0

@export_group("Sleep")
@export var restart_on_sleep: bool = true   # matikan kalau tidak mau restart
@export var restart_delay: float = 3.0      # detik animasi sleep sebelum restart

@onready var core: Sprite2D = $Core
@onready var glow: Sprite2D = $Glow
@onready var _sprite: AnimatedSprite2D = get_parent().get_node("AnimatedSprite2D")


var _time := 0.0
var health: float
var _stage := -1
var _color: Color
var _is_asleep := false
var _is_charging := false
var _full_notified := false

func _ready() -> void:
	add_to_group("orb")
	health = max_health if GameState.orb_health <= 0.0 else GameState.orb_health

	# Texture dibuat lewat kode, tidak perlu file gambar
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

	# Dijalankan setelah karakter selesai memproses frame ini,
	# supaya orb tidak telat satu frame dari flip_h
	process_priority = 100
	process_physics_priority = 100

	_update_color()
	_update_follow()


func _process(delta: float) -> void:
	_time += delta

	# Health berkurang seiring waktu
	if _is_charging:
		# Isi bertahap
		health = min(health + (max_health * charge_rate_percent / 100.0) * delta, max_health)
		_update_color()
		
		if health >= max_health and not _full_notified:
			_full_notified = true
			var player := get_parent()
			if player.has_method("set_charge_full"):
				player.set_charge_full()
		# Bangunkan player begitu health mulai terisi
#		if _is_asleep and health > 0.0:
#			_wake_player()
		# Otomatis berhenti saat penuh
#		if health >= max_health:
#			_is_charging = false
#			_notify_charging(false)
	elif health > 0.0 and not GameState.sedang_inventory and not GameState.sedang_dialog:
		# Health berkurang seiring waktu
		health = max(health - (max_health / duration_seconds) * delta, 0.0)
		_update_color()
		if health == 0.0:
			_on_health_depleted()
	
	if not _is_asleep:
		GameState.orb_health = health   # simpan, supaya terbawa ke map baru
	
	# Orb hilang selama karakter tidur
	if _is_asleep:
		visible = false
		return
		
	# Ikut arah hadap karakter dan sembunyi saat menghadap atas
	_update_follow()

	# Denyut
	var t := (sin(_time * pulse_speed) + 1.0) * 0.5
	var s := lerpf(scale_min, scale_max, t)
	core.scale = Vector2.ONE * core_size * s
	glow.scale = Vector2.ONE * glow_size * s
	glow.modulate = Color(_color.r, _color.g, _color.b, lerpf(glow_alpha_min, glow_alpha_max, t))

func set_charging(value: bool) -> void:
	_is_charging = value
	_full_notified = false


#func _wake_player() -> void:
#	_is_asleep = false
#	var player := get_parent()
#	if player.has_method("wake_up"):
#		player.wake_up()


func _notify_charging(value: bool) -> void:
	var player := get_parent()
	if player.has_method("set_charging"):
		player.set_charging(value)
		
func _full_charging(value: bool) -> void:
	var player := get_parent()		
	if player.has_method("full_charging"):
		player.full_charging(value)

func _update_follow() -> void:
	# Pindah sisi mengikuti flip_h, langsung tanpa transisi
	var facing_right: bool = _sprite.flip_h
	if not faces_right_when_flipped:
		facing_right = not facing_right
	position.x = side_offset if facing_right else -side_offset

	# Sembunyikan saat karakter menghadap atas (terlihat punggung)
	var player := get_parent()
	visible = not (hide_when_facing_up and player.facing == "up")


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


func _update_color() -> void:
	var ratio := health / max_health

	var stage := 2
	if ratio <= 0.2:
		stage = 0
	elif ratio <= 0.5:
		stage = 1

	# Hanya berubah saat berpindah tahap, supaya ringan
	if stage == _stage:
		return
	_stage = stage

	match stage:
		0: _color = color_low
		1: _color = color_half
		2: _color = color_full

	var player := get_parent()
	if player.has_method("set_low_health"):
		player.set_low_health(stage == 0)
		
	core.modulate = _color


func _on_health_depleted() -> void:
	if _is_asleep:
		return
	_is_asleep = true
	visible = false

	var player := get_parent()
	if player.has_method("fall_asleep"):
		player.fall_asleep()

	if restart_on_sleep:
		await get_tree().create_timer(restart_delay).timeout
		if _is_asleep and is_inside_tree():
			set_process(false)   # hentikan orb lama agar tidak menimpa GameState
			SaveManager.respawn()

## Isi ulang health dan bangunkan karakter.
## Panggil dari skrip lain, misalnya: $Orb.refill()
func refill(amount: float = -1.0) -> void:
	if amount < 0.0:
		health = max_health
	else:
		health = min(health + amount, max_health)

	_stage = -1          # paksa warna dihitung ulang
	_update_color()

#	if _is_asleep and health > 0.0:
#		_is_asleep = false
#		var player := get_parent()
#		if player.has_method("wake_up"):
#			player.wake_up()
