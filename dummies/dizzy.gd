class_name Dizzy
extends Node3D
## Stars that circle over the head of anyone who has been knocked down.

const STARS := 5
const APPEAR_AFTER := 0.5

static var _paints: Array[StandardMaterial3D] = []

var _limp_for := 0.0
var _turn := randf() * TAU

@onready var _dummy: Dummy = get_parent()


func _ready() -> void:
	hide()


## Paint is shared, so nothing new has to be prepared when someone falls over.
static func new_stars() -> Array[MeshInstance3D]:
	if _paints.is_empty():
		for color: Color in [Color(1.0, 0.85, 0.15), Color(1.0, 0.98, 0.8)]:
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
			paint.albedo_color = color
			_paints.append(paint)
	var stars: Array[MeshInstance3D] = []
	for i in STARS:
		var star := MeshInstance3D.new()
		star.mesh = StarMesh.small()
		star.material_override = _paints[i % 2]
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.visibility_range_end = 45.0
		stars.append(star)
	return stars


func _process(delta: float) -> void:
	var is_dizzy := _dummy.state in [Dummy.State.LIMP, Dummy.State.GETTING_UP] and not _dummy.limp_held and not _dummy.is_in_pieces
	_limp_for = _limp_for + delta if is_dizzy else 0.0
	visible = _limp_for > APPEAR_AFTER
	if not visible:
		return
	if get_child_count() == 0:
		for star in new_stars():
			add_child(star)
	_turn += delta * 5.0
	var head: Node3D = _dummy.get_node("Parts/Head")
	global_transform = Transform3D(Basis.IDENTITY, head.get_global_transform_interpolated().origin + Vector3.UP * 0.42)
	for i in STARS:
		var angle := _turn + i * TAU / STARS
		var star: Node3D = get_child(i)
		star.position = Vector3(cos(angle) * 0.36, sin(angle * 2.0) * 0.05, sin(angle) * 0.36)
		star.rotation.y = _turn * 1.7 + i
