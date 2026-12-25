class_name SettingsPage
extends VBoxContainer
## The settings, shown in both the start menu and the pause menu.

signal closed

@onready var _mouse_speed: HSlider = $MouseSpeed/Slider
@onready var _mouse_speed_value: Label = $MouseSpeed/Value
@onready var _flip_look: CheckButton = $FlipLook
@onready var _fullscreen: CheckButton = $Fullscreen


func _ready() -> void:
	_mouse_speed.value_changed.connect(_on_mouse_speed_changed)
	_flip_look.toggled.connect(func(on: bool) -> void: Settings.flip_look = on)
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	$Back.pressed.connect(_close)


func open() -> void:
	show()
	_mouse_speed.set_value_no_signal(Settings.mouse_speed)
	_mouse_speed_value.text = "%.1f" % Settings.mouse_speed
	_flip_look.set_pressed_no_signal(Settings.flip_look)
	_fullscreen.set_pressed_no_signal(Settings.fullscreen)
	_mouse_speed.grab_focus()


func _on_mouse_speed_changed(value: float) -> void:
	Settings.mouse_speed = value
	_mouse_speed_value.text = "%.1f" % value


func _on_fullscreen_toggled(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply_screen()


func _close() -> void:
	Settings.save()
	hide()
	closed.emit()
