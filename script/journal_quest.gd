class_name JournalQuest
extends Resource

## Judul yang tampil di header jurnal.
@export var judul := ""
## Urutan tahap dari awal sampai akhir. Tahap pertama sebaiknya syarat "quest mulai".
@export var tahap: Array[JournalTahap] = []


## Berapa tahap yang sudah tercapai, dihitung dari atas dan berhenti di tahap pertama yang belum.
func jumlah_tercapai() -> int:
	for i in range(tahap.size() - 1, -1, -1):
		var t := tahap[i]
		if t != null and t.terpenuhi():
			return i + 1
	return 0


## Quest tampil di jurnal kalau tahap pertama sudah tercapai.
func terlihat() -> bool:
	return jumlah_tercapai() > 0


## Quest selesai kalau semua tahap sudah tercapai.
func selesai() -> bool:
	return not tahap.is_empty() and jumlah_tercapai() == tahap.size()


## Paragraf yang boleh tampil sekarang, berurutan dari tahap pertama.
func daftar_teks() -> Array[String]:
	var hasil: Array[String] = []
	var n := jumlah_tercapai()
	for i in n:
		hasil.append(tahap[i].teks)
	return hasil
