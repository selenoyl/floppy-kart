class_name VehicleShapes
## Cars and trucks, each as one mesh. They stand on their wheels at zero and
## face the way karts do. Paint sits in the corners of the mesh, for
## paint.gdshader: corners without alpha take the color of their own car.

enum Part { PLAIN, HEADLIGHT, TAIL_LIGHT, DRIVER, SIGN, SIGN_BACK }

const OWN := Color(1, 1, 1, 0)
const GLASS := Color(0.012, 0.022, 0.05)
const RUBBER := Color(0.01, 0.012, 0.022)
const DARK := Color(0.028, 0.032, 0.05)
const CHROME := Color(0.62, 0.64, 0.66)
const WHITE := Color(0.86, 0.86, 0.83)
const SKIN := Color(0.95, 0.72, 0.1)
const LAMP := Color(1.0, 0.93, 0.74)
const RED_LAMP := Color(0.95, 0.06, 0.03)
const AMBER := Color(1.0, 0.5, 0.05)
const WHEEL_SIDES := 12

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


static func sedan() -> Mesh:
	var it := VehicleShapes.new()
	it._car_body(4.6, 1.86, 0.32, 0.86)
	it._cabin(0.35, 2.5, 1.5, 1.66, 0.86, 1.42)
	it._lights(4.6, 1.86, 0.66)
	it._four_wheels(1.42, 0.86, 0.34)
	return it._tool.commit()


static func hatch() -> Mesh:
	var it := VehicleShapes.new()
	it._car_body(3.5, 1.72, 0.32, 0.92)
	it._cabin(0.42, 2.4, 1.9, 1.56, 0.92, 1.58)
	it._lights(3.5, 1.72, 0.7)
	it._four_wheels(1.1, 0.8, 0.32)
	return it._tool.commit()


static func pickup() -> Mesh:
	var it := VehicleShapes.new()
	it._car_body(5.3, 2.0, 0.46, 1.06)
	it._cabin(-0.55, 1.9, 1.35, 1.8, 1.06, 1.82)
	for side: float in [-1.0, 1.0]:
		it._box(Vector3(side * 0.93, 1.2, 1.55), Vector3(0.12, 0.3, 2.1), OWN)
	it._box(Vector3(0, 1.2, 2.56), Vector3(1.98, 0.3, 0.12), OWN)
	# Whatever is being moved today.
	it._box(Vector3(-0.35, 1.36, 1.35), Vector3(0.9, 0.62, 1.1), Color(0.42, 0.3, 0.17))
	it._box(Vector3(0.5, 1.28, 1.9), Vector3(0.6, 0.45, 0.6), Color(0.5, 0.36, 0.2))
	it._lights(5.3, 2.0, 0.84)
	it._four_wheels(1.65, 0.92, 0.42)
	return it._tool.commit()


static func van() -> Mesh:
	var it := VehicleShapes.new()
	it._box(Vector3(0, 1.4, 0.55), Vector3(2.05, 2.0, 4.3), OWN, Vector2(0.96, 1.0))
	it._box(Vector3(0, 0.84, -2.15), Vector3(2.05, 0.88, 1.1), OWN)
	it._wedge(Vector3(0, 1.28, -1.6), Vector2(1.98, 1.96), Vector3(1.02, 2.4, 0.0), OWN)
	it._windshield(Vector3(0, 1.78, -2.06), Vector2(1.7, 0.8), 0.42)
	it._box(Vector3(0, 0.46, 0), Vector3(1.95, 0.2, 5.2), DARK)
	for side: float in [-1.0, 1.0]:
		it._box(Vector3(side * 1.0, 1.85, -1.0), Vector3(0.09, 0.62, 0.9), GLASS)
	it._lights(5.4, 2.05, 0.86)
	it._four_wheels(1.72, 0.92, 0.38)
	return it._tool.commit()


