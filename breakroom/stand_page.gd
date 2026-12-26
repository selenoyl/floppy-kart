class_name StandPage
extends CanvasLayer
## Something in the Break Room that opens while you stand in front of it, such
## as the wardrobe. The page is built by each kind.

signal closed

const REACH := 0.9
const SECONDS := 0.5
const PANEL := Color(0.05, 0.055, 0.075, 0.78)

## Where to stand. It has a Camera, which looks on while the page is open.
var place: Node3D
var reach := REACH
## Whoever stands there looks at the camera, or else at the thing.
var faces_camera := true
var _stood_for := 0.0


func _init() -> void:
	layer = 5
	hide()


## Returns true when it has just opened.
func watch(player: Dummy, is_listening: bool, delta: float) -> bool:
	var gap := player.global_position.distance_to(place.global_position)
	if visible:
		if player.state != Dummy.State.ON_FOOT or gap > reach * 2.5:
			close()
	elif gap > reach or player.state != Dummy.State.ON_FOOT:
		_stood_for = 0.0
	elif _stood_for >= 0.0 and is_listening:
		_stood_for += delta
		if _stood_for > SECONDS:
			# Not again until they have stepped off it.
			_stood_for = -1.0
			open()
			return true
	return false


func open() -> void:
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## A panel down the left side of the screen with a heading, to put things in.
func _new_panel(title: String, width: float) -> VBoxContainer:
	var screen := Control.new()
	screen.name = "Screen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.theme = preload("res://menu/theme.tres")
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = PANEL
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = width + 48.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = 24.0
	column.offset_right = width + 24.0
	column.offset_top = 18.0
	column.offset_bottom = -18.0
	column.add_theme_constant_override("separation", 10)
	screen.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.theme_type_variation = "Heading"
	column.add_child(heading)
	return column


func _new_back_button() -> Button:
	var back := Button.new()
	back.text = "Back"
	back.add_to_group(Gamepad.BACK)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.pressed.connect(close)
	back.mouse_entered.connect(back.grab_focus)
	return back


## A box at the bottom of the screen, clear of the coins in the corner.
func _new_box(screen: Control, box: PanelContainer) -> MarginContainer:
	var paint := StyleBoxFlat.new()
	paint.bg_color = PANEL
	paint.set_corner_radius_all(14)
	box.add_theme_stylebox_override("panel", paint)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -18.0
	box.offset_left = -72.0
	box.offset_right = -72.0
	screen.add_child(box)
	var edge := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 14)
	box.add_child(edge)
	return edge


func _new_button(text: String, does: Callable, wide := 0.0) -> Button:
	var button := Button.new()
	return _set_up(button, text, does, wide)


func _set_up(button: Button, text: String, does: Callable, wide := 0.0) -> Button:
	button.text = text
	button.custom_minimum_size.x = wide
	button.pressed.connect(does)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	return button
