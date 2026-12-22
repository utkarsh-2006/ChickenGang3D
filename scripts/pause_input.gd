extends Node
## Listens for Esc / the Android back button. It must keep running while the tree is paused:
## Main itself is paused, so if Main listened, the key could pause the game but never resume it.

signal toggle_requested

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		toggle_requested.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		toggle_requested.emit()
