class_name ItemData
extends Resource

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export_multiline var description: String
@export var max_stack: int = 1
@export var item_type: StringName
@export var orb_refill: float = 0.0
@export var is_quest := false   # true = tidak bisa di-drop, tidak respawn

# Menu inventory: false = opsi itu disembunyikan (Aurum: keduanya false, hanya Move)
@export var can_use := true
@export var can_drop := true

# Harga dalam jumlah Aurum. 0 = tidak bisa dibeli / tidak bisa dijual.
@export var buy_price: int = 0
@export var sell_price: int = 0

# Khusus benih: data tanaman yang tumbuh dari benih ini.
# Kosongkan untuk item biasa.
@export var crop: CropData
