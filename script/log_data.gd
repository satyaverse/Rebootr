class_name LogData
extends Resource

@export var id: String = ""
@export var judul: String = ""
@export var pengirim: String = ""
@export var tanggal: String = ""
@export_multiline var isi: String = ""

## Kosong = pesan selalu tampil. Terisi = tampil setelah quest itu selesai.
@export var quest_syarat: QuestData
