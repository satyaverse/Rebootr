class_name RecipeData
extends Resource

## Daftar bahan. Urutan tidak penting, jumlah harus persis sama. Minimal 2 bahan.
@export var bahan: Array[RecipeBahan] = []
## Item hasil campuran.
@export var hasil: ItemData
@export var jumlah_hasil: int = 1
