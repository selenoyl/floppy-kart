class_name DriftRocks
extends SpaceHazard
## Rocks that wander across the road, tumbling, a few at each crossing. They come
## from below on one side and leave above the other. Only the host decides who
## gets hit.

const SPEED := 5.5
const SECONDS_BETWEEN := 5.2
## They grow in and shrink away at the ends, too far off to notice.
const REACH := 55.0
const FADE := 12.0
const SMALLEST := 1.5
const BIGGEST := 2.4
const RISE := 0.2
const KART_REACH := 0.9
const PERSON_REACH := 0.4
const LIFT := 4.5
const DENT := 0.45
const LOOK_AHEAD := 0.9
const FAR := 100.0

@export var road: TrackRoad
## Metres along the road of each crossing.
@export var crossings: PackedFloat32Array
@export var rock: Mesh
@export var material: Material

var _rocks := MultiMeshInstance3D.new()
var _places: Array[Transform3D] = []
var _first_nuisance := 0
var _each := 0


func _ready() -> void:
	_each = ceili(2.0 * REACH / SPEED / SECONDS_BETWEEN)
	_first_nuisance = road.nuisances.size()
	for along in crossings:
		_places.append(road.place_on(along))
		road.nuisances.append(Vector3(along, FAR, BIGGEST))
	_rocks.multimesh = MultiMesh.new()
	_rocks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_rocks.multimesh.mesh = rock
	_rocks.multimesh.instance_count = _each * crossings.size()
	_rocks.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_rocks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rocks.material_override = material
	add_child(_rocks)
	_show_rocks()


## How far to the right of the middle this rock is.
func side_of(crossing: int, i: int, time: float) -> float:
	var way := 1.0 if crossing % 2 else -1.0
	return way * (fposmod(time - crossing * 1.7 - i * SECONDS_BETWEEN, _each * SECONDS_BETWEEN) * SPEED - REACH)


func _size_of(crossing: int, i: int) -> float:
	return lerpf(SMALLEST, BIGGEST, fposmod((crossing * 3 + i) * 0.618, 1.0))


func _middle_of(crossing: int, i: int, time: float) -> Vector3:
	var side := side_of(crossing, i, time)
	var way := 1.0 if crossing % 2 else -1.0
	return _places[crossing] * Vector3(side, _size_of(crossing, i) * 0.8 + side * way * RISE, 0.0)


func _process(_delta: float) -> void:
	_show_rocks()


func _show_rocks() -> void:
	var time := _time_drawn()
	for crossing in crossings.size():
		for i in _each:
			var side := side_of(crossing, i, time)
			var size := _size_of(crossing, i) * smoothstep(REACH, REACH - FADE, absf(side))
			var turn := Basis(Vector3(0.4, 0.3, 1.0).normalized(), -side / 3.0 + i * 2.0)
			_rocks.multimesh.set_instance_transform(crossing * _each + i, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.001)), _middle_of(crossing, i, time)))


func _physics_process(delta: float) -> void:
	for crossing in crossings.size():
		var nearest := FAR
		for i in _each:
			var side := side_of(crossing, i, _level.time + LOOK_AHEAD)
			if absf(side) < absf(nearest):
				nearest = side
		road.nuisances[_first_nuisance + crossing].y = nearest if absf(nearest) < 9.0 else FAR
	super(delta)


func _hurt() -> void:
	for crossing in crossings.size():
		for i in _each:
			if absf(side_of(crossing, i, _level.time)) < 14.0:
				_bump(crossing, _middle_of(crossing, i, _level.time), _size_of(crossing, i))


func _bump(crossing: int, at: Vector3, size: float) -> void:
	var speed := _places[crossing].basis.x * SPEED * (1.0 if crossing % 2 else -1.0)
	for kart in _karts_to_hit():
		if kart.global_position.distance_to(at) > size + KART_REACH:
			continue
		_remember(kart)
		_level.items.happen(Items.Event.BONK, kart.global_position + Vector3.UP)
		var aside := (kart.global_position - at).slide(Vector3.UP).normalized() * 5.0
		if kart.driver and kart.linear_velocity.length() > 20.0 and randf() < 0.3:
			kart.driver.knock_out(kart.linear_velocity * 0.4 + aside + Vector3.UP * LIFT)
		kart.dent(DENT)
		_level.items.shove(kart, speed * 0.6 + aside + Vector3.UP * LIFT - kart.linear_velocity * 0.6)
	for dummy in _people_to_hit():
		if dummy.torso.global_position.distance_to(at) < size + PERSON_REACH:
			_remember(dummy)
			_level.items.happen(Items.Event.BONK, dummy.torso.global_position + Vector3.UP)
			dummy.knock_out(speed * 1.2 + Vector3.UP * LIFT)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if prop.global_position.distance_to(at) < size + PERSON_REACH:
			prop.sleeping = false
			prop.linear_velocity = speed + Vector3.UP * 2.0
