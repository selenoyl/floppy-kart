class_name BounceNet
extends Area3D
## A net under the jump. Anyone who comes up short bounces up where nothing is in
## the way, and then gets carried back to the run-up for another go.

const UP_SPEED := 26.0
## Still going up this fast once clear of the ramp.
const SPARE_SPEED := 14.0
## High enough to clear the ramp and its walls.
const CLEAR_OF_RAMP := 4.5
const MOST_SECONDS := 7.0
const SPRING_BACK_SECONDS := 0.9
## Ways out to try, apart from the one past the middle: how fast to the side, and
## in how many directions.
const ASIDE: Array[float] = [5.0, 10.0, 16.0, 23.0]
const DIRECTIONS := 12
## Room for a kart, and how closely a way is looked at.
const ROOM := 2.1
const STEP_SECONDS := 0.06
## So far above the road they are as good as back.
const ALMOST_THERE := 3.0
## Back in this soon, something must have been in the way after all. Then nothing
## is any more.
const AGAIN_SECONDS := 12.0
## Whoever falls short this often, with no longer than this in between, gets
## thrown on past the gap. Some just can't make it.
const MOST_MISSES := 3
const MISS_SECONDS := 40.0
const PAST_GAP := 9.0

@export var road: TrackRoad
## Water instead of a net.
@export var is_wet := false

## Karts and people on their way back: how long for, whether they have cleared
## the ramp yet, how they move to the side until then, and whether they go
## through walls.
var _flying := {}
## When each of them last fell in, and how often in a row.
var _fell_in := {}
var _misses := {}
var _age := 0.0
var _wobble := 0.0
var _up_speed := UP_SPEED

@onready var _net: MeshInstance3D = $Net
@onready var _sound: AudioStreamPlayer3D = $Sound


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_net]


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# From a deep canyon it takes more.
	var gravity := _gravity()
	var climb := road.place_on(road.jump_from).origin.y + CLEAR_OF_RAMP - global_position.y
	_up_speed = maxf(UP_SPEED, sqrt(2.0 * gravity * climb + SPARE_SPEED * SPARE_SPEED))


func _gravity() -> float:
	return (owner as FloatyTrack).gravity if owner is FloatyTrack else ProjectSettings.get_setting("physics/3d/default_gravity")


func _process(delta: float) -> void:
	_wobble = maxf(_wobble - delta / SPRING_BACK_SECONDS, 0.0)
	_wobble_net(sin(_wobble * 22.0) * _wobble * _wobble)


func _wobble_net(dip: float) -> void:
	_net.set_instance_shader_parameter("dip", dip)


func _on_body_entered(body: Node3D) -> void:
	var who: Node3D = body
	if not body is Kart:
		who = body.owner as Dummy if body is RigidBody3D else body as Dummy
	# Coming up from the road below doesn't count.
	if who == null or who in _flying or _is_from_below(body):
		return
	var dummy := who as Dummy
	if dummy and (dummy.kart or dummy.is_carried):
		return
	_wobble = 1.0
	_sound.play()
	if is_wet and multiplayer.is_server():
		(owner as Level).items.happen(Items.Event.SPLASH, Vector3(body.global_position.x, global_position.y + 0.5, body.global_position.z), get_tree().get_nodes_in_group("karts").find(who))
		get_tree().call_group("feats", "credit", who if who is Dummy else who.driver, "splashes")
	if who is Kart and who.is_puppet or dummy and (dummy.is_puppet or dummy.obeys_host):
		return
	if dummy and dummy.state != Dummy.State.LIMP:
		dummy.go_limp(Vector3.UP * _up_speed)
	var since: float = _age - _fell_in.get(who, -INF)
	var is_again := since < AGAIN_SECONDS
	_misses[who] = _misses.get(who, 0) % MOST_MISSES + 1 if since < MISS_SECONDS else 1
	_fell_in[who] = _age
	var aside := _to_middle(who) if is_again else _way_out(who)
	var is_blocked := is_again or not aside.is_finite()
	if is_blocked:
		aside = _to_middle(who)
		who.pass_through_walls(true)
	_flying[who] = [0.0, false, aside, is_blocked]
	_throw(who, aside + Vector3.UP * _up_speed)


## Flailing about in the air costs them a lot of speed, so they get that back all
## the way to the road, where they stop instead of rolling right back in.
func _steer_dummy(who: Dummy) -> void:
	var velocity := _velocity_of(who)
	var at := _place_of(who)
	var goal := _goal(who)
	if velocity.y > 0.0 or at.y > goal.y + ALMOST_THERE:
		who.push_all(_over(at, goal, velocity.y) - velocity)
	else:
		_throw(who, velocity * 0.2)
		_let_go(who)


