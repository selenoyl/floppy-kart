class_name Kart
extends RigidBody3D
## Arcade kart: one rigid body held up by four raycast springs.
## Set throttle and steer from outside (player, AI or network).

const SPRING_LENGTH := 0.45
const WHEEL_RADIUS := 0.28
const MAX_WHEEL_ANGLE := 0.5
const SIDE_GRIP_RESPONSE := 12.0
const MIN_DRIFT_SPEED := 7.0
const DRIFT_ANGLE_RESPONSE := 4.0
## Seconds of drifting needed for each boost level, and the boost each one gives.
const BOOST_CHARGE_TIMES: Array[float] = [0.8, 1.8]
const BOOST_SECONDS: Array[float] = [0.7, 1.4]
const SPARK_COLORS: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.3, 0.7, 1.0), Color(1.0, 0.5, 0.1)]
const BOOST_ACCELERATION := 2.5
## Without a driver, karts slow down this much faster, so they are easier to
## catch up with.
const EMPTY_KART_DRAG := 4.0
const AIR_LEVELLING := 5.0
const AIR_STEERING := 2.0
const SECONDS_BEFORE_SELF_RIGHTING := 2.5
const SECONDS_BEFORE_DRIVER_FALLS_OUT := 0.5
## Losing this much speed in a single physics step counts as a crash.
const CRASH_SPEED_LOST := 8.0

@export var stats: KartStats:
	set(value):
		stats = value
		if is_node_ready():
			_apply_stats()

## -1 (brake or reverse) to 1 (full power).
var throttle := 0.0
## -1 (right) to 1 (left).
var steer := 0.0
## True while the drift button is held.
var drift_held := false
var driver: Dummy
## Whoever is hanging on to the kart from outside.
var grabbed_by: Dummy
## Online: the host decides about crashes and rescues.
var obeys_host := false
## Online: only copying what the host says, not driven on this PC.
var is_puppet := false:
	set(value):
		is_puppet = value
		gravity_scale = 0.0 if value else 1.0
## True while waiting for a race to start: the engine does nothing.
var is_held := false
var wheels_on_ground := 0
## 0 when not drifting, 1 when drifting left, -1 when drifting right.
var drift_side := 0
## Seconds of boost left.
var boost_left := 0.0

var _drift_time := 0.0
var _counter_steer_time := 0.0
var _drift_was_held := false
var _time_tipped := 0.0
var _last_velocity := Vector3.ZERO
var _body: Node3D
var _body_shapes: Array[Node] = []
var _wheel_spin := 0.0

## The part of the kart that people can touch, climb into and be hit by.
@onready var shell: AnimatableBody3D = $Shell
@onready var _sparks: Array[CPUParticles3D] = [$SparksLeft, $SparksRight]
@onready var _wheels: Array[RayCast3D] = [$FrontLeft, $FrontRight, $BackLeft, $BackRight]


func _ready() -> void:
	add_to_group("karts")
	_apply_stats()


## Speed along the direction the kart is facing. Negative in reverse.
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


