class_name PauseMenu
extends CanvasLayer
## Opens with Esc during a game.

signal closed
signal username_changed
signal leave
## Host only: takes everyone back to the lobby.
signal to_lobby

@onready var _main: Control = %Main
@onready var _settings: SettingsPage = %Settings
@onready var _controls: ControlsPage = %Controls
@onready var _copy_code: Button = %CopyCode

var _code := ""


func _ready() -> void:
	add_to_group("pause_menu")
	%Resume.pressed.connect(close)
	%OpenSettings.pressed.connect(_open_settings)
	%OpenControls.pressed.connect(_open_controls)
	%Leave.pressed.connect(leave.emit)
	%ToLobby.pressed.connect(to_lobby.emit)
	_copy_code.pressed.connect(_copy)
	_settings.closed.connect(_open_main)
	_settings.username_changed.connect(username_changed.emit)
	_controls.closed.connect(_open_main)


## Shows the menu, with the join code if hosting.
func open(code: String) -> void:
	_code = code
	show()
	_open_main()


func close() -> void:
	if _settings.visible:
		Settings.save()
	hide()
	closed.emit()


func _open_main() -> void:
	_settings.hide()
	_controls.hide()
	_main.show()
	_copy_code.visible = _code != ""
	%ToLobby.visible = _code != ""
	_copy_code.text = "Copy join code: %s" % _code
	%Resume.grab_focus()


func _open_settings() -> void:
	_main.hide()
	_settings.open()


func _open_controls() -> void:
	_main.hide()
	_controls.open()


func _copy() -> void:
	DisplayServer.clipboard_set(_code)
	_copy_code.text = "Copied!"
