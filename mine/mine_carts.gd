class_name MineCarts
extends Node3D
## Ore carts nobody is holding on to. They come out of one tunnel, cross the
## road and go down the other, over and over. Every PC works out the same ones
## from the time, and only the host's hurt.

const LONG := 3.0
const REACH := 2.1
const LIFT := 7.0
const DENT := 0.55
const THROWS_OUT := 0.3
const SECONDS_BETWEEN_HITS := 0.8
const WARNING_SECONDS := 3.0
const BLINK_SECONDS := 0.4
const HEARD_FROM := 90.0

## Where the rails run, from where the carts come out.
@export var points := PackedVector3Array()
@export var speed := 17.0
@export var seconds_between := 11.0
## Carts that hang together.
@export var in_a_row := 2
## Red lamps, each beside a spot where the rails cross the road.
@export var warnings: Array[Node3D] = []

var _length := 0.0
var _ends: Array[float] = [0.0]
var _hit_lately := {}
var _carts := MultiMeshInstance3D.new()

@onready var _level: RaceTrack = owner
@onready var _roll: AudioStreamPlayer3D = $Roll


## See Welder.
func loose_parts() -> Array[Node3D]:
	return warnings


func _ready() -> void:
	for i in points.size() - 1:
		_length += points[i].distance_to(points[i + 1])
		_ends.append(_length)
	add_child(_carts)
	_carts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_carts.multimesh = new_carts(ceili(_length / speed / seconds_between + 1.0) * in_a_row)
	_roll.play()


static func new_carts(count: int) -> MultiMesh:
	var carts := MultiMesh.new()
	carts.transform_format = MultiMesh.TRANSFORM_3D
	carts.mesh = cart_mesh()
	carts.instance_count = count
	carts.custom_aabb = AABB(Vector3(-320.0, -20.0, -320.0), Vector3(640.0, 160.0, 640.0))
	return carts


## Where that far along the rails is, facing the way the carts go.
func place_at(distance: float) -> Transform3D:
	var i := 1
	while i < points.size() - 1 and _ends[i] < distance:
		i += 1
	var way := (points[i] - points[i - 1]).normalized()
	return Transform3D(Basis.looking_at(way), points[i - 1] + way * (distance - _ends[i - 1]))


## How far each cart has got. The last ones may be past the end.
func _all_at(time: float) -> Array[float]:
	var found: Array[float] = []
	@warning_ignore("integer_division")
	for i in _carts.multimesh.instance_count / in_a_row:
		var front := (fposmod(time, seconds_between) + i * seconds_between) * speed
		for j in in_a_row:
			found.append(front - j * (LONG + 0.5))
	return found


func _process(_delta: float) -> void:
	var time := _level.time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	var camera := get_viewport().get_camera_3d()
	var nearest := Vector3.INF
	var spots := _all_at(time)
	for i in spots.size():
		var is_out := spots[i] > 0.0 and spots[i] < _length
		var place := place_at(clampf(spots[i], 0.0, _length))
		if is_out:
			# They rattle.
			place.origin.y += absf(sin(time * 23.0 + i)) * 0.04
			place.basis = place.basis * Basis(Vector3.BACK, sin(time * 9.0 + i * 2.0) * 0.03)
			if camera and place.origin.distance_squared_to(camera.global_position) < nearest.distance_squared_to(camera.global_position):
				nearest = place.origin
		else:
			place = place.scaled_local(Vector3.ONE * 0.001)
		_carts.multimesh.set_instance_transform(i, place)
	if nearest != Vector3.INF:
		_roll.global_position = nearest
	for lamp in warnings:
		var at := _nearest_to(lamp.global_position)
		var is_coming := spots.any(func(spot: float) -> bool: return spot > 0.0 and spot < at + 6.0 and spot > at - WARNING_SECONDS * speed)
		lamp.visible = is_coming and fposmod(time, BLINK_SECONDS * 2.0) < BLINK_SECONDS


func _nearest_to(point: Vector3) -> float:
	var best := 0.0
	var gap := INF
	for i in points.size() - 1:
		var spot := Geometry3D.get_closest_point_to_segment(point, points[i], points[i + 1])
		if spot.distance_to(point) < gap:
			gap = spot.distance_to(point)
			best = _ends[i] + points[i].distance_to(spot)
	return best


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	forget(_hit_lately, delta)
	for spot in _all_at(_level.time):
		if spot > 0.0 and spot < _length:
			var place := place_at(spot)
			ram(_level, place.origin + Vector3.UP * 0.7, -place.basis.z * speed, _hit_lately)


## Host only: counts down how long each one is left alone.
static func forget(hit_lately: Dictionary, delta: float) -> void:
	for who: Variant in hit_lately.keys():
		hit_lately[who] -= delta
		if hit_lately[who] <= 0.0 or not is_instance_valid(who):
			hit_lately.erase(who)


## Host only: a cart here, going that way, hits whatever it touches.
static func ram(level: Level, at: Vector3, way: Vector3, hit_lately: Dictionary) -> void:
	for kart: Kart in level.get_tree().get_nodes_in_group("karts"):
		if kart in hit_lately or kart.global_position.distance_squared_to(at) > REACH * REACH:
			continue
		hit_lately[kart] = SECONDS_BETWEEN_HITS
		level.items.happen(Items.Event.CLANG, at + Vector3.UP)
		var push := _push(kart.global_position, at, way)
		if kart.driver:
			level.get_tree().call_group("feats", "credit", kart.driver, "ore_carts")
			if randf() < THROWS_OUT:
				kart.driver.knock_out(push * 0.8)
		kart.dent(DENT)
		level.items.shove(kart, push - kart.linear_velocity)
	for dummy: Dummy in level.get_tree().get_nodes_in_group("dummies"):
		if dummy.kart or dummy in hit_lately or dummy.torso.global_position.distance_squared_to(at) > REACH * REACH:
			continue
		hit_lately[dummy] = SECONDS_BETWEEN_HITS
		level.items.happen(Items.Event.CLANG, at + Vector3.UP)
		dummy.knock_out(_push(dummy.torso.global_position, at, way))
	for prop: RigidBody3D in level.get_tree().get_nodes_in_group("props"):
		if prop.global_position.distance_squared_to(at) < REACH * REACH:
			prop.sleeping = false
			prop.linear_velocity = _push(prop.global_position, at, way)


