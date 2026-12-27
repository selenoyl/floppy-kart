class_name HouseWindup
extends HouseHazard
## A clockwork mouse that goes to and fro over the road until the end of time. Its x runs across the road.

const SPEED := 7.0
const TURN_SECONDS := 0.6
const REACH := 1.9
const PUSH := 4.0
const LIFT := 4.0
const WADDLE := 0.09
const KEY_SPEED := 5.0

@export var reach := 15.0
@export var delay := 0.0


## Where it is, and how far it has turned round, from 0 to 1.
func _place(time: float) -> Vector2:
	var there := 2.0 * reach / SPEED
	var at := fposmod(time + delay, 2.0 * (there + TURN_SECONDS))
	if at < there:
		return Vector2(at * SPEED - reach, 0.0)
	at -= there
	if at < TURN_SECONDS:
		return Vector2(reach, at / TURN_SECONDS)
	at -= TURN_SECONDS
	if at < there:
		return Vector2(reach - at * SPEED, 1.0)
	return Vector2(-reach, 1.0 + (at - there) / TURN_SECONDS)


func _pose(time: float) -> void:
	var place := _place(time)
	$Mouse.position.x = place.x
	$Mouse.basis = Basis(Vector3.UP, place.y * PI) * Basis(Vector3.RIGHT, sin(time * 17.0) * WADDLE)
	$Mouse/Key.rotation.x = time * KEY_SPEED


func _threaten(time: float) -> void:
	var place := _place(time)
	var way := global_basis.x * cos(place.y * PI) * PUSH + Vector3.UP * LIFT
	_strike(global_transform * Vector3(place.x, 1.4, 0.0), REACH, way, 3.0, Items.Event.BONK, "", 0.15, 0.2)
