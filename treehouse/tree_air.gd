class_name TreeAir
extends MultiMeshInstance3D
## Fireflies, and leaves that come down now and then. More of them when the tree
## shakes.

const FLIES := 70
const LEAVES := 150

var _clock := 0.0
var _storm := 0.0

@onready var _level: TreehouseTrack = owner


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, -0.2), Vector2(-0.09, 0), Vector2(0, 0.2), Vector2(0, -0.2), Vector2(0, 0.2), Vector2(0.09, 0)]:
		tool.add_vertex(Vector3(corner.x, 0.0, corner.y))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = tool.commit()
	multimesh.instance_count = FLIES + LEAVES
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(randf(), randf(), randf(), 1.0 if i < FLIES else 0.0))
	custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 500, 800))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_storm = clampf((_level.sway - 1.0) / 1.2, 0.0, 1.0)
	_clock += delta * (1.0 + _storm * 3.5)
	material_override.set_shader_parameter("clock", _clock)
	material_override.set_shader_parameter("storm", _storm)
