@tool
class_name SpaceRoad
extends TrackRoad
## The haul road. Nothing holds it up but girders, so there are no pillars and
## no banks beside it.

const RIB_SPACING := 6.0
const RIB := Vector3(20.6, 0.45, 0.5)
const GIRDER_AT := 5.5
const GIRDER := Vector2(0.8, 1.3)

## Like left_openings, but in the right wall.
@export var right_openings: Array[Vector2] = []
## Where it lies on rock, from and to. No girders there.
@export var grounded: Array[Vector2] = []
@export var girder_material: Material


func _openings_at(side: float) -> Array[Vector2]:
	return openings + (left_openings if side < 0.0 else right_openings)


func _add_bank(_side: float, _outer: float, _top: float, _in_openings: bool) -> void:
	pass


func _add_pillars() -> void:
	var ribs: Array[Transform3D] = []
	for i in floori(length / RIB_SPACING):
		var distance := i * RIB_SPACING
		if _has_girders(distance):
			var frame := _frame(distance)
			frame.basis.x *= width_share(distance)
			ribs.append(frame.translated_local(Vector3.DOWN * (THICKNESS + RIB.y / 2.0)))
	var box := BoxMesh.new()
	box.size = RIB
	box.material = girder_material
	var row := MultiMeshInstance3D.new()
	row.multimesh = MultiMesh.new()
	row.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	row.multimesh.mesh = box
	row.multimesh.instance_count = ribs.size()
	for i in ribs.size():
		row.multimesh.set_instance_transform(i, ribs[i])
	_body.add_child(row)
	_add_girders()


func _has_girders(distance: float) -> bool:
	return not (has_jump() and distance > jump_from and distance < jump_to) and not grounded.any(_is_at.bind(distance, 0.0))


## Two beams under the whole road. Nobody drives on them, so they are only
## something to look at.
func _add_girders() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _slices.size() - 1:
		if _is_in_gap(i) or not _has_girders(_distances[i]):
			continue
		for side: float in [-1.0, 1.0]:
			var left := side * GIRDER_AT - GIRDER.x / 2.0
			var right := left + GIRDER.x
			var low := -THICKNESS - GIRDER.y
			var line: Array[Vector2] = [Vector2(right, -THICKNESS), Vector2(right, low), Vector2(left, low), Vector2(left, -THICKNESS)]
			for part in 3:
				var a := Vector3(line[part].x, line[part].y, 0.0)
				var b := Vector3(line[part + 1].x, line[part + 1].y, 0.0)
				_add_piece(tool, i, [_slices[i] * a, _slices[i + 1] * a, _slices[i + 1] * b, _slices[i] * b])
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = girder_material
	_body.add_child(mesh)
