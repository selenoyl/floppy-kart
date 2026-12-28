class_name MoonGround
extends BayGround
## The moon as far as you can see: the part that is raced on, hills around it
## that sink away behind the horizon, and a crack full of melted cheese.

const RINGS: Array[float] = [1.0, 1.12, 1.28, 1.5, 1.8, 2.2, 2.7, 3.3]
const SIDES := 96
const SINKS := 95.0


func _build_sea() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var middle := from + Vector2(columns - 1, rows - 1) * step / 2.0
	var half := Vector2(columns - 1, rows - 1) * step / 2.0
	var spots: Array[PackedVector3Array] = []
	for ring in RINGS.size():
		var line := PackedVector3Array()
		var out := (RINGS[ring] - 1.0) / (RINGS[-1] - 1.0)
		for i in SIDES:
			# Around the edge of the square, and rounder further out.
			var way := Vector2.from_angle(i * TAU / SIDES)
			var square := way / maxf(absf(way.x), absf(way.y))
			var at := middle + square.lerp(way * 1.2, smoothstep(0.0, 0.5, out)) * half * RINGS[ring]
			var high := 0.0
			if ring > 0:
				high = luck.randf_range(-3.0, 16.0) * smoothstep(0.0, 0.12, out) * (1.0 - out) - SINKS * out * out
			line.append(Vector3(at.x, high, at.y))
		spots.append(line)
	# A little under the edge of the rest, so there is no gap.
	var inner := PackedVector3Array()
	for spot in spots[0]:
		inner.append(Vector3(middle.x, 0.0, middle.y) + (spot - Vector3(middle.x, 0.0, middle.y)) * 0.985 + Vector3.DOWN * 0.5)
	spots.push_front(inner)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring in spots.size() - 1:
		for i in SIDES:
			var a := spots[ring][i]
			var b := spots[ring][(i + 1) % SIDES]
			var c := spots[ring + 1][(i + 1) % SIDES]
			var d := spots[ring + 1][i]
			for corner: Vector3 in [a, b, c, a, c, d]:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	var hills := MeshInstance3D.new()
	hills.name = "Hills"
	hills.mesh = tool.commit()
	hills.material_override = paint
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)
	var shape := CollisionShape3D.new()
	shape.shape = hills.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	$LandBody.add_child(shape)


func _enter_tree() -> void:
	super()
	deepest = -900.0
	lava.shader = preload("res://moon/fondue.gdshader")


func _build_lava() -> void:
	pass


## The crack is round at both ends.
func lava_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var last := lava_line.size() - 1
	for i in lava_line.size():
		var near_end := minf(lava_line[i].distance_to(lava_line[0]), lava_line[i].distance_to(lava_line[last]))
		var share := clampf(near_end / lava_half, 0.0, 1.0)
		var half := lava_half * sqrt(maxf(1.0 - (1.0 - share) * (1.0 - share), 0.0004))
		for side: float in [-1.0, 1.0]:
			tool.set_uv(Vector2(side, lava_line[i].x))
			tool.add_vertex(lava_line[i] + Vector3(0, 0, half * side))
	for i in last:
		for corner: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + corner)
	return tool.commit()
