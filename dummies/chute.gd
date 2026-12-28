class_name Chute
extends Node3D
## The parachute over a dummy that is a long way up. It shows for as long as the
## dummy hangs from it.

const SIDES := 12
const RADIUS := 2.1
const HEIGHT := 1.25
## From the shoulders to the rim.
const LINES := 2.9
const SHOULDERS := 0.42
const OPEN_SECONDS := 0.45

static var _white: ArrayMesh
static var _dyed: ArrayMesh
static var _ropes: ArrayMesh

var _dummy: Dummy
var _open := 0.0
var _paint := StandardMaterial3D.new()


func _init(dummy: Dummy) -> void:
	_dummy = dummy
	name = "Chute"


func _ready() -> void:
	top_level = true
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _white == null:
		_white = _canopy(0)
		_dyed = _canopy(1)
		_ropes = _lines()
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.95, 0.94, 0.88)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.2, 0.2)
	for part: Array in [[_white, plain], [_dyed, _paint], [_ropes, dark]]:
		var shown := MeshInstance3D.new()
		shown.mesh = part[0]
		shown.material_override = part[1]
		part[1].cull_mode = BaseMaterial3D.CULL_DISABLED
		part[1].roughness = 0.9
		add_child(shown)


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if _dummy.is_under_chute else 0.0, delta / (OPEN_SECONDS if _dummy.is_under_chute else 0.2))
	visible = _open > 0.0
	if not visible:
		return
	_paint.albedo_color = _dummy.skin_color()
	var wide := lerpf(0.15, 1.0, 1.0 - pow(1.0 - _open, 3.0))
	var sway := Vector3(sin(Time.get_ticks_msec() * 0.0017) * 0.07, 0.0, cos(Time.get_ticks_msec() * 0.0013) * 0.07)
	var at := _dummy.torso.get_global_transform_interpolated().origin + Vector3.UP * SHOULDERS
	global_transform = Transform3D(Basis.from_euler(sway) * Basis.from_scale(Vector3(wide, _open, wide)), at)


## Every other panel of the dome.
func _canopy(which: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(side: int, row: int) -> Vector3:
		var up := PI / 2.0 * row / 4.0
		var wide := cos(up) * RADIUS * (1.0 if side % 2 == 0 else 0.965)
		return Vector3(sin(TAU * side / SIDES) * wide, LINES + sin(up) * HEIGHT, cos(TAU * side / SIDES) * wide)
	for side in range(which, SIDES, 2):
		for row in 4:
			var a: Vector3 = point.call(side, row)
			var b: Vector3 = point.call(side + 1, row)
			var c: Vector3 = point.call(side, row + 1)
			var d: Vector3 = point.call(side + 1, row + 1)
			for corner: Vector3 in [a, d, b, a, c, d]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _lines() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in range(0, SIDES, 2):
		var angle := TAU * side / SIDES
		var rim := Vector3(sin(angle) * RADIUS, LINES + 0.02, cos(angle) * RADIUS)
		var foot := Vector3(0.24 if rim.x > 0.0 else -0.24, 0.0, 0.0)
		var across := rim.cross(Vector3.UP).normalized() * 0.014
		var ahead := across.cross(rim).normalized() * 0.014
		for wide: Vector3 in [across, ahead]:
			for corner: Vector3 in [foot - wide, foot + wide, rim + wide, foot - wide, rim + wide, rim - wide]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
