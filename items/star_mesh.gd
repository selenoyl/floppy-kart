class_name StarMesh
## A flat five-pointed star that can be seen from both sides, for particles and
## for circling over the heads of dizzy people.

static var _small: ArrayMesh


static func small() -> ArrayMesh:
	if _small:
		return _small
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	for i in 10:
		tool.add_vertex(Vector3.ZERO)
		for corner: int in [i, i + 1]:
			var reach := 0.17 if corner % 2 == 0 else 0.075
			tool.add_vertex(Vector3(sin(corner * PI / 5.0), cos(corner * PI / 5.0), 0.0) * reach)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	_small = tool.commit()
	return _small
