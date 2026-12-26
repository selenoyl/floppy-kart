extends Level
## The first race: a lap around the lab the dummies are escaping from.

const PLACES: Array[String] = ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"]
const GRID_ROW := 5.5
const GO_SECONDS := 1.0
const PARKING_GAP := 3.2
## Beyond the wall.
const PARKING_SIDE := 17.0
## Races start by themselves after this long: alone, while waiting for friends,
## after one has joined, and after the last race.
const SECONDS_ALONE := 1.5
const SECONDS_FOR_FRIENDS := 45.0
const SECONDS_AFTER_JOINING := 10.0
const SECONDS_BETWEEN_RACES := 12.0

const ROBOT_NAMES: Array[String] = ["Dent", "Crumple", "Wobbles", "Buckle", "Skid", "Splat", "Bumper", "Airbag"]

## Turn off to race only against other players.
@export var has_robots := true
@export var starts_by_itself := true

var _karts: Array[Kart] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
## The race entry of a robot whose slot a player has just taken.
var _taken_over: Race.Racer
var _taken_kart: Kart
var _prop_starts := {}

@onready var _road: TrackRoad = $Road
@onready var _race: Race = $Race
@onready var _place_label: Label = $RaceText/Place
@onready var _lap_label: Label = $RaceText/Lap
@onready var _big_label: Label = $RaceText/Big
@onready var _results: Label = $RaceText/Results
@onready var _starts_in: Label = $RaceText/StartsIn


func _enter_tree() -> void:
	for i in MOST_KARTS:
		var kart: Kart = KART.instantiate()
		kart.name = "Kart%d" % i
		kart.stats = garage[i % garage.size()]
		$Karts.add_child(kart)
		_karts.append(kart)


func _ready() -> void:
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if is_ancestor_of(prop):
			_prop_starts[prop] = prop.global_transform
	for i in _karts.size():
		_karts[i].road = _road
		_line_up(i)
	super()
	items.road = _road
	if multiplayer.is_server() and player.kart == null:
		player.get_in(first_kart())
	if multiplayer.is_server():
		_fill_grid()
		_park_spares()
		if sync:
			sync.players_changed.connect(_on_players_changed)
		if starts_by_itself:
			_race.time_to_start.connect(_start_race)
			_race.changed.connect(_on_race_changed)
			_race.start_in(SECONDS_FOR_FRIENDS if online else SECONDS_ALONE)


func first_kart() -> Kart:
	return _karts[0]


func spot(slot: int) -> Vector3:
	var beside := 2.4 if slot % 2 else -2.4
	return _road.place_on(_grid_distance(slot), _grid_side(slot) + beside * 0.6, 0.1).origin


func make_room(slot: int) -> void:
	_taken_over = null
	_taken_kart = null
	if slot in _robots:
		_taken_over = _race.racer_for(_robots[slot][1])
		_taken_kart = _robots[slot][1].kart
		_remove_robot(slot)


## Takes over the kart and position of the robot that had this slot, if any.
func player_arrived(id: int, dummy: Dummy, slot: int) -> void:
	var kart := _taken_kart if _taken_kart else _karts[slot]
	if kart.driver == null:
		if _taken_kart == null:
			_line_up(slot)
		dummy.get_in(kart)
	if _taken_over:
		_taken_over.id = id
		_taken_over.dummy = dummy
	elif _race.phase in [Race.Phase.COUNTDOWN, Race.Phase.RACING]:
		_race.racers.append(_racer(id, slot, dummy))
	if _race.starts_in >= 0.0:
		_race.start_in(SECONDS_AFTER_JOINING)


func place_share(dummy: Dummy) -> float:
	var racer := _race.racer_for(dummy)
	return (racer.place - 1.0) / maxf(_race.racers.size() - 1.0, 1.0) if racer else 0.5


## Puts a kart and its driver back on the road. Only robots get this.
func give_kart(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart(INF)
	if kart == null:
		return
	var place := _road.place_on(_race.rescue_distance(dummy), 0.0, 0.8)
	kart.place_at(place.origin, place.basis.get_euler().y)
	if dummy.kart == null:
		dummy.get_in(kart)


func press(dummy: Dummy, presses: int) -> void:
	if _race.phase == Race.Phase.COUNTDOWN:
		presses &= PlayerInput.NEXT_KART
	elif _race.phase == Race.Phase.RACING:
		presses &= ~PlayerInput.NEXT_KART
	super(dummy, presses)


func _unhandled_input(event: InputEvent) -> void:
	var can_start := _race.phase in [Race.Phase.WAITING, Race.Phase.RESULTS]
	if event.is_action_pressed("start_race") and can_start and multiplayer.is_server():
		_start_race()


func _process(delta: float) -> void:
	super(delta)
	var is_held := _race.phase == Race.Phase.COUNTDOWN
	for kart in _karts:
		kart.is_held = is_held
	_show_race()


func _start_race() -> void:
	for prop: RigidBody3D in _prop_starts:
		prop.global_transform = _prop_starts[prop]
		prop.linear_velocity = Vector3.ZERO
		prop.angular_velocity = Vector3.ZERO
		prop.reset_physics_interpolation()
	items.clear()
	_fill_grid()
	var entrants: Array[Race.Racer] = []
	if sync:
		for id: int in sync.people():
			entrants.append(_racer(id, sync.players[id].slot, sync.players[id].dummy))
	else:
		entrants.append(_racer(1, 0, player))
	for slot: int in _robots:
		entrants.append(_racer(_robots[slot][0], slot, _robots[slot][1]))
		_robots[slot][1].get_node("Brain").get_ready()
	for racer in entrants:
		racer.dummy.place_at(spot(racer.slot), 0.0)
	for i in _karts.size():
		_line_up(i)
	for racer in entrants:
		racer.dummy.get_in(_karts[racer.slot])
	_park_spares()
	_race.start(entrants)


func _on_race_changed() -> void:
	if _race.phase == Race.Phase.RESULTS and _race.starts_in < 0.0:
		_race.start_in(SECONDS_BETWEEN_RACES)


## Adds the chosen number of robots, or as many as fit.
func _fill_grid() -> void:
	if not has_robots:
		return
	var taken := [0]
	if sync:
		taken = sync.people().map(func(id: int) -> int: return sync.players[id].slot)
	for slot in MOST_KARTS:
		if _robots.size() < Settings.robots and slot not in taken and slot not in _robots:
			_add_robot(slot)


func _add_robot(slot: int) -> void:
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.name = "Robot%d" % slot
	dummy.paint = WorldSync.PAINTS[slot]
	dummy.takes_items = true
	dummy.position = spot(slot)
	var brain := RacerBrain.new()
	brain.name = "Brain"
	brain.level = self
	brain.road = _road
	brain.race = _race
	brain.skill = randf_range(0.86, 0.98)
	dummy.add_child(brain)
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]
	if _karts[slot].driver == null:
		_line_up(slot)
		dummy.get_in(_karts[slot])


