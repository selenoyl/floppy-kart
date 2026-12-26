@tool
class_name TrackRoad
extends Path3D
## Builds a road along its curve, with sidewalks and walls beside it. Drag the curve's points in the editor
## and the road follows. The race starts at the first point, and the last point
## should sit on top of the first.

const THICKNESS := 0.5
const WALL_THICKNESS := 0.5
const SPACING := 2.0
const PILLAR_SPACING := 16.0

## Banks of rubble outside the walls let karts that flew off drive back on.
const BANK_WIDTH := 3.2
const TALLEST_BANK := 2.6
const KERB_WIDTH := 0.3

## From the middle to the kerb.
@export var half_width := 7.5
@export var sidewalk_width := 2.5
@export var kerb_height := 0.14
## Above the sidewalk.
@export var wall_height := 1.0
## Height of the ground around the road.
@export var ground_height := -0.4
@export var road_material: Material
@export var kerb_material: Material
@export var sidewalk_material: Material
@export var bank_material: Material
@export var wall_material: Material
@export var underside_material: Material

var length := 0.0
## From the middle to the wall.
var edge := 0.0

var _body: StaticBody3D
## Slices across the road, evenly spaced, with the first one repeated at the end.
var _slices: Array[Transform3D] = []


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
	return absf(local.x) < edge + WALL_THICKNESS and local.y > -1.0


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
	edge = half_width + sidewalk_width
	var outer := edge + WALL_THICKNESS
	var top := kerb_height + wall_height
	_slices.clear()
	var count := ceili(length / SPACING)
	for i in count:
		_slices.append(_frame(length * i / count))
	_slices.append(_slices[0])
	_add_strip([Vector2(-half_width, 0.0), Vector2(half_width, 0.0)], road_material)
	for side: float in [-1.0, 1.0]:
		var kerb := half_width + KERB_WIDTH
		_add_strip(_outline(side, [Vector2(half_width, 0.0), Vector2(kerb, kerb_height)]), kerb_material)
		_add_strip(_outline(side, [Vector2(kerb, kerb_height), Vector2(edge, kerb_height)]), sidewalk_material)
		_add_strip(_outline(side, [
			Vector2(edge, kerb_height), Vector2(edge, top), Vector2(outer, top), Vector2(outer, -THICKNESS),
		]), wall_material)
		_add_bank(side, outer, top)
	_add_strip([Vector2(outer, -THICKNESS), Vector2(-outer, -THICKNESS)], underside_material)
	_add_pillars()


## An outline for the right side, or its mirror image. Outlines run from left to
## right, so that they face outwards.
func _outline(side: float, points: Array[Vector2]) -> Array[Vector2]:
	if side > 0.0:
		return points
	var mirrored: Array[Vector2] = []
	for point in points:
		mirrored.push_front(Vector2(-point.x, point.y))
	return mirrored


## Pulls an outline along the whole road.
func _add_strip(outline: Array[Vector2], material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _slices.size() - 1:
		for side in outline.size() - 1:
			var a := Vector3(outline[side].x, outline[side].y, 0.0)
			var b := Vector3(outline[side + 1].x, outline[side + 1].y, 0.0)
			_add_piece(tool, i, [_slices[i] * a, _slices[i + 1] * a, _slices[i + 1] * b, _slices[i] * b])
	_finish_strip(tool, material)


func _add_piece(tool: SurfaceTool, slice: int, corners: Array[Vector3]) -> void:
	var from := length * slice / (_slices.size() - 1)
	var to := length * (slice + 1) / (_slices.size() - 1)
	var spots: Array[Vector2] = [Vector2(0, from), Vector2(0, to), Vector2(1, to), Vector2(1, from)]
	tool.set_normal((corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized() * -1.0)
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(spots[corner])
		tool.add_vertex(corners[corner])


## Slopes from the top of the wall down to the ground, where the road is low and
## nothing else is in the way.
func _add_bank(side: float, outer: float, top: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var feet: Array[Vector3] = []
	var fits: Array[bool] = []
	for i in _slices.size():
		var foot := _slices[i] * Vector3(side * (outer + BANK_WIDTH), 0.0, 0.0)
		foot.y = ground_height
		feet.append(foot)
		var is_low := _slices[i].origin.y + top - ground_height < TALLEST_BANK
		# The closest road to the foot has to be this bit of it.
		var closest := curve.get_closest_point(Vector3(foot.x, _slices[i].origin.y, foot.z))
		fits.append(is_low and closest.distance_to(_slices[i].origin) < 3.0)
	for i in _slices.size() - 1:
		if not (fits[i] and fits[i + 1]):
			continue
		var near := _slices[i] * Vector3(side * outer, top, 0.0)
		var far := _slices[i + 1] * Vector3(side * outer, top, 0.0)
		if side > 0.0:
			_add_piece(tool, i, [near, far, feet[i + 1], feet[i]])
		else:
			_add_piece(tool, i, [feet[i], feet[i + 1], far, near])
	_finish_strip(tool, bank_material)


func _finish_strip(tool: SurfaceTool, material: Material) -> void:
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
		if other.y < point.y - 3.0 and Vector2(other.x - point.x, other.z - point.z).length() < edge * 2.2:
			return true
	return false
