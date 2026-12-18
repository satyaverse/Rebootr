extends Area2D

## Id petak. Diisi otomatis oleh farm_field.
@export var plot_id: String = ""
## Opsional: gambar tanah. Kalau kosong, pakai Texture di node Sprite2D.
@export var empty_texture: Texture2D
## true = setelah panen tanah tertutup lagi.
@export var reset_soil_on_harvest := false
## Lama siram berlaku (menit waktu bermain).
@export var water_minutes := 2.0
## Warna tanah saat basah.
@export var wet_color := Color(0.65, 0.65, 0.65)
## Posisi menu dari titik petak (layar). Negatif Y = di atas petak.
@export var menu_offset := Vector2(0, -60)
@export var menu_font_size := 14
@export var shader_from_stage := 1

## Ikon hasil panen yang muncul di atas kepala player.
@export var popup_height := 60.0
@export var popup_size := 24.0
@export var popup_time := 1.0

## Animasi tumbuh saat tahap naik (tahap 0 tidak dianimasikan).
@export var grow_anim_time := 0.5
@export var grow_start_scale := 0.3

const ACTIONS: Array[String] = ["plant", "water", "level"]
const LABELS := {"plant": "Plant", "water": "Water", "level": "Remove"}

@onready var sprite: Sprite2D = $Sprite2D          # tanah
@onready var crop_sprite: Sprite2D = $CropSprite   # tanaman

static var _rect_cache: Dictionary = {}

var _player: Node2D = null     # terisi hanya saat sensor player menyentuh petak ini
var _key := ""
var _tilled := false
var _crop: CropData = null     # null = tidak ada tanaman
var _ripe := false
var _bubble_on := false
var _timer_token := 0
var _crop_material: Material

# Menu
var _menu_open := false
var _menu_mode := "actions"    # "actions" atau "seeds"
var _menu_entries: Array = []  # tiap isi: {"text", "enabled", "id"}
var _menu_layer: CanvasLayer = null
var _menu_panel: PanelContainer = null
var _menu_labels: Array[Label] = []
var _menu_index := 0
var _menu_opened_ms := 0

var _grow_tween: Tween
var _last_stage := -1
var _crop_base_scale := Vector2.ONE


func _ready() -> void:
	if plot_id == "":
		plot_id = str(name)
	_key = SaveManager.farm_key(plot_id)
	if empty_texture != null:
		sprite.texture = empty_texture
	_crop_material = crop_sprite.material
	_crop_base_scale = crop_sprite.scale
	crop_sprite.centered = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	_refresh()
	set_process_unhandled_input(false)   # baru aktif saat sensor player menyentuh


func _exit_tree() -> void:
	if _menu_open:
		GameState.sedang_dialog = false


# Hitung ulang tampilan dari data save.
func _refresh() -> void:
	_timer_token += 1   # batalkan timer lama
	_crop = null
	_ripe = false

	var data: Dictionary = SaveManager.get_plot(_key)
	var seed_id: String = data.get("seed", "")
	# Save dengan benih tapi tanpa "tilled" tetap dianggap dicangkul
	_tilled = data.get("tilled", false) or seed_id != ""

	if seed_id != "":
		var seed_item := ItemDB.get_item(StringName(seed_id))
		if seed_item != null and seed_item.crop != null \
				and not seed_item.crop.stage_textures.is_empty():
			_crop = seed_item.crop
		else:
			push_warning("Data benih petak tidak valid: " + _key)

	sprite.visible = _tilled

	var wet_left := 0.0
	if _crop != null:
		wet_left = SaveManager.wet_left(_key)
	sprite.modulate = wet_color if wet_left > 0.0 else Color.WHITE

	if _crop == null:
		crop_sprite.texture = null
		_last_stage = -1
		if _grow_tween != null and _grow_tween.is_valid():
			_grow_tween.kill()
		crop_sprite.scale = _crop_base_scale
		_update_bubble()
		return

	var age := SaveManager.plot_age(_key)
	var stage := _crop.get_stage(age)
	_set_crop_texture(_crop.stage_textures[stage])
	_ripe = _crop.is_ripe(age)
	# Tahap awal tanpa shader, aktif mulai shader_from_stage
	var mat: Material = _crop.shader_material if _crop.shader_material != null else _crop_material
	crop_sprite.material = mat if stage >= shader_from_stage else null
	# Tunas (tahap 0) digambar di lapisan tanah
	crop_sprite.z_index = -1 if stage == 0 else 0

	# Animasi hanya kalau tahap NAIK selagi map terbuka, dan bukan tahap 0
	var grew := _last_stage >= 0 and stage > _last_stage and stage >= 1
	_last_stage = stage
	if grew:
		_play_grow_anim()
	elif _grow_tween == null or not _grow_tween.is_running():
		crop_sprite.scale = _crop_base_scale

	# Satu timer sekali jalan: tahap berikutnya atau tanah mengering.
	var wait := -1.0
	if wet_left > 0.0:
		wait = wet_left + 0.05
		if not _ripe:
			wait = minf(wait, _crop.seconds_to_next_stage(age))
	if wait > 0.0:
		get_tree().create_timer(wait).timeout.connect(_on_stage_timer.bind(_timer_token))
	_update_bubble()