## Puts the kart upright and still at a position, facing along yaw.
func place_at(point: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_end_drift()
	boost_left = 0.0
	_time_tipped = 0.0
	_last_velocity = Vector3.ZERO
	reset_physics_interpolation()


## Puts a tipped-over kart back on its wheels where it is.
func flip_upright() -> void:
	place_at(global_position + Vector3.UP, global_rotation.y)


## Online: heads for where the host says the kart is. It still bumps into things
## on the way, so hitting it feels solid.
func follow(point: Vector3, turn: Quaternion, speed: Vector3, spin: Vector3) -> void:
	var gap := point - global_position
	if gap.length() > 4.0:
		global_transform = Transform3D(Basis(turn), point)
		reset_physics_interpolation()
		gap = Vector3.ZERO
	var turn_gap := turn * quaternion.inverse()
	if turn_gap.w < 0.0:
		turn_gap = -turn_gap
	linear_velocity = speed + gap * 12.0
	angular_velocity = spin + Vector3(turn_gap.x, turn_gap.y, turn_gap.z) * 24.0


## Online: nudges the kart without disturbing how it drives.
func shift(offset: Vector3, turn: Quaternion, push: Vector3) -> void:
	global_transform = Transform3D(Basis(turn * quaternion).orthonormalized(), global_position + offset)
	linear_velocity += push
	_last_velocity += push


func is_tipped() -> bool:
	return global_basis.y.y < 0.4


## Lets go of everything, for when the driver leaves.
func release_controls() -> void:
	throttle = 0.0
	steer = 0.0
	drift_held = false


## 0 for no boost earned yet, then 1 and 2.
func boost_level() -> int:
	var level := 0
	for seconds in BOOST_CHARGE_TIMES:
		if _drift_time >= seconds:
			level += 1
	return level


func _apply_stats() -> void:
	mass = stats.mass
	if _body:
		_body.queue_free()
		for shape in _body_shapes:
			shape.queue_free()
	_body = stats.body_scene.instantiate()
	add_child(_body)
	# People bump into the real shape of the kart. The kart itself drives on a
	# simple box, which keeps the handling smooth.
	_body_shapes = _body.find_children("Solid*", "CollisionShape3D")
	for shape: CollisionShape3D in _body_shapes:
		shape.owner = null
		shape.reparent(shell, false)


func _physics_process(delta: float) -> void:
	if is_puppet:
		_last_velocity = linear_velocity
		for wheel in _wheels:
			wheel.force_raycast_update()
		_move_wheel_visuals(delta)
		return
	_check_for_crash()
	var ground_normal := _push_springs()
	boost_left = maxf(boost_left - delta, 0.0)
	_update_drift(delta)
	if wheels_on_ground > 0:
		var traction := wheels_on_ground / 4.0
		_drive(ground_normal, traction, delta)
		if drift_side != 0:
			_slide_through_corner(ground_normal, traction)
		else:
			_hold_sideways(ground_normal, traction)
			_turn(ground_normal, traction)
	else:
		_steady_in_air()
	_right_itself(delta)
	_move_wheel_visuals(delta)


func _check_for_crash() -> void:
	var lost := _last_velocity - linear_velocity
	# Landing hard is not a crash, so only count speed lost along the ground.
	var hit := Vector2(lost.x, lost.z).length()
	if driver and not obeys_host and hit > CRASH_SPEED_LOST:
		driver.kart_crashed(_last_velocity)
	_last_velocity = linear_velocity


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


func _update_drift(delta: float) -> void:
	var just_pressed := drift_held and not _drift_was_held
	_drift_was_held = drift_held
	if just_pressed and wheels_on_ground > 2:
		apply_central_impulse(Vector3.UP * stats.hop * mass)
	if drift_side == 0:
		# Steering any time while holding the button starts the drift, so a hop
		# can come first.
		if drift_held and wheels_on_ground > 2 and absf(steer) > 0.3 and forward_speed() > MIN_DRIFT_SPEED:
			drift_side = 1 if steer > 0.0 else -1
	elif not drift_held:
		var level := boost_level()
		if level > 0:
			boost_left = BOOST_SECONDS[level - 1]
		_end_drift()
	elif linear_velocity.length() < MIN_DRIFT_SPEED * 0.6:
		_end_drift()
	elif wheels_on_ground > 0:
		_drift_time += delta
		_counter_steer_time = _counter_steer_time + delta if steer * drift_side < -0.5 else 0.0
		if _counter_steer_time > stats.drift_swap_time:
			# The boost charge carries over, so linking drifts pays off.
			drift_side = -drift_side
			_counter_steer_time = 0.0
	show_sparks(drift_side != 0 and wheels_on_ground > 0, boost_left > 0.0, boost_level())


func show_sparks(drifting: bool, boosting: bool, level: int) -> void:
	for spark in _sparks:
		spark.emitting = drifting or boosting
		spark.color = SPARK_COLORS[2 if boosting else level]


func _end_drift() -> void:
	drift_side = 0
	_drift_time = 0.0
	_counter_steer_time = 0.0


func _drive(normal: Vector3, traction: float, delta: float) -> void:
	var forward := (-global_basis.z).slide(normal).normalized()
	var speed := linear_velocity.dot(forward)
	if drift_side != 0:
		speed = linear_velocity.slide(normal).length()
	var target := 0.0
	var rate := stats.coasting if driver else stats.coasting * EMPTY_KART_DRAG
	if boost_left > 0.0:
		target = stats.top_speed * stats.boost_power
		rate = stats.acceleration * BOOST_ACCELERATION
	elif is_held:
		pass
	elif throttle > 0.0:
		target = stats.top_speed * throttle
		if speed < -0.5:
			rate = stats.braking
		elif speed < target:
			rate = stats.acceleration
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
	# No turning on the spot, and steering flips in reverse like a real car.
	var target := steer * _turn_rate_at(speed) * clampf(speed / 5.0, -1.0, 1.0)
	_spin_towards(target, normal, traction)


## Bends the kart's path around the corner without losing speed, while the body
## points further into the corner than it is travelling.
func _slide_through_corner(normal: Vector3, traction: float) -> void:
	var travel := linear_velocity.slide(normal)
	var speed := travel.length()
	if speed < 1.0:
		return
	# Steering into the drift tightens it, letting go widens it, and steering
	# against it widens it further until the drift swaps sides.
	var into := steer * drift_side
	var tightness := lerpf(0.6, 1.0, into) if into > 0.0 else lerpf(0.6, 0.25, -into)
	var path_turn := _turn_rate_at(speed) * stats.drift_turn * tightness
	var forward := (-global_basis.z).slide(normal).normalized()
	var angle := travel.signed_angle_to(forward, normal) * drift_side
	# The slide builds up as the body swings in, so entry is smooth.
	var swing := clampf(angle / stats.drift_angle, 0.0, 1.0)
	var into_corner := normal.cross(travel).normalized() * drift_side
	apply_force(into_corner * speed * path_turn * swing * mass * traction, _lean_point())
	var correction := (stats.drift_angle - angle) * DRIFT_ANGLE_RESPONSE
	_spin_towards((path_turn * swing + correction) * drift_side, normal, traction)


func _turn_rate_at(speed: float) -> float:
	var speed_share := clampf(absf(speed) / stats.top_speed, 0.0, 1.0)
	return stats.turn_rate * lerpf(1.0, stats.high_speed_turn, speed_share)


func _spin_towards(target: float, normal: Vector3, traction: float) -> void:
	var spin_up := (target - angular_velocity.dot(normal)) * stats.steer_response
	apply_torque(get_inverse_inertia_tensor().inverse() * normal * spin_up * traction)


## Gently levels the kart and allows a little steering while flying.
func _steady_in_air() -> void:
	var level := global_basis.y.cross(Vector3.UP) * AIR_LEVELLING
	var steering := Vector3.UP * (steer * AIR_STEERING - angular_velocity.y)
	var damping := -Vector3(angular_velocity.x, 0.0, angular_velocity.z) * 1.5
	apply_torque(get_inverse_inertia_tensor().inverse() * (level + steering + damping))


## Rescues a kart that has been lying on its side or roof for a while.
func _right_itself(delta: float) -> void:
	if is_tipped() and not obeys_host and linear_velocity.length() < 3.0:
		_time_tipped += delta
		if driver and _time_tipped > SECONDS_BEFORE_DRIVER_FALLS_OUT:
			driver.go_limp(linear_velocity)
		if _time_tipped > SECONDS_BEFORE_SELF_RIGHTING:
			flip_upright()
	else:
		_time_tipped = 0.0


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
