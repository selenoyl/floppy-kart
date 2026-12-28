class_name Crowd
extends Node3D
## Everyone on and around the track who isn't racing. Those nobody is near stand
## still, so a long track can have plenty of them.

## Close enough to a player to be seen moving, or to a kart to be hit by it.
const WATCH_DISTANCE := 100.0
const KART_DISTANCE := 45.0
const VISIBLE_TO := 150.0
const MEASURE_DISTANCE := 70.0
## Not every step, and not all at once.
const STEPS_BETWEEN_CHECKS := 12
## This many punches this close together, in time and place, is a proper brawl.
const PUNCHES_IN_A_BRAWL := 3
const BRAWL_SECONDS := 6.0
const BRAWL_SIZE := 25.0
const BRAWL_HEARD_FROM := 35.0

class Punch:
	var by: Dummy
	var victim: Dummy
	var place: Vector3
	var age := 0.0

@export var road: TrackRoad
@export var race: Race

var people: Array[Dummy] = []
var karts: Array[Kart] = []

var _punches: Array[Punch] = []
var _is_host := true
var _step := 0

@onready var _level: Level = get_parent()


func _ready() -> void:
	_is_host = multiplayer.is_server()
	add_to_group("crowd")
	_level.ready.connect(_meet_karts)
	for dummy: Dummy in get_children():
		people.append(dummy)
		dummy.launched.connect(_on_launched.bind(dummy))
		for mesh: GeometryInstance3D in dummy.find_children("*", "GeometryInstance3D"):
			mesh.visibility_range_end = VISIBLE_TO
		var brain: PedestrianBrain = dummy.get_node("Brain")
		brain.crowd = self
		brain.road = road
		if _is_host:
			brain.settle_in()
		else:
			dummy.obeys_host = true
			dummy.is_puppet = true
			brain.queue_free()
			_set_awake(dummy, false)


## The level only puts its karts out once everything in it is ready.
func _meet_karts() -> void:
	karts.assign(get_tree().get_nodes_in_group("karts"))
	if _is_host:
		for kart in karts:
			kart.crashed.connect(func() -> void: _look_at_crash(kart.global_position))


func _physics_process(delta: float) -> void:
	if not _is_host:
		return
	for punch: Punch in _punches.duplicate():
		punch.age += delta
		if punch.age > BRAWL_SECONDS:
			_punches.erase(punch)
	_step += 1
	for i in people.size():
		if (i + _step) % STEPS_BETWEEN_CHECKS == 0:
			_set_awake(people[i], _is_needed(people[i]))


## Every punch anyone lands. Once there is a brawl, others may join in.
func see_punch(by: Dummy, victim: Dummy) -> void:
	var punch := Punch.new()
	punch.by = by
	punch.victim = victim
	punch.place = victim.global_position
	_punches.append(punch)
	if _punches_near(punch.place).size() < PUNCHES_IN_A_BRAWL:
		return
	var near := people.filter(func(dummy: Dummy) -> bool:
		return is_awake(dummy) and dummy.global_position.distance_to(punch.place) < BRAWL_HEARD_FROM)
	near.shuffle()
	# There is always at least one who can't resist.
	var has_joined := false
	for dummy: Dummy in near:
		if dummy.get_node("Brain").hear_brawl(punch.place, not has_joined):
			has_joined = true


## Someone else in the same brawl to hit, or null.
func fighter_near(place: Vector3, but_not: Dummy) -> Dummy:
	var fighters := {}
	for punch in _punches_near(place):
		for dummy: Dummy in [punch.by, punch.victim]:
			if dummy != but_not and dummy.kart == null and not dummy.is_unmovable:
				fighters[dummy] = true
	return fighters.keys().pick_random() if fighters else null


func _punches_near(place: Vector3) -> Array[Punch]:
	return _punches.filter(func(punch: Punch) -> bool:
		return is_instance_valid(punch.by) and is_instance_valid(punch.victim) and punch.place.distance_to(place) < BRAWL_SIZE)


## Before a race, everyone goes back to where they belong.
func go_home() -> void:
	for dummy in people:
		_set_awake(dummy, true)
		dummy.get_node("Brain").go_home()


## Whether a player might see something happen there.
func is_watched(point: Vector3) -> bool:
	return _players().any(func(player: Dummy) -> bool:
		return player.global_position.distance_to(point) < WATCH_DISTANCE)


## Everyone awake that a player might see, but no more than this many.
func closest_to_players(most: int) -> Array[Dummy]:
	var players := _players()
	var gaps := {}
	for dummy in people:
		if not is_awake(dummy):
			continue
		for player: Dummy in players:
			var gap := player.global_position.distance_to(dummy.global_position)
			if gap < WATCH_DISTANCE:
				gaps[dummy] = minf(gap, gaps.get(dummy, INF))
	var closest: Array[Dummy] = []
	closest.assign(gaps.keys())
	closest.sort_custom(func(a: Dummy, b: Dummy) -> bool: return gaps[a] < gaps[b])
	return closest.slice(0, most)


func is_awake(dummy: Dummy) -> bool:
	return dummy.process_mode != Node.PROCESS_MODE_DISABLED


## Online: wakes exactly these, by number.
func show_awake(numbers: Array) -> void:
	for i in people.size():
		_set_awake(people[i], i in numbers)


func _set_awake(dummy: Dummy, on: bool) -> void:
	if on != is_awake(dummy):
		dummy.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _is_needed(dummy: Dummy) -> bool:
	if dummy.state != Dummy.State.ON_FOOT or is_watched(dummy.global_position):
		return true
	return karts.any(func(kart: Kart) -> bool:
		return kart.driver != null and kart.global_position.distance_to(dummy.global_position) < KART_DISTANCE)


func _players() -> Array:
	if _level.sync:
		return _level.sync.people().map(func(id: int) -> Dummy: return _level.sync.players[id].dummy)
	return [_level.player]


func _on_launched(by: Dummy, dummy: Dummy) -> void:
	if not _is_host:
		return
	_level.items.happen(Items.Event.UNMOVED if dummy.is_unmovable else Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
	_look_at_crash(dummy.global_position)
	var racer := race.racer_for(by) if by and race else null
	if racer and race.phase == Race.Phase.RACING and racer.finished_at < 0.0:
		if dummy.is_unmovable:
			racer.stopped += 1
		else:
			racer.launched += 1


func cheer_overboard(place: Vector3) -> void:
	_level.items.happen(Items.Event.OVERBOARD, place + Vector3.UP * 2.0)


## Sends the nearest robot with a clipboard.
func _look_at_crash(point: Vector3) -> void:
	var near := people.filter(func(dummy: Dummy) -> bool:
		return is_awake(dummy) and dummy.global_position.distance_to(point) < MEASURE_DISTANCE)
	near.sort_custom(func(a: Dummy, b: Dummy) -> bool:
		return a.global_position.distance_squared_to(point) < b.global_position.distance_squared_to(point))
	for dummy: Dummy in near:
		if dummy.get_node("Brain").measure(point):
			return
