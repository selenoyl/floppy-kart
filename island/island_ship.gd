class_name IslandShip
## The ships the teams come from, one on either side of the island. Each has its
## side to the island, and the landing boats hang along that side. All places on
## it are told from its middle, with the bow towards x and the island towards -z.

const PLACES: Array[Vector3] = [Vector3(-330.0, 0.0, -72.0), Vector3(330.0, 0.0, -72.0)]
## How high, and how wide and long it is there.
const HULL := [[-2.0, 0.88, 0.95], [0.35, 0.93, 0.965], [DECK, 1.0, 1.0]]
const NUMBERS: Array[String] = ["07", "12"]
const DECK := 4.4
const HALF := Vector2(66.0, 12.0)
## How many boats hang there, how far apart, and where the middle of the row is.
const BOATS := 6
const APART := 11.2
const ROW_AT := -4.0
## The middle of a boat, from the middle of the ship and from the deck.
const BOAT_OUT := HALF.y + 1.45
const BOAT_DOWN := 0.7
## In the rail, to step over into one.
const GAP := 4.4
## Above the deck.
const ARM_TOP := 4.2
## From the middle of the deck to each plane.
const PLANES_APART := 4.8
## There is no rail from here to the bow, for the planes.
const RUNWAY_FROM := 43.0
const GRAY := Color(0.5, 0.55, 0.6)
const PLANKS := Color(0.68, 0.55, 0.38)


## Whose ship is closest.
static func team_at(at: Vector3) -> int:
	return 0 if at.distance_to(PLACES[0]) < at.distance_to(PLACES[1]) else 1


static func place(team: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2.0 if team else -PI / 2.0), PLACES[team])


## Where people stand when they come aboard.
static func start(team: int, number: int) -> Vector3:
	var column := number % 10
	return place(team) * Vector3((column - 4.5) * 4.6, DECK + 0.1, 0.4 + 1.9 * (number / 10 % 2))


## Whose ship that is on, or -1.
static func ship_at(at: Vector3) -> int:
	for team in 2:
		var here := place(team).affine_inverse() * at
		if absf(here.x) < HALF.x + 1.0 and here.z < HALF.y + 1.0 and here.z > -BOAT_OUT - 2.0 and here.y > DECK - 1.5:
			return team
	return -1


static func is_aboard(at: Vector3) -> bool:
	return ship_at(at) >= 0


static func build(shell: IslandShell, team: int) -> void:
	var gray := shell._paint(GRAY, 0.6)
	var dark := shell._paint(GRAY.darkened(0.25), 0.6)
	var light := shell._paint(GRAY.lightened(0.18), 0.6)
	var here := place(team)
	_build_hull(shell, here, gray, shell._paint(SoccerMatch.COLORS[team].darkened(0.25), 0.7))
	_build_rail(shell, here, dark)
	for i in BOATS:
		_build_davit(shell, here.translated_local(Vector3(boat_at(i), DECK, 0)), dark, light)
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
	for x: float in [-34.0, -46.0]:
		_build_gun(shell, here.translated_local(Vector3(x, DECK, 0)), signf(x), 2.4 if absf(x) < 40.0 else 0.0, gray, dark)
	# Its number, on both sides of the bow.
	for side: float in [-1.0, 1.0]:
		var number := Label3D.new()
		number.text = NUMBERS[team]
		number.font = IslandShell.LILITA
		number.font_size = 256
		number.pixel_size = 0.011
		number.outline_size = 0
		number.modulate = Color(0.95, 0.95, 0.92)
		number.shaded = true
		number.double_sided = false
		# The sides lean in towards the water.
		var lean := HALF.y * (1.0 - HULL[1][1]) / (DECK - HULL[1][0])
		var tilt := atan(lean)
		number.transform = here * Transform3D(Basis(Vector3.UP, PI if side < 0.0 else 0.0) * Basis(Vector3.RIGHT, tilt), Vector3(39.0, 2.7, side * (HALF.y - lean * (DECK - 2.7) + 0.05)))
		shell.add_child(number)
	# Two planes, with the whole bow to take off from.
	for side: float in [-1.0, 1.0]:
		for i in 7:
			shell._box(Vector3(2.6, 0.03, 0.22), here.translated_local(Vector3(33.0 + i * 4.0, DECK + 0.015, side * PLANES_APART)), light, false)
		shell.parking.append([here * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(27.0, DECK + 1.6, side * PLANES_APART)), Level.MOTOR_POOL[4]])
	# Anti-air guns at both ends of the bridge, behind steel.
	for x: float in [18.6, -20.0]:
		var at := here.translated_local(Vector3(x, DECK, 8.2))
		shell.parking.append([at.translated_local(Vector3.UP), Level.MOTOR_POOL[3]])
		for i in 3:
			var turn := Basis(Vector3.UP, (i - 1) * 1.15)
			shell._box(Vector3(3.3, 1.0, 0.14), at * Transform3D(turn, turn * Vector3(0, 0.5, 2.6)), dark)
	for i in BOATS:
		shell.parking.append([here * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(boat_at(i), DECK - BOAT_DOWN, -BOAT_OUT)), IslandShell.BOAT])


## Along the ship.
static func boat_at(number: int) -> float:
	return ROW_AT + (number - (BOATS - 1) / 2.0) * APART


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


static func _build_hull(shell: IslandShell, here: Transform3D, paint: Material, line: Material) -> void:
	var outline := _outline()
	for band in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var corners: Array[Vector3] = []
			for level: Array in [HULL[band], HULL[band + 1]]:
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
		shell._show(tool.commit(), here, paint if band == 1 else line)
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
		if minf(a.x, b.x) > RUNWAY_FROM - 0.1:
			continue
		var pieces := [[a, b]]
		if a.y < 0.0 and b.y < 0.0 and absf(a.y - b.y) < 0.1:
			# Open by the boats.
			pieces = []
			var from := minf(a.x, b.x)
			for boat in BOATS:
				pieces.append([Vector2(from, a.y), Vector2(boat_at(boat) - GAP / 2.0, a.y)])
				from = boat_at(boat) + GAP / 2.0
			pieces.append([Vector2(from, a.y), Vector2(maxf(a.x, b.x), a.y)])
		for piece: Array in pieces:
			var from: Vector2 = piece[0] * 0.985
			var to: Vector2 = piece[1] * 0.985
			var way := to - from
			var place := here * Transform3D(Basis(Vector3.UP, -way.angle()), Vector3((from.x + to.x) / 2.0, DECK + 0.45, (from.y + to.y) / 2.0))
			shell._box(Vector3(way.length() + 0.1, 0.9, 0.16), place, paint)


## Two arms that a boat hangs from. See Davits for the ropes.
static func _build_davit(shell: IslandShell, here: Transform3D, paint: Material, light: Material) -> void:
	for end in Davits.ENDS:
		var foot := Vector3(end, 0, -HALF.y + 1.1)
		var knee := foot + Vector3.UP * (ARM_TOP - 1.3)
		var tip := Vector3(end, ARM_TOP + 0.1, -BOAT_OUT)
		shell._box(Vector3(0.9, 0.24, 0.9), here.translated_local(foot + Vector3.UP * 0.12), light)
		shell._box(Vector3(0.36, knee.y, 0.36), here.translated_local(foot + Vector3.UP * knee.y / 2.0), paint)
		var way := tip - knee
		shell._box(Vector3(0.3, 0.34, way.length() + 0.3), here * Transform3D(Basis.looking_at(way), (knee + tip) / 2.0), paint, false)
		shell._box(Vector3(0.42, 0.46, 0.5), here.translated_local(tip), light, false)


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
