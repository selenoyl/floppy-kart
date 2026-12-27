class_name HousePaw
extends HouseHazard
## The cat under the sofa. First there are eyes, then there is a paw. Its z points at the road.

const SECONDS := 5.0
const OUT_AT := 2.0
const OUT_SECONDS := 0.22
const SWEEP_SECONDS := 0.45
const BACK_SECONDS := 0.6
## The eyes open this long before.
const EYES_SECONDS := 1.5
const TUCKED := -30.0
const PEEKING := -25.0
const SWING := 0.42
const REACH := 2.8
const PUSH := 17.0
const LIFT := 8.0
const LENGTH := 28.0

## How far to either side it moves along between swats.
@export var spread := 24.0

var _was_out := false


## Where it swats from this time, and which way.
func _spot_of(turn: int) -> float:
	return spread * sin(turn * 2.4)


func _way_of(turn: int) -> float:
	return 1.0 if posmod(turn * 7, 5) < 2 else -1.0


## How far out it is and how far it has swung.
func _pose_at(time: float) -> Vector2:
	var since := fposmod(time, SECONDS) - OUT_AT
	if since < 0.0:
		var peek := smoothstep(-EYES_SECONDS, -EYES_SECONDS + 0.4, since)
		return Vector2(lerpf(TUCKED, PEEKING, peek) + peek * 0.7 * sin(time * 9.0), -SWING)
	var out := smoothstep(0.0, OUT_SECONDS, since) * smoothstep(OUT_SECONDS + SWEEP_SECONDS + BACK_SECONDS, OUT_SECONDS + SWEEP_SECONDS, since)
	return Vector2(lerpf(PEEKING if since < OUT_SECONDS else TUCKED, 0.0, out), SWING * (2.0 * smoothstep(OUT_SECONDS, OUT_SECONDS + SWEEP_SECONDS, since) - 1.0))


func _pose(time: float) -> void:
	var turn := floori(time / SECONDS)
	var pose := _pose_at(time)
	var since := fposmod(time, SECONDS) - OUT_AT
	$Arm.position = Vector3(_spot_of(turn), $Arm.position.y, -2.0)
	$Arm.rotation.y = pose.y * _way_of(turn)
	$Arm/Paw.position.z = pose.x
	$Eyes.position.x = _spot_of(turn) + 6.0 * _way_of(turn)
	var is_blinking := fposmod(time, 1.7) < 0.12
	$Eyes.scale.y = 0.05 if is_blinking else clampf((since + EYES_SECONDS) * 4.0, 0.01, 1.0) * clampf((SECONDS - OUT_AT - since - 0.4) * 4.0, 0.01, 1.0)
	var is_out := since > 0.0 and since < SWEEP_SECONDS
	if is_out and not _was_out:
		$Swish.play()
	_was_out = is_out


func _threaten(time: float) -> void:
	var since := fposmod(time, SECONDS) - OUT_AT
	if since < OUT_SECONDS * 0.6 or since > OUT_SECONDS + SWEEP_SECONDS + 0.1:
		return
	var turn := floori(time / SECONDS)
	var pose := _pose_at(time)
	var arm := global_transform * Transform3D(Basis(Vector3.UP, pose.y * _way_of(turn)), Vector3(_spot_of(turn), 1.6, -2.0))
	var way := arm.basis.x * _way_of(turn) * PUSH + Vector3.UP * LIFT
	for share: float in [1.0, 0.8, 0.6, 0.4]:
		_strike(arm * Vector3(0.0, 0.0, LENGTH * share + pose.x - 1.5), REACH, way, 2.0, Items.Event.GLOVE, "pawed", 0.35)
