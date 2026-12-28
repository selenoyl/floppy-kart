class_name LandingBoat
extends Node3D
## A landing boat. Throws up spray while it moves through the water, and rocks a
## little. On a beach its door comes down. People can stand and walk about in it,
## see Dummy.aboard.

const ROCKS := 0.035
## Seconds since it last moved, before the spray stops.
const SETTLES := 0.15
## Where there is room to stand, for the middle of someone: to both sides, from
## the door and up to the engine. See tools/make_boat.gd.
const ROOM := Vector3(0.74, -2.3, 0.42)
const FLOOR := -0.115
## The top of the door where it is hinged, once it is down.
const DOORSTEP := -0.3
## Whoever gets above this goes over the side.
const RIM := 0.92
const BODY := 0.28
## What holds the wheel: where, and how much room it takes.
const WHEEL := Vector3(0, 0.4, 0.2)
const DOOR := 1.31
const WORLD := 1
const DOOR_FROM := -2.6
const DOOR_SECONDS := 0.55
const STOPS_FOR_DOOR := 3.0
const DOOR_UP := 0.2
const STEEPEST := -2.05

## Not typed: a Kart needs this script, so it can't need Kart in return.
var kart: RigidBody3D
## 1 is all the way down.
var open := 0.0
var _still := 1.0
var _age := randf() * 10.0
var _wait := 0.0
## How far the door turns until it lies on the beach.
var _down := -PI / 2.0
var _solid_door: CollisionShape3D

@onready var _spray: Array[CPUParticles3D] = [$SprayL, $SprayR]
@onready var _ramp: Node3D = $Ramp


## Called by the kart while it moves.
func roll(distance: float, _turn: float) -> void:
	if absf(distance) > 0.05:
		_still = 0.0


func _physics_process(delta: float) -> void:
	_still += delta
	_age += delta
	var is_afloat := global_position.y < 0.6
	for spray in _spray:
		spray.emitting = is_afloat and _still < SETTLES
	rotation = Vector3(sin(_age * 1.7) * ROCKS, 0.0, sin(_age * 1.25 + 1.0) * ROCKS) * (1.0 - open) if is_afloat else Vector3.ZERO
	if kart:
		_move_door(delta)


func _move_door(delta: float) -> void:
	var is_there: bool = kart.is_in_sand and kart.linear_velocity.length() < STOPS_FOR_DOOR and not kart.is_tipped()
	# Not up and down with every wave.
	_wait = maxf(_wait - delta, 0.0) if is_there == (open > 0.0) else _wait + delta
	if is_there and open == 0.0:
		_down = _way_down()
	if _wait > 0.25 or open > 0.0 and open < 1.0:
		open = move_toward(open, 1.0 if is_there else 0.0, delta / DOOR_SECONDS)
	_ramp.rotation.x = lerpf(-DOOR_UP, _down, open * open)
	if _solid_door == null:
		_solid_door = kart.shell.get_node_or_null("SolidDoor")
	elif _solid_door.disabled != (open > 0.0):
		_solid_door.disabled = open > 0.0


## Until its end lies on the ground.
func _way_down() -> float:
	var hinge := _ramp.global_position
	var tip := hinge - global_basis.z.slide(Vector3.UP).normalized() * DOOR
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(tip + Vector3.UP * 1.2, tip + Vector3.DOWN * 1.5, WORLD))
	var drop: float = hinge.y - hit.position.y - 0.07 if hit else 0.3
	return maxf(-PI / 2.0 - asin(clampf(drop / DOOR, -0.4, 0.7)), STEEPEST)


## Whether someone at this place, from the middle of the boat, stands in it or on
## its door.
func holds(at: Vector3) -> bool:
	if absf(at.x) < ROOM.x + 0.15 and at.z > ROOM.y - 0.2 and at.z < ROOM.z + 0.2:
		return at.y > FLOOR - 0.25 and at.y < RIM - 0.2
	return is_open() and absf(at.x) < 1.0 and at.z <= ROOM.y - 0.2 and at.z > DOOR_FROM - DOOR and absf(at.y - floor_at(at)) < 0.4


func is_open() -> bool:
	return open > 0.8


## How high the floor is there.
func floor_at(at: Vector3) -> float:
	return DOORSTEP + (at.z - DOOR_FROM) * tan(-PI / 2.0 - _down) if at.z < DOOR_FROM and is_open() else FLOOR


## The nearest place with room for a body, or INF for whoever walked off the door.
func keep_in(at: Vector3) -> Vector3:
	if is_open() and at.z < DOOR_FROM:
		return Vector3.INF if at.z < DOOR_FROM - DOOR or absf(at.x) > 1.05 else at
	at.x = clampf(at.x, -ROOM.x, ROOM.x)
	at.z = clampf(at.z, -INF if is_open() else ROOM.y, ROOM.z)
	var things: Array[Vector3] = [WHEEL]
	for i in range(1, kart.riders.size()):
		if kart.riders[i]:
			var place: Vector3 = kart.stats.riders[i]
			things.append(Vector3(place.x, 0.5, place.z))
	for thing in things:
		var gap := Vector2(at.x - thing.x, at.z - thing.z)
		if gap.length() < thing.y:
			gap = (gap if gap.length() > 0.01 else Vector2.RIGHT).normalized() * thing.y
			at.x = clampf(thing.x + gap.x, -ROOM.x, ROOM.x)
			at.z = minf(thing.z + gap.y, ROOM.z)
	return at


## Where to stand after getting up from there.
func stand_from(spot: int) -> Vector3:
	var at: Vector3 = Vector3(0.62 if spot == 0 else -0.62, FLOOR, 0.3) if spot < 2 else kart.stats.riders[spot - 1]
	return Vector3(at.x, FLOOR, at.z)
