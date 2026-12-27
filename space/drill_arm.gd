class_name DrillArm
extends SpaceHazard
## A drill as big as a car, going from side to side over the road and back. It
## stands beside the road with its own x pointing across it. Only the host
## decides who gets drilled.

const EVERY := 6.4
const WIDEST := 6.6
const RADIUS := 1.7
const KART_REACH := 1.0
const PERSON_REACH := 0.4
const HEIGHT := 4.0
const TURNS := 1.6
const SHOVE := 11.0
const LIFT := 6.5
const DENT := 0.5
const THROWS_OUT := 0.3
## Racers steer for where it will be by the time they get there.
const LOOK_AHEAD := 0.7

@export var road: TrackRoad
@export var along := 0.0
## From here to the middle of the road.
@export var reach := 18.0

var _nuisance := 0

@onready var _trolley: Node3D = $Trolley
@onready var _bit: Node3D = $Trolley/Bit
@onready var _sparks: CPUParticles3D = $Trolley/Sparks


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_trolley, _bit]


func _ready() -> void:
	_trolley.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nuisance = road.nuisances.size()
	road.nuisances.append(Vector3(along, 0.0, RADIUS))
	_sparks.emitting = true


## Metres to the right of the middle of the road.
func side_at(time: float) -> float:
	return WIDEST * sin(time * TAU / EVERY)


func _process(_delta: float) -> void:
	var time := _time_drawn()
	_trolley.position.x = reach + side_at(time)
	_bit.rotation.y = time * TAU * TURNS


func _physics_process(delta: float) -> void:
	road.nuisances[_nuisance].y = side_at(_level.time + LOOK_AHEAD)
	super(delta)


func _hurt() -> void:
	var at := to_global(Vector3(reach + side_at(_level.time), 0.0, 0.0))
	for kart in _karts_to_hit():
		var way := _away(kart.global_position, at, KART_REACH)
		if way == Vector3.ZERO:
			continue
		_remember(kart)
		_level.items.happen(Items.Event.BONK, kart.global_position + Vector3.UP)
		kart.dent(DENT)
		if kart.driver:
			get_tree().call_group("feats", "credit", kart.driver, "drilled")
			if randf() < THROWS_OUT:
				kart.driver.knock_out(way * SHOVE + Vector3.UP * LIFT)
		_level.items.shove(kart, way * SHOVE + Vector3.UP * LIFT - kart.linear_velocity * 0.7)
	for dummy in _people_to_hit():
		var way := _away(dummy.torso.global_position, at, PERSON_REACH)
		if way != Vector3.ZERO:
			_remember(dummy)
			_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
			dummy.knock_out(way * SHOVE + Vector3.UP * LIFT)


## Which way it would throw something here, or zero if it doesn't touch it.
func _away(point: Vector3, at: Vector3, more: float) -> Vector3:
	var gap := point - at
	if gap.y < -2.0 or gap.y > HEIGHT:
		return Vector3.ZERO
	var flat := gap.slide(Vector3.UP)
	if flat.length() > RADIUS + more:
		return Vector3.ZERO
	return flat.normalized() if flat.length() > 0.1 else global_basis.x
