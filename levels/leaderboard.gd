class_name Leaderboard
extends PanelContainer
## Who is where. Rows slide past each other when racers overtake.

const NAMES: Array[String] = ["Dent", "Crumple", "Wobbles", "Buckle", "Skid", "Splat", "Bumper", "Airbag"]
const MINE := Color(0.98, 0.78, 0.1, 0.92)
const THEIRS := Color(0.09, 0.1, 0.13, 0.62)

@export var row_height := 30.0
## Slides rows in one after another when the board appears.
@export var arrives_in_turn := false

## One for each slot on the starting grid.
var _rows: Array[Control] = []
var _shown_for := 0.0

@onready var _list: Control = %List


func _ready() -> void:
	_rows.assign(_list.get_children())


static func name_of(racer: Race.Racer, me: Dummy) -> String:
	if racer.id < 0 or racer.id == 0:
		return NAMES[racer.slot]
	return "You" if racer.dummy == me else "Player %d" % (racer.slot + 1)


func show_racers(racers: Array[Race.Racer], me: Dummy, delta: float) -> void:
	var is_new := not visible
	_shown_for = 0.0 if is_new else _shown_for + delta
	show()
	_list.custom_minimum_size.y = racers.size() * row_height
	for row in _rows:
		row.hide()
	for racer in racers:
		var row := _rows[racer.slot]
		row.show()
		var goal := Vector2(0.0, (racer.place - 1) * row_height)
		if is_new:
			row.position = goal + (Vector2(900.0 + racer.place * 260.0, 0.0) if arrives_in_turn else Vector2.ZERO)
		row.position = row.position.lerp(goal, 1.0 - exp(-9.0 * delta))
		var is_me := racer.dummy == me
		row.get_node("Back").self_modulate = MINE if is_me else THEIRS
		row.modulate = Color.WHITE
		_fill(row, racer, me)
		for label: Label in row.find_children("*", "Label"):
			label.add_theme_color_override("font_color", Color(0.07, 0.07, 0.09) if is_me else Color.WHITE)


func _fill(row: Control, racer: Race.Racer, me: Dummy) -> void:
	row.get_node("%Place").text = str(racer.place)
	row.get_node("%Paint").color = WorldSync.PAINTS[racer.slot]
	row.get_node("%Name").text = name_of(racer, me)
	row.get_node("%Time").text = time_text(racer.finished_at) if racer.finished_at >= 0.0 else ""
	var launched: Label = row.get_node("%Launched")
	if launched.visible:
		launched.text = str(racer.launched)
		row.get_node("%Points").text = "%d" % racer.points
		row.get_node("%Won").text = "+%d" % racer.points_won if racer.points_won else ""
		if racer.finished_at < 0.0:
			row.get_node("%Time").text = "Did not finish"


static func time_text(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds / 60.0), fmod(seconds, 60.0)]
