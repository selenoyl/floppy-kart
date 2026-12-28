class_name TropicTrack
extends RaceTrack
## Whiplash Bay: along the beach, out over the lagoon, up through the jungle,
## and over the side of a volcano that isn't quite asleep.

const FLIGHTS := [
	{from = Vector3(20, 7, -26), to = Vector3(95, 4, -14), look_from = Vector3(70, 1, 0), look_to = Vector3(150, 2, 4)},
	{from = Vector3(330, 14, -30), to = Vector3(400, 7, -22), look_from = Vector3(400, 1, 0), look_to = Vector3(470, 2, 0)},
	{from = Vector3(800, 12, -26), to = Vector3(835, 9, -17), look_from = Vector3(858, 0, 0), look_to = Vector3(885, 2, 0)},
]
## Beside the road at the start, behind the wall.
const PARKED_AT := 14.6
const HATS: Array[int] = [0, 1, 6]
const HAWAIIAN := 4
const SHADES := 7
const RED_SKY := Color(1.0, 0.55, 0.4)

var shell := BayShell.new()
var _sunlight := Color.WHITE
var _fountain: CPUParticles3D

@onready var _ground: BayGround = $Ground


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	shell.name = "Shell"
	shell.road = $Road
	shell.ground = _ground
	add_child(shell)
	$Lava/Net.mesh = _ground.lava_mesh()
	$Lava/Net.material_override = _ground.lava
	_fountain = $Fountain
	_sunlight = $Lights.light_color
	_dress_tourists()
	super()


## Everyone here is on holiday.
func _dress_tourists() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 12
	for person: Node in $Crowd.get_children():
		if person is Dummy:
			var look := Outfit.with(0, Outfit.Slot.JACKET, HAWAIIAN)
			look = Outfit.with(look, Outfit.Slot.EYES, SHADES if luck.randf() < 0.7 else 0)
			look = Outfit.with(look, Outfit.Slot.HAT, HATS[luck.randi() % HATS.size()])
			person.look = look


func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = [$Coconuts/Thrower]
	return parts


func weld_cell() -> float:
	return 60.0


## Things only seen later on, for the loading screen to draw. See WarmUp.
func hidden_looks() -> Array[Node3D]:
	var bomb := MeshInstance3D.new()
	bomb.mesh = $Coconuts.bomb
	var looks: Array[Node3D] = [$Wave/Spray.duplicate(0), $Geysers/Steam.duplicate(0), $Fountain.duplicate(0), bomb]
	return looks


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.OWN


func malfunction_name() -> String:
	return "VOLCANO TANTRUM"


func malfunction_seconds() -> float:
	return 14.0


func begin_malfunction(malfunction: Malfunction) -> void:
	var eruption := Eruption.new()
	eruption.level = self
	eruption.seconds = malfunction_seconds()
	malfunction.add_child(eruption)


func set_erupting(on: bool) -> void:
	_fountain.emitting = on
	$Lights.light_color = _sunlight * RED_SKY if on else _sunlight


func _park_spares() -> void:
	for slot in _karts.size():
		if _karts[slot].driver == null:
			var place := _road.place_on(-6.0 - slot * PARKING_GAP, PARKED_AT, 0.65)
			_karts[slot].place_at(place.origin, place.basis.get_euler().y - PI / 2.0)
