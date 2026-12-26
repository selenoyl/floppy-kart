class_name DealerBrain
extends PatronBrain
## Deals blackjack. Stands behind the table, and goes back there after settling
## any arguments.

const AT_WORK := 0.45

var _post := Vector3.INF
var _yaw := 0.0


func _ready() -> void:
	super()
	_post = _dummy.global_position
	_yaw = _dummy.global_rotation.y


## Whether the game can go on.
func is_at_work() -> bool:
	return _foe == null and _dummy.state == Dummy.State.ON_FOOT and _post.is_finite() and (_dummy.global_position - _post).slide(Vector3.UP).length() < AT_WORK


func _go_and_sit(delta: float) -> void:
	if is_at_work():
		_walked_for = 0.0
		_dummy.global_rotation.y = lerp_angle(_dummy.global_rotation.y, _yaw, 6.0 * delta)
		return
	var gap := (Patio.by_the_door(_dummy.global_position, _post) - _dummy.global_position).slide(Vector3.UP)
	_walked_for += delta
	if _walked_for > SECONDS_BEFORE_SKIPPING_THE_WALK:
		_walked_for = 0.0
		_dummy.place_at(_post, _yaw)
	else:
		_dummy.move_input = gap.normalized() * 0.7
