class_name TreeAcorns
extends Node3D
## Acorns as big as a kart wheel. A squirrel throws them at the road, and when
## the tree shakes they come down everywhere. Every PC works out the same ones
## from the clock, and only the host's hurt.

const EVERY := 1.9
const FLIGHT_SECONDS := 1.7
const THROW_UP := 14.0
const REST := 6
const HOPS := 3
const HOP_SECONDS := 0.55
const HOP_HEIGHT := 2.4
const ROLL_SPEED := 5.5
const RADIUS := 0.8
const REACH := 1.75
const LIFT := 5.5
const WIDEST := 6.0
const SHADOW := 2.4
const DEEP := Vector3(0, -900, 0)
## For when it rains.
const RAIN := 150
const RAIN_FROM := 60.0
const RAIN_FALL_SECONDS := 1.5

@export var road: TrackRoad
## The stretch of road the squirrel throws at.
@export var zone := Vector2.ZERO
@export var acorn_mesh: Mesh
@export var shadow_material: Material

var level: RaceTrack
## Above 0, it rains acorns for so long instead.
var rain_seconds := 0.0

var _time := 0.0
var _acorns: MultiMeshInstance3D
var _shadows: MultiMeshInstance3D
var _hit := {}

@onready var _arm: Node3D = get_node_or_null("Thrower/Arm")
@onready var _tail: Node3D = get_node_or_null("Thrower/Tail")
@onready var _head: Node3D = get_node_or_null("Thrower/Head")
@onready var _held: Node3D = get_node_or_null("Thrower/Arm/Held")


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [_arm, _tail, _head]


## The same acorns, but from all over the tree.
func new_rain(seconds: float) -> TreeAcorns:
	var rain := TreeAcorns.new()
	rain.road = road
	rain.acorn_mesh = acorn_mesh
	rain.shadow_material = shadow_material
	rain.rain_seconds = seconds
	rain.level = level
	return rain


func _ready() -> void:
	if level == null:
		level = owner
	var count := _count()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * SHADOW * 2.0
	_acorns = _new_many(acorn_mesh, null, count)
	_shadows = _new_many(disc, shadow_material, count)
	_shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _count() -> int:
	return RAIN if rain_seconds > 0.0 else ceili((FLIGHT_SECONDS + HOPS * HOP_SECONDS) / EVERY) + 1


func _new_many(mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	places.resize(count)
	places.fill(Transform3D(Basis.IDENTITY, DEEP))
	var made := TreeRoad.many_of(places, mesh, material)
	made.top_level = true
	made.custom_aabb = AABB(Vector3(-320, -20, -320), Vector3(640, 260, 640))
	made.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(made)
	return made


static func luck(number: int) -> float:
	return fposmod(sin(number * 12.9898) * 43758.5453, 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	var time := _time if rain_seconds > 0.0 else level.time
	for i in _count():
		var number := i
		var since := 0.0
		if rain_seconds > 0.0:
			since = _time - luck(i * 7 + 3) * (rain_seconds - 3.0)
		else:
			# Which throw this one is on.
			var newest := floori(time / EVERY)
			number = newest - posmod(newest - i, _count())
			since = time - number * EVERY
			if number < 0 or number % REST == REST - 1:
				since = -1.0
		_show(i, number, since)


## Where on the road one lands, as metres along and to the right.
func _goal(number: int) -> Vector2:
	var side := (luck(number * 3 + 1) * 2.0 - 1.0) * WIDEST
	if rain_seconds > 0.0:
		return Vector2(road.length * (number + 0.5) / RAIN, side)
	return Vector2(lerpf(zone.x, zone.y, luck(number * 5 + 2)), side)


func _show(i: int, number: int, since: float) -> void:
	var flight := RAIN_FALL_SECONDS if rain_seconds > 0.0 else FLIGHT_SECONDS
	var after := since - flight
	if since < 0.0 or after > HOPS * HOP_SECONDS + 1.6:
		_acorns.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, DEEP))
		_shadows.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, DEEP))
		return
	var goal := _goal(number)
	var ground := road.place_on(goal.x, goal.y)
	var at := ground.origin + Vector3.UP * RADIUS
	if road is TrackRoad and road.is_near_jump(goal.x, 4.0):
		at = DEEP
	elif after < 0.0:
		var share := since / flight
		if rain_seconds > 0.0:
			at += Vector3.UP * RAIN_FROM * (1.0 - share * share)
		else:
			var from := _held.global_position if _held else global_position
			at = from.lerp(at, share) + Vector3.UP * THROW_UP * 4.0 * share * (1.0 - share)
	else:
		# Bounces off to the nearest side, and over the edge.
		var hop := after / HOP_SECONDS
		var side := goal.y + signf(goal.y) * after * ROLL_SPEED
		at = road.place_on(goal.x, side).origin + Vector3.UP * (RADIUS + absf(sin(hop * PI)) * HOP_HEIGHT * pow(0.55, floorf(hop)))
		if absf(side) > road.edge:
			at = _beside_road(at, (absf(side) - road.edge) / ROLL_SPEED)
	var spin := Basis(Vector3(1.0, 0.0, 0.4).normalized(), since * 6.0 + number) if after < 0.0 or absf(goal.y) > 0.0 else Basis.IDENTITY
	_acorns.multimesh.set_instance_transform(i, Transform3D(spin, at))
	var is_coming := after < 0.0 and at != DEEP
	var closing := clampf(since / flight, 0.0, 1.0)
	_shadows.multimesh.set_instance_transform(i, Transform3D(ground.basis.orthonormalized().scaled(Vector3.ONE * (0.35 + 0.65 * closing)), ground.origin + ground.basis.y * 0.05) if is_coming else Transform3D(Basis.IDENTITY, DEEP))
	if multiplayer.is_server() and after > -0.12 and after < HOPS * HOP_SECONDS and at != DEEP:
		_bonk(number, at, ground.basis.x * signf(goal.y) * ROLL_SPEED)


## Where one that has been off the road for so long is.
func _beside_road(at: Vector3, seconds: float) -> Vector3:
	return at + Vector3.DOWN * 9.0 * seconds * seconds


## Each one hits everyone once at most.
func _bonk(number: int, at: Vector3, way: Vector3) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.distance_to(at) < REACH and [number, kart] not in _hit:
			_hit[[number, kart]] = true
			level.items.happen(Items.Event.BONK, at)
			kart.dent(0.3)
			level.items.shove(kart, way * 0.6 + Vector3.UP * LIFT - kart.linear_velocity * 0.4)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy.torso.global_position.distance_to(at) < REACH and [number, dummy] not in _hit:
			_hit[[number, dummy]] = true
			level.items.happen(Items.Event.BONK, at)
			dummy.knock_out(way * 1.3 + Vector3.UP * LIFT)
	if _hit.size() > 400:
		_hit.clear()


## The squirrel winds up, throws, and swishes its tail.
func _process(_delta: float) -> void:
	if _arm == null:
		return
	var time := level.drawn_time()
	var number := floori(time / EVERY)
	var since := time - number * EVERY
	var is_throwing := number % REST != REST - 1
	var wind := smoothstep(EVERY - 0.7, EVERY - 0.05, since)
	var swing := exp(-since * 5.0) if is_throwing else 0.0
	_arm.rotation.x = 0.4 - wind * 1.9 + swing * 2.0
	_held.visible = since > 0.6
	_tail.rotation.x = sin(time * 2.2) * 0.14
	_tail.rotation.z = sin(time * 1.3) * 0.12
	_head.rotation.y = sin(time * 0.8) * 0.3
