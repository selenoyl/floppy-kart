extends MultiMeshInstance3D
## Ore carts that nobody has let go of yet.

## Where each stands, and how it is turned, in degrees.
@export var places := PackedVector4Array()


func _ready() -> void:
	multimesh = MineCarts.new_carts(places.size())
	for i in places.size():
		var place := places[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(place.w)), Vector3(place.x, place.y, place.z)))
