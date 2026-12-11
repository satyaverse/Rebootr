extends Node

var sedang_dialog := false
var sedang_inventory: bool = false
var spawn_point := ""

var orb_health := -1.0
var inventory: Array = []

var player_facing := ""        # "" = belum diset
var player_flip_h := false

var intro_neko_selesai := false
enum QuestStatus { BELUM, BERJALAN, SELESAI }
var quest_status: Dictionary = {}   # id quest (String) -> QuestStatus
var flags: Dictionary = {}   # id flag (String) -> true

var play_time: float = 0.0

func _process(delta: float) -> void:
	play_time += delta
	
func add_item(id: String) -> void:
	inventory.append(id)


func has_item(id: String) -> bool:
	return id in inventory

func get_quest_status(id: StringName) -> int:
	return int(quest_status.get(str(id), QuestStatus.BELUM))


func set_quest_status(id: StringName, status: int) -> void:
	quest_status[str(id)] = status


func quest_selesai(id: StringName) -> bool:
	return get_quest_status(id) == QuestStatus.SELESAI
	
func set_flag(id: String) -> void:
	if id != "":
		flags[id] = true


func has_flag(id: String) -> bool:
	return flags.get(id, false)
