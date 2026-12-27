class_name CrashPage
extends CanvasLayer
## Shown at the start when the game didn't close properly last time. Often it's
## the graphics driver, and the other way of drawing gets along with it.

signal closed

const WIDTH := 700.0


## Whether there is anything to say.
static func is_needed() -> bool:
	return Watchdog.crashed_at != "" and Settings.can_use_direct3d()


func _ready() -> void:
	layer = 90
	var screen := ColorRect.new()
	screen.color = Color(0.04, 0.05, 0.08, 0.86)
	screen.theme = preload("res://menu/theme.tres")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override("separation", 14)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	screen.add_child(column)
	var heading := Label.new()
	heading.text = "The game crashed"
	heading.theme_type_variation = "Heading"
	column.add_child(heading)
	var words := Label.new()
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var now := "Direct3D" if Settings.direct3d else "OpenGL"
	var other := "OpenGL" if Settings.direct3d else "Direct3D"
	words.text = "Floppy Kart didn't close properly last time. If it wasn't you who closed it, try drawing with %s instead of %s. You can change it back in the settings." % [other, now]
	if not Settings.direct3d:
		words.text += " It takes a while to load the first time."
	column.add_child(words)
	var change := _add_button(column, "Restart with %s" % other)
	change.pressed.connect(_change)
	_add_button(column, "Just play").pressed.connect(_close)
	change.grab_focus()


func _add_button(column: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_entered.connect(button.grab_focus)
	column.add_child(button)
	return button


func _change() -> void:
	Settings.use_direct3d(not Settings.direct3d)
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _close() -> void:
	Watchdog.crashed_at = ""
	closed.emit()
	queue_free()
