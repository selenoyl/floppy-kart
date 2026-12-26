extends StaticBody3D
## Nowhere Rock itself. See tools/make_meteor.gd for how it got its shape.

@export var mesh: Mesh
@export var material: Material


func _ready() -> void:
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.material_override = material
	add_child(look)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	add_child(shape)
