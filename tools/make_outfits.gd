extends SceneTree
## Builds everything dummies can wear out of simple shapes, each as one mesh
## coloured by its corners so it costs a single draw. Places are in metres from
## the middle of the head, which is 0.2 across each way and looks along -z.
## Run: godot --headless --path . -s tools/make_outfits.gd, then make_outfit_icons.gd

const EYE := Vector3(0.075, 0.035, -0.178)
const INK := Color(0.03, 0.03, 0.035)
const WHITE := Color(0.96, 0.96, 0.94)
const GOLD := Color(1.0, 0.78, 0.2)
const RED := Color(0.86, 0.1, 0.1)
const STEEL := Color(0.6, 0.64, 0.7)
const GAP := 0.62

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _cloth: StandardMaterial3D


func _initialize() -> void:
	_cloth = StandardMaterial3D.new()
	_cloth.vertex_color_use_as_albedo = true
	_cloth.vertex_color_is_srgb = true
	_cloth.roughness = 0.55
	ResourceSaver.save(_cloth, "res://outfits/cloth.tres")
	_cloth = load("res://outfits/cloth.tres")
	var made := 0
	for slot: Array in load("res://outfits/outfit.gd").THINGS:
		for thing: Array in slot:
			call("_" + thing[0])
			_save(thing[0])
			made += 1
	# Not for the wardrobe, it lies on the workbench of the armory.
	_plates()
	_save("plates")
	print("%d things made" % made)
	quit()


func _save(name: String) -> void:
	if _points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _cloth)
	ResourceSaver.save(mesh, "res://outfits/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	_points.clear()
	_normals.clear()
	_colors.clear()


#region Shapes

func _add(mesh: Mesh, place: Transform3D, color: Color) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var turn := place.basis.inverse().transposed()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_points.append(place * points[i])
		_normals.append((turn * normals[i]).normalized())
		_colors.append(color)


func _place(at: Vector3, turn := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0) * Basis.from_scale(size), at)


func _ball(at: Vector3, radius: float, color: Color, size := Vector3.ONE, turn := Vector3.ZERO) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 14
	ball.rings = 7
	_add(ball, _place(at, turn, size), color)


## The top half of a ball. Turning it by a positive x lifts the front.
func _dome(at: Vector3, radius: float, color: Color, turn := Vector3.ZERO, size := Vector3.ONE) -> void:
	var dome := SphereMesh.new()
	dome.radius = radius
	dome.height = radius
	dome.is_hemisphere = true
	dome.radial_segments = 16
	dome.rings = 5
	_add(dome, _place(at, turn, size), color)


func _tube(at: Vector3, top: float, bottom: float, height: float, color: Color, turn := Vector3.ZERO, size := Vector3.ONE) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = height
	tube.radial_segments = 16
	tube.rings = 0
	_add(tube, _place(at, turn, size), color)


func _box(at: Vector3, size: Vector3, color: Color, turn := Vector3.ZERO, cuts := 0) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_height = cuts
	_add(box, _place(at, turn), color)


func _ring(at: Vector3, radius: float, thick: float, color: Color, turn := Vector3.ZERO) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - thick
	ring.outer_radius = radius + thick
	ring.rings = 18
	ring.ring_segments = 6
	_add(ring, _place(at, turn), color)


## A rounded line through these points, which can get thinner.
func _line(points: Array, thick: float, color: Color, end_thick := -1.0) -> void:
	if end_thick < 0.0:
		end_thick = thick
	for i in points.size():
		var here := lerpf(thick, end_thick, i / maxf(points.size() - 1.0, 1.0))
		var ball := SphereMesh.new()
		ball.radius = here
		ball.height = here * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		_add(ball, _place(points[i]), color)
		if i == 0:
			continue
		var before := lerpf(thick, end_thick, (i - 1.0) / maxf(points.size() - 1.0, 1.0))
		var way: Vector3 = points[i] - points[i - 1]
		var tube := CylinderMesh.new()
		tube.top_radius = here
		tube.bottom_radius = before
		tube.height = way.length()
		tube.radial_segments = 8
		tube.rings = 0
		tube.cap_top = false
		tube.cap_bottom = false
		_add(tube, Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), (points[i] + points[i - 1]) / 2.0), color)


## A flat shape cut out of a sheet, facing -z.
func _cutout(outline: PackedVector2Array, at: Vector3, thick: float, color: Color, turn := Vector3.ZERO) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var place := _place(at, turn)
	var front := Vector3(0, 0, -thick / 2.0)
	var corners := Geometry2D.triangulate_polygon(outline)
	for i in range(0, corners.size(), 3):
		for corner: int in [0, 1, 2]:
			_corner(place, Vector3(outline[corners[i + corner]].x, outline[corners[i + corner]].y, 0) + front, Vector3.FORWARD, color)
	for i in outline.size():
		var a := Vector3(outline[i].x, outline[i].y, 0)
		var b := Vector3(outline[(i + 1) % outline.size()].x, outline[(i + 1) % outline.size()].y, 0)
		var out := (b - a).cross(Vector3.BACK).normalized()
		for point: Vector3 in [a + front, b - front, b + front, a + front, a - front, b - front]:
			_corner(place, point, out, color)


func _corner(place: Transform3D, point: Vector3, normal: Vector3, color: Color) -> void:
	_points.append(place * point)
	_normals.append(place.basis * normal)
	_colors.append(color)


