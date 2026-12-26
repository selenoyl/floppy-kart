class_name TreeBridge
extends Node3D
## A rope bridge that sways. What you see is bent by its shader and what you
## drive on is a row of planks that move the same way, both by the level's clock.

const PLANK := 1.05
const HALF_WIDTH := 8.6
const PIECE := 3.4
const THICK := 0.4
const RAIL := 1.15
## How far it heaves and rolls. The shader has the same sums.
const HEAVE := 0.34
const ROLL := 0.035
const MAST := 7.0
const ROPE := 0.16
## The rope has come off here, as shares of the way across.
const MISSING := Vector2(0.36, 0.64)

@export var road: TreeRoad
## Which of the road's bridges this is.
@export var number := 0
## On which side the rope is missing.
@export var missing_side := 1.0
@export var wood: ShaderMaterial
@export var mast: Material

var _from := 0.0
var _length := 0.0
var _bodies: Array[AnimatableBody3D] = []
var _places: Array[Transform3D] = []
var _alongs: Array[float] = []
var _look: ShaderMaterial

@onready var _level: TreehouseTrack = owner


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var stretch := road.bridges[number]
	_from = stretch.x
	_length = stretch.y - stretch.x
	_look = wood.duplicate()
	_look.set_shader_parameter("span", _length)
	_build_floor()
	_build_ropes()
	_build_masts()
	_build_bodies()
	_move()


static func heave_at(along: float, span: float, time: float) -> float:
	return HEAVE * sin(along * 0.16 - time * 1.9) * sin(along / span * PI)


static func roll_at(along: float, span: float, time: float) -> float:
	return ROLL * sin(time * 1.25 + along * 0.045) * sin(along / span * PI)


func _physics_process(_delta: float) -> void:
	_move()


func _process(_delta: float) -> void:
	_look.set_shader_parameter("clock", _level.drawn_time())
	_look.set_shader_parameter("sway", _level.sway)


func _move() -> void:
	var time := _level.time
	for i in _bodies.size():
		var along := _alongs[i]
		var lift := heave_at(along, _length, time) * _level.sway
		var ahead := heave_at(along + 0.5, _length, time) * _level.sway
		var tilt := Basis(Vector3.RIGHT, atan2(ahead - lift, 0.5)) * Basis(Vector3.BACK, roll_at(along, _length, time) * _level.sway)
		var place := _places[i]
		_bodies[i].global_transform = Transform3D(place.basis * tilt, place.origin + Vector3.UP * lift)


func _build_bodies() -> void:
	var count := ceili(_length / PIECE)
	for i in count:
		var along := (i + 0.5) * _length / count
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		body.physics_material_override = PhysicsMaterial.new()
		body.physics_material_override.friction = 0.1
		_add_box(body, Vector3(HALF_WIDTH * 2.0 + 0.6, THICK, _length / count + 0.12), Vector3(0.0, -THICK / 2.0, 0.0))
		for side: float in [-1.0, 1.0]:
			if not _is_missing(along / _length, side):
				_add_box(body, Vector3(0.35, RAIL, _length / count + 0.05), Vector3(side * HALF_WIDTH, RAIL / 2.0, 0.0))
		add_child(body)
		_bodies.append(body)
		_alongs.append(along)
		_places.append(road.place_on(_from + along))


func _is_missing(share: float, side: float) -> bool:
	return side == missing_side and share > MISSING.x and share < MISSING.y


func _add_box(body: Node3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)


func _build_floor() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luck := RandomNumberGenerator.new()
	luck.seed = number + 5
	var count := roundi(_length / PLANK)
	for i in count:
		var along := (i + 0.5) * _length / count
		var place := road.place_on(_from + along) * Transform3D(Basis(Vector3.UP, luck.randf_range(-0.02, 0.02)), Vector3(luck.randf_range(-0.25, 0.25), -0.14, 0.0))
		var shade := luck.randf_range(0.75, 1.1)
		var color := Color(0.62, 0.42, 0.25) * shade
		# Now and then they ran out of planks.
		if i % 13 == 6:
			color = [Color(0.95, 0.72, 0.1), Color(0.75, 0.2, 0.13), Color(0.55, 0.62, 0.68)][luck.randi() % 3]
		_box(tool, place, Vector3(HALF_WIDTH * 2.0 + luck.randf_range(-0.1, 0.7), 0.28, _length / count * 0.93), along, color)
	# Two thick ropes under the planks.
	for side: float in [-6.0, 0.0, 6.0]:
		_rope(tool, func(along: float) -> Vector3: return road.place_on(_from + along, 0.0, -0.45) * Vector3(side, 0.0, 0.0), 0.0, _length, 0.34)
	_show(tool)


