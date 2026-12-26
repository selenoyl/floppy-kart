class_name LooseThing
extends RigidBody3D
## Boxes and cones: they make a noise when knocked about.

const LEAST_KNOCK := 2.5
## Whatever falls off the edge of the world stops falling here.
const BOTTOM := -70.0

var _last_velocity := Vector3.ZERO

@onready var _knock: AudioStreamPlayer3D = $Knock


func _physics_process(_delta: float) -> void:
	if sleeping or freeze:
		return
	if global_position.y < BOTTOM and get_multiplayer().is_server():
		# Gone until the next race puts it back.
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		sleeping = true
		return
	var change := _last_velocity.distance_to(linear_velocity)
	if change > LEAST_KNOCK and not _knock.playing:
		_knock.volume_db = clampf(remap(change, LEAST_KNOCK, 15.0, -16.0, -2.0), -16.0, -2.0)
		_knock.pitch_scale = randf_range(0.8, 1.25)
		_knock.play()
	_last_velocity = linear_velocity
