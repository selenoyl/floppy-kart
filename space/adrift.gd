class_name Adrift
extends Camera3D
## Whoever leaves the road with nothing underneath stops falling and tumbles away
## into space. After a few seconds of that, the level brings them back. The
## camera stays behind and watches the player get smaller.

const SECONDS := 4.4
## This far below the road, there is no way back up.
const LOST_BELOW := 3.0
## The same while flying from the launcher.
const LOST_IN_FLIGHT := 9.0
const BESIDE := 16.0
const GROUND_WITHIN := 110.0
const SLOWEST := 9.0
const FASTEST := 17.0
const SINKING := 1.2
const SETTLING := 1.6
const SPIN := 1.5
const ROLL := 0.8
const STEPS_BETWEEN_CHECKS := 5
const VIEW := 62.0
const LOOK_SPEED := 6.0

## Everyone out there, each as how long for, which way, and their spin.
var _out := {}
var _step := 0
var _looks_at := Vector3.ZERO

@onready var _level: RaceTrack = owner
@onready var _road: TrackRoad = $"../Road"
@onready var _follow: FollowCamera = $"../FollowCamera"


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = VIEW


func is_out(who: Node3D) -> bool:
	return who in _out


func _physics_process(delta: float) -> void:
	_step += 1
	for who: Variant in _out.keys():
		if not is_instance_valid(who):
			_out.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.is_puppet:
			_out.erase(kart)
		elif kart in _out:
			_float_kart(kart, delta)
		elif _is_my_turn(kart) and kart.wheels_on_ground == 0 and _is_lost(kart.global_position):
			_let_go(kart, kart.linear_velocity)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if not dummy.can_process() or dummy.is_puppet or dummy.kart or dummy.is_carried:
			_out.erase(dummy)
		elif dummy in _out:
			_float_dummy(dummy, delta)
		elif _is_my_turn(dummy) and not dummy.is_jetting and not dummy.is_on_floor() and _is_lost(dummy.torso.global_position):
			_let_go(dummy, dummy.velocity)


func _is_my_turn(who: Node) -> bool:
	return (_step + who.get_instance_id()) % STEPS_BETWEEN_CHECKS == 0


func _is_lost(point: Vector3) -> bool:
	var distance := _road.distance_along(point)
	var place := _road.place_on(distance)
	var local := place.affine_inverse() * point
	if _road.is_in_stunt(distance):
		# There, down may be any way.
		if point.y > place.origin.y - 14.0 and absf(local.x) < BESIDE:
			return false
	elif _road.is_near_jump(distance, 2.0):
		if point.y > _road.place_on(_road.jump_to + 0.5).origin.y - LOST_IN_FLIGHT:
			return false
	elif local.y > -LOST_BELOW and (absf(local.x) < BESIDE or local.y > 0.0):
		return false
	var ray := PhysicsRayQueryParameters3D.create(point, point + Vector3.DOWN * GROUND_WITHIN, Dummy.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _let_go(who: Node3D, velocity: Vector3) -> void:
	var away := velocity.slide(Vector3.UP)
	if away.length() < 1.0:
		away = (who.global_position - _road.place_on(_road.distance_along(who.global_position)).origin).slide(Vector3.UP)
	away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	var drift := away * clampf(velocity.slide(Vector3.UP).length(), SLOWEST, FASTEST) + Vector3.DOWN * SINKING
	_out[who] = [0.0, drift, Vector3.UP.cross(away) * SPIN + away * ROLL]
	var dummy := who as Dummy
	if dummy and not dummy.obeys_host and dummy.state != Dummy.State.LIMP:
		dummy.go_limp(velocity)
	if who == _level.player or who == _level.player.kart:
		if _level.feats:
			Feats.add("space_drifts")
		if _follow.current:
			global_transform = _follow.global_transform
			_looks_at = who.global_position
			make_current()


func _float_kart(kart: Kart, delta: float) -> void:
	if kart.wheels_on_ground > 1 or _is_back(kart, kart.global_position, delta):
		_out.erase(kart)
		return
	var out: Array = _out[kart]
	kart.apply_central_force(-kart.get_gravity() * kart.mass)
	kart.shift(Vector3.ZERO, Quaternion.IDENTITY, (out[1] - kart.linear_velocity) * (1.0 - exp(-SETTLING * delta)))
	kart.angular_velocity = kart.angular_velocity.lerp(out[2], 1.0 - exp(-4.0 * delta))


func _float_dummy(dummy: Dummy, delta: float) -> void:
	if _is_back(dummy, dummy.torso.global_position, delta):
		_out.erase(dummy)
		return
	var share := 1.0 - exp(-SETTLING * delta)
	if dummy.state != Dummy.State.LIMP:
		if dummy.obeys_host:
			dummy.velocity = dummy.velocity.lerp(_out[dummy][1], share) - dummy.get_gravity() * delta
		else:
			dummy.go_limp(_out[dummy][1])
		return
	var change: Vector3 = (_out[dummy][1] - dummy.torso.linear_velocity) * share
	for part: RigidBody3D in dummy._parts.values():
		part.apply_central_force(-part.get_gravity() * part.mass)
		part.linear_velocity += change


## Counts the seconds. Only the host fetches people. Other PCs see them jump back
## onto the road.
func _is_back(who: Node3D, point: Vector3, delta: float) -> bool:
	_out[who][0] += delta
	if _out[who][0] >= SECONDS and multiplayer.is_server():
		if who is Kart:
			_level._rescue_kart(who)
		else:
			_level._rescue_dummy(who)
		return true
	var local := _road.place_on(_road.distance_along(point)).affine_inverse() * point
	return absf(local.x) < _road.edge and local.y > -0.5 and local.y < 6.0


func _process(delta: float) -> void:
	if not current:
		return
	var who: Node3D = _level.player.kart if _level.player.kart else _level.player
	if who not in _out:
		_follow.snap()
		_follow.make_current()
		return
	var goal := _level.player.torso.get_global_transform_interpolated().origin
	_looks_at = _looks_at.lerp(goal, 1.0 - exp(-LOOK_SPEED * delta))
	look_at(_looks_at)
