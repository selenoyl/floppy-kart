class_name TalkingHead
## A dummy's head while it talks: it stretches, and the mouth opens.

const NODE := "Talk"
const STRETCH := 0.24
const MOUTH_AT := Vector3(0.0, -0.078, -0.172)
const MOUTH_WIDE := 0.105
const MOUTH_OPENS := 0.12
const MOUTH_DEEP := 0.085

static var _mouth: SphereMesh


static func new_mouth() -> MeshInstance3D:
	if _mouth == null:
		_mouth = SphereMesh.new()
		_mouth.radial_segments = 16
		_mouth.rings = 8
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(0.03, 0.02, 0.025)
		_mouth.material = paint
	var mouth := MeshInstance3D.new()
	mouth.name = NODE
	mouth.mesh = _mouth
	mouth.position = MOUTH_AT
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mouth


## The neck stays where it is, and big heads stay big.
static func move(dummy: Dummy, loudness: float) -> void:
	var skin: Node3D = dummy.get_node_or_null("Parts/Head/" + DummySkin.NODE)
	if skin == null:
		return
	var size := skin.scale.x
	var scale := Vector3(size, size * (1.0 + STRETCH * loudness), size)
	var neck := dummy.neck()
	skin.transform = Transform3D(Basis.from_scale(scale), neck - neck * scale)
	var mouth: Node3D = skin.get_node_or_null(NODE)
	if mouth == null:
		if loudness <= 0.05:
			return
		mouth = new_mouth()
		skin.add_child(mouth)
	mouth.visible = loudness > 0.05
	if mouth.visible:
		mouth.scale = Vector3(MOUTH_WIDE, 0.02 + MOUTH_OPENS * loudness, MOUTH_DEEP)
