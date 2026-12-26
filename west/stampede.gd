class_name Stampede
extends Node3D
## Giant chickens, coming the other way. Every PC works out the same ones by
## itself, and only the host's hurt.

const CHICKEN := preload("res://levels/road_chicken.tscn")
const BIRDS := 34
const SIZE := 6.0
const SPEED := 15.0
const WIDEST := 5.5
const REACH := 2.3
const LIFT := 6.0
const STRIDE := 9.0
const GROW_SECONDS := 0.6

var level: Level
var seconds := 9.0

var _time := 0.0
var _birds: Array[Node3D] = []
var _hit := {}


static func new_bird() -> Node3D:
	var bird: Node3D = Chickens.new_chicken()
	# They are made to vanish early when they are small.
	for mesh: MeshInstance3D in bird.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 0.0
	return bird


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in BIRDS:
		_birds.append(new_bird())
		add_child(_birds[i])
	_run()


func _physics_process(delta: float) -> void:
	_time += delta
	_run()


func _run() -> void:
	var road := level.items.road
	var size := SIZE * clampf(minf(_time, seconds - _time) / GROW_SECONDS, 0.01, 1.0)
	for i in BIRDS:
		var along := (i + 0.35 * sin(i * 5.1)) * road.length / BIRDS - _time * SPEED
		var side := WIDEST * sin(i * 2.4 + _time * 0.7)
		var step := _time * STRIDE + i
		var place := road.place_on(along, side, absf(sin(step)) * 0.7)
		var bird := _birds[i]
		# Over the canyon there is nothing to run on.
		bird.visible = not (road.has_jump() and fposmod(along, road.length) > road.jump_from and fposmod(along, road.length) < road.jump_to)
		bird.global_transform = Transform3D(place.basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.BACK, sin(step) * 0.16), place.origin)
		bird.scale = Vector3.ONE * size
		bird.get_node("LegL").rotation.x = sin(step) * 0.9
		bird.get_node("LegR").rotation.x = -sin(step) * 0.9
		bird.get_node("Body/WingL").rotation.z = -0.5 - 0.5 * absf(sin(step * 1.5))
		bird.get_node("Body/WingR").rotation.z = 0.5 + 0.5 * absf(sin(step * 1.5))
		if multiplayer.is_server() and bird.visible and size > SIZE * 0.8:
			_trample(i, place.origin + Vector3.UP * 1.5, place.basis.z.normalized() * SPEED)


## Each one gets everyone once at most.
func _trample(bird: int, at: Vector3, way: Vector3) -> void:
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart.global_position.distance_to(at) < REACH and [bird, kart] not in _hit:
			_hit[[bird, kart]] = true
			level.items.happen(Items.Event.TRAMPLED, at)
			kart.dent(0.4)
			var aside := (kart.global_position - at).slide(Vector3.UP).normalized() * 7.0
			level.items.shove(kart, way * 0.5 + aside + Vector3.UP * LIFT - kart.linear_velocity * 0.7)
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy.kart == null and dummy.torso.global_position.distance_to(at) < REACH and [bird, dummy] not in _hit:
			_hit[[bird, dummy]] = true
			level.items.happen(Items.Event.TRAMPLED, at)
			dummy.knock_out(way * 1.2 + Vector3.UP * LIFT)
