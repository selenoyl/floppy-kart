extends SceneTree
## Makes the acorn and the bee of the treehouse. Run:
## godot --headless --path . -s tools/levels/make_tree_meshes.gd

const NUT := Color(0.62, 0.36, 0.12)
const CAP := Color(0.33, 0.2, 0.09)


func _initialize() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.6
	var acorn := SurfaceTool.new()
	acorn.begin(Mesh.PRIMITIVE_TRIANGLES)
	_turn(acorn, [Vector2(0, -0.98), Vector2(0.09, -0.84), Vector2(0.36, -0.66), Vector2(0.6, -0.28), Vector2(0.68, 0.18), Vector2(0.62, 0.3)], NUT, 14, Transform3D.IDENTITY)
	_turn(acorn, [Vector2(0.6, 0.12), Vector2(0.8, 0.16), Vector2(0.82, 0.3), Vector2(0.62, 0.56), Vector2(0.3, 0.7), Vector2(0.11, 0.74), Vector2(0.09, 1.0), Vector2(0.0, 1.03)], CAP, 14, Transform3D.IDENTITY)
	_save(acorn, paint, "acorn")
	var bee := SurfaceTool.new()
	bee.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lying := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var rings: Array[Vector2] = [Vector2(0.0, -0.17), Vector2(0.07, -0.12), Vector2(0.1, -0.03), Vector2(0.1, 0.05), Vector2(0.07, 0.13), Vector2(0.0, 0.17)]
	for i in rings.size() - 1:
		_turn(bee, [rings[i], rings[i + 1]], Color(0.06, 0.04, 0.03) if i % 2 == 0 else Color(1.0, 0.72, 0.08), 7, lying)
	for side: float in [-1.0, 1.0]:
		bee.set_color(Color(0.9, 0.93, 1.0))
		bee.set_normal(Vector3.UP)
		for corner: Vector3 in [Vector3(0.03, 0.09, 0.0), Vector3(0.22, 0.18, -0.03), Vector3(0.2, 0.17, 0.12), Vector3(0.03, 0.09, 0.0), Vector3(0.2, 0.17, 0.12), Vector3(0.22, 0.18, -0.03)]:
			bee.add_vertex(Vector3(corner.x * side, corner.y, corner.z))
	_save(bee, paint, "bee")
	quit()


## Turned on a lathe, from the bottom up.
func _turn(tool: SurfaceTool, outline: Array, color: Color, sides: int, place: Transform3D) -> void:
	for i in outline.size() - 1:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[i + 1]
		for j in sides:
			var corners: Array[Vector3] = []
			for spot: Array in [[a, j], [b, j], [b, j + 1], [a, j + 1]]:
				var angle: float = TAU * spot[1] / sides
				corners.append(Vector3(cos(angle) * spot[0].x, spot[0].y, sin(angle) * spot[0].x))
			for corner: int in [0, 1, 2, 0, 2, 3]:
				var out := Vector3(corners[corner].x, 0.0, corners[corner].z).normalized() * (b.y - a.y) + Vector3.UP * (a.x - b.x)
				tool.set_color(color)
				tool.set_normal(place.basis * out.normalized())
				tool.add_vertex(place * corners[corner])


func _save(tool: SurfaceTool, paint: Material, file: String) -> void:
	tool.index()
	var mesh := tool.commit()
	mesh.surface_set_material(0, paint)
	ResourceSaver.save(mesh, "res://treehouse/%s.res" % file)
