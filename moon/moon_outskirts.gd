class_name MoonOutskirts
extends BayGround
## The moon as far as you can see around the part that is raced on: land in
## bigger squares with craters and a rim of hills, all of it fine to drive on,
## and then the far side, which sinks away behind the horizon.

const RINGS: Array[float] = [1.0, 1.05, 1.12, 1.22, 1.36, 1.55, 1.8]
const SIDES := 96
const SINKS := 95.0

## What is left out in the middle.
@export var hole := Rect2()


func _enter_tree() -> void:
	super()
	deepest = -900.0


func _is_left_out(corner: Vector3) -> bool:
	return hole.has_point(Vector2(corner.x, corner.z) + Vector2.ONE * step / 2.0)


func _build_sea() -> void:
	_build_far_side()
	_build_lip()


## A strip under the edge of the part in the middle. Its squares are smaller, so
## without this there would be cracks thinner than a hair.
func _build_lip() -> void:
	var ground: MoonGround = get_parent()
	var corners: Array[Vector2] = [hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var from_corner := corners[side]
		var way := (corners[(side + 1) % 4] - from_corner).normalized()
		var inward := Vector2(-way.y, way.x) * ground.step
		for i in roundi(from_corner.distance_to(corners[(side + 1) % 4]) / ground.step):
			var a := from_corner + way * i * ground.step
			var b := a + way * ground.step
			for corner: Array in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
				var at: Vector2 = corner[0] + inward * corner[1]
				tool.set_normal(ground.up_at(at.x, at.y))
				tool.add_vertex(ground.on(at.x, at.y, corner[1] * -0.5))
	var lip := MeshInstance3D.new()
	lip.name = "Lip"
	lip.mesh = tool.commit()
	lip.material_override = paint
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lip)
	_hold(lip.mesh)


func _hold(mesh: Mesh) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	$LandBody.add_child(shape)


func _build_far_side() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var half := Vector2(columns - 1, rows - 1) * step / 2.0
	var middle := from + half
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
				high = luck.randf_range(-3.0, 9.0) * smoothstep(0.0, 0.12, out) * (1.0 - out) - SINKS * out * out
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
			for corner: Vector3 in [a, c, b, a, d, c]:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	var hills := MeshInstance3D.new()
	hills.name = "Hills"
	hills.mesh = tool.commit()
	hills.material_override = paint
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)
	_hold(hills.mesh)


func _build_lava() -> void:
	pass
