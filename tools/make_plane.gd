extends SceneTree
## Builds karts/bodies/plane.tscn, the fighter on Crash Island.
## Run: godot --headless --path . -s tools/make_plane.gd

const GREEN := Color(0.36, 0.42, 0.3)
const BELLY := Color(0.62, 0.66, 0.66)
const DARK := Color(0.13, 0.14, 0.15)
const STEEL := Color(0.45, 0.47, 0.5)
const BAND := Color(0.95, 0.8, 0.2)
## The ground, from the middle of the thing.
const LOW := -0.86
## How high the legs under the wings are fixed: so that a folded wheel fits
## between the top and the bottom of the wing.
const HINGE := -0.065
const HOLE := Color(0.03, 0.03, 0.035)
## Round slices of the body, from the nose to the tail: where, how high its
## middle is, and how wide it is.
const BODY := [[-2.5, 0.28, 0.5], [-2.35, 0.28, 0.6], [-1.6, 0.28, 0.63], [-0.6, 0.27, 0.62], [0.5, 0.28, 0.56], [1.7, 0.34, 0.4], [2.9, 0.42, 0.24], [3.7, 0.48, 0.1]]
const SIDES := 16

var _gun := Node3D.new()
var _paints := {}


func _initialize() -> void:
	_gun.name = "Plane"
	_show("Body", _loft(BODY, false), _paint(GREEN))
	_show("Cowl", _loft([[-2.62, 0.28, 0.42], [-2.6, 0.28, 0.6], [-2.45, 0.28, 0.67], [-1.75, 0.28, 0.67], [-1.7, 0.28, 0.62]], true), _paint(DARK))
	# A dark hole to sit in, with a rim, and a windshield.
	_tube("Hole", 0.4, 0.4, 0.06, Transform3D(Basis.from_scale(Vector3(0.95, 1.0, 1.3)), Vector3(0, 0.86, 0.1)), DARK)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.38
	rim.outer_radius = 0.47
	rim.rings = 20
	rim.ring_segments = 6
	_show("Rim", rim, _paint(STEEL), Transform3D(Basis.from_scale(Vector3(0.95, 1.0, 1.3)), Vector3(0, 0.88, 0.1)))
	_box("Shield", Vector3(0.62, 0.34, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0, 1.05, -0.52)), Color(0.55, 0.75, 0.85))
	_box("ShieldFoot", Vector3(0.7, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.88, -0.44)), STEEL)
	_box("Headrest", Vector3(0.4, 0.36, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.9, 0.86)), GREEN)
	_show("Tail", _slab([Vector2(0.1, 2.75), Vector2(1.5, 3.05), Vector2(1.5, 3.55), Vector2(0.1, 3.65), Vector2(-0.1, 3.65), Vector2(-1.5, 3.55), Vector2(-1.5, 3.05), Vector2(-0.1, 2.75)], 0.09), _paint(GREEN), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	_show("Wings", _slab([Vector2(0.4, -1.45), Vector2(3.3, -1.15), Vector2(3.3, -0.05), Vector2(0.4, 0.35), Vector2(-0.4, 0.35), Vector2(-3.3, -0.05), Vector2(-3.3, -1.15), Vector2(-0.4, -1.45)], 0.16), _paint(GREEN), Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)))
	var team := _group("Team", _gun, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		var tip := [Vector2(3.3, -1.15), Vector2(4.15, -0.98), Vector2(4.3, -0.55), Vector2(4.15, -0.2), Vector2(3.3, -0.05)]
		if side < 0.0:
			tip.reverse()
			tip = tip.map(func(at: Vector2) -> Vector2: return Vector2(-at.x, at.y))
		_show("Tip" + name, _slab(tip, 0.16), _paint(BAND), Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), team)
	_show("Band", _loft([[1.75, 0.343, 0.41], [2.2, 0.373, 0.35]], false, 0.012), _paint(BAND), Transform3D.IDENTITY, team)
	# Stands up, so its flat side is turned.
	_show("Fin", _slab([Vector2(0.0, 2.8), Vector2(1.0, 3.2), Vector2(1.0, 3.6), Vector2(-0.1, 3.75)], 0.09), _paint(BAND), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.55, 0)), team)
	var gear := _group("Gear", _gun, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		# Each leg swings outward about its top. Its wheel ends up inside the wing,
		# and the covers on the inner side of the leg close the hole. See Kart.
		var x := side * 1.25
		var leg := _group(name, gear, Vector3(x, HINGE, -0.95))
		var axle := LOW + 0.27 - HINGE
		var lying := Basis(Vector3.BACK, PI / 2.0)
		_tube("Leg", 0.03, 0.03, 0.03 - axle + 0.03, Transform3D(Basis.IDENTITY, Vector3(side * -0.02, axle / 2.0, 0)), STEEL, leg)
		_tube("Tire", 0.27, 0.27, 0.1, Transform3D(lying, Vector3(side * 0.07, axle, 0)), DARK, leg)
		_tube("Hub", 0.12, 0.12, 0.106, Transform3D(lying, Vector3(side * 0.07, axle, 0)), STEEL, leg)
		_box("Cover", Vector3(0.022, 0.26, 0.2), Transform3D(Basis.IDENTITY, Vector3(side * -0.062, -0.13, 0)), GREEN, leg)
		_tube("Lid", 0.29, 0.29, 0.022, Transform3D(lying, Vector3(side * -0.062, axle, 0)), GREEN, leg)
		# The hole in the wing. Black, so nobody sees that it isn't one.
		_tube("Well" + name, 0.255, 0.255, 0.006, Transform3D(Basis.IDENTITY, Vector3(x - side * axle, -0.102, -0.95)), HOLE)
		_box("Slot" + name, Vector3(0.26, 0.005, 0.17), Transform3D(Basis.IDENTITY, Vector3(x + side * 0.13, -0.102, -0.95)), HOLE)
		_tube("Gun" + name, 0.045, 0.045, 0.8, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 1.9, 0.02, -1.5)), DARK)
		_tube("Bomb" + name, 0.13, 0.13, 0.7, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.75, -0.24, -0.5)), DARK)
	# Swings forward, into the body.
	var tail := _group("Tail", gear, Vector3(0, 0.22, 2.9))
	_tube("Leg", 0.04, 0.04, 0.84, Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)), STEEL, tail)
	_tube("Tire", 0.14, 0.14, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, LOW + 0.14 - 0.22, 0)), DARK, tail)
	var blades := _group("Propeller", _gun, Vector3(0, 0.28, -2.74))
	_tube("Spinner", 0.02, 0.2, 0.4, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.05)), STEEL, blades)
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3.0)
		_box("Blade%d" % i, Vector3(0.17, 1.0, 0.05), Transform3D(turn * Basis(Vector3.UP, 0.4), turn * Vector3(0, 0.56, 0)), DARK, blades)
	var steering := _group("Steering", _gun, Vector3(0, 0.95, -0.28))
	_tube("Stick", 0.03, 0.03, 0.34, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.12, 0)), DARK, steering)
	var turret := _group("Turret", _gun, Vector3(0, 0.02, -1.0))
	var barrel := _group("Barrel", turret, Vector3.ZERO)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0, -0.95)
	barrel.add_child(muzzle)
	for side: float in [-1.0, 1.0]:
		var end := Marker3D.new()
		end.name = "MuzzleL" if side < 0.0 else "MuzzleR"
		end.position = Vector3(side * 1.9, 0, -0.95)
		barrel.add_child(end)
	_solid("Body", Vector3(1.1, 1.1, 5.4), Vector3(0, 0.3, 0.1))
	_solid("Wings", Vector3(8.2, 0.16, 1.4), Vector3(0, -0.02, -0.6))
	for child in _gun.find_children("*", "", true, false):
		child.owner = _gun
	var scene := PackedScene.new()
	scene.pack(_gun)
	print(ResourceSaver.save(scene, "res://karts/bodies/plane.tscn"))
	quit()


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


