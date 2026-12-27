class_name SpaceTrack
extends RaceTrack
## Nowhere Rock: a haul road strung between the ships that are taking a meteor
## apart. Things weigh half of what they should, and there is nothing at all
## beside the road.

const GRAVITY := 9.0
const FLIGHTS := [
	{from = Vector3(300, 26, 46), to = Vector3(345, 15, 34), look_from = Vector3(400, 5, 0), look_to = Vector3(440, 5, 0)},
	{from = Vector3(955, 34, 40), to = Vector3(1000, 26, 30), look_from = Vector3(1130, -8, -10), look_to = Vector3(1190, -6, -10)},
	{from = Vector3(1800, 7, -15), to = Vector3(1850, 13, -16), look_from = Vector3(1880, 6, 0), look_to = Vector3(1985, 0, 0)},
]
const JUMP_COINS := 7
## Whoever is this far below the road and off it doesn't get back up. Dummies
## can jump.
const TOO_LOW_FOR_KARTS := 1.35
const TOO_LOW_FOR_DUMMIES := 2.2
## Or this far, outside a wall.
const BEHIND_WALL := 0.3
const STUCK_SECONDS := 5.0
const STEPS_BETWEEN_LOOKS := 15

## What everything here falls with. Malfunctions change it, on every PC alike.
var gravity := GRAVITY

## Host only: for how long each has been down there.
var _stuck := {}
var _step := 0

@onready var _launcher: OreLauncher = $Launcher


func _enter_tree() -> void:
	super()
	_pull()


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	super()


## The space is shared with whichever level comes next, so it has to be as it was.
func _exit_tree() -> void:
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, ProjectSettings.get_setting("physics/3d/default_gravity"))


func _physics_process(delta: float) -> void:
	_pull()
	super(delta)
	_step += 1
	if multiplayer.is_server() and _step % STEPS_BETWEEN_LOOKS == 0:
		_fetch_the_stuck()


## The rock is lower than the road in places, and too steep to climb.
func _fetch_the_stuck() -> void:
	for who: Variant in _stuck.keys():
		if not is_instance_valid(who):
			_stuck.erase(who)
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.driver and kart.wheels_on_ground > 0 and _is_stuck_at(kart.global_position + Vector3.DOWN * 0.45, TOO_LOW_FOR_KARTS, true):
			_wait_for(kart, _rescue_kart)
		else:
			_stuck.erase(kart)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in crowd.people or not dummy.can_process() or not dummy.is_on_floor() and dummy.state != Dummy.State.LIMP:
			_stuck.erase(dummy)
		elif _is_stuck_at(dummy.global_position, TOO_LOW_FOR_DUMMIES, false):
			_wait_for(dummy, _rescue_dummy)
		else:
			_stuck.erase(dummy)


func _wait_for(who: Node3D, fetch: Callable) -> void:
	_stuck[who] = _stuck.get(who, 0.0) + float(STEPS_BETWEEN_LOOKS) / Engine.physics_ticks_per_second
	if _stuck[who] >= STUCK_SECONDS:
		_stuck.erase(who)
		fetch.call(who)


func _is_stuck_at(point: Vector3, too_low: float, minds_walls: bool) -> bool:
	var distance := _road.distance_along(point)
	if _road.is_in_stunt(distance) or _road.is_near_jump(distance, 2.0):
		return false
	var local := _road.place_on(distance).affine_inverse() * point
	if local.y < -too_low:
		return true
	return minds_walls and local.y < -BEHIND_WALL and absf(local.x) > _road.edge and not _road.is_open(distance, local.x)


## Every step, because the level before this one may only close after this one opens.
func _pull() -> void:
	var space := get_world_3d().space
	if PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY) != gravity:
		PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, gravity)


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "GRAVITATIONAL DISRUPTION"


func malfunction_seconds() -> float:
	return Hiccups.SECONDS


func begin_malfunction(malfunction: Malfunction) -> void:
	var hiccups := Hiccups.new()
	hiccups.level = self
	malfunction.add_child(hiccups)


## Along the arc everybody flies.
func _jump_coins() -> Array:
	var found := []
	for i in JUMP_COINS:
		@warning_ignore("integer_division")
		var worth := Coins.RED if i == JUMP_COINS / 2 else Coins.GOLD
		found.append([_launcher.flight_at((i + 0.5) / JUMP_COINS) + Vector3.UP * 0.6, worth])
	return found


## Falling a long way brings you near other parts of the road. That must not count
## as having got there.
func _rescue_kart(kart: Kart) -> void:
	if kart.driver == null:
		super(kart)
		return
	var place := _road.place_on(_race.rescue_distance(kart.driver), 0.0, 1.0)
	kart.place_at(place.origin, place.basis.get_euler().y)


func _rescue_dummy(dummy: Dummy) -> void:
	if dummy in crowd.people:
		dummy.get_node("Brain").go_home()
	else:
		super(dummy)
