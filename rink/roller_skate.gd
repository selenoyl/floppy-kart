class_name RollerSkate
## Four wheels at the sides of a dummy's foot.

const COLORS: Array[Color] = [Color(1.0, 0.25, 0.62), Color(0.1, 0.75, 0.95), Color(1.0, 0.75, 0.15), Color(0.5, 0.3, 0.95)]
const WHEEL := 0.055

static var _wheel: CylinderMesh
static var _paints := {}


## For this foot, but to go on the shin: shoes hide the foot.
static func wheels(foot: MeshInstance3D, which: int) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	if _wheel == null:
		_wheel = CylinderMesh.new()
		_wheel.top_radius = WHEEL
		_wheel.bottom_radius = WHEEL
		_wheel.height = 0.05
		_wheel.radial_segments = 10
		_wheel.rings = 0
	if which not in _paints:
		_paints[which] = StandardMaterial3D.new()
		_paints[which].albedo_color = COLORS[which]
	var box := foot.mesh.get_aabb()
	for x: float in [-1.0, 1.0]:
		for z: float in [0.22, 0.78]:
			var wheel := MeshInstance3D.new()
			wheel.mesh = _wheel
			wheel.material_override = _paints[which]
			wheel.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x * (box.size.x / 2.0 + 0.035), box.position.y + WHEEL, box.position.z + box.size.z * z))
			wheel.transform = foot.transform * wheel.transform
			made.append(wheel)
	return made
