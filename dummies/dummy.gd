class_name Dummy
extends CharacterBody3D
## A crash test dummy. While upright its parts are posed by code; when hit they
## become a ragdoll until it gets back up.
## Set move_input from outside (player, AI or network).

signal kart_changed(kart: Kart)

enum State { ON_FOOT, DRIVING, LIMP, GETTING_UP }

const RUN_SPEED := 6.5
const GROUND_ACCELERATION := 26.0
const AIR_ACCELERATION := 9.0
const JUMP_SPEED := 7.5
const TURN_RESPONSE := 12.0
## A kart closing in faster than this knocks the dummy down.
const KNOCKDOWN_SPEED := 5.0
## Landing faster than this knocks the dummy down.
const HARD_LANDING_SPEED := 15.0
const MIN_LIMP_SECONDS := 1.5
const MAX_LIMP_SECONDS := 6.0
const GET_UP_SECONDS := 0.45
const REACH := 2.4
const BAIL_OUT_SPEED := 7.0
## Being thrown out again right after getting in is no fun.
const SAFE_SECONDS_IN_KART := 3.0
const HIP_HEIGHT := 0.6
const SEATED_HIP_HEIGHT := 0.09
const CONES_AND_WORLD := 1
const KARTS := 2
const PARTS := 8
const EVERYTHING := 15

## Which part each part hangs from. Legs hang from the root so that leaning the
## torso does not swing them.
const PARENTS := {
	"Torso": "", "Head": "Torso",
	"ArmL": "Torso", "ForearmL": "ArmL", "ArmR": "Torso", "ForearmR": "ArmR",
	"ThighL": "", "ShinL": "ThighL", "ThighR": "", "ShinR": "ThighR",
}

@export var paint := Color(0.98, 0.78, 0.1)

## Direction to run in, flat, length 0 to 1.
var move_input := Vector3.ZERO
var state := State.ON_FOOT
var kart: Kart

var _parts := {}
var _rest := {}
var _pivots := {}
var _state_time := 0.0
var _stride := 0.0
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _last_velocity := Vector3.ZERO
var _limp_pose := {}
var _ignored_kart: Kart

@onready var torso: RigidBody3D = $Parts/Torso
@onready var _capsule: CollisionShape3D = $Capsule


func _ready() -> void:
	for part: RigidBody3D in $Parts.get_children():
		_parts[part.name] = part
		_rest[part.name] = part.transform
		_pivots[part.name] = Vector3(0, HIP_HEIGHT, 0)
		for other: RigidBody3D in $Parts.get_children():
			part.add_collision_exception_with(other)
	for joint: Node3D in $Joints.get_children():
		_pivots[joint.name] = joint.position
	var material := StandardMaterial3D.new()
	material.albedo_color = paint
	for mesh: MeshInstance3D in find_children("Paint*", "MeshInstance3D"):
		mesh.material_override = material
	var chest: MeshInstance3D = $Parts/Torso/PaintBody
	var skin: ShaderMaterial = chest.mesh.surface_get_material(0).duplicate()
	skin.set_shader_parameter("paint", paint)
	chest.material_override = skin
	_pose(_standing_angles(), global_transform)
	_reset_interpolation()


func _physics_process(delta: float) -> void:
	_state_time += delta
	match state:
		State.ON_FOOT:
			_walk(delta)
			_check_for_karts()
		State.DRIVING:
			_ride(delta)
		State.LIMP:
			_flop()
		State.GETTING_UP:
			_get_up()


## Moves the dummy, on its feet, to a point.
func place_at(point: Vector3, yaw: float) -> void:
	_leave_kart()
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point)
	velocity = Vector3.ZERO
	_stand_up()
	_pose(_standing_angles(), global_transform)
	_reset_interpolation()


func jump() -> void:
	if state == State.ON_FOOT and is_on_floor():
		velocity.y = JUMP_SPEED


## Gets into a nearby kart, heaves a tipped one upright, or gets out.
func interact() -> void:
	if state == State.DRIVING:
		_get_out()
	elif state == State.ON_FOOT:
		var near := nearest_kart()
		if near == null:
			return
		if near.is_tipped():
			near.flip_upright()
		else:
			get_in(near)


## The closest empty kart within reach, or null.
func nearest_kart(reach := REACH) -> Kart:
	var best: Kart = null
	for other: Kart in get_tree().get_nodes_in_group("karts"):
		var distance := global_position.distance_to(other.global_position)
		if other.driver == null and distance < reach:
			best = other
			reach = distance
	return best


func get_in(new_kart: Kart) -> void:
	_leave_kart()
	_stand_up()
	kart = new_kart
	kart.driver = self
	state = State.DRIVING
	_state_time = 0.0
	_capsule.disabled = true
	_last_velocity = kart.linear_velocity
	kart_changed.emit(kart)


## Called by the kart when it hits something hard.
func kart_crashed(speed_before: Vector3) -> void:
	if _state_time > SAFE_SECONDS_IN_KART:
		go_limp(speed_before * 0.85 + Vector3.UP * 5.0)


