extends "res://tools/make_outfits.gd"
## Builds the sets of wheels, and photographs them for the shop. The axle goes
## along x. Needs a window. Run: godot --path . -s tools/make_wheels.gd

const RUBBER := Color(0.09, 0.09, 0.1)
const WOOD := Color(0.5, 0.31, 0.15)
const ICON := 144


func _initialize() -> void:
	_make.call_deferred()


func _make() -> void:
	_cloth = load("res://outfits/cloth.tres")
	var view := _new_view()
	for wheels: Array in load("res://karts/wheels.gd").SETS:
		call("_" + wheels[0])
		_save_wheel(wheels[0])
		view.get_node("Wheel").mesh = load("res://karts/wheels/%s.res" % wheels[0])
		view.get_node("Camera").size = maxf(wheels[2] * 2.35, 0.6)
		for i in 3:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://karts/wheels/%s.png" % wheels[0])
	quit()


func _new_view() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(ICON, ICON)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var wheel := MeshInstance3D.new()
	wheel.name = "Wheel"
	view.add_child(wheel)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 60, 0)
	view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	view.add_child(world)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	camera.look_at_from_position(Vector3(2.0, 0.5, 1.1), Vector3.ZERO)
	return view


func _save_wheel(name: String) -> void:
	var file := "res://outfits/%s.res" % name
	assert(not FileAccess.file_exists(file) or name == "gold")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _cloth)
	ResourceSaver.save(mesh, "res://karts/wheels/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	_points.clear()
	_normals.clear()
	_colors.clear()


## Round, with the axle through it.
func _disc(radius: float, width: float, color: Color, x := 0.0, sides := 24) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = width
	disc.radial_segments = sides
	disc.rings = 0
	_add(disc, _place(Vector3(x, 0, 0), Vector3(0, 0, 90)), color)


func _hoop(radius: float, thick: float, color: Color, x := 0.0, squash := 1.0) -> void:
	var hoop := TorusMesh.new()
	hoop.inner_radius = radius - thick
	hoop.outer_radius = radius + thick
	hoop.rings = 24
	hoop.ring_segments = 10
	_add(hoop, _place(Vector3(x, 0, 0), Vector3(0, 0, 90), Vector3(1, squash, 1)), color)


## A spot this far from the axle.
func _at(angle: float, out: float, x := 0.0) -> Vector3:
	return Vector3(x, cos(angle) * out, sin(angle) * out)


func _spokes(count: int, from: float, to: float, size: Vector2, color: Color, x := 0.0) -> void:
	for i in count:
		var angle := i * TAU / count
		_box(_at(angle, (from + to) / 2.0, x), Vector3(size.x, to - from, size.y), color, Vector3(rad_to_deg(angle), 0, 0))


func _casters() -> void:
	_disc(0.19, 0.12, Color(0.32, 0.34, 0.38))
	_disc(0.12, 0.13, STEEL)
	_disc(0.035, 0.15, INK)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_ball(_at(i * TAU / 4.0, 0.078, side * 0.063), 0.016, INK)


func _whitewalls() -> void:
	_disc(0.28, 0.2, RUBBER)
	_disc(0.225, 0.206, WHITE)
	_disc(0.165, 0.212, RED)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.1, 0, 0), 0.075, Color(0.8, 0.83, 0.88), Vector3(0.5, 1, 1))
		for i in 5:
			_ball(_at(i * TAU / 5.0, 0.12, side * 0.105), 0.014, WHITE)


func _donuts() -> void:
	_hoop(0.2, 0.105, Color(0.87, 0.6, 0.3))
	for side: float in [-1.0, 1.0]:
		_hoop(0.2, 0.09, Color(1.0, 0.45, 0.68), side * 0.03)
		for i in 26:
			var angle := i * 2.39996
			var out := 0.15 + 0.1 * fposmod(i * 0.618, 1.0)
			var x := 0.03 + sqrt(maxf(0.0081 - (out - 0.2) * (out - 0.2), 0.0))
			_box(_at(angle, out, side * x), Vector3(0.012, 0.034, 0.012), [WHITE, GOLD, Color(0.3, 0.75, 1.0), Color(0.45, 0.9, 0.4), RED][i % 5], Vector3(i * 71.0, 0, 0))
	_disc(0.03, 0.12, STEEL)
	_spokes(3, 0.0, 0.12, Vector2(0.025, 0.025), STEEL)


func _wagon() -> void:
	_hoop(0.35, 0.03, WOOD, 0.0, 1.4)
	_hoop(0.368, 0.014, STEEL.darkened(0.45), 0.0, 2.4)
	_spokes(10, 0.05, 0.34, Vector2(0.075, 0.032), WOOD.lightened(0.12))
	_disc(0.075, 0.16, WOOD.darkened(0.2))
	_disc(0.04, 0.19, INK)


func _pizzas() -> void:
	_hoop(0.31, 0.034, Color(0.8, 0.52, 0.24), 0.0, 1.3)
	_disc(0.31, 0.05, Color(0.8, 0.17, 0.08))
	_disc(0.29, 0.062, Color(1.0, 0.8, 0.32))
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var at := _at(i * 2.39996, 0.09 + 0.021 * i, side * 0.034)
			_ball(at, 0.044, Color(0.72, 0.13, 0.08), Vector3(0.25, 1, 1))
		for i in 8:
			_ball(_at(i * 2.1 + 0.6, 0.08 + 0.024 * i, side * 0.034), 0.017, Color(0.2, 0.42, 0.14), Vector3(0.5, 1.6, 0.8), Vector3(i * 50.0, 0, 0))


