class_name Inventory
extends Resource

signal inventory_changed

@export var size: int = 30:
	set(value):
		size = value
		slots.resize(size)	
var slots: Array = []

func _init() -> void:
	slots.resize(size)

func add_item(item: ItemData, amount: int = 1) -> int:
	for s in slots:
		if s and s.item == item and s.amount < item.max_stack:
			var add = min(amount, item.max_stack - s.amount)
			s.amount += add
			amount -= add
			if amount == 0:
				break
	for i in slots.size():
		if amount == 0:
			break
		if slots[i] == null:
			var add = min(amount, item.max_stack)
			slots[i] = {"item": item, "amount": add}
			amount -= add
	inventory_changed.emit()
	return amount

func to_data() -> Array:
	var out: Array = []
	for s in slots:
		if s == null:
			out.append(null)
		else:
			out.append({"id": str(s.item.id), "amount": s.amount})
	return out

func from_data(data: Array) -> void:
	slots.clear()
	slots.resize(size)
	for i in min(data.size(), size):
		var d = data[i]
		if d is Dictionary:
			var item := ItemDB.get_item(StringName(d.get("id", "")))
			if item != null:
				slots[i] = {"item": item, "amount": int(d.get("amount", 1))}
	inventory_changed.emit()

func remove_at(index: int, amount: int = 1) -> void:
	var s = slots[index]
	if s == null:
		return
	s.amount -= amount
	if s.amount <= 0:
		slots[index] = null
	inventory_changed.emit()


func move_slot(from: int, to: int) -> void:
	if from == to:
		return
	var a = slots[from]
	var b = slots[to]
	if a and b and a.item == b.item:
		# item sama: tumpuk sampai Max Stack
		var moved: int = min(a.item.max_stack - b.amount, a.amount)
		b.amount += moved
		a.amount -= moved
		if a.amount <= 0:
			slots[from] = null
	else:
		# beda item atau tujuan kosong: tukar
		slots[from] = b
		slots[to] = a
	inventory_changed.emit()

## Pindahkan sebagian (atau seluruh) stack dari slot `from` ke slot `to`.
## Mengembalikan true kalau ada yang berhasil dipindah.
func move_amount(from: int, to: int, amount: int) -> bool:
	if from == to:
		return false
	var a = slots[from]
	if a == null or amount <= 0:
		return false
	amount = mini(amount, a.amount)

	# Seluruh stack: pakai aturan lama (gabung atau tukar)
	if amount == a.amount:
		move_slot(from, to)
		return true

	var b = slots[to]
	if b == null:
		# slot kosong: stack terbelah
		slots[to] = {"item": a.item, "amount": amount}
		a.amount -= amount
	elif b.item == a.item:
		# item sama: gabung sampai max_stack, sisanya tetap di asal
		var moved: int = mini(amount, a.item.max_stack - b.amount)
		if moved <= 0:
			return false
		b.amount += moved
		a.amount -= moved
	else:
		# item beda dan hanya sebagian: ditolak
		return false

	inventory_changed.emit()
	return true

## Pindahkan dari slot `from` (inventory ini) ke slot `to` di inventory `other`.
## Kalau `other` adalah inventory ini sendiri, pakai move_amount().
## Item quest tidak boleh menyeberang antar inventory.
func move_to(from: int, other: Inventory, to: int, amount: int) -> bool:
	if other == self:
		return move_amount(from, to, amount)
	var a = slots[from]
	if a == null or amount <= 0:
		return false
	var b = other.slots[to]
	amount = mini(amount, a.amount)

	if b == null:
		other.slots[to] = {"item": a.item, "amount": amount}
		a.amount -= amount
	elif b.item == a.item:
		var moved: int = mini(amount, a.item.max_stack - b.amount)
		if moved <= 0:
			return false
		b.amount += moved
		a.amount -= moved
	else:
		# item beda: tukar hanya kalau seluruh stack dipindah
		if amount != a.amount:
			return false
		slots[from] = b
		other.slots[to] = a
		inventory_changed.emit()
		other.inventory_changed.emit()
		return true

	if a.amount <= 0:
		slots[from] = null
	inventory_changed.emit()
	other.inventory_changed.emit()
	return true
	
func count_item(id: StringName) -> int:
	var total := 0
	for s in slots:
		if s != null and s.item.id == id:
			total += s.amount
	return total


func has_item(id: StringName, amount: int = 1) -> bool:
	return count_item(id) >= amount


## Mengembalikan true kalau jumlahnya cukup dan berhasil dihapus.
func remove_item(id: StringName, amount: int = 1) -> bool:
	if count_item(id) < amount:
		return false
	for i in slots.size():
		if amount <= 0:
			break
		var s = slots[i]
		if s != null and s.item.id == id:
			var take: int = min(amount, s.amount)
			s.amount -= take
			amount -= take
			if s.amount <= 0:
				slots[i] = null
	inventory_changed.emit()
	return true
	
	## Cek apakah `amount` item muat, tanpa mengubah isi inventory.
func can_fit(item: ItemData, amount: int = 1) -> bool:
	var room := 0
	for s in slots:
		if s == null:
			room += item.max_stack
		elif s.item == item:
			room += item.max_stack - s.amount
	return room >= amount
