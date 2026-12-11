class_name ShopLogic
extends RefCounted

const AURUM := &"aurum"

static func _inv() -> Inventory:
	return InventoryUi.inventory


static func _ok(msg: String = "") -> Dictionary:
	return {"ok": true, "msg": msg}


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}


## Jumlah Aurum pemain.
static func aurum() -> int:
	return _inv().count_item(AURUM)


## Beli `amount` buah `item`. Hasil: {"ok": bool, "msg": String}
static func buy(item: ItemData, amount: int = 1) -> Dictionary:
	var inv := _inv()
	if item == null or amount <= 0:
		return _fail("Transaksi gagal")
	if item.buy_price <= 0:
		return _fail("Tidak dijual")

	var total := item.buy_price * amount
	if inv.count_item(AURUM) < total:
		return _fail("Aurum kurang")

	# Bayar dulu (bisa membebaskan slot), lalu cek muat. Gagal = kembalikan.
	var backup := inv.to_data()
	inv.remove_item(AURUM, total)
	if not inv.can_fit(item, amount):
		inv.from_data(backup)
		return _fail("Inventory penuh")

	inv.add_item(item, amount)
	return _ok("Dibeli: %s x%d" % [item.display_name, amount])


## Jual `amount` buah `item` dari inventory pemain.
static func sell(item: ItemData, amount: int = 1) -> Dictionary:
	var inv := _inv()
	var aurum_item := ItemDB.get_item(AURUM)
	if item == null or aurum_item == null or amount <= 0:
		return _fail("Transaksi gagal")
	if item.id == AURUM or item.is_quest or item.sell_price <= 0:
		return _fail("Tidak bisa dijual")
	if inv.count_item(item.id) < amount:
		return _fail("Jumlah tidak cukup")

	var total := item.sell_price * amount
	var backup := inv.to_data()
	inv.remove_item(item.id, amount)
	if not inv.can_fit(aurum_item, total):
		inv.from_data(backup)
		return _fail("Inventory penuh")

	inv.add_item(aurum_item, total)
	return _ok("Selling: %s (%d) +%d Au" % [item.display_name, amount, total])


## Batas jumlah beli berdasarkan Aurum yang dimiliki (untuk popup jumlah).
static func max_buy(item: ItemData) -> int:
	if item == null or item.buy_price <= 0:
		return 0
	return int(floor(float(aurum()) / float(item.buy_price)))


## Batas jumlah jual (jumlah item di inventory).
static func max_sell(item: ItemData) -> int:
	if item == null or item.id == AURUM or item.is_quest or item.sell_price <= 0:
		return 0
	return _inv().count_item(item.id)