# Titik bawah-tengah bagian gambar yang TERLIHAT berada di origin CropSprite.
func _set_crop_texture(tex: Texture2D) -> void:
	crop_sprite.texture = tex
	if tex == null:
		return
	var r: Rect2i
	if _rect_cache.has(tex):
		r = _rect_cache[tex]
	else:
		var img := tex.get_image()
		if img != null:
			r = img.get_used_rect()
		else:
			r = Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
		_rect_cache[tex] = r
	crop_sprite.offset = Vector2(
		-(r.position.x + r.size.x * 0.5),
		-(r.position.y + r.size.y))


# Tanaman membesar dari kecil ke ukuran asli, dengan efek membal.
func _play_grow_anim() -> void:
	if _grow_tween != null and _grow_tween.is_valid():
		_grow_tween.kill()
	crop_sprite.scale = _crop_base_scale * grow_start_scale
	_grow_tween = create_tween()
	_grow_tween.tween_property(crop_sprite, "scale", _crop_base_scale, grow_anim_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_stage_timer(token: int) -> void:
	if token != _timer_token:
		return
	_refresh()


# ---------------- SENSOR PLAYER ----------------

# Bubble muncul selama sensor player menyentuh petak ini dan menu tertutup.
func _update_bubble() -> void:
	var want := _player != null and not _menu_open
	if want and not _bubble_on:
		_player.request_bubble(self, "finding")
		_bubble_on = true
	elif not want and _bubble_on:
		if _player:
			_player.release_bubble(self)
		_bubble_on = false


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	_player = area.get_parent()
	set_process_unhandled_input(true)
	_update_bubble()


func _on_area_exited(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	_close_menu()
	if _bubble_on and _player:
		_player.release_bubble(self)
	_bubble_on = false
	_player = null
	set_process_unhandled_input(false)


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if _menu_open:
		_menu_input(event)
		return
	if _player == null:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return
	if not Drone.is_active():
		_dialog_tanpa_drone()
		get_viewport().set_input_as_handled()
		return
	if not _tilled:
		_till()
	elif _crop != null and _ripe:
		_try_harvest()
	else:
		_open_menu()
	get_viewport().set_input_as_handled()

# Dialog singkat saat player belum punya drone.
func _dialog_tanpa_drone() -> void:
	DialogBox.mulai([{"nama": "{nama}", "teks": "I don't have tools."}])

# ---------------- DRONE ----------------

var _drone_token := 0

# Drone terbang ke petak dan tinggal di sana (dipakai selama menu terbuka).
func _drone_go() -> void:
	_drone_token += 1
	Drone.go_work(global_position)


# Drone kembali mengikuti player.
func _drone_back() -> void:
	_drone_token += 1
	Drone.stop_work()


# Aksi cepat tanpa menu: drone maju sebentar, lalu kembali sendiri.
func _drone_quick(duration := 0.8) -> void:
	_drone_token += 1
	var token := _drone_token
	Drone.go_work(global_position)
	await get_tree().create_timer(duration).timeout
	if token == _drone_token:
		Drone.stop_work()

# ---------------- AKSI ----------------

func _till() -> void:
	_drone_quick()
	SaveManager.till_plot(_key)
	_refresh()


# Semua jenis benih di inventory (satu entri per jenis, urut sesuai slot).
func _get_seeds() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for s in InventoryUi.inventory.slots:
		if s != null and s.item.crop != null and not out.has(s.item):
			out.append(s.item)
	return out


func _has_seed() -> bool:
	for s in InventoryUi.inventory.slots:
		if s != null and s.item.crop != null:
			return true
	return false

func _can_plant(seed_item: ItemData) -> bool:
	if seed_item == null or seed_item.crop == null:
		return false
	var map_path := get_tree().current_scene.scene_file_path
	return seed_item.crop.can_plant_in(map_path)

func _try_plant(seed_item: ItemData) -> void:
	if seed_item == null:
		return
	if not _can_plant(seed_item):
		print("Benih ini tidak bisa ditanam di map ini")
		return
	if not InventoryUi.inventory.remove_item(seed_item.id, 1):
		print("Benih habis")
		return
	SaveManager.plant_crop(_key, seed_item.id)
	_refresh()


func _water() -> void:
	_drone_quick(1.4)
	Drone.water_fx(1.0)
	await get_tree().create_timer(0.6).timeout
	SaveManager.water_plot(_key, water_minutes * 60.0)
	_refresh()

# Level = ratakan tanah, kembali ke belum dicangkul.
func _level() -> void:
	SaveManager.clear_plot(_key, false)
	_refresh()


func _try_harvest() -> void:
	var hasil: ItemData = _crop.harvest_item
	if hasil == null:
		push_warning("Harvest Item belum diisi di CropData")
		return
	if not _has_room(hasil, _crop.harvest_amount):
		print("Inventory penuh")
		return
	_drone_quick()
	InventoryUi.inventory.add_item(hasil, _crop.harvest_amount)
	_show_harvest_popup(hasil)
	SaveManager.clear_plot(_key, not reset_soil_on_harvest)
	_refresh()


func _has_room(item: ItemData, amount: int) -> bool:
	var ruang := 0
	for s in InventoryUi.inventory.slots:
		if s == null:
			ruang += item.max_stack
		elif s.item == item:
			ruang += item.max_stack - s.amount
	return ruang >= amount


# Ikon hasil panen naik pelan di atas kepala player, lalu memudar.
func _show_harvest_popup(item: ItemData) -> void:
	if item.icon == null or _player == null:
		print("Popup batal: icon=", item.icon, " player=", _player)
		return
	var spr := Sprite2D.new()
	spr.texture = item.icon
	var longest := maxf(item.icon.get_width(), item.icon.get_height())
	spr.scale = Vector2.ONE * (popup_size / longest)
	spr.z_index = 100
	get_tree().current_scene.add_child(spr)
	var start := _player.global_position + Vector2(0, -popup_height)
	spr.global_position = start

	var tw := spr.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "global_position:y", start.y - 12.0, popup_time)
	tw.tween_property(spr, "modulate:a", 0.0, popup_time * 0.4).set_delay(popup_time * 0.6)
	tw.chain().tween_callback(spr.queue_free)


# ---------------- MENU ----------------

func _is_enabled(action: String) -> bool:
	match action:
		"plant":
			return _crop == null and _has_seed()
		"water":
			return _crop != null and not _ripe
		"level":
			return true
	return false


# Isi daftar menu sesuai mode: aksi, atau pilihan benih.
func _make_entries() -> void:
	_menu_entries.clear()
	if _menu_mode == "seeds":
		for s in _get_seeds():
			var nama := _seed_label(s)
			var jumlah := InventoryUi.inventory.count_item(s.id)
			_menu_entries.append({"text": "%s (%d)" % [nama, jumlah], "enabled": _can_plant(s), "id": s})
	elif _menu_mode == "confirm":
		_menu_entries.append({"text": "Remove?", "enabled": false, "id": "header"})
		_menu_entries.append({"text": "No", "enabled": true, "id": "no"})
		_menu_entries.append({"text": "Yes", "enabled": true, "id": "yes"})
	else:
		for a in ACTIONS:
			_menu_entries.append({"text": LABELS[a], "enabled": _is_enabled(a), "id": a})
			
	
# Nama yang tampil di daftar benih: nama hasil panen (Turnip), bukan nama benih (Seed Turnip).
func _seed_label(seed_item: ItemData) -> String:
	if seed_item.crop != null and seed_item.crop.harvest_item != null:
		var h := seed_item.crop.harvest_item
		if h.display_name != "":
			return h.display_name
	if seed_item.display_name != "":
		return seed_item.display_name
	return str(seed_item.id)

func _open_menu() -> void:
	_menu_mode = "actions"
	_menu_open = true
	_menu_opened_ms = Time.get_ticks_msec()
	GameState.sedang_dialog = true   # kunci player selama menu terbuka
	_drone_go()
	_update_bubble()
	_show_menu()


# Bangun ulang tampilan menu (dipanggil saat buka dan saat ganti mode).
func _show_menu() -> void:
	_destroy_menu_ui()
	_make_entries()
	_menu_index = 0
	for i in _menu_entries.size():
		if _menu_entries[i]["enabled"]:
			_menu_index = i
			break
	_build_menu()


func _destroy_menu_ui() -> void:
	if _menu_layer != null:
		_menu_layer.queue_free()
		_menu_layer = null
	_menu_panel = null
	_menu_labels.clear()


func _close_menu() -> void:
	if not _menu_open:
		return
	_menu_open = false
	_menu_mode = "actions"
	GameState.sedang_dialog = false
	_drone_back()
	_destroy_menu_ui()
	_menu_entries.clear()
	_update_bubble()


func _build_menu() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 50
	add_child(_menu_layer)

	var backdrop := Control.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_input)
	_menu_layer.add_child(backdrop)

	_menu_panel = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.08, 0.1, 0.92)
	st.border_color = Color(0.9, 0.9, 0.8)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(8)
	_menu_panel.add_theme_stylebox_override("panel", st)

	var box := VBoxContainer.new()
	_menu_panel.add_child(box)
	_menu_labels.clear()
	for i in _menu_entries.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", menu_font_size)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.custom_minimum_size = Vector2(0, 28)   # area ketuk lebih tinggi untuk jari
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.gui_input.connect(_on_label_input.bind(i))
		box.add_child(l)
		_menu_labels.append(l)
	_menu_layer.add_child(_menu_panel)
	_refresh_menu()

	# Letakkan di atas petak (koordinat layar), jaga tetap di dalam layar
	_menu_panel.reset_size()
	var sz := _menu_panel.get_combined_minimum_size()
	var vp := get_viewport_rect().size
	_menu_panel.position = ((vp - sz) / 2.0).round() + Vector2(60, 0)
	


