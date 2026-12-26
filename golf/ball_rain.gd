class_name BallRain
extends Node3D
## The ball machine has overflowed. Every PC works out the same balls by itself,
## and only the host's hurt.

const BALLS := 400
const RADIUS := 0.95
const FALL_FROM := 46.0
const FALL_SPEED := 32.0
const LAST_START := 6.2
const HOP_SECONDS := 0.62
const HOP_HEIGHT := 3.2
const HOPS := 3
const DRIFT := 5.0
const REACH := 1.7
const LIFT := 5.0
const WIDEST := 7.0

var level: Level

var _time := 0.0
var _balls := new_balls(BALLS)
var _hit := {}


func _ready() -> void:
	top_level = true
	_balls.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 100, 800))
	_balls.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_balls)
	_show_balls()


static func new_balls(count: int) -> MultiMeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	mesh.material = preload("res://golf/ball.tres")
	var balls := MultiMeshInstance3D.new()
	balls.multimesh = MultiMesh.new()
	balls.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	balls.multimesh.mesh = mesh
	balls.multimesh.instance_count = count
	for i in count:
		balls.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	return balls


func _physics_process(delta: float) -> void:
	_time += delta
	_show_balls()


func _show_balls() -> void:
	var road: TrackRoad = level.items.road
	for i in BALLS:
		var since := _time - LAST_START * fposmod(i * 0.618034, 1.0)
		var along := (i + 0.5) * road.length / BALLS
		var side := WIDEST * sin(i * 2.4)
		var height := FALL_FROM - since * FALL_SPEED
		var landed := since - FALL_FROM / FALL_SPEED
		var size := 1.0
		if landed > 0.0:
			var hop := landed / HOP_SECONDS
			height = absf(sin(hop * PI)) * HOP_HEIGHT * pow(0.5, floorf(hop))
			side += landed * DRIFT * (1.0 if i % 2 else -1.0)
			size = clampf((HOPS + 0.6 - hop) * 2.0, 0.0, 1.0)
		var place := Transform3D(Basis(Vector3(1, 0, 0.3).normalized(), _time * 5.0 + i).scaled(Vector3.ONE * maxf(size, 0.001)), Vector3(0, -50, 0))
		if since > 0.0 and size > 0.0:
			var ground := road.place_on(along, side)
			place.origin = ground.origin + Vector3.UP * (height + RADIUS)
			if multiplayer.is_server() and size >= 1.0 and height < 2.5:
				_bonk(i, place.origin, ground.basis.x * signf(landed) * DRIFT * (1.0 if i % 2 else -1.0))
		_balls.multimesh.set_instance_transform(i, place)


## Each ball hits everyone once at most.
func _bonk(ball: int, at: Vector3, way: Vector3) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.distance_to(at) < REACH and [ball, kart] not in _hit:
			_hit[[ball, kart]] = true
			level.items.happen(Items.Event.BONK, at)
			kart.dent(0.25)
			level.items.shove(kart, way + Vector3.UP * LIFT - kart.linear_velocity * 0.35)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy.torso.global_position.distance_to(at) < REACH and [ball, dummy] not in _hit:
			_hit[[ball, dummy]] = true
			level.items.happen(Items.Event.BONK, at)
			dummy.knock_out(way * 1.5 + Vector3.UP * LIFT)
