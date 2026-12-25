extends Node
## Drives the dummy above it around at random, badly. If it loses its kart, it
## runs to the nearest empty one.

const ROAM := 42.0
const SPEED := 0.38
const STUCK_SECONDS := 1.2
const REVERSE_SECONDS := 1.3
## Barely moving for this long means trying something else.
const GIVE_UP_SECONDS := 6.0

@export var starting_kart: Kart

var _goal := Vector3.ZERO
var _goal_time := 0.0
var _stuck_time := 0.0
var _reverse_time := 0.0
var _daydream_time := 0.0
var _time := 0.0
var _last_spot := Vector3.ZERO
var _same_spot_time := 0.0

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	_pick_goal()
	if starting_kart:
		_dummy.get_in.call_deferred(starting_kart)


func _physics_process(delta: float) -> void:
	_time += delta
	_dummy.move_input = Vector3.ZERO
	_same_spot_time += delta
	if _dummy.global_position.distance_to(_last_spot) > 1.5:
		_last_spot = _dummy.global_position
		_same_spot_time = 0.0
	match _dummy.state:
		Dummy.State.DRIVING:
			_drive(delta)
		Dummy.State.ON_FOOT:
			_chase_a_kart()


func _drive(delta: float) -> void:
	var kart := _dummy.kart
	if _same_spot_time > GIVE_UP_SECONDS and not kart.grabbed_by:
		_same_spot_time = 0.0
		_dummy.interact()
		return
	var to_goal := _goal - kart.global_position
	to_goal.y = 0.0
	_goal_time -= delta
	if to_goal.length() < 6.0 or _goal_time < 0.0:
		_pick_goal()
	var angle := (-kart.global_basis.z).signed_angle_to(to_goal, Vector3.UP)
	var steer := clampf(angle * 1.2 + sin(_time * 1.7) * 0.35, -1.0, 1.0)
	var throttle := SPEED
	if kart.grabbed_by:
		# Panic: put the foot down and wiggle.
		throttle = SPEED * 1.3
		steer = sin(_time * 7.0) * 0.6
		_daydream_time = 0.0
	elif _daydream_time > 0.0:
		_daydream_time -= delta
		throttle = 0.0
	elif _reverse_time > 0.0:
		_reverse_time -= delta
		throttle = -0.7
		steer = -steer
	elif kart.linear_velocity.length() < 0.8:
		_stuck_time += delta
		if _stuck_time > STUCK_SECONDS:
			_reverse_time = REVERSE_SECONDS
			_stuck_time = 0.0
	else:
		_stuck_time = 0.0
	kart.throttle = throttle
	kart.steer = steer


func _chase_a_kart() -> void:
	var kart := _dummy.nearest_kart(INF)
	if kart == null:
		return
	var way := kart.global_position - _dummy.global_position
	way.y = 0.0
	if way.length() < Dummy.REACH * 0.8:
		_dummy.interact()
	else:
		_dummy.move_input = way.normalized()
		if _same_spot_time > 1.5:
			# Something is in the way, so go around it.
			_dummy.move_input = _dummy.move_input.rotated(Vector3.UP, 1.4 if fmod(_time, 4.0) < 2.0 else -1.4)
			_dummy.jump()


func _pick_goal() -> void:
	_goal = Vector3(randf_range(-ROAM, ROAM), 0.0, randf_range(-ROAM, ROAM))
	_goal_time = randf_range(5.0, 10.0)
	# Sometimes just stops and thinks about it.
	_daydream_time = randf_range(1.5, 3.0) if randf() < 0.35 else 0.0
