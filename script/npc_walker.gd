extends Node

enum Mode { LOOP, PING_PONG }

## Node yang berisi Marker2D sebagai rute (A, B, C, ... sesuai urutan anak).
@export var rute: Node2D
@export var mode: Mode = Mode.LOOP
## Kecepatan jalan (pixel per detik).
@export var speed := 60.0
## Pengali kecepatan gerak vertikal layar. 0.5 = naik/turun setengah secepat horizontal.
@export var speed_y_scale := 1.0
## Lama berhenti di tiap titik (detik).
@export var tunggu := 1.0
## Centang kalau gambar asli NPC menghadap kanan. Kosongkan kalau menghadap kiri.
@export var asset_menghadap_kanan := false
## NPC berhenti kalau jarak ke player kurang dari ini (pixel). 0 = tidak pernah berhenti karena jarak.
@export var jarak_berhenti := 30.0


var _npc: Node2D
var _sprite: AnimatedSprite2D
var _points: Array[Vector2] = []
var _idx := 0
var _dir := 1
var _wait := 0.0
var _facing := "down"
var _player: Node2D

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
	if GameState.sedang_dialog:
		_set_anim(false)
		return
	if jarak_berhenti > 0.0:
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player != null \
				and _npc.global_position.distance_to(_player.global_position) < jarak_berhenti:
			_set_anim(false)
			return
	if _wait > 0.0:
		_wait -= delta
		_set_anim(false)
		return

	var target := _points[_idx]
	var to := target - _npc.global_position
	var dir := to.normalized()
	var v := Vector2(dir.x, dir.y * speed_y_scale) * speed
	var step := v.length() * delta

	if to.length() <= step:
		_npc.global_position = target
		_advance()
		_wait = tunggu
		_set_anim(false)
		return

	_npc.global_position += v * delta
	_update_facing(dir)
	_set_anim(true)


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
	if absf(dir.x) > 0.01:
		_sprite.flip_h = (dir.x > 0.0) != asset_menghadap_kanan
	if dir.y < -0.01:
		_facing = "up"
	elif dir.y > 0.01:
		_facing = "down"


func _set_anim(moving: bool) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var nama := ("walk_" if moving else "idle_") + _facing
	if not _sprite.sprite_frames.has_animation(nama):
		if moving or not _sprite.sprite_frames.has_animation("idle"):
			return
		nama = "idle"
	if _sprite.animation != nama:
		_sprite.play(nama)
