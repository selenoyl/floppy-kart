class_name StartMenu
extends CanvasLayer
## The first thing you see: play alone, host, join, settings or quit.

signal play_alone
signal host
signal join(code: String)
signal cancel_joining

@onready var _main: Control = %Main
@onready var _join: Control = %Join
@onready var _waiting: Control = %Waiting
@onready var _settings: SettingsPage = %Settings
@onready var _message: Label = %Message
@onready var _code: LineEdit = %Code


func _ready() -> void:
	%PlayAlone.pressed.connect(play_alone.emit)
	%Host.pressed.connect(host.emit)
	%JoinPage.pressed.connect(open_join)
	%OpenSettings.pressed.connect(_open_settings)
	%Quit.pressed.connect(get_tree().quit)
	%JoinNow.pressed.connect(_send_code)
	_code.text_submitted.connect(func(_text: String) -> void: _send_code())
	%JoinBack.pressed.connect(open)
	%Cancel.pressed.connect(cancel_joining.emit)
	_settings.closed.connect(open)


func open(message := "") -> void:
	_show_page(_main, message)
	%PlayAlone.grab_focus()


func open_join(message := "") -> void:
	_show_page(_join, message)
	_code.grab_focus()
	_code.select_all()


func show_waiting() -> void:
	_show_page(_waiting, "")
	%Cancel.grab_focus()


func _open_settings() -> void:
	_show_page(_settings, "")
	_settings.open()


func _show_page(page: Control, message: String) -> void:
	show()
	for other: Control in [_main, _join, _waiting, _settings]:
		other.visible = other == page
	_message.text = message
	_message.visible = message != ""


func _send_code() -> void:
	join.emit(_code.text)
