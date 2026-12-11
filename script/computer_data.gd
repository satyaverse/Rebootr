class_name ComputerData
extends Resource

@export var judul_komputer: String = ""
@export var logs: Array[LogData] = []

## Flag yang dinyalakan setelah player membaca log di komputer ini.
## Kosong = komputer tidak membuka apa pun.
@export var flag_id: String = ""
