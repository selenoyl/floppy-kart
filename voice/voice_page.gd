class_name VoicePage
extends VBoxContainer
## The microphone, how loud others are, and whom not to hear. Part of the
## settings.

signal closed

const TEXT_SIZE := 24
const LABEL_WIDE := 150.0
const LONGEST_DEVICE := 30

var _chat: VoiceChat
var _mode := HSlider.new()
var _mode_value := Label.new()
var _volume := HSlider.new()
var _volume_value := Label.new()
var _device := Button.new()
var _test := CheckButton.new()
var _meter := ProgressBar.new()
var _trouble := Label.new()
var _people := GridContainer.new()
var _back := Button.new()


func _init() -> void:
	name = "VoicePage"
	var heading := Label.new()
	heading.theme_type_variation = &"Heading"
	heading.text = "Voice chat"
	add_child(heading)
	_mode.max_value = VoiceChat.MODE_NAMES.size() - 1
	_add_slider("Microphone", _mode, _mode_value, 150.0)
	_volume.max_value = 1.0
	_volume.step = 0.05
	_add_slider("Voices", _volume, _volume_value, 64.0)
	_device.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_device)
	_test.text = "Hear yourself"
	add_child(_test)
	_meter.custom_minimum_size.y = 14.0
	_meter.max_value = 1.0
	_meter.show_percentage = false
	add_child(_meter)
	_trouble.text = "No microphone found. If you have one, check that Windows lets apps use it, under Privacy."
	_trouble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trouble.add_theme_font_size_override("font_size", 19)
	add_child(_trouble)
	_people.columns = 2
	add_child(_people)
	_back.text = "Back"
	_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_back)
	_mode.value_changed.connect(_on_mode_changed)
	_volume.value_changed.connect(_on_volume_changed)
	_device.pressed.connect(_next_device)
	_test.toggled.connect(func(on: bool) -> void: _chat.is_testing = on)
	_back.pressed.connect(close)
	visibility_changed.connect(_on_shown_or_hidden)


func _add_slider(says: String, slider: HSlider, value: Label, wide: float) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = says
	label.custom_minimum_size.x = LABEL_WIDE
	slider.custom_minimum_size.x = 130.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value.custom_minimum_size.x = wide
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for part: Control in [label, slider, value]:
		if part is Label:
			part.add_theme_font_size_override("font_size", TEXT_SIZE)
		row.add_child(part)
	add_child(row)


func open() -> void:
	_chat = get_tree().get_first_node_in_group(VoiceChat.GROUP)
	show()
	_mode.set_value_no_signal(Settings.voice_mode)
	_mode_value.text = VoiceChat.MODE_NAMES[Settings.voice_mode]
	_volume.set_value_no_signal(Settings.voices)
	_volume_value.text = "%d%%" % roundi(Settings.voices * 100.0)
	_test.set_pressed_no_signal(false)
	_chat.has_microphone = true
	_show_device()
	_show_people()
	_mode.grab_focus()


func close() -> void:
	hide()
	closed.emit()


## However it goes away, the microphone test ends.
func _on_shown_or_hidden() -> void:
	if _chat and not is_visible_in_tree():
		_chat.is_testing = false
		_test.set_pressed_no_signal(false)


func _process(delta: float) -> void:
	if _chat == null or not is_visible_in_tree():
		return
	_meter.value = maxf(_chat.my_loudness(), _meter.value - delta * 3.0)
	_trouble.visible = not _chat.has_microphone
	_meter.visible = _chat.is_testing and _chat.has_microphone


func _on_mode_changed(mode: float) -> void:
	Settings.voice_mode = int(mode) as VoiceChat.Mode
	_mode_value.text = VoiceChat.MODE_NAMES[Settings.voice_mode]


func _on_volume_changed(value: float) -> void:
	Settings.voices = value
	Settings.apply_sound()
	_volume_value.text = "%d%%" % roundi(value * 100.0)


func _next_device() -> void:
	var devices := AudioServer.get_input_device_list()
	if devices.is_empty():
		return
	Settings.microphone = devices[(devices.find(Settings.microphone) + 1) % devices.size()]
	_chat.listen_again()
	_show_device()


func _show_device() -> void:
	var says := Settings.microphone if Settings.microphone in AudioServer.get_input_device_list() else "Default"
	_device.text = "Device   " + (says if says.length() <= LONGEST_DEVICE else says.left(LONGEST_DEVICE - 1) + "…")


## One switch for each of the others in the game.
func _show_people() -> void:
	for old in _people.get_children():
		_people.remove_child(old)
		old.queue_free()
	var me := multiplayer.get_unique_id()
	for id: int in _chat.online.members:
		if id == me:
			continue
		var person := CheckButton.new()
		person.text = "Hear " + Online.name_of(_chat.online.members[id])
		person.add_theme_font_size_override("font_size", 20)
		person.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		person.button_pressed = id not in _chat.muted
		person.toggled.connect(func(on: bool) -> void:
			if on:
				_chat.muted.erase(id)
			else:
				_chat.muted[id] = true)
		_people.add_child(person)
