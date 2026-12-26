class_name ControlsPage
extends VBoxContainer
## Lists the buttons, in both the start menu and the pause menu.

signal closed


func _ready() -> void:
	$Back.pressed.connect(_close)


func open() -> void:
	show()
	$Back.grab_focus()


func _close() -> void:
	hide()
	closed.emit()