static func bus() -> Mesh:
	var it := VehicleShapes.new()
	it._box(Vector3(0, 1.85, 0), Vector3(2.5, 2.7, 11.0), OWN, Vector2(0.96, 1.0))
	it._box(Vector3(0, 0.45, 0), Vector3(2.4, 0.25, 10.7), DARK)
	it._box(Vector3(0, 2.3, 0.4), Vector3(2.53, 0.85, 9.2), GLASS, Vector2(0.985, 1.0))
	it._box(Vector3(0, 1.45, 0), Vector3(2.53, 0.12, 11.03), WHITE)
	for i in 7:
		it._box(Vector3(0, 2.3, -3.5 + i * 1.3), Vector3(2.56, 0.88, 0.13), OWN, Vector2(0.985, 1.0))
	it._windshield(Vector3(0, 2.05, -5.53), Vector2(2.2, 1.25), 0.03)
	it._box(Vector3(0, 2.98, -5.5), Vector3(1.7, 0.3, 0.1), AMBER, Vector2.ONE, Part.HEADLIGHT)
	it._lights(11.04, 2.5, 0.85)
	it._four_wheels(3.6, 1.1, 0.5)
	return it._tool.commit()


## The front of a semi. The trailer hooks on at the back of it.
static func cab() -> Mesh:
	var it := VehicleShapes.new()
	it._box(Vector3(0, 0.75, 1.3), Vector3(1.1, 0.35, 5.0), DARK)
	it._box(Vector3(0, 1.5, -2.3), Vector3(2.0, 1.35, 1.9), OWN, Vector2(0.92, 0.95))
	it._box(Vector3(0, 1.42, -3.28), Vector3(1.45, 1.05, 0.1), CHROME)
	for i in 5:
		it._box(Vector3(0, 1.02 + i * 0.2, -3.34), Vector3(1.3, 0.09, 0.04), DARK)
	it._box(Vector3(0, 0.66, -3.3), Vector3(2.5, 0.42, 0.35), CHROME)
	it._box(Vector3(0, 2.15, -0.25), Vector3(2.4, 2.7, 2.3), OWN, Vector2(0.96, 0.92))
	it._wedge(Vector3(0, 3.5, -0.15), Vector2(2.2, 1.9), Vector3(0.65, 2.0, 0.0), OWN)
	it._windshield(Vector3(0, 2.7, -1.43), Vector2(2.05, 0.95), 0.05)
	for side: float in [-1.0, 1.0]:
		it._box(Vector3(side * 1.2, 2.65, -0.55), Vector3(0.07, 0.8, 1.05), GLASS)
		it._tube(Vector3(side * 1.12, 1.4, 1.12), 0.11, 4.6, CHROME)
		it._tank(Vector3(side * 0.98, 0.8, 0.0), 0.36, 1.4, CHROME)
		it._box(Vector3(side * 0.86, 1.25, -3.27), Vector3(0.34, 0.3, 0.12), LAMP, Vector2.ONE, Part.HEADLIGHT)
		it._box(Vector3(side * 1.0, 1.0, -2.55), Vector3(0.5, 0.14, 1.3), OWN)
		it._box(Vector3(side * 0.7, 3.62, -1.18), Vector3(0.2, 0.12, 0.12), AMBER, Vector2.ONE, Part.HEADLIGHT)
		it._box(Vector3(side * 0.9, 0.85, 3.78), Vector3(0.3, 0.2, 0.08), RED_LAMP, Vector2.ONE, Part.TAIL_LIGHT)
		for along: float in [-2.5, 1.9, 3.0]:
			it._wheel(Vector3(side * 1.0, 0.5, along), 0.5, 0.36)
	it._box(Vector3(0, 3.62, -1.18), Vector3(0.2, 0.12, 0.12), AMBER, Vector2.ONE, Part.HEADLIGHT)
	return it._tool.commit()


static func box_trailer() -> Mesh:
	var it := VehicleShapes.new()
	it._box(Vector3(0, 2.6, 0), Vector3(2.5, 2.8, 11.0), OWN)
	for along: float in [-5.5, 5.5]:
		for side: float in [-1.0, 1.0]:
			it._box(Vector3(side * 1.22, 2.6, along), Vector3(0.12, 2.86, 0.12), CHROME)
	for high: float in [1.22, 3.98]:
		it._box(Vector3(0, high, 0), Vector3(2.56, 0.1, 11.06), CHROME)
	it._sign(1.27, 2.6, Vector2(10.4, 2.6))
	it._sign_back(5.52, 2.6, Vector2(2.2, 2.2))
	it._under_trailer()
	return it._tool.commit()


