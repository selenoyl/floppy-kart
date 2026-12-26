extends Area3D
## Gives any kart that drives over it a boost.

const HALF := Vector2(1.7, 2.0)
const CURTAIN_HEIGHT := 0.9

@export var seconds := 0.9
@export var plate_material: Material
@export var curtain_material: Material


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_add_sheet([
		Vector3(-HALF.x, 0.05, HALF.y), Vector3(-HALF.x, 0.05, -HALF.y),
		Vector3(HALF.x, 0.05, -HALF.y), Vector3(HALF.x, 0.05, HALF.y),
	], plate_material)
	for side: float in [-1.0, 1.0]:
		var x := HALF.x * side
		_add_sheet([
			Vector3(x, CURTAIN_HEIGHT, HALF.y), Vector3(x, 0.05, HALF.y),
			Vector3(x, 0.05, -HALF.y), Vector3(x, CURTAIN_HEIGHT, -HALF.y),
		], curtain_material)


## Four corners, clockwise from the near left. UV2 runs from the first edge to
## the opposite one.
func _add_sheet(corners: Array[Vector3], material: Material) -> void:
	var is_curtain := material == curtain_material
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(Vector3.RIGHT if is_curtain else Vector3.UP)
		tool.set_uv2(spots[corner])
		tool.add_vertex(corners[corner])
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _on_body_entered(body: Node3D) -> void:
	var kart := body as Kart
	if kart and not kart.is_puppet:
		kart.boost_left = maxf(kart.boost_left, seconds)