## Cloth wrapped round the body, from one angle to another. 0 is the front and
## each point of the profile is [height, distance from the middle].
func _wrap(profile: Array, from: float, to: float, color: Color) -> void:
	var steps := ceili((to - from) / 0.28)
	for i in steps:
		var a := lerpf(from, to, i / float(steps))
		var b := lerpf(from, to, (i + 1.0) / steps)
		for j in profile.size() - 1:
			var corners := [_around(profile[j], a), _around(profile[j], b), _around(profile[j + 1], b), _around(profile[j + 1], a)]
			var slope := Vector2(profile[j + 1][0] - profile[j][0], profile[j][1] - profile[j + 1][1]).normalized()
			var normals := [_out(a, slope), _out(b, slope), _out(b, slope), _out(a, slope)]
			for inside: float in [1.0, -1.0]:
				var order := [0, 1, 2, 0, 2, 3] if inside > 0.0 else [0, 2, 1, 0, 3, 2]
				for corner: int in order:
					_points.append(corners[corner] - (Vector3.ZERO if inside > 0.0 else normals[corner] * 0.004))
					_normals.append(normals[corner] * inside)
					_colors.append(color if inside > 0.0 else color.darkened(0.3))


func _around(point: Array, angle: float) -> Vector3:
	return Vector3(sin(angle) * point[1], point[0], -cos(angle) * point[1])


func _out(angle: float, slope: Vector2) -> Vector3:
	return Vector3(sin(angle) * slope.x, slope.y, -cos(angle) * slope.x).normalized()


## A spot on the front of the face, pushed out a little.
func _face(x: float, y: float, out := 0.0) -> Vector3:
	return Vector3(x, y, -sqrt(maxf(0.04 - x * x - y * y, 0.0)) - out)


func _star(size: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in 10:
		outline.append(Vector2.from_angle(PI / 2.0 + i * PI / 5.0) * size * (1.0 if i % 2 == 0 else 0.45))
	return outline


func _heart(size: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in 20:
		var t := i * TAU / 20.0
		outline.append(Vector2(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * size / 16.0)
	return outline


func _bare_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		_ball(EYE * Vector3(side, 1, 1), 0.042, INK)

#endregion
#region Hats

func _cap() -> void:
	_dome(Vector3(0, 0.045, 0.01), 0.212, RED, Vector3(8, 0, 0))
	_tube(Vector3(0, 0.075, -0.21), 0.15, 0.15, 0.016, RED.darkened(0.15), Vector3(-6, 0, 0), Vector3(1, 1, 0.95))
	_ball(Vector3(0, 0.256, 0.03), 0.022, WHITE)
	_cutout(_star(0.045), Vector3(0, 0.15, -0.185), 0.02, WHITE, Vector3(35, 0, 0))


func _party() -> void:
	_tube(Vector3(0, 0.32, 0.02), 0.0, 0.14, 0.34, Color(0.95, 0.25, 0.6), Vector3(-6, 0, 0))
	for i in 9:
		var up := 0.2 + i * 0.028
		var wide := 0.14 * (1.0 - (up - 0.15) / 0.34) + 0.004
		var angle := i * 2.3
		_ball(Vector3(sin(angle) * wide, up, 0.03 - cos(angle) * wide), 0.02, [Color(0.3, 0.85, 1.0), GOLD, WHITE][i % 3])
	_ball(Vector3(0, 0.49, 0.0), 0.045, GOLD)


func _beanie() -> void:
	_dome(Vector3(0, 0.045, 0.01), 0.212, Color(0.15, 0.45, 0.95), Vector3(8, 0, 0))
	for i in 3:
		_dome(Vector3(0, 0.048, 0.01), 0.2135, GOLD, Vector3(8, i * 60.0, 0), Vector3(0.28, 1.0, 1.0))
	_tube(Vector3(0, 0.29, 0.02), 0.012, 0.012, 0.09, STEEL)
	_box(Vector3(0.1, 0.34, 0.02), Vector3(0.19, 0.012, 0.06), RED, Vector3(18, 20, 0))
	_box(Vector3(-0.1, 0.34, 0.02), Vector3(0.19, 0.012, 0.06), RED, Vector3(-18, 20, 0))
	_ball(Vector3(0, 0.345, 0.02), 0.022, GOLD)


func _cone() -> void:
	var orange := Color(1.0, 0.4, 0.05)
	_box(Vector3(0, 0.15, 0), Vector3(0.42, 0.035, 0.42), orange, Vector3(-4, 20, 0))
	_tube(Vector3(0, 0.36, 0.02), 0.03, 0.165, 0.42, orange, Vector3(-4, 0, 0))
	_tube(Vector3(0, 0.37, 0.022), 0.082, 0.128, 0.14, WHITE, Vector3(-4, 0, 0))


func _chef() -> void:
	_tube(Vector3(0, 0.17, 0.01), 0.195, 0.185, 0.14, WHITE)
	for i in 7:
		var angle := i * TAU / 7.0
		_ball(Vector3(sin(angle) * 0.13, 0.31, 0.01 + cos(angle) * 0.13), 0.115, WHITE.darkened(0.03 * (i % 2)))
	_ball(Vector3(0, 0.37, 0.01), 0.14, WHITE)


func _cowboy() -> void:
	var hide := Color(0.55, 0.33, 0.16)
	_tube(Vector3(0, 0.125, 0), 0.31, 0.3, 0.022, hide, Vector3(4, 0, 0), Vector3(1.0, 1, 1.15))
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.3, 0.165, 0), 0.24, hide, Vector3(0.16, 0.24, 1.0), Vector3(4, 0, side * -30.0))
		_ball(Vector3(side * 0.065, 0.325, 0.0), 0.11, hide, Vector3(0.9, 0.55, 1.35))
	_tube(Vector3(0, 0.22, 0), 0.155, 0.185, 0.19, hide)
	_tube(Vector3(0, 0.155, 0), 0.187, 0.191, 0.04, INK)
	_cutout(_star(0.045), Vector3(0, 0.165, -0.195), 0.02, GOLD)


func _pan() -> void:
	_tube(Vector3(0, 0.17, 0.01), 0.215, 0.215, 0.18, STEEL, Vector3(10, 0, 0))
	_tube(Vector3(0, 0.255, -0.004), 0.2, 0.215, 0.02, STEEL.darkened(0.15), Vector3(10, 0, 0))
	_ring(Vector3(0, 0.085, 0.025), 0.218, 0.01, STEEL.lightened(0.3), Vector3(10, 0, 0))
	_line([Vector3(0, 0.16, 0.22), Vector3(0, 0.14, 0.34), Vector3(0, 0.1, 0.5)], 0.024, INK)


func _top_hat() -> void:
	_tube(Vector3(0, 0.14, 0), 0.29, 0.29, 0.02, INK, Vector3(4, 0, -6))
	_tube(Vector3(0.018, 0.31, -0.01), 0.2, 0.175, 0.34, INK, Vector3(4, 0, -6))
	_tube(Vector3(0.004, 0.185, 0), 0.184, 0.181, 0.055, RED, Vector3(4, 0, -6))


func _viking() -> void:
	_dome(Vector3(0, 0.05, 0.01), 0.218, STEEL, Vector3(6, 0, 0))
	_ring(Vector3(0, 0.055, 0.01), 0.212, 0.022, GOLD.darkened(0.25), Vector3(6, 0, 0))
	_box(Vector3(0, 0.16, -0.17), Vector3(0.03, 0.17, 0.03), GOLD.darkened(0.25), Vector3(42, 0, 0))
	for side: float in [-1.0, 1.0]:
		_line([Vector3(side * 0.18, 0.15, 0), Vector3(side * 0.27, 0.17, 0), Vector3(side * 0.34, 0.23, 0), Vector3(side * 0.37, 0.32, 0), Vector3(side * 0.355, 0.4, 0)], 0.055, WHITE.darkened(0.06), 0.008)


func _santa() -> void:
	_dome(Vector3(0, 0.06, 0.01), 0.205, RED, Vector3(6, 0, 0))
	_line([Vector3(0, 0.2, 0.02), Vector3(0.05, 0.3, 0.05), Vector3(0.14, 0.34, 0.08), Vector3(0.23, 0.29, 0.1), Vector3(0.27, 0.2, 0.11)], 0.13, RED, 0.03)
	for i in 14:
		var angle := i * TAU / 14.0
		_ball(Vector3(sin(angle) * 0.195, 0.075 - cos(angle) * -0.02, 0.01 - cos(angle) * 0.195), 0.05, WHITE)
	_ball(Vector3(0.275, 0.16, 0.11), 0.055, WHITE)


func _duck() -> void:
	var yellow := Color(1.0, 0.84, 0.12)
	_ball(Vector3(0, 0.27, 0.02), 0.13, yellow, Vector3(0.95, 0.75, 1.2))
	_ball(Vector3(0, 0.3, 0.17), 0.05, yellow, Vector3(0.9, 0.7, 1.3), Vector3(-35, 0, 0))
	_ball(Vector3(0, 0.41, -0.06), 0.09, yellow)
	_ball(Vector3(0, 0.395, -0.155), 0.035, Color(1.0, 0.45, 0.05), Vector3(1.2, 0.5, 1.2))
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.045, 0.435, -0.13), 0.014, INK)
		_ball(Vector3(side * 0.115, 0.28, 0.04), 0.07, yellow.darkened(0.08), Vector3(0.35, 0.7, 1.2))


