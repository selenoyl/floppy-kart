class_name IslandShip
## The ship the attackers come from. It lies outside the lagoon with its side to
## the island, and has a slipway for every two boats.

const AT := Vector3(0.0, 0.0, 226.0)
const DECK := 4.4
const HALF := Vector2(66.0, 12.0)
const RAMPS := 5
const RAMP := Vector3(8.8, 0.4, 14.5)
## From one slipway to the next.
const APART := 11.2
const GRAY := Color(0.5, 0.55, 0.6)
const LINE := Color(0.62, 0.22, 0.18)
const PLANKS := Color(0.68, 0.55, 0.38)


## Where people stand when they come aboard. The island is towards -z.
static func start(number: int) -> Vector3:
	var column := number % 10
	return AT + Vector3((column - 4.5) * 4.6, DECK + 0.1, 0.4 + 1.9 * (number / 10 % 2))


static func is_aboard(at: Vector3) -> bool:
	return absf(at.x - AT.x) < HALF.x + 1.0 and absf(at.z - AT.z) < HALF.y + 1.0 and at.y > DECK - 1.5


static func build(shell: IslandShell) -> void:
	var gray := shell._paint(GRAY, 0.6)
	var dark := shell._paint(GRAY.darkened(0.25), 0.6)
	var light := shell._paint(GRAY.lightened(0.18), 0.6)
	var here := Transform3D(Basis.IDENTITY, AT)
	_build_hull(shell, here, gray)
	_build_rail(shell, here, dark)
	for i in RAMPS:
		_build_ramp(shell, here.translated_local(Vector3((i - (RAMPS - 1) / 2.0) * APART, DECK, -HALF.y)), dark, light)
	# The bridge, on the far side of the deck.
	for part: Array in [
		[Vector3(30.0, 3.2, 7.0), Vector3(0, 1.6, 7.6), gray], [Vector3(20.0, 2.8, 6.0), Vector3(-2.0, 4.6, 7.8), light],
		[Vector3(9.0, 3.0, 5.4), Vector3(-5.0, 7.5, 7.8), gray], [Vector3(10.6, 0.3, 6.6), Vector3(-5.0, 9.1, 7.6), dark],
		[Vector3(4.0, 2.0, 3.4), Vector3(-5.0, 10.2, 7.8), light],
	]:
		shell._box(part[0], here.translated_local(part[1] + Vector3.UP * DECK), part[2])
	var glass := shell._paint(Color(0.12, 0.2, 0.26), 0.2)
	for i in 7:
		shell._box(Vector3(0.95, 0.8, 0.12), here.translated_local(Vector3(-8.6 + i * 1.2, DECK + 8.1, 5.06)), glass, false)
	for i in 9:
		shell._tube(0.34, 0.12, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-12.0 + i * 3.0, DECK + 1.9, 4.08)), glass, -1.0, 12)
	var funnel := shell._paint(GRAY.darkened(0.1), 0.6)
	for x: float in [2.6, 7.0]:
		shell._tube(1.5, 6.4, here * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(x, DECK + 8.8, 7.8)), funnel, 1.35, 16)
		shell._tube(1.46, 0.8, here * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(x - 0.38, DECK + 12.0, 7.8)), shell._paint(Color(0.13, 0.13, 0.14)), 1.42, 16)
		var pipe := CylinderShape3D.new()
		pipe.radius = 1.5
		pipe.height = 6.6
		shell._solid(pipe, here.translated_local(Vector3(x, DECK + 8.8, 7.8)))
	shell._tube(0.16, 9.0, here.translated_local(Vector3(-5.0, DECK + 15.6, 8.6)), dark, 0.09, 8)
	shell._box(Vector3(5.0, 0.12, 0.12), here.translated_local(Vector3(-5.0, DECK + 17.0, 8.6)), dark, false)
	shell._box(Vector3(3.4, 0.12, 0.12), here.translated_local(Vector3(-5.0, DECK + 18.4, 8.6)), dark, false)
	for x: float in [34.0, 46.0, -34.0, -46.0]:
		_build_gun(shell, here.translated_local(Vector3(x, DECK, 0)), signf(x), 2.4 if absf(x) < 40.0 else 0.0, gray, dark)
	# Its number, on both sides of the bow.
	for side: float in [-1.0, 1.0]:
		var number := Label3D.new()
		number.text = "43"
		number.font = IslandShell.LILITA
		number.font_size = 256
		number.pixel_size = 0.011
		number.outline_size = 0
		number.modulate = Color(0.95, 0.95, 0.92)
		number.shaded = true
		number.double_sided = false
		# The sides lean in towards the water.
		var tilt := atan2(HALF.y * 0.12, DECK + 2.0)
		number.transform = here * Transform3D(Basis(Vector3.UP, PI if side < 0.0 else 0.0) * Basis(Vector3.RIGHT, tilt), Vector3(39.0, 2.7, side * (HALF.y * (1.0 - 0.12 * (DECK - 2.7) / (DECK + 2.0)) + 0.03)))
		shell.add_child(number)
	# Two planes at the back, up on something to get them over the rail.
	for side: float in [-1.0, 1.0]:
		var stand := here.translated_local(Vector3(-55.6, DECK + 0.55, side * 6.6))
		shell._box(Vector3(13.8, 1.1, 2.9), stand, dark)
		for edge: float in [-1.0, 1.0]:
			shell._box(Vector3(13.8, 0.06, 0.2), stand.translated_local(Vector3(0, 0.57, edge * 1.25)), light, false)
		shell._block(stand.origin, Vector2(6.9, 1.5))
		shell.parking.append([Transform3D(Basis(Vector3.UP, PI / 2.0), here * Vector3(-52.6, DECK + 2.4, side * 6.6)), Level.MOTOR_POOL[4]])
	for i in RAMPS * 2:
		var at := here * Vector3((i - (RAMPS * 2 - 1) / 2.0) * APART / 2.0, DECK + 1.0, -6.4)
		# Two to a slipway.
		at.x += 0.55 * (1.0 if i % 2 == 0 else -1.0)
		shell.parking.append([Transform3D(Basis.IDENTITY, at), IslandShell.BOAT])