## Turns into a ragdoll flying at the given velocity.
func go_limp(launch: Vector3) -> void:
	if state == State.LIMP:
		return
	_ignore_kart(kart)
	_leave_kart()
	state = State.LIMP
	_state_time = 0.0
	_capsule.disabled = true
	var tumble := launch.cross(Vector3.UP) * -0.25 + _random_vector(3.0)
	for part: RigidBody3D in _parts.values():
		part.collision_layer = PARTS
		part.collision_mask = EVERYTHING
		part.freeze = false
		part.linear_velocity = launch + tumble.cross(part.global_position - torso.global_position)
		part.angular_velocity = tumble + _random_vector(4.0)


func _walk(delta: float) -> void:
	var wanted := move_input.limit_length() * RUN_SPEED
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(wanted, (GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION) * delta)
	var fall_speed := velocity.y - get_gravity().y * -delta
	velocity = Vector3(flat.x, fall_speed, flat.z)
	move_and_slide()
	if is_on_floor() and fall_speed < -HARD_LANDING_SPEED:
		go_limp(Vector3(flat.x, 2.0, flat.z))
		return
	_kick_loose_things()
	if move_input.length() > 0.1:
		var facing := atan2(-move_input.x, -move_input.z)
		global_rotation = Vector3(0.0, lerp_angle(global_rotation.y, facing, 1.0 - exp(-TURN_RESPONSE * delta)), 0.0)
	_wobble(velocity, delta)
	_stride += flat.length() * delta * 2.1
	_pose(_running_angles(flat.length() / RUN_SPEED) if is_on_floor() else _falling_angles(), global_transform)


## Small loose things get shoved along instead of acting like walls.
func _kick_loose_things() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body and body.mass < 50.0:
			body.apply_impulse(-hit.get_normal() * body.mass * 2.0, hit.get_position() - body.global_position)


func _check_for_karts() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.5
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.8)
	query.collision_mask = KARTS
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var other := hit.collider as Kart
		if other == null:
			continue
		var closing := other.linear_velocity - velocity
		var towards_me := (global_position - other.global_position).normalized()
		if closing.dot(towards_me) > KNOCKDOWN_SPEED:
			go_limp(other.linear_velocity * 1.05 + Vector3.UP * (2.0 + closing.length() * 0.2))
			# Hitting people costs the driver some speed.
			other.apply_central_impulse(-closing * 38.0)
			return


func _ride(delta: float) -> void:
	velocity = kart.linear_velocity
	_wobble(velocity, delta)
	var seat := kart.global_transform.translated_local(
			kart.stats.seat - Vector3(0, HIP_HEIGHT - SEATED_HIP_HEIGHT, 0))
	global_transform = seat
	_pose(_driving_angles(), seat)


func _get_out() -> void:
	var old_kart := kart
	if old_kart.linear_velocity.length() > BAIL_OUT_SPEED:
		go_limp(old_kart.linear_velocity - old_kart.global_basis.x * 4.0 + Vector3.UP * 3.0)
		return
	var yaw := old_kart.global_rotation.y
	for side: Vector3 in [Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.8), Vector3(0, 0, -1.8)]:
		var point := old_kart.global_position + Basis(Vector3.UP, yaw) * side
		if _has_room(point):
			place_at(point, yaw)
			return
	place_at(old_kart.global_position + Vector3.UP * 1.2, yaw)


