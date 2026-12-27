class_name SpaceHazard
extends Node3D
## What the drill, the laser and the rocks share: remembering who has just been
## hit, and moving by the level's clock so that every PC shows the same.

const SECONDS_BETWEEN_HITS := 1.2

var _hit_lately := {}

@onready var _level: RaceTrack = owner


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: Variant in _hit_lately.keys():
		_hit_lately[who] -= delta
		if _hit_lately[who] <= 0.0 or not is_instance_valid(who):
			_hit_lately.erase(who)
	_hurt()


## Host only: hits whoever is in the way.
func _hurt() -> void:
	pass


## The level's clock at the moment being drawn, which is between two steps.
func _time_drawn() -> float:
	return _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second


func _karts_to_hit() -> Array[Kart]:
	var found: Array[Kart] = []
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart not in _hit_lately:
			found.append(kart)
	return found


func _people_to_hit() -> Array[Dummy]:
	var found: Array[Dummy] = []
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy not in _hit_lately and dummy.can_process():
			found.append(dummy)
	return found


func _remember(who: Node3D) -> void:
	_hit_lately[who] = SECONDS_BETWEEN_HITS
