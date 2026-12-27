class_name TreeShapes
## Bark and leaves, made when the level loads.

const RING_EVERY := 6.0


## A crooked round limb through these points, as thick as the radii say.
static func limb(points: PackedVector3Array, radii: PackedFloat32Array, sides := 12, number := 1, rough := 0.07) -> ArrayMesh:
	var line := Curve3D.new()
	for i in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		line.add_point(points[i], -way, way)
	var length := line.get_baked_length()
	var rings := maxi(ceili(length / RING_EVERY), 3)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.ZERO
	# One more ring at either end, with no width, closes it.
	for ring in rings + 3:
		var i := clampi(ring - 1, 0, rings)
		var along := length * i / rings
		var here := line.sample_baked(along, true)
		var way := (line.sample_baked(minf(along + 0.5, length), true) - line.sample_baked(maxf(along - 0.5, 0.0), true)).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		side = side.slide(way).normalized()
		var up := side.cross(way)
		var radius := _radius_at(line, points, radii, here, along, length) if ring == i + 1 else 0.0
		for j in sides + 1:
			var angle := TAU * j / sides
			var lump := 1.0 + rough * (sin(angle * 3.0 + number + along * 0.05) + 0.7 * sin(angle * 5.0 + number * 2.0 - along * 0.11))
			tool.set_uv(Vector2(float(j) / sides * roundf(TAU * radii[0]), along))
			tool.add_vertex(here + (side * cos(angle) + up * sin(angle)) * radius * lump)
	_sew(tool, rings + 2, sides)
	return tool.commit()


static func _radius_at(line: Curve3D, points: PackedVector3Array, radii: PackedFloat32Array, _here: Vector3, along: float, _length: float) -> float:
	var before := 0.0
	for i in range(1, points.size()):
		var at := line.get_closest_offset(points[i]) if i < points.size() - 1 else line.get_baked_length()
		if along <= at or i == points.size() - 1:
			return lerpf(radii[i - 1], radii[i], clampf((along - before) / maxf(at - before, 0.01), 0.0, 1.0))
		before = at
	return radii[-1]


## Joins rings of corners into a skin, with its outside showing.
static func _sew(tool: SurfaceTool, rings: int, sides: int) -> void:
	var row := sides + 1
	for i in rings:
		for j in sides:
			var a := i * row + j
			for corner: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				tool.add_index(corner)
	tool.generate_normals()


## A ball of big leaves around something dark, one metre in radius. Colors say
## how light each leaf is.
static func clump(leaves: int, number: int, leaf_size := 0.6) -> ArrayMesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 0.8
	ball.height = 1.35
	ball.radial_segments = 9
	ball.rings = 4
	var arrays := ball.get_mesh_arrays()
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for corner: int in arrays[Mesh.ARRAY_INDEX]:
		var spot := spots[corner]
		tool.set_color(Color(0.0, 0.0, 0.0))
		tool.set_normal(spot.normalized())
		tool.add_vertex(spot)
	for i in leaves:
		# Evenly all round.
		var height := 1.0 - 2.0 * (i + 0.5) / leaves
		var turn := i * 2.399963
		var out := Vector3(cos(turn) * sqrt(1.0 - height * height), height, sin(turn) * sqrt(1.0 - height * height))
		var middle := out * Vector3(0.88, 0.76, 0.88) * luck.randf_range(0.86, 1.08)
		var way := (Vector3(luck.randf_range(-1, 1), luck.randf_range(-1.1, 0.3), luck.randf_range(-1, 1))).slide(out).normalized()
		var across := out.cross(way).normalized()
		var long := leaf_size * luck.randf_range(0.75, 1.25)
		var wide := long * 0.42
		var lift := out * long * 0.22
		var stem := middle - way * long * 0.5 - lift * 0.4
		var tip := middle + way * long * 0.6 - lift
		var left := middle - across * wide - lift * 0.5
		var right := middle + across * wide - lift * 0.5
		var light := luck.randf_range(0.35, 1.0)
		for corner: Vector3 in [stem, left, tip, stem, tip, right]:
			tool.set_color(Color(light, 1.0 if corner == tip else 0.0, 0.0))
			tool.set_normal((out + (corner - middle) * 0.6).normalized())
			tool.add_vertex(corner)
	return tool.commit()
