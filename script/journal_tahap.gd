class_name JournalTahap
extends Resource

enum StatusQuest { SUDAH_MULAI, SELESAI }

## Paragraf cerita untuk tahap ini. Tampil kalau syaratnya terpenuhi.
@export_multiline var teks := ""

@export_group("Syarat tahap")
## Nama flag yang harus menyala. Kosong = tidak pakai flag.
@export var flag_syarat := ""
## Quest yang harus mencapai status di bawah. Kosong = tidak pakai quest.
@export var quest_syarat: QuestData
## SUDAH_MULAI = quest ditawarkan dan berjalan atau sudah selesai. SELESAI = hanya kalau sudah selesai.
@export var status_quest: StatusQuest = StatusQuest.SELESAI


## True kalau semua syarat yang diisi sudah tercapai.
## Tahap tanpa flag dan tanpa quest dianggap belum tercapai (belum selesai dibuat).
func terpenuhi() -> bool:
	if flag_syarat == "" and quest_syarat == null:
		return false
	if flag_syarat != "" and not GameState.has_flag(flag_syarat):
		return false
	if quest_syarat != null:
		var st = GameState.get_quest_status(quest_syarat.id)
		if status_quest == StatusQuest.SELESAI:
			if st != GameState.QuestStatus.SELESAI:
				return false
		elif st == GameState.QuestStatus.BELUM:
			return false
	return true
