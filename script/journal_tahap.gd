class_name JournalTahap
extends Resource

enum StatusQuest { SUDAH_MULAI, SELESAI }
enum ModeSyarat { SEMUA, SALAH_SATU }

## Paragraf cerita untuk tahap ini. Tampil kalau syaratnya terpenuhi.
@export_multiline var teks := ""

@export_group("Syarat tahap")
## Nama flag yang harus menyala. Kosong = tidak pakai flag.
@export var flag_syarat := ""
## Quest yang harus mencapai status di bawah. Kosong = tidak pakai quest.
@export var quest_syarat: QuestData
## SUDAH_MULAI = quest ditawarkan dan berjalan atau sudah selesai. SELESAI = hanya kalau sudah selesai.
@export var status_quest: StatusQuest = StatusQuest.SELESAI
## Item yang harus ada di inventory player saat ini. Kosong = tidak pakai item.
@export var item_syarat: ItemData
@export var jumlah_item := 1
## SEMUA = semua syarat yang diisi harus terpenuhi. SALAH_SATU = cukup satu yang terpenuhi.
@export var mode_syarat: ModeSyarat = ModeSyarat.SEMUA


func terpenuhi() -> bool:
	# Kumpulkan hasil tiap syarat yang diisi (true = terpenuhi)
	var hasil: Array[bool] = []

	if flag_syarat != "":
		hasil.append(GameState.has_flag(flag_syarat))

	if quest_syarat != null:
		var st = GameState.get_quest_status(quest_syarat.id)
		if status_quest == StatusQuest.SELESAI:
			hasil.append(st == GameState.QuestStatus.SELESAI)
		else:
			hasil.append(st != GameState.QuestStatus.BELUM)

	if item_syarat != null:
		hasil.append(InventoryUi.inventory.has_item(item_syarat.id, jumlah_item))

	# Tidak ada syarat yang diisi = belum selesai dibuat
	if hasil.is_empty():
		return false

	if mode_syarat == ModeSyarat.SALAH_SATU:
		return hasil.has(true)
	return not hasil.has(false)