func _halo() -> void:
	_ring(Vector3(0, 0.36, 0.02), 0.16, 0.02, Color(1.0, 0.9, 0.4), Vector3(-8, 0, 0))
	_line([Vector3(0, 0.12, 0.17), Vector3(0, 0.25, 0.2), Vector3(0, 0.37, 0.185)], 0.006, STEEL)


## A round pot that comes down over the brow, with a brim that flares out a little
## and the straps hanging loose.
func _steel_helmet() -> void:
	var olive := Color(0.3, 0.33, 0.19)
	var turn := Vector3(5, 0, 0)
	var long := Vector3(1.0, 1.0, 1.06)
	_dome(Vector3(0, 0.112, 0.005), 0.232, olive, turn, long * Vector3(1, 0.93, 1))
	_tube(Vector3(0, 0.094, 0.003), 0.232, 0.238, 0.04, olive, turn, long)
	_tube(Vector3(0, 0.07, 0.0), 0.238, 0.262, 0.016, olive.darkened(0.12), turn, long)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.236, 0.104, 0.01), 0.011, olive.darkened(0.4))
		_line([Vector3(side * 0.226, 0.082, 0.03), Vector3(side * 0.212, -0.02, -0.02), Vector3(side * 0.16, -0.12, -0.075), Vector3(side * 0.06, -0.19, -0.1), Vector3(0, -0.2, -0.102)], 0.011, Color(0.55, 0.46, 0.27))
	_ball(Vector3(0.05, -0.195, -0.103), 0.014, GOLD.darkened(0.3))


func _crown() -> void:
	_tube(Vector3(0, 0.185, 0.01), 0.195, 0.18, 0.09, GOLD)
	_ball(Vector3(0, 0.22, 0.01), 0.17, Color(0.6, 0.05, 0.15), Vector3(1, 0.7, 1))
	for i in 8:
		var angle := i * TAU / 8.0
		var out := Vector3(sin(angle), 0, -cos(angle))
		_tube(Vector3(0, 0.27, 0.01) + out * 0.185, 0.0, 0.05, 0.11, GOLD, Vector3(0, -rad_to_deg(angle), 0), Vector3(1, 1, 0.4))
		_ball(Vector3(0, 0.33, 0.01) + out * 0.185, 0.018, WHITE)
		_ball(Vector3(0, 0.185, 0.01) + out * 0.192, 0.02, [RED, Color(0.15, 0.5, 1.0)][i % 2])

