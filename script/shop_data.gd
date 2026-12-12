class_name ShopData
extends Resource

@export var shop_name := "Shop"
## Id unik toko, dipakai untuk menyimpan jumlah penjualan. Contoh: "toko_slime". Jangan diganti setelah ada save.
@export var id: String = ""

## Item yang dijual. Harga diambil dari Buy Price di masing-masing item.
@export var items: Array[ItemData] = []

## Item yang baru muncul setelah quest tertentu selesai.
@export var items_terkunci: Array[ShopUnlock] = []
## Tahap pembukaan berdasarkan jumlah penjualan. Urutan tidak penting, tiap tahap dicek sendiri.
@export var tiers: Array[ShopTier] = []

## Toko baru bisa dibuka setelah quest ini selesai. Kosong = selalu terbuka.
@export var quest_buka_toko: QuestData

## Diputar setelah toko ditutup selama belum ada tier yang terbuka (tahap 0).
@export var dialog_tutup: DialogData
