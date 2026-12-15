extends Node2D

## === KONFIGURASI ===
@export var follow_offset := Vector2(70, -110)   # x dipakai sebagai jarak ke belakang, y = tinggi di atas player
@export var follow_speed := 4.0                  # makin besar makin cepat menyusul
@export var bob_height := 6.0                    # tinggi naik-turun (pixel)
@export var bob_speed := 2.5                     # kecepatan naik-turun
@export var tilt_max := 0.15                     # kemiringan maksimal saat bergerak (radian)
@export var drone_size := 1.0
## Centang kalau gambar aslinya menghadap kanan. Kosongkan kalau menghadap kiri.
@export var asset_menghadap_kanan := false
## Id quest yang harus selesai dulu sebelum drone muncul. Kosong = selalu muncul.
@export var quest_syarat: StringName = &"quest_drone"

@export_group("Mode Kerja")
## Posisi drone dari titik petak saat bekerja. Negatif Y = di atas petak.
@export var work_offset := Vector2(0, -90)
## Kecepatan menyusul saat menuju petak.
@export var work_speed := 6.0
@export var work_z_up := 0

@export_group("Efek Siram")
@export var drop_color := Color(0.4, 0.7, 1.0, 0.9)
@export var drop_amount := 14
@export var drop_lifetime := 0.55   # lama tiap tetes jatuh (detik)
@export var drop_gravity := 600.0   # makin besar jatuh makin cepat
@export var drop_size := 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _player: Node2D
var _time := 0.0
var _snapped := false   # true kalau sudah dipindah ke dekat player yang sekarang
var _work_pos := Vector2.INF   # INF = mode biasa (mengikuti player)

var _ditahan := false   # true = drone disembunyikan dulu walau quest sudah selesai

## Dipanggil dari skrip lain: sembunyikan drone sampai lepas_tahan() dipanggil.
func tahan() -> void:
	_ditahan = true
	visible = false
	_snapped = false

## Dipanggil dari skrip lain: drone boleh muncul (langsung loncat ke dekat player).
func lepas_tahan() -> void:
	_ditahan = false

func _ready() -> void:
	z_index = 1
	scale = Vector2.ONE * drone_size
	_time = randf() * TAU
	sprite.play("down")
	visible = false

## Dipanggil dari skrip lain: true kalau drone sudah aktif (quest syarat selesai).
func is_active() -> bool:
	return quest_syarat == &"" or GameState.quest_selesai(quest_syarat)

## Dipanggil dari skrip lain: drone terbang ke titik ini (posisi dunia).
func go_work(world_pos: Vector2) -> void:
	_work_pos = world_pos

## Dipanggil dari skrip lain: drone kembali mengikuti player.
func stop_work() -> void:
	_work_pos = Vector2.INF

var _drops: CPUParticles2D
var _water_token := 0

func _make_drops() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 8
	tex.height = 8

	_drops = CPUParticles2D.new()
	_drops.texture = tex
	_drops.emitting = false
	_drops.amount = drop_amount
	_drops.lifetime = drop_lifetime
	_drops.local_coords = false
	_drops.direction = Vector2(0, 1)
	_drops.spread = 12.0
	_drops.gravity = Vector2(0, drop_gravity)
	_drops.initial_velocity_min = 20.0
	_drops.initial_velocity_max = 60.0
	_drops.scale_amount_min = drop_size
	_drops.scale_amount_max = drop_size * 1.5
	_drops.color = drop_color
	_drops.position = Vector2(0, 14)
	_drops.show_behind_parent = true
	add_child(_drops)

## Dipanggil dari skrip lain: tetes air jatuh dari drone.
func water_fx(duration := 1.0) -> void:
	_water_token += 1
	var token := _water_token
	if _drops == null:
		_make_drops()
	await get_tree().create_timer(0.3).timeout   # tunggu drone sampai di atas petak
	if token != _water_token:
		return
	_drops.emitting = true
	await get_tree().create_timer(duration).timeout
	if token != _water_token:
		return
	_drops.emitting = false

func _process(delta: float) -> void:
	# Drone belum aktif sebelum quest perbaikan selesai
	if _ditahan or (quest_syarat != &"" and not GameState.quest_selesai(quest_syarat)):
		visible = false
		_snapped = false
		_work_pos = Vector2.INF
		return
		
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		_snapped = false
		_work_pos = Vector2.INF
		if _player == null:
			visible = false
			return

	_time += delta

	# Player menghadap kanan kalau player_flip_h = true
	var player_kanan: bool = GameState.player_flip_h

	# Sprite ikut menoleh sesuai arah hadap player
	sprite.flip_h = (player_kanan != asset_menghadap_kanan)

	# Animasi ikut arah atas/bawah player
	var anim_target := "up" if GameState.player_facing == "up" else "down"
	if sprite.animation != anim_target:
		sprite.play(anim_target)
	
	# Saat bekerja dan player menghadap atas, drone di belakang player
	z_index = work_z_up if (_work_pos != Vector2.INF and anim_target == "up") else 1

	var speed := follow_speed
	var target: Vector2
	if _work_pos != Vector2.INF:
		# Mode kerja: melayang di atas petak
		target = _work_pos + work_offset
		speed = work_speed
	else:
		# Mode biasa: di belakang player, sisi berlawanan arah hadap
		var belakang := -1.0 if player_kanan else 1.0
		target = _player.global_position
		target.x += belakang * absf(follow_offset.x)
		target.y += follow_offset.y
	target.y += sin(_time * bob_speed) * bob_height

	if not _snapped:
		global_position = target
		rotation = 0.0
		_snapped = true
		visible = true
		return

	global_position = global_position.lerp(target, 1.0 - exp(-speed * delta))

	# Miring sedikit ke arah gerak
	var dx := target.x - global_position.x
	var tilt := clampf(dx * 0.005, -tilt_max, tilt_max)
	rotation = lerpf(rotation, tilt, 1.0 - exp(-8.0 * delta))
