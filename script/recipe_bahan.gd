class_name RecipeBahan
extends Resource

## Item bahan. Contoh: turnip.
@export var item: ItemData
## Jumlah yang dibutuhkan. Harus persis sama dengan isi campuran.
@export var jumlah: int = 1
