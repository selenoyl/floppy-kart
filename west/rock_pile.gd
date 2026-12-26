class_name RockPile
extends StaticBody3D
## A cliff, a mesa or a boulder: an outline seen from above, pulled up and then
## knocked about a bit.

const STEP := 6.0
const LAYER := 6.5

## Corners on the ground, as x and z.
@export var outline: PackedVector2Array
@export var bottom := -0.6
@export var top := 10.0
## How far the sides are pushed in, at most.
@export var rough := 2.0
## How much further in the top is than the foot.
@export var lean := 0.0
@export var number := 1
@export var material: Material


func _ready() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var line := _in_steps()
	var layers := maxi(ceili((top - bottom) / LAYER), 1)
	var rings: Array[PackedVector3Array] = []
	for layer in layers + 1:
		var share := float(layer) / layers
		var ring := PackedVector3Array()
		# Whole layers stick out or sit back, as they do in real deserts.
		var ledge := luck.randf() * rough * 0.5
		for i in line.size():
			var along := (line[(i + 1) % line.size()] - line[i - 1]).normalized()
			# They all run the same way round, so this is always inward.
			var inward := Vector2(-along.y, along.x)
			var at := line[i] + inward * (ledge + luck.randf() * rough * 0.5 + lean * share)
			ring.append(Vector3(at.x, lerpf(bottom, top, share), at.y))
		rings.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in layers:
		for i in line.size():
			var j := (i + 1) % line.size()
			var along := line[j] - line[i]
			var side := Vector3(along.y, 0.0, -along.x)
			add_square(tool, rings[layer][i], rings[layer][j], rings[layer + 1][j], rings[layer + 1][i], side)
	var cap := PackedVector2Array()
	for point in rings[layers]:
		cap.append(Vector2(point.x, point.z))
	var corners := Geometry2D.triangulate_polygon(cap)
	for i in range(0, corners.size(), 3):
		add_corner(tool, rings[layers][corners[i]], rings[layers][corners[i + 1]], rings[layers][corners[i + 2]], Vector3.UP)
	finish(self, tool, material)


func _in_steps() -> PackedVector2Array:
	var points := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var line := PackedVector2Array()
	for i in points.size():
		var to := points[(i + 1) % points.size()]
		var parts := maxi(roundi(points[i].distance_to(to) / STEP), 1)
		for part in parts:
			line.append(points[i].lerp(to, float(part) / parts))
	return line


## Two flat triangles that face more or less outwards.
static func add_square(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	add_corner(tool, a, b, c, out)
	add_corner(tool, a, c, d, out)


static func finish(body: StaticBody3D, tool: SurfaceTool, look: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = look
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	body.add_child(shape)


static func add_corner(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var normal := -(b - a).cross(c - a)
	if normal.length_squared() < 0.0001:
		return
	if normal.dot(out) < 0.0:
		normal = -normal
		var swap := b
		b = c
		c = swap
	tool.set_normal(normal.normalized())
	tool.add_vertex(a)
	tool.set_normal(normal.normalized())
	tool.add_vertex(b)
	tool.set_normal(normal.normalized())
	tool.add_vertex(c)
