class_name GolfTrack
extends RaceTrack
## The dummies got out of the lab, and the first place they found was a mini
## golf course. They are not very big.

const FLIGHTS := [
	{from = Vector3(18, 7, 6), to = Vector3(90, 3, -3), look_from = Vector3(60, 1, 0), look_to = Vector3(130, 1.5, 0)},
	{from = Vector3(340, 14, -30), to = Vector3(392, 9, -13), look_from = Vector3(480, 12, 0), look_to = Vector3(500, 16, 0)},
	{from = Vector3(645, 4, 8), to = Vector3(672, 9, 7), look_from = Vector3(725, 12, 0), look_to = Vector3(725, 15, 0)},
]
## How firmly other PCs' clocks follow the host's.
const CLOCK_CATCH_UP := 0.8
const MOST_CLOCK_ERROR := 1.0
const SPRAY_SPEED := 4.0

## Runs the windmill and everything else that moves here, the same for everyone.
var time := 0.0

var _sprays := {}

@onready var _traps: Array[Node] = $SandTraps.get_children()


func _ready() -> void:
	$RaceCamera.flights = FLIGHTS
	super()


func malfunction_kind() -> Malfunction.Kind:
	return Malfunction.Kind.BALLS


func _physics_process(delta: float) -> void:
	super(delta)
	time += delta
	if _race.phase == Race.Phase.RACING:
		var error := _race.clock - time
		time += error if absf(error) > MOST_CLOCK_ERROR else error * CLOCK_CATCH_UP * delta
	for kart in _karts:
		_feel_sand(kart)


func _feel_sand(kart: Kart) -> void:
	kart.is_in_sand = kart.is_on_ground() and _traps.any(func(trap: SandTrap) -> bool: return trap.holds(kart.global_position))
	if kart.is_in_sand and kart not in _sprays:
		var spray: CPUParticles3D = $Spray.duplicate()
		kart.add_child(spray)
		spray.position = Vector3(0, 0.05, 0.6)
		_sprays[kart] = spray
	if kart in _sprays:
		_sprays[kart].emitting = kart.is_in_sand and kart.linear_velocity.length() > SPRAY_SPEED
