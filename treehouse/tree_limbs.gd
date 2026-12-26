class_name TreeLimbs
extends StaticBody3D
## Limbs and twigs of the tree. Those in the same part of the map are one mesh.

const CELL := 170.0

## Four numbers for each point of each limb: where it is and how thick.
@export var limbs: Array[PackedFloat32Array] = []
@export var sides := 12
@export var bark: Material
## Twigs are not worth bumping into.
@export var is_solid := true


func _ready() -> void:
	var cells := {}
	for i in limbs.size():
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for j in range(0, limbs[i].size(), 4):
			points.append(Vector3(limbs[i][j], limbs[i][j + 1], limbs[i][j + 2]))
			radii.append(limbs[i][j + 3])
		var middle := (points[0] + points[-1]) / 2.0
		var key := Vector2i(floori(middle.x / CELL), floori(middle.z / CELL))
		if key not in cells:
			cells[key] = SurfaceTool.new()
			cells[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		(cells[key] as SurfaceTool).append_from(TreeShapes.limb(points, radii, sides, i + 1), 0, Transform3D.IDENTITY)
	for key: Vector2i in cells:
		var shown := MeshInstance3D.new()
		shown.mesh = cells[key].commit()
		shown.material_override = bark
		add_child(shown)
		if is_solid:
			var shape := CollisionShape3D.new()
			shape.shape = shown.mesh.create_trimesh_shape()
			shape.shape.backface_collision = true
			add_child(shape)
