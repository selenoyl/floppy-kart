class_name SoccerBall
extends RigidBody3D
## The giant ball. It runs on every PC, so that it answers at once when you hit
## it. The host's is the real one, and the others get nudged to where it was.

signal touched(dummy: Dummy)

const RADIUS := 1.8
const FASTEST := 34.0
## A kart gives it this many times the speed they came together with. Not left to
## the bounce, because the edge of a kart would flick it over everyone's heads.
const KICK := 1.35
const KICK_LIFT := 0.16
## Two karts hitting it within this long share the kick.
const SHARED_SECONDS := 0.12
const SHARED_ASIDE := 5.0
const SHARED_LIFT := 4.0
## A kart in the air hits it whichever way it comes.
const AIR_LIFT := 0.8
const LEAST_KICK := 1.5
const SECONDS_BETWEEN_KICKS := 0.2
## Going this fast, it bowls people over.
const KNOCKS_OVER_FROM := 7.0
const STEPS_BETWEEN_UPDATES := 2
const HISTORY_STEPS := 180
const JUMP_DISTANCE := 7.0
const CORRECTION_PER_STEP := 0.14
const LEAST_THUD := 3.0

var arena: SoccerArena
## Waits for the kick-off.
var is_held := true:
	set(value):
		is_held = value
		freeze = value
## Gone after a goal, until the next kick-off.
var is_out := false:
	set(value):
		is_out = value
		visible = not value
		$Shape.set_deferred("disabled", value)

## How fast it was going along the pitch before the last touch.
var last_speed_in := 0.0

var _is_host := true
var _since_kick := {}
var _since_knock := {}
var _last_velocity := Vector3.ZERO
var _history := {}
var _place_off := Vector3.ZERO
var _speed_off := Vector3.ZERO

@onready var _thud: AudioStreamPlayer3D = $Thud


func _ready() -> void:
	_is_host = multiplayer.is_server()
	# When the karts have moved, and together with what WorldSync remembers.
	process_physics_priority = 101
	body_entered.connect(_on_body_entered)


func put(where: Vector3) -> void:
	global_position = where
	basis = Basis.IDENTITY
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	_history.clear()
	_place_off = Vector3.ZERO
	_speed_off = Vector3.ZERO
	reset_physics_interpolation()


## Where it will be by then, if nobody touches it. Bounces off the floor and
## stays inside.
func after(seconds: float) -> Vector3:
	var place := global_position + linear_velocity * seconds
	var fall := get_gravity().y * gravity_scale
	place.y += 0.5 * fall * seconds * seconds
	place.y = maxf(place.y, RADIUS)
	return ArenaShell.keep_inside(place, RADIUS)


func _physics_process(delta: float) -> void:
	for kart: Variant in _since_kick.keys():
		_since_kick[kart] += delta
	if is_held or is_out:
		return
	if linear_velocity.length() > FASTEST:
		linear_velocity = linear_velocity.normalized() * FASTEST
	_stay_in()
	_make_noise()
	if _is_host:
		_knock_people_over(delta)
		_tell_guests()
	else:
		_follow_host()


## Squeezed hard enough, it would go through the wall.
func _stay_in() -> void:
	var inside := ArenaShell.keep_inside(global_position, RADIUS * 0.8)
	if inside.distance_to(global_position) < 0.02:
		return
	var way := (inside - global_position).normalized()
	global_position = inside
	if linear_velocity.dot(way) < 0.0:
		linear_velocity = linear_velocity.bounce(way) * 0.6


