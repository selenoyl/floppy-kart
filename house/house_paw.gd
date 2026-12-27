class_name HousePaw
extends HouseHazard
## The cat under the sofa. It dozes, until its eyes open and a paw creeps out: then it swats at whoever passes.
## Its z points at the road.

const SECONDS := 5.0
const OUT_AT := 2.0
const OUT_SECONDS := 0.22
const SWEEP_SECONDS := 0.45
const BACK_SECONDS := 0.6
## The eyes open this long before.
const EYES_SECONDS := 1.5
const TUCKED := -30.0
const PEEKING := -20.0
const REACHING := 0.0
const SWING := 0.42
const REACH := 2.8
const PUSH := 17.0
const LIFT := 8.0
const LENGTH := 28.0
## Out of sight, the arm takes less room.
const SHORTER := 0.45

## How far to either side it moves along between swats.
@export var spread := 24.0

var _was_out := false


## Where it swats from this time, and which way.
func _spot_of(turn: int) -> float:
	return spread * sin(turn * 2.4)


## Where it lies now. It crawls along to the next spot with its eyes closed.
func _lies_at(time: float) -> float:
	var turn := floori(time / SECONDS)
	var since := fposmod(time, SECONDS) - OUT_AT
	return lerpf(_spot_of(turn), _spot_of(turn + 1), smoothstep(OUT_SECONDS + SWEEP_SECONDS + BACK_SECONDS + 0.3, SECONDS - OUT_AT, since))


func _way_of(turn: int) -> float:
	return 1.0 if posmod(turn * 7, 5) < 2 else -1.0


## How far out it is and how far it has swung.
func _pose_at(time: float) -> Vector2:
	var since := fposmod(time, SECONDS) - OUT_AT
	if since < 0.0:
		var peek := smoothstep(-EYES_SECONDS, -EYES_SECONDS + 0.4, since)
		return Vector2(lerpf(TUCKED, PEEKING, peek) + peek * 0.7 * sin(time * 9.0), 0.0)
	var out := smoothstep(0.0, OUT_SECONDS, since) * smoothstep(OUT_SECONDS + SWEEP_SECONDS + BACK_SECONDS, OUT_SECONDS + SWEEP_SECONDS, since)
	# Reaches out a bit to one side, so that it can swing all the way to the other.
	var swing := 2.0 * smoothstep(OUT_SECONDS, OUT_SECONDS + SWEEP_SECONDS, since) - 1.0
	return Vector2(lerpf(PEEKING if since < OUT_SECONDS else TUCKED, REACHING, out), SWING * swing * out)


func _pose(time: float) -> void:
	var turn := floori(time / SECONDS)
	var pose := _pose_at(time)
	var since := fposmod(time, SECONDS) - OUT_AT
	var x := _lies_at(time)
	var short := lerpf(SHORTER, 1.0, clampf((pose.x - TUCKED) / (REACHING - TUCKED), 0.0, 1.0))
	$Arm.position = Vector3(x, $Arm.position.y, -2.0)
	$Arm.rotation.y = pose.y * _way_of(turn)
	$Arm/Paw.position.z = pose.x + LENGTH * (1.0 - short)
	$Arm/Paw.scale.z = short
	$Cat.position.x = x
	$Cat/Eyes.scale.y = clampf((since + EYES_SECONDS) * 4.0, 0.03, 1.0) * clampf((OUT_SECONDS + SWEEP_SECONDS + BACK_SECONDS - since) * 4.0, 0.03, 1.0)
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
