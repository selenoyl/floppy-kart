class_name ArmyTrack
extends RaceTrack
## Camp Crumple: an army base with a road round it, and far too many things
## lying about that go off.

const FLIGHTS := [
	{from = Vector3(40, 9, -40), to = Vector3(90, 6, -34), look_from = Vector3(84, 1, -52), look_to = Vector3(120, 1, -52)},
	{from = Vector3(640, 16, -20), to = Vector3(700, 10, 6), look_from = Vector3(740, 5, -32), look_to = Vector3(765, 5, -32)},
	{from = Vector3(1120, 13, -34), to = Vector3(1165, 7, -26), look_from = Vector3(1185, 2, 0), look_to = Vector3(1205, -2, 0)},
]
## Borrowed vehicles go back to their spot after standing about this long.
const SECONDS_BEFORE_TOWING := 30.0
const PARKED_WELL := 4.0
## Tanks are too slow for the broken bridge, so they put their foot down in front
## of it.
const TANK_RUN_UP := 50.0
const TANK_HURRY := 1.7
const PLANE_LENGTH := 44.0

var _vehicles: Array[Kart] = []
var _spots: Array[ParkingSpot] = []
var _idle: Array[float] = []
var _hurrying: Array[Kart] = []
## Which end of the plane the player came in at, or 0 when not in it.
var _came_in := 0.0

@onready var _plane: Node3D = $Base/Plane


func _enter_tree() -> void:
	super()
	_spots.assign($MotorPool.get_children())
	for spot_ in _spots:
		var kart: Kart = KART.instantiate()
		kart.name = "Vehicle%d" % _vehicles.size()
		kart.stats = spot_.stats
		$Karts.add_child(kart)
		_vehicles.append(kart)
		_idle.append(0.0)


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	zoom = 4.0
	crate_extras = [Item.Kind.RIFLE, Item.Kind.BAZOOKA, Item.Kind.SNIPER, Item.Kind.RIFLE]
	for i in _vehicles.size():
		_vehicles[i].road = $Road
		_tow(i)
	super()


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "RED ALERT"


func malfunction_seconds() -> float:
	return Alert.SECONDS


func begin_malfunction(malfunction: Malfunction) -> void:
	var alert := Alert.new()
	alert.level = self
	malfunction.add_child(alert)


func _start_race() -> void:
	Malfunction.stop(self)
	super()
	for i in _vehicles.size():
		_tow(i)


## The ones nobody has taken yet.
func parked_vehicles() -> Array[Kart]:
	return _vehicles.filter(func(kart: Kart) -> bool:
		return kart.driver == null and kart.global_position.distance_to(_spots[_vehicles.find(kart)].global_position) < PARKED_WELL and not kart.is_tipped())


func _tow(i: int) -> void:
	var place := _spots[i].global_transform
	_vehicles[i].place_at(place.origin, place.basis.get_euler().y)
	_vehicles[i].fix()
	_idle[i] = 0.0


func _rescue_kart(kart: Kart) -> void:
	if kart in _vehicles and kart.driver == null:
		_tow(_vehicles.find(kart))
	else:
		super(kart)


func _watch_plane() -> void:
	var at := _plane.to_local(player.global_position)
	var is_inside := player.kart != null and absf(at.x) < 4.0 and absf(at.z) < PLANE_LENGTH / 2.0 and at.y > 1.0 and at.y < 7.0
	if is_inside and _came_in == 0.0:
		_came_in = signf(at.z)
	elif not is_inside and _came_in != 0.0:
		if signf(at.z) != _came_in and absf(at.z) >= PLANE_LENGTH / 2.0 and feats:
			Feats.add("planes")
		_came_in = 0.0


func _hurry_tanks() -> void:
	for kart in _vehicles:
		if not kart.stats.has_treads:
			continue
		var is_jumping: bool = kart.driver != null and $Road.is_near_jump($Road.distance_along(kart.global_position), TANK_RUN_UP)
		if is_jumping != (kart in _hurrying):
			# House rules may have changed it, too.
			kart.pace *= TANK_HURRY if is_jumping else 1.0 / TANK_HURRY
			if is_jumping:
				_hurrying.append(kart)
			else:
				_hurrying.erase(kart)


func _physics_process(delta: float) -> void:
	super(delta)
	_watch_plane()
	_hurry_tanks()
	if not multiplayer.is_server():
		return
	for i in _vehicles.size():
		var kart := _vehicles[i]
		var is_home := kart.global_position.distance_to(_spots[i].global_position) < PARKED_WELL and not kart.is_tipped()
		_idle[i] = 0.0 if kart.driver or is_home else _idle[i] + delta
		if _idle[i] > SECONDS_BEFORE_TOWING and not crowd.is_watched(kart.global_position):
			_tow(i)
