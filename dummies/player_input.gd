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
const SWAP := 128
const SWAP_SEAT := 256
## Only does something in a plane.
const WHEELS := 512
const PICKS: Array[int] = [1024, 2048, 4096, 8192]
const ACTIONS := {
	"jump": JUMP, "go_limp": FLOP, "interact": INTERACT, "use_item": USE,
	"reset_kart": RESET, "next_kart": NEXT_KART, "drop_item": DROP, "swap_item": SWAP, "swap_seat": SWAP_SEAT, "plane_wheels": WHEELS,
	"pick_1": PICKS[0], "pick_2": PICKS[1], "pick_3": PICKS[2], "pick_4": PICKS[3],
}
## Buttons that do something while held.
const HOLD_LIMP := 1
const HOLD_GRAB := 2
const HOLD_DRIFT := 4
const HOLD_SWING := 8
const HOLD_CROUCH := 16

const HELD := {"go_limp": HOLD_LIMP, "grab": HOLD_GRAB, "drift": HOLD_DRIFT, "use_item": HOLD_SWING, "crouch": HOLD_CROUCH}
## A sudden change of speed of this much, in m/s, can be felt in the controller.
const BUMP := 5.0

@export var camera: FollowCamera

## Off while a menu is open.
var is_listening := true:
	set(on):
		if on and not is_listening:
			for action: String in HELD:
				_is_stale[action] = Input.is_action_pressed(action)
		is_listening = on

var _presses := 0
## Buttons held down since a menu closed. They don't count until let go.
var _is_stale := {}
var _speed_before := Vector3.ZERO
var _was_limp := false
var _boosts := 0
var _until_rumble := 0.0

@onready var _dummy: Dummy = get_parent()
@onready var _level: Level = owner


func _ready() -> void:
	_dummy.follows_aim = true


func _physics_process(delta: float) -> void:
	_feel(delta)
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
	_dummy.aim = camera.way_of_aim()
	_dummy.grab_held = held & HOLD_GRAB
	_dummy.limp_held = held & HOLD_LIMP
	_dummy.swing_held = held & HOLD_SWING
	_dummy.crouch_held = held & HOLD_CROUCH
	_dummy.pull = camera.pull
	if _dummy.state == Dummy.State.DRIVING and _dummy.spot == 0:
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
	var held := 0
	for action: String in HELD:
		if not Input.is_action_pressed(action):
			_is_stale[action] = false
		elif not _is_stale.get(action, false):
			held |= HELD[action]
	return held


## Hits, falls and boosts, as felt in a controller.
func _feel(delta: float) -> void:
	var kart := _dummy.kart
	var speed := kart.linear_velocity if kart else _dummy.velocity
	var bump := speed.distance_to(_speed_before)
	_speed_before = speed
	var is_limp := _dummy.state == Dummy.State.LIMP
	var boosts := kart.boosts_shown if kart else 0
	_until_rumble -= delta
	if _until_rumble <= 0.0:
		if is_limp and not _was_limp:
			Gamepad.rumble(0.5, 0.9, 0.35)
			_until_rumble = 0.35
		elif bump > BUMP and not is_limp:
			Gamepad.rumble(0.3, clampf(bump / 20.0, 0.3, 1.0), 0.2)
			_until_rumble = 0.25
		elif boosts > _boosts:
			Gamepad.rumble(0.6, 0.15, 0.3)
			_until_rumble = 0.3
	_was_limp = is_limp
	_boosts = boosts


## The buttons pressed since this was last called.
func take_presses() -> int:
	var presses := _presses
	_presses = 0
	return presses