#endregion
#region Hair

func _scalp(color: Color, lift := 24.0) -> void:
	_dome(Vector3(0, 0.02, 0.012), 0.211, color, Vector3(lift, 0, 0))


func _bowl() -> void:
	var brown := Color(0.36, 0.2, 0.1)
	_dome(Vector3(0, 0.06, 0.008), 0.222, brown, Vector3(3, 0, 0), Vector3(1, 0.8, 1))
	_tube(Vector3(0, 0.055, 0.03), 0.218, 0.214, 0.09, brown, Vector3(16, 0, 0))


func _bun() -> void:
	var grey := Color(0.22, 0.13, 0.1)
	_scalp(grey)
	_ball(Vector3(0, 0.27, 0.07), 0.095, grey)
	_ring(Vector3(0, 0.205, 0.05), 0.06, 0.02, Color(0.95, 0.3, 0.5), Vector3(14, 0, 0))


func _spikes() -> void:
	var yellow := Color(1.0, 0.85, 0.3)
	_scalp(yellow)
	for row in 3:
		for i in 5 + row * 2:
			var around := lerpf(-1.9, 1.9, i / (4.0 + row * 2.0))
			var down := 0.35 + row * 0.5
			var out := Vector3(sin(around) * sin(down), cos(down), cos(around) * sin(down) - 0.12).normalized()
			var turn := Basis(Quaternion(Vector3.UP, (out + Vector3.UP * 0.25).normalized())).get_euler() * 180.0 / PI
			_tube(out * 0.25, 0.0, 0.065, 0.2, yellow.darkened(0.06 * (i % 2)), turn)


func _ponytail() -> void:
	var red := Color(0.75, 0.25, 0.08)
	_scalp(red)
	_ring(Vector3(0, 0.12, 0.2), 0.04, 0.018, Color(0.2, 0.8, 0.8), Vector3(70, 0, 0))
	_line([Vector3(0, 0.12, 0.2), Vector3(0, 0.15, 0.28), Vector3(0, 0.08, 0.36), Vector3(0, -0.06, 0.38), Vector3(0, -0.18, 0.35)], 0.065, red, 0.015)


func _pigtails() -> void:
	var brown := Color(0.5, 0.28, 0.1)
	_scalp(brown)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 0.215, 0.07, 0.05), 0.03, RED)
		for i in 4:
			_ball(Vector3(side * (0.25 + 0.015 * i), 0.03 - i * 0.075, 0.05), 0.05 - i * 0.004, brown.lightened(0.05 * (i % 2)))
		_ball(Vector3(side * 0.305, -0.27, 0.05), 0.022, RED)


func _mohawk() -> void:
	for i in 8:
		var angle := lerpf(-0.85, 2.0, i / 7.0)
		var out := Vector3(0, cos(angle), sin(angle))
		_tube(out * 0.27, 0.0, 0.07, 0.22, Color(1.0, 0.15, 0.55).lerp(Color(0.6, 0.15, 1.0), i / 7.0), Vector3(rad_to_deg(angle), 0, 0), Vector3(0.4, 1, 1))


func _mullet() -> void:
	var sandy := Color(0.6, 0.4, 0.18)
	_scalp(sandy, 20.0)
	for i in 5:
		var side := (i - 2.0) * 0.06
		_line([Vector3(side * 1.4, 0.0, 0.17), Vector3(side * 1.5, -0.12, 0.21), Vector3(side * 1.7, -0.25, 0.245), Vector3(side * 1.8, -0.31, 0.3)], 0.055, sandy.darkened(0.05 * (i % 2)), 0.02)
	for i in 5:
		_ball(Vector3((i - 2.0) * 0.06, 0.16, -0.13), 0.045, sandy)


func _clown() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var angle := i * TAU / 8.0
			var at := Vector3(side * 0.24, 0.09 + sin(angle) * 0.075, 0.04 + cos(angle) * 0.075) if i < 8 else Vector3(side * 0.29, 0.09, 0.04)
			_ball(at, 0.066, Color(0.95, 0.2, 0.1).lightened(0.06 * (i % 2)))
	for i in 3:
		_ball(Vector3((i - 1.0) * 0.035, 0.21, 0.02), 0.03, Color(0.95, 0.2, 0.1))


func _pompadour() -> void:
	var black := Color(0.06, 0.055, 0.08)
	_scalp(black, 20.0)
	_ball(Vector3(0, 0.235, -0.09), 0.13, black, Vector3(1.25, 0.8, 1.25), Vector3(12, 0, 0))
	_ball(Vector3(0, 0.26, -0.2), 0.075, black.lightened(0.07), Vector3(1.7, 1.0, 1.0))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.194, 0.0, -0.045), Vector3(0.02, 0.13, 0.05), black, Vector3(0, side * 12.0, 0), 7)


func _afro() -> void:
	var brown := Color(0.16, 0.09, 0.06)
	_ball(Vector3(0, 0.14, 0.095), 0.285, brown)
	for i in 40:
		# Spread evenly over a ball.
		var up := 1.0 - 2.0 * (i + 0.5) / 40.0
		var angle := i * 2.39996
		var out := Vector3(cos(angle) * sqrt(1.0 - up * up), up, sin(angle) * sqrt(1.0 - up * up))
		if out.y > -0.55 and not (out.z < -0.55 and out.y < 0.15):
			_ball(Vector3(0, 0.14, 0.095) + out * 0.25, 0.07, brown.lightened(0.025 * (i % 3)))
	_box(Vector3(0.12, 0.44, 0.06), Vector3(0.06, 0.12, 0.012), RED, Vector3(0, 0, -20))

