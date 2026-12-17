extends Node

enum Mode { LOOP, PING_PONG }

## Node yang berisi Marker2D sebagai rute (A, B, C, ... sesuai urutan anak).
@export var rute: Node2D
@export var mode: Mode = Mode.LOOP
## Kecepatan jalan (pixel per detik).
@export var speed := 60.0
## Seberapa halus mulai dan berhenti (pixel per detik kuadrat). Kecil = lebih halus/licin, besar = lebih sigap.
@export var akselerasi := 150.0
## Pengali kecepatan gerak vertikal layar. 0.5 = naik/turun setengah secepat horizontal.
@export var speed_y_scale := 1.0
## Lama berhenti di tiap titik (detik).
@export var tunggu := 1.0
## Centang kalau gambar asli NPC menghadap kanan. Kosongkan kalau menghadap kiri.
@export var asset_menghadap_kanan := false
## NPC berhenti kalau jarak ke player kurang dari ini (pixel). 0 = tidak pernah berhenti karena jarak.
@export var jarak_berhenti := 30.0
## Seberapa cepat gerak slime menyala/mati (makin besar makin cepat).
@export var shader_halus := 6.0

var _npc: Node2D
var _sprite: AnimatedSprite2D
var _points: Array[Vector2] = []
var _idx := 0
var _dir := 1
var _wait := 0.0
var _facing := "down"
var _player: Node2D
var _vel := Vector2.ZERO
var _pernah_gerak := false
var _moving_amt := 0.0


func _ready() -> void:
	_npc = get_parent() as Node2D
	if _npc == null:
		push_warning("npc_walker: harus jadi anak NPC")
		set_physics_process(false)
		return
	_sprite = _npc.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

	if rute != null:
		for c in rute.get_children():
			if c is Node2D:
				_points.append(c.global_position)
	if _points.size() < 2:
		push_warning("npc_walker: rute butuh minimal 2 titik")
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	var desired := Vector2.ZERO   # kecepatan yang diinginkan
	var dir := Vector2.ZERO
	var berhenti := GameState.sedang_dialog

	if not berhenti and jarak_berhenti > 0.0:
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player != null \
				and _npc.global_position.distance_to(_player.global_position) < jarak_berhenti:
			berhenti = true

	if not berhenti and _wait > 0.0:
		_wait -= delta
		berhenti = true

	if not berhenti:
		var target := _points[_idx]
		var to := target - _npc.global_position
		var ys := maxf(speed_y_scale, 0.01)
		# Hitung arah di ruang yang sudah disesuaikan, supaya jalannya lurus ke titik
		var to_adj := Vector2(to.x, to.y / ys)
		var dist := to_adj.length()

		# Sampai kalau sudah sangat dekat DAN sudah pelan. Tanpa lompat posisi.
		if dist <= 2.0 and _vel.length() < 20.0:
			_vel = Vector2.ZERO
			_advance()
			_wait = tunggu
			_set_anim(false)
			return

		dir = to_adj / dist
		# Mulai mengerem lebih awal (60% akselerasi), dan jangan terlalu pelan di ujung
		var brake := maxf(akselerasi, 1.0) * 0.6
		var sp := minf(speed, sqrt(2.0 * brake * dist))
		sp = maxf(sp, minf(speed, 12.0))
		desired = Vector2(dir.x, dir.y * ys) * sp

	_vel = _vel.move_toward(desired, maxf(akselerasi, 1.0) * delta)
	_npc.global_position += _vel * delta

	if desired != Vector2.ZERO:
		_update_facing(dir)
	var bergerak := _vel.length() > 5.0
	_set_anim(bergerak)
	_kirim_ke_shader(delta, bergerak)
	

func _advance() -> void:
	var n := _points.size()
	if mode == Mode.LOOP:
		_idx = (_idx + 1) % n
	else:
		_idx += _dir
		if _idx >= n or _idx < 0:
			_dir = -_dir
			_idx += 2 * _dir


func _update_facing(dir: Vector2) -> void:
	if _sprite == null:
		return
	# Batas 0.15 supaya tidak berkedip kiri/kanan saat jalan hampir lurus vertikal
	if absf(dir.x) > 0.15:
		_sprite.flip_h = (dir.x > 0.0) != asset_menghadap_kanan
	if dir.y < -0.01:
		_facing = "up"
	elif dir.y > 0.01:
		_facing = "down"


func _set_anim(moving: bool) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var frames := _sprite.sprite_frames

	if moving:
		_pernah_gerak = true
		var arah := "up" if _facing == "up" else "down"
		var nama := ""
		if frames.has_animation(arah):
			nama = arah
		elif frames.has_animation("walk_" + arah):
			nama = "walk_" + arah
		if nama == "":
			return
		if _sprite.animation != nama:
			_sprite.play(nama)
		elif not _sprite.is_playing():
			_sprite.play(nama)
	else:
		if _pernah_gerak:
			# Pertahankan animasi terakhir: berhenti di frame pertama
			if _sprite.is_playing():
				_sprite.pause()
				_sprite.frame = 0
		else:
			# Belum pernah gerak: pakai idle
			var nama := ""
			if frames.has_animation("idle"):
				nama = "idle"
			elif frames.has_animation("idle_" + _facing):
				nama = "idle_" + _facing
			if nama != "" and _sprite.animation != nama:
				_sprite.play(nama)

func _kirim_ke_shader(delta: float, bergerak: bool) -> void:
	if _sprite == null:
		return
	var mat := _sprite.material as ShaderMaterial
	if mat == null:
		return
	var target := 1.0 if bergerak else 0.0
	_moving_amt = move_toward(_moving_amt, target, shader_halus * delta)
	mat.set_shader_parameter("moving", _moving_amt)
	
