extends CanvasLayer

const FADE_TIME := 0.4         # fade layar hitam
const TEXT_IN_TIME := 0.5      # lama teks muncul
const HOLD_TIME := 0.8         # teks diam di layar
const TEXT_OUT_TIME := 0.3     # lama teks menghilang
const SLIDE_DISTANCE := 30.0   # teks naik dari bawah sejauh ini (piksel)
const TYPEWRITER := false      # true = huruf muncul satu per satu

const MAP_NAMES := {
	"res://scene/map_0.tscn": "Warehouse",
	"res://scene/map_1.tscn": "Warehouse Entrance",
}

var _rect: ColorRect
var _label: Label
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)

	# Label jadi anak langsung CanvasLayer, supaya animasinya terpisah dari layar hitam
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 16)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	add_child(_label)


func change_scene(path: String, map_name: String = "") -> void:
	if _busy:
		return
	_busy = true
	if map_name == "":
		map_name = MAP_NAMES.get(path, "")
	_label.text = map_name

	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

	# 1. Layar menggelap
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, FADE_TIME)
	await tw.finished

	# 2. Pindah scene
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame

	# 3. Animasi teks muncul, tahan, hilang
	if map_name != "":
		await _show_text()
		await get_tree().create_timer(HOLD_TIME).timeout
		await _hide_text()

	# 4. Layar terang kembali
	var tw2 := create_tween()
	tw2.tween_property(_rect, "modulate:a", 0.0, FADE_TIME)
	await tw2.finished

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

## Layar hitam sementara tanpa pindah scene. Dipanggil dari skrip lain.
func blackout(fade_time: float = 0.5, hold: float = 0.5) -> void:
	if _busy:
		return
	_busy = true
	GameState.sedang_dialog = true   # player terkunci selama layar gelap
	_label.text = ""
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, fade_time)
	await tw.finished

	await get_tree().create_timer(hold).timeout

	var tw2 := create_tween()
	tw2.tween_property(_rect, "modulate:a", 0.0, fade_time)
	await tw2.finished

	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.sedang_dialog = false
	_busy = false

func _show_text() -> void:
	_label.pivot_offset = _label.size / 2.0
	_label.position.y = SLIDE_DISTANCE
	_label.scale = Vector2(0.9, 0.9)
	_label.modulate.a = 0.0
	_label.visible_ratio = 0.0 if TYPEWRITER else 1.0

	var tw := create_tween().set_parallel()
	tw.tween_property(_label, "modulate:a", 1.0, TEXT_IN_TIME)
	tw.tween_property(_label, "position:y", 0.0, TEXT_IN_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_label, "scale", Vector2.ONE, TEXT_IN_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if TYPEWRITER:
		tw.tween_property(_label, "visible_ratio", 1.0, TEXT_IN_TIME)
	await tw.finished


func _hide_text() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_label, "modulate:a", 0.0, TEXT_OUT_TIME)
	tw.tween_property(_label, "position:y", -SLIDE_DISTANCE, TEXT_OUT_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
