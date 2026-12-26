class_name TuningPanel
extends PanelContainer
## Sliders that change the current kart while you drive it.

## Stat name: [label, lowest, highest].
const SLIDERS := {
	"top_speed": ["Top speed", 10.0, 45.0],
	"acceleration": ["Acceleration", 4.0, 40.0],
	"braking": ["Braking", 5.0, 60.0],
	"turn_rate": ["Turning", 0.5, 5.0],
	"high_speed_turn": ["Turning at top speed", 0.1, 1.0],
	"steer_response": ["Steering sharpness", 2.0, 20.0],
	"grip": ["Grip", 5.0, 70.0],
	"drift_angle": ["Drift angle", 0.1, 1.2],
	"drift_turn": ["Drift turning", 0.8, 2.5],
	"drift_response": ["Drift steering", 0.5, 6.0],
	"drift_ease": ["Drift straightens", 0.0, 3.0],
	"boost_power": ["Boost power", 1.0, 2.0],
	"hop": ["Hop height", 0.0, 8.0],
	"mass": ["Weight", 50.0, 600.0],
	"spring_frequency": ["Spring stiffness", 0.8, 5.0],
	"spring_damping": ["Spring damping", 0.0, 1.0],
	"lean": ["Body lean", 0.0, 0.6],
}

var kart: Kart

var _sliders := {}
var _values := {}
var _status := Label.new()


func _ready() -> void:
	var column := VBoxContainer.new()
	add_child(column)
	var grid := GridContainer.new()
	grid.columns = 3
	column.add_child(grid)
	for stat: String in SLIDERS:
		_add_slider(grid, stat)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_add_button(buttons, "Save", _save)
	_add_button(buttons, "Undo changes", _undo)
	buttons.add_child(_status)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_tuning"):
		visible = not visible
		# The sliders need a mouse pointer.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED


## Moves the sliders to match the current kart.
func show_stats() -> void:
	_status.text = ""
	for stat: String in _sliders:
		_sliders[stat].set_value_no_signal(kart.stats.get(stat))
		_values[stat].text = "%.2f" % kart.stats.get(stat)


func _add_slider(grid: GridContainer, stat: String) -> void:
	var label := Label.new()
	label.text = SLIDERS[stat][0]
	grid.add_child(label)
	var slider := HSlider.new()
	slider.min_value = SLIDERS[stat][1]
	slider.max_value = SLIDERS[stat][2]
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(130, 0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Without focus, the driving keys can't move a slider by accident.
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_change.bind(stat))
	grid.add_child(slider)
	var value := Label.new()
	value.custom_minimum_size = Vector2(60, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(value)
	_sliders[stat] = slider
	_values[stat] = value


func _add_button(row: HBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	row.add_child(button)


func _change(value: float, stat: String) -> void:
	kart.stats.set(stat, value)
	kart.mass = kart.stats.mass
	_values[stat].text = "%.2f" % value
	_status.text = "Not saved"


## Writes to the kart's file. Only works when running from the Godot editor.
func _save() -> void:
	var error := ResourceSaver.save(kart.stats, kart.stats.resource_path)
	_status.text = "Saved" if error == OK else "Could not save"


func _undo() -> void:
	var saved: KartStats = ResourceLoader.load(
			kart.stats.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	for stat: String in SLIDERS:
		kart.stats.set(stat, saved.get(stat))
	kart.mass = kart.stats.mass
	show_stats()
