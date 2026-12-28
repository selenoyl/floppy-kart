class_name BayShapes
## Puts simple shapes together into one mesh with its own colors, so that a
## whole crab is one thing to draw.

static var _paint: StandardMaterial3D


## The paint that goes with them.
static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.75
	return _paint


## Every part is a mesh, where it goes, and its color.
static func together(parts: Array) -> ArrayMesh:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	for part: Array in parts:
		var arrays: Array = (part[0] as Mesh).surface_get_arrays(0)
		var place: Transform3D = part[1]
		var first := spots.size()
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		spots.append_array(place * corners)
		var turn := place.basis.inverse().transposed()
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append((turn * normal).normalized())
		for i in corners.size():
			colors.append(part[2])
		for corner: int in arrays[Mesh.ARRAY_INDEX]:
			order.append(corner + first)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint())
	return mesh


static func ball(radius: float, sides := 12) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	@warning_ignore("integer_division")
	mesh.rings = sides / 2
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func tube(top: float, bottom: float, height: float, sides := 10) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


## A place, turned around the way up first and then the others, in degrees.
static func at(x: float, y: float, z: float, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0) * Basis.from_scale(size), Vector3(x, y, z))


## A round stick between two points.
static func stick(from: Vector3, to: Vector3, thick: float, color: Color, sides := 6) -> Array:
	var way := to - from
	return [tube(thick, thick, way.length(), sides), Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), (from + to) / 2.0), color]
