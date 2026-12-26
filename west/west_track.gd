class_name WestTrack
extends RaceTrack
## Boomtown: a main street, a train that stops for nobody, and a very big bridge
## that somebody filled with dynamite.

const FLIGHTS := [
	{from = Vector3(2300, 16, -7), to = Vector3(2390, 7, 2), look_from = Vector3(2440, 4, 0), look_to = Vector3(2468, 3, 0)},
	{from = Vector3(700, 14, -34), to = Vector3(752, 9, -30), look_from = Vector3(808, -4, 0), look_to = Vector3(815, -2, 0)},
	{from = Vector3(268, 3, 7), to = Vector3(290, 9, -8), look_from = Vector3(317, 2, 0), look_to = Vector3(330, 2, 0)},
]


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for crossing in $Train.crossings:
		for lamps in crossing.get_children():
			if lamps.has_node("On0"):
				parts.append_array([lamps.get_node("On0"), lamps.get_node("On1")])
	return parts


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	# Behind the buildings.
	parking_side = 31.0
	super()


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.STAMPEDE


func _jump_coins() -> Array:
	return $Bridge.coin_spots()
