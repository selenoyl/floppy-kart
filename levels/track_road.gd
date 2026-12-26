@tool
class_name TrackRoad
extends Path3D
## Builds a walled road along its curve. Drag the curve's points in the editor
## and the road follows. The race starts at the first point, and the last point
## should sit on top of the first.

const THICKNESS := 0.5
const WALL_THICKNESS := 0.5
const SPACING := 2.0
const PILLAR_SPACING := 16.0

@export var half_width := 6.5
@export var wall_height := 1.1
@export var road_material: Material
@export var wall_material: Material
@export var underside_material: Material

var length := 0.0

var _body: StaticBody3D


func _ready() -> void:
	curve_changed.connect(_rebuild)
	_rebuild()


## A spot on the road, facing along it. Distance is from the start line, and
## side is in metres to the right of the middle.
func place_on(distance: float, side := 0.0, height := 0.0) -> Transform3D:
	var frame := _frame(fposmod(distance, length))
	return global_transform * frame.translated_local(Vector3(side, height, 0.0))


## How far along the road the nearest bit of it is.
func distance_along(point: Vector3) -> float:
	return curve.get_closest_offset(to_local(point))


## Whether a point is on the road rather than beside, under or over it.
func has_on_it(point: Vector3) -> bool:
	var local := _frame(distance_along(point)).affine_inverse() * to_local(point)
	return absf(local.x) < half_width + WALL_THICKNESS and local.y > -1.0


func _frame(distance: float) -> Transform3D:
	var ahead := curve.sample_baked(fposmod(distance + 0.5, length), true)
	var behind := curve.sample_baked(fposmod(distance - 0.5, length), true)
	return Transform3D(Basis.looking_at(ahead - behind), curve.sample_baked(distance, true))


func _rebuild() -> void:
	if curve == null or curve.point_count < 3:
		return
	length = curve.get_baked_length()
	if _body:
		_body.queue_free()
	_body = StaticBody3D.new()
	_body.physics_material_override = PhysicsMaterial.new()
	# Karts should slide along the walls, not stick to them.
	_body.physics_material_override.friction = 0.1
	add_child(_body)
	var inner := half_width
	var outer := half_width + WALL_THICKNESS
	var walls: Array[Vector2] = [
		Vector2(-outer, -THICKNESS), Vector2(-outer, wall_height), Vector2(-inner, wall_height), Vector2(-inner, 0.0),
	]
	var mirrored: Array[Vector2] = [
		Vector2(inner, 0.0), Vector2(inner, wall_height), Vector2(outer, wall_height), Vector2(outer, -THICKNESS),
	]
	_add_strip([Vector2(-inner, 0.0), Vector2(inner, 0.0)], road_material)
	_add_strip(walls, wall_material)
	_add_strip(mirrored, wall_material)
	_add_strip([Vector2(outer, -THICKNESS), Vector2(-outer, -THICKNESS)], underside_material)
	_add_pillars()


## Pulls an outline along the whole road.
func _add_strip(outline: Array[Vector2], material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili(length / SPACING)
	for i in count:
		var near := _frame(length * i / count)
		var far := _frame(fposmod(length * (i + 1) / count, length))
		for side in outline.size() - 1:
			var a := Vector3(outline[side].x, outline[side].y, 0.0)
			var b := Vector3(outline[side + 1].x, outline[side + 1].y, 0.0)
			var corners: Array[Vector3] = [near * a, far * a, far * b, near * b]
			var ends := [length * i / count, length * (i + 1) / count]
			var spots: Array[Vector2] = [Vector2(0, ends[0]), Vector2(0, ends[1]), Vector2(1, ends[1]), Vector2(1, ends[0])]
			tool.set_normal((corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized() * -1.0)
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.set_uv(spots[corner])
				tool.add_vertex(corners[corner])
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	_body.add_child(mesh)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	_body.add_child(shape)


## Holds up the raised parts, without blocking any road underneath.
func _add_pillars() -> void:
	var ground := INF
	for i in curve.point_count:
		ground = minf(ground, curve.get_point_position(i).y)
	for i in floori(length / PILLAR_SPACING):
		var frame := _frame(i * PILLAR_SPACING)
		var height := frame.origin.y - THICKNESS - ground + 1.0
		if height < 2.5 or _is_road_below(frame.origin):
			continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.mesh.size = Vector3(half_width, height, 1.2)
		mesh.material_override = underside_material
		mesh.position = frame.origin + Vector3.DOWN * (THICKNESS + height / 2.0)
		mesh.rotation.y = frame.basis.get_euler().y
		_body.add_child(mesh)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = mesh.mesh.size
		shape.transform = mesh.transform
		_body.add_child(shape)


func _is_road_below(point: Vector3) -> bool:
	for i in floori(length / 4.0):
		var other := curve.sample_baked(i * 4.0)
		if other.y < point.y - 3.0 and Vector2(other.x - point.x, other.z - point.z).length() < half_width * 2.2:
			return true
	return false
