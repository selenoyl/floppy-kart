class_name TeamFlag
extends Node3D
## One team's flag, wherever it is: on its stand, on somebody's back or lying
## about. Waves all the time.

const POLE := 2.7
const CLOTH := Vector2(1.5, 0.95)
const PIECES := 10
## Where it goes on the body of whoever has it.
const BACK := Vector3(0.0, -0.15, 0.24)

var battle: IslandBattle
var team := 0

var _cloth := MeshInstance3D.new()


func _init(new_battle: IslandBattle, new_team: int) -> void:
	battle = new_battle
	team = new_team
	name = "Flag%d" % team
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	var stick := CylinderMesh.new()
	stick.top_radius = 0.03
	stick.bottom_radius = 0.04
	stick.height = POLE
	stick.radial_segments = 8
	stick.rings = 0
	pole.mesh = stick
	pole.position.y = POLE / 2.0
	pole.material_override = StandardMaterial3D.new()
	pole.material_override.albedo_color = Color(0.9, 0.88, 0.82)
	add_child(pole)
	var knob := MeshInstance3D.new()
	knob.name = "Knob"
	var ball := SphereMesh.new()
	ball.radius = 0.075
	ball.height = 0.15
	ball.radial_segments = 10
	ball.rings = 5
	knob.mesh = ball
	knob.position.y = POLE + 0.03
	knob.material_override = StandardMaterial3D.new()
	knob.material_override.albedo_color = Color(1.0, 0.78, 0.2)
	knob.material_override.metallic = 0.4
	knob.material_override.roughness = 0.35
	add_child(knob)
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = CLOTH
	sheet.subdivide_width = PIECES
	sheet.subdivide_depth = 1
	_cloth.name = "Cloth"
	_cloth.mesh = sheet
	_cloth.position = Vector3(CLOTH.x / 2.0, POLE - CLOTH.y / 2.0 - 0.05, 0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/flag.gdshader")
	paint.set_shader_parameter("color", SoccerMatch.COLORS[team])
	paint.set_shader_parameter("size", CLOTH)
	_cloth.material_override = paint
	add_child(_cloth)


func _process(_delta: float) -> void:
	var flag := battle.game.flags[team]
	var carrier := flag.carrier.dummy if flag.place == FlagMatch.Place.CARRIED and flag.carrier else null
	if carrier == null or not is_instance_valid(carrier):
		var tilt := 0.0 if flag.place == FlagMatch.Place.HOME else 0.28
		global_transform = Transform3D(Basis(Vector3.BACK, tilt), flag.at)
		return
	var body := carrier.torso.get_global_transform_interpolated().orthonormalized()
	var place := body * Transform3D(Basis(Vector3.RIGHT, 0.12), BACK)
	# Trails behind them.
	place.basis = place.basis * Basis(Vector3.UP, -PI / 2.0)
	global_transform = place