#endregion
#region Eyes

func _sleepy() -> void:
	_bare_eyes()
	for side: float in [-1.0, 1.0]:
		_ball(EYE * Vector3(side, 1, 1) + Vector3(0, 0.018, -0.004), 0.047, Color(0.35, 0.33, 0.4), Vector3(1.05, 0.62, 1), Vector3(0, 0, side * -8.0))
		_ball(EYE * Vector3(side, 1, 1) + Vector3(0, -0.045, 0.01), 0.035, Color(0.45, 0.38, 0.5), Vector3(1, 0.3, 0.6))


func _angry() -> void:
	_bare_eyes()
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.075, 0.09, -0.195), Vector3(0.11, 0.034, 0.035), INK, Vector3(0, side * -16.0, side * 25.0))


func _buttons() -> void:
	for side: float in [-1.0, 1.0]:
		var at := EYE * Vector3(side, 1, 1)
		_tube(at + Vector3(0, 0, -0.012), 0.052, 0.052, 0.018, [RED, Color(0.15, 0.4, 0.9)][int(side > 0.0)], Vector3(90, 0, 0))
		_ring(at + Vector3(0, 0, -0.02), 0.045, 0.009, [RED, Color(0.15, 0.4, 0.9)][int(side > 0.0)].lightened(0.25), Vector3(90, 0, 0))
		for hole in 4:
			_ball(at + Vector3((hole % 2 - 0.5) * 0.03, (hole / 2 - 0.5) * 0.03, -0.022), 0.008, INK)


func _lashes() -> void:
	_bare_eyes()
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var angle := lerpf(0.35, 1.75, i / 3.0)
			var way := Vector3(cos(angle) * side, sin(angle), -0.35)
			_line([EYE * Vector3(side, 1, 1) + way * 0.035, EYE * Vector3(side, 1, 1) + way * 0.075 + Vector3(0, 0.008, 0)], 0.007, INK, 0.003)
		_ball(EYE * Vector3(side, 1, 1) + Vector3(-0.012, 0.015, -0.034), 0.01, WHITE)


func _googly() -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.08, 0.05, -0.172)
		_ball(at, 0.072, WHITE)
		_ball(at + (Vector3(-0.022, -0.026, -0.058) if side > 0.0 else Vector3(-0.02, 0.026, -0.058)), 0.032, INK, Vector3(1, 1, 0.5))


func _crossed() -> void:
	for side: float in [-1.0, 1.0]:
		for lean: float in [-45.0, 45.0]:
			_box(EYE * Vector3(side, 1, 1) + Vector3(0, 0, -0.012), Vector3(0.1, 0.022, 0.022), INK, Vector3(0, side * -20.0, lean))


func _shades() -> void:
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.08, 0.035, -0.2), Vector3(0.125, 0.08, 0.02), INK, Vector3(0, side * -14.0, 0))
		_box(Vector3(side * 0.095, 0.05, -0.212), Vector3(0.05, 0.012, 0.004), Color(0.4, 0.5, 0.7), Vector3(0, side * -14.0, 25))
		# From the edge of the glass back to the ear, just clear of the head.
		_box(Vector3(side * 0.173, 0.056, -0.106), Vector3(0.014, 0.022, 0.178), INK, Vector3(0, side * 21.0, 0))
	_box(Vector3(0, 0.06, -0.205), Vector3(0.07, 0.016, 0.016), INK)


func _cyclops() -> void:
	_ball(Vector3(0, 0.04, -0.15), 0.1, WHITE)
	_ball(Vector3(0, 0.035, -0.225), 0.052, Color(0.2, 0.65, 0.95), Vector3(1, 1, 0.55))
	_ball(Vector3(0, 0.035, -0.245), 0.027, INK, Vector3(1, 1, 0.5))
	_ball(Vector3(-0.018, 0.055, -0.252), 0.01, WHITE)


func _hearts() -> void:
	for side: float in [-1.0, 1.0]:
		_cutout(_heart(0.06), Vector3(side * 0.08, 0.04, -0.195), 0.03, Color(1.0, 0.15, 0.35), Vector3(0, side * -16.0, side * -8.0))


func _monocle() -> void:
	_bare_eyes()
	_ring(EYE + Vector3(0, 0, -0.022), 0.058, 0.009, GOLD, Vector3(90, 0, 0))
	_line([Vector3(0.13, 0.02, -0.185), Vector3(0.165, -0.06, -0.16), Vector3(0.17, -0.14, -0.13), Vector3(0.14, -0.22, -0.13)], 0.005, GOLD)
	_box(Vector3(0.075, 0.115, -0.185), Vector3(0.09, 0.02, 0.025), INK, Vector3(0, -16, 12))


func _stars() -> void:
	for side: float in [-1.0, 1.0]:
		_cutout(_star(0.09), Vector3(side * 0.08, 0.04, -0.19), 0.03, INK, Vector3(0, side * -16.0, side * 10.0))
		_cutout(_star(0.062), Vector3(side * 0.08, 0.04, -0.2), 0.03, GOLD.lightened(0.35), Vector3(0, side * -16.0, side * 10.0))

#endregion
#region Mouths