func _build_ropes() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var rail := func(along: float) -> Vector3: return road.place_on(_from + along) * Vector3(side * HALF_WIDTH, RAIL, 0.0)
		var low := func(along: float) -> Vector3: return road.place_on(_from + along) * Vector3(side * HALF_WIDTH, RAIL * 0.5, 0.0)
		var high := func(along: float) -> Vector3:
			var share := along / _length
			return road.place_on(_from + along) * Vector3(side * (HALF_WIDTH + 0.45), lerpf(RAIL + 0.6, MAST - 0.4, (share * 2.0 - 1.0) ** 2.0), 0.0)
		for line: Callable in [rail, low]:
			if side == missing_side:
				_rope(tool, line, 0.0, _length * MISSING.x, ROPE)
				_rope(tool, line, _length * MISSING.y, _length, ROPE)
			else:
				_rope(tool, line, 0.0, _length, ROPE)
		_rope(tool, high, 0.0, _length, ROPE * 1.6)
		for i in range(1, roundi(_length / 3.4)):
			var along := i * _length / roundf(_length / 3.4)
			if not _is_missing(along / _length, side) or i % 2 == 0:
				_beam(tool, road.place_on(_from + along) * Vector3(side * HALF_WIDTH, -0.2, 0.0), high.call(along), ROPE * 0.8, along)
	_show(tool)


func _rope(tool: SurfaceTool, line: Callable, from: float, to: float, thick: float) -> void:
	var steps := maxi(roundi((to - from) / 4.0), 1)
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		_beam(tool, line.call(a), line.call(b), thick, a, b)


func _beam(tool: SurfaceTool, from: Vector3, to: Vector3, thick: float, along: float, along_to := -1.0) -> void:
	var way := to - from
	var side := way.cross(Vector3.UP if absf(way.normalized().y) < 0.9 else global_basis.x).normalized()
	var place := Transform3D(Basis(side, side.cross(way.normalized()) * -1.0, way.normalized()), (from + to) / 2.0)
	_box(tool, place, Vector3(thick, thick, way.length() + thick * 0.5), along, Color(0.78, 0.62, 0.38), along if along_to < 0.0 else along_to)


## A box whose corners know how far along the bridge they are.
func _box(tool: SurfaceTool, place: Transform3D, size: Vector3, along: float, color: Color, along_to := -1.0) -> void:
	var half := size / 2.0
	if place.basis.determinant() < 0.0:
		place.basis.x = -place.basis.x
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := normal.cross(u)
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				corners.append((normal + u * corner.x + v * corner.y) * half)
			for index: int in [0, 2, 1, 0, 3, 2]:
				var corner := corners[index]
				var spot := place * corner
				var at := along if along_to < 0.0 else lerpf(along, along_to, corner.z / size.z + 0.5)
				var middle := road.place_on(_from + clampf(at, 0.0, _length))
				tool.set_normal(place.basis * normal)
				tool.set_color(color)
				tool.set_uv(Vector2(corner.x, corner.z + corner.y))
				tool.set_uv2(Vector2(at, (spot - middle.origin).dot(middle.basis.x)))
				tool.add_vertex(spot)


func _show(tool: SurfaceTool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = _look
	mesh.extra_cull_margin = 2.0
	add_child(mesh)


## Two big posts at each end, which stay put.
func _build_masts() -> void:
	var places: Array[Transform3D] = []
	for end: float in [-0.4, _length + 0.4]:
		for side: float in [-1.0, 1.0]:
			places.append(road.place_on(_from + end) * Transform3D(Basis(Vector3.BACK, side * 0.05), Vector3(side * (HALF_WIDTH + 0.65), MAST / 2.0 - 1.4, 0.0)))
	var post := CylinderMesh.new()
	post.top_radius = 0.42
	post.bottom_radius = 0.6
	post.height = MAST + 2.4
	post.radial_segments = 9
	post.rings = 1
	add_child(TreeRoad.many_of(places, post, mast))
	var body := StaticBody3D.new()
	add_child(body)
	for place in places:
		var shape := CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = 0.5
		shape.shape.height = MAST + 2.0
		shape.transform = place
		body.add_child(shape)
