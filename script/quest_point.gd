extends Area2D

## Quest titik ini (misalnya quest circuit atau quest network).
@export var quest: QuestData

var _player: Node2D = null
var _bubble_on := false
var _busy := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_process_unhandled_input(false)


# ---------------- SENSOR PLAYER ----------------

func _update_bubble() -> void:
	var want := _player != null and not _busy
	if want and not _bubble_on:
		_player.request_bubble(self, "finding")
		_bubble_on = true
	elif not want and _bubble_on:
		if _player:
			_player.release_bubble(self)
		_bubble_on = false


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	_player = area.get_parent()
	set_process_unhandled_input(true)
	_update_bubble()


func _on_area_exited(area: Area2D) -> void:
	if not area.is_in_group("front_sensor"):
		return
	if _bubble_on and _player:
		_player.release_bubble(self)
	_bubble_on = false
	_player = null
	set_process_unhandled_input(false)


# ---------------- INPUT ----------------

func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _busy or quest == null:
		return
	if not event.is_action_pressed("interact"):
		return
	if GameState.sedang_dialog or GameState.sedang_inventory:
		return
	if _player.is_sleeping:
		return
	get_viewport().set_input_as_handled()
	_interaksi()


func _interaksi() -> void:
	_busy = true
	_update_bubble()
	await _mulai_quest()
	await get_tree().process_frame
	_busy = false
	_update_bubble()


# ---------------- QUEST ----------------

func _mulai_quest() -> void:
	var inv: Inventory = InventoryUi.inventory
	var status := GameState.get_quest_status(quest.id)

	if status == GameState.QuestStatus.BELUM:
		if quest.item_diberi != null and not inv.can_fit(quest.item_diberi, quest.jumlah_diberi):
			print("Inventory penuh")
			return
		await _putar_dialog(quest.dialog_tawaran)
		if quest.item_diberi != null:
			inv.add_item(quest.item_diberi, quest.jumlah_diberi)
		if quest.item_diminta == null:
			GameState.set_quest_status(quest.id, GameState.QuestStatus.SELESAI)
		else:
			GameState.set_quest_status(quest.id, GameState.QuestStatus.BERJALAN)

	elif status == GameState.QuestStatus.BERJALAN:
		var ada_biaya: bool = quest.item_biaya != null and quest.jumlah_biaya > 0
		var punya_item: bool = quest.item_diminta != null \
				and inv.has_item(quest.item_diminta.id, quest.jumlah_diminta)
		var punya_biaya: bool = not ada_biaya \
				or inv.has_item(quest.item_biaya.id, quest.jumlah_biaya)

		if punya_item and punya_biaya:
			if quest.item_reward != null and not _ruang_setelah_serah(inv):
				print("Inventory penuh, tidak muat untuk reward")
				return
			inv.remove_item(quest.item_diminta.id, quest.jumlah_diminta)
			if ada_biaya:
				inv.remove_item(quest.item_biaya.id, quest.jumlah_biaya)
			if quest.item_reward != null:
				inv.add_item(quest.item_reward, quest.jumlah_reward)
			await _putar_dialog(quest.dialog_selesai)
			GameState.set_quest_status(quest.id, GameState.QuestStatus.SELESAI)
		else:
			await _putar_dialog(quest.dialog_berjalan)

	else:
		await _putar_dialog(quest.dialog_sesudah)


func _ruang_setelah_serah(inv: Inventory) -> bool:
	var salinan := Inventory.new()
	salinan.from_data(inv.to_data())
	salinan.remove_item(quest.item_diminta.id, quest.jumlah_diminta)
	return salinan.can_fit(quest.item_reward, quest.jumlah_reward)


func _putar_dialog(d: DialogData) -> bool:
	if d == null:
		return false
	var data := []
	for b in d.baris:
		if b == null:
			continue
		data.append({"nama": b.nama, "teks": b.teks})
	if data.is_empty():
		return false
	DialogBox.mulai(data)
	await DialogBox.selesai
	return true
