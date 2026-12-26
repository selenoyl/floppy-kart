class_name Leaderboard
extends PanelContainer
## Who is where. Rows slide past each other when racers overtake.

const NAMES: Array[String] = ["Dent", "Crumple", "Wobbles", "Buckle", "Skid", "Splat", "Bumper", "Airbag",
	"Rattle", "Clunk", "Fender", "Whiplash", "Lugnut", "Sprocket", "Pothole", "Tumble", "Recall", "Thud", "Gasket", "Dimple"]
const MINE := Color(0.98, 0.78, 0.1, 0.92)
const THEIRS := Color(0.09, 0.1, 0.13, 0.62)

@export var row_height := 30.0
## Rows shrink rather than take more than this.
@export var most_height := 460.0
## Slides rows in one after another when the board appears.
@export var arrives_in_turn := false

## One for each slot on the starting grid.
var _rows: Array[Control] = []
var _shown_for := 0.0
var _shrunk := 1.0
## What each row says already. Changing text and colours is slow, so it is only
## done when something is different.
var _said := {}

@onready var _list: Control = %List


func _ready() -> void:
	while _list.get_child_count() < NAMES.size():
		_list.add_child(_list.get_child(0).duplicate())
	_rows.assign(_list.get_children())


static func name_of(racer: Race.Racer, me: Dummy) -> String:
	if racer.id < 0 or racer.id == 0:
		return NAMES[racer.slot]
	return Online.name_of(racer.slot, racer.dummy == me)


func show_racers(racers: Array[Race.Racer], me: Dummy, delta: float) -> void:
	var is_new := not visible
	_shown_for = 0.0 if is_new else _shown_for + delta
	show()
	var shrunk := minf(1.0, most_height / (racers.size() * row_height))
	var height := row_height * shrunk
	if shrunk != _shrunk:
		_shrunk = shrunk
		_shrink_head()
	_list.custom_minimum_size.y = racers.size() * height
	for i in _rows.size():
		_rows[i].visible = racers.any(func(racer: Race.Racer) -> bool: return racer.slot == i)
	for racer in racers:
		var row := _rows[racer.slot]
		var goal := Vector2(0.0, (racer.place - 1) * height)
		row.scale = Vector2.ONE * shrunk
		row.size.x = row.custom_minimum_size.x / shrunk
		if is_new:
			row.position = goal + (Vector2(900.0 + racer.place * 260.0, 0.0) if arrives_in_turn else Vector2.ZERO)
		if row.position != goal:
			var next := row.position.lerp(goal, 1.0 - exp(-9.0 * delta))
			row.position = goal if next.distance_to(goal) < 0.2 else next
		var is_me := racer.dummy == me
		var says := [is_me, racer.place, racer.finished_at, racer.launched, racer.points, racer.points_won, name_of(racer, me)]
		if _said.get(racer.slot) == says:
			continue
		_said[racer.slot] = says
		row.get_node("Back").self_modulate = MINE if is_me else THEIRS
		row.modulate = Color.WHITE
		_fill(row, racer, me)
		for label: Label in row.find_children("*", "Label"):
			label.add_theme_color_override("font_color", Color(0.07, 0.07, 0.09) if is_me else Color.WHITE)


## Keeps the column names above their columns.
func _shrink_head() -> void:
	var line := get_node_or_null("Column/Head/Line")
	if line == null:
		return
	for label: Label in line.get_children():
		if not label.has_meta("width"):
			label.set_meta("width", label.custom_minimum_size.x)
		label.custom_minimum_size.x = label.get_meta("width") * _shrunk
		# Wider than its column by now.
		label.clip_text = false
	line.add_theme_constant_override("separation", roundi(10 * _shrunk))
	$Column/Head.add_theme_constant_override("margin_right", roundi(14 * _shrunk))


func _fill(row: Control, racer: Race.Racer, me: Dummy) -> void:
	row.get_node("%Place").text = str(racer.place)
	row.get_node("%Paint").color = racer.dummy.skin_color() if is_instance_valid(racer.dummy) else WorldSync.PAINTS[racer.slot]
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
