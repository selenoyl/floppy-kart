class_name TeamFlag
extends Node3D
## One of the flags on the island. The enemy's comes down until it is white, and
## then the other team's goes up. Waves all the time.

const POLE := 7.0
const CLOTH := Vector2(2.5, 1.55)
const PIECES := 10
## Of the top edge of the cloth, all the way down.
const LOWEST := 2.3
const WHITE := Color(0.96, 0.96, 0.94)
## From here on it has all of its color.
const FULL_COLOR := 0.45

var post: FlagMatch.Post

var _cloth := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _shown := INF


func _init(new_post: FlagMatch.Post) -> void:
	post = new_post
	name = "Flag%d" % post.which
	position = post.at
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	var stick := CylinderMesh.new()
	stick.top_radius = 0.05
	stick.bottom_radius = 0.08
	stick.height = POLE
	stick.radial_segments = 10
	stick.rings = 0
	pole.mesh = stick
	pole.position.y = POLE / 2.0
	pole.material_override = StandardMaterial3D.new()
	pole.material_override.albedo_color = Color(0.9, 0.88, 0.82)
	add_child(pole)
	var knob := MeshInstance3D.new()
	knob.name = "Knob"
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 12
	ball.rings = 6
	knob.mesh = ball
	knob.position.y = POLE + 0.06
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
	_paint.shader = preload("res://island/flag.gdshader")
	_paint.set_shader_parameter("size", CLOTH)
	_cloth.material_override = _paint
	add_child(_cloth)


## On top of it, for whoever wants to point there.
static func color_of(raised: float) -> Color:
	var team := FlagMatch.ATTACKERS if raised < 0.0 else FlagMatch.DEFENDERS
	return WHITE.lerp(SoccerMatch.COLORS[team], clampf(absf(raised) / FULL_COLOR, 0.0, 1.0))


func _process(delta: float) -> void:
	# Smoothly in between two updates from the host.
	var now := post.raised if absf(_shown - post.raised) > 1.0 else move_toward(_shown, post.raised, delta * 0.6)
	if now == _shown:
		return
	_shown = now
	_cloth.position = Vector3(CLOTH.x / 2.0 + 0.05, lerpf(LOWEST, POLE - 0.1, absf(_shown)) - CLOTH.y / 2.0, 0)
	_paint.set_shader_parameter("color", color_of(_shown))
