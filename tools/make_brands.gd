extends SceneTree
## Makes the smooth parts of the factory-built karts, in karts/bodies/shells/.
## tools/levels/gen_karts.py puts them together with the rest.
## Run: godot --headless --path . -s tools/make_brands.gd

const OUT := "res://karts/bodies/shells/%s.res"
const AROUND := 24
## How far stripes stand off the paint.
const STRIPE := 0.004
const NOSE := [
		[-1.2, 0, 0.05, -0.1, -0.02], [-1.12, 0, 0.12, -0.12, 0.03], [-0.9, 0, 0.18, -0.12, 0.12], [-0.6, 0, 0.29, -0.12, 0.27], [-0.4, 0, 0.33, -0.12, 0.33]]
const HOOD := [
		[-1.0, 0, 0.44, -0.02, 0.36], [-0.95, 0, 0.47, -0.04, 0.41], [-0.6, 0, 0.48, -0.04, 0.46], [-0.36, 0, 0.48, -0.04, 0.48]]
const BOOT := [
		[-1.24, 0, 0.18, -0.04, 0.1], [-1.18, 0, 0.33, -0.06, 0.2], [-1.0, 0, 0.44, -0.08, 0.29], [-0.75, 0, 0.49, -0.08, 0.36], [-0.5, 0, 0.48, -0.08, 0.45], [-0.34, 0, 0.46, -0.08, 0.52]]
const TUBE := [
		[-0.9, 0, 0.33, -0.12, 0.34], [-0.86, 0, 0.35, -0.13, 0.36], [-0.6, 0, 0.36, -0.13, 0.38], [-0.36, 0, 0.36, -0.13, 0.4]]

var _tool := SurfaceTool.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://karts/bodies/shells")
	# Each ring: how far back, middle, half the width, bottom, top. Then how
	# square it is, 2 being round.
	_loft("dentissimo_nose", 2.6, NOSE)
	_stripes("dentissimo_stripe", 2.6, NOSE, [Vector2(-0.045, 0.045)])
	_loft("dentissimo_tail", 2.4, [
		[0.42, 0, 0.3, -0.1, 0.62], [0.5, 0, 0.3, -0.1, 0.72], [0.62, 0, 0.26, -0.1, 0.68], [0.85, 0, 0.17, -0.06, 0.46], [1.08, 0, 0.09, 0.02, 0.26]])
	_loft("dentissimo_pod", 3.0, [
		[-0.36, 0, 0.1, -0.08, 0.2], [-0.3, 0, 0.14, -0.1, 0.26], [0.1, 0, 0.15, -0.1, 0.28], [0.3, 0, 0.12, -0.1, 0.22], [0.38, 0, 0.07, -0.08, 0.12]])
	_loft("brickwell_hood", 5.0, HOOD)
	_stripes("brickwell_stripes", 5.0, HOOD, [Vector2(-0.18, -0.06), Vector2(0.06, 0.18)])
	_loft("brickwell_fender", 3.6, [
		[-0.4, 0, 0.11, 0.0, 0.12], [-0.3, 0, 0.14, 0.12, 0.26], [-0.12, 0, 0.15, 0.2, 0.36], [0.12, 0, 0.15, 0.2, 0.36], [0.3, 0, 0.14, 0.12, 0.26], [0.4, 0, 0.11, 0.0, 0.12]])
	_loft("ohmy_nose", 2.5, [
		[-1.12, 0, 0.16, 0.0, 0.12], [-1.08, 0, 0.3, -0.06, 0.2], [-0.96, 0, 0.43, -0.1, 0.3], [-0.75, 0, 0.49, -0.11, 0.38], [-0.5, 0, 0.5, -0.11, 0.42], [-0.36, 0, 0.47, -0.11, 0.42]])
	_loft("ohmy_tail", 2.5, [
		[0.4, 0, 0.42, -0.11, 0.78], [0.46, 0, 0.47, -0.11, 0.84], [0.62, 0, 0.48, -0.11, 0.8], [0.84, 0, 0.44, -0.1, 0.6], [1.0, 0, 0.34, -0.06, 0.4], [1.1, 0, 0.18, 0.02, 0.24]])
	_loft("ohmy_side", 2.6, [
		[-0.42, 0, 0.06, -0.08, 0.3], [-0.36, 0, 0.09, -0.11, 0.37], [0.0, 0, 0.1, -0.11, 0.33], [0.4, 0, 0.09, -0.11, 0.42], [0.47, 0, 0.06, -0.08, 0.4]])
	_dome_karts()
	quit()


