class_name MineStamps
extends Node3D
## Iron blocks that crush ore, and it's their bad luck that the road goes
## underneath. One for each lane. Its own -z runs along the road.

const SECONDS := 4.4
const DOWN_SECONDS := 0.16
const REST_SECONDS := 0.55
const UP_SECONDS := 1.7
const HIGH := 5.4
## Half of the bit of road one covers.
const HALF := Vector2(2.2, 1.7)
const KART_SIZE := 0.8
const HEADROOM := 1.3
const FLAT := 0.5
const SECONDS_BETWEEN_HITS := 0.9
const THROWS_OUT := 0.2
const SHAKE := 0.8

@export var heads: Array[Node3D] = []

var _hit_lately := {}
var _was_down: Array[bool] = []

@onready var _level: RaceTrack = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	return heads


func _ready() -> void:
	_was_down.resize(heads.size())
	for head in heads:
		head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## How far through its turn one is.
func _turn_of(i: int, time: float) -> float:
	return fposmod(time + i * SECONDS * 0.37, SECONDS)


## The bottom of one, above the road.
func height_at(i: int, time: float) -> float:
	var left := SECONDS - _turn_of(i, time)
	if left < DOWN_SECONDS:
		return HIGH * (1.0 - pow(1.0 - left / DOWN_SECONDS, 2.0))
	var turn := _turn_of(i, time)
	return HIGH * smoothstep(0.0, 1.0, (turn - REST_SECONDS) / UP_SECONDS)


func _process(_delta: float) -> void:
	var time := _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	for i in heads.size():
		heads[i].position.y = height_at(i, time)
		var is_down := _turn_of(i, time) < REST_SECONDS
		if is_down and not _was_down[i]:
			heads[i].get_node("Thump").play()
			heads[i].get_node("Dust").restart()
			get_tree().call_group("cameras", "shake", heads[i].global_position, SHAKE)
		_was_down[i] = is_down


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	MineCarts.forget(_hit_lately, delta)
	for i in heads.size():
		if height_at(i, _level.time) > HEADROOM:
			continue
		var is_landing := SECONDS - _turn_of(i, _level.time) < DOWN_SECONDS * 2.0 or _turn_of(i, _level.time) < 0.1
		for kart: Kart in get_tree().get_nodes_in_group("karts"):
			if kart not in _hit_lately and _is_under(i, kart.global_position, KART_SIZE):
				_hit_lately[kart] = SECONDS_BETWEEN_HITS
				_hit(kart, is_landing)
		for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
			if dummy.kart == null and dummy not in _hit_lately and _is_under(i, dummy.torso.global_position, 0.2):
				_hit_lately[dummy] = SECONDS_BETWEEN_HITS
				_level.items.happen(Items.Event.STOMP, dummy.torso.global_position)
				dummy.knock_out(global_basis.z * 8.0 + Vector3.UP * 5.0)


func _is_under(i: int, point: Vector3, room: float) -> bool:
	var local := to_local(point)
	return absf(local.x - heads[i].position.x) < HALF.x + room * 0.4 and absf(local.z) < HALF.y + room and local.y > -1.0 and local.y < 3.0


## Flattened, or driven nose first into one that is already down.
func _hit(kart: Kart, is_flat: bool) -> void:
	_level.items.happen(Items.Event.STOMP if is_flat else Items.Event.CLANG, kart.global_position + Vector3.UP)
	if not is_flat:
		var back := 1.0 if to_local(kart.global_position).z > 0.0 else -1.0
		_level.items.shove(kart, global_basis.z * back * 9.0 + Vector3.UP * 2.0 - kart.linear_velocity)
		return
	kart.dent(FLAT)
	if kart.driver:
		get_tree().call_group("feats", "credit", kart.driver, "stamped")
		if randf() < THROWS_OUT:
			kart.driver.knock_out(kart.linear_velocity * 0.3 + Vector3.UP * 9.0)
	_level.items.shove(kart, -kart.linear_velocity * 0.85)