func _refresh_menu() -> void:
	for i in _menu_entries.size():
		var l := _menu_labels[i]
		l.text = ("> " if i == _menu_index else "   ") + _menu_entries[i]["text"]
		if not _menu_entries[i]["enabled"]:
			l.modulate = Color(1, 1, 1, 0.35)
		elif i == _menu_index:
			l.modulate = Color(1, 0.9, 0.3)
		else:
			l.modulate = Color.WHITE


func _menu_move(dir: int) -> void:
	var n := _menu_entries.size()
	if n == 0:
		return
	for step in n:
		_menu_index = posmod(_menu_index + dir, n)
		if _menu_entries[_menu_index]["enabled"]:
			break
	_refresh_menu()


func _key_pressed(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.pressed \
			and not event.echo and event.keycode == keycode


func _menu_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up") or _key_pressed(event, KEY_W):
		_menu_move(-1)
	elif event.is_action_pressed("ui_down") or _key_pressed(event, KEY_S):
		_menu_move(1)
	elif event.is_action_pressed("interact"):
		_menu_confirm()
	elif event.is_action_pressed("ui_cancel"):
		_menu_cancel()
	else:
		return
	get_viewport().set_input_as_handled()

func _on_label_input(event: InputEvent, i: int) -> void:
	if not _menu_open or i >= _menu_entries.size():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _menu_entries[i]["enabled"]:
			return
		_menu_index = i
		_menu_confirm()


func _on_backdrop_input(event: InputEvent) -> void:
	if not _menu_open:
		return
	if Time.get_ticks_msec() - _menu_opened_ms < 300:
		return   # abaikan klik sisa dari tombol interact yang baru membuka menu
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_menu_cancel()

func _menu_cancel() -> void:
	if _menu_mode == "seeds" or _menu_mode == "confirm":
		_menu_mode = "actions"   # kembali ke menu aksi
		_show_menu()
	else:
		_close_menu()
		
func _menu_confirm() -> void:
	if _menu_entries.is_empty():
		return
	var e: Dictionary = _menu_entries[_menu_index]
	if not e["enabled"]:
		return

	# Daftar benih: tanam benih yang dipilih
	if _menu_mode == "seeds":
		var seed_item: ItemData = e["id"]
		_close_menu()
		_try_plant(seed_item)
		return

	# Konfirmasi Remove
	if _menu_mode == "confirm":
		if e["id"] == "yes":
			_close_menu()
			_level()
		else:
			_menu_mode = "actions"
			_show_menu()
		return

	# Menu aksi
	match e["id"]:
		"plant":
			_menu_mode = "seeds"   # buka daftar benih
			_show_menu()
		"water":
			_close_menu()
			_water()
		"level":
			_menu_mode = "confirm"   # tanya dulu sebelum menghapus
			_show_menu()
