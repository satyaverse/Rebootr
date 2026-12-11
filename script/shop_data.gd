class_name ShopData
extends Resource

@export var shop_name := "Shop"
## Item yang dijual. Harga diambil dari Buy Price di masing-masing item.
@export var items: Array[ItemData] = []

## Item yang baru muncul setelah quest tertentu selesai.
@export var items_terkunci: Array[ShopUnlock] = []
## Toko baru bisa dibuka setelah quest ini selesai. Kosong = selalu terbuka.
@export var quest_buka_toko: QuestData
