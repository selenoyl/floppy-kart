class_name OreLauncher
extends Node3D
## Magnets that throw ore from one ship to the next. They don't mind if it is a
## kart. Everyone leaves at the same speed, so everyone makes it across.

const SPEED := 45.0
const PULL := 34.0
const STRAIGHTENING := 5.0
const TURNING := 4.0
## The wheels need a moment to leave the deck.
const SHORTEST_FLIGHT := 0.6
const LONGEST_FLIGHT := 7.0
const HIGHEST := 4.0
## Limbs lose some speed to the air that isn't there.
const ON_FOOT := 1.13

@export var road: TrackRoad
## How far before the edge the magnets start.
@export var reach := 50.0

var _on_rail := {}
## How long each has been flying.
var _flying := {}
var _throw := Vector3.ZERO
var _lip := Vector3.ZERO
var _seconds := 0.0

@onready var _level: SpaceTrack = owner
@onready var _whoosh: AudioStreamPlayer3D = $Whoosh


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _ready() -> void:
	var lip := road.place_on(road.jump_from - 0.05)
	var landing := road.place_on(road.jump_to + 0.5)
	_lip = lip.origin
	_throw = -lip.basis.z * SPEED
	# Ends where the arc is back at the height of the other deck.
	var drop := _lip.y - landing.origin.y
	_seconds = (_throw.y + sqrt(_throw.y * _throw.y + 2.0 * SpaceTrack.GRAVITY * drop)) / SpaceTrack.GRAVITY


## A point on the way over, from 0 to 1.
func flight_at(share: float) -> Vector3:
	var time := _seconds * share
	return _lip + _throw * time + Vector3.DOWN * SpaceTrack.GRAVITY * time * time / 2.0


func is_flying(kart: Kart) -> bool:
	return kart in _flying


func _physics_process(delta: float) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart in _flying:
			_fly(kart, delta)
			continue
		var distance := road.distance_along(kart.global_position)
		if distance > road.jump_from - reach and distance < road.jump_from and _is_on_rail(kart, distance):
			_on_rail[kart] = true
			if not kart.is_puppet:
				_push(kart, distance, delta)
		elif kart in _on_rail:
			_on_rail.erase(kart)
			if distance >= road.jump_from - 1.0 and distance < road.jump_from + 12.0:
				_let_fly(kart)
	if not multiplayer.is_server():
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or not dummy.can_process() or dummy.state == Dummy.State.LIMP:
			continue
		var distance := road.distance_along(dummy.global_position)
		if distance > road.jump_from - reach * 0.6 and distance < road.jump_from and road.has_on_it(dummy.global_position):
			dummy.knock_out(_throw * ON_FOOT + Vector3.UP * 1.5)


func _is_on_rail(kart: Kart, distance: float) -> bool:
	var local := road.place_on(distance).affine_inverse() * kart.global_position
	return absf(local.x) < road.edge and local.y > -1.0 and local.y < HIGHEST


func _push(kart: Kart, distance: float, delta: float) -> void:
	var place := road.place_on(distance)
	var way := -place.basis.z
	var speed := kart.linear_velocity.dot(way)
	var push := way * (move_toward(speed, SPEED, PULL * delta) - speed)
	push -= place.basis.x * kart.linear_velocity.dot(place.basis.x) * STRAIGHTENING * delta
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push)
	var turn := (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(way.slide(Vector3.UP), Vector3.UP)
	kart.angular_velocity.y = lerpf(kart.angular_velocity.y, turn * TURNING, 0.3)


func _let_fly(kart: Kart) -> void:
	_whoosh.pitch_scale = randf_range(0.9, 1.1)
	_whoosh.play()
	if kart.is_puppet:
		return
	_flying[kart] = 0.0
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, _throw - kart.linear_velocity)
	if kart.driver == _level.player and _level.feats:
		Feats.add("ore_launches")


## Whatever gravity gets up to, the throw was meant for the usual. And for no
## air: the physics engine slows everything down a little.
func _fly(kart: Kart, delta: float) -> void:
	_flying[kart] += delta
	if kart.is_puppet or _flying[kart] > (SHORTEST_FLIGHT if kart.wheels_on_ground > 0 else LONGEST_FLIGHT):
		_flying.erase(kart)
		return
	var air: Vector3 = ProjectSettings.get_setting("physics/3d/default_linear_damp") * kart.linear_velocity
	kart.apply_central_force((Vector3.DOWN * SpaceTrack.GRAVITY - kart.get_gravity() + air) * kart.mass)
