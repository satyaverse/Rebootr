class_name ItemPemicu
extends Resource

## Item yang dicari. Kalau player memegangnya saat itembox ditutup, pemicu jalan (sekali saja).
@export var item: ItemData
## Flag yang dinyalakan. Dipakai sebagai Flag Syarat di jurnal.
@export var flag := ""
## Dialog yang diputar sekali setelah itembox ditutup. Kosong = tanpa dialog.
@export var dialog: DialogData