func _records() -> void:
	_disc(0.32, 0.04, INK, 0.0, 28)
	for i in 4:
		_disc(0.29 - i * 0.045, 0.044 + i * 0.002, Color(0.13, 0.13, 0.15) if i % 2 == 0 else INK, 0.0, 28)
	_disc(0.115, 0.058, Color(0.95, 0.35, 0.12))
	_disc(0.05, 0.062, Color(1.0, 0.85, 0.4))
	_disc(0.018, 0.09, STEEL)
	for side: float in [-1.0, 1.0]:
		_box(_at(0.0, 0.082, side * 0.03), Vector3(0.006, 0.014, 0.09), WHITE)
		_box(_at(PI, 0.082, side * 0.03), Vector3(0.006, 0.014, 0.06), WHITE)


func _melons() -> void:
	var rind := Color(0.12, 0.42, 0.13)
	_disc(0.3, 0.18, rind)
	for i in 10:
		var angle := i * TAU / 10.0
		_box(_at(angle, 0.292), Vector3(0.182, 0.022, 0.05), Color(0.42, 0.7, 0.25), Vector3(rad_to_deg(angle), 0, 0))
	_disc(0.272, 0.19, Color(0.85, 0.95, 0.72))
	_disc(0.25, 0.2, Color(0.95, 0.22, 0.25))
	for side: float in [-1.0, 1.0]:
		for i in 14:
			var angle := i * 2.39996
			_ball(_at(angle, 0.07 + 0.011 * i, side * 0.1), 0.015, INK, Vector3(0.4, 1.5, 0.9), Vector3(rad_to_deg(angle), 0, 0))


## A ball in slices. The stripes meet at the axle.
func _beach_balls() -> void:
	var colors: Array[Color] = [RED, WHITE, GOLD, WHITE, Color(0.1, 0.45, 0.95), WHITE]
	var radius := 0.33
	var squash := Vector3(0.75, 1, 1)
	for i in 24:
		var color := colors[i / 4]
		for j in 10:
			var corners: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var around := (i + corner.x) * TAU / 24.0
				var along := (j + corner.y) * PI / 10.0
				corners.append(Vector3(cos(along), sin(along) * cos(around), sin(along) * sin(around)))
			for corner: int in [0, 1, 2, 0, 2, 3]:
				_points.append(corners[corner] * radius * squash)
				_normals.append((corners[corner] / squash).normalized())
				_colors.append(color)
	_disc(0.05, 0.505, WHITE)


func _cheese() -> void:
	var yellow := Color(1.0, 0.78, 0.2)
	_disc(0.3, 0.2, Color(0.88, 0.24, 0.12))
	_disc(0.27, 0.21, yellow)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			_ball(_at(i * 2.39996, 0.075 + 0.019 * i, side * 0.104), [0.04, 0.024, 0.031][i % 3], yellow.darkened(0.32), Vector3(0.12, 1, 1))
	_disc(0.03, 0.24, STEEL)


func _cogs() -> void:
	var iron := Color(0.45, 0.49, 0.56)
	_disc(0.27, 0.13, iron)
	for i in 12:
		var angle := i * TAU / 12.0
		_box(_at(angle, 0.29), Vector3(0.15, 0.08, 0.075), iron.lightened(0.12), Vector3(rad_to_deg(angle), 0, 0))
	_disc(0.21, 0.14, iron.darkened(0.45))
	_spokes(5, 0.05, 0.22, Vector2(0.15, 0.055), iron.lightened(0.12))
	_disc(0.085, 0.18, Color(0.95, 0.6, 0.1))
	_disc(0.035, 0.2, INK, 0.0, 6)


func _monsters() -> void:
	_disc(0.42, 0.27, RUBBER)
	for i in 16:
		var angle := i * TAU / 16.0
		for side: float in [-1.0, 1.0]:
			_box(_at(angle + side * 0.1, 0.42, side * 0.075), Vector3(0.15, 0.08, 0.075), RUBBER.lightened(0.05), Vector3(rad_to_deg(angle + side * 0.1), 0, 0))
	_disc(0.24, 0.28, Color(0.35, 0.95, 0.2))
	_disc(0.2, 0.284, Color(0.12, 0.13, 0.15))
	_spokes(5, 0.04, 0.21, Vector2(0.29, 0.06), Color(0.35, 0.95, 0.2))
	_disc(0.075, 0.33, Color(0.8, 0.83, 0.88))
	for side: float in [-1.0, 1.0]:
		for i in 10:
			_ball(_at(i * TAU / 10.0, 0.222, side * 0.142), 0.013, Color(0.8, 0.83, 0.88))


func _gold() -> void:
	_disc(0.32, 0.17, Color(0.14, 0.11, 0.07))
	_disc(0.285, 0.176, GOLD.darkened(0.12))
	_disc(0.255, 0.18, Color(0.2, 0.14, 0.05))
	_spokes(8, 0.04, 0.27, Vector2(0.186, 0.03), GOLD)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.085, 0, 0), 0.075, GOLD.lightened(0.25), Vector3(0.6, 1, 1))
		_cutout(_star(0.05), Vector3(side * 0.133, 0, 0), 0.012, WHITE, Vector3(0, -90.0 * side, 0))
