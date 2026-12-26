class_name FollowCamera
extends Camera3D
## Chases the dummy's kart from behind, or orbits the dummy on foot.
## On foot, the mouse or right stick looks around.

## How far the view stretches for each number of stacked boosts.
const RUSHES: Array[float] = [0.0, 1.0, 1.5, 1.9, 2.2, 2.4]
## Every new boost gives it an extra tug.
const BOOST_KICK := 0.3
const WIDEST_FOV := 125.0
const STICK_SPEED := 3.0
## How long the view takes to glide between a kart and walking.
const BLEND_SECONDS := 0.55
const POOL_PITCH := -0.6
const LEAN_SECONDS := 0.45
const LOOK_BACK_SECONDS := 1.6

@export var target: Dummy
@export var kart_distance := 5.5
@export var kart_height := 2.6
@export var foot_distance := 4.2
@export var follow_speed := 7.0
@export var normal_fov := 70.0
@export var fast_fov := 86.0
## Added on top while boosting.
@export var boost_fov := 20.0
## How much further back the camera falls while boosting.
@export var boost_distance := 1.1

var yaw := 0.0

## The kart's idea of up, which rolls over in a corkscrew.
var _up := Vector3.UP
var _forward := Vector3.FORWARD
## 0 normally, 1 in the middle of a boost and more when boosts are stacked.
var _boosts := 0
var _rush := 0.0
var _base_fov := 70.0
var _pitch := -0.3
var _focus := Vector3.ZERO
var _walk_focus := Vector3.ZERO
## How far it leans over the pool table, and to where.
var _lean := 0.0
## How far a driver with a gun looks away from the road, and since when.
var _aside := Vector2.ZERO
var _since_look := 0.0
var _leans_to := Vector3.ZERO
var _was_in_kart := false
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY


func _ready() -> void:
	# This moves every drawn frame, so it must not be interpolated as well.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Behind the start menu, the mouse is for the menu.
	if owner is Level and owner.is_show:
		set_process_unhandled_input(false)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	snap.call_deferred()


## Jumps straight behind the target.
func snap() -> void:
	yaw = target.global_rotation.y
	_focus = _target_point()
	_walk_focus = _focus
	_lean = 0.0
	_was_in_kart = target.kart != null
	_blend = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(-event.relative * Settings.mouse_speed * 0.003)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var in_kart := target.kart != null
	if in_kart != _was_in_kart:
		_was_in_kart = in_kart
		_blend = 0.0
		_blend_from = global_transform
		_focus = _target_point()
		_walk_focus = _focus
		_lean = 0.0
	var weight := 1.0 - exp(-follow_speed * delta)
	var wide := 0.0
	var offset: Vector3
	var look_ahead := Vector3.ZERO
	if target.kart:
		var forward := -target.kart.get_global_transform_interpolated().basis.z
		# Pointing straight up or down has no heading, so keep the last one.
		if Vector2(forward.x, forward.z).length() > 0.2:
			yaw = lerp_angle(yaw, atan2(-forward.x, -forward.z), weight)
		var heading := _roll_with(target.kart, Basis(Vector3.UP, yaw), delta)
		# Kicks in fast and eases off slowly.
		var is_boosting := target.kart.is_boosting
		if target.kart.boosts_shown > _boosts:
			_rush += BOOST_KICK
		_boosts = target.kart.boosts_shown
		_rush = lerpf(_rush, RUSHES[_boosts], 1.0 - exp(-(9.0 if is_boosting else 2.5) * delta))
		_since_look += delta
		_look(-Input.get_vector("look_left", "look_right", "look_up", "look_down") * STICK_SPEED * delta)
		if not _can_look_about() or _since_look > LOOK_BACK_SECONDS:
			_aside = _aside.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * delta))
		heading *= Basis.from_euler(Vector3(_aside.y, _aside.x, 0.0))
		offset = heading * Vector3(0, kart_height, kart_distance + boost_distance * _rush)
		look_ahead = heading * Vector3(0, 0.4, -2.0)
		wide = clampf(target.kart.forward_speed() / target.kart.stats.top_speed, 0.0, 1.0)
		_focus = _target_point()
	else:
		_rush = 0.0
		_up = Vector3.UP
		_look(-Input.get_vector("look_left", "look_right", "look_up", "look_down") * STICK_SPEED * delta)
		# Leans over the table for a shot, and only then.
		var is_shooting := PoolTable.is_shooting(target)
		if is_shooting:
			_leans_to = target.pool_ball
		_lean = move_toward(_lean, 1.0 if is_shooting else 0.0, delta / LEAN_SECONDS)
		var lean := smoothstep(0.0, 1.0, _lean)
		_walk_focus = _walk_focus.lerp(_target_point(), 1.0 - exp(-20.0 * delta))
		_focus = _walk_focus.lerp(_leans_to, lean)
		var pitch := lerpf(_pitch, minf(_pitch, POOL_PITCH), lean)
		offset = Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, foot_distance * lerpf(1.0, 0.8, lean))
	_base_fov = lerpf(_base_fov, lerpf(normal_fov, fast_fov, wide), weight)
	fov = minf(_base_fov + boost_fov * _rush, WIDEST_FOV)
	# The view may lean over the table, but what it must not be cut off from is the head.
	global_position = clear_of_walls(_focus if in_kart else _walk_focus, _focus + offset)
	look_at(_focus + look_ahead, _up)
	if _blend < 1.0:
		_blend = minf(_blend + delta / BLEND_SECONDS, 1.0)
		global_transform = _blend_from.interpolate_with(global_transform, smoothstep(0.0, 1.0, _blend))


## Turns the view over along with a kart on sticky road. On normal road it
## leaves the heading alone.
func _roll_with(kart: Kart, heading: Basis, delta: float) -> Basis:
	if kart.up == Vector3.UP and _up.y > 0.999:
		_up = Vector3.UP
		_forward = -heading.z
		return heading
	var weight := 1.0 - exp(-follow_speed * 1.4 * delta)
	_up = (_up + (kart.up - _up) * weight).normalized()
	_forward = (_forward - (kart.get_global_transform_interpolated().basis.z + _forward) * weight).slide(_up).normalized()
	yaw = atan2(-_forward.x, -_forward.z)
	return Basis.looking_at(_forward, _up)


## With a gun, drivers can look where they shoot.
func _can_look_about() -> bool:
	return target.kart != null and Weapon.is_gun(target.item)


func _look(turn: Vector2) -> void:
	if Settings.flip_look:
		turn.y = -turn.y
	if _can_look_about() and turn != Vector2.ZERO:
		_since_look = 0.0
		_aside = Vector2(clampf(_aside.x + turn.x, -2.8, 2.8), clampf(_aside.y + turn.y, -0.3, 0.25))
	if target.kart == null:
		yaw = wrapf(yaw + turn.x, -PI, PI)
		_pitch = clampf(_pitch + turn.y, -1.2, 0.6)


func _target_point() -> Vector3:
	if target.kart:
		return target.kart.get_global_transform_interpolated().origin + _up * 0.4
	return target.torso.get_global_transform_interpolated().origin + Vector3.UP * 0.4


func clear_of_walls(from: Vector3, to: Vector3) -> Vector3:
	# With some room around it, or the view cuts into the ground.
	var ball := SphereShape3D.new()
	ball.radius = 0.25
	var path := PhysicsShapeQueryParameters3D.new()
	path.shape = ball
	path.transform.origin = from
	path.motion = to - from
	path.collision_mask = 1
	return from + path.motion * get_world_3d().direct_space_state.cast_motion(path)[0]
