class_name JukeboxPage
extends StandPage
## The list of tunes on the jukebox.

signal picked(tune: int)

const WIDTH := 330.0

var _buttons: Array[Button] = []
var _tick := AudioStreamPlayer.new()


func _ready() -> void:
	_tick.stream = preload("res://sounds/tick.wav")
	_tick.volume_db = -10.0
	add_child(_tick)
	var column := _new_panel("Jukebox", WIDTH)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	column.add_child(list)
	for i in Music.TITLES.size():
		var button := Button.new()
		button.text = Music.TITLES[i]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(picked.emit.bind(i))
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_tick.play)
		list.add_child(button)
		_buttons.append(button)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(_new_back_button())


func open() -> void:
	super()
	for button in _buttons:
		if button.has_meta("playing"):
			button.grab_focus()


func show_playing(tune: int) -> void:
	if not is_node_ready():
		await ready
	for i in _buttons.size():
		var is_on := i == tune
		_buttons[i].text = Music.TITLES[i] + ("   ♪" if is_on else "")
		if is_on:
			_buttons[i].set_meta("playing", true)
		else:
			_buttons[i].remove_meta("playing")
