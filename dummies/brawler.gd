class_name Brawler
extends RefCounted
## How a dummy without a player fights: get close, swing, wait, swing again.

const CLOSE := 1.05
const SWINGS_FROM := 1.5
const HAYMAKER_CHANCE := 0.35
## Never more jabs in a row than this.
const MOST_JABS := 2

## Whoever wins sometimes carries the loser off to the edge of the track.
const OVERBOARD_CHANCE := 0.45
const MOST_HAULING_SECONDS := 7.0
## From here it's worth going to the big jump instead, where the drop is.
const JUMP_NEAR := 40.0
## Off a road higher than this there is no easy way back up, except from below a
## jump.
const HIGHEST_ROAD := 2.6
const ARM_LENGTH := 1.4

var _dummy: Dummy
var _until_swing := 0.0
var _hold_for := 0.0
var _jabs := 0
var _load: Node3D
var _is_hauling := false
var _haul_time := 0.0


func _init(dummy: Dummy) -> void:
	_dummy = dummy
	_until_swing = randf_range(0.0, 0.5)


## Call every step while fighting.
func fight(foe: Dummy, delta: float) -> void:
	var way := (foe.global_position - _dummy.global_position).slide(Vector3.UP)
	var is_down := foe.state != Dummy.State.ON_FOOT
	if way.length() > (1.8 if is_down else CLOSE):
		_dummy.move_input = way.normalized()
	elif way.length() > 0.1:
		# Hardly moving, just enough to keep facing them.
		_dummy.move_input = way.normalized() * 0.12
	var fists := _dummy.fists
	if fists.mode == Fists.Mode.WINDING:
		_dummy.swing_held = fists.time < _hold_for
	elif fists.mode == Fists.Mode.IDLE and not is_down:
		_until_swing -= delta
		if _until_swing < 0.0 and way.length() < SWINGS_FROM:
			_until_swing = randf_range(0.25, 0.9)
			var is_haymaker := _jabs >= MOST_JABS or randf() < HAYMAKER_CHANCE
			_hold_for = randf_range(0.85, 1.3) if is_haymaker else 0.08
			_jabs = 0 if is_haymaker else _jabs + 1
			_dummy.swing_held = true
			fists.wind_up()


## Whether to carry off what it holds, decided once for each time.
func wants_overboard(road: TrackRoad) -> bool:
	if _dummy.held != _load:
		_load = _dummy.held
		_haul_time = 0.0
		_is_hauling = _load.owner is Dummy and is_near_edge(road) and randf() < OVERBOARD_CHANCE
	return _is_hauling


## Whether there is somewhere good to throw people near here.
func is_near_edge(road: TrackRoad) -> bool:
	var distance := road.distance_along(_dummy.global_position)
	var is_low := road.place_on(distance).origin.y - road.ground_height < HIGHEST_ROAD
	return road.has_on_it(_dummy.global_position) and (is_low and not road.is_in_stunt(distance) or road.is_near_jump(distance, JUMP_NEAR))


## Carries them to the edge and over it. Returns true once they are gone.
func haul(road: TrackRoad, delta: float) -> bool:
	_haul_time += delta
	var distance := road.distance_along(_dummy.global_position)
	var here := road.place_on(distance)
	var side := (here.affine_inverse() * _dummy.global_position).x
	var way := here.basis.x * (1.0 if side > 0.0 else -1.0)
	var is_there := absf(side) > road.edge - ARM_LENGTH
	if road.is_near_jump(distance, JUMP_NEAR) and distance < road.jump_from + (8.0 if road.is_bridged else 0.0):
		way = -here.basis.z
		is_there = not road.is_bridged and distance > road.jump_from - ARM_LENGTH
	way = way.slide(Vector3.UP).normalized()
	_dummy.move_input = way
	_dummy.aim = (way + Vector3.UP * 0.45).normalized()
	if not is_there and _haul_time < MOST_HAULING_SECONDS:
		return false
	var them := _load.owner as Dummy
	_load = null
	_dummy.use_item()
	_dummy.get_tree().call_group("feats", "credit", them, "overboards")
	return true
