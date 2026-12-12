class_name ShopTier
extends Resource

## Syarat: semua item di daftar ini harus sudah terjual sesuai jumlahnya.
@export var syarat_jual: Array[ShopReq] = []
## Item (seed) yang terbuka kalau semua syarat terpenuhi.
@export var item_dibuka: Array[ItemData] = []

@export_group("Dialog")
## Diputar sekali saat toko dibuka pertama kali setelah tier ini terbuka. Contoh: "I've new stuff".
@export var dialog_buka: DialogData
## Diputar setelah toko ditutup selama tier ini adalah tahap saat ini.
@export var dialog_tutup: DialogData
