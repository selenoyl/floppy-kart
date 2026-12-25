class_name Kart
extends RigidBody3D
## Arcade kart: one rigid body held up by four raycast springs.
## Set throttle and steer from outside (player, AI or network).

const SPRING_LENGTH := 0.45
const WHEEL_RADIUS := 0.28
const MAX_WHEEL_ANGLE := 0.5
const SIDE_GRIP_RESPONSE := 12.0

@export var stats: KartStats:
	set(value):
		stats = value
		if is_node_ready():
			_apply_stats()

## -1 (brake or reverse) to 1 (full power).
var throttle := 0.0
## -1 (right) to 1 (left).
var steer := 0.0
var wheels_on_ground := 0

var _body: Node3D
var _wheel_spin := 0.0

@onready var _wheels: Array[RayCast3D] = [$FrontLeft, $FrontRight, $BackLeft, $BackRight]


func _ready() -> void:
	_apply_stats()


## Speed along the direction the kart is facing. Negative in reverse.
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


## Puts the kart upright and still at a position, facing along yaw.
func place_at(point: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()


func _apply_stats() -> void:
	mass = stats.mass
	if _body:
		_body.queue_free()
	_body = stats.body_scene.instantiate()
	add_child(_body)


func _physics_process(delta: float) -> void:
	var ground_normal := _push_springs()
	if wheels_on_ground > 0:
		var traction := wheels_on_ground / 4.0
		_drive(ground_normal, traction, delta)
		_hold_sideways(ground_normal, traction)
		_turn(ground_normal, traction)
	_move_wheel_visuals(delta)


## Holds the body up. Returns the average normal of the ground under the wheels.
func _push_springs() -> Vector3:
	var omega := TAU * stats.spring_frequency
	var stiffness := mass / 4.0 * omega * omega
	var damping := mass / 4.0 * 2.0 * stats.spring_damping * omega
	var normal_sum := Vector3.ZERO
	wheels_on_ground = 0
	for wheel in _wheels:
		wheel.force_raycast_update()
		if not wheel.is_colliding():
			continue
		wheels_on_ground += 1
		var normal := wheel.get_collision_normal()
		normal_sum += normal
		var length := wheel.global_position.distance_to(wheel.get_collision_point())
		var squash := SPRING_LENGTH + WHEEL_RADIUS - length
		var offset := wheel.global_position - global_position
		var point_velocity := linear_velocity + angular_velocity.cross(offset)
		var push := squash * stiffness - point_velocity.dot(normal) * damping
		apply_force(normal * maxf(push, 0.0), offset)
	return normal_sum.normalized() if normal_sum.length() > 0.01 else Vector3.UP


func _drive(normal: Vector3, traction: float, delta: float) -> void:
	var forward := (-global_basis.z).slide(normal).normalized()
	var speed := linear_velocity.dot(forward)
	var target := 0.0
	var rate := stats.coasting
	if throttle > 0.0:
		target = stats.top_speed * throttle
		rate = stats.braking if speed < -0.5 else stats.acceleration
	elif throttle < 0.0:
		target = stats.reverse_speed * throttle
		rate = stats.braking if speed > 0.5 else stats.acceleration
	var change := move_toward(speed, target, rate * delta) - speed
	apply_force(forward * change / delta * mass * traction, _lean_point())


func _hold_sideways(normal: Vector3, traction: float) -> void:
	var right := global_basis.x.slide(normal).normalized()
	var slide := linear_velocity.dot(right)
	var push := clampf(-slide * SIDE_GRIP_RESPONSE, -stats.grip, stats.grip)
	apply_force(right * push * mass * traction, _lean_point())


func _turn(normal: Vector3, traction: float) -> void:
	var speed := forward_speed()
	var speed_share := clampf(absf(speed) / stats.top_speed, 0.0, 1.0)
	var rate := stats.turn_rate * lerpf(1.0, stats.high_speed_turn, speed_share)
	# No turning on the spot, and steering flips in reverse like a real car.
	var target := steer * rate * clampf(speed / 5.0, -1.0, 1.0)
	var spin_up := (target - angular_velocity.dot(normal)) * stats.steer_response
	apply_torque(get_inverse_inertia_tensor().inverse() * normal * spin_up * traction)


## Pushing below the centre of mass makes the body lean.
func _lean_point() -> Vector3:
	return -global_basis.y * stats.lean


func _move_wheel_visuals(delta: float) -> void:
	_wheel_spin = wrapf(_wheel_spin - forward_speed() / WHEEL_RADIUS * delta, 0.0, TAU)
	for i in _wheels.size():
		var wheel := _wheels[i]
		var visual: Node3D = wheel.get_node("Visual")
		var drop := SPRING_LENGTH
		if wheel.is_colliding():
			drop = wheel.global_position.distance_to(wheel.get_collision_point()) - WHEEL_RADIUS
		var angle := steer * MAX_WHEEL_ANGLE if i < 2 else 0.0
		visual.position.y = -drop
		visual.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, _wheel_spin)
