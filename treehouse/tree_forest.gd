class_name TreeForest
extends Node3D
## The forest far below, and the hills behind it.

const SPACING := 25.0
const REACH := 430.0
const SLICES := 10
const FLOOR := -16.0
const HILLS_AT := 445.0
const HILL_STEPS := 90

@export var material: Material
@export var hills: Material


func _ready() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 11
	var parts: Array[Array] = []
	for i in SLICES:
		parts.append([] as Array[Transform3D])
	var rows := ceili(REACH / SPACING)
	for i in range(-rows, rows + 1):
		for j in range(-rows, rows + 1):
			var at := Vector3((i + 0.5 * (j % 2)) * SPACING + luck.randf_range(-6, 6), luck.randf_range(-9.0, 3.0), j * SPACING + luck.randf_range(-6, 6))
			if at.length() > REACH or at.length() < 62.0:
				continue
			var size := luck.randf_range(15.0, 21.0)
			var turn := Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3(size, size * luck.randf_range(0.6, 0.95), size))
			parts[int(fposmod(atan2(at.z, at.x) / TAU, 1.0) * SLICES) % SLICES].append(Transform3D(turn, at))
	var top := _treetop()
	for part: Array[Transform3D] in parts:
		var made := TreeRoad.many_of(part, top, material)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
	_add_hills()


## A lumpy dome, one metre in radius.
func _treetop() -> ArrayMesh:
	const AROUND := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector2] = [Vector2(0.75, -0.7), Vector2(1.05, -0.2), Vector2(0.92, 0.35), Vector2(0.5, 0.78), Vector2(0.0, 0.95)]
	for i in rings.size():
		for j in AROUND + 1:
			var angle := TAU * j / AROUND
			var lump := 1.0 + 0.16 * sin(angle * 5.0 + i * 1.9) + 0.08 * cos(angle * 3.0 - i)
			tool.add_vertex(Vector3(cos(angle) * rings[i].x * lump, rings[i].y, sin(angle) * rings[i].x * lump))
	for i in rings.size() - 1:
		for j in AROUND:
			var a := i * (AROUND + 1) + j
			for corner: int in [a, a + 1, a + AROUND + 1, a + 1, a + AROUND + 2, a + AROUND + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


func _add_hills() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in HILL_STEPS + 1:
		var angle := TAU * i / HILL_STEPS
		var way := Vector3(cos(angle), 0.0, sin(angle)) * HILLS_AT
		var high := 28.0 + 22.0 * sin(angle * 3.0 + 1.0) + 14.0 * sin(angle * 7.0) + 7.0 * sin(angle * 17.0 + 2.0) + 3.0 * sin(angle * 45.0)
		tool.add_vertex(way + Vector3.UP * (FLOOR - 40.0))
		tool.add_vertex(way + Vector3.UP * maxf(high, 4.0))
	for i in HILL_STEPS:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(i * 2 + corner)
	var ring := MeshInstance3D.new()
	ring.mesh = tool.commit()
	ring.material_override = hills
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * HILLS_AT * 2.0
	ground.mesh = plane
	ground.material_override = material
	ground.position.y = FLOOR
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
