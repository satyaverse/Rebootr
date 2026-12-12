extends Node

const SLOT_COUNT := 3
const FIRST_MAP := "res://scene/map_0.tscn"

# Slot yang sedang dipakai. 0 = belum ada slot dipilih (masih di main menu).
var current_slot: int = 0
var player_name: String = ""

# --- State LIVE (berubah bebas saat bermain) ---
var collected_pickups: Array = []
var pickup_times: Dictionary = {}
var farm_plots: Dictionary = {}   # key -> {"seed": id benih, "t": play_time saat tanam}

var crates: Dictionary = {}   # key crate -> isi inventory crate (Array)

# --- SNAPSHOT checkpoint (hanya berubah saat charge di checkpoint) ---
var saved_inventory: Array = []
var snapshot_collected: Array = []
var snapshot_times: Dictionary = {}
var snapshot_farm: Dictionary = {}

var snapshot_quests: Dictionary = {}
var snapshot_flags: Dictionary = {}

var snapshot_jual: Dictionary = {}

var snapshot_crates: Dictionary = {}

var has_checkpoint: bool = false
var scene_path: String = ""
var position: Vector2 = Vector2.ZERO

var respawning := false


# ---------------- SLOT ----------------

func _slot_path(n: int) -> String:
	return "user://save_%d.json" % n


func slot_exists(n: int) -> bool:
	return FileAccess.file_exists(_slot_path(n))


## Info ringkas slot untuk layar pilih slot. Tidak mengubah state.
func slot_info(n: int) -> Dictionary:
	var info := {"exists": false, "name": "", "play_time": 0.0}
	if not slot_exists(n):
		return info
	var f := FileAccess.open(_slot_path(n), FileAccess.READ)
	if f == null:
		return info
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		info["exists"] = true
		info["name"] = str(data.get("player_name", ""))
		info["play_time"] = float(data.get("play_time", 0.0))
	return info


## Pilih slot lalu muat isinya (kalau ada). Dipakai tombol Continue.
func select_slot(n: int) -> void:
	current_slot = n
	_reset_state()
	if slot_exists(n):
		_read_file()
		apply_inventory()

## Buat game baru di slot n (menimpa isi lama), lalu langsung tulis file.
func start_new_slot(n: int, new_name: String) -> void:
	current_slot = n
	if slot_exists(n):
		DirAccess.remove_absolute(_slot_path(n))
	_reset_state()
	player_name = new_name
	_write_file()


# ---------------- CHECKPOINT ----------------

## Dipanggil checkpoint saat charge berhasil. Di sini snapshot dibuat.
func set_checkpoint(pos: Vector2) -> void:
	has_checkpoint = true
	scene_path = get_tree().current_scene.scene_file_path
	position = pos
	_commit_snapshot()
	_write_file()


func _commit_snapshot() -> void:
	if InventoryUi and InventoryUi.inventory:
		saved_inventory = InventoryUi.inventory.to_data().duplicate(true)
	snapshot_collected = collected_pickups.duplicate(true)
	snapshot_times = pickup_times.duplicate(true)
	snapshot_farm = farm_plots.duplicate(true)
	snapshot_crates = crates.duplicate(true)
	snapshot_quests = GameState.quest_status.duplicate(true)
	snapshot_flags = GameState.flags.duplicate(true)
	snapshot_jual = GameState.jual_count.duplicate(true)


## Sengaja kosong: item tidak lagi tersimpan saat ambil/pakai/drop/pindah.
## Dibiarkan ada supaya pemanggil lama tidak error.
func save_now() -> void:
	pass


## Panggil saat karakter "mati" (orb habis).
func respawn() -> void:
	if respawning:
		return   # cegah respawn terpanggil ganda
	respawning = true

	GameState.sedang_inventory = false
	if InventoryUi.visible:
		InventoryUi.visible = false

	# Kembalikan semua ke kondisi checkpoint terakhir
	collected_pickups = snapshot_collected.duplicate(true)
	pickup_times = snapshot_times.duplicate(true)
	farm_plots = snapshot_farm.duplicate(true)
	crates = snapshot_crates.duplicate(true)
	GameState.quest_status = snapshot_quests.duplicate(true)
	GameState.flags = snapshot_flags.duplicate(true)
	GameState.jual_count = snapshot_jual.duplicate(true)
	if InventoryUi and InventoryUi.inventory:
		InventoryUi.inventory.from_data(saved_inventory.duplicate(true))

	GameState.spawn_point = ""
	GameState.orb_health = -1.0
	GameState.player_facing = ""
	GameState.player_flip_h = false

	var target := FIRST_MAP
	if has_checkpoint and scene_path != "":
		target = scene_path

	# Path yang sama juga memuat ulang scene, jadi reload_current_scene() tidak perlu
	SceneTransition.change_scene(target, "")


