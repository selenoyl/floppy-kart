class_name SettingsPage
extends VBoxContainer
## The settings, shown in both the start menu and the pause menu.

signal closed
## The player has picked another name.
signal username_changed

@onready var _name: LineEdit = $Username/Box
@onready var _mouse_speed: HSlider = $MouseSpeed/Slider
@onready var _mouse_speed_value: Label = $MouseSpeed/Value
@onready var _volume: HSlider = $Volume/Slider
@onready var _volume_value: Label = $Volume/Value
@onready var _music: HSlider = $Music/Slider
@onready var _music_value: Label = $Music/Value
@onready var _flip_look: CheckButton = $FlipLook
@onready var _rumble: CheckButton = $Rumble
@onready var _fullscreen: CheckButton = $Fullscreen
@onready var _graphics: HSlider = $Graphics/Slider
@onready var _graphics_value: Label = $Graphics/Value
@onready var _fps: CheckButton = $Fps
@onready var _direct3d: CheckButton = $Direct3D


func _ready() -> void:
	_name.max_length = Settings.LONGEST_NAME
	_name.text_submitted.connect(func(_text: String) -> void: _mouse_speed.grab_focus())
	_mouse_speed.value_changed.connect(_on_mouse_speed_changed)
	_volume.value_changed.connect(_on_volume_changed)
	_music.value_changed.connect(_on_music_changed)
	_flip_look.toggled.connect(func(on: bool) -> void: Settings.flip_look = on)
	_rumble.toggled.connect(func(on: bool) -> void: Settings.rumbles = on)
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	_graphics.value_changed.connect(_on_graphics_changed)
	_fps.toggled.connect(func(on: bool) -> void: Settings.shows_fps = on)
	_direct3d.toggled.connect(Settings.use_direct3d)
	_direct3d.visible = Settings.can_use_direct3d()
	$Back.pressed.connect(_close)


func open() -> void:
	show()
	_name.text = Settings.username
	_mouse_speed.set_value_no_signal(Settings.mouse_speed)
	_mouse_speed_value.text = "%.1f" % Settings.mouse_speed
	_volume.set_value_no_signal(Settings.volume)
	_volume_value.text = "%d%%" % roundi(Settings.volume * 100.0)
	_music.set_value_no_signal(Settings.music)
	_music_value.text = "%d%%" % roundi(Settings.music * 100.0)
	_flip_look.set_pressed_no_signal(Settings.flip_look)
	_rumble.set_pressed_no_signal(Settings.rumbles)
	_fullscreen.set_pressed_no_signal(Settings.fullscreen)
	_graphics.set_value_no_signal(Settings.graphics)
	_graphics_value.text = Graphics.CHOICES[Settings.graphics]
	_fps.set_pressed_no_signal(Settings.shows_fps)
	_direct3d.set_pressed_no_signal(Settings.direct3d)
	_mouse_speed.grab_focus()


func _on_mouse_speed_changed(value: float) -> void:
	Settings.mouse_speed = value
	_mouse_speed_value.text = "%.1f" % value


func _on_volume_changed(value: float) -> void:
	Settings.volume = value
	Settings.apply_sound()
	_volume_value.text = "%d%%" % roundi(value * 100.0)


func _on_music_changed(value: float) -> void:
	Settings.music = value
	Settings.apply_sound()
	_music_value.text = "%d%%" % roundi(value * 100.0)


func _on_fullscreen_toggled(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply_screen()


func _on_graphics_changed(choice: float) -> void:
	Settings.graphics = int(choice) as Graphics.Choice
	_graphics_value.text = Graphics.CHOICES[Settings.graphics]
	Graphics.apply(get_tree())


func _close() -> void:
	var typed := Settings.clean_name(_name.text)
	if typed != Settings.username:
		Settings.username = typed
		username_changed.emit()
	Settings.save()
	hide()
	closed.emit()
