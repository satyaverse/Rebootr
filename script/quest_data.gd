class_name QuestData
extends Resource

## Id unik quest, dipakai untuk menyimpan status. Contoh: &"quest_turnip"
@export var id: StringName

@export_group("Item dari NPC")
## Item yang diberikan NPC saat quest dimulai. Kosong = tidak memberi item.
@export var item_diberi: ItemData
@export var jumlah_diberi: int = 1

@export_group("Syarat selesai")
## Item yang diminta NPC. Diambil dari player saat diserahkan.
@export var item_diminta: ItemData
@export var jumlah_diminta: int = 1

@export_group("Reward")
## Item hadiah saat quest selesai. Kosong = tanpa reward.
@export var item_reward: ItemData
@export var jumlah_reward: int = 1

@export_group("Dialog")
## Pertama kali bicara: NPC menawarkan quest, lalu memberi item_diberi.
@export var dialog_tawaran: DialogData
## Quest berjalan tapi syarat belum terpenuhi.
@export var dialog_berjalan: DialogData
## Syarat terpenuhi: item diserahkan, quest selesai.
@export var dialog_selesai: DialogData
## Setiap bicara setelah quest selesai.
@export var dialog_sesudah: DialogData

@export_group("Biaya")
## Item yang dibayar player saat menyerahkan (misalnya aurum). Kosong = gratis.
@export var item_biaya: ItemData
@export var jumlah_biaya: int = 0
