extends CanvasLayer

func _process(_delta: float) -> void:
	visible = not GameState.sedang_inventory and not ItemboxUi.visible and not ShopUi.visible
