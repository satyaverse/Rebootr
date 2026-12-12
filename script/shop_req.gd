class_name ShopReq
extends Resource

## Item hasil panen yang harus dijual ke toko ini. Contoh: turnip.
@export var item: ItemData
## Jumlah minimal yang harus sudah terjual (kumulatif).
@export var jumlah: int = 20
