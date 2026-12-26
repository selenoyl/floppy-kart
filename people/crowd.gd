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

@export var road: TrackRoad
@export var race: Race

var people: Array[Dummy] = []
var karts: Array[Kart] = []

var _is_host := true
var _step := 0

@onready var _level: Level = get_parent()


func _ready() -> void:
	_is_host = multiplayer.is_server()
	karts.assign(get_tree().get_nodes_in_group("karts"))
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
	if _is_host:
		for kart in karts:
			kart.crashed.connect(func() -> void: _look_at_crash(kart.global_position))


func _physics_process(_delta: float) -> void:
	if not _is_host:
		return
	_step += 1
	for i in people.size():
		if (i + _step) % STEPS_BETWEEN_CHECKS == 0:
			_set_awake(people[i], _is_needed(people[i]))


## Before a race, everyone goes back to where they belong.
func go_home() -> void:
	for dummy in people:
		_set_awake(dummy, true)
		dummy.get_node("Brain").go_home()


## Whether a player might see something happen there.
func is_watched(point: Vector3) -> bool:
	return _players().any(func(player: Dummy) -> bool:
		return player.global_position.distance_to(point) < WATCH_DISTANCE)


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
	var racer := race.racer_for(by) if by else null
	if racer and race.phase == Race.Phase.RACING and racer.finished_at < 0.0:
		if dummy.is_unmovable:
			racer.stopped += 1
		else:
			racer.launched += 1


## Sends the nearest robot with a clipboard.
func _look_at_crash(point: Vector3) -> void:
	var near := people.filter(func(dummy: Dummy) -> bool:
		return is_awake(dummy) and dummy.global_position.distance_to(point) < MEASURE_DISTANCE)
	near.sort_custom(func(a: Dummy, b: Dummy) -> bool:
		return a.global_position.distance_squared_to(point) < b.global_position.distance_squared_to(point))
	for dummy: Dummy in near:
		if dummy.get_node("Brain").measure(point):
			return
