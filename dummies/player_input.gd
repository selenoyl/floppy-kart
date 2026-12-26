class_name PlayerInput
extends Node
## Passes the player's input to the dummy above it, and to the kart it is driving.

## Buttons that do something when pressed.
const JUMP := 1
const FLOP := 2
const INTERACT := 4
const USE := 8
const RESET := 16
const NEXT_KART := 32
const DROP := 64
const ACTIONS := {
	"jump": JUMP, "go_limp": FLOP, "interact": INTERACT, "use_item": USE,
	"reset_kart": RESET, "next_kart": NEXT_KART, "drop_item": DROP,
}
## Buttons that do something while held.
const HOLD_LIMP := 1
const HOLD_GRAB := 2
const HOLD_DRIFT := 4
const HOLD_SWING := 8

@export var camera: FollowCamera

## Off while a menu is open.
var is_listening := true

var _presses := 0

@onready var _dummy: Dummy = get_parent()
@onready var _level: Level = owner


func _ready() -> void:
	_dummy.follows_aim = true


func _physics_process(_delta: float) -> void:
	var stick := Vector2.ZERO
	var drive := Vector2.ZERO
	var is_done := _level.is_done(_dummy)
	if is_done and _dummy.kart:
		drive = _level.drive_itself(_dummy.kart)
	elif is_listening and not is_done:
		stick = Input.get_vector("steer_left", "steer_right", "move_forward", "move_back")
		drive = Vector2(Input.get_axis("steer_right", "steer_left"), Input.get_axis("brake", "accelerate"))
	var held := held_buttons()
	_dummy.move_input = Basis(Vector3.UP, camera.yaw) * Vector3(stick.x, 0.0, stick.y)
	_dummy.aim = -camera.global_basis.z
	_dummy.grab_held = held & HOLD_GRAB
	_dummy.limp_held = held & HOLD_LIMP
	_dummy.swing_held = held & HOLD_SWING
	if _dummy.state == Dummy.State.DRIVING:
		_dummy.kart.steer = drive.x
		_dummy.kart.throttle = drive.y
		_dummy.kart.drift_held = held & HOLD_DRIFT


func _unhandled_input(event: InputEvent) -> void:
	if not is_listening or _level.is_done(_dummy):
		return
	for action: String in ACTIONS:
		# Space is both jump and drift, so don't stop at the first match.
		if event.is_action_pressed(action):
			_presses |= ACTIONS[action]
			_level.press(_dummy, ACTIONS[action])


func held_buttons() -> int:
	if not is_listening or _level.is_done(_dummy):
		return 0
	return (int(Input.is_action_pressed("go_limp")) * HOLD_LIMP
			| int(Input.is_action_pressed("grab")) * HOLD_GRAB
			| int(Input.is_action_pressed("drift")) * HOLD_DRIFT
			| int(Input.is_action_pressed("use_item")) * HOLD_SWING)


## The buttons pressed since this was last called.
func take_presses() -> int:
	var presses := _presses
	_presses = 0
	return presses
