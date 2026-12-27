class_name StandingsPage
extends CanvasLayer
## Between the races of a Grand Prix: who has how many points, and where it goes
## next.

## The host, or a player alone, doesn't want to wait.
signal go_on
signal left

const IN_A_COLUMN := 10
const ROW := Vector2(330.0, 40.0)
const GOLD := Color(1.0, 0.78, 0.2)

var _cup: Cup
var _me := 1
var _title := Label.new()
var _rows := GridContainer.new()
var _picture := TextureRect.new()
var _place := Label.new()
var _rule := Label.new()
var _next := Button.new()
var _leave := Button.new()
var _wait := Label.new()


func _ready() -> void:
	layer = 9
	hide()
	var screen := Control.new()
	screen.theme = preload("res://menu/theme.tres")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.08, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 22)
	screen.add_child(page)
	write(_title, 52, GOLD)
	page.add_child(_title)
	var middle := HBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 54)
	page.add_child(middle)
	_rows.add_theme_constant_override("h_separation", 16)
	_rows.add_theme_constant_override("v_separation", 5)
	middle.add_child(_rows)
	var where := VBoxContainer.new()
	where.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(where)
	_picture.custom_minimum_size = Vector2(400, 232)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.material = ShaderMaterial.new()
	_picture.material.shader = preload("res://menu/map_picture.gdshader")
	_picture.material.set_shader_parameter("size", _picture.custom_minimum_size)
	where.add_child(_picture)
	write(_place, 36, LevelSelect.CREAM)
	where.add_child(_place)
	write(_rule, 28, HouseRule.COLOR)
	where.add_child(_rule)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 14)
	page.add_child(bar)
	_leave.pressed.connect(left.emit)
	_leave.add_to_group(Gamepad.BACK)
	_next.text = "Next race"
	_next.pressed.connect(go_on.emit)
	write(_wait, 26, LevelSelect.CREAM)
	_wait.custom_minimum_size.x = 60.0
	for thing: Control in [_leave, _next, _wait]:
		bar.add_child(thing)


static func write(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", LevelSelect.DARK)
	label.add_theme_constant_override("outline_size", 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Decides says whether the button for the next race is ours to press.
func open(cup: Cup, me: int, decides: bool, is_online: bool) -> void:
	var is_new := not visible
	_cup = cup
	_me = me
	_title.text = "Grand Prix   %d / %d" % [cup.done, Cup.RACES]
	var which := cup.maps[cup.done]
	_picture.texture = LevelSelect.PICTURES[which]
	_place.text = Tracks.name_of(which)
	_rule.text = HouseRule.name_of(cup.rules[cup.done])
	_rule.visible = _rule.text != ""
	_next.visible = decides
	_leave.text = "Leave game" if is_online else "Main menu"
	_wait.visible = is_online
	for row in _rows.get_children():
		row.free()
	_rows.columns = 1 if cup.standings.size() <= IN_A_COLUMN else 2
	var lines := ceili(cup.standings.size() / float(_rows.columns))
	for i in lines * _rows.columns:
		@warning_ignore("integer_division")
		var at := i / _rows.columns + i % _rows.columns * lines
		if at < cup.standings.size():
			_rows.add_child(_new_row(at))
	show()
	if is_new:
		(_next if decides else _leave).grab_focus()


func close() -> void:
	hide()
	_cup = null


func _new_row(at: int) -> Control:
	var entry := _cup.standings[at]
	var row := PanelContainer.new()
	row.custom_minimum_size = ROW
	var paint := StyleBoxFlat.new()
	paint.bg_color = Leaderboard.MINE if entry.id == _me else Leaderboard.THEIRS
	paint.set_corner_radius_all(8)
	paint.content_margin_left = 12.0
	paint.content_margin_right = 14.0
	row.add_theme_stylebox_override("panel", paint)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)
	var ink := LevelSelect.DARK if entry.id == _me else LevelSelect.CREAM
	for text: String in [str(at + 1), name_of(entry, _me), "+%d" % entry.won, str(entry.points)]:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", 23)
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_color", ink)
		label.custom_minimum_size.x = 30.0 if text != "+%d" % entry.won else 48.0
		line.add_child(label)
	var who: Label = line.get_child(1)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.clip_text = true
	line.get_child(2).modulate.a = 0.65
	for i: int in [2, 3]:
		(line.get_child(i) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return row


static func name_of(entry: Cup.Entry, me: int) -> String:
	return Leaderboard.NAMES[entry.slot] if entry.id < 0 else Online.name_of(entry.slot, entry.id == me)


func _process(_delta: float) -> void:
	if visible and _wait.visible:
		_wait.text = str(ceili(_cup.left))
