class_name HouseHazard
extends Node3D
## What everything dangerous in the house has in common. Where it is follows from the level's clock, so every
## PC shows the same. Only the host decides who gets hurt.

const KART_SIZE := 1.1
const PERSON_SIZE := 0.4
const SECONDS_BETWEEN_HITS := 1.0

var _hit_lately := {}

@onready var _level: HouseTrack = owner


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(_delta: float) -> void:
	_pose(_level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	_threaten(_level.time)


## Puts everything where it is at this time.
func _pose(_time: float) -> void:
	pass


## Host only: hits whoever is in the way at this time.
func _threaten(_time: float) -> void:
	pass


## Throws everyone who is this close to a point along with it, and away from it. Karts lose
## a share of their own speed. Returns how many that were.
func _strike(at: Vector3, reach: float, way: Vector3, aside: float, what: Items.Event, feat := "", dent := 0.4, stops := 0.7) -> int:
	var hits := 0
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		var gap := kart.global_position - at
		if kart in _hit_lately or gap.length() > reach + KART_SIZE:
			continue
		hits += 1
		_hit_lately[kart] = SECONDS_BETWEEN_HITS
		_level.items.happen(what, kart.global_position + Vector3.UP)
		if kart.driver and feat:
			get_tree().call_group("feats", "credit", kart.driver, feat)
		kart.dent(dent)
		_level.items.shove(kart, way + gap.slide(Vector3.UP).normalized() * aside - kart.linear_velocity * stops)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		var gap := dummy.torso.global_position - at
		if dummy.kart or dummy in _hit_lately or gap.length() > reach + PERSON_SIZE:
			continue
		hits += 1
		_hit_lately[dummy] = SECONDS_BETWEEN_HITS
		_level.items.happen(what, dummy.torso.global_position + Vector3.UP)
		dummy.knock_out(way + gap.slide(Vector3.UP).normalized() * aside)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if prop.global_position.distance_to(at) < reach + PERSON_SIZE:
			prop.sleeping = false
			prop.linear_velocity = way + (prop.global_position - at).normalized() * aside
	return hits
