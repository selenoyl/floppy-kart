extends Node
## Passes the player's input to the dummy above it, and to the kart it is driving.

@export var camera: FollowCamera

@onready var _dummy: Dummy = get_parent()


func _physics_process(_delta: float) -> void:
	var stick := Input.get_vector("steer_left", "steer_right", "move_forward", "move_back")
	_dummy.move_input = Basis(Vector3.UP, camera.yaw) * Vector3(stick.x, 0.0, stick.y)
	if _dummy.kart:
		_dummy.kart.throttle = Input.get_axis("brake", "accelerate")
		_dummy.kart.steer = Input.get_axis("steer_right", "steer_left")
		_dummy.kart.drift_held = Input.is_action_pressed("drift")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_dummy.jump()
	elif event.is_action_pressed("interact"):
		_dummy.interact()
