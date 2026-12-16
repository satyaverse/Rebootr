extends Node2D

## SpriteFrames bubble (isi di Inspector).
@export var frames: SpriteFrames
## Ukuran tambahan (dikalikan dengan scale di Transform).
@export var bubble_size := 1.0
## Geser posisi sprite dari titik node ini.
@export var sprite_offset := Vector2.ZERO
## Nyalakan/matikan bubble tanpa menghapus node.
@export var aktif := true:
	set(v):
		aktif = v
		if is_node_ready():
			_terapkan()

@export_group("Animasi")
## Nama animasi saat bubble muncul. Kosong = lewati.
@export var anim_pop: StringName = &"pop"
## Nama animasi bubble chat (diputar berulang selama durasi chat).
@export var anim_chat: StringName = &"chat"
## Nama animasi saat bubble menghilang. Kosong = lewati.
@export var anim_hide: StringName = &"hide"

@export_group("Waktu")
## Lama bubble chat tampil setelah pop (detik).
@export var durasi_chat := 1.0
## Lama bubble hilang sebelum muncul lagi (detik).
@export var jeda_hilang := 1.0
## Tunda sebelum siklus pertama (detik). Beda tiap NPC supaya tidak muncul serentak.
@export var mulai_tunda := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _id := 0   # penanda siklus, supaya siklus lama berhenti kalau pengaturan berubah


func _ready() -> void:
	_terapkan()


func _terapkan() -> void:
	_id += 1
	var my_id := _id
	sprite.stop()
	sprite.visible = false

	if not aktif:
		return
	if frames != null:
		sprite.sprite_frames = frames
	if sprite.sprite_frames == null:
		push_warning("BubbleMarker: SpriteFrames belum diisi")
		return
	if not sprite.sprite_frames.has_animation(anim_chat):
		push_warning("BubbleMarker: animasi chat '%s' tidak ada" % anim_chat)
		return

	sprite.scale = Vector2.ONE * bubble_size
	sprite.position = sprite_offset
	_siklus(my_id)


func _siklus(my_id: int) -> void:
	if mulai_tunda > 0.0:
		await get_tree().create_timer(mulai_tunda).timeout
		if my_id != _id:
			return

	while my_id == _id:
		# 1. Pop muncul
		sprite.visible = true
		await _putar(anim_pop)
		if my_id != _id:
			return

		# 2. Bubble chat
		sprite.play(anim_chat)
		await get_tree().create_timer(durasi_chat).timeout
		if my_id != _id:
			return

		# 3. Hilang
		await _putar(anim_hide)
		if my_id != _id:
			return
		sprite.visible = false
		sprite.stop()

		# 4. Diam sebentar, lalu ulang
		await get_tree().create_timer(jeda_hilang).timeout


## Memutar satu animasi sekali dan menunggu sampai selesai (dihitung dari jumlah frame dan kecepatannya).
func _putar(nama: StringName) -> void:
	if nama == &"" or not sprite.sprite_frames.has_animation(nama):
		return
	sprite.play(nama)
	var total := 0.0
	for i in sprite.sprite_frames.get_frame_count(nama):
		total += sprite.sprite_frames.get_frame_duration(nama, i)
	var fps := sprite.sprite_frames.get_animation_speed(nama)
	if fps <= 0.0:
		return
	await get_tree().create_timer(total / fps).timeout
