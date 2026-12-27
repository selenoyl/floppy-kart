class_name VoiceSigns
extends CanvasLayer
## Who is talking, along the left edge of the screen: a loudspeaker in their
## color with their name, and a microphone while the others hear the player.

const LINGERS := 0.35
const ROW := Vector2(190.0, 30.0)
const BACK := Color(0.09, 0.1, 0.13, 0.7)

var _list := VBoxContainer.new()
var _chat: VoiceChat


class Row:
	extends Control
	var paint := Color.WHITE
	var is_me := false
	var loudness := 0.0
	var label := Label.new()

	func _init() -> void:
		custom_minimum_size = ROW
		mouse_filter = MOUSE_FILTER_IGNORE
		label.position = Vector2(46.0, 0.0)
		label.size = Vector2(ROW.x - 52.0, ROW.y)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.add_theme_font_size_override("font_size", 19)
		add_child(label)

	func _draw() -> void:
		var back := StyleBoxFlat.new()
		back.bg_color = BACK
		back.set_corner_radius_all(9)
		draw_style_box(back, Rect2(Vector2.ZERO, ROW))
		var middle := Vector2(17.0, ROW.y / 2.0)
		if is_me:
			draw_circle(middle + Vector2(0, -6), 4.0, paint)
			draw_circle(middle + Vector2(0, 0), 4.0, paint)
			draw_rect(Rect2(middle + Vector2(-4, -6), Vector2(8, 6)), paint)
			draw_arc(middle, 7.0, 0.0, PI, 12, paint, 2.0, true)
			draw_line(middle + Vector2(0, 7), middle + Vector2(0, 11), paint, 2.0)
			draw_line(middle + Vector2(-4, 11), middle + Vector2(4, 11), paint, 2.0)
		else:
			draw_colored_polygon([middle + Vector2(-8, -3), middle + Vector2(-4, -3), middle + Vector2(1, -8), middle + Vector2(1, 8), middle + Vector2(-4, 3), middle + Vector2(-8, 3)], paint)
		for i in 2:
			if loudness > 0.15 + 0.35 * i:
				draw_arc(middle + Vector2(3, 0), 6.0 + 5.0 * i, -0.8, 0.8, 8, paint, 2.0, true)


func _ready() -> void:
	# Over the loading screen, where people wait for each other.
	layer = 58
	_chat = get_parent()
	_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_list.grow_vertical = Control.GROW_DIRECTION_BOTH
	_list.offset_left = 12.0
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 4)
	_list.theme = preload("res://menu/theme.tres")
	add_child(_list)


func _process(_delta: float) -> void:
	var talking := []
	var members := _chat.online.members
	if _chat.is_talking() and multiplayer.get_unique_id() in members:
		talking.append([multiplayer.get_unique_id(), _chat.my_loudness()])
	for id: int in _chat.voices:
		if _chat.voices[id].silent_for < LINGERS and id in members:
			talking.append([id, _chat.voices[id].loudness])
	while _list.get_child_count() < talking.size():
		_list.add_child(Row.new())
	for i in _list.get_child_count():
		var row: Row = _list.get_child(i)
		row.visible = i < talking.size()
		if not row.visible:
			continue
		var slot: int = members[talking[i][0]]
		row.is_me = talking[i][0] == multiplayer.get_unique_id()
		row.paint = WorldSync.PAINTS[slot].lightened(0.25)
		row.loudness = talking[i][1]
		var says := Online.name_of(slot, row.is_me)
		if row.label.text != says:
			row.label.text = says
		row.queue_redraw()