## How fast to go to the side on the way up, so that nothing is in the way until
## they are back on the road. INF if there is no such way.
func _way_out(who: Node3D) -> Vector3:
	var ways: Array[Vector3] = [_to_middle(who)]
	var first := ways[0].normalized() if ways[0].length() > 0.1 else Vector3.FORWARD
	for speed in ASIDE:
		for i in DIRECTIONS:
			# First those closest to the way it would have been.
			ways.append(first.rotated(Vector3.UP, TAU / DIRECTIONS * ceili(i / 2.0) * (1 if i % 2 else -1)) * speed)
	for way in ways:
		if _is_free(who, way):
			return way
	return Vector3.INF


func _is_free(who: Node3D, aside: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = ROOM
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Dummy.WORLD
	var space := get_world_3d().direct_space_state
	var gravity := _gravity()
	var goal := _goal(who)
	var top := _lip(who) + CLEAR_OF_RAMP
	var at := _place_of(who)
	var velocity := aside + Vector3.UP * _up_speed
	var is_up := false
	while not is_up or velocity.y > 0.0 or at.y > goal.y + ALMOST_THERE:
		at += velocity * STEP_SECONDS + Vector3.DOWN * gravity * STEP_SECONDS * STEP_SECONDS / 2.0
		velocity.y -= gravity * STEP_SECONDS
		if not is_up:
			if velocity.y < 2.0:
				return false
			if at.y > top:
				is_up = true
				velocity = _over(at, goal, velocity.y)
		query.transform = Transform3D(Basis.IDENTITY, at)
		if not space.intersect_shape(query, 1).is_empty():
			return false
	return true


## From up there down to the goal.
func _over(from: Vector3, goal: Vector3, up: float) -> Vector3:
	var gravity := _gravity()
	var seconds := (up + sqrt(up * up + 2.0 * gravity * maxf(from.y - goal.y, 0.0))) / gravity
	return (goal - from).slide(Vector3.UP) / seconds + Vector3.UP * up


func _let_go(who: Node3D) -> void:
	if _flying[who][3]:
		who.pass_through_walls(false)
	_flying.erase(who)


func _is_from_below(body: Node3D) -> bool:
	return body.global_position.y < global_position.y - 0.3


func _physics_process(delta: float) -> void:
	_age += delta
	for who: Variant in _flying.keys():
		if not is_instance_valid(who):
			_flying.erase(who)
			continue
		if who is Dummy and who.state != Dummy.State.LIMP:
			# Put back on their feet somewhere.
			_let_go(who)
			continue
		_flying[who][0] += delta
		if _flying[who][1] and _flying[who][3] and _velocity_of(who).y < 0.0 and _place_of(who).y < _goal(who).y + ALMOST_THERE:
			# Almost there.
			_flying[who][3] = false
			who.pass_through_walls(false)
		var kart: Kart = who if who is Kart else null
		if not _flying[who][1]:
			_go_up(who)
		elif kart and kart.wheels_on_ground > 1:
			# Landed. Rolling backwards all the way down the road is no fun.
			_throw(kart, kart.linear_velocity * 0.25)
			_let_go(who)
		elif _flying[who][0] > MOST_SECONDS:
			_let_go(who)
		elif kart == null:
			_steer_dummy(who)


func _go_up(who: Node3D) -> void:
	var velocity := _velocity_of(who)
	if _place_of(who).y > _lip(who) + CLEAR_OF_RAMP:
		_flying[who][1] = true
		_throw(who, _over(_place_of(who), _goal(who), velocity.y))
	elif velocity.y < 2.0:
		# Something got in the way.
		_let_go(who)
	elif who is Kart:
		_throw(who, _aside(who) + Vector3.UP * _rise(who))
	else:
		_lift_dummy(who)


func _lift_dummy(who: Dummy) -> void:
	who.push_all(_aside(who) + Vector3.UP * _rise(who) - _velocity_of(who))


## How fast they go up by now, no matter what they brushed against.
func _rise(who: Node3D) -> float:
	return _up_speed - _gravity() * _flying[who][0]


func _aside(who: Node3D) -> Vector3:
	return _flying[who][2]


## How high they have to get first.
func _lip(_who: Node3D) -> float:
	return road.place_on(road.jump_from).origin.y


## Where they come down.
func _goal(who: Node3D) -> Vector3:
	if _misses.get(who, 0) >= MOST_MISSES:
		return road.place_on(road.jump_to + PAST_GAP).origin
	return road.place_on(road.jump_from - TrackRoad.RAMP_LENGTH - TrackRoad.RUN_UP).origin


func _to_middle(who: Node3D) -> Vector3:
	return ((global_position - who.global_position).slide(Vector3.UP) * 1.5).limit_length(8.0)


func _place_of(who: Node3D) -> Vector3:
	return who.global_position if who is Kart else (who as Dummy).torso.global_position


func _velocity_of(who: Node3D) -> Vector3:
	return (who as Kart).linear_velocity if who is Kart else (who as Dummy).torso.linear_velocity


func _throw(who: Node3D, velocity: Vector3) -> void:
	if who is Kart:
		who.shift(Vector3.ZERO, Quaternion.IDENTITY, velocity - who.linear_velocity)
	elif who.state == Dummy.State.LIMP:
		who.fling(velocity)
