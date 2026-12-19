extends CharacterBody2D

## === KONFIGURASI ===
@export var speed: float = 200.0
@export var acceleration: float = 800.0
@export var friction: float = 600.0
@export var low_health_speed_multiplier: float = 0.5  # 0.5 = setengah kecepatan

## Geser posisi player ke bawah saat spawn (pixel). Positif = turun.
@export var spawn_y_offset := 40.0
@export_group("Glow")
@export var glow_size := 0.6                    # 256 px x 0.6 = sekitar 154 px
@export var glow_offset := Vector2(0, -40)      # naik/turun dari titik player
@export var glow_time := 0.7                    # lama total efek
@export var glow_peak := 0.8                    # kecerahan puncak (0-1)


@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var charge_fx: AnimatedSprite2D = $ChargeFx
@onready var bubble: AnimatedSprite2D = $Bubble

## Jarak sensor dari titik player. Tanda tiap sumbu mengikuti arah hadap.
## Default menghadap kiri bawah, jadi nilai ini (positif) dibalik otomatis.
@export var front_offset := Vector2(100, 250)
@onready var front_sensor: Area2D = $FrontSensor

var speed_multiplier: float = 1.0
var input_dir: Vector2 = Vector2.ZERO
var facing: String = "down"  # "up" atau "down"
var is_sleeping: bool = false  # hanya true saat health orb habis
var is_sitting: bool = false
var _fx_id: int = 0
var placed_by_checkpoint := false
var _bubble_wanted := false
var _bubble_id := 0
var _bubble_sources: Array = []

var _sensor_pos := Vector2.INF   # cache supaya posisi hanya diubah saat berganti arah

var _glow: Sprite2D
var _glow_tween: Tween

