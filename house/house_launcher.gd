class_name HouseLauncher
extends Area3D
## Throws karts and people through the air, to land on a goal: the mattress, the toaster and the kitchen sink.
## Every PC throws the ones it runs itself.

const SPREAD := 3.0
const SECONDS_BETWEEN := 1.5
const SPRING_BACK_SECONDS := 1.1
const DIP := 0.22

@export var goal := Vector3.ZERO
## How long they fly.
@export var seconds := 2.5
## From touching it to being thrown.
@export var delay := 0.0
@export var event := Items.Event.SPROING
@export var feat := ""
## Where to put them first, across the map, when there is a roof over this. 0 for where they are.
@export var exit_z := 0.0
## What gives way, or pops up instead when it pops.
@export var springs: Array[Node3D] = []
@export var pops := 0.0

## Who is about to go, and in how long. Below 0 for who has just gone.
var _waiting := {}
var _wobble := 0.0
var _homes: Array[Transform3D] = []

@onready var _level: HouseTrack = owner


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	for spring in springs:
		_homes.append(spring.transform)


func _process(delta: float) -> void:
	if _wobble == 0.0:
		return
	_wobble = maxf(_wobble - delta / SPRING_BACK_SECONDS, 0.0)
	for i in springs.size():
		if pops > 0.0:
			springs[i].position = _homes[i].origin + Vector3.UP * pops * 4.0 * _wobble * (1.0 - _wobble)
			springs[i].rotation.x = _wobble * TAU * 2.0
		else:
			springs[i].scale.y = 1.0 - DIP * absf(sin(_wobble * 15.0)) * _wobble * _wobble


func _on_body_entered(body: Node3D) -> void:
	var who: Node3D = body
	if not body is Kart:
		who = body.owner as Dummy if body is RigidBody3D else body as Dummy
	if who == null or who in _waiting:
		return
	var dummy := who as Dummy
	if dummy and (dummy.kart or dummy.is_carried):
		return
	_waiting[who] = delay


func _physics_process(delta: float) -> void:
	for who: Variant in _waiting.keys():
		if not is_instance_valid(who):
			_waiting.erase(who)
			continue
		var was: float = _waiting[who]
		_waiting[who] -= delta
		if was >= 0.0 and _waiting[who] < 0.0:
			_throw(who)
		elif _waiting[who] < -SECONDS_BETWEEN:
			_waiting.erase(who)


func _throw(who: Node3D) -> void:
	_wobble = 1.0
	var kart := who as Kart
	var driver: Dummy = kart.driver if kart else who
	if multiplayer.is_server():
		_level.items.happen(event, who.global_position + Vector3.UP, get_tree().get_nodes_in_group("karts").find(who) if event == Items.Event.SPLASH else -1)
		if driver and feat:
			get_tree().call_group("feats", "credit", driver, feat)
	var aside := Vector3.ZERO
	if exit_z:
		aside = Vector3(0.0, goal.y + 1.0 - who.global_position.y, exit_z - who.global_position.z)
		if driver and driver.kart == null:
			driver.place_at(driver.global_position + aside, 0.0)
	var from := kart.global_position + aside if kart else driver.torso.global_position
	var push := speed_to(from, goal + Vector3(randf_range(-SPREAD, SPREAD), 0.0, randf_range(-SPREAD, SPREAD)))
	if kart:
		if not kart.is_puppet:
			var heading := atan2(-push.x, -push.z)
			var turn := Quaternion(Vector3.UP, wrapf(heading - kart.global_basis.get_euler().y, -PI, PI))
			var upright := Quaternion((turn * kart.global_basis.y).normalized(), Vector3.UP)
			kart.shift(aside + Vector3.UP * 0.3, upright * turn, push - kart.linear_velocity)
			kart.angular_velocity = Vector3.ZERO
			kart.wish_for_trick()
	elif not driver.is_puppet and not driver.obeys_host:
		if driver.state == Dummy.State.LIMP:
			driver.fling(push)
		else:
			driver.go_limp(push)


## How fast to set off to get there in time. The air slows things down a little.
func speed_to(from: Vector3, to: Vector3) -> Vector3:
	var damping: float = ProjectSettings.get_setting("physics/3d/default_linear_damp")
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var slowed := (1.0 - exp(-damping * seconds)) / damping
	return (to - from + Vector3.UP * gravity * (seconds - slowed) / damping) / slowed