static func _push(point: Vector3, at: Vector3, way: Vector3) -> Vector3:
	var aside := (point - at).slide(Vector3.UP).slide(way.normalized())
	return way * 0.75 + aside.normalized() * 6.0 + Vector3.UP * LIFT


# ---- the cart itself, painted the way Welder paints things

static var _mesh: ArrayMesh


static func cart_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := Color(0.30, 0.31, 0.36)
	var rust := Color(0.50, 0.25, 0.13)
	_tub(tool, Vector2(0.62, 1.05), Vector2(1.02, 1.45), 0.5, 1.6, iron)
	_tub(tool, Vector2(1.08, 1.51), Vector2(1.08, 1.51), 1.55, 1.7, rust)
	_tub(tool, Vector2(0.5, 1.3), Vector2(0.5, 1.3), 0.34, 0.52, rust)
	for z: float in [-0.75, 0.75]:
		_tub(tool, Vector2(0.98, 0.07), Vector2(0.98, 0.07), 0.26, 0.38, iron, z)
		for x: float in [-0.75, 0.75]:
			_wheel(tool, Vector3(x, 0.32, z), 0.31, 0.14, rust.darkened(0.4))
	# A heap of ore with something shiny in it.
	var luck := RandomNumberGenerator.new()
	luck.seed = 6
	for i in 11:
		var size := luck.randf_range(0.28, 0.5)
		var at := Vector3(luck.randf_range(-0.6, 0.6), 1.62 + luck.randf() * 0.25, luck.randf_range(-1.0, 1.0))
		var is_gem := i % 4 == 1
		_lump(tool, at, size * (0.8 if is_gem else 1.0), Color(0.3, 0.9, 1.0) if is_gem else Color(0.42, 0.33, 0.3), 1.2 if is_gem else 0.0)
	_lump(tool, Vector3(0.0, 1.25, -1.5), 0.2, Color(1.0, 0.8, 0.4), 2.4)
	_mesh = tool.commit()
	_mesh.surface_set_material(0, Welder.paint())
	return _mesh


static func _face(tool: SurfaceTool, corners: Array[Vector3], color: Color, shine := 0.0) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for i in range(1, corners.size() - 1):
		for corner: Vector3 in [corners[0], corners[i], corners[i + 1]]:
			tool.set_normal(normal)
			tool.set_color(color)
			tool.set_uv(Vector2(0.65, 0.25))
			tool.set_uv2(Vector2(shine, 0.0))
			tool.add_vertex(corner)


## A box that may be wider at the top. Half sizes, as x and z.
static func _tub(tool: SurfaceTool, low: Vector2, high: Vector2, from: float, to: float, color: Color, z := 0.0) -> void:
	var ring := func(half: Vector2, y: float) -> Array[Vector3]:
		var corners: Array[Vector3] = [Vector3(-half.x, y, z - half.y), Vector3(half.x, y, z - half.y), Vector3(half.x, y, z + half.y), Vector3(-half.x, y, z + half.y)]
		return corners
	var a: Array[Vector3] = ring.call(low, from)
	var b: Array[Vector3] = ring.call(high, to)
	for i in 4:
		var j := (i + 1) % 4
		_face(tool, [a[i], a[j], b[j], b[i]], color.darkened(0.12 * (i % 2)))
	_face(tool, [b[0], b[1], b[2], b[3]] as Array[Vector3], color.lightened(0.05))
	_face(tool, [a[3], a[2], a[1], a[0]] as Array[Vector3], color.darkened(0.3))


static func _wheel(tool: SurfaceTool, at: Vector3, radius: float, thick: float, color: Color) -> void:
	var out := signf(at.x)
	var rim: Array[Vector3] = []
	for i in 10:
		var angle := TAU * i / 10.0 * -out
		rim.append(at + Vector3(out * thick / 2.0, cos(angle) * radius, sin(angle) * radius))
	_face(tool, rim, color)
	var back := Vector3(-out * thick, 0.0, 0.0)
	var inside: Array[Vector3] = []
	for corner in rim:
		inside.push_front(corner + back)
	_face(tool, inside, color.darkened(0.3))
	for i in 10:
		var j := (i + 1) % 10
		_face(tool, [rim[j], rim[i], rim[i] + back, rim[j] + back], color.darkened(0.2))


static func _lump(tool: SurfaceTool, at: Vector3, size: float, color: Color, shine: float) -> void:
	var tips: Array[Vector3] = [Vector3.UP, Vector3.DOWN]
	for i in 4:
		tips.append(Vector3(cos(i * PI / 2.0 + size), 0.0, sin(i * PI / 2.0 + size)))
	for i in 4:
		var one := tips[2 + i] * size + at
		var two := tips[2 + (i + 1) % 4] * size + at
		_face(tool, [at + Vector3.UP * size * 0.9, one, two] as Array[Vector3], color.darkened(0.1 * (i % 3)), shine)
		_face(tool, [at + Vector3.DOWN * size * 0.9, two, one] as Array[Vector3], color.darkened(0.3), shine)