static func tank_trailer() -> Mesh:
	var it := VehicleShapes.new()
	it._tank(Vector3(0, 2.35, 0), 1.2, 10.6, CHROME, 20)
	for i in 5:
		it._tank(Vector3(0, 2.35, -4.6 + i * 2.3), 1.24, 0.22, OWN, 20)
	it._box(Vector3(0, 3.6, 0), Vector3(0.5, 0.12, 8.0), DARK)
	it._box(Vector3(0, 1.2, 0), Vector3(1.4, 0.3, 10.4), DARK)
	it._under_trailer()
	return it._tool.commit()


func _under_trailer() -> void:
	_box(Vector3(0, 1.02, 0.0), Vector3(1.1, 0.3, 10.6), DARK)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.95, 0.6, -2.4), Vector3(0.14, 0.9, 0.14), DARK)
		_box(Vector3(side * 0.95, 0.98, 5.5), Vector3(0.36, 0.2, 0.1), RED_LAMP, Vector2.ONE, Part.TAIL_LIGHT)
		_box(Vector3(side * 0.9, 0.55, 5.46), Vector3(0.1, 0.8, 0.1), CHROME)
		for along: float in [3.0, 4.15]:
			_wheel(Vector3(side * 1.0, 0.5, along), 0.5, 0.42)
	_box(Vector3(0, 0.3, 5.46), Vector3(2.3, 0.16, 0.12), CHROME)


## The lower half of a car, a little narrower at the top.
func _car_body(long: float, wide: float, low: float, high: float) -> void:
	var tall := high - low
	_box(Vector3(0, low + tall * 0.62, 0), Vector3(wide, tall * 0.76, long), OWN, Vector2(0.94, 0.96))
	_box(Vector3(0, low + tall * 0.2, 0), Vector3(wide * 0.98, tall * 0.4, long * 1.01), DARK)
	_box(Vector3(0, low - 0.02, 0), Vector3(wide * 0.8, 0.12, long * 0.9), DARK)


## The upper half, from the bottom and top length, with glass on all sides.
func _cabin(middle: float, long: float, top_long: float, wide: float, low: float, high: float) -> void:
	var shrink := Vector2(0.86, top_long / long)
	var size := Vector3(wide, high - low, long)
	var at := Vector3(0, (low + high) / 2.0, middle)
	_box(at, size, GLASS, shrink)
	_box(Vector3(0, high + 0.02, middle), Vector3(wide * 0.88, 0.06, top_long * 1.03), OWN)
	# Posts between the windows.
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(0, 0, 0.05), Vector3(wide * 1.012, high - low, 0.12), OWN, Vector2(0.86, 1.0))
		var slant := (long - top_long) / 2.0
		for end: float in [-1.0, 1.0]:
			_bar(Vector3(side * wide * 0.495, low, middle + end * long * 0.495), Vector3(side * wide * 0.43, high, middle + end * (long * 0.495 - slant)), 0.09, OWN)
	_driver(Vector3(-wide * 0.2, lerpf(low, high, 0.55), middle - long / 2.0 + (long - top_long) * 0.26), 0.17)


## A plane of glass that leans back by so many metres, with somebody behind it.
func _windshield(at: Vector3, size: Vector2, lean: float) -> void:
	var x := size.x / 2.0
	var y := size.y / 2.0
	_quad([
		at + Vector3(x, -y, -lean / 2.0), at + Vector3(x, y, lean / 2.0),
		at + Vector3(-x, y, lean / 2.0), at + Vector3(-x, -y, -lean / 2.0),
	], GLASS, 0.15, Part.PLAIN)
	_driver(at + Vector3(-size.x * 0.24, -0.08, 0.02), minf(size.y * 0.24, 0.26))


## A round yellow face and two black eyes, half through the glass.
func _driver(at: Vector3, size: float) -> void:
	_ball(at, Vector3(size, size * 1.12, size * 0.6), SKIN)
	for side: float in [-1.0, 1.0]:
		_ball(at + Vector3(side * size * 0.4, size * 0.2, -size * 0.52), Vector3.ONE * size * 0.17, RUBBER)


