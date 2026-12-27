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

## What everything here falls with. Malfunctions change it, on every PC alike.
var gravity := GRAVITY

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


## Every step, because the level before this one may only close after this one opens.
func _pull() -> void:
	var space := get_world_3d().space
	if PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY) != gravity:
		PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, gravity)


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "Gravity has the hiccups"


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
