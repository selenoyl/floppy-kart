extends SceneTree
## Builds karts/bodies/landing_boat.tscn.
## Run: godot --headless --path . -s tools/make_boat.gd

const WIDE := 2.3
const LONG := 5.2
const LOW := -0.86
const WALL := 0.13
const TALL := 1.15
## The whole hull is this much higher, so that it slides over a beach and not
## through it. The surface that holds it up in the sea is lower in return, see
## IslandGround.
const UP := 0.5
## The top of what the gunner stands on, and the foot of the gun.
const PERCH := 0.43
const GUN := Vector3(0, 1.27, 1.85)

var _boat: Node3D
var _paints := {}


func _initialize() -> void:
	_boat = Node3D.new()
	_boat.name = "LandingBoat"
	_boat.set_script(load("res://karts/bodies/boat.gd"))
	var hull := Color(0.4, 0.46, 0.45)
	var trim := Color(0.27, 0.32, 0.32)
	var wood := Color(0.56, 0.42, 0.26)
	var steel := Color(0.3, 0.31, 0.33)
	var low := LOW + 0.1
	_box("Floor", Vector3(WIDE - 0.02, 0.18, LONG - 0.02), Vector3(0, low + 0.01, 0), trim, true)
	for i in 6:
		_box("Plank%d" % i, Vector3(WIDE - WALL * 2.0 - 0.02, 0.05, 0.42), Vector3(0, low + 0.115, -2.0 + i * 0.52), wood.darkened(0.08 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		var name := "L" if side < 0.0 else "R"
		_box("Side" + name, Vector3(WALL, TALL, LONG), Vector3(side * (WIDE - WALL) / 2.0, LOW + TALL / 2.0, 0), hull, true)
		_box("Rim" + name, Vector3(WALL + 0.08, 0.09, LONG + 0.02), Vector3(side * (WIDE - WALL) / 2.0, LOW + TALL + 0.04, 0), trim)
		_box("Band" + name, Vector3(0.05, 0.16, LONG - 0.3), Vector3(side * (WIDE / 2.0 + 0.02), LOW + 0.78, 0), Color(0.92, 0.9, 0.82))
		for i in 4:
			_tube("Fender%s%d" % [name, i], 0.17, 0.12, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * (WIDE / 2.0 + 0.09), LOW + 0.5, -1.7 + i * 1.15)), Color(0.12, 0.12, 0.12))
		var spray := CPUParticles3D.new()
		spray.name = "Spray" + name
		spray.position = Vector3(side * 1.0, LOW + 0.4, -LONG / 2.0 + 0.5)
		spray.emitting = false
		spray.amount = 18
		spray.lifetime = 0.55
		spray.direction = Vector3(side * 1.0, 1.1, 0.4)
		spray.spread = 22.0
		spray.initial_velocity_min = 2.6
		spray.initial_velocity_max = 4.6
		spray.gravity = Vector3.DOWN * 12.0
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drop := SphereMesh.new()
		drop.radius = 0.1
		drop.height = 0.2
		drop.radial_segments = 6
		drop.rings = 3
		drop.material = StandardMaterial3D.new()
		drop.material.albedo_color = Color(0.93, 0.98, 1.0)
		drop.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spray.mesh = drop
		_add(spray)
	_box("Stern", Vector3(WIDE - WALL * 2.0, TALL, WALL), Vector3(0, LOW + TALL / 2.0, (LONG - WALL) / 2.0), hull, true)
	_box("SternRim", Vector3(WIDE - 0.1, 0.09, WALL + 0.08), Vector3(0, LOW + TALL + 0.035, (LONG - WALL) / 2.0), trim)
	# Keeps the sea out of sight on the inside.
	var lid := MeshInstance3D.new()
	lid.name = "Dry"
	lid.mesh = PlaneMesh.new()
	lid.mesh.size = Vector2(WIDE - WALL, LONG)
	lid.mesh.material = ShaderMaterial.new()
	lid.mesh.material.shader = load("res://karts/bodies/dry.gdshader")
	lid.mesh.material.render_priority = -1
	lid.position.y = LOW + TALL - 0.02
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(lid)
	# The door in front leans forward a little, and comes down on a beach.
	var lean := Basis(Vector3.RIGHT, 0.2).inverse()
	var door := Vector3(WIDE - 0.02, TALL + 0.16, WALL)
	var middle := Vector3(0, LOW + TALL / 2.0 + 0.06, -LONG / 2.0 - 0.06)
	var ramp := Node3D.new()
	ramp.name = "Ramp"
	ramp.transform = Transform3D(lean, middle - lean.y * door.y / 2.0)
	_add(ramp)
	_box("Door", door, Vector3(0, door.y / 2.0, 0), hull.lightened(0.08), false, Basis.IDENTITY, ramp)
	for i in 3:
		_box("Rib%d" % i, Vector3(0.12, TALL, 0.07), Vector3((i - 1) * 0.72, door.y / 2.0, -0.095), trim, false, Basis.IDENTITY, ramp)
	_solid("SolidDoor", door, Transform3D(lean, middle))
	# The engine under the seat, and what steers it.
	_box("Engine", Vector3(1.2, 0.62, 1.0), Vector3(0, LOW + 0.2 + 0.31, 1.2), steel, true)
	_box("Seat", Vector3(0.84, 0.12, 0.7), Vector3(0, LOW + 0.88, 1.15), wood)
	_box("SeatBack", Vector3(0.84, 0.5, 0.1), Vector3(0, LOW + 1.12, 1.34), wood)
	_box("Stand", Vector3(0.24, 0.96, 0.2), Vector3(0, LOW + 0.66, 0.2), trim)
	# Whoever has the gun stands on this, so that it clears the driver's head.
	_box("Perch", Vector3(1.9, PERCH - LOW - 0.26, 1.08), Vector3(0, (PERCH + LOW + 0.14) / 2.0, 1.92), hull.darkened(0.12))
	_box("PerchTop", Vector3(1.96, 0.06, 1.12), Vector3(0, PERCH - 0.03, 1.91), trim)
	_solid("SolidPerch", Vector3(1.9, PERCH - LOW - 0.2, 1.08), Transform3D(Basis.IDENTITY, Vector3(0, (PERCH + LOW + 0.2) / 2.0, 1.92)))
	_tube("Pipe", 0.07, 0.7, Transform3D(Basis.IDENTITY, Vector3(0.82, PERCH + 0.2, 2.3)), steel)
	_tube("Post", 0.08, GUN.y - PERCH + 0.04, Transform3D(Basis.IDENTITY, Vector3(0, (GUN.y + PERCH) / 2.0, GUN.z)), steel)
	# The same gun as on a jeep.
	var jeep: Node3D = load("res://karts/bodies/humvee.tscn").instantiate()
	var turret: Node3D = jeep.get_node("Turret").duplicate()
	jeep.free()
	turret.position = GUN
	# Nobody stands in the middle of this one, but behind it.
	turret.get_node("Arm").free()
	for part: Node3D in turret.get_children():
		if part.name != "Ring":
			part.position.z += 0.65
	_add(turret)
	var wheel := Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0, LOW + 1.42, 0.5))
	var steering := Node3D.new()
	steering.name = "Steering"
	steering.transform = wheel
	_add(steering)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.15
	rim.outer_radius = 0.19
	rim.rings = 18
	rim.ring_segments = 6
	_mesh("Rim", rim, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), Color(0.13, 0.13, 0.14), steering)
	for i in 2:
		var spoke := BoxMesh.new()
		spoke.size = Vector3(0.34, 0.03, 0.04)
		_mesh("Spoke%d" % i, spoke, Transform3D(Basis(Vector3.UP, i * PI / 2.0), Vector3(0, -0.004 * i, 0)), steel, steering)
	_tube("Column", 0.035, 0.36, wheel.translated_local(Vector3.DOWN * 0.17), steel)
	for child: Node3D in _boat.get_children():
		child.position.y += UP
	for child in _boat.find_children("*", "", true, false):
		child.owner = _boat
	var scene := PackedScene.new()
	scene.pack(_boat)
	print(ResourceSaver.save(scene, "res://karts/bodies/landing_boat.tscn"))
	quit()


func _add(node: Node, parent: Node = null) -> void:
	(parent if parent else _boat).add_child(node)


func _mesh(name: String, mesh: Mesh, place: Transform3D, color: Color, parent: Node = null) -> void:
	if color not in _paints:
		_paints[color] = StandardMaterial3D.new()
		_paints[color].albedo_color = color
		_paints[color].roughness = 0.7
	var shown := MeshInstance3D.new()
	shown.name = name
	mesh.surface_set_material(0, _paints[color])
	shown.mesh = mesh
	shown.transform = place
	_add(shown, parent)


func _box(name: String, size: Vector3, at: Vector3, color: Color, is_solid := false, turn := Basis.IDENTITY, parent: Node = null) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(name, mesh, Transform3D(turn, at), color, parent)
	if is_solid:
		_solid("Solid" + name, size, Transform3D(turn, at))


func _solid(name: String, size: Vector3, place: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.name = name
	holder.shape = BoxShape3D.new()
	holder.shape.size = size
	holder.transform = place
	_add(holder)


func _tube(name: String, radius: float, length: float, place: Transform3D, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	mesh.rings = 0
	_mesh(name, mesh, place, color)