func _ball(at: Vector3, size: Vector3, color: Color) -> void:
	const ROUND := 8
	const RINGS := 5
	for i in RINGS:
		for j in ROUND:
			var spots: Array[Vector3] = []
			for step: Vector2 in [Vector2(j, i), Vector2(j + 1, i), Vector2(j + 1, i + 1), Vector2(j, i + 1)]:
				var turn := step.x * TAU / ROUND
				var down := step.y * PI / RINGS
				spots.append(at + Vector3(sin(down) * cos(turn), cos(down), sin(down) * sin(turn)) * size)
			_quad(spots, color, 0.6, Part.DRIVER, at)


func _lights(long: float, wide: float, high: float) -> void:
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * wide * 0.36, high, -long / 2.0), Vector3(wide * 0.19, 0.17, 0.1), LAMP, Vector2.ONE, Part.HEADLIGHT)
		_box(Vector3(side * wide * 0.38, high + 0.03, long / 2.0), Vector3(wide * 0.17, 0.16, 0.1), RED_LAMP, Vector2.ONE, Part.TAIL_LIGHT)
	_box(Vector3(0, high - 0.1, -long / 2.0), Vector3(wide * 0.42, 0.2, 0.08), DARK)
	_box(Vector3(0, high - 0.08, long / 2.0), Vector3(0.5, 0.14, 0.09), WHITE)