func _remove_robot(slot: int) -> void:
	var dummy: Dummy = _robots[slot][1]
	sync.remove_robot(_robots[slot][0])
	dummy.leave_world()
	dummy.queue_free()
	_robots.erase(slot)


## Fills the gap when a player leaves, unless a race is on.
func _on_players_changed() -> void:
	if _race.phase in [Race.Phase.WAITING, Race.Phase.RESULTS]:
		_fill_grid.call_deferred()


func _racer(id: int, slot: int, dummy: Dummy) -> Race.Racer:
	var racer := Race.Racer.new()
	racer.id = id
	racer.slot = slot
	racer.dummy = dummy
	return racer


## Puts a kart in its place on the starting grid.
func _line_up(slot: int) -> void:
	var place := _road.place_on(_grid_distance(slot), _grid_side(slot), 0.65)
	_karts[slot].place_at(place.origin, place.basis.get_euler().y)


## Moves karts nobody is in off the road, or they'd block the finish line.
func _park_spares() -> void:
	for slot in _karts.size():
		if _karts[slot].driver == null:
			var place := _road.place_on(-slot * PARKING_GAP, PARKING_SIDE)
			_karts[slot].place_at(Vector3(place.origin.x, _road.ground_height + 0.65, place.origin.z), place.basis.get_euler().y - PI / 2.0)


func _grid_distance(slot: int) -> float:
	return -4.0 - slot * GRID_ROW * 0.5


func _grid_side(slot: int) -> float:
	return 3.0 if slot % 2 else -3.0


func _rescue_kart(kart: Kart) -> void:
	var place := _road.place_on(_road.before_corkscrew(_road.distance_along(kart.global_position)), 0.0, 1.0)
	kart.place_at(place.origin, place.basis.get_euler().y)


func _rescue_dummy(dummy: Dummy) -> void:
	var place := _road.place_on(_race.rescue_distance(dummy), 0.0, 0.5)
	dummy.place_at(place.origin, place.basis.get_euler().y)


## Only turns tipped-over karts back on their wheels.
func _reset(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart()
	if kart and kart.is_tipped():
		kart.flip_upright()


func _show_race() -> void:
	var mine := _race.racer_for(player)
	var is_racing := _race.phase == Race.Phase.RACING and mine != null
	_place_label.text = "%s / %d" % [PLACES[mine.place - 1], _race.racers.size()] if is_racing and _race.racers.size() > 1 else ""
	_lap_label.text = "Lap %d / %d     %s" % [clampi(mine.lap, 1, _race.laps), _race.laps, _time_text(_race.clock)] if is_racing else ""
	_big_label.text = _big_text(mine)
	_results.visible = _race.phase == Race.Phase.RESULTS
	if _results.visible:
		_results.text = _results_text()
	_starts_in.text = "Race starts in %d" % ceili(_race.starts_in) if _race.starts_in > SECONDS_ALONE else ""


func _big_text(mine: Race.Racer) -> String:
	match _race.phase:
		Race.Phase.COUNTDOWN:
			return str(ceili(_race.clock))
		Race.Phase.RACING:
			if _race.clock < GO_SECONDS:
				return "GO!"
			if mine and mine.finished_at >= 0.0:
				return "Finished %s!" % PLACES[mine.place - 1] if _race.racers.size() > 1 else "Finished!"
			if _is_going_backwards():
				return "Wrong way!"
			if mine and mine.finished_at < 0.0 and _race.has_skipped(mine):
				return "Missed a bit! Go back"
	return ""


func _results_text() -> String:
	var lines: Array[String] = []
	for racer in _race.racers:
		var who := "You"
		if racer.id < 0:
			who = ROBOT_NAMES[racer.slot]
		elif racer.dummy != player:
			who = "Player %d" % (racer.slot + 1)
		var time := _time_text(racer.finished_at) if racer.finished_at >= 0.0 else "Did not finish"
		lines.append("%s   %s   %s" % [PLACES[racer.place - 1], who, time])
	return "\n".join(lines)


func _time_text(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


func _is_going_backwards() -> bool:
	var kart := player.kart
	if kart == null or kart.linear_velocity.length() < 5.0:
		return false
	var ahead := -_road.place_on(_road.distance_along(kart.global_position)).basis.z
	return kart.linear_velocity.normalized().dot(ahead) < -0.5
