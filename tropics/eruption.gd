class_name Eruption
extends Node3D
## The volcano has had enough: burning rocks come down everywhere, and the
## ground shakes. Every PC runs its own, and pushes only the karts it drives
## itself.

const SHAKE := 0.012
const THUMP_EVERY := 1.6
const THUMP := 3.2

var level: TropicTrack
var seconds := 14.0

var _time := 0.0
var _until_thump := 1.2
var _boom := AudioStreamPlayer.new()


func _ready() -> void:
	top_level = true
	add_child(level.get_node("Coconuts").new_rain(seconds))
	level.set_erupting(true)
	_boom.stream = preload("res://sounds/kaboom.wav")
	_boom.volume_db = -4.0
	add_child(_boom)
	_boom.play()
	# After every camera has had its say.
	process_priority = 1000


## Leaves with the malfunction, also in the middle of it.
func _exit_tree() -> void:
	if is_instance_valid(level):
		level.set_erupting(false)


func strength() -> float:
	return smoothstep(0.0, 0.6, _time) * smoothstep(0.0, 1.5, seconds - _time)


func _physics_process(delta: float) -> void:
	_time += delta
	_until_thump -= delta
	if _until_thump > 0.0 or strength() < 0.8:
		return
	_until_thump = THUMP_EVERY
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if not kart.is_puppet and kart.is_on_ground() and not kart.is_held:
			kart.shift(Vector3.ZERO, Quaternion.IDENTITY, Vector3.UP * THUMP * randf_range(0.6, 1.1))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and strength() > 0.0:
		var shake := SHAKE * strength() * (0.5 + 0.5 * smoothstep(0.5, 1.0, sin(_time * 3.9)))
		camera.rotate_object_local(Vector3.RIGHT, sin(_time * 47.0) * shake)
		camera.rotate_object_local(Vector3.BACK, sin(_time * 39.0) * shake)
