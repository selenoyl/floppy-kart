class_name Game
extends Node
## Switches between the start menu and playing.

const LEVELS: Array[String] = ["res://levels/lab_track.tscn", "res://levels/test_box.tscn"]
const BACKDROP := preload("res://menu/backdrop.tscn")

var _level: Node
var _backdrop: Node

@onready var online: Online = $Online
@onready var _menu: StartMenu = $StartMenu
@onready var _pause: PauseMenu = $PauseMenu


func _ready() -> void:
	Settings.load_saved()
	Settings.apply_screen()
	Settings.apply_sound()
	_add_clicks()
	_menu.play_alone.connect(_start_level.bind(false))
	_menu.host.connect(_host)
	_menu.join.connect(_join)
	_menu.cancel_joining.connect(_cancel_joining)
	_pause.closed.connect(_resume)
	_pause.leave.connect(back_to_menu)
	online.joined.connect(_start_level.bind(true))
	online.lost.connect(back_to_menu, CONNECT_DEFERRED)
	back_to_menu()


## Every button in the menus ticks when highlighted and clicks when pressed.
func _add_clicks() -> void:
	for button: BaseButton in find_children("*", "BaseButton", true, false):
		button.focus_entered.connect($Tick.play)
		button.mouse_entered.connect(_highlight.bind(button))
		button.pressed.connect($Click.play)


## The mouse moves the same highlight as the keys and controller, so only one
## button is ever lit up. It doesn't interrupt typing a join code.
func _highlight(button: BaseButton) -> void:
	if get_viewport().gui_get_focus_owner() is not LineEdit:
		button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _level:
		if _pause.visible:
			_pause.close()
		else:
			_open_pause()


## Leaves any game and shows the start menu, with an explanation if needed.
func back_to_menu(message := "") -> void:
	online.leave()
	get_tree().paused = false
	_pause.hide()
	if _level:
		_level.free()
		_level = null
	if _backdrop == null:
		_backdrop = BACKDROP.instantiate()
		add_child(_backdrop)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.open(message)


func _host(which: int) -> void:
	var problem := online.host(which)
	if problem:
		_menu.open(problem)
	else:
		_start_level(which, true)


func _join(code: String) -> void:
	var problem := online.join(code)
	if problem:
		_menu.open_join(problem)
	else:
		_menu.show_waiting()


func _cancel_joining() -> void:
	online.leave()
	_menu.open_join()


func _start_level(which: int, with_others: bool) -> void:
	_menu.hide()
	# Its karts and people would get mixed up with the level's.
	_backdrop.free()
	_backdrop = null
	_level = load(LEVELS[which]).instantiate()
	_level.name = "Level"
	# This node keeps running while paused, but the level must not.
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	if with_others:
		_level.online = online
	add_child(_level)


func _open_pause() -> void:
	# Other players' games can't be paused.
	if online.is_online():
		_level.set_listening(false)
	else:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause.open(online.code)


func _resume() -> void:
	get_tree().paused = false
	_level.set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