## Seen from above: pointed at the front, round at the back.
static func _outline() -> PackedVector2Array:
	var found := PackedVector2Array()
	for side: float in [1.0, -1.0]:
		var points: Array[Vector2] = [Vector2(-HALF.x, 5.0), Vector2(-HALF.x + 5.0, 9.6), Vector2(-HALF.x + 15.0, HALF.y), Vector2(43.0, HALF.y), Vector2(53.0, 8.8), Vector2(61.0, 4.0), Vector2(HALF.x, 0.0)]
		if side < 0.0:
			points.reverse()
			points.remove_at(0)
		for point in points:
			found.append(Vector2(point.x, point.y * side))
	return found


static func _build_hull(shell: IslandShell, here: Transform3D, paint: Material) -> void:
	var outline := _outline()
	var bands := [[-2.0, 0.88, 0.95], [0.35, 0.93, 0.965], [DECK, 1.0, 1.0]]
	for band in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var corners: Array[Vector3] = []
			for level: Array in [bands[band], bands[band + 1]]:
				for point: Vector2 in [a, b]:
					corners.append(Vector3(point.x * level[2], level[0], point.y * level[1]))
			var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
			if normal.dot(Vector3((a.x + b.x) * 0.1, 0, a.y + b.y)) < 0.0:
				normal = -normal
			var order := [0, 1, 2, 1, 3, 2]
			if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
				order = [0, 2, 1, 1, 2, 3]
			for number: int in order:
				tool.set_normal(normal)
				tool.add_vertex(corners[number])
		shell._show(tool.commit(), here, paint if band == 1 else shell._paint(LINE, 0.7))
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := Geometry2D.triangulate_polygon(outline)
	for i in range(0, order.size(), 3):
		var corners := [outline[order[i]], outline[order[i + 1]], outline[order[i + 2]]]
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]) < 0.0:
			corners.reverse()
		for corner: Vector2 in corners:
			top.set_normal(Vector3.UP)
			top.add_vertex(Vector3(corner.x, DECK, corner.y))
	shell._show(top.commit(), here, shell._paint(PLANKS, 0.9))
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for point in outline:
		points.append(Vector3(point.x, DECK, point.y))
		points.append(Vector3(point.x * 0.95, -2.0, point.y * 0.88))
	shape.points = points
	shell._solid(shape, here)


