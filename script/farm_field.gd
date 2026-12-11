@tool
extends Node2D

## Scene petak (isi dengan farm_plot.tscn).
@export var plot_scene: PackedScene
@export var columns: int = 4:
	set(value):
		columns = maxi(value, 1)
		queue_redraw()
@export var rows: int = 3:
	set(value):
		rows = maxi(value, 1)
		queue_redraw()
## Ukuran satu kotak isometrik (lebar x tinggi).
@export var tile_size: Vector2 = Vector2(64, 32):
	set(value):
		tile_size = value
		queue_redraw()
## Kotak yang dilewati (tidak dibuat petak). Isi Vector2i(kolom, baris).
@export var skip_cells: Array[Vector2i] = []


func _ready() -> void:
	y_sort_enabled = true
	if Engine.is_editor_hint():
		queue_redraw()
		return   # di editor hanya gambar garis bantu, jangan buat petak
	if plot_scene == null:
		push_warning("Plot Scene belum diisi di " + str(get_path()))
		return
	for r in rows:
		for c in columns:
			if Vector2i(c, r) in skip_cells:
				continue
			var plot = plot_scene.instantiate()
			# plot_id harus diisi SEBELUM add_child, karena _ready petak memakainya
			plot.plot_id = "%s_r%d_c%d" % [name, r, c]
			plot.position = _cell_pos(c, r)
			add_child(plot)


# Posisi origin petak = titik bawah-tengah kotak tanah.
func _cell_pos(c: int, r: int) -> Vector2:
	return Vector2(
		(c - r) * tile_size.x * 0.5,
		(c + r) * tile_size.y * 0.5)


# Garis bantu, hanya tampil di editor.
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var w := tile_size.x
	var h := tile_size.y
	for r in rows:
		for c in columns:
			if Vector2i(c, r) in skip_cells:
				continue
			var p := _cell_pos(c, r)
			var pts := PackedVector2Array([
				p,
				p + Vector2(-w * 0.5, -h * 0.5),
				p + Vector2(0, -h),
				p + Vector2(w * 0.5, -h * 0.5),
				p,
			])
			draw_polyline(pts, Color(1, 1, 0, 0.8), 1.0)
