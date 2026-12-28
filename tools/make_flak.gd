extends SceneTree
## Builds karts/bodies/flak.tscn, the anti-air gun.
## Run: godot --headless --path . -s tools/make_flak.gd

## The ground, from the middle of the thing.
const LOW := -1.0
const GREEN := Color(0.33, 0.38, 0.27)
const DARK := Color(0.16, 0.17, 0.18)
const STEEL := Color(0.4, 0.42, 0.44)

var _gun := Node3D.new()
var _paints := {}


func _initialize() -> void:
	_gun.name = "Flak"
	_tube("Base", 1.25, 1.35, 0.3, Vector3(0, LOW + 0.1, 0), GREEN, true)
	for i in 4:
		var turn := Basis(Vector3.UP, PI / 4.0 + i * PI / 2.0)
		_box("Foot%d" % i, Vector3(0.42, 0.16, 1.0), Transform3D(turn, turn * Vector3(0, LOW + 0.07, 1.55)), DARK)
	_tube("Post", 0.26, 0.42, 0.75, Vector3(0, LOW + 0.6, 0), STEEL, true)
	var steering := _group("Steering", _gun, Vector3.ZERO)
	steering.visible = false
	var turret := _group("Turret", _gun, Vector3(0, -0.1, 0))
	_tube("Ring", 0.5, 0.5, 0.16, Vector3(0, 0.06, 0), DARK, false, turret)
	_box("Arm", Vector3(0.34, 0.14, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.62)), GREEN, turret)
	_box("Seat", Vector3(0.6, 0.12, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.95)), Color(0.45, 0.33, 0.2), turret)
	_box("SeatBack", Vector3(0.6, 0.5, 0.1), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.4, 1.22)), Color(0.45, 0.33, 0.2), turret)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		_box("Cheek" + name, Vector3(0.1, 0.86, 0.36), Transform3D(Basis.IDENTITY, Vector3(side * 0.46, 0.44, -0.05)), GREEN, turret)
		_box("Plate" + name, Vector3(0.62, 0.95, 0.06), Transform3D(Basis(Vector3.UP, side * 0.25), Vector3(side * 0.8, 0.72, -0.32)), GREEN, turret)
	var barrel := _group("Barrel", turret, Vector3(0, 0.72, -0.05))
	_lying("Axle", 0.09, 0.86, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), STEEL, barrel)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		var x := side * 0.26
		_box("Block" + name, Vector3(0.2, 0.24, 0.6), Transform3D(Basis.IDENTITY, Vector3(x, 0, -0.12)), DARK, barrel)
		_lying("Tube" + name, 0.05, 1.5, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0, -1.1)), STEEL, barrel)
		_lying("Tip" + name, 0.085, 0.24, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0, -1.9)), DARK, barrel)
		_box("Drum" + name, Vector3(0.16, 0.3, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 0.25, -0.2)), GREEN, barrel)
	# The two cranks that turn it.
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		_box("Bracket" + name, Vector3(0.05, 0.07, 0.42), Transform3D(Basis.IDENTITY, Vector3(side * 0.43, 0.56, 0.3)), GREEN, turret)
		_lying("Crank" + name, 0.03, 0.26, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * 0.31, 0.56, 0.5)), DARK, turret)
		var grip := Marker3D.new()
		grip.name = "Grip" + name
		grip.position = Vector3(side * 0.24, 0.56, 0.5)
		turret.add_child(grip)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0, -2.05)
	barrel.add_child(muzzle)
	for side: float in [-1.0, 1.0]:
		var end := Marker3D.new()
		end.name = "MuzzleL" if side < 0.0 else "MuzzleR"
		end.position = Vector3(side * 0.26, 0, -2.05)
		barrel.add_child(end)
	for child in _gun.find_children("*", "", true, false):
		child.owner = _gun
	var scene := PackedScene.new()
	scene.pack(_gun)
	print(ResourceSaver.save(scene, "res://karts/bodies/flak.tscn"))
	quit()


func _group(name: String, parent: Node3D, at: Vector3) -> Node3D:
	var made := Node3D.new()
	made.name = name
	made.position = at
	parent.add_child(made)
	return made


func _mesh(name: String, mesh: PrimitiveMesh, place: Transform3D, color: Color, parent: Node3D) -> void:
	if color not in _paints:
		_paints[color] = StandardMaterial3D.new()
		_paints[color].albedo_color = color
		_paints[color].roughness = 0.7
	mesh.material = _paints[color]
	var shown := MeshInstance3D.new()
	shown.name = name
	shown.mesh = mesh
	shown.transform = place
	parent.add_child(shown)


func _box(name: String, size: Vector3, place: Transform3D, color: Color, parent: Node3D = _gun) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(name, mesh, place, color, parent)


func _lying(name: String, radius: float, length: float, place: Transform3D, color: Color, parent: Node3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	mesh.rings = 0
	_mesh(name, mesh, place, color, parent)


func _tube(name: String, top: float, bottom: float, tall: float, at: Vector3, color: Color, is_solid := false, parent: Node3D = _gun) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = 16
	mesh.rings = 0
	_mesh(name, mesh, Transform3D(Basis.IDENTITY, at), color, parent)
	if is_solid:
		var holder := CollisionShape3D.new()
		holder.name = "Solid" + name
		holder.shape = CylinderShape3D.new()
		holder.shape.radius = bottom
		holder.shape.height = tall
		holder.position = at
		_gun.add_child(holder)
