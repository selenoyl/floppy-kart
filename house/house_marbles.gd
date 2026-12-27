class_name HouseMarbles
extends HouseHazard
## Marbles that drop off the window sill and roll down the books, the way everyone else comes up.

const RADIUS := 1.5
const SPEED := 11.0
const WIDEST := 5.2
const DROP := 14.0
const DROP_SECONDS := 0.7
const GROW := 5.0
## On the floor they wander off to the side.
const VEER := 0.45
const LIFT := 5.0

@export var road: TrackRoad
## Where they land, where the floor begins, and where they are gone.
@export var top := 0.0
@export var bottom := 0.0
@export var gone := 0.0

@onready var _marbles := $Marbles.get_children()


func _place(i: int, time: float) -> Array:
	var length := top - gone + SPEED * DROP_SECONDS
	var gap := length / _marbles.size()
	var run := time * SPEED + i * gap
	var turn := floori(run / length)
	var rolled := fposmod(run, length) - SPEED * DROP_SECONDS
	var side := WIDEST * sin(turn * 2.4 + i * 1.7)
	var height := RADIUS
	if rolled < 0.0:
		height += DROP * (1.0 - pow(1.0 + rolled / (SPEED * DROP_SECONDS), 2.0))
	var along := top - maxf(rolled, 0.0)
	side += maxf(bottom - along, 0.0) * VEER * (1.0 if side > 0.0 else -1.0)
	return [road.place_on(along, side, height), rolled, clampf((length - SPEED * DROP_SECONDS - rolled) / GROW, 0.01, 1.0)]


func _pose(time: float) -> void:
	for i in _marbles.size():
		var place := _place(i, time)
		_marbles[i].global_transform = Transform3D(place[0].basis * Basis(Vector3.RIGHT, maxf(place[1], 0.0) / RADIUS).scaled(Vector3.ONE * place[2]), place[0].origin)


func _threaten(time: float) -> void:
	for i in _marbles.size():
		var place := _place(i, time)
		if place[2] > 0.5:
			_strike(place[0].origin, RADIUS, place[0].basis.z * SPEED * 0.8 + Vector3.UP * LIFT, 7.0, Items.Event.BOWLED, "", 0.3, 0.45)
