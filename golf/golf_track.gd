class_name GolfTrack
extends RaceTrack
## The dummies got out of the lab, and the first place they found was a mini
## golf course. They are not very big.

const FLIGHTS := [
	{from = Vector3(18, 7, 6), to = Vector3(90, 3, -3), look_from = Vector3(60, 1, 0), look_to = Vector3(130, 1.5, 0)},
	{from = Vector3(340, 14, -30), to = Vector3(392, 9, -13), look_from = Vector3(480, 12, 0), look_to = Vector3(500, 16, 0)},
	{from = Vector3(645, 4, 8), to = Vector3(672, 9, 7), look_from = Vector3(725, 12, 0), look_to = Vector3(725, 15, 0)},
]


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	super()


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.BALLS
