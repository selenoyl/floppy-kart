class_name Trophy
extends Node3D
## A golden cup with two handles on a dark foot, about a meter high.

const GOLD := Color(1.0, 0.74, 0.2)
const WOOD := Color(0.16, 0.09, 0.06)
## Radius at each height, from the foot up over the rim and back down inside.
const OUTLINE: Array[Vector2] = [
	Vector2(0.17, 0.2), Vector2(0.15, 0.24), Vector2(0.05, 0.3), Vector2(0.045, 0.4), Vector2(0.08, 0.44), Vector2(0.05, 0.48),
	Vector2(0.16, 0.54), Vector2(0.24, 0.66), Vector2(0.28, 0.82), Vector2(0.3, 1.0), Vector2(0.27, 1.0), Vector2(0.24, 0.82), Vector2(0.0, 0.62)]
const SIDES := 24

static var _bowl: Mesh


func _ready() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.metallic = 0.55
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.35, 0.2, 0.02)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = WOOD
	if _bowl == null:
		_bowl = _turned()
	_add(_bowl, gold, Transform3D.IDENTITY)
	var foot := CylinderMesh.new()
	foot.top_radius = 0.2
	foot.bottom_radius = 0.24
	foot.height = 0.2
	foot.radial_segments = SIDES
	_add(foot, wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	var handle := TorusMesh.new()
	handle.inner_radius = 0.1
	handle.outer_radius = 0.15
	handle.rings = 16
	handle.ring_segments = 8
	for side: float in [-1.0, 1.0]:
		_add(handle, gold, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.31, 0.8, 0)))


func _add(mesh: Mesh, material: Material, place: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.transform = place
	add_child(part)


## The outline, turned all the way round.
static func _turned() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OUTLINE.size() - 1:
		for side in SIDES:
			var corners: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := OUTLINE[i + corner.x]
				var angle := TAU * ((side + corner.y) % SIDES) / SIDES
				corners.append(Vector3(sin(angle) * ring.x, ring.y, cos(angle) * ring.x))
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[corner])
	tool.generate_normals()
	return tool.commit()