func _ready() -> void:
	add_to_group("player") 
	front_sensor.add_to_group("front_sensor")
	placed_by_checkpoint = SaveManager.apply_to(self)
	
	if placed_by_checkpoint:
		global_position.y += spawn_y_offset
	
	_release_all_inputs()
	if GameState.player_facing != "":
		facing = GameState.player_facing
		anim.flip_h = GameState.player_flip_h
		anim.play("idle_" + facing if anim.sprite_frames.has_animation("idle_" + facing) else "walk_" + facing)
	
	# TES SEMENTARA: hapus blok ini setelah selesai tes
	var turnip := ItemDB.get_item(&"turnip")
	if turnip != null:
		InventoryUi.inventory.add_item(turnip, 20)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	
	var corn := ItemDB.get_item(&"seed_corn")
	if corn != null:
		InventoryUi.inventory.add_item(corn, 4)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
		
	var gk := ItemDB.get_item(&"greenhouse_key")
	if gk != null:
		InventoryUi.inventory.add_item(gk, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")	
		
	var cb := ItemDB.get_item(&"circuit_board")
	if cb != null:
		InventoryUi.inventory.add_item(cb, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	
	var pc := ItemDB.get_item(&"powercore")
	if pc != null:
		InventoryUi.inventory.add_item(pc, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	
	var bb := ItemDB.get_item(&"boo_berry")
	if bb != null:
		InventoryUi.inventory.add_item(bb, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	
	var nm := ItemDB.get_item(&"network_module")
	if nm != null:
		InventoryUi.inventory.add_item(nm, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
		
	var questturnip := ItemDB.get_item(&"quest_turnip")
	if questturnip != null:
		InventoryUi.inventory.add_item(questturnip, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")

	var aurum := ItemDB.get_item(&"aurum")
	if aurum != null:
		InventoryUi.inventory.add_item(aurum, 2000)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
		
	var ts := ItemDB.get_item(&"seed_tomato")
	if ts != null:
		InventoryUi.inventory.add_item(ts, 4)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	
	var drone := ItemDB.get_item(&"broken_drone")
	if drone != null:
		InventoryUi.inventory.add_item(drone, 1)
	else:
		push_warning("Item tidak ditemukan di ItemDB")
	_apply_spawn_offset.call_deferred()

# Dijalankan di akhir frame, setelah skrip map selesai menaruh player
# (checkpoint, portal, atau posisi awal). Jadi offset berlaku untuk semuanya.
func _apply_spawn_offset() -> void:
	global_position.y += spawn_y_offset
	
func _release_all_inputs() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	input_dir = Vector2.ZERO
	velocity = Vector2.ZERO

func set_charging(value: bool) -> void:
	_fx_id += 1
	var my_id := _fx_id

	if not value:
		charge_fx.visible = false
		charge_fx.stop()
		return

	# Tunggu bubble selesai (kalau masih tampil)
	while bubble.visible and my_id == _fx_id:
		await get_tree().process_frame
	if my_id != _fx_id:
		return

	charge_fx.visible = true
	charge_fx.play("charge")

func set_charge_full() -> void:
	_fx_id += 1
	var my_id := _fx_id
	charge_fx.play("full")
	await get_tree().create_timer(3.0).timeout
	if my_id != _fx_id:
		return   # player sudah keluar/masuk lagi, jangan sembunyikan
	charge_fx.visible = false
	
func set_sitting(value: bool) -> void:
	is_sitting = value
	if value:
		velocity = Vector2.ZERO  # berhenti seketika, tidak meluncur karena friction

func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set("player_pos", global_position)

func _physics_process(delta: float) -> void:
	_handle_input()
	_apply_movement(delta)
	_update_animation()
	move_and_slide()
	

func _handle_input() -> void:
	if is_sleeping or is_sitting or GameState.sedang_dialog or GameState.sedang_inventory:
		input_dir = Vector2.ZERO  # input diabaikan saat tidur
		return
	input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _apply_movement(delta: float) -> void:
	if input_dir != Vector2.ZERO:
		velocity = velocity.move_toward(input_dir * speed * speed_multiplier, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

func set_low_health(value: bool) -> void:
	speed_multiplier = low_health_speed_multiplier if value else 1.0

func _update_animation() -> void:
	if input_dir.x != 0.0:
		anim.flip_h = input_dir.x > 0.0
	# Arah hadap hanya berubah saat ada input atas/bawah (termasuk diagonal)
	if input_dir.y < 0.0:
		facing = "up"
	elif input_dir.y > 0.0:
		facing = "down"
	
	if input_dir.y < 0.0:
		facing = "up"
	elif input_dir.y > 0.0:
		facing = "down"
	_update_front_sensor()

	var target_anim: String
	if is_sleeping:
		target_anim = "sleep"
	elif is_sitting:
		target_anim = "sit"
	else:
		var state := "walk" if input_dir != Vector2.ZERO else "idle"
		target_anim = state + "_" + facing

		# Cadangan jika animasi idle belum dibuat
		if not anim.sprite_frames.has_animation(target_anim):
			target_anim = "walk_" + facing

	if anim.animation != target_anim:
		anim.play(target_anim)
		
	GameState.player_facing = facing
	GameState.player_flip_h = anim.flip_h

# Sensor interaksi mengikuti arah hadap player.
# flip_h = false berarti menghadap kiri, true berarti menghadap kanan.
func _update_front_sensor() -> void:
	var sx := 1.0 if anim.flip_h else -1.0
	var sy := -1.0 if facing == "up" else 1.0
	var target := Vector2(sx * front_offset.x, sy * front_offset.y)
	if target == _sensor_pos:
		return
	_sensor_pos = target
	front_sensor.position = target

func show_bubble(anim_name: String = "enter") -> void:
	if not bubble.sprite_frames.has_animation(anim_name):
		push_warning("Bubble: animasi '%s' tidak ada" % anim_name)
		return
	_bubble_wanted = true
	_bubble_id += 1
	var my_id := _bubble_id
	bubble.visible = true

	# Animasi muncul (pop) dulu kalau ada, lalu animasi aksinya
	if bubble.sprite_frames.has_animation("pop"):
		bubble.play("pop")
		await bubble.animation_finished
		if my_id != _bubble_id or not _bubble_wanted:
			return
	bubble.play(anim_name)


func hide_bubble() -> void:
	_bubble_wanted = false
	_bubble_id += 1
	if not bubble.visible:
		return
	if bubble.sprite_frames.has_animation("hide"):
		var my_id := _bubble_id
		bubble.play("hide")
		await bubble.animation_finished
		if my_id != _bubble_id:
			return   # sudah muncul lagi, jangan disembunyikan
	bubble.visible = false
	bubble.stop()

func request_bubble(source: Node, anim_name: String = "enter") -> void:
	_bubble_sources = _bubble_sources.filter(is_instance_valid)
	if source not in _bubble_sources:
		_bubble_sources.append(source)
	show_bubble(anim_name)


func release_bubble(source: Node) -> void:
	_bubble_sources.erase(source)
	_bubble_sources = _bubble_sources.filter(is_instance_valid)
	if _bubble_sources.is_empty():
		hide_bubble()	

	
## === DIPANGGIL DARI SKRIP LAIN ===

func fall_asleep() -> void:
	is_sleeping = true

func glow_flash(color: Color = Color(0.2, 1.0, 0.2)) -> void:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 256
		tex.height = 256

		_glow = Sprite2D.new()
		_glow.texture = tex
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_glow.material = mat
		_glow.z_index = 1
		add_child(_glow)

	_glow.position = glow_offset
	_glow.scale = Vector2.ONE * glow_size
	_glow.modulate = Color(color.r, color.g, color.b, 0.0)

	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_glow_tween = create_tween()
	_glow_tween.tween_property(_glow, "modulate:a", glow_peak, glow_time * 0.3)
	_glow_tween.tween_property(_glow, "modulate:a", 0.0, glow_time * 0.7)

#func wake_up() -> void:
#	is_sleeping = false