## Bent up at the ends for a smile, down for a frown.
func _bend(wide: float, bend: float, at := -0.085, thick := 0.011, color := INK) -> void:
	var points := []
	for i in 9:
		var x := (i / 4.0 - 1.0) * wide
		points.append(_face(x, at + bend * pow(x / wide, 2), 0.004))
	_line(points, thick, color)


## A mouth wide open, flat along the top.
func _open(wide: float, deep: float, color: Color, out: float) -> void:
	var outline := PackedVector2Array()
	for i in 13:
		var angle := PI + i * PI / 12.0
		outline.append(Vector2(cos(angle) * wide, sin(angle) * deep))
	_cutout(outline, Vector3(0, -0.05, -0.178 - out), 0.06, color, Vector3(-16, 0, 0))


func _smile() -> void:
	_bend(0.075, 0.045, -0.1)


func _frown() -> void:
	_bend(0.07, -0.04, -0.065)


func _gasp() -> void:
	_ball(_face(0, -0.09, -0.004), 0.048, Color(0.95, 0.5, 0.5), Vector3(1, 1.2, 0.35), Vector3(-25, 0, 0))
	_ball(_face(0, -0.09, 0.003), 0.038, INK, Vector3(1, 1.2, 0.4), Vector3(-25, 0, 0))


func _tongue() -> void:
	_bend(0.07, 0.035, -0.09)
	_line([_face(0.02, -0.092, 0.0), _face(0.024, -0.115, 0.028), _face(0.026, -0.155, 0.055)], 0.026, Color(1.0, 0.4, 0.5), 0.03)


func _buck() -> void:
	_bend(0.065, 0.02, -0.085)
	for side: float in [-1.0, 1.0]:
		_box(_face(side * 0.019, -0.112, 0.012), Vector3(0.034, 0.055, 0.014), WHITE, Vector3(-18, 0, 0))


func _lips() -> void:
	var red := Color(0.95, 0.1, 0.2)
	for side: float in [-1.0, 1.0]:
		_ball(_face(side * 0.024, -0.07, 0.006), 0.034, red, Vector3(1.15, 0.6, 0.7), Vector3(0, 0, side * -18.0))
	_ball(_face(0, -0.1, 0.006), 0.042, red.darkened(0.08), Vector3(1.2, 0.55, 0.7))


func _grin() -> void:
	_teeth(WHITE)


func _teeth(color: Color) -> void:
	_open(0.1, 0.085, INK, 0.0)
	for i in 6:
		_box(Vector3((i - 2.5) * 0.029, -0.063, -0.212), Vector3(0.026, 0.03, 0.012), color, Vector3(-16, 0, 0))
	for i in 4:
		_box(Vector3((i - 1.5) * 0.029, -0.115, -0.198), Vector3(0.026, 0.022, 0.012), color, Vector3(-16, 0, 0))


func _fangs() -> void:
	_bend(0.08, 0.02, -0.08)
	for side: float in [-1.0, 1.0]:
		_tube(_face(side * 0.045, -0.105, 0.01), 0.015, 0.0, 0.055, WHITE)


func _gum() -> void:
	_ball(_face(0, -0.08, 0.075), 0.085, Color(1.0, 0.45, 0.7))
	_ball(_face(-0.03, -0.045, 0.135), 0.014, WHITE)


func _stitches() -> void:
	_bend(0.09, 0.012, -0.085, 0.007)
	for i in 6:
		var x := (i - 2.5) * 0.032
		_line([_face(x, -0.105, 0.006), _face(x, -0.06, 0.006)], 0.005, INK)


func _gold() -> void:
	_teeth(GOLD)
	_cutout(_star(0.024), Vector3(0.05, -0.055, -0.226), 0.008, WHITE)

#endregion
#region Whiskers

func _pencil() -> void:
	for side: float in [-1.0, 1.0]:
		_line([_face(side * 0.012, -0.04, 0.006), _face(side * 0.045, -0.046, 0.006), _face(side * 0.075, -0.056, 0.005)], 0.009, INK, 0.003)


func _goatee() -> void:
	var brown := Color(0.25, 0.14, 0.08)
	_ball(_face(0, -0.15, -0.005), 0.042, brown, Vector3(1, 1.5, 0.8), Vector3(20, 0, 0))
	for side: float in [-1.0, 1.0]:
		_ball(_face(side * 0.028, -0.045, 0.004), 0.022, brown, Vector3(1.5, 0.6, 0.6), Vector3(0, 0, side * -12.0))


func _walrus() -> void:
	var grey := Color(0.5, 0.33, 0.18)
	for side: float in [-1.0, 1.0]:
		_line([_face(side * 0.02, -0.04, 0.014), _face(side * 0.055, -0.055, 0.016), _face(side * 0.085, -0.095, 0.014), _face(side * 0.092, -0.135, 0.014)], 0.036, grey, 0.012)


func _handlebar() -> void:
	for side: float in [-1.0, 1.0]:
		_line([_face(side * 0.01, -0.04, 0.012), _face(side * 0.05, -0.055, 0.014), Vector3(side * 0.1, -0.06, -0.185), Vector3(side * 0.145, -0.04, -0.185), Vector3(side * 0.165, 0.0, -0.185), Vector3(side * 0.145, 0.025, -0.185), Vector3(side * 0.125, 0.01, -0.185)], 0.023, INK, 0.006)


