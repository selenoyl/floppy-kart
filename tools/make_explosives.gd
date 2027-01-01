extends SceneTree
## Builds items/grenade.tscn, items/dynamite.tscn and items/mine.tscn.
## Run: godot --headless --path . -s tools/make_explosives.gd

var _thing: Node3D
var _paints := {}


func _initialize() -> void:
	_start("Grenade")
	var green := Color(0.3, 0.38, 0.18)
	_ball("Body", 0.088, 0.19, Transform3D(Basis.IDENTITY, Vector3.ZERO), green)
	# Its ridges.
	for i in 3:
		_tube("Ring%d" % i, [0.082, 0.094, 0.082][i], 0.022, Transform3D(Basis.IDENTITY, Vector3(0, (i - 1) * 0.05, 0)), green.darkened(0.25))
	_tube("Neck", 0.036, 0.06, Transform3D(Basis.IDENTITY, Vector3(0, 0.112, 0)), Color(0.4, 0.4, 0.38))
	_box("Lever", Vector3(0.03, 0.012, 0.085), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.142, 0.028)), Color(0.4, 0.4, 0.38))
	_box("LeverDown", Vector3(0.03, 0.12, 0.012), Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.078, 0.082)), Color(0.4, 0.4, 0.38))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.022
	ring.outer_radius = 0.032
	ring.rings = 12
	ring.ring_segments = 5
	_mesh("Pin", ring, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.05, 0.118, 0)), Color(0.85, 0.75, 0.3))
	_finish("grenade")
	_start("Dynamite")
	var red := Color(0.78, 0.16, 0.12)
	for i in 3:
		var at := Vector3([-0.05, 0.05, 0.0][i], [-0.03, -0.03, 0.055][i], 0)
		_tube("Stick%d" % i, 0.05, 0.4, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), red)
		_tube("End%d" % i, 0.044, 0.412, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), Color(0.9, 0.82, 0.66))
	for z: float in [-0.12, 0.12]:
		_box("Strap%s" % ("A" if z < 0.0 else "B"), Vector3(0.212, 0.035, 0.04), Transform3D(Basis.IDENTITY, Vector3(0, -0.068, z)), Color(0.14, 0.14, 0.15))
		_box("Over%s" % ("A" if z < 0.0 else "B"), Vector3(0.1, 0.03, 0.04), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, z)), Color(0.14, 0.14, 0.15))
		for side: float in [-1.0, 1.0]:
			_box("Side%s%d" % ["A" if z < 0.0 else "B", int(side)], Vector3(0.018, 0.17, 0.04), Transform3D(Basis(Vector3.BACK, side * 0.42), Vector3(side * 0.082, 0.024, z)), Color(0.14, 0.14, 0.15))
	_box("Clock", Vector3(0.11, 0.05, 0.12), Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0)), Color(0.2, 0.21, 0.23))
	_ball("Lamp", 0.018, 0.036, Transform3D(Basis.IDENTITY, Vector3(0.028, 0.155, -0.03)), Color(1.0, 0.25, 0.15))
	_tube("Aerial", 0.007, 0.16, Transform3D(Basis.IDENTITY, Vector3(-0.036, 0.22, 0.04)), Color(0.75, 0.76, 0.78))
	_finish("dynamite")
	_start("Mine")
	var olive := Color(0.27, 0.32, 0.19)
	_tube("Body", 0.165, 0.062, Transform3D(Basis.IDENTITY, Vector3.ZERO), olive)
	_tube("Rim", 0.176, 0.022, Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0)), olive.darkened(0.25))
	_tube("Plate", 0.11, 0.022, Transform3D(Basis.IDENTITY, Vector3(0, 0.041, 0)), olive.lightened(0.08))
	_tube("Fuse", 0.045, 0.024, Transform3D(Basis.IDENTITY, Vector3(0, 0.062, 0)), olive.darkened(0.35))
	for i in 3:
		_tube("Prong%d" % i, 0.006, 0.05, Transform3D(Basis.IDENTITY, Vector3(cos(TAU * i / 3.0) * 0.025, 0.096, sin(TAU * i / 3.0) * 0.025)), Color(0.7, 0.7, 0.68))
	# What it is carried by.
	for side: float in [-1.0, 1.0]:
		_box("Post%d" % int(side), Vector3(0.02, 0.02, 0.05), Transform3D(Basis.IDENTITY, Vector3(side * 0.05, 0.0, 0.185)), Color(0.5, 0.5, 0.48))
	_box("Handle", Vector3(0.12, 0.022, 0.022), Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.218)), Color(0.5, 0.5, 0.48))
	_finish("mine")
	quit()


func _start(name: String) -> void:
	_thing = Node3D.new()
	_thing.name = name


func _finish(file: String) -> void:
	for child in _thing.get_children():
		child.owner = _thing
	var scene := PackedScene.new()
	scene.pack(_thing)
	print(file, " ", ResourceSaver.save(scene, "res://items/%s.tscn" % file))


func _mesh(name: String, mesh: Mesh, place: Transform3D, color: Color) -> void:
	if color not in _paints:
		_paints[color] = StandardMaterial3D.new()
		_paints[color].albedo_color = color
		_paints[color].roughness = 0.6
	var shown := MeshInstance3D.new()
	shown.name = name
	mesh.surface_set_material(0, _paints[color])
	shown.mesh = mesh
	shown.transform = place
	_thing.add_child(shown)


func _box(name: String, size: Vector3, place: Transform3D, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(name, mesh, place, color)


func _ball(name: String, radius: float, height: float, place: Transform3D, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mesh.rings = 7
	_mesh(name, mesh, place, color)


func _tube(name: String, radius: float, length: float, place: Transform3D, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 0
	_mesh(name, mesh, place, color)
