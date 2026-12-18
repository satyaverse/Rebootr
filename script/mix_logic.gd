class_name MixLogic
extends RefCounted

## Minimal slot bahan yang terisi supaya Mix boleh ditekan.
const MIN_SLOT := 2
## Id item yang dihasilkan kalau campuran gagal.
const GAGAL_ITEM := &"biopulp"
## Jumlah biopulp yang dihasilkan saat gagal.
const GAGAL_JUMLAH := 1

static func _ok(msg: String, resep: RecipeData) -> Dictionary:
	return {"ok": true, "msg": msg, "resep": resep}


static func _gagal(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg, "resep": null}


## Item quest tidak boleh dicampur.
static func bahan_valid(item: ItemData) -> bool:
	return item != null and not item.is_quest


## Jumlah slot yang terisi di sebuah inventory.
static func slot_terisi(inv: Inventory) -> int:
	var n := 0
	for s in inv.slots:
		if s != null:
			n += 1
	return n


## Isi campuran: id item (String) -> total jumlah.
static func isi(inv: Inventory) -> Dictionary:
	var out := {}
	for s in inv.slots:
		if s == null:
			continue
		var k := str(s.item.id)
		out[k] = int(out.get(k, 0)) + int(s.amount)
	return out


## True kalau campuran persis sama dengan resep (urutan tidak penting).
static func cocok(campuran: Dictionary, r: RecipeData) -> bool:
	print("CEK resep, campuran = ", campuran)
	if r == null or r.hasil == null or r.bahan.size() < 2:
		print("  resep tidak valid (kosong / hasil kosong / bahan < 2)")
		return false
	var perlu := {}
	for b in r.bahan:
		if b == null or b.item == null:
			print("  ada bahan kosong")
			return false
		var k := str(b.item.id)
		perlu[k] = int(perlu.get(k, 0)) + b.jumlah
	print("  resep butuh = ", perlu)
	if perlu.size() != campuran.size():
		return false
	for k in perlu:
		if int(campuran.get(k, -1)) != int(perlu[k]):
			return false
	return true

## Resep yang cocok dengan campuran, atau null.
static func cari_resep(campuran: Dictionary, daftar: Array[RecipeData]) -> RecipeData:
	for r in daftar:
		if cocok(campuran, r):
			return r
	return null


## Jalankan Mix. mix_inv = 4 slot bahan, hasil_inv = slot besar.
## Hasil: {"ok": bool, "msg": String, "resep": RecipeData atau null}
static func mix(mix_inv: Inventory, hasil_inv: Inventory, daftar: Array[RecipeData]) -> Dictionary:
	if slot_terisi(mix_inv) < MIN_SLOT:
		return _gagal("At least 2 ingredients")
	if slot_terisi(hasil_inv) > 0:
		return _gagal("Collect the output first!")

	var campuran := isi(mix_inv)
	var r := cari_resep(campuran, daftar)

	# Campuran tidak cocok resep: semua bahan terpakai, hasilnya biopulp
	if r == null:
		var pulp := ItemDB.get_item(GAGAL_ITEM)
		if pulp == null:
			return _gagal("Item biopulp tidak ditemukan")
		if not hasil_inv.can_fit(pulp, GAGAL_JUMLAH):
			return _gagal("Output slot is full")
		for k in campuran:
			mix_inv.remove_item(StringName(k), int(campuran[k]))
		hasil_inv.add_item(pulp, GAGAL_JUMLAH)
		return _ok("Failed : %s x%d" % [pulp.display_name, GAGAL_JUMLAH], null)

	if not hasil_inv.can_fit(r.hasil, r.jumlah_hasil):
		return _gagal("Output slot is full")

	for k in campuran:
		mix_inv.remove_item(StringName(k), int(campuran[k]))
	hasil_inv.add_item(r.hasil, r.jumlah_hasil)
	return _ok("Complete : %s x%d" % [r.hasil.display_name, r.jumlah_hasil], r)
