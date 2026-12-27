class_name TeamMarks
extends Node3D
## Shows who is on which team: a flag on every kart, a ring under it and paint
## in their color. Also a
## ring on the ground below the ball, and an arrow under the player's own kart
## that points to it.

const POLE := 1.5
const RING_HEIGHT := 0.07

var arena: SoccerArena

var _marks := {}
var _paints: Array[StandardMaterial3D] = []
var _coats: Array[StandardMaterial3D] = []
var _shade := MeshInstance3D.new()
var _arrow := MeshInstance3D.new()
var _flag: ArrayMesh
var _time := 0.0


func _ready() -> void:
	for team in 2:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = SoccerMatch.COLORS[team]
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.emission_enabled = true
		paint.emission = SoccerMatch.COLORS[team]
		paint.emission_energy_multiplier = 0.45
		_paints.append(paint)
		var coat := StandardMaterial3D.new()
		coat.albedo_color = SoccerMatch.COLORS[team]
		coat.roughness = 0.35
		_coats.append(coat)
	_flag = _flag_mesh()
	_shade.mesh = _ring(1.85, 2.1)
	_shade.material_override = _flat(Color(1, 1, 1, 0.75))
	_arrow.mesh = _arrow_mesh()
	_arrow.material_override = _flat(Color(1.0, 0.85, 0.2, 0.9))
	for thing: MeshInstance3D in [_shade, _arrow]:
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thing.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(thing)


func _flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	return paint


func _process(delta: float) -> void:
	_time += delta
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		_mark(kart)
	var ball := arena.ball
	var at := ball.get_global_transform_interpolated().origin
	_shade.visible = not ball.is_out
	_shade.global_position = Vector3(at.x, RING_HEIGHT, at.z)
	# Wider the higher the ball is.
	_shade.scale = Vector3.ONE * (1.0 + 0.06 * maxf(at.y - SoccerBall.RADIUS, 0.0))
	var kart := arena.player.kart
	_arrow.visible = not ball.is_out and not arena.is_show and arena.game.phase in [SoccerMatch.Phase.KICKOFF, SoccerMatch.Phase.PLAYING]
	var me := (kart.get_global_transform_interpolated().origin if kart else arena.player.torso.get_global_transform_interpolated().origin)
	var way := (at - me).slide(Vector3.UP)
	if way.length() < 4.5:
		_arrow.visible = false
	elif _arrow.visible:
		way = way.normalized()
		_arrow.global_transform = Transform3D(Basis.looking_at(way), Vector3(me.x, RING_HEIGHT + 0.03, me.z) + way * (2.3 + 0.12 * sin(_time * 6.0)))


## A driver's team can change, and so can who drives what.
func _mark(kart: Kart) -> void:
	var team := arena.game.team_of(kart.driver) if kart.driver else SoccerMatch.DRAW
	if kart not in _marks:
		if team < 0:
			return
		_marks[kart] = _make_mark(kart)
	var parts: Array = _marks[kart]
	for part: MeshInstance3D in parts:
		part.visible = team >= 0
	if team < 0:
		return
	kart.team_paint = _coats[team]
	parts[0].material_override = _paints[team]
	parts[2].material_override = _paints[team]
	parts[0].scale.x = 1.0 + 0.08 * sin(_time * 9.0 + kart.get_index())
	parts[0].rotation.y = 0.16 * sin(_time * 6.0 + kart.get_index() * 1.7)


## Flag, pole and ring, all fixed to the kart.
func _make_mark(kart: Kart) -> Array:
	var foot := Vector3(0.38, 0.12, 0.72) * kart.size
	var flag := MeshInstance3D.new()
	flag.mesh = _flag
	flag.position = foot + Vector3.UP * POLE
	var pole := MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	pole.mesh.top_radius = 0.018
	pole.mesh.bottom_radius = 0.024
	pole.mesh.height = POLE
	pole.mesh.radial_segments = 6
	pole.mesh.rings = 0
	pole.position = foot + Vector3.UP * POLE / 2.0
	pole.material_override = StandardMaterial3D.new()
	pole.material_override.albedo_color = Color(0.12, 0.12, 0.14)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring(1.32, 1.46)
	ring.position.y = -0.36
	for part: MeshInstance3D in [flag, pole, ring]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kart.add_child(part)
	return [flag, pole, ring]


## Hangs from the top of the pole, towards the back.
func _flag_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in [Vector3(0, 0, 0), Vector3(0, -0.21, 0.72), Vector3(0, -0.42, 0)]:
		tool.set_normal(Vector3.RIGHT)
		tool.add_vertex(point)
	return tool.commit()


func _ring(inner: float, outer: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		var one := TAU * i / 28.0
		var two := TAU * (i + 1) / 28.0
		for spot: Vector2 in [Vector2(one, inner), Vector2(one, outer), Vector2(two, outer), Vector2(one, inner), Vector2(two, outer), Vector2(two, inner)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(cos(spot.x) * spot.y, 0, sin(spot.x) * spot.y))
	return tool.commit()


func _arrow_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in [Vector3(0, 0, -0.75), Vector3(0.55, 0, 0.35), Vector3(0, 0, 0.05), Vector3(0, 0, -0.75), Vector3(0, 0, 0.05), Vector3(-0.55, 0, 0.35)]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(point)
	return tool.commit()
