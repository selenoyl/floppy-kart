class_name Builder
extends Node3D
## Puts up the scenery of a battle map, piece by piece. Remembers what is in the
## way, for robots to walk around.

const WOOD := Color(0.6, 0.4, 0.22)
const DARK_WOOD := Color(0.4, 0.26, 0.15)
const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const BARREL := preload("res://army/fuel_barrel.tscn")

## For tests: every piece as it was before they were welded together.
static var keeps_records := false
static var records: Array = []
## What can't be walked through: the middle, half the size, and the turn.
var blocked: Array = []
## See Dummy.ladders.
var ladders: Array = []
## Where vehicles stand, as [Transform3D, KartStats], and no KartStats for one
## of the karts people make themselves. On an island, the boats on the ship come
## first.
var parking: Array = []

var _paints := {}
var _bodies: StaticBody3D
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	name = "Shell"
	_bodies = StaticBody3D.new()
	_bodies.name = "Bodies"
	add_child(_bodies)


func _paint(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var key := [color, roughness]
	if key not in _paints:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = roughness
		_paints[key] = paint
	return _paints[key]


func _wood(color := WOOD, board := 8.0) -> ShaderMaterial:
	var key := [color, board]
	if key not in _paints:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://golf/timber.gdshader")
		paint.set_shader_parameter("wood", color)
		paint.set_shader_parameter("plank_length", board)
		_paints[key] = paint
	return _paints[key]


func _show(mesh: Mesh, place: Transform3D, paint: Material) -> MeshInstance3D:
	if keeps_records:
		records.append([mesh, place])
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.transform = place
	shown.material_override = paint
	add_child(shown)
	# So that it gets welded together with the rest. See Welder.
	shown.owner = self
	return shown


func _solid(shape: Shape3D, place: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = place
	_bodies.add_child(holder)


func _box(size: Vector3, place: Transform3D, paint: Material, is_solid := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_show(mesh, place, paint)
	if is_solid:
		var shape := BoxShape3D.new()
		shape.size = size
		_solid(shape, place)


func _tube(radius: float, length: float, place: Transform3D, paint: Material, top := -1.0, sides := 10) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = top if top >= 0.0 else radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	_show(mesh, place, paint)
	if maxf(radius, top) >= 0.07 and maxf(radius, top) < 0.8 and length > 0.5:
		# Poles and pipes. The big ones have shapes of their own.
		var shape := CylinderShape3D.new()
		shape.radius = maxf(radius, top)
		shape.height = length
		_solid(shape, place)


func _block(at: Vector3, half: Vector2, yaw := 0.0) -> void:
	blocked.append([Vector2(at.x, at.z), half, yaw])


func _place(at: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), at)


func _weapon(kind: Item.Kind, at: Vector3, seconds: float) -> void:
	var spot := WeaponSpot.new()
	spot.kind = kind
	spot.seconds = seconds
	spot.position = at
	add_child(spot)


func _barrel(at: Vector3) -> void:
	var barrel: Node3D = BARREL.instantiate()
	barrel.position = at
	add_child(barrel, true)
