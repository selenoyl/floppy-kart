class_name PlayerInput
extends Node
## Passes the player's input to the dummy above it, and to the kart it is driving.

const JUMP := 1
const FLOP := 2

@export var camera: FollowCamera

## Off while a menu is open.
var is_listening := true
## Karts and grabbing don't work online yet.
var can_grab := true

var _presses := 0

@onready var _dummy: Dummy = get_parent()


func _physics_process(_delta: float) -> void:
	var stick := Vector2.ZERO
	if is_listening:
		stick = Input.get_vector("steer_left", "steer_right", "move_forward", "move_back")
	_dummy.move_input = Basis(Vector3.UP, camera.yaw) * Vector3(stick.x, 0.0, stick.y)
	_dummy.aim = -camera.global_basis.z
	_dummy.grab_held = is_listening and can_grab and Input.is_action_pressed("grab")
	_dummy.limp_held = is_listening and Input.is_action_pressed("go_limp")
	if _dummy.state == Dummy.State.DRIVING:
		_dummy.kart.throttle = Input.get_axis("brake", "accelerate")
		_dummy.kart.steer = Input.get_axis("steer_right", "steer_left")
		_dummy.kart.drift_held = Input.is_action_pressed("drift")


func _unhandled_input(event: InputEvent) -> void:
	if not is_listening:
		return
	if event.is_action_pressed("jump"):
		_dummy.jump()
		_presses |= JUMP
	elif event.is_action_pressed("interact"):
		_dummy.interact()
	elif event.is_action_pressed("go_limp"):
		_dummy.flop()
		_presses |= FLOP
	elif event.is_action_pressed("use_item"):
		_dummy.use_item()


## The buttons pressed since this was last called.
func take_presses() -> int:
	var presses := _presses
	_presses = 0
	return presses