## Dipanggil player di _ready(). Mengembalikan true kalau posisi dipakai.
func apply_to(player: Node2D) -> bool:
	var was_respawning := respawning
	respawning = false   # respawn selesai begitu Player baru dimuat

	if not has_checkpoint:
		return false
	if get_tree().current_scene.scene_file_path != scene_path:
		return false
	if not was_respawning and GameState.spawn_point != "":
		return false   # masuk lewat portal: marker menang atas checkpoint
	player.global_position = position
	return true


## Hapus file slot yang sedang dipakai dan kosongkan state.
func clear_save() -> void:
	if current_slot > 0 and slot_exists(current_slot):
		DirAccess.remove_absolute(_slot_path(current_slot))
	_reset_state()


## Mengosongkan state di memori saja (file tidak disentuh).
func _reset_state() -> void:
	has_checkpoint = false
	scene_path = ""
	position = Vector2.ZERO
	player_name = ""

	saved_inventory = []
	snapshot_collected = []
	snapshot_times = {}
	snapshot_farm = {}
	snapshot_crates = {}
	snapshot_quests = {}
	GameState.quest_status = {}
	snapshot_flags = {}
	GameState.flags = {}
	snapshot_jual = {}
	GameState.jual_count = {}
	collected_pickups = []
	pickup_times = {}
	farm_plots = {}
	crates = {}
	if InventoryUi and InventoryUi.inventory:
		InventoryUi.inventory.from_data([])
	GameState.play_time = 0.0
	GameState.intro_neko_selesai = false


