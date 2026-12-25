extends Camera3D
## Follows behind the target and widens the view as it speeds up.

@export var target: Kart
@export var distance := 5.5
@export var height := 2.6
@export var follow_speed := 7.0
@export var normal_fov := 70.0
@export var fast_fov := 88.0

var _heading := Vector3.FORWARD


func _ready() -> void:
	# This moves every drawn frame, so it must not be interpolated as well.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	snap()


## Jumps straight behind the target.
func snap() -> void:
	_heading = _flat_forward(target.global_basis)
	_place(target.global_position)


func _process(delta: float) -> void:
	var seen := target.get_global_transform_interpolated()
	var weight := 1.0 - exp(-follow_speed * delta)
	_heading = _heading.slerp(_flat_forward(seen.basis), weight).normalized()
	_place(seen.origin)
	var speed_share := clampf(target.forward_speed() / target.stats.top_speed, 0.0, 1.0)
	fov = lerpf(fov, lerpf(normal_fov, fast_fov, speed_share), weight)


func _place(point: Vector3) -> void:
	global_position = point - _heading * distance + Vector3.UP * height
	look_at(point + Vector3.UP * 0.8 + _heading * 2.0)


func _flat_forward(from: Basis) -> Vector3:
	var flat := Vector3(-from.z.x, 0.0, -from.z.z)
	# Pointing straight up or down has no heading, so keep the last one.
	return flat.normalized() if flat.length() > 0.2 else _heading