static func _build_rail(shell: IslandShell, here: Transform3D, paint: Material) -> void:
	var outline := _outline()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var pieces := [[a, b]]
		if a.y < 0.0 and b.y < 0.0 and absf(a.y - b.y) < 0.1:
			# Open at the slipways.
			var edge := (RAMPS - 1) / 2.0 * APART + RAMP.x / 2.0
			pieces = [[Vector2(maxf(a.x, b.x), a.y), Vector2(edge, a.y)], [Vector2(-edge, a.y), Vector2(minf(a.x, b.x), a.y)]]
			for gap in RAMPS - 1:
				var middle := (gap - (RAMPS - 2) / 2.0) * APART
				pieces.append([Vector2(middle - (APART - RAMP.x) / 2.0, a.y), Vector2(middle + (APART - RAMP.x) / 2.0, a.y)])
		for piece: Array in pieces:
			var from: Vector2 = piece[0] * 0.985
			var to: Vector2 = piece[1] * 0.985
			var way := to - from
			var place := here * Transform3D(Basis(Vector3.UP, -way.angle()), Vector3((from.x + to.x) / 2.0, DECK + 0.45, (from.y + to.y) / 2.0))
			shell._box(Vector3(way.length() + 0.1, 0.9, 0.16), place, paint)


## From the edge of the deck down into the sea.
static func _build_ramp(shell: IslandShell, here: Transform3D, paint: Material, light: Material) -> void:
	var drop := DECK + 0.9
	var slope := asin(drop / RAMP.z)
	var run := RAMP.z * cos(slope)
	var turn := Basis(Vector3.RIGHT, -slope)
	var middle := Vector3(0, -drop / 2.0, -run / 2.0) - turn.y * RAMP.y / 2.0
	shell._box(RAMP + Vector3(0, 0, 0.3), here * Transform3D(turn, middle), paint)
	for side: float in [-1.0, 1.0]:
		shell._box(Vector3(0.24, 0.5, RAMP.z), here * Transform3D(turn, middle + turn * Vector3(side * (RAMP.x / 2.0 - 0.08), 0.3, 0)), light)
		for share: float in [0.35, 0.65]:
			var top := Vector3(side * (RAMP.x / 2.0 - 0.5), -drop * share - 0.3, -run * share)
			var low := -DECK + IslandGround.BOTTOM
			shell._tube(0.18, top.y - low, here.translated_local(Vector3(top.x, (top.y + low) / 2.0, top.z)), light, -1.0, 8)
	# Something to hold on to for whoever walks back up.
	for i in 12:
		shell._box(Vector3(RAMP.x - 0.6, 0.05, 0.1), here * Transform3D(turn, middle + turn * Vector3(0, RAMP.y / 2.0 + 0.012, (i - 5.5) * 1.15)), light, false)


## Two long barrels each. The inner ones stand higher, to shoot over the others.
static func _build_gun(shell: IslandShell, here: Transform3D, way: float, up: float, gray: Material, dark: Material) -> void:
	shell._tube(4.0, up + 0.6, here.translated_local(Vector3.UP * (up + 0.6) / 2.0), dark, -1.0, 20)
	var stand := CylinderShape3D.new()
	stand.radius = 4.0
	stand.height = up + 0.6
	shell._solid(stand, here.translated_local(Vector3.UP * (up + 0.6) / 2.0))
	shell._box(Vector3(7.0, 2.2, 6.6), here.translated_local(Vector3(-way * 0.6, up + 1.7, 0)), gray)
	shell._box(Vector3(4.0, 0.3, 5.0), here.translated_local(Vector3(-way * 0.9, up + 2.95, 0)), dark)
	for side: float in [-1.0, 1.0]:
		var barrel := here * Transform3D(Basis(Vector3.BACK, way * 0.1 - way * PI / 2.0), Vector3(way * 6.2, up + 2.25, side * 1.5))
		shell._tube(0.36, 8.6, barrel, dark, 0.26, 12)
		shell._tube(0.5, 1.4, barrel.translated_local(Vector3.DOWN * 3.2), gray, -1.0, 12)