## Menulis SNAPSHOT ke disk, bukan state live.
func _write_file() -> void:
	if current_slot <= 0:
		return   # belum ada slot dipilih, jangan menulis apa pun
	var data := {
		"player_name": player_name,
		"scene_path": scene_path,
		"x": position.x,
		"y": position.y,
		"intro_neko_selesai": GameState.intro_neko_selesai,
		"inventory": saved_inventory,
		"collected_pickups": snapshot_collected,
		"pickup_times": snapshot_times,
		"farm_plots": snapshot_farm,
		"crates": snapshot_crates,
		"quests": snapshot_quests,
		"flags": snapshot_flags,
		"jual_count": snapshot_jual,
		"play_time": GameState.play_time,
	}
	var f := FileAccess.open(_slot_path(current_slot), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _read_file() -> void:
	if not slot_exists(current_slot):
		return
	var f := FileAccess.open(_slot_path(current_slot), FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		player_name = str(data.get("player_name", ""))
		saved_inventory = data.get("inventory", [])
		collected_pickups = data.get("collected_pickups", [])
		pickup_times = data.get("pickup_times", {})
		farm_plots = data.get("farm_plots", {})
		crates = data.get("crates", {})
		scene_path = data.get("scene_path", "")
		position = Vector2(data.get("x", 0.0), data.get("y", 0.0))
		has_checkpoint = scene_path != ""
		GameState.intro_neko_selesai = data.get("intro_neko_selesai", false)
		GameState.play_time = float(data.get("play_time", 0.0))
		# Data dari disk = kondisi checkpoint, jadi snapshot ikut diisi
		snapshot_collected = collected_pickups.duplicate(true)
		snapshot_times = pickup_times.duplicate(true)
		snapshot_farm = farm_plots.duplicate(true)
		snapshot_crates = crates.duplicate(true)
		snapshot_quests = data.get("quests", {})
		GameState.quest_status = snapshot_quests.duplicate(true)
		snapshot_flags = data.get("flags", {})
		GameState.flags = snapshot_flags.duplicate(true)
		snapshot_jual = data.get("jual_count", {})
		GameState.jual_count = snapshot_jual.duplicate(true)

func apply_inventory() -> void:
	if InventoryUi and InventoryUi.inventory and not saved_inventory.is_empty():
		InventoryUi.inventory.from_data(saved_inventory.duplicate(true))


func save_intro_flag() -> void:
	_write_file()


func pickup_key(node: Node) -> String:
	return get_tree().current_scene.scene_file_path + "|" + node.pickup_id


func pickup_available(key: String, respawn_seconds: float) -> bool:
	if key in collected_pickups:
		return false
	if pickup_times.has(key):
		var elapsed: float = GameState.play_time - float(pickup_times[key])
		if elapsed < 0.0:
			pickup_times.erase(key)   # pengaman untuk save lama
			return true
		if elapsed < respawn_seconds:
			return false
		pickup_times.erase(key)
	return true


func mark_picked(key: String, is_quest: bool) -> void:
	if is_quest:
		if key not in collected_pickups:
			collected_pickups.append(key)
	else:
		pickup_times[key] = GameState.play_time
	# Tidak menulis file: baru tersimpan saat checkpoint


# ---------------- FARMING ----------------

## Kunci petak = path map + id petak (sama polanya dengan pickup).
func farm_key(plot_id: String) -> String:
	return get_tree().current_scene.scene_file_path + "|" + plot_id


## Data tanaman di petak. Dictionary kosong = petak kosong.
func get_plot(key: String) -> Dictionary:
	return farm_plots.get(key, {})

## Cangkul petak: tanah terbuka, belum ada tanaman.
func till_plot(key: String) -> void:
	farm_plots[key] = {"tilled": true}


## Data tanam: g = detik tumbuh yang sudah terkumpul,
## l = waktu terakhir "g" dihitung, w = waktu siram habis.
func plant_crop(key: String, seed_id: StringName) -> void:
	farm_plots[key] = {
		"tilled": true,
		"seed": str(seed_id),
		"g": 0.0,
		"l": GameState.play_time,
		"w": 0.0,
	}
	# Tidak menulis file: baru tersimpan saat checkpoint


## Siram: kunci dulu pertumbuhan sampai sekarang, lalu perpanjang masa basah.
func water_plot(key: String, seconds: float) -> void:
	if not farm_plots.has(key) or not farm_plots[key].has("seed"):
		return
	var now := GameState.play_time
	var d: Dictionary = farm_plots[key]
	d["g"] = plot_age(key)
	d["l"] = now
	d["w"] = now + seconds
	farm_plots[key] = d


## Setelah panen atau Level. keep_tilled = true: tanah tetap terbuka.
func clear_plot(key: String, keep_tilled: bool = true) -> void:
	if keep_tilled:
		farm_plots[key] = {"tilled": true}
	else:
		farm_plots.erase(key)


## Umur tanaman (detik). Hanya bertambah selama masa siram.
func plot_age(key: String) -> float:
	var d: Dictionary = farm_plots.get(key, {})
	if not d.has("seed"):
		return 0.0
	var now := GameState.play_time
	if not d.has("l"):
		# Save lama (sebelum ada siram): tumbuh terus tanpa siram
		return maxf(now - float(d.get("t", now)), 0.0)
	var wet_end := float(d.get("w", 0.0))
	var start := float(d["l"])
	return float(d.get("g", 0.0)) + maxf(minf(now, wet_end) - start, 0.0)


## Sisa detik masa basah. 0 = kering.
func wet_left(key: String) -> float:
	var d: Dictionary = farm_plots.get(key, {})
	return maxf(float(d.get("w", 0.0)) - GameState.play_time, 0.0)

# ---------------- CRATE ----------------

func crate_key(crate_id: String) -> String:
	return get_tree().current_scene.scene_file_path + "|" + crate_id


## Isi crate (Array hasil Inventory.to_data()). Kosong = belum pernah diisi.
func get_crate(key: String) -> Array:
	return crates.get(key, [])


func set_crate(key: String, data: Array) -> void:
	crates[key] = data.duplicate(true)
	# Tidak menulis file: baru tersimpan saat checkpoint

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_write_file()   # hanya snapshot, item yang belum di-checkpoint tidak ikut