func _beard() -> void:
	var red := Color(0.7, 0.3, 0.1)
	for row in 3:
		for i in 7 - row:
			var angle := lerpf(-1.25, 1.25, i / (6.0 - row))
			var down := -0.1 - row * 0.05
			var out := sqrt(maxf(0.045 - down * down, 0.004))
			_ball(Vector3(sin(angle) * out, down, -cos(angle) * out - 0.01), 0.052, red.darkened(0.07 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		_ball(_face(side * 0.035, -0.045, 0.006), 0.028, red, Vector3(1.5, 0.6, 0.6), Vector3(0, 0, side * -12.0))
		_ball(Vector3(side * 0.18, -0.04, -0.075), 0.045, red)


func _wizard() -> void:
	for i in 5:
		var side := (i - 2.0) * 0.045
		_line([Vector3(side * 1.6, -0.115, -0.15), Vector3(side * 1.6, -0.22, -0.235), Vector3(side, -0.34, -0.25), Vector3(side * 0.3, -0.5 + absf(side) * 1.2, -0.25)], 0.05, WHITE.darkened(0.05 * (i % 2)), 0.012)
	for side: float in [-1.0, 1.0]:
		_line([_face(side * 0.012, -0.04, 0.012), _face(side * 0.06, -0.055, 0.02), Vector3(side * 0.12, -0.13, -0.21), Vector3(side * 0.135, -0.21, -0.22)], 0.024, WHITE, 0.006)

#endregion
#region Jackets

## A plate in front, one behind, and what holds them together.
func _plates() -> void:
	var olive := Color(0.36, 0.38, 0.24)
	for turn: float in [0.0, PI]:
		_wrap([[-0.16, 0.235], [0.14, 0.235], [0.19, 0.21]], turn - 0.8, turn + 0.8, olive)
		_wrap([[-0.12, 0.237], [-0.11, 0.252], [0.11, 0.252], [0.13, 0.237]], turn - 0.6, turn + 0.6, olive.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		_line([Vector3(side * 0.12, 0.16, -0.19), Vector3(side * 0.13, 0.25, -0.14), Vector3(side * 0.135, 0.285, 0.0), Vector3(side * 0.13, 0.25, 0.14), Vector3(side * 0.12, 0.16, 0.19)], 0.026, olive.darkened(0.4))
	for y: float in [-0.13, -0.02]:
		_wrap([[y, 0.231], [y + 0.05, 0.231]], 0.0, TAU, olive.darkened(0.45))
	for i in 3:
		var at := i * 0.42 - 0.42
		_box(Vector3(sin(at) * 0.268, -0.07, -cos(at) * 0.268), Vector3(0.09, 0.1, 0.045), olive.darkened(0.1), Vector3(0, -rad_to_deg(at), 0))
		_box(Vector3(sin(at) * 0.27, -0.03, -cos(at) * 0.27), Vector3(0.094, 0.035, 0.05), olive.darkened(0.35), Vector3(0, -rad_to_deg(at), 0))
	# Flatter than the dummy it is for, as nobody is in it.
	for i in _points.size():
		_points[i].z *= 0.62


func _coat(length := -0.16, flare := 0.236) -> Array:
	return [[length, flare], [0.0, 0.224], [0.12, 0.221], [0.2, 0.208], [0.26, 0.166], [0.3, 0.112]]


## Call this before building the body.
func _sleeves(name: String, color: Color, cuff: Color, is_long := true) -> void:
	_ball(Vector3(0, 0.13, 0), 0.1, color)
	_tube(Vector3(0, 0.02, 0), 0.088, 0.09, 0.22, color)
	if is_long:
		_save(name + "_arm")
		_ball(Vector3(0, 0.14, 0), 0.09, color)
		_tube(Vector3(0, 0.04, 0), 0.086, 0.086, 0.2, color)
		_tube(Vector3(0, -0.055, 0), 0.09, 0.092, 0.035, cuff)
		_save(name + "_forearm")
	else:
		_tube(Vector3(0, -0.085, 0), 0.093, 0.095, 0.02, cuff)
		_save(name + "_arm")


func _hivis() -> void:
	var orange := Color(1.0, 0.45, 0.05)
	_wrap(_coat(), GAP * 0.5, TAU - GAP * 0.5, orange)
	for y: float in [-0.08, 0.05]:
		_wrap([[y, 0.239 if y < 0.0 else 0.229], [y + 0.05, 0.234 if y < 0.0 else 0.227]], GAP * 0.5, TAU - GAP * 0.5, Color(0.9, 0.95, 0.6))
	for side: float in [-1.0, 1.0]:
		_wrap([[0.1, 0.226], [0.2, 0.213], [0.26, 0.171]], side * 1.0 - 0.13 + (TAU if side < 0.0 else 0.0), side * 1.0 + 0.13 + (TAU if side < 0.0 else 0.0), Color(0.9, 0.95, 0.6))


func _denim() -> void:
	var blue := Color(0.2, 0.36, 0.62)
	_sleeves("denim", blue, blue.darkened(0.25))
	_wrap(_coat(-0.1, 0.228), GAP, TAU - GAP, blue)
	_wrap([[-0.115, 0.232], [-0.075, 0.23]], GAP, TAU - GAP, blue.darkened(0.25))
	for i in 9:
		var angle := lerpf(GAP + 0.1, TAU - GAP - 0.1, i / 8.0)
		_ball(Vector3(sin(angle) * 0.165, 0.27, -cos(angle) * 0.165), 0.045, Color(0.95, 0.9, 0.78))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.165, 0.1, -0.16), Vector3(0.07, 0.06, 0.012), blue.darkened(0.2), Vector3(0, side * -45.0, 0))
		for i in 3:
			_ball(Vector3(side * 0.137, 0.12 - i * 0.075, -0.185), 0.01, GOLD)


func _lab() -> void:
	_sleeves("lab", WHITE, WHITE.darkened(0.12))
	_wrap(_coat(-0.36, 0.29), GAP * 0.8, TAU - GAP * 0.8, WHITE)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.115, 0.2, -0.175), Vector3(0.05, 0.13, 0.014), WHITE.darkened(0.08), Vector3(25, side * -28.0, side * 22.0))
	_box(Vector3(0.165, 0.08, -0.165), Vector3(0.07, 0.06, 0.012), WHITE.darkened(0.12), Vector3(0, -45, 0))
	for i in 3:
		_box(Vector3(0.147 + i * 0.016, 0.12, -0.185 + i * 0.016), Vector3(0.01, 0.05, 0.01), [RED, Color(0.1, 0.3, 0.9), INK][i])


