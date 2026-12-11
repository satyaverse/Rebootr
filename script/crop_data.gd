class_name CropData
extends Resource

@export var grow_minutes: float = 1.0
## Urutan gambar dari tunas sampai matang. Gambar terakhir = siap panen.
## Isi minimal 2 gambar.
@export var stage_textures: Array[Texture2D] = []
@export var harvest_item: ItemData
@export var harvest_amount: int = 1

## Material shader khusus tanaman ini. Kosong = pakai material CropSprite.
@export var shader_material: Material

## Map tempat benih ini boleh ditanam. Kosong = tidak boleh di semua map.
@export_file("*.tscn") var allowed_maps: Array[String] = []

func grow_seconds() -> float:
	return maxf(grow_minutes * 60.0, 1.0)

func can_plant_in(map_path: String) -> bool:
	for entry in allowed_maps:
		var uid := ResourceUID.text_to_id(entry)
		if uid != ResourceUID.INVALID_ID:
			if ResourceUID.has_id(uid) and ResourceUID.get_id_path(uid) == map_path:
				return true
		elif entry == map_path:
			return true
	return false
	
func is_ripe(age_seconds: float) -> bool:
	return age_seconds >= grow_seconds()


# Tahap tumbuh (0 sampai jumlah gambar - 1) dari umur tanaman.
func get_stage(age_seconds: float) -> int:
	var last := stage_textures.size() - 1
	if last <= 0:
		return 0
	if is_ripe(age_seconds):
		return last
	return mini(floori(age_seconds / grow_seconds() * last), last)


# Berapa detik lagi sampai tahap berikutnya. Return -1 kalau sudah matang.
# Dipakai farm_plot untuk memasang timer sekali jalan.
func seconds_to_next_stage(age_seconds: float) -> float:
	var last := stage_textures.size() - 1
	if last <= 0 or is_ripe(age_seconds):
		return -1.0
	var next_stage := get_stage(age_seconds) + 1
	var start_next := grow_seconds() * float(next_stage) / float(last)
	return maxf(start_next - age_seconds, 0.05)
