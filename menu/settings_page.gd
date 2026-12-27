class_name SettingsPage
extends VBoxContainer
## The settings, shown in both the start menu and the pause menu.

signal closed
## The player has picked another name.
signal username_changed

var _voice := VoicePage.new()
var _open_voice := Button.new()
## What is on the page besides the voice chat.
var _rows: Array[Control] = []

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
@onready var _fps: CheckButton = $Picture/Fps
@onready var _motion_blur: CheckButton = $Picture/MotionBlur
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
	_motion_blur.toggled.connect(func(on: bool) -> void: Settings.motion_blur = on)
	_fps.toggled.connect(func(on: bool) -> void: Settings.shows_fps = on)
	_direct3d.toggled.connect(Settings.use_direct3d)
	_direct3d.visible = Settings.can_use_direct3d()
	$Back.pressed.connect(_close)
	_open_voice.text = "Voice chat"
	_open_voice.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_open_voice.pressed.connect(_show_voice)
	# On one row, or the page gets too tall.
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 12)
	add_child(ways)
	ways.add_child(_open_voice)
	$Back.reparent(ways)
	for button: Control in ways.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.assign(get_children())
	_voice.hide()
	_voice.closed.connect(_leave_voice)
	add_child(_voice)


func open() -> void:
	show()
	_show_rows(true)
	_voice.hide()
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
	_motion_blur.set_pressed_no_signal(Settings.motion_blur)
	_direct3d.set_pressed_no_signal(Settings.direct3d)
	_mouse_speed.grab_focus()


func _show_rows(on: bool) -> void:
	for row in _rows:
		row.visible = on
	_direct3d.visible = on and Settings.can_use_direct3d()


func _show_voice() -> void:
	_show_rows(false)
	_voice.open()


func _leave_voice() -> void:
	_show_rows(true)
	_open_voice.grab_focus()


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
