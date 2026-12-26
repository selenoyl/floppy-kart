class_name TreeTimber
extends Node3D
## Somebody has turned up with a chainsaw, and he is a lot bigger than us. While
## he saws, the whole tree sways and everything loose in it comes down. Every PC
## runs its own, and pushes only the karts it drives itself.

const RISE_SECONDS := 2.2
const DEEP := 135.0
const SAWS := 3.4
const STROKE := 7.0
const SWAY_PACE := 1.55
## How hard the tree throws karts from side to side.
const PUSH := 46.0
const WALKER_PUSH := 9.0
const LEAN := 0.13
const MOST_SWAY := 2.6

var level: TreehouseTrack
var seconds := 14.0

var _time := 0.0
var _giant: Node3D
var _saw: Node3D
var _home := Vector3.ZERO


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_giant = level.get_node("Lumberjack")
	_saw = _giant.get_node("Saw")
	_home = _giant.position
	_giant.show()
	_giant.get_node("Roar").play()
	_giant.get_node("Saw/Dust").emitting = true
	var rain := level.get_node("Acorns").new_rain(seconds) as TreeAcorns
	add_child(rain)
	# After every camera has had its say.
	process_priority = 1000


## Leaves with the malfunction, also in the middle of it.
func _exit_tree() -> void:
	level.sway = 1.0
	if is_instance_valid(_giant):
		_giant.hide()
		_giant.position = _home
		_giant.get_node("Roar").stop()
		_giant.get_node("Saw/Dust").emitting = false


## 0 while nothing sways, up to 1.
func strength() -> float:
	return smoothstep(0.8, 3.0, _time) * smoothstep(0.0, 1.5, seconds - _time)


func _lean() -> float:
	return sin(_time * SWAY_PACE) * strength()


func _physics_process(delta: float) -> void:
	_time += delta
	var power := strength()
	level.sway = lerpf(1.0, MOST_SWAY, power)
	var push := Vector3.RIGHT * _lean() * delta
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not kart.is_puppet and kart.wheels_on_ground > 0 and not kart.is_held:
			kart.shift(Vector3.ZERO, Quaternion.IDENTITY, push.slide(kart.up) * PUSH)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.state == Dummy.State.ON_FOOT and not dummy.is_puppet and dummy.is_on_floor():
			dummy.velocity += push * WALKER_PUSH
	if level.items.is_host:
		for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
			if power > 0.4:
				prop.sleeping = false
				prop.linear_velocity += push * PUSH * 0.6


func _process(_delta: float) -> void:
	var up := smoothstep(0.0, RISE_SECONDS, _time) * smoothstep(0.0, RISE_SECONDS * 0.7, seconds - _time)
	var bob := sin(_time * SAWS)
	_giant.position = _home + Vector3.DOWN * DEEP * (1.0 - up) + Vector3.UP * absf(bob) * 1.2 * up
	_giant.rotation.z = bob * 0.025
	_saw.position.z = bob * STROKE * up + randf_range(-0.12, 0.12)
	_saw.position.y = randf_range(-0.12, 0.12)
	var camera := get_viewport().get_camera_3d()
	if camera and strength() > 0.0:
		# The world leans the way the tree does, seen from wherever this looks.
		var facing := camera.global_basis
		camera.global_basis = facing.rotated(facing.z.normalized(), _lean() * LEAN * clampf(facing.x.x, -1.0, 1.0) + sin(_time * 31.0) * 0.004 * strength())