## A round body through all the slices, closed at both ends.
func _loft(slices: Array, _is_hard: bool, more := 0.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var point := func(slice: Array, i: int) -> Vector3:
		var angle := TAU * i / SIDES
		return Vector3(sin(angle) * (slice[2] + more) * 0.92, slice[1] + cos(angle) * (slice[2] + more), slice[0])
	for s in slices.size() - 1:
		for i in SIDES:
			var a: Vector3 = point.call(slices[s], i)
			var b: Vector3 = point.call(slices[s], i + 1)
			var c: Vector3 = point.call(slices[s + 1], i)
			var d: Vector3 = point.call(slices[s + 1], i + 1)
			for corner: Vector3 in [a, b, c, b, d, c]:
				tool.add_vertex(corner)
	tool.set_smooth_group(1)
	for end in [0, slices.size() - 1]:
		var middle := Vector3(0, slices[end][1], slices[end][0])
		for i in SIDES:
			var a: Vector3 = point.call(slices[end], i)
			var b: Vector3 = point.call(slices[end], i + 1)
			for corner: Vector3 in ([middle, b, a] if end == 0 else [middle, a, b]):
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## A flat piece in the shape of an outline seen from above, as x and z.
func _slab(outline: Array, thick: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var flat := PackedVector2Array(outline)
	var order := Geometry2D.triangulate_polygon(flat)
	for side: float in [1.0, -1.0]:
		for t in range(0, order.size(), 3):
			var corners := [order[t], order[t + 1], order[t + 2]]
			var turn := (flat[corners[1]] - flat[corners[0]]).cross(flat[corners[2]] - flat[corners[0]])
			if turn * side < 0.0:
				corners.reverse()
			for corner: int in corners:
				tool.add_vertex(Vector3(flat[corner].x, side * thick / 2.0, flat[corner].y))
	var is_round := Geometry2D.is_polygon_clockwise(flat)
	for i in flat.size():
		var a := flat[i]
		var b := flat[(i + 1) % flat.size()]
		if is_round:
			var other := a
			a = b
			b = other
		var up := Vector3.UP * thick / 2.0
		var from := Vector3(a.x, 0, a.y)
		var to := Vector3(b.x, 0, b.y)
		for corner: Vector3 in [from - up, from + up, to + up, from - up, to + up, to - up]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
