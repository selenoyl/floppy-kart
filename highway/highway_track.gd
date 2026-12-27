class_name HighwayTrack
extends RaceTrack
## Rush Hour: a lap of the ring road, the wrong way round, with everybody on
## their way home.

const FLIGHTS := [
	{from = Vector3(20, 4.5, -11), to = Vector3(100, 3.0, -5), look_from = Vector3(70, 1.5, 0), look_to = Vector3(160, 1.0, 1)},
	{from = Vector3(700, 13, 16), to = Vector3(752, 5, 3), look_from = Vector3(800, 1, 0), look_to = Vector3(850, 1, 0)},
	{from = Vector3(1764, 9, 17), to = Vector3(1786, 6, 13), look_from = Vector3(1821, 1, 0), look_to = Vector3(1826, 3, 0)},
]
const SLEEP_SECONDS := 13.0


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	# Behind the noise barrier.
	parking_side = 21.0
	super()


func malfunction_share() -> float:
	return 0.6


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "Everyone fell asleep at the wheel"


func malfunction_seconds() -> float:
	return SLEEP_SECONDS


func begin_malfunction(_malfunction: Malfunction) -> void:
	$Traffic.nod_off(SLEEP_SECONDS)
