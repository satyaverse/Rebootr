class_name JournalBook
extends Resource

## Semua quest yang bisa muncul di jurnal, sesuai urutan di sini.
@export var quests: Array[JournalQuest] = []


## Quest yang sudah tampil (tahap pertamanya tercapai), dan belum selesai.
func daftar_aktif() -> Array[JournalQuest]:
	var hasil: Array[JournalQuest] = []
	for q in quests:
		if q != null and q.terlihat() and not q.selesai():
			hasil.append(q)
	return hasil


## Quest yang semua tahapnya sudah tercapai.
func daftar_selesai() -> Array[JournalQuest]:
	var hasil: Array[JournalQuest] = []
	for q in quests:
		if q != null and q.selesai():
			hasil.append(q)
	return hasil