func _four_wheels(along: float, aside: float, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_wheel(Vector3(side * aside, size, end * along), size, 0.24)


func _wheel(at: Vector3, size: float, wide: float) -> void:
	_round(at, size, wide, RUBBER, WHEEL_SIDES, Vector3.RIGHT, Vector3.UP)
	_round(at, size * 0.55, wide + 0.03, CHROME, 8, Vector3.RIGHT, Vector3.UP)


## Along the car, and upright.
func _tank(at: Vector3, size: float, long: float, color: Color, sides := 12) -> void:
	_round(at, size, long, color, sides, Vector3.BACK, Vector3.UP)


func _tube(at: Vector3, size: float, tall: float, color: Color) -> void:
	_round(at + Vector3.UP * tall / 2.0 - Vector3.UP * 0.6, size, tall, color, 8, Vector3.UP, Vector3.BACK)


## A cylinder with both its ends.
func _round(at: Vector3, size: float, long: float, color: Color, sides: int, axis: Vector3, up: Vector3) -> void:
	var across := axis.cross(up)
	var half := axis * long / 2.0
	for i in sides:
		var a := i * TAU / sides
		var b := (i + 1) * TAU / sides
		var first := (up * cos(a) + across * sin(a)) * size
		var second := (up * cos(b) + across * sin(b)) * size
		_quad([at - half + first, at - half + second, at + half + second, at + half + first], color, 0.45, Part.PLAIN, at)
		for end: float in [-1.0, 1.0]:
			_three([at + half * end, at + half * end + first, at + half * end + second], color, axis * end)


func _bar(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var way := (to - from).normalized()
	var x := way.cross(Vector3.BACK).normalized() * wide / 2.0
	var z := x.cross(way).normalized() * wide / 2.0
	var middle := (from + to) / 2.0
	var rim := [x + z, x - z, -x - z, -x + z]
	for i in 4:
		var next: Vector3 = rim[(i + 1) % 4]
		_quad([from + rim[i], from + next, to + next, to + rim[i]], color, 0.4, Part.PLAIN, middle)


## A box. Its top is smaller by these shares, across and along.
func _box(at: Vector3, size: Vector3, color: Color, top := Vector2.ONE, part := Part.PLAIN) -> void:
	var half := size / 2.0
	var spot := func(x: float, y: float, z: float) -> Vector3:
		var share := top if y > 0.0 else Vector2.ONE
		return at + Vector3(x * half.x * share.x, y * half.y, z * half.z * share.y)
	var gloss := 0.12 if color == GLASS else 0.35 if color == OWN else 0.7
	for face: Array in [
		[[1, -1, -1], [1, 1, -1], [1, 1, 1], [1, -1, 1]], [[-1, -1, 1], [-1, 1, 1], [-1, 1, -1], [-1, -1, -1]],
		[[-1, 1, -1], [-1, 1, 1], [1, 1, 1], [1, 1, -1]], [[-1, -1, 1], [-1, -1, -1], [1, -1, -1], [1, -1, 1]],
		[[-1, -1, -1], [-1, 1, -1], [1, 1, -1], [1, -1, -1]], [[1, -1, 1], [1, 1, 1], [-1, 1, 1], [-1, -1, 1]],
	]:
		var spots: Array[Vector3] = []
		for corner: Array in face:
			spots.append(spot.call(corner[0], corner[1], corner[2]))
		_quad(spots, color, gloss, part, at)


## A slope that rises towards the back, closed on every side. Size is its width
## at the bottom and the top, shape its height and length.
func _wedge(at: Vector3, wide: Vector2, shape: Vector3, color: Color) -> void:
	var low := wide.x / 2.0
	var high := wide.y / 2.0
	var front := at + Vector3(0, 0, -shape.y / 2.0)
	var back := at + Vector3(0, 0, shape.y / 2.0)
	var top := back + Vector3(0, shape.x, 0)
	var middle := at + Vector3(0, shape.x / 3.0, shape.y / 6.0)
	var x := Vector3.RIGHT
	_quad([front - x * low, top - x * high, top + x * high, front + x * low], color, 0.35, Part.PLAIN, middle)
	_quad([back - x * low, top - x * high, top + x * high, back + x * low], color, 0.35, Part.PLAIN, middle)
	_quad([front - x * low, back - x * low, back + x * low, front + x * low], color, 0.35, Part.PLAIN, middle)
	for side: float in [-1.0, 1.0]:
		_three([front + x * low * side, back + x * low * side, top + x * high * side], color, x * side)


## The words on both long sides, readable from either.
func _sign(aside: float, high: float, size: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var spots: Array[Vector3] = []
		for corner: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]:
			spots.append(Vector3(side * aside, high + (0.5 - corner.y) * size.y, -side * (corner.x - 0.5) * size.x))
		_quad(spots, OWN, 0.45, Part.SIGN, Vector3(0, high, 0), true)


func _sign_back(back: float, high: float, size: Vector2) -> void:
	var spots: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]:
		spots.append(Vector3((corner.x - 0.5) * size.x, high + (0.5 - corner.y) * size.y, back))
	_quad(spots, OWN, 0.45, Part.SIGN_BACK, Vector3(0, high, 0), true)


## Always faces away from the inside, whichever way round the corners are.
func _quad(spots: Array[Vector3], color: Color, gloss: float, part: Part, inside := Vector3.INF, has_words := false) -> void:
	var normal := (spots[2] - spots[0]).cross(spots[1] - spots[0])
	if normal.length() < 0.000001:
		normal = (spots[3] - spots[0]).cross(spots[2] - spots[0])
	normal = normal.normalized()
	var order := [0, 1, 2, 0, 2, 3]
	if inside != Vector3.INF and normal.dot((spots[0] + spots[2]) / 2.0 - inside) < 0.0:
		normal = -normal
		order.reverse()
	var words: Array[Vector2] = [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
	for i: int in order:
		_tool.set_normal(normal)
		_tool.set_color(color)
		_tool.set_uv(Vector2(part, gloss))
		_tool.set_uv2(words[i] if has_words else Vector2.ZERO)
		_tool.add_vertex(spots[i])


func _three(spots: Array[Vector3], color: Color, out: Vector3) -> void:
	var normal := (spots[2] - spots[0]).cross(spots[1] - spots[0]).normalized()
	var order := [0, 1, 2]
	if normal.dot(out) < 0.0:
		normal = -normal
		order.reverse()
	for i: int in order:
		_tool.set_normal(normal)
		_tool.set_color(color)
		_tool.set_uv(Vector2(Part.PLAIN, 0.6))
		_tool.set_uv2(Vector2.ZERO)
		_tool.add_vertex(spots[i])