func _has_room(point: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _capsule.shape
	query.transform = Transform3D(Basis.IDENTITY, point + _capsule.position)
	query.collision_mask = CONES_AND_WORLD | KARTS
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _leave_kart() -> void:
	if kart == null:
		return
	kart.release_controls()
	kart.driver = null
	kart = null
	kart_changed.emit(null)


## Lets a thrown driver clear their own kart instead of getting stuck in it.
func _ignore_kart(old_kart: Kart) -> void:
	if old_kart == null:
		return
	_ignored_kart = old_kart
	for part: RigidBody3D in _parts.values():
		part.add_collision_exception_with(old_kart)


func _stop_ignoring_kart() -> void:
	if is_instance_valid(_ignored_kart):
		for part: RigidBody3D in _parts.values():
			part.remove_collision_exception_with(_ignored_kart)
	_ignored_kart = null


func _flop() -> void:
	global_position = torso.global_position
	velocity = torso.linear_velocity
	if _state_time > 0.6:
		_stop_ignoring_kart()
	# Wriggling along the floor helps nobody, but it is fun.
	torso.apply_central_force(move_input * torso.mass * 12.0)
	var still := velocity.length() < 1.5
	if _state_time < MIN_LIMP_SECONDS or not (still or _state_time > MAX_LIMP_SECONDS):
		return
	var ray := PhysicsRayQueryParameters3D.create(
			torso.global_position + Vector3.UP * 0.3, torso.global_position + Vector3.DOWN * 1.2, CONES_AND_WORLD | KARTS)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty():
		return
	for part: String in _parts:
		_limp_pose[part] = _parts[part].global_transform
	# Get up facing the way the head was pointing.
	var up_body := torso.global_basis.y
	var yaw := atan2(-up_body.x, -up_body.z) if Vector2(up_body.x, up_body.z).length() > 0.3 else global_rotation.y
	global_transform = Transform3D(Basis(Vector3.UP, yaw), floor_hit.position)
	velocity = Vector3.ZERO
	_stand_up()
	state = State.GETTING_UP


func _get_up() -> void:
	var share := smoothstep(0.0, 1.0, _state_time / GET_UP_SECONDS)
	_pose(_standing_angles(), global_transform)
	for part: String in _parts:
		var body: RigidBody3D = _parts[part]
		body.global_transform = _limp_pose[part].interpolate_with(body.global_transform, share)
	if _state_time >= GET_UP_SECONDS:
		state = State.ON_FOOT


## Stops being a ragdoll; the parts go back to being posed.
func _stand_up() -> void:
	_stop_ignoring_kart()
	for part: RigidBody3D in _parts.values():
		part.freeze = true
		part.collision_layer = 0
		part.collision_mask = 0
	state = State.ON_FOOT
	_state_time = 0.0
	_capsule.disabled = false
	_lean = Vector2.ZERO
	_lean_speed = Vector2.ZERO
	_last_velocity = velocity


## A loose spring that throws the torso and head around when the speed changes.
func _wobble(now: Vector3, delta: float) -> void:
	var push := global_basis.inverse() * (now - _last_velocity) / delta
	_last_velocity = now
	var target := Vector2(-push.z, push.x) * 0.02
	target = target.limit_length(0.7)
	_lean_speed += ((target - _lean) * 90.0 - _lean_speed * 7.0) * delta
	_lean = (_lean + _lean_speed * delta).limit_length(0.8)


func _standing_angles() -> Dictionary:
	return _running_angles(0.0)


func _running_angles(effort: float) -> Dictionary:
	var swing := sin(_stride) * effort
	return {
		"Torso": Vector3(-0.22 * effort + _lean.x, 0, _lean.y + 0.08 * swing),
		"Head": Vector3(_lean.x * 0.8 + 0.12 * effort, 0, _lean.y * 0.8 - 0.1 * swing),
		"ArmL": Vector3(-1.1 * swing, 0, -0.18 - 0.5 * effort), "ForearmL": Vector3(0.2 + 0.9 * effort, 0, 0),
		"ArmR": Vector3(1.1 * swing, 0, 0.18 + 0.5 * effort), "ForearmR": Vector3(0.2 + 0.9 * effort, 0, 0),
		"ThighL": Vector3(1.0 * swing, 0, 0), "ShinL": Vector3(-0.7 * effort * (1.0 - cos(_stride)), 0, 0),
		"ThighR": Vector3(-1.0 * swing, 0, 0), "ShinR": Vector3(-0.7 * effort * (1.0 + cos(_stride)), 0, 0),
	}


func _falling_angles() -> Dictionary:
	var flail := sin(Time.get_ticks_msec() * 0.02) * 0.5
	return {
		"Torso": Vector3(_lean.x, 0, _lean.y), "Head": Vector3(_lean.x + 0.2, 0, _lean.y),
		"ArmL": Vector3(0.3, 0, -2.3 + flail), "ForearmL": Vector3(0.4, 0, 0),
		"ArmR": Vector3(0.3, 0, 2.3 + flail), "ForearmR": Vector3(0.4, 0, 0),
		"ThighL": Vector3(0.7 + flail, 0, -0.2), "ShinL": Vector3(-0.8, 0, 0),
		"ThighR": Vector3(0.1 - flail, 0, 0.2), "ShinR": Vector3(-0.5, 0, 0),
	}


func _driving_angles() -> Dictionary:
	var turn := kart.steer * 0.35
	return {
		"Torso": Vector3(0.1 + _lean.x, 0, _lean.y), "Head": Vector3(_lean.x, turn, _lean.y),
		"ArmL": Vector3(1.15 - turn - _lean.x, 0, 0.12), "ForearmL": Vector3(0.35, 0, 0),
		"ArmR": Vector3(1.15 + turn - _lean.x, 0, -0.12), "ForearmR": Vector3(0.35, 0, 0),
		"ThighL": Vector3(1.5, 0.15, 0), "ShinL": Vector3(-kart.stats.knee_bend, 0, 0),
		"ThighR": Vector3(1.5, -0.15, 0), "ShinR": Vector3(-kart.stats.knee_bend, 0, 0),
	}


## Places every part by turning it, and whatever hangs from it, about its joint.
func _pose(angles: Dictionary, base: Transform3D) -> void:
	var turned := {"": Transform3D.IDENTITY}
	for part: String in PARENTS:
		var pivot: Vector3 = _pivots[part]
		var turn := Transform3D(Basis.from_euler(angles[part]), pivot).translated_local(-pivot)
		turned[part] = turned[PARENTS[part]] * turn
		_parts[part].global_transform = base * turned[part] * _rest[part]


func _reset_interpolation() -> void:
	reset_physics_interpolation()
	for part: RigidBody3D in _parts.values():
		part.reset_physics_interpolation()


func _random_vector(size: float) -> Vector3:
	return Vector3(randf_range(-size, size), randf_range(-size, size), randf_range(-size, size))
