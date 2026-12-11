extends PanelContainer

const BG_COLOR := Color(0.3, 0.3, 0.2, 0.8)       # latar slot biasa
const NORMAL_BORDER_COLOR := Color(1, 1, 1, 0.25)   # outline slot biasa (putih tipis, samar)
const NORMAL_BORDER_WIDTH := 1
const SELECT_BG_COLOR := Color(0.3, 0.3, 0.2, 0.9) # latar slot terpilih
const SELECT_COLOR := Color(1.0, 1.0, 1.0, 1.0)           # outline terpilih
const SELECT_WIDTH := 1
const CORNER := 6

@onready var icon: TextureRect = $Content/Icon
@onready var amount_label: Label = $Content/AmountLabel

var normal_style: StyleBoxFlat
var selected_style: StyleBoxFlat

signal tapped

func _ready() -> void:
	normal_style = StyleBoxFlat.new()
	normal_style.bg_color = BG_COLOR
	normal_style.set_corner_radius_all(CORNER)
	normal_style.border_color = NORMAL_BORDER_COLOR              
	normal_style.set_border_width_all(NORMAL_BORDER_WIDTH)     

	selected_style = StyleBoxFlat.new()
	selected_style.bg_color = SELECT_BG_COLOR
	selected_style.set_corner_radius_all(CORNER)
	selected_style.border_color = SELECT_COLOR
	selected_style.set_border_width_all(SELECT_WIDTH)

	add_theme_stylebox_override("panel", normal_style)
	amount_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	amount_label.add_theme_constant_override("outline_size", 2)
	
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ignore_mouse_on_children(self)

func set_slot(slot_data) -> void:
	if slot_data == null:
		icon.texture = null
		amount_label.text = ""
		return
	icon.texture = slot_data.item.icon
	if slot_data.amount > 1:
		amount_label.text = str(slot_data.amount)
	else:
		amount_label.text = ""
		
func set_selected(value: bool) -> void:
	if value:
		add_theme_stylebox_override("panel", selected_style)
	else:
		add_theme_stylebox_override("panel", normal_style)

func set_moving(value: bool) -> void:
	icon.modulate.a = 0.5 if value else 1.0
	
func _ignore_mouse_on_children(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse_on_children(c)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
