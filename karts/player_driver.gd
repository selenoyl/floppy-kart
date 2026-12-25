extends Node
## Passes the player's input to the kart above it.

@onready var _kart: Kart = get_parent()


func _physics_process(_delta: float) -> void:
	_kart.throttle = Input.get_axis("brake", "accelerate")
	_kart.steer = Input.get_axis("steer_right", "steer_left")
	_kart.drift_held = Input.is_action_pressed("drift")
