class_name BounceNet
extends Area3D
## A net under the jump. Anyone who comes up short bounces straight up, and then
## gets carried back to the run-up for another go.

const UP_SPEED := 26.0
## Still going up this fast once clear of the ramp.
const SPARE_SPEED := 14.0
## High enough to clear the ramp and its walls.
const CLEAR_OF_RAMP := 4.5
const MOST_SECONDS := 7.0
const SPRING_BACK_SECONDS := 0.9

@export var road: TrackRoad
## Water instead of a net.
@export var is_wet := false

## Karts and people on their way back: how long for, and whether they have
## cleared the ramp yet.
var _flying := {}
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
	_flying[who] = [0.0, false]
	if dummy and dummy.state != Dummy.State.LIMP:
		dummy.go_limp(Vector3.UP * _up_speed)
	_throw(who, _to_middle(who) + Vector3.UP * _up_speed)


func _is_from_below(body: Node3D) -> bool:
	return body.global_position.y < global_position.y - 0.3


func _physics_process(delta: float) -> void:
	for who: Variant in _flying.keys():
		if not is_instance_valid(who):
			_flying.erase(who)
			continue
		_flying[who][0] += delta
		var kart: Kart = who if who is Kart else null
		if not _flying[who][1]:
			_go_up(who)
		elif kart and kart.wheels_on_ground > 1:
			# Landed. Rolling backwards all the way down the road is no fun.
			_throw(kart, kart.linear_velocity * 0.25)
			_flying.erase(who)
		elif kart == null and _flying[who][0] > 3.0 or _flying[who][0] > MOST_SECONDS:
			_flying.erase(who)


func _go_up(who: Node3D) -> void:
	var velocity := _velocity_of(who)
	if who.global_position.y > _lip(who) + CLEAR_OF_RAMP:
		_flying[who][1] = true
		var goal := _goal(who)
		var fall := who.global_position.y - goal.y
		var gravity := _gravity()
		var seconds := (velocity.y + sqrt(velocity.y * velocity.y + 2.0 * gravity * fall)) / gravity
		_throw(who, (goal - who.global_position).slide(Vector3.UP) / seconds + Vector3.UP * velocity.y)
	elif velocity.y < 2.0:
		# Something got in the way.
		_flying.erase(who)
	elif who is Kart:
		_throw(who, _to_middle(who) + Vector3.UP * velocity.y)


## How high they have to get first.
func _lip(_who: Node3D) -> float:
	return road.place_on(road.jump_from).origin.y


## Where they come down.
func _goal(_who: Node3D) -> Vector3:
	return road.place_on(road.jump_from - TrackRoad.RAMP_LENGTH - TrackRoad.RUN_UP).origin


func _to_middle(who: Node3D) -> Vector3:
	return ((global_position - who.global_position).slide(Vector3.UP) * 1.5).limit_length(8.0)


func _velocity_of(who: Node3D) -> Vector3:
	return (who as Kart).linear_velocity if who is Kart else (who as Dummy).torso.linear_velocity


func _throw(who: Node3D, velocity: Vector3) -> void:
	if who is Kart:
		who.shift(Vector3.ZERO, Quaternion.IDENTITY, velocity - who.linear_velocity)
	elif who.state == Dummy.State.LIMP:
		who.fling(velocity)
