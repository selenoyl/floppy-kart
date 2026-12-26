class_name Train
extends Node3D
## Runs straight across the map, and the road, without slowing down for anyone.
## Its own x is the way it goes, with the front at 0. Only the host decides who
## gets hit.

const SPEED := 27.0
const HALF_WIDTH := 1.9
const HEIGHT := 5.0
const KART_SIZE := 1.1
const FRONT := 3.5
const LIFT := 9.0
const DENT := 0.8
const THROWS_OUT := 0.4
const SECONDS_BETWEEN_HITS := 0.7
## Crossing lights start this long before it comes.
const WARNING_SECONDS := 4.5
const BLINK_SECONDS := 0.5

## How far out the tunnels are.
@export var reach := 306.0
@export var length := 64.0
@export var seconds_between := 26.0
## The lights at each crossing.
@export var crossings: Array[Node3D] = []

var _hit_lately := {}
var _start := Vector3.ZERO
var _x := 0.0
var _was_coming: Array[bool] = []

@onready var _level: RaceTrack = owner
@onready var _smoke: CPUParticles3D = $Smoke


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign($Cars.get_children())
	return parts


func _ready() -> void:
	_start = position
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_was_coming.resize(crossings.size())
	_was_coming.fill(false)


## Where the front is, in metres from the middle of the map.
func front_at(time: float) -> float:
	return fposmod(time + 13.0, seconds_between) * SPEED - reach


func _process(_delta: float) -> void:
	var time := _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	_x = front_at(time)
	position = _start + Vector3.RIGHT * _x
	visible = _x < reach + length
	_smoke.emitting = _x < reach
	for car: Node3D in $Cars.get_children():
		# Cars still in one tunnel, or already in the other.
		car.visible = absf(_x + car.position.x) < reach
	for i in crossings.size():
		var gap := crossings[i].global_position.x - _x
		var is_coming := gap < SPEED * WARNING_SECONDS and gap > -length - 4.0
		var blink := fposmod(time, BLINK_SECONDS * 2.0) < BLINK_SECONDS
		for lamps: Node in crossings[i].get_children():
			if lamps.has_node("On0"):
				lamps.get_node("On0").visible = is_coming and blink
				lamps.get_node("On1").visible = is_coming and not blink
		if is_coming and not _was_coming[i]:
			$Whistle.play()
			crossings[i].get_node("Bell").play()
		_was_coming[i] = is_coming


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	var front := front_at(_level.time)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var push := _push_at(kart.global_position, front)
		if push == Vector3.ZERO or kart in _hit_lately:
			continue
		_hit_lately[kart] = SECONDS_BETWEEN_HITS
		_level.items.happen(Items.Event.TRAIN, kart.global_position + Vector3.UP)
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "trains")
			if randf() < THROWS_OUT:
				kart.driver.knock_out(push * 0.8)
		kart.dent(DENT)
		_level.items.shove(kart, push - kart.linear_velocity)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in _hit_lately:
			continue
		var push := _push_at(dummy.torso.global_position, front)
		if push != Vector3.ZERO:
			_hit_lately[dummy] = SECONDS_BETWEEN_HITS
			_level.items.happen(Items.Event.TRAIN, dummy.torso.global_position + Vector3.UP)
			dummy.knock_out(push)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		var push := _push_at(prop.global_position, front)
		if push != Vector3.ZERO:
			prop.sleeping = false
			prop.linear_velocity = push


## How it would throw something here, or zero if it isn't here.
func _push_at(point: Vector3, front: float) -> Vector3:
	var back := front - point.x
	var side := point.z - _start.z
	if back < -KART_SIZE or back > length or absf(side) > HALF_WIDTH + KART_SIZE or point.y > _start.y + HEIGHT:
		return Vector3.ZERO
	var away := 1.0 if side > 0.0 else -1.0
	if back < FRONT:
		return Vector3(SPEED * 0.95, LIFT, away * randf_range(7.0, 13.0))
	# Drove into the side of it.
	return Vector3(SPEED * 0.35, LIFT * 0.5, away * 12.0)
