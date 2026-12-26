class_name TrackMap
extends Control
## The track from above, with a dot for everyone in the race.

const POINTS := 160
const LINE := 6.0
const EDGE := 11.0
const DOT := 5.0
const MINE := 11.0
const DARK := Color(0.05, 0.055, 0.075, 0.85)
const LIGHT := Color(1, 1, 1, 0.92)

@export var race: Race
@export var player: Dummy

var _middle := Vector2.ZERO
var _scale := 1.0

@onready var _dots: Control = $Dots


func _ready() -> void:
	_dots.draw.connect(_draw_dots)
	resized.connect(queue_redraw)


## Only when something moved it. The dots are drawn on top every frame.
func _draw() -> void:
	var road := race.road
	var spots := PackedVector2Array()
	var low := Vector2.INF
	var high := -Vector2.INF
	for i in POINTS + 1:
		var point := road.to_global(road.curve.sample_baked(road.length * i / POINTS))
		spots.append(Vector2(point.x, point.z))
		low = low.min(spots[i])
		high = high.max(spots[i])
	_middle = (low + high) / 2.0
	var room := size - Vector2.ONE * MINE * 2.0
	_scale = minf(room.x / (high.x - low.x), room.y / (high.y - low.y))
	for i in spots.size():
		spots[i] = _on_map(spots[i])
	draw_polyline(spots, DARK, EDGE, true)
	draw_polyline(spots, LIGHT, LINE, true)
	# The start line.
	var across := (spots[1] - spots[0]).normalized().orthogonal() * EDGE
	draw_line(spots[0] - across, spots[0] + across, DARK, 7.0, true)
	draw_line(spots[0] - across * 0.85, spots[0] + across * 0.85, Color(1, 0.8, 0.15), 4.0, true)


func _process(_delta: float) -> void:
	if visible:
		_dots.queue_redraw()


func _on_map(point: Vector2) -> Vector2:
	return (point - _middle) * _scale + size / 2.0


func _draw_dots() -> void:
	for racer in race.racers:
		if racer.dummy != player and is_instance_valid(racer.dummy):
			var at := _place_of(racer.dummy)
			_dots.draw_circle(at, DOT + 2.0, DARK, true, -1.0, true)
			_dots.draw_circle(at, DOT, racer.dummy.paint, true, -1.0, true)
	# An arrow for whoever is playing, on top of the rest.
	var facing: Node3D = player.kart if player.kart else player
	var way := Vector2(-facing.global_basis.z.x, -facing.global_basis.z.z).normalized()
	var here := _place_of(player)
	for size_and_color: Array in [[MINE + 3.0, DARK], [MINE, Color(1, 0.8, 0.15)]]:
		var long: float = size_and_color[0]
		_dots.draw_colored_polygon([
			here + way * long, here - way * long * 0.75 + way.orthogonal() * long * 0.75,
			here - way * long * 0.3, here - way * long * 0.75 - way.orthogonal() * long * 0.75,
		], size_and_color[1])


func _place_of(dummy: Dummy) -> Vector2:
	var point := dummy.kart.global_position if dummy.kart else dummy.torso.global_position
	return _on_map(Vector2(point.x, point.z)).clamp(Vector2.ZERO, size)
