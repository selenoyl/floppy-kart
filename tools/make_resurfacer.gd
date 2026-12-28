extends SceneTree
## Builds karts/bodies/resurfacer.tscn, the big slow thing that smooths the ice
## at the roller rink. Run: godot --headless --path . -s tools/make_resurfacer.gd

const BODY := Color(0.93, 0.95, 0.98)
const TRIM := Color(1.0, 0.2, 0.58)
const DEEP := Color(0.12, 0.6, 0.78)
const DARK := Color(0.12, 0.12, 0.16)
const STEEL := Color(0.5, 0.52, 0.58)

var _gun := Node3D.new()
var _paints := {}


func _initialize() -> void:
	_gun.name = "Resurfacer"
	var flat := Basis.IDENTITY
	_box("Frame", Vector3(1.5, 0.2, 3.5), Transform3D(flat, Vector3(0, 0.0, 0)), DARK)
	# The bin for the snow, sloped at the front.
	_show("Bin", _side_slab([Vector2(-1.85, 0.1), Vector2(-0.35, 0.1), Vector2(-0.35, 1.02), Vector2(-1.45, 1.02), Vector2(-1.95, 0.62)], 1.7), _paint(BODY))
	_show("BinStripe", _side_slab([Vector2(-1.86, 0.34), Vector2(-0.4, 0.34), Vector2(-0.4, 0.5), Vector2(-1.9, 0.5)], 1.73), _paint(TRIM))
	_box("BinLid", Vector3(1.5, 0.05, 0.95), Transform3D(flat, Vector3(0, 1.04, -0.9)), STEEL)
	_box("Seat", Vector3(0.62, 0.12, 0.55), Transform3D(flat, Vector3(0, 0.3, 0.36)), TRIM)
	_box("SeatFoot", Vector3(0.5, 0.2, 0.45), Transform3D(flat, Vector3(0, 0.18, 0.36)), DARK)
	_box("SeatBack", Vector3(0.62, 0.6, 0.12), Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 0.56, 0.7)), TRIM)
	_box("Tank", Vector3(1.66, 0.62, 0.95), Transform3D(flat, Vector3(0, 0.4, 1.28)), BODY)
	_box("TankStripe", Vector3(1.69, 0.16, 0.98), Transform3D(flat, Vector3(0, 0.42, 1.28)), TRIM)
	_tube("Cap", 0.13, 0.13, 0.08, Transform3D(flat, Vector3(0.5, 0.74, 1.3)), DARK)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		_box("Side" + name, Vector3(0.12, 0.26, 1.2), Transform3D(flat, Vector3(side * 0.79, 0.2, 0.24)), DEEP)
		_tube("Lamp" + name, 0.12, 0.12, 0.08, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.6, 0.4, -1.93)), Color(1.0, 0.95, 0.7))
		_tube("Post" + name, 0.03, 0.03, 0.5, Transform3D(flat, Vector3(side * 0.7, 0.95, 1.6)), STEEL)
		_tube("Light" + name, 0.09, 0.11, 0.14, Transform3D(flat, Vector3(side * 0.7, 1.26, 1.6)), Color(1.0, 0.55, 0.1))
		_box("Arm" + name, Vector3(0.09, 0.09, 0.62), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(side * 0.6, 0.02, 1.86)), STEEL)
	# What lies on the ice behind it.
	_box("Blade", Vector3(1.9, 0.34, 0.5), Transform3D(flat, Vector3(0, -0.12, 2.2)), DEEP)
	_box("Towel", Vector3(1.8, 0.05, 0.4), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.3, 2.55)), Color(0.85, 0.85, 0.8))
	_box("Bumper", Vector3(1.75, 0.18, 0.14), Transform3D(flat, Vector3(0, 0.06, -1.92)), DARK)
	var text := Label3D.new()
	text.name = "Boast"
	text.text = "SLOW IS SMOOTH"
	text.font = load("res://menu/fonts/lilita_one.woff2")
	text.font_size = 48
	text.pixel_size = 0.0036
	text.outline_size = 0
	text.modulate = Color(0.12, 0.12, 0.2)
	text.double_sided = false
	text.position = Vector3(0, 0.57, 1.762)
	_gun.add_child(text)
	_solid("Frame", Vector3(1.6, 0.2, 3.6), Vector3(0, 0, 0))
	_solid("Bin", Vector3(1.7, 0.92, 1.5), Vector3(0, 0.56, -1.1))
	_solid("Tank", Vector3(1.66, 0.62, 0.95), Vector3(0, 0.4, 1.28))
	_solid("Blade", Vector3(1.9, 0.3, 0.5), Vector3(0, -0.1, 2.2))
	_solid("SeatBack", Vector3(0.62, 0.6, 0.12), Vector3(0, 0.56, 0.7))
	var wheel := _group("Steering", _gun, Vector3(0, 0.76, -0.14))
	wheel.basis = Basis(Vector3.RIGHT, 0.6)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.15
	rim.outer_radius = 0.19
	rim.rings = 20
	rim.ring_segments = 6
	_show("Rim", rim, _paint(DARK), Transform3D.IDENTITY, wheel)
	_box("Spoke", Vector3(0.33, 0.02, 0.05), Transform3D(flat, Vector3.ZERO), STEEL, wheel)
	_tube("Hub", 0.05, 0.05, 0.05, Transform3D(flat, Vector3.ZERO), STEEL, wheel)
	_tube("Column", 0.03, 0.03, 0.36, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0, 0.62, -0.24)), DARK)
	for node in _gun.find_children("*", "", true, false):
		node.owner = _gun
	var scene := PackedScene.new()
	scene.pack(_gun)
	print(ResourceSaver.save(scene, "res://karts/bodies/resurfacer.tscn"))
	quit()


