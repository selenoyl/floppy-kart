class_name TreeLeaves
extends Node3D
## All the leaves, as a few hundred big clumps. Those in the same part of the map
## are drawn as one.

const CELL := 160.0
const KINDS := 2

## Four numbers for each clump: where it is and its radius.
@export var clumps: PackedFloat32Array
@export var material: Material
@export var leaves := 90
@export var has_shadow := false


func _ready() -> void:
	var meshes: Array[Mesh] = []
	for i in KINDS:
		meshes.append(TreeShapes.clump(leaves, i + 1))
	var cells := {}
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	for i in range(0, clumps.size(), 4):
		var at := Vector3(clumps[i], clumps[i + 1], clumps[i + 2])
		var size := clumps[i + 3]
		@warning_ignore("integer_division")
		var kind := i / 4 % KINDS
		var turn := Basis.from_euler(Vector3(luck.randf_range(-0.3, 0.3), luck.randf() * TAU, luck.randf_range(-0.3, 0.3)))
		var place := Transform3D(turn.scaled(Vector3(size, size * luck.randf_range(0.7, 0.95), size)), at)
		var key := [floori(at.x / CELL), floori(at.z / CELL), kind]
		(cells.get_or_add(key, [] as Array[Transform3D]) as Array[Transform3D]).append(place)
	for key: Array in cells:
		var made := TreeRoad.many_of(cells[key], meshes[key[2]], material)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if has_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
