class_name HouseDominoes
extends HouseHazard
## A row of dominoes beside the road. Every now and then they go over, one after the other, faster than most
## karts. Then somebody very patient puts them back.

const SECONDS := 15.0
## How many metres of them fall in a second.
const PACE := 27.0
const FALL_SECONDS := 0.55
const DOWN_SECONDS := 3.0
const UP_SECONDS := 2.5
const HEIGHT := 9.0
const FLAT := PI / 2.0
const PUSH := 9.0
const LIFT := 5.0

@export var gap := 6.5

var _homes: Array[Basis] = []

@onready var _tiles := $Tiles.get_children()


func _ready() -> void:
	super()
	for tile: Node3D in _tiles:
		_homes.append(tile.basis)


## How far over this one is, from 0 for standing to 1 for flat.
func _lean_of(i: int, time: float) -> float:
	var since := fposmod(time, SECONDS) - 1.0 - i * gap / PACE
	if since < 0.0:
		return 0.0
	if since < FALL_SECONDS:
		return pow(since / FALL_SECONDS, 2.2)
	return 1.0 - smoothstep(FALL_SECONDS + DOWN_SECONDS, FALL_SECONDS + DOWN_SECONDS + UP_SECONDS, since)


## They are solid, so they move with the physics.
func _physics_process(delta: float) -> void:
	super(delta)
	for i in _tiles.size():
		var lean := _lean_of(i, _level.time)
		var tile: AnimatableBody3D = _tiles[i]
		var pose := _homes[i] * Basis(Vector3.BACK, -lean * FLAT)
		if not tile.basis.is_equal_approx(pose):
			tile.basis = pose
		if lean == 1.0 and _lean_of(i, _level.time - delta) < 1.0:
			tile.get_node("Clack").play()


func _threaten(time: float) -> void:
	for i in _tiles.size():
		var since := fposmod(time, SECONDS) - 1.0 - i * gap / PACE
		if since < FALL_SECONDS * 0.7 or since > FALL_SECONDS + 0.05:
			continue
		var tile: Node3D = _tiles[i]
		for share: float in [0.3, 0.6, 0.9]:
			_strike(tile.global_transform * Vector3(0.0, HEIGHT * share, 0.0), 1.4, _homes[i].x * PUSH + Vector3.UP * LIFT, 3.0, Items.Event.STOMP, "", 0.5)
