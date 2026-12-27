class_name TreeCatapult
extends Node3D
## Two bent branches and a platform where the road ends. Whoever gets onto the
## end of it is flung over to the next branch, always just far enough. Everyone's
## PC does this for its own kart, and shows it for the rest.

const FLING_UP := 25.0
## How far onto the far branch it aims.
const PAST_EDGE := 17.0
const LEAST_SPEED := 2.0
const ZONE := 3.6
const SECONDS_BETWEEN := 3.0
const KICK := 0.85
const KICK_SECONDS := 0.07
const SETTLES := 2.6
const SHAKES := 8.0
## Seen from the hinge of the platform.
const BEND: Array[Vector3] = [Vector3(12.6, -5.5, 7.0), Vector3(12.6, -2.0, -2.0), Vector3(12.2, 3.5, -9.0), Vector3(11.0, 9.0, -12.8), Vector3(9.4, 13.5, -12.6)]
const BEND_RADII: PackedFloat32Array = [1.6, 1.4, 1.15, 0.8, 0.4]
## Things slow down a little in the air.
const DRAG := 1.18

@export var road: TreeRoad
@export var bark: Material
@export var rope: Material

## Who is in the air, and how long since they left.
var _flying := {}
var _since := 99.0
var _span := 0.0

@onready var _arms: Node3D = $Arms
@onready var _twang: AudioStreamPlayer3D = $Twang
@onready var _chips: CPUParticles3D = $Chips
@onready var _level: TreehouseTrack = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_arms]


func _ready() -> void:
	# Its own -z points the way the road goes, from the edge.
	_span = road.jump_to - road.jump_from
	global_transform = road.place_on(road.jump_from)
	for side: float in [-1.0, 1.0]:
		_add_arm(side)


## A bent branch beside the platform, and the rope between them.
func _add_arm(side: float) -> void:
	var points := PackedVector3Array()
	for spot: Vector3 in BEND:
		points.append(spot * Vector3(side, 1.0, 1.0))
	var arm := MeshInstance3D.new()
	arm.mesh = TreeShapes.limb(points, BEND_RADII, 10, 4)
	arm.material_override = bark
	_arms.add_child(arm)
	var from := Vector3(side * 8.4, 0.2, -9.6)
	var to := points[-1]
	var tied := MeshInstance3D.new()
	tied.mesh = BoxMesh.new()
	tied.mesh.size = Vector3(0.24, 0.24, from.distance_to(to))
	tied.material_override = rope
	_arms.add_child(tied)
	tied.transform = Transform3D(Basis.looking_at(to - from, Vector3.BACK), (from + to) / 2.0)


## Where the flight goes, so many seconds after the edge.
func flight_at(seconds: float) -> Vector3:
	var speed := _speed_from(Vector3.ZERO)
	return global_transform * (speed * seconds + Vector3.DOWN * _gravity() * seconds * seconds / 2.0)


func flight_seconds() -> float:
	var drop := road.place_on(road.jump_from).origin.y - road.place_on(road.jump_to + PAST_EDGE).origin.y
	return (FLING_UP + sqrt(FLING_UP * FLING_UP + 2.0 * _gravity() * drop)) / _gravity()


func _gravity() -> float:
	return ProjectSettings.get_setting("physics/3d/default_gravity")


## How fast to leave from a spot here, to come down in the middle of the road.
func _speed_from(local: Vector3) -> Vector3:
	var seconds := flight_seconds()
	return Vector3((clampf(local.x, -4.0, 4.0) - local.x) / seconds, FLING_UP, -(_span + PAST_EDGE + local.z) / seconds * DRAG)


func _physics_process(delta: float) -> void:
	for who: Variant in _flying.keys():
		if not is_instance_valid(who):
			_flying.erase(who)
			continue
		_flying[who] += delta
		if _flying[who] > SECONDS_BETWEEN:
			_flying.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart not in _flying and _is_on_it(kart.global_position) and kart.wheels_on_ground > 0 and -(global_basis.inverse() * kart.linear_velocity).z > LEAST_SPEED:
			_fling(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy not in _flying and dummy.kart == null and dummy.state == Dummy.State.ON_FOOT and _is_on_it(dummy.global_position) and not dummy.is_in_group("pedestrians"):
			_fling(dummy)


func _is_on_it(point: Vector3) -> bool:
	var local := global_transform.affine_inverse() * point
	return local.z > -0.4 and local.z < ZONE and absf(local.x) < road.edge and local.y > -0.8 and local.y < 2.5


func _fling(who: Node3D) -> void:
	_flying[who] = 0.0
	_since = 0.0
	_twang.pitch_scale = randf_range(0.9, 1.15)
	_twang.play()
	_chips.restart()
	var speed := global_basis * _speed_from(global_transform.affine_inverse() * who.global_position)
	if who is Kart:
		if not who.is_puppet:
			who.shift(Vector3.UP * 0.2, Quaternion.IDENTITY, speed - who.linear_velocity)
			who.wish_for_trick()
	elif not who.is_puppet and not who.obeys_host:
		(who as Dummy).go_limp(speed)
	var dummy: Dummy = who if who is Dummy else who.driver
	if dummy and multiplayer.is_server():
		get_tree().call_group("feats", "credit", dummy, "flings")


func _process(delta: float) -> void:
	_since += delta
	var angle := 0.0
	if _since < KICK_SECONDS:
		angle = KICK * _since / KICK_SECONDS
	elif _since < 4.0:
		var rest := _since - KICK_SECONDS
		angle = KICK * exp(-SETTLES * rest) * absf(cos(rest * SHAKES))
	_arms.rotation.x = angle