## An outline seen from the side, as z and y, this wide. No dents in it.
func _side_slab(outline: Array, wide: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var middle := Vector3.ZERO
	for at: Vector2 in outline:
		middle += Vector3(0, at.y, at.x) / outline.size()
	var faces := []
	for side: float in [-1.0, 1.0]:
		var place := func(at: Vector2) -> Vector3: return Vector3(side * wide / 2.0, at.y, at.x)
		for i in range(1, outline.size() - 1):
			faces.append([place.call(outline[0]), place.call(outline[i]), place.call(outline[i + 1])])
	for i in outline.size():
		var one: Vector2 = outline[i]
		var two: Vector2 = outline[(i + 1) % outline.size()]
		var a := Vector3(wide / 2.0, one.y, one.x)
		var b := Vector3(wide / 2.0, two.y, two.x)
		var aside := Vector3.LEFT * wide
		faces.append_array([[a, b, b + aside], [a, b + aside, a + aside]])
	for face: Array in faces:
		# Clockwise seen from outside.
		if (face[2] - face[0]).cross(face[1] - face[0]).dot(face[0] - middle) < 0.0:
			face.reverse()
		for corner: Vector3 in face:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _group(name: String, parent: Node3D, at: Vector3) -> Node3D:
	var made := Node3D.new()
	made.name = name
	made.position = at
	parent.add_child(made)
	return made


func _paint(color: Color) -> StandardMaterial3D:
	if color not in _paints:
		_paints[color] = StandardMaterial3D.new()
		_paints[color].albedo_color = color
		_paints[color].roughness = 0.65
	return _paints[color]


func _show(name: String, mesh: Mesh, paint: Material, place := Transform3D.IDENTITY, parent: Node3D = _gun) -> void:
	mesh.surface_set_material(0, paint)
	var shown := MeshInstance3D.new()
	shown.name = name
	shown.mesh = mesh
	shown.transform = place
	parent.add_child(shown)


func _box(name: String, size: Vector3, place: Transform3D, color: Color, parent: Node3D = _gun) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_show(name, mesh, _paint(color), place, parent)


func _tube(name: String, top: float, bottom: float, tall: float, place: Transform3D, color: Color, parent: Node3D = _gun) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = 14
	mesh.rings = 0
	_show(name, mesh, _paint(color), place, parent)


func _solid(name: String, size: Vector3, at: Vector3) -> void:
	var holder := CollisionShape3D.new()
	holder.name = "Solid" + name
	holder.shape = BoxShape3D.new()
	holder.shape.size = size
	holder.position = at
	_gun.add_child(holder)
