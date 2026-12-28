class_name MoonTrack
extends FloatyTrack
## Lunar Impact: past the base, through a crater, through the mine where the
## cheese comes from, and over a crack in the ground full of fondue. Things weigh
## a third of what they should.

const GRAVITY := 6.0
const FLIGHTS := [
	{from = Vector3(10, 9, -34), to = Vector3(80, 6, -20), look_from = Vector3(20, 6, 30), look_to = Vector3(120, 3, 10)},
	{from = Vector3(395, 24, 40), to = Vector3(450, 14, 30), look_from = Vector3(470, 0, 0), look_to = Vector3(540, 2, 0)},
	{from = Vector3(930, 15, -34), to = Vector3(965, 11, -24), look_from = Vector3(985, 0, 0), look_to = Vector3(1020, 2, 0)},
]
## Beside the road at the start.
const PARKED_AT := 14.6

var shell := MoonShell.new()

@onready var _ground: MoonGround = $Ground


func _usual_gravity() -> float:
	return GRAVITY


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	shell.name = "Shell"
	shell.road = $Road
	shell.ground = _ground
	add_child(shell)
	$Lava/Net.mesh = _ground.lava_mesh()
	$Lava/Net.material_override = _ground.lava
	super()


func weld_cell() -> float:
	return 60.0


## Things only seen later on, for the loading screen to draw. See WarmUp.
func hidden_looks() -> Array[Node3D]:
	var beam: MeshInstance3D = $Saucers.get_child(0).get_node("Beam").duplicate(0)
	beam.visible = true
	beam.set_instance_shader_parameter("strength", 1.0)
	var looks: Array[Node3D] = [beam]
	return looks


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "ABDUCTION"


func malfunction_seconds() -> float:
	return 14.0


func begin_malfunction(malfunction: Malfunction) -> void:
	var fleet: Saucers = $Saucers.new_fleet(malfunction_seconds())
	malfunction.add_child(fleet)


func _park_spares() -> void:
	for slot in _karts.size():
		if _karts[slot].driver == null:
			var place := _road.place_on(-6.0 - slot * PARKING_GAP, PARKED_AT, 0.65)
			_karts[slot].place_at(place.origin, place.basis.get_euler().y - PI / 2.0)
