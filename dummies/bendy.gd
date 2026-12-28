class_name Bendy
extends RefCounted
## Puts a loose spring in every joint of a dummy on its feet or in a seat, so
## limbs lag behind the pose they are asked for and swing past it. Also squashes
## the knees after a landing.

## How stiff each joint is, and how soon it stops swinging (1 is no swing).
const SPRINGS := {
	"Torso": Vector2(150, 0.3), "Head": Vector2(130, 0.26),
	"ArmL": Vector2(150, 0.32), "ForearmL": Vector2(110, 0.28),
	"ArmR": Vector2(150, 0.32), "ForearmR": Vector2(110, 0.28),
	"ThighL": Vector2(900, 0.8), "ShinL": Vector2(700, 0.7),
	"ThighR": Vector2(900, 0.8), "ShinR": Vector2(700, 0.7),
}
## For moves that have to be on time, such as punches.
const FIRM_STIFFNESS := 1600.0
const FIRM_DAMPING := 0.75
const CROUCH_STIFFNESS := 170.0
const CROUCH_DAMPING := 4.5
const MOST_CROUCH := 1.0
## Staying down on purpose.
const LOW := 1.12
const DOWN_SECONDS := 0.16
## From the hip to the floor, for how far a crouch lowers the body.
const LEG := 0.6

## How deep the knees are bent, in radians at the hip.
var crouch := 0.0

var _angles := {}
var _speeds := {}
var _crouch_speed := 0.0
## From 0 to 1, how far down it is on purpose.
var _low := 0.0


## Jumps straight to a pose, without swinging.
func snap(angles: Dictionary) -> void:
	_angles = angles.duplicate()
	for part: String in angles:
		_speeds[part] = Vector3.ZERO
	crouch = 0.0
	_crouch_speed = 0.0


## Moves towards the given pose and returns where the joints are now.
func follow(wanted: Dictionary, delta: float, is_firm := false) -> Dictionary:
	if _angles.is_empty():
		snap(wanted)
	for part: String in wanted:
		var spring: Vector2 = SPRINGS[part]
		var stiffness := maxf(spring.x, FIRM_STIFFNESS) if is_firm else spring.x
		var damping := maxf(spring.y, FIRM_DAMPING) if is_firm else spring.y
		var gap: Vector3 = wanted[part] - _angles[part]
		_speeds[part] += (gap * stiffness - _speeds[part] * 2.0 * damping * sqrt(stiffness)) * delta
		_angles[part] += _speeds[part] * delta
	return _angles.duplicate()


## Where the joints are now.
func pose() -> Dictionary:
	return _angles.duplicate()


## Gives a joint a knock, in radians a second.
func kick(part: String, push: Vector3) -> void:
	if part in _speeds:
		_speeds[part] += push


## Keeps a joint from going further than this, and lets it bounce back a little.
func stop_at(part: String, axis: int, least: float, most: float) -> void:
	var angle: float = _angles[part][axis]
	if angle < least or angle > most:
		_angles[part][axis] = clampf(angle, least, most)
		_speeds[part][axis] *= -0.3


func land(speed: float) -> void:
	_crouch_speed += speed


func run_crouch(delta: float, stays_low := false) -> void:
	_low = move_toward(_low, 1.0 if stays_low else 0.0, delta / DOWN_SECONDS)
	_crouch_speed += (-crouch * CROUCH_STIFFNESS - _crouch_speed * CROUCH_DAMPING * 2.0) * delta
	crouch += _crouch_speed * delta
	if crouch < 0.0 or crouch > MOST_CROUCH:
		crouch = clampf(crouch, 0.0, MOST_CROUCH)
		_crouch_speed *= -0.25


## Folds the legs under the body. Returns how far that lowers it.
func bend_knees(angles: Dictionary) -> float:
	var bent := maxf(crouch, LOW * smoothstep(0.0, 1.0, _low))
	for side: String in ["L", "R"]:
		angles["Thigh" + side].x += bent
		angles["Shin" + side].x -= bent * 2.0
	return LEG * (1.0 - cos(bent))
