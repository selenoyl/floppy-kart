extends Node3D
## Stars that circle over the head of anyone who has been knocked down.

const STARS := 5
const APPEAR_AFTER := 0.5

var _limp_for := 0.0
var _turn := randf() * TAU

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	hide()


func _add_stars() -> void:
	for i in STARS:
		var star := MeshInstance3D.new()
		star.mesh = StarMesh.small()
		star.material_override = StandardMaterial3D.new()
		star.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		star.material_override.albedo_color = Color(1.0, 0.85, 0.15) if i % 2 == 0 else Color(1.0, 0.98, 0.8)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.visibility_range_end = 45.0
		add_child(star)


func _process(delta: float) -> void:
	var is_dizzy := _dummy.state in [Dummy.State.LIMP, Dummy.State.GETTING_UP] and not _dummy.limp_held and not _dummy.is_in_pieces
	_limp_for = _limp_for + delta if is_dizzy else 0.0
	visible = _limp_for > APPEAR_AFTER
	if not visible:
		return
	if get_child_count() == 0:
		_add_stars()
	_turn += delta * 5.0
	var head: Node3D = _dummy.get_node("Parts/Head")
	global_transform = Transform3D(Basis.IDENTITY, head.get_global_transform_interpolated().origin + Vector3.UP * 0.42)
	for i in STARS:
		var angle := _turn + i * TAU / STARS
		var star: Node3D = get_child(i)
		star.position = Vector3(cos(angle) * 0.36, sin(angle * 2.0) * 0.05, sin(angle) * 0.36)
		star.rotation.y = _turn * 1.7 + i
