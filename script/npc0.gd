extends CharacterBody2D

@export var dialog: DialogData          # dialog intro (pertama kali)
@export var dialog_setelah_intro: DialogData   # dialog setelah intro selesai
@export var shop: ShopData              # diisi = NPC ini jadi merchant
@export var dialog_setelah_shop: DialogData    # dialog setelah toko ditutup (opsional)
@export var dialog_toko_terbuka: DialogData    # dialog saat toko sudah terbuka (opsional)
@export var quest: QuestData            # diisi = NPC ini jadi NPC quest
## Teks saat inventory penuh (quest tidak bisa dimulai / reward tidak muat).
@export var teks_penuh := "Inventory is full."
## Flag yang dinyalakan setelah dialog NPC ini selesai diputar. Kosong = tidak ada flag.
@export var flag_setelah_bicara := ""

@export var frames: SpriteFrames
@export var animasi_default: StringName = &"idle"

## Ikon reward yang muncul di atas kepala player.
@export var popup_height := 60.0
@export var popup_size := 24.0
@export var popup_time := 1.0

## Balik gambar NPC secara horizontal (hadap kiri/kanan).
@export var flip_h := false



@export_group("Jeda Hitam")
## Centang = setelah dialog quest selesai, layar hitam sebentar.
@export var jeda_hitam := false
@export var jeda_fade := 0.5
@export var jeda_tahan := 0.5
## Dialog yang diputar setelah layar terang kembali. Kosong = tanpa dialog.
@export var jeda_dialog: DialogData

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
## Material (shader) khusus NPC ini. Kosong = pakai material bawaan scene.
@export var material_sprite: Material

var player_dekat := false
var player: Node = null


func _ready() -> void:
	add_to_group("npc")
	add_to_group("shadeable")
	if frames:
		sprite.sprite_frames = frames
	sprite.play(animasi_default)
	sprite.flip_h = flip_h
	if material_sprite != null:
		sprite.material = material_sprite.duplicate()
	$AreaInteraksi.body_entered.connect(_on_body_entered)
	$AreaInteraksi.body_exited.connect(_on_body_exited)

func _dialog_aktif() -> DialogData:
	if shop != null and dialog_toko_terbuka != null and _toko_terbuka():
		return dialog_toko_terbuka
	if GameState.intro_neko_selesai and dialog_setelah_intro != null:
		return dialog_setelah_intro
	return dialog

func _ada_dialog() -> bool:
	return quest != null or _dialog_aktif() != null


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_dekat = true
		player = body
		if not GameState.sedang_dialog:
			player.request_bubble(self, "chat")


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_dekat = false
		body.release_bubble(self)
		player = null


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if not player_dekat or GameState.sedang_dialog or GameState.sedang_inventory or not _ada_dialog():
		return

	get_viewport().set_input_as_handled()
	mulai_dialog()


## Memutar satu DialogData lewat DialogBox. Mengembalikan false kalau tidak ada baris.
func _putar_dialog(d: DialogData) -> bool:
	if d == null:
		return false
	var data := []
	for b in d.baris:
		if b == null:
			continue
		data.append({"nama": b.nama, "teks": b.teks})
	if data.is_empty():
		return false
	DialogBox.mulai(data)
	await DialogBox.selesai
	return true


## Bisa dipanggil dari luar, misalnya dari script map0 saat new game.
func mulai_dialog() -> bool:
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return false

	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player != null:
		player.release_bubble(self)

	if quest != null:
		var sudah_selesai := GameState.quest_selesai(quest.id)   # kondisi sebelum interaksi ini
		await _mulai_quest()
		# Toko hanya terbuka kalau quest sudah selesai dari percakapan sebelumnya
		if shop != null and sudah_selesai and _toko_terbuka():
			await _buka_toko()
	else:
		var d := _dialog_aktif()
		if d == null:
			return false
		var ada := await _putar_dialog(d)
		if not ada:
			return false
		if flag_setelah_bicara != "":
			GameState.set_flag(flag_setelah_bicara)

		if shop != null and _toko_terbuka():
			await _buka_toko()

	await get_tree().process_frame
	if player_dekat and player != null:
		player.request_bubble(self, "chat")
	return true


## Beri reward quest. Mengembalikan false kalau inventory tidak muat.
func _reward_muat() -> bool:
	if quest.item_reward == null:
		return true
	return InventoryUi.inventory.can_fit(quest.item_reward, quest.jumlah_reward)


func _beri_reward() -> void:
	if quest.item_reward != null:
		InventoryUi.inventory.add_item(quest.item_reward, quest.jumlah_reward)

## Ikon item naik pelan di atas kepala player, lalu memudar.
func _show_reward_popup(item: ItemData) -> void:
	if item == null or item.icon == null or player == null:
		return
	var spr := Sprite2D.new()
	spr.texture = item.icon
	var longest := maxf(item.icon.get_width(), item.icon.get_height())
	spr.scale = Vector2.ONE * (popup_size / longest)
	spr.z_index = 100
	get_tree().current_scene.add_child(spr)
	var start: Vector2 = player.global_position + Vector2(0, -popup_height)
	spr.global_position = start

	var tw := spr.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "global_position:y", start.y - 12.0, popup_time)
	tw.tween_property(spr, "modulate:a", 0.0, popup_time * 0.4).set_delay(popup_time * 0.6)
	tw.chain().tween_callback(spr.queue_free)

