extends Node

const ITEMS_DIR := "res://items/"

var items: Dictionary = {}   # StringName -> ItemData

func _ready() -> void:
	var dir := DirAccess.open(ITEMS_DIR)
	if dir == null:
		push_warning("Folder item tidak ditemukan: " + ITEMS_DIR)
		return
	for file in dir.get_files():
		# di build export, file .tres bisa berakhiran .remap
		var file_name := file.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			var res = load(ITEMS_DIR + file_name)
			if res is ItemData:
				if res.id == &"":
					push_warning("Item tanpa id: " + file_name)
				elif items.has(res.id):
					push_warning("Id kembar: %s (%s)" % [res.id, file_name])
				items[res.id] = res

func get_item(id: StringName) -> ItemData:
	return items.get(id, null)
