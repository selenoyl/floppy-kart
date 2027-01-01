class_name GhostStart
extends Node
## Karts drive through each other for the first few seconds after GO, so the
## back of the grid gets away too. Two karts that are still inside each other
## when the time is up stay that way until they come apart. Every PC works this
## out for itself.

const SECONDS := 3.0
## Pushes such a pair apart, so that nobody races inside someone else for long.
const EASE_APART := 5.0

var race: Race

## Pairs of karts that don't touch.
var _pairs: Array[Array] = []
## All the karts in those.
var _free: Array[Kart] = []


func is_on() -> bool:
	return not _pairs.is_empty()


func _physics_process(delta: float) -> void:
	var is_racing := _is_running()
	var is_early := is_racing and _is_early()
	if is_early:
		_let_through()
		return
	_free.clear()
	for pair: Array in _pairs.duplicate():
		if not is_instance_valid(pair[0]) or not is_instance_valid(pair[1]):
			_pairs.erase(pair)
		elif not is_racing or not _is_inside(pair[0], pair[1]):
			(pair[0] as Kart).remove_collision_exception_with(pair[1])
			_pairs.erase(pair)
		else:
			_ease_apart(pair[0], pair[1], delta)


func _is_running() -> bool:
	return race.phase == Race.Phase.RACING


func _is_early() -> bool:
	return race.clock < SECONDS


## Also whoever turns up a moment later, which happens online.
func _let_through() -> void:
	for racer: Race.Racer in race.present():
		var kart := racer.dummy.kart
		if kart == null or kart in _free:
			continue
		for other in _free:
			_let_pair_through(kart, other)
		_free.append(kart)


func _let_pair_through(one: Kart, other: Kart) -> void:
	one.add_collision_exception_with(other)
	_pairs.append([one, other])


func _ease_apart(one: Kart, other: Kart, delta: float) -> void:
	var side := one.global_basis.x.slide(Vector3.UP).normalized()
	var gap := side.dot(one.global_position - other.global_position)
	var push := side * (1.0 if gap >= 0.0 else -1.0) * EASE_APART * delta
	for kart: Kart in [one, other]:
		if not kart.is_puppet:
			kart.linear_velocity += push if kart == one else -push


## Seen from above, no straight line fits between the two boxes.
func _is_inside(one: Kart, other: Kart) -> bool:
	var between := other.global_position - one.global_position
	if absf(between.y) > 2.0:
		return false
	for axis: Vector3 in [one.global_basis.x, one.global_basis.z, other.global_basis.x, other.global_basis.z]:
		var flat := axis.slide(Vector3.UP).normalized()
		if absf(between.dot(flat)) > _reach(one, flat) + _reach(other, flat):
			return false
	return true


func _reach(kart: Kart, axis: Vector3) -> float:
	var half := kart.half_size()
	return absf(kart.global_basis.x.dot(axis)) * half.x + absf(kart.global_basis.z.dot(axis)) * half.y
