class_name Gamepad
extends CanvasLayer
## What a controller needs besides its buttons: B goes back in every menu, the
## mouse pointer goes away, letters can be typed, and hits can be felt.
## Loaded once, for the whole game.

## A menu's way back is a button in this group.
const BACK := &"back_button"
const KEYS := ["1234567890", "QWERTYUIOP", "ASDFGHJKL-", "ZXCVBNM_.!"]
## The keys and mouse buttons as they are called on a controller.
const CALLED := {
	"LEFT CLICK": "X", "RIGHT CLICK": "RB", "SPACE": "A", "CTRL": "B", "MOUSE": "RS",
	"E": "Y", "Q": "▼",
}

## Whether the controller was touched last, rather than the keyboard or mouse.
static var is_used := false

var _typing_in: LineEdit
var _screen := Control.new()
var _panel := PanelContainer.new()
var _shown := Label.new()
var _letters: Array[Button] = []
var _is_small := false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Godot itself only gives menus the D-pad and the stick.
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var press := InputEventJoypadButton.new()
		press.button_index = pair[1]
		press.device = -1
		if not InputMap.event_is_action(press, pair[0]):
			InputMap.action_add_event(pair[0], press)
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.theme = load("res://menu/theme.tres")
	_screen.hide()
	add_child(_screen)
	_build_keys()


func _input(event: InputEvent) -> void:
	_notice(event)
	if not event is InputEventJoypadButton and not event is InputEventJoypadMotion:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if _typing_in:
		if event.is_action_pressed("ui_cancel"):
			_finish()
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X:
			_erase()
		else:
			return
		get_viewport().set_input_as_handled()
	elif focus is LineEdit:
		# Left alone, it keeps the stick for moving about in the text.
		if event.is_action_pressed("ui_accept"):
			_type_in(focus)
		elif event.is_action_pressed("ui_down"):
			_go(focus, SIDE_BOTTOM)
		elif event.is_action_pressed("ui_up"):
			_go(focus, SIDE_TOP)
		elif event.is_action_pressed("ui_cancel"):
			_go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if _go_back():
			get_viewport().set_input_as_handled()
	elif focus == null and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and _is_direction(event):
		if _focus_something():
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if is_used and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if _screen.visible and not (is_instance_valid(_typing_in) and _typing_in.is_visible_in_tree()):
		_finish()


func _notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		is_used = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion and event.relative.length() > 2.0:
		is_used = false
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func _is_direction(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")


## A tip for the loading screen, with the names of the buttons on a controller.
static func tip(text: String) -> String:
	if is_used:
		for change: Array in [["Right click", "RB"], ["right click", "RB"], ["Hold S ", "Hold LT "], ["left click", "X"], ["with R ", "with Back "]]:
			text = text.replace(change[0], change[1])
	return text


static func rumble(weak: float, strong: float, seconds: float) -> void:
	if is_used and Settings.rumbles:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, weak, strong, seconds)


## Presses the way back of the page on top.
func _go_back() -> bool:
	var top: Button = null
	for node in get_tree().get_nodes_in_group(BACK):
		var button := node as Button
		if button and button.is_visible_in_tree() and not button.disabled and (top == null or _layer_of(button) >= _layer_of(top)):
			top = button
	if top:
		top.pressed.emit()
	return top != null


static func _layer_of(button: Button) -> int:
	var canvas := button.get_canvas_layer_node()
	return canvas.layer if canvas else 0


func _focus_something() -> bool:
	var best: Button = null
	for node in get_tree().root.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not button.disabled and button.focus_mode == Control.FOCUS_ALL and (best == null or _layer_of(button) > _layer_of(best)):
			best = button
	if best:
		best.grab_focus()
	return best != null


func _go(from: Control, side: Side) -> void:
	var next := from.find_valid_focus_neighbor(side)
	if next:
		next.grab_focus()


# Typing

func _build_keys() -> void:
	var paint := StyleBoxFlat.new()
	paint.bg_color = Color(0.05, 0.055, 0.075, 0.96)
	paint.set_corner_radius_all(14)
	paint.set_content_margin_all(18.0)
	_panel.add_theme_stylebox_override("panel", paint)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_screen.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	_shown.theme_type_variation = "Heading"
	_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_shown)
	var rows: Array[Array] = []
	for keys: String in KEYS:
		var row: Array[Button] = []
		for key in keys:
			var button := _new_key(key, 58.0)
			button.pressed.connect(_put.bind(button))
			_letters.append(button)
			row.append(button)
		rows.append(row)
	var small := _new_key("a/A", 140.0)
	small.pressed.connect(_change_case)
	var space := _new_key("Space", 160.0)
	space.pressed.connect(func() -> void: _insert(" "))
	var erase := _new_key("Delete", 160.0)
	erase.pressed.connect(_erase)
	var done := _new_key("Done", 160.0)
	done.pressed.connect(_finish)
	var last: Array[Button] = [small, space, erase, done]
	rows.append(last)
	for row: Array in rows:
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 8)
		column.add_child(line)
		for button: Button in row:
			line.add_child(button)
	_link(rows)


## Round and round, so that it can't wander off to the page behind.
func _link(rows: Array[Array]) -> void:
	for y in rows.size():
		var row := rows[y]
		for x in row.size():
			var button: Button = row[x]
			var above := rows[posmod(y - 1, rows.size())]
			var below := rows[(y + 1) % rows.size()]
			var across := float(x) / maxf(row.size() - 1, 1)
			button.focus_neighbor_left = button.get_path_to(row[posmod(x - 1, row.size())])
			button.focus_neighbor_right = button.get_path_to(row[(x + 1) % row.size()])
			button.focus_neighbor_top = button.get_path_to(above[roundi(across * (above.size() - 1))])
			button.focus_neighbor_bottom = button.get_path_to(below[roundi(across * (below.size() - 1))])


func _new_key(text: String, wide: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(wide, 52.0)
	return button


func _type_in(box: LineEdit) -> void:
	_typing_in = box
	_is_small = true
	_change_case()
	_show_text()
	_screen.show()
	_letters[10].grab_focus()


func _finish() -> void:
	var box: Variant = _typing_in
	_typing_in = null
	_screen.hide()
	if is_instance_valid(box) and box.is_visible_in_tree():
		box.grab_focus()
		_go(box, SIDE_BOTTOM)


func _put(key: Button) -> void:
	_insert(key.text)


func _insert(letter: String) -> void:
	if _typing_in.max_length == 0 or _typing_in.text.length() < _typing_in.max_length:
		_typing_in.text += letter
	_show_text()


func _erase() -> void:
	_typing_in.text = _typing_in.text.left(-1)
	_show_text()


func _show_text() -> void:
	_shown.text = _typing_in.text + "_"


func _change_case() -> void:
	_is_small = not _is_small
	for button in _letters:
		button.text = button.text.to_lower() if _is_small else button.text.to_upper()
