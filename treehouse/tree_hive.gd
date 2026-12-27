class_name TreeHive
extends Node3D
## Bump the beehive, and the bees come along for a while. They are no help with
## the steering. Everyone's PC shows its own bees, and only the host's sting.

## How far below its knot the middle of the hive is.
const HANGS := 3.2
const REACH := 3.2
const PERSON_REACH := 2.6
const ANGRY_SECONDS := 6.0
const CALM_SECONDS := 1.5
const BEES := 26
const SWARMS := 4
const SECONDS_BETWEEN_STINGS := 0.6
const STING := 3.6
const HOP := 2.2
const PUSH := 1.6
const WOBBLE_SECONDS := 2.0

@export var bee_mesh: Mesh

## Who is being chased, for how much longer, and how long until the next sting.
var _victims := {}
var _wobble := 0.0
var _time := 0.0
var _bees: MultiMeshInstance3D

@onready var _comb: Node3D = $Comb
@onready var _buzz: AudioStreamPlayer3D = $Buzz
@onready var _level: TreehouseTrack = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_comb]


func _ready() -> void:
	var places: Array[Transform3D] = []
	places.resize(BEES * SWARMS)
	places.fill(Transform3D(Basis.IDENTITY, Vector3.DOWN * 900.0))
	_bees = TreeRoad.many_of(places, bee_mesh, null)
	_bees.top_level = true
	_bees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bees.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bees.custom_aabb = AABB(Vector3(-320, -20, -320), Vector3(640, 260, 640))
	add_child(_bees)


func _physics_process(delta: float) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.driver and kart not in _victims and kart.global_position.distance_to(_comb.global_position + Vector3.DOWN * HANGS) < REACH:
			_upset(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy.state == Dummy.State.ON_FOOT and dummy not in _victims and dummy.global_position.distance_to(_comb.global_position + Vector3.DOWN * HANGS) < PERSON_REACH:
			_upset(dummy)
	for who: Variant in _victims.keys():
		if not is_instance_valid(who):
			_victims.erase(who)
			continue
		var anger: Array = _victims[who]
		anger[0] -= delta
		anger[1] -= delta
		if anger[0] < -CALM_SECONDS:
			_victims.erase(who)
		elif anger[0] > 0.0 and anger[1] <= 0.0 and multiplayer.is_server():
			anger[1] = SECONDS_BETWEEN_STINGS
			_sting(who)


func _upset(who: Node3D) -> void:
	if _victims.size() >= SWARMS:
		return
	_victims[who] = [ANGRY_SECONDS, 0.4]
	_wobble = WOBBLE_SECONDS
	if multiplayer.is_server():
		get_tree().call_group("feats", "credit", who if who is Dummy else who.driver, "hives")
		_level.items.happen(Items.Event.BONK, _comb.global_position + Vector3.DOWN * HANGS)
		if who is Kart:
			var out: Vector3 = (who.global_position - _comb.global_position).slide(Vector3.UP).normalized()
			_level.items.shove(who, out * 2.5 - who.linear_velocity * 0.2)


## Swerves, hops and hurries.
func _sting(who: Node3D) -> void:
	if who is Dummy:
		if who.state == Dummy.State.ON_FOOT:
			who.knock_out(Vector3(randf_range(-4.0, 4.0), 6.0, randf_range(-4.0, 4.0)))
		return
	var kart: Kart = who
	if kart.wheels_on_ground > 1:
		var side := signf(sin(_time * 11.0 + kart.get_index()))
		_level.items.shove(kart, kart.global_basis.x * side * STING + Vector3.UP * HOP - kart.global_basis.z * PUSH)


func _process(delta: float) -> void:
	_time += delta
	_wobble = maxf(_wobble - delta, 0.0)
	_comb.rotation.z = sin(_time * 9.0) * 0.35 * (_wobble / WOBBLE_SECONDS) ** 2.0 + sin(_time * 1.1) * 0.03
	var swarm := 0
	var nearest := INF
	var camera := get_viewport().get_camera_3d()
	var loudest := _comb.global_position
	for who: Variant in _victims:
		if swarm == SWARMS - 1:
			break
		if not is_instance_valid(who):
			continue
		var at: Vector3 = who.get_global_transform_interpolated().origin + Vector3.UP * 0.9
		var anger: float = _victims[who][0]
		if anger < 0.0:
			at = at.lerp(_comb.global_position, smoothstep(0.0, 1.0, -anger / CALM_SECONDS))
		_fly(swarm, at, 1.0)
		swarm += 1
		if camera and camera.global_position.distance_to(at) < nearest:
			nearest = camera.global_position.distance_to(at)
			loudest = at
	_fly(swarm, _comb.global_position + Vector3.DOWN * HANGS * 0.8, 1.9)
	for i in range((swarm + 1) * BEES, SWARMS * BEES):
		_bees.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.DOWN * 900.0))
	_buzz.global_position = loudest


func _fly(swarm: int, middle: Vector3, size: float) -> void:
	for i in BEES:
		var number := swarm * BEES + i
		var pace := 3.0 + fposmod(i * 0.618, 1.0) * 4.0
		var turn := _time * pace + i * 2.4
		var at := middle + Vector3(cos(turn) * (0.7 + 0.5 * sin(i * 1.7)), sin(turn * 1.3 + i) * 0.55, sin(turn) * (0.7 + 0.5 * cos(i * 2.3))) * size
		_bees.multimesh.set_instance_transform(number, Transform3D(Basis(Vector3.UP, -turn), at))