## Only driven in the Dummy Dome.
func _dome_karts() -> void:
	_loft("boot_toe", 2.3, BOOT)
	_loft("boot_heel", 2.4, [
		[0.4, 0, 0.42, -0.08, 0.76], [0.46, 0, 0.46, -0.08, 0.88], [0.62, 0, 0.47, -0.08, 0.9], [0.84, 0, 0.42, -0.08, 0.76], [1.0, 0, 0.33, -0.08, 0.6], [1.07, 0, 0.2, -0.04, 0.48]])
	_loft("boot_side", 2.6, [
		[-0.42, 0, 0.06, -0.08, 0.42], [-0.34, 0, 0.09, -0.08, 0.46], [0.0, 0, 0.1, -0.08, 0.38], [0.38, 0, 0.09, -0.08, 0.6], [0.47, 0, 0.06, -0.08, 0.7]])
	_loft("boot_sole", 2.6, [
		[-1.28, 0, 0.16, -0.12, -0.02], [-1.2, 0, 0.38, -0.15, 0.0], [-1.0, 0, 0.48, -0.16, 0.0], [-0.6, 0, 0.51, -0.16, 0.0], [0.1, 0, 0.49, -0.16, 0.0], [0.7, 0, 0.5, -0.16, 0.0], [1.0, 0, 0.4, -0.16, 0.0], [1.12, 0, 0.22, -0.13, -0.02]])
	_loft("keeper_nose", 5.0, [
		[-0.98, 0, 0.42, -0.06, 0.3], [-0.92, 0, 0.47, -0.1, 0.38], [-0.6, 0, 0.49, -0.1, 0.44], [-0.36, 0, 0.49, -0.1, 0.46]])
	_loft("keeper_tail", 5.0, [
		[0.4, 0, 0.45, -0.1, 0.82], [0.46, 0, 0.49, -0.1, 0.88], [0.95, 0, 0.49, -0.1, 0.84], [1.04, 0, 0.44, -0.06, 0.78]])
	_loft("whistle_mouth", 4.0, [
		[-1.2, 0, 0.34, 0.04, 0.2], [-1.16, 0, 0.38, 0.0, 0.24], [-1.0, 0, 0.38, -0.02, 0.24], [-0.94, 0, 0.42, -0.06, 0.28], [-0.6, 0, 0.45, -0.1, 0.36], [-0.36, 0, 0.45, -0.1, 0.4]])
	_loft("firework_nose", 2.0, [
		[-1.5, 0, 0.02, 0.1, 0.14], [-1.42, 0, 0.09, 0.03, 0.21], [-1.0, 0, 0.34, -0.12, 0.38], [-0.92, 0, 0.4, -0.14, 0.42], [-0.88, 0, 0.36, -0.13, 0.4]])
	_loft("firework_tube", 2.2, TUBE)
	_loft("firework_tail", 2.2, [
		[0.42, 0, 0.42, -0.14, 0.7], [0.48, 0, 0.44, -0.14, 0.76], [0.7, 0, 0.42, -0.14, 0.68], [1.0, 0, 0.36, -0.1, 0.54], [1.06, 0, 0.33, -0.08, 0.5]])
	_stripes("firework_stripe", 2.2, TUBE, [Vector2(-0.3, -0.14), Vector2(0.14, 0.3)])


func _loft(file: String, squareness: float, rings: Array) -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_smooth_group(0)
	for i in rings.size() - 1:
		for j in AROUND:
			var corners: Array[Vector3] = [_point(rings[i], j, squareness), _point(rings[i + 1], j, squareness), _point(rings[i + 1], j + 1, squareness), _point(rings[i], j + 1, squareness)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				_tool.add_vertex(corners[corner])
	# The ends are flat, with their own edge.
	_tool.set_smooth_group(1)
	for end: int in [0, rings.size() - 1]:
		var middle := Vector3(rings[end][1], (rings[end][3] + rings[end][4]) / 2.0, rings[end][0])
		for j in AROUND:
			var points: Array[Vector3] = [_point(rings[end], j, squareness), _point(rings[end], j + 1, squareness)]
			if end == 0:
				points.reverse()
			for point: Vector3 in [middle, points[1], points[0]]:
				_tool.add_vertex(point)
	_tool.index()
	_tool.generate_normals()
	ResourceSaver.save(_tool.commit(), OUT % file)


## Paint along the top, following every bend. The first ring is the very tip.
func _stripes(file: String, squareness: float, rings: Array, across: Array) -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_smooth_group(0)
	for sides: Vector2 in across:
		for i in range(1, rings.size() - 1):
			for j in 4:
				var left := lerpf(sides.x, sides.y, j / 4.0)
				var right := lerpf(sides.x, sides.y, (j + 1) / 4.0)
				var corners: Array[Vector3] = [_top(rings[i], left, squareness), _top(rings[i], right, squareness), _top(rings[i + 1], right, squareness), _top(rings[i + 1], left, squareness)]
				for corner: int in [0, 1, 2, 0, 2, 3]:
					_tool.add_vertex(corners[corner])
	_tool.index()
	_tool.generate_normals()
	ResourceSaver.save(_tool.commit(), OUT % file)


## The top of a ring this far from the middle.
func _top(ring: Array, x: float, squareness: float) -> Vector3:
	for j in AROUND / 4:
		var outer := _point(ring, j, squareness)
		var inner := _point(ring, j + 1, squareness)
		if absf(x) >= inner.x and absf(x) <= outer.x:
			return Vector3(x, remap(absf(x), inner.x, outer.x, inner.y, outer.y) + STRIPE, ring[0])
	return Vector3(x, ring[4] + STRIPE, ring[0])


func _point(ring: Array, number: int, squareness: float) -> Vector3:
	var angle := posmod(number, AROUND) * TAU / AROUND
	var x := signf(cos(angle)) * pow(absf(cos(angle)), 2.0 / squareness)
	var y := signf(sin(angle)) * pow(absf(sin(angle)), 2.0 / squareness)
	return Vector3(ring[1] + x * ring[2], (ring[3] + ring[4]) / 2.0 + y * (ring[4] - ring[3]) / 2.0, ring[0])
