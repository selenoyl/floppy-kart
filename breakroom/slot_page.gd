class_name SlotPage
extends StandPage
## The buttons for a slot machine, while you stand in front of it.

const SLOT_REACH := 0.55

var _slots: Slots
var _which := 0
var _pull := Button.new()


func _init(slots: Slots, which: int) -> void:
	super()
	_slots = slots
	_which = which
	reach = SLOT_REACH
	faces_camera = false


func _ready() -> void:
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.theme = preload("res://menu/theme.tres")
	add_child(screen)
	var box := PanelContainer.new()
	var paint := StyleBoxFlat.new()
	paint.bg_color = PANEL
	paint.set_corner_radius_all(14)
	paint.set_content_margin_all(14)
	box.add_theme_stylebox_override("panel", paint)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -18.0
	screen.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_pull.text = "Pull for %d coins" % Slots.PRICE
	_pull.custom_minimum_size.x = 220.0
	_pull.pressed.connect(func() -> void: _slots.pull(_which))
	_pull.mouse_entered.connect(_pull.grab_focus)
	row.add_child(_pull)
	row.add_child(_new_back_button())


func open() -> void:
	super()
	refresh()
	_pull.grab_focus()


## It stays lit while the reels turn, so that Space or a click goes again as
## soon as they stop.
func refresh() -> void:
	if visible:
		_pull.text = "Not enough coins" if Wallet.coins < Slots.PRICE else "Pull for %d coins" % Slots.PRICE