## Cek ruang reward dengan memperhitungkan item yang akan diserahkan.
func _ruang_setelah_serah(inv: Inventory) -> bool:
	var salinan := Inventory.new()
	salinan.from_data(inv.to_data())
	salinan.remove_item(quest.item_diminta.id, quest.jumlah_diminta)
	return salinan.can_fit(quest.item_reward, quest.jumlah_reward)

## Toko terbuka kalau tidak ada syarat, atau quest syaratnya sudah selesai.
func _toko_terbuka() -> bool:
	if shop == null:
		return false
	if shop.quest_buka_toko == null:
		return true
	return GameState.quest_selesai(shop.quest_buka_toko.id)

# True kalau semua syarat jual tier ini sudah tercapai untuk toko ini.
func _tier_ok(t: ShopTier) -> bool:
	if t.syarat_jual.is_empty():
		return false   # tier tanpa syarat dianggap belum selesai dibuat
	for r in t.syarat_jual:
		if r == null or r.item == null:
			continue
		if GameState.get_jual(shop.id, r.item.id) < r.jumlah:
			return false
	return true

# Tahap toko: 0 = baru terbuka, 1 = tier elemen 0 terbuka, 2 = tier elemen 1 juga, dst.
func _tahap_toko() -> int:
	if shop == null or shop.id == "":
		return 0
	var n := 0
	for t in shop.tiers:
		if t == null or not _tier_ok(t):
			break
		n += 1
	return n


# Dialog buka toko (sekali per tier), toko, lalu dialog tutup sesuai tahap.
func _buka_toko() -> void:
	var tahap := _tahap_toko()   # dihitung sebelum belanja

	# Dialog buka: hanya sekali, saat tier itu pertama kali terlihat
	if tahap > 0:
		var kunci := shop.id + "|tier" + str(tahap)
		if not GameState.has_flag(kunci):
			GameState.set_flag(kunci)
			await _putar_dialog(shop.tiers[tahap - 1].dialog_buka)

	await get_tree().process_frame
	ShopUi.open(shop)
	await ShopUi.closed

	# Dialog tutup: milik tahap saat toko dibuka
	var d: DialogData = shop.dialog_tutup if tahap == 0 else shop.tiers[tahap - 1].dialog_tutup
	if d == null:
		d = dialog_setelah_shop   # cadangan untuk merchant lama
	if d != null:
		await get_tree().process_frame
		await _putar_dialog(d)

func _dialog_penuh() -> void:
	DialogBox.mulai([{"nama": "", "teks": teks_penuh}])
	await DialogBox.selesai

# ---------------- QUEST ----------------

func _mulai_quest() -> void:
	var inv: Inventory = InventoryUi.inventory
	var status := GameState.get_quest_status(quest.id)

	if status == GameState.QuestStatus.BELUM:
		# Cek ruang dulu, supaya item quest tidak hilang kalau inventory penuh
		if quest.item_diberi != null and not inv.can_fit(quest.item_diberi, quest.jumlah_diberi):
			await _dialog_penuh()
			return
		await _putar_dialog(quest.dialog_tawaran)
		if quest.item_diberi != null:
			inv.add_item(quest.item_diberi, quest.jumlah_diberi)
			_show_reward_popup(quest.item_diberi)   # ikon item quest yang diterima
		# Tanpa item yang diminta (varian 3) = langsung selesai
		if quest.item_diminta == null:
			GameState.set_quest_status(quest.id, GameState.QuestStatus.SELESAI)
		else:
			GameState.set_quest_status(quest.id, GameState.QuestStatus.BERJALAN)

	elif status == GameState.QuestStatus.BERJALAN:
		var ada_biaya: bool = quest.item_biaya != null and quest.jumlah_biaya > 0
		var punya_item: bool = quest.item_diminta != null \
				and inv.has_item(quest.item_diminta.id, quest.jumlah_diminta)
		var punya_biaya: bool = not ada_biaya \
				or inv.has_item(quest.item_biaya.id, quest.jumlah_biaya)

		if punya_item and punya_biaya:
			# Cek ruang reward dulu (dihitung setelah item diminta diambil)
			if quest.item_reward != null and not _ruang_setelah_serah(inv):
				await _dialog_penuh()
				return
			inv.remove_item(quest.item_diminta.id, quest.jumlah_diminta)
			if ada_biaya:
				inv.remove_item(quest.item_biaya.id, quest.jumlah_biaya)
			_beri_reward()
			await _putar_dialog(quest.dialog_selesai)
			var tahan_drone: bool = jeda_hitam and quest.id == Drone.quest_syarat
			if tahan_drone:
				Drone.tahan()   # sembunyikan sebelum status berubah
			GameState.set_quest_status(quest.id, GameState.QuestStatus.SELESAI)
			if jeda_hitam:
				await get_tree().process_frame   # beri waktu DialogBox menutup dulu
				await SceneTransition.blackout(jeda_fade, jeda_tahan)
				if tahan_drone:
					Drone.lepas_tahan()
				if jeda_dialog != null:
					await get_tree().process_frame
					await _putar_dialog(jeda_dialog)
			_show_reward_popup(quest.item_reward)   # ikon reward, hanya saat quest selesai
		else:
			if punya_item and not punya_biaya:
				print("Biaya belum cukup")
			await _putar_dialog(quest.dialog_berjalan)

	else:
		await _putar_dialog(quest.dialog_sesudah)