func _hawaiian() -> void:
	var teal := Color(0.05, 0.6, 0.62)
	_sleeves("hawaiian", teal, GOLD, false)
	_wrap(_coat(-0.17, 0.243), GAP * 0.7, TAU - GAP * 0.7, teal)
	for i in 16:
		var angle := GAP + 0.25 + fposmod(i * 2.39996, TAU - GAP * 2.0 - 0.3)
		var y := -0.13 + i * 0.022
		var wide := remap(y, -0.17, 0.0, 0.243, 0.224) + 0.004 if y < 0.0 else 0.226
		var out := Vector3(sin(angle), 0, -cos(angle))
		for petal in 5:
			var around := petal * TAU / 5.0
			_ball(out * wide + Vector3(0, y, 0) + out.cross(Vector3.UP) * cos(around) * 0.022 + Vector3(0, sin(around) * 0.022, 0), 0.015, [Color(1.0, 0.35, 0.5), GOLD, WHITE][i % 3])
		_ball(out * (wide + 0.006) + Vector3(0, y, 0), 0.013, [GOLD, RED, Color(1.0, 0.5, 0.1)][i % 3])


func _puffer() -> void:
	var red := Color(0.9, 0.16, 0.12)
	_save_puffer_sleeves(red)
	for i in 5:
		var y := -0.15 + i * 0.085
		var wide: float = [0.225, 0.222, 0.216, 0.21, 0.185][i]
		_wrap([[y, wide], [y + 0.02, wide + 0.034], [y + 0.055, wide + 0.036], [y + 0.085, wide]], GAP * 0.45, TAU - GAP * 0.45, red)
	_wrap([[0.26, 0.17], [0.29, 0.185], [0.33, 0.18], [0.35, 0.15]], GAP * 0.6, TAU - GAP * 0.6, red.darkened(0.15))


func _save_puffer_sleeves(color: Color) -> void:
	for i in 3:
		_ball(Vector3(0, 0.12 - i * 0.075, 0), 0.115 - i * 0.004, color, Vector3(1, 0.62, 1))
	_save("puffer_arm")
	for i in 3:
		_ball(Vector3(0, 0.13 - i * 0.07, 0), 0.107 - i * 0.004, color, Vector3(1, 0.62, 1))
	_save("puffer_forearm")


func _leather() -> void:
	var black := Color(0.09, 0.085, 0.095)
	_sleeves("leather", black, STEEL)
	_wrap(_coat(-0.13, 0.232), GAP * 0.8, TAU - GAP * 0.8, black)
	_wrap([[-0.15, 0.236], [-0.1, 0.236]], GAP * 0.8, TAU - GAP * 0.8, black.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		var edge := GAP * 0.8
		_line([Vector3(side * sin(edge) * 0.234, -0.13, -cos(edge) * 0.234), Vector3(side * sin(edge) * 0.226, 0.0, -cos(edge) * 0.226), Vector3(side * sin(edge) * 0.224, 0.12, -cos(edge) * 0.224)], 0.007, STEEL)
		_box(Vector3(side * 0.115, 0.2, -0.175), Vector3(0.075, 0.11, 0.014), black.lightened(0.08), Vector3(25, side * -28.0, side * 28.0))
		for i in 3:
			_ball(Vector3(side * (0.13 + i * 0.03), 0.245 - i * 0.012, -0.09 + i * 0.02), 0.012, STEEL)
	_cutout(_star(0.08), Vector3(0, 0.05, 0.232), 0.015, GOLD, Vector3(0, 180, 0))


func _cape() -> void:
	_wrap([[-0.62, 0.42], [-0.35, 0.34], [-0.05, 0.27], [0.15, 0.235], [0.25, 0.19], [0.31, 0.13]], 1.45, TAU - 1.45, RED)
	_wrap([[0.27, 0.172], [0.31, 0.17], [0.36, 0.2]], 0.5, TAU - 0.5, RED.darkened(0.2))
	_ball(Vector3(0, 0.25, -0.17), 0.03, GOLD)


func _tuxedo() -> void:
	var black := Color(0.06, 0.06, 0.075)
	_sleeves("tuxedo", black, WHITE)
	_wrap([[-0.15, 0.207], [0.0, 0.207], [0.12, 0.206], [0.2, 0.192], [0.26, 0.15]], -GAP * 1.1, GAP * 1.1, WHITE)
	_wrap(_coat(-0.17, 0.24), GAP * 0.75, TAU - GAP * 0.75, black)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.112, 0.15, -0.19), Vector3(0.04, 0.2, 0.012), Color(0.2, 0.2, 0.24), Vector3(12, side * -28.0, side * 14.0))
		_ball(Vector3(side * 0.045, 0.245, -0.175), 0.04, RED, Vector3(1.0, 0.75, 0.5), Vector3(0, 0, side * 15.0))
	_ball(Vector3(0, 0.245, -0.18), 0.018, RED.darkened(0.2))
	for i in 3:
		_ball(Vector3(0, 0.15 - i * 0.08, -0.209), 0.01, INK)

#endregion
