class_name StartMenu
extends CanvasLayer
## The first thing you see: play alone, host, join, settings or quit.

## Levels are numbered as in Game.LEVELS.
signal play_alone(level: int)
signal host(level: int)
signal join(code: String)
signal cancel_joining

var _is_hosting := false

@onready var _main: Control = %Main
@onready var _where: Control = %Where
@onready var _join: Control = %Join
@onready var _waiting: Control = %Waiting
@onready var _settings: SettingsPage = %Settings
@onready var _controls: ControlsPage = %Controls
@onready var _message: Label = %Message
@onready var _code: LineEdit = %Code


func _ready() -> void:
	%Credit.text += "   v" + ProjectSettings.get_setting("application/config/version")
	%PlayAlone.pressed.connect(_choose_where.bind(false))
	%Host.pressed.connect(_choose_where.bind(true))
	%LabTrack.pressed.connect(_pick_level.bind(0))
	%TestBox.pressed.connect(_pick_level.bind(1))
	%WhereBack.pressed.connect(open)
	%Fewer.pressed.connect(_change_robots.bind(-1))
	%More.pressed.connect(_change_robots.bind(1))
	%JoinPage.pressed.connect(open_join)
	%OpenSettings.pressed.connect(_open_settings)
	%OpenControls.pressed.connect(_open_controls)
	%Quit.pressed.connect(get_tree().quit)
	%JoinNow.pressed.connect(_send_code)
	_code.text_submitted.connect(func(_text: String) -> void: _send_code())
	%JoinBack.pressed.connect(open)
	%Cancel.pressed.connect(cancel_joining.emit)
	_settings.closed.connect(open)
	_controls.closed.connect(open)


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


func _choose_where(is_hosting: bool) -> void:
	_is_hosting = is_hosting
	_show_page(_where, "")
	_change_robots(0)
	%LabTrack.grab_focus()


func _change_robots(by: int) -> void:
	Settings.robots = clampi(Settings.robots + by, 0, Settings.MOST_ROBOTS)
	%Count.text = str(Settings.robots)
	if by != 0:
		Settings.save()


func _pick_level(level: int) -> void:
	if _is_hosting:
		host.emit(level)
	else:
		play_alone.emit(level)


func _open_settings() -> void:
	_show_page(_settings, "")
	_settings.open()


func _open_controls() -> void:
	_show_page(_controls, "")
	_controls.open()


func _show_page(page: Control, message: String) -> void:
	show()
	for other: Control in [_main, _where, _join, _waiting, _settings, _controls]:
		other.visible = other == page
	_message.text = message
	_message.visible = message != ""


func _send_code() -> void:
	join.emit(_code.text)