func _on_body_entered(body: Node) -> void:
	var kart := body as Kart
	if kart == null or is_held or is_out:
		return
	last_speed_in = _last_velocity.z
	if _is_host and kart.driver:
		touched.emit(kart.driver)
	if kart.is_puppet or _since_kick.get(kart, INF) < SECONDS_BETWEEN_KICKS:
		return
	_since_kick[kart] = 0.0
	var gap := global_position - kart.global_position
	var flat := gap.slide(Vector3.UP).normalized()
	var way := (flat + Vector3.UP * KICK_LIFT).normalized()
	if kart.wheels_on_ground == 0:
		way = (flat + Vector3.UP * AIR_LIFT * gap.y / RADIUS).normalized()
	var closing := (kart.linear_velocity - _last_velocity).dot(way)
	if closing <= LEAST_KICK:
		return
	var kicked := _last_velocity + way * closing * KICK * kart.stats.kick
	if _is_shared(kart):
		# Neither wins. The ball squirts up between them, a little to one side.
		kicked = (kicked + linear_velocity) / 2.0
		kicked += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * SHARED_ASIDE + Vector3.UP * SHARED_LIFT
	linear_velocity = kicked


## Whether someone else hit it at just about the same time.
func _is_shared(kart: Kart) -> bool:
	return _since_kick.keys().any(func(other: Variant) -> bool: return is_instance_valid(other) and other != kart and _since_kick[other] < SHARED_SECONDS)


func _knock_people_over(delta: float) -> void:
	for dummy: Variant in _since_knock.keys():
		_since_knock[dummy] += delta
	if linear_velocity.length() < KNOCKS_OVER_FROM:
		return
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or _since_knock.get(dummy, INF) < 1.0:
			continue
		var gap := dummy.torso.global_position - global_position
		if gap.length() < RADIUS + 0.45 and linear_velocity.dot(gap) > 0.0:
			_since_knock[dummy] = 0.0
			dummy.knock_out(linear_velocity * 0.8 + Vector3.UP * 4.0)
			arena.items.happen(Items.Event.BOWLED, dummy.torso.global_position)
			touched.emit(dummy)


func _make_noise() -> void:
	var change := _last_velocity.distance_to(linear_velocity)
	_last_velocity = linear_velocity
	if change > LEAST_THUD and (not _thud.playing or _thud.get_playback_position() > 0.12):
		_thud.volume_db = clampf(remap(change, LEAST_THUD, 25.0, -14.0, 3.0), -14.0, 3.0)
		_thud.pitch_scale = randf_range(0.85, 1.05)
		_thud.play()


#region Online

func _tell_guests() -> void:
	var sync := arena.sync
	if sync == null or sync._step % STEPS_BETWEEN_UPDATES:
		return
	for id: int in sync.people():
		if id != 1:
			_take_ball.rpc_id(id, sync.players[id].played_step, global_position, linear_velocity, angular_velocity)


@rpc("authority", "unreliable_ordered")
func _take_ball(step: int, place: Vector3, speed: Vector3, spin: Vector3) -> void:
	if is_held or is_out:
		return
	if step not in _history:
		if _history.is_empty() or global_position.distance_to(place) > JUMP_DISTANCE:
			_jump_to(place, speed, spin)
		return
	var mine: Array = _history[step]
	_place_off = place - mine[0]
	_speed_off = speed - mine[1]
	angular_velocity = angular_velocity.lerp(spin, 0.2)
	if _place_off.length() > JUMP_DISTANCE:
		_jump_to(place, speed, spin)


func _jump_to(place: Vector3, speed: Vector3, spin: Vector3) -> void:
	put(place)
	linear_velocity = speed
	angular_velocity = spin
	_last_velocity = speed


func _follow_host() -> void:
	var step: int = arena.sync._step
	_history[step] = [global_position, linear_velocity]
	_history.erase(step - HISTORY_STEPS)
	var nudge := _place_off * CORRECTION_PER_STEP
	var push := _speed_off * CORRECTION_PER_STEP
	if nudge.length() < 0.0005 and push.length() < 0.0005:
		return
	global_position += nudge
	linear_velocity += push
	_last_velocity += push
	_place_off -= nudge
	_speed_off -= push
	for past: Array in _history.values():
		past[0] += nudge
		past[1] += push

#endregion
