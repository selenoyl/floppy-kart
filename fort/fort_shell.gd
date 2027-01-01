class_name FortShell
extends Builder
## A fort in a scrapyard: a ring of shipping containers around a tank of oil,
## with three gates and a lane between walls of crushed cars to each of them.
## The ground is flat all over, at a height of 0.

## As on any shipping container, more or less.
const BOX := Vector3(6.0, 2.6, 2.5)
## Half of what is inside the ring, and where the middle of it runs.
const YARD := Vector2(18.5, 14.0)
const RING := Vector2(YARD.x + BOX.z / 2.0, YARD.y + BOX.z / 2.0)
const TANK := Vector3(0, 0, -3.0)
const TANK_RADIUS := 2.0
const GLASS := Vector2(1.5, 3.3)
const GLASS_FROM := 0.55
## Half as wide as the lanes, and how far they go.
const LANE := 7.0
const LANE_ENDS := Vector2(66.0, 62.0)
## The open ground in front of the walls.
const APRON := Vector2(30.0, 27.0)
## Of the big crates at the far ends: how wide and tall inside, and how deep.
const CRATE := Vector3(6.4, 4.9, 9.0)
## Boards on each gate at most.
const BOARDS: Array[float] = [8.0, 6.0, 6.0]
const SENTRY_SPOTS: Array[Vector3] = [Vector3(-RING.x, BOX.y, RING.y), Vector3(RING.x, BOX.y, RING.y), Vector3(-RING.x, BOX.y, -RING.y), Vector3(RING.x, BOX.y, -RING.y)]
const CRUSHER := Vector3(0, 0, 36.0)
const LEVER := Vector3(5.4, 0, 12.2)
const HORN := Vector3(-5.4, 0, 12.2)
const OIL_SHOP := Vector3(6.2, 0, -7.0)
const SPARE_SHOP := Vector3(-6.2, 0, -7.0)
const RAMP := 7.0
## Which of the containers at the back isn't one.
const BUNKER_AT := 4

const COLORS: Array[Color] = [Color(0.62, 0.2, 0.13), Color(0.12, 0.36, 0.42), Color(0.72, 0.47, 0.12), Color(0.24, 0.36, 0.2), Color(0.5, 0.5, 0.47), Color(0.17, 0.24, 0.42)]
const CAR_COLORS: Array[Color] = [Color(0.55, 0.16, 0.1), Color(0.75, 0.72, 0.64), Color(0.16, 0.38, 0.45), Color(0.72, 0.5, 0.1), Color(0.32, 0.34, 0.36), Color(0.28, 0.42, 0.22), Color(0.45, 0.24, 0.12), Color(0.2, 0.25, 0.45)]
const RUST := Color(0.4, 0.2, 0.1)
const STEEL := Color(0.3, 0.31, 0.33)
const DARK := Color(0.08, 0.08, 0.09)
const HAZARD := Color(0.95, 0.66, 0.1)
const CAR := Vector3(3.7, 0.64, 1.75)


class Gate:
	var at: Vector3
	## Away from the fort.
	var out: Vector2
	var half: float

	## How far along it that is, and how far outside.
	func inside(from: Vector3) -> Vector2:
		var gap := Vector2(from.x - at.x, from.z - at.z)
		return Vector2(gap.dot(out.orthogonal()), gap.dot(out))


var gates: Array[Gate] = []
## Where to stand on the walls, each with the gate it watches over and the
## number of the ramp that leads there.
var posts: Array = []
## Bottom and top of each ramp.
var ramps: Array = []
## These prices change all the time. See FortWorks.
var oil_sign: Label3D
var spare_sign: Label3D
## Behind the wall at the back.
var bunker: Bunker

static var _shapes := {}


func _init() -> void:
	super()
	_luck.seed = 58
	for side: Array in [[Vector3(0, 0, RING.y), Vector2(0, 1), 3.0], [Vector3(-RING.x, 0, 0), Vector2(-1, 0), 2.0], [Vector3(RING.x, 0, 0), Vector2(1, 0), 2.0]]:
		var gate := Gate.new()
		gate.at = side[0]
		gate.out = side[1]
		gate.half = side[2]
		gates.append(gate)
	_build_ground()
	_build_walls()
	_build_bunker()
	_build_yard()
	_build_lanes()
	_build_heaps()
	_build_crane(Vector3(12.0, 0, -29.0))


## Where attackers come from, inside the crate at the end of a lane.
func door_of(which: int, aside: float) -> Vector3:
	var gate := gates[which]
	var far := (LANE_ENDS.y if which == 0 else LANE_ENDS.x) + CRATE.z - 2.5
	return Vector3(gate.out.x * far, 0, gate.out.y * far) + Vector3(gate.out.y, 0, gate.out.x) * aside * 2.4


func way_in(which: int) -> Vector2:
	return -gates[which].out


#region Pieces

## Paint that shows the colors of the corners.
func _speckled() -> StandardMaterial3D:
	var paint := _paint(Color(1.0, 1.0, 1.0, 0.99), 0.85)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


## Seen from that side, whichever way around the corners are.
static func _quad(tool: SurfaceTool, corners: Array, color: Color, out: Vector3) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if normal.dot(out) < 0.0:
		normal = -normal
		corners = [corners[3], corners[2], corners[1], corners[0]]
	tool.set_normal(normal)
	tool.set_color(color)
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[i])


static func _brick(tool: SurfaceTool, size: Vector3, place: Transform3D, color: Color) -> void:
	var half := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := out.cross(u)
			var corners := []
			for step: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				corners.append(place * ((out + u * step.x + v * step.y) * half))
			_quad(tool, corners, color, place.basis * out)


## One container, lying along x with its bottom at 0.
static func _container_mesh(color: Color) -> Mesh:
	var key := ["container", color]
	if key in _shapes:
		return _shapes[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := BOX / 2.0
	var frame := color.darkened(0.25)
	# The long sides are folded.
	var folds := 15
	var wide := (BOX.x - 0.3) / folds
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector2] = []
		for i in folds:
			var x := -half.x + 0.15 + i * wide
			line.append_array([Vector2(x, 0.03), Vector2(x + wide * 0.3, 0.03), Vector2(x + wide * 0.45, 0.085), Vector2(x + wide * 0.85, 0.085)])
		line.append(Vector2(half.x - 0.15, 0.03))
		for i in line.size() - 1:
			var a := Vector3(line[i].x, 0.16, side * (half.z - line[i].y))
			var b := Vector3(line[i + 1].x, 0.16, side * (half.z - line[i + 1].y))
			var up := Vector3.UP * (BOX.y - 0.3)
			_quad(tool, [a, a + up, b + up, b], color, Vector3(0, 0, side))
	# Its frame, the floor and the roof.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_brick(tool, Vector3(0.16, BOX.y, 0.16), Transform3D(Basis.IDENTITY, Vector3(x * (half.x - 0.08), half.y, z * (half.z - 0.08))), frame)
	_brick(tool, Vector3(BOX.x - 0.02, 0.18, BOX.z - 0.02), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), frame)
	_brick(tool, Vector3(BOX.x - 0.02, 0.16, BOX.z - 0.02), Transform3D(Basis.IDENTITY, Vector3(0, BOX.y - 0.08, 0)), frame.lightened(0.06))
	# Doors at one end, with bars and handles, and a plain wall at the other.
	_brick(tool, Vector3(0.08, BOX.y - 0.3, BOX.z - 0.3), Transform3D(Basis.IDENTITY, Vector3(-half.x + 0.08, half.y, 0)), color)
	for leaf: float in [-1.0, 1.0]:
		_brick(tool, Vector3(0.08, BOX.y - 0.34, BOX.z / 2.0 - 0.19), Transform3D(Basis.IDENTITY, Vector3(half.x - 0.07, half.y, leaf * (BOX.z / 4.0 - 0.075))), color)
		for bar: float in [0.3, 0.75]:
			_brick(tool, Vector3(0.05, BOX.y - 0.4, 0.05), Transform3D(Basis.IDENTITY, Vector3(half.x - 0.015, half.y, leaf * bar)), Color(0.62, 0.62, 0.6))
			_brick(tool, Vector3(0.04, 0.05, 0.26), Transform3D(Basis.IDENTITY, Vector3(half.x + 0.015, 1.15, leaf * bar + 0.09)), Color(0.62, 0.62, 0.6))
	_shapes[key] = tool.commit()
	return _shapes[key]


func _container(at: Vector3, yaw: float, color: Color, is_in_way := true) -> void:
	_show(_container_mesh(color), _place(at, yaw), _speckled())
	var shape := BoxShape3D.new()
	shape.size = BOX
	_solid(shape, _place(at + Vector3.UP * BOX.y / 2.0, yaw))
	if is_in_way:
		_block(at, Vector2(BOX.x, BOX.z) / 2.0, yaw)


## One that stands on its end.
func _pillar(at: Vector3, yaw: float, color: Color) -> void:
	_show(_container_mesh(color), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0), at + Vector3(0, BOX.x / 2.0, 0)).translated_local(Vector3(0, -BOX.y / 2.0, 0)), _speckled())
	var shape := BoxShape3D.new()
	shape.size = Vector3(BOX.y, BOX.x, BOX.z)
	_solid(shape, _place(at + Vector3.UP * BOX.x / 2.0, yaw))
	_block(at, Vector2(BOX.y, BOX.z) / 2.0, yaw)


## What is left of a car after the press: a brick with windows.
static func _car_mesh(which: int) -> Mesh:
	var key := ["car", which]
	if key in _shapes:
		return _shapes[key]
	var luck := RandomNumberGenerator.new()
	luck.seed = 900 + which
	var color := CAR_COLORS[which % CAR_COLORS.size()].darkened(luck.randf_range(0.0, 0.2))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := Vector3i(5, 3, 2)
	var spots := {}
	var spot := func(x: int, y: int, z: int) -> Vector3:
		var at := Vector3i(x, y, z)
		if at not in spots:
			var share := Vector3(float(x) / steps.x, float(y) / steps.y, float(z) / steps.z) - Vector3.ONE * 0.5
			# Narrower at the top, as far as anyone can still tell.
			var place := share * CAR * Vector3(1.0 - 0.16 * float(y == steps.y), 1.0, 1.0 - 0.1 * float(y == steps.y))
			place += Vector3(luck.randf_range(-0.1, 0.1), luck.randf_range(-0.045, 0.045) if y != 0 else 0.0, luck.randf_range(-0.07, 0.07)) * 0.9
			spots[at] = place + Vector3.UP * CAR.y / 2.0
		return spots[at]
	var faces := []
	for y in steps.y:
		for x in steps.x:
			faces.append([spot.call(x, y, 0), spot.call(x, y + 1, 0), spot.call(x + 1, y + 1, 0), spot.call(x + 1, y, 0), y, x])
			faces.append([spot.call(x + 1, y, steps.z), spot.call(x + 1, y + 1, steps.z), spot.call(x, y + 1, steps.z), spot.call(x, y, steps.z), y, x])
		for z in steps.z:
			faces.append([spot.call(0, y, z + 1), spot.call(0, y + 1, z + 1), spot.call(0, y + 1, z), spot.call(0, y, z), y, -1])
			faces.append([spot.call(steps.x, y, z), spot.call(steps.x, y + 1, z), spot.call(steps.x, y + 1, z + 1), spot.call(steps.x, y, z + 1), y, -1])
	for x in steps.x:
		for z in steps.z:
			faces.append([spot.call(x, steps.y, z), spot.call(x, steps.y, z + 1), spot.call(x + 1, steps.y, z + 1), spot.call(x + 1, steps.y, z), 9, x])
			faces.append([spot.call(x + 1, 0, z), spot.call(x + 1, 0, z + 1), spot.call(x, 0, z + 1), spot.call(x, 0, z), -1, x])
	for face: Array in faces:
		var paint := color.darkened(luck.randf_range(0.0, 0.16))
		if face[4] == 0:
			# Tires and the underside, or what became of a bumper.
			paint = Color(0.5, 0.5, 0.5) if face[5] == -1 else Color(0.09, 0.09, 0.1) if face[5] in [0, 4] else color.darkened(0.35)
		elif face[4] == 2 and face[5] in [1, 2, 3, -1]:
			paint = Color(0.12, 0.15, 0.18)
		elif face[4] == -1:
			paint = Color(0.14, 0.12, 0.11)
		elif face[4] == 1 and face[5] == -1 and luck.randf() < 0.5:
			paint = Color(0.85, 0.8, 0.6)
		elif luck.randf() < 0.14:
			paint = RUST
		_quad(tool, [face[0], face[1], face[2], face[3]], paint, (face[0] + face[2]) / 2.0 - Vector3.UP * CAR.y / 2.0)
	_shapes[key] = tool.commit()
	return _shapes[key]


func _stack(at: Vector3, yaw: float, high: int, is_solid := true) -> void:
	var y := 0.0
	for i in high:
		var place := Transform3D(Basis(Vector3.UP, yaw + _luck.randf_range(-0.05, 0.05) + (PI if _luck.randf() < 0.5 else 0.0)), at + Vector3(_luck.randf_range(-0.08, 0.08), y, _luck.randf_range(-0.08, 0.08)))
		_show(_car_mesh(_luck.randi() % 16), place, _speckled())
		y += CAR.y - 0.035
	if is_solid:
		var shape := BoxShape3D.new()
		shape.size = Vector3(CAR.x, y + 2.0, CAR.z)
		_solid(shape, _place(at + Vector3.UP * (y - 2.0) / 2.0, yaw))


## Two rows of crushed cars from here to there, the second one behind the first
## and too high to jump onto.
func _row(from: Vector2, to: Vector2, out: Vector2) -> void:
	var long := from.distance_to(to)
	var count := maxi(roundi(long / (CAR.x + 0.02)), 1)
	var along := (to - from) / count
	var yaw := atan2(-along.y, along.x)
	for i in count:
		var at := from + along * (i + 0.5) + out * (CAR.z / 2.0 + 0.1)
		_stack(Vector3(at.x, 0, at.y), yaw, _luck.randi_range(3, 4))
		at += out * (CAR.z + 0.15) + along.normalized() * 0.6
		_stack(Vector3(at.x, 0, at.y), yaw, _luck.randi_range(7, 8) if i % 3 else 7)
	var middle := (from + to) / 2.0 + out * (CAR.z / 2.0 + 0.1)
	_block(Vector3(middle.x, 0, middle.y), Vector2(long / 2.0, CAR.z / 2.0 + 0.1), yaw)


## Writing on a board, seen from +z.
func _board(text: String, size: Vector2, place: Transform3D, color: Color, ink: Color, letters: float) -> Label3D:
	_box(Vector3(size.x, size.y, 0.07), place, _wood(color, 9.0), false)
	var label := Label3D.new()
	label.text = text
	label.font = LILITA
	label.font_size = 96
	label.pixel_size = letters / 96.0
	label.outline_size = 0
	label.modulate = ink
	label.line_spacing = -12.0
	label.transform = place.translated_local(Vector3(0, 0, 0.042))
	add_child(label)
	return label


## On a post of its own.
func _sign(text: String, at: Vector3, yaw: float, size: Vector2, letters: float) -> Label3D:
	var here := _place(at, yaw)
	_box(Vector3(0.11, 1.5 + size.y / 2.0, 0.11), here.translated_local(Vector3(0, 0.75 + size.y / 4.0, -0.095)), _wood(DARK_WOOD), false)
	return _board(text, size, here.translated_local(Vector3(0, 1.5, 0)), WOOD.lightened(0.12), Color(0.16, 0.09, 0.05), letters)

#endregion
#region The fort

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1100, 1100)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://fort/ground.gdshader")
	paint.set_shader_parameter("specks", preload("res://levels/noise.png"))
	_show(plane, _place(Vector3(0, 0, 18)), paint).name = "Dirt"
	var shape := BoxShape3D.new()
	shape.size = Vector3(260, 2, 260)
	_solid(shape, _place(Vector3(0, -1, 18)))


func _build_walls() -> void:
	var color := 0
	# Three at the back and three on either side of the big gate.
	for i in 7:
		if i == BUNKER_AT:
			# There is the way into the bunker.
			continue
		_container(Vector3((i - 3) * BOX.x, 0, -RING.y), PI * (i % 2), COLORS[(i * 2 + 1) % COLORS.size()])
	for side: float in [-1.0, 1.0]:
		for i in 3:
			color += 1
			_container(Vector3(side * (6.0 + i * BOX.x), 0, RING.y), 0.0 if side < 0.0 else PI, COLORS[(color * 5) % COLORS.size()])
		for i in 4:
			color += 1
			var z: float = [-11.0, -5.0, 5.0, 11.0][i]
			_container(Vector3(side * RING.x, 0, z), PI / 2.0 if z < 0.0 else -PI / 2.0, COLORS[(color * 5 + 2) % COLORS.size()])
	_build_parapet()
	_build_ramp(Vector3(-YARD.x + 1.1, 0, YARD.y - 2.2), Vector3(0, 0, -1), 1.1)
	_build_ramp(Vector3(YARD.x - 1.1, 0, YARD.y - 2.2), Vector3(0, 0, -1), 1.1)
	_build_ramp(Vector3(-2.2, 0, -YARD.y + 1.1), Vector3(-1, 0, 0), 1.1)
	# Who stands where: each side of every gate, and the corners.
	for side: float in [-1.0, 1.0]:
		var ramp := 0 if side < 0.0 else 1
		var gate := 1 if side < 0.0 else 2
		for x: float in [4.2, 7.5, 11.5]:
			posts.append([Vector3(side * x, BOX.y, RING.y + 0.45), 0, ramp])
		for z: float in [3.2, 6.5]:
			posts.append([Vector3(side * (RING.x + 0.45), BOX.y, z), gate, ramp])
		for z: float in [-3.2, -6.5]:
			posts.append([Vector3(side * (RING.x + 0.45), BOX.y, z), gate, 2])


## Plates and bags along the outer edge, low enough to shoot over.
func _build_parapet() -> void:
	var plates: Array[Color] = [Color(0.34, 0.35, 0.36), RUST.lightened(0.08), Color(0.28, 0.33, 0.3), Color(0.45, 0.38, 0.22)]
	var edges := [
		[Vector3(-RING.x - 1.25, 0, RING.y + 1.15), Vector3(-3.0, 0, RING.y + 1.15)], [Vector3(3.0, 0, RING.y + 1.15), Vector3(RING.x + 1.25, 0, RING.y + 1.15)],
		[Vector3(-RING.x - 1.25, 0, -RING.y - 1.15), Vector3(RING.x + 1.25, 0, -RING.y - 1.15)],
	]
	for side: float in [-1.0, 1.0]:
		edges.append([Vector3(side * (RING.x + 1.15), 0, 2.0), Vector3(side * (RING.x + 1.15), 0, RING.y + 1.1)])
		edges.append([Vector3(side * (RING.x + 1.15), 0, -RING.y - 1.1), Vector3(side * (RING.x + 1.15), 0, -2.0)])
	for edge: Array in edges:
		var long: float = edge[0].distance_to(edge[1])
		var count := roundi(long / 2.0)
		var way: Vector3 = (edge[1] - edge[0]) / long
		var yaw := atan2(-way.z, way.x)
		for i in count:
			var wide := long / count
			var at: Vector3 = edge[0] + way * wide * (i + 0.5)
			var high := 0.84 + 0.1 * _luck.randf()
			_box(Vector3(wide - 0.01, high, 0.1), _place(at + Vector3.UP * (BOX.y + high / 2.0 - 0.01), yaw), _paint(plates[_luck.randi() % plates.size()].darkened(_luck.randf_range(0.0, 0.2)), 0.7))
			# Welded onto a post at every seam.
			_box(Vector3(0.12, 0.98, 0.16), _place(edge[0] + way * (wide * i + (0.06 if i == 0 else 0.0)) + Vector3.UP * (BOX.y + 0.48), yaw), _paint(STEEL), false)
		_box(Vector3(0.12, 0.98, 0.16), _place(edge[1] - way * 0.06 + Vector3.UP * (BOX.y + 0.48), yaw), _paint(STEEL), false)


## Up against the wall: the way down from the landing at the top of it.
func _build_ramp(top: Vector3, down: Vector3, half: float) -> void:
	var wood := _wood(WOOD.darkened(0.1), 3.0)
	var yaw := atan2(-down.x, -down.z)
	# The landing, in line with the top of the containers.
	_box(Vector3(half * 2.0, 0.16, 2.2), _place(top - down * 1.1 + Vector3.UP * (BOX.y - 0.08), yaw), wood)
	for x: float in [-1.0, 1.0]:
		for z: float in [0.0, 1.9]:
			_box(Vector3(0.16, BOX.y - 0.16, 0.16), _place(top - down * (z + 0.14) + Vector3(down.z, 0, -down.x) * x * (half - 0.1) + Vector3.UP * (BOX.y / 2.0 - 0.08), yaw), _wood(DARK_WOOD), false)
	var long := Vector2(RAMP, BOX.y).length()
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(BOX.y, RAMP))
	var middle := top + down * RAMP / 2.0 + Vector3.UP * BOX.y / 2.0
	_box(Vector3(half * 2.0, 0.16, long + 0.1), Transform3D(turn, middle - turn.y * 0.08), wood)
	for step in 9:
		# Something to hold on to for the feet.
		var share := (step + 0.6) / 9.0
		_box(Vector3(half * 2.0 - 0.1, 0.05, 0.08), Transform3D(turn, top + down * RAMP * share + Vector3.UP * (BOX.y * (1.0 - share) + 0.015)), _wood(DARK_WOOD), false)
	for side: float in [-1.0, 1.0]:
		var at := top + down * RAMP * 0.45 + Vector3(down.z, 0, -down.x) * side * (half - 0.1)
		_box(Vector3(0.14, BOX.y * 0.55 - 0.1, 0.14), _place(at + Vector3.UP * (BOX.y * 0.55 - 0.1) / 2.0, yaw), _wood(DARK_WOOD), false)
	# Nobody crawls in under it.
	var end := top + down * RAMP
	var under := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	var aside := Vector3(down.z, 0, -down.x) * (half - 0.05)
	for side: float in [-1.0, 1.0]:
		points.append_array([top - down * 2.15 + aside * side, top - down * 2.15 + aside * side + Vector3.UP * (BOX.y - 0.2), top + aside * side + Vector3.UP * (BOX.y - 0.2), end + aside * side])
	under.points = points
	_solid(under, Transform3D.IDENTITY)
	var block := (top - down * 2.2 + end) / 2.0
	_block(block, Vector2(half, (RAMP + 2.2) / 2.0), yaw)
	ramps.append([end + down * 0.8, top - down * 1.1 + Vector3.UP * BOX.y])


func _build_bunker() -> void:
	bunker = Bunker.new()
	add_child(bunker)
	blocked.append_array(bunker.blocked)
	var door := Bunker.DOOR
	_box(Vector3(1.9, 0.36, 0.06), _place(door + Vector3(0, Bunker.DOOR_SIZE.y + 0.3, 0.05)), _paint(DARK, 0.7), false)
	var label := Label3D.new()
	label.text = "BUNKER"
	label.font = LILITA
	label.font_size = 96
	label.pixel_size = 0.3 / 96.0
	label.outline_size = 0
	label.modulate = Color(0.95, 0.92, 0.85)
	label.position = door + Vector3(0, Bunker.DOOR_SIZE.y + 0.3, 0.085)
	add_child(label)
	_sign("ARMORY", door + Vector3(-2.35, 0, 1.7), 0.35, Vector2(1.45, 0.45), 0.3)
	_bags(door + Vector3(-2.2, 0, 0.75), 0.0, 1.4)
	_bags(door + Vector3(2.2, 0, 0.75), 0.0, 1.4)


func _build_yard() -> void:
	var concrete := _paint(Color(0.5, 0.49, 0.46))
	# The tank: what moves in it is up to OilTank.
	_tube(TANK_RADIUS, 0.3, _place(TANK + Vector3.UP * 0.15), concrete, -1.0, 24)
	_tube(1.72, GLASS_FROM - 0.28, _place(TANK + Vector3.UP * (GLASS_FROM + 0.28) / 2.0), _paint(STEEL, 0.5), -1.0, 24)
	var lid := GLASS_FROM + GLASS.y
	_tube(1.72, 0.26, _place(TANK + Vector3.UP * (lid + 0.13)), _paint(STEEL, 0.5), -1.0, 24)
	_tube(1.3, 0.3, _place(TANK + Vector3.UP * (lid + 0.4)), _paint(STEEL.lightened(0.1), 0.5), 0.5, 24)
	_tube(0.22, 0.3, _place(TANK + Vector3.UP * (lid + 0.66)), _paint(HAZARD, 0.6), -1.0, 12)
	for i in 6:
		var turn := Basis(Vector3.UP, TAU * i / 6.0)
		_box(Vector3(0.12, GLASS.y + 0.1, 0.16), Transform3D(turn, TANK + turn.z * (GLASS.x + 0.1) + Vector3.UP * (GLASS_FROM + GLASS.y / 2.0)), _paint(STEEL, 0.5), false)
	var solid := CylinderShape3D.new()
	solid.radius = TANK_RADIUS
	solid.height = 4.4
	_solid(solid, _place(TANK + Vector3.UP * 2.2))
	for turn in 2:
		_block(TANK, Vector2.ONE * 1.6, turn * PI / 4.0)
	# What can be bought, each with its price.
	_build_pump(OIL_SHOP)
	_build_spares(SPARE_SHOP)
	_build_lever(LEVER)
	_build_horn(HORN)
	for i in SENTRY_SPOTS.size():
		_build_pad(SENTRY_SPOTS[i], i)
	for side: float in [-1.0, 1.0]:
		_bags(Vector3(side * 4.9, 0, 6.5), 0.0, 2.8)
	_block(Vector3(0, 0, 0), Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		parking.append([_place(Vector3(side * 13.2, 0.95, -9.0), side * -0.5), Level.MOTOR_POOL[3]])
	parking.append([_place(Vector3(-13.0, 0.95, 21.6), PI / 2.0), Level.MOTOR_POOL[0]])
	_weapon(Item.Kind.BAZOOKA, Vector3(9.5, BOX.y + 0.1, -RING.y), 45.0)
	_weapon(Item.Kind.MACHINE_GUN, Vector3(-9.5, 0.1, -12.0), 45.0)
	_weapon(Item.Kind.CLUB, Vector3(9.5, 0.1, 11.6), 20.0)
	for at: Vector3 in [Vector3(-9.0, 0, 9.6), Vector3(9.4, 0, 8.6), Vector3(-15.8, 0, -4.9)]:
		_fire_drum(at)
	for spot: Array in [[Vector3(16.0, 0, 3.4), 0.3], [Vector3(-9.6, 0, 2.2), 0.9], [Vector3(10.2, 0, 1.0), 0.2]]:
		_crate(spot[0], spot[1], 1.15)
		_block(spot[0], Vector2.ONE * 0.6, spot[1])
	for at: Vector3 in [Vector3(-12.5, 0, 25.4), Vector3(18.5, 0, 24.8), Vector3(-3.9, 0, 45.0), Vector3(4.6, 0, 52.5), Vector3(-44.0, 0, -4.3), Vector3(-52.0, 0, 4.6), Vector3(46.0, 0, 4.2), Vector3(54.0, 0, -4.4)]:
		_barrel(at)
		_block(at, Vector2.ONE * 0.35)


func _bags(at: Vector3, yaw: float, length: float, rows := 3) -> void:
	var bag := CapsuleMesh.new()
	bag.radius = 0.2
	bag.height = 0.78
	bag.radial_segments = 8
	bag.rings = 2
	var count := roundi(length / 0.7)
	var sack := Color(0.55, 0.48, 0.34)
	for row in rows:
		for i in count - row % 2:
			var along := (i - (count - 1 - row % 2) / 2.0) * 0.7
			var place := Transform3D(Basis(Vector3.UP, yaw + _luck.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, PI / 2.0).scaled(Vector3(1.0, 1.0, 1.35)), at + Basis(Vector3.UP, yaw).x * along + Vector3.UP * (0.15 + row * 0.3))
			_show(bag, place, _paint(sack.darkened(0.07 * ((i * 7 + row * 3) % 3))))
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, rows * 0.3 + 0.1, 0.5)
	_solid(shape, _place(at + Vector3.UP * (rows * 0.15 + 0.05), yaw))
	_block(at, Vector2(length / 2.0, 0.3), yaw)


func _crate(at: Vector3, yaw: float, size: float) -> void:
	var here := _place(at + Vector3.UP * size / 2.0, yaw)
	_box(Vector3.ONE * (size - 0.08), here, _wood(WOOD))
	for axis in 3:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			var half := size / 2.0 - 0.06
			var turn: Basis = [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.BACK, PI / 2.0)][axis]
			_box(Vector3(0.12, size - 0.01 * axis, 0.12), here * Transform3D(turn, turn * Vector3(corner.x * half, 0, corner.y * half)), _wood(DARK_WOOD), false)


## An oil drum with a fire in it.
func _fire_drum(at: Vector3) -> void:
	_tube(0.31, 0.86, _place(at + Vector3.UP * 0.43), _paint(RUST.darkened(0.2)), -1.0, 12)
	for high: float in [0.28, 0.58]:
		_tube(0.33, 0.04, _place(at + Vector3.UP * high), _paint(RUST.darkened(0.4)), -1.0, 12)
	var fire := CPUParticles3D.new()
	fire.amount = 9
	fire.lifetime = 0.7
	fire.preprocess = 1.0
	fire.mesh = _flame()
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.15
	fire.gravity = Vector3.UP * 1.6
	fire.initial_velocity_max = 0.5
	fire.direction = Vector3.UP
	fire.spread = 15.0
	var shrinks := Curve.new()
	shrinks.add_point(Vector2(0, 0.7))
	shrinks.add_point(Vector2(0.25, 1.0))
	shrinks.add_point(Vector2(1, 0))
	fire.scale_amount_curve = shrinks
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.position = at + Vector3.UP * 0.88
	add_child(fire)
	_block(at, Vector2.ONE * 0.35)


static func _flame() -> Mesh:
	if "flame" not in _shapes:
		var flame := SphereMesh.new()
		flame.radius = 0.14
		flame.height = 0.36
		flame.radial_segments = 7
		flame.rings = 4
		flame.material = StandardMaterial3D.new()
		flame.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material.albedo_color = Color(1.0, 0.5, 0.1)
		_shapes.flame = flame
	return _shapes.flame


func _build_pump(at: Vector3) -> void:
	_tube(0.36, 1.0, _place(at + Vector3.UP * 0.5), _paint(Color(0.7, 0.45, 0.1), 0.6), -1.0, 14)
	for high: float in [0.33, 0.67]:
		_tube(0.38, 0.05, _place(at + Vector3.UP * high), _paint(Color(0.5, 0.3, 0.06), 0.6), -1.0, 14)
	_tube(0.06, 0.5, _place(at + Vector3.UP * 1.2), _paint(STEEL), -1.0, 8)
	_box(Vector3(0.08, 0.08, 0.5), Transform3D(Basis(Vector3.RIGHT, 0.5), at + Vector3(0, 1.5, 0.12)), _paint(HAZARD), false)
	# The hose goes to the tank.
	var end := TANK + (at - TANK).normalized() * 1.68 + Vector3.UP * 0.5
	var from := at + Vector3(0, 0.08, 0)
	var middle := Vector3((from.x + end.x) / 2.0, 0.07, (from.z + end.z) / 2.0)
	for piece: Array in [[from, middle], [middle, end]]:
		var gap: Vector3 = piece[1] - piece[0]
		_tube(0.055, gap.length() + 0.06, Transform3D(Basis(Quaternion(Vector3.UP, gap.normalized())), (piece[0] + piece[1]) / 2.0), _paint(DARK), -1.0, 7)
	oil_sign = _sign("FILL HER UP\nFULL", at + Vector3(1.3, 0, -0.1), -0.25, Vector2(1.5, 0.72), 0.27)
	_block(at, Vector2.ONE * 0.45)


## A crate full of arms and legs.
func _build_spares(at: Vector3) -> void:
	_box(Vector3(1.86, 0.1, 1.0), _place(at + Vector3.UP * 0.05), _wood(DARK_WOOD, 2.0), false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.9, 0.75, 0.08), _place(at + Vector3(0, 0.4, side * 0.5)), _wood(WOOD, 2.0))
		_box(Vector3(0.08, 0.75, 0.92), _place(at + Vector3(side * 0.91, 0.4, 0)), _wood(WOOD, 2.0))
	var skin := _paint(Color(0.93, 0.72, 0.2), 0.6)
	_box(Vector3(1.72, 0.3, 0.9), _place(at + Vector3.UP * 0.25), _paint(Color(0.3, 0.24, 0.16)), false)
	for i in 9:
		var limb := CapsuleMesh.new()
		limb.radius = 0.075
		limb.height = 0.5
		limb.radial_segments = 8
		limb.rings = 2
		var turn := Basis(Vector3.UP, _luck.randf() * TAU) * Basis(Vector3.BACK, PI / 2.0 + _luck.randf_range(-0.9, 0.9))
		_show(limb, Transform3D(turn, at + Vector3(-0.66 + 0.165 * i, 0.62, _luck.randf_range(-0.18, 0.18))), skin if i % 3 else _paint(Color(0.2, 0.2, 0.22), 0.6))
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.42
	head.radial_segments = 12
	head.rings = 6
	_show(head, _place(at + Vector3(0.35, 0.8, 0.1), 0.4), skin)
	for eye: float in [-0.07, 0.07]:
		var bead := SphereMesh.new()
		bead.radius = 0.035
		bead.height = 0.07
		bead.radial_segments = 6
		bead.rings = 3
		_show(bead, Transform3D(Basis.IDENTITY, at + Vector3(0.35, 0.83, 0.1) + Basis(Vector3.UP, 0.4) * Vector3(eye, 0, 0.185)), _paint(DARK, 0.3))
	spare_sign = _sign("SPARE BODY\n%d SCRAP" % HordeMatch.SPARE_PRICE, at + Vector3(-1.55, 0, -0.1), 0.25, Vector2(1.5, 0.72), 0.27)
	_block(at, Vector2(1.0, 0.55))


func _build_lever(at: Vector3) -> void:
	_box(Vector3(0.7, 0.9, 0.5), _place(at + Vector3.UP * 0.45), _paint(HAZARD, 0.7))
	_box(Vector3(0.5, 0.06, 0.3), _place(at + Vector3.UP * 0.92), _paint(DARK), false)
	_sign("CRUSHER", at + Vector3(1.05, 0, 0.3), PI, Vector2(1.45, 0.45), 0.3)
	_block(at, Vector2(0.4, 0.3))


func _build_horn(at: Vector3) -> void:
	_tube(0.07, 2.6, _place(at + Vector3.UP * 1.3), _paint(STEEL), -1.0, 8)
	_tube(0.3, 0.55, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at + Vector3(0, 2.5, 0.3)), _paint(Color(0.75, 0.12, 0.08), 0.5), 0.09, 14)
	_box(Vector3(0.24, 0.3, 0.2), _place(at + Vector3(0, 1.1, -0.1)), _paint(Color(0.75, 0.12, 0.08), 0.5), false)
	_sign("CALL THEM IN", at + Vector3(-1.1, 0, 0.3), PI, Vector2(1.75, 0.45), 0.27)
	_block(at, Vector2(0.15, 0.15))


func _build_pad(at: Vector3, which: int) -> void:
	_tube(0.55, 0.07, _place(at + Vector3.UP * 0.03), _paint(HAZARD, 0.7), -1.0, 16)
	_tube(0.44, 0.07, _place(at + Vector3.UP * 0.045), _paint(STEEL, 0.6), -1.0, 16)
	# Towards the walkway it is reached by.
	var side := signf(at.x)
	var out := -1.0 if at.z < 0.0 else 1.0
	_sign("SENTRY\n%d SCRAP" % HordeMatch.SENTRY_PRICE, at + Vector3(side * 0.72, 0, out * 0.72), atan2(-side, -out), Vector2(1.05, 0.56), 0.2)


#endregion
#region Outside

func _build_lanes() -> void:
	# Down the lane to the south, and around the open ground.
	for side: float in [-1.0, 1.0]:
		_row(Vector2(side * LANE, LANE_ENDS.y + 1.8), Vector2(side * LANE, APRON.y + 2.6), Vector2(side, 0))
		_row(Vector2(side * (LANE + 2.6), APRON.y), Vector2(side * (APRON.x - 0.1), APRON.y), Vector2(0, 1))
		_row(Vector2(side * APRON.x, APRON.y + 0.05), Vector2(side * APRON.x, LANE + 2.6), Vector2(side, 0))
		for edge: float in [-1.0, 1.0]:
			_row(Vector2(side * (APRON.x + 2.6), edge * LANE), Vector2(side * (LANE_ENDS.x + 1.8), edge * LANE), Vector2(0, edge))
		_row(Vector2(side * APRON.x, -LANE - 2.6), Vector2(side * APRON.x, -RING.y - 1.2), Vector2(side, 0))
		for floor in 2:
			_container(Vector3(side * (RING.x + 4.27 + 0.25 * floor), floor * (BOX.y + 0.05) - 0.03, -RING.y - 0.9), PI * floor, COLORS[(1 if side < 0.0 else 0) + floor * 3])
		# What can be seen between that and the next one.
		_stack(Vector3(side * 27.3, 0, -18.5), 0.0, 6)
		_stack(Vector3(side * 32.3, 0, -18.6), 0.0, 7)
		_block(Vector3(side * 27.3, 0, -18.5), Vector2(1.8, 0.9))
		# Every corner has one that stands up.
		for spot: Array in [[Vector3(side * (LANE + 1.3), 0, APRON.y + 1.3), 3], [Vector3(side * (APRON.x + 1.2), 0, APRON.y + 1.3), 0], [Vector3(side * (APRON.x + 1.3), 0, LANE + 1.3), 2], [Vector3(side * (APRON.x + 1.3), 0, -LANE - 1.3), 5], [Vector3(side * (APRON.x - 1.2), 0, -RING.y - 1.6), 4]]:
			_pillar(spot[0], 0.0, COLORS[(spot[1] + int(side > 0.0) * 3) % COLORS.size()])
	# Nobody comes from the back, and nobody gets out that way.
	for i in 12:
		var x := (i - 5.5) * 3.74
		if absf(x - Bunker.INSIDE.get_center().x) < Bunker.INSIDE.size.x / 2.0:
			_stack(Vector3(x, Bunker.ROOF, -RING.y - 2.35), 0.0, 3, false)
		else:
			_stack(Vector3(x, 0, -RING.y - 2.35), 0.0, 8)
	var on_roof := BoxShape3D.new()
	on_roof.size = Vector3(Bunker.INSIDE.size.x + 0.6, 4.0, CAR.z)
	_solid(on_roof, _place(Vector3(Bunker.INSIDE.get_center().x, Bunker.ROOF + 1.9, -RING.y - 2.35)))
	for which in gates.size():
		_build_crate(which)
	# The press in the south lane. The rest of it moves, see Crusher.
	for side: float in [-1.0, 1.0]:
		var at := CRUSHER + Vector3(side * 5.9, 0, 0)
		_box(Vector3(1.0, 7.4, 1.4), _place(at + Vector3.UP * 3.7), _paint(HAZARD.darkened(0.1), 0.7))
		_box(Vector3(1.5, 0.5, 2.2), _place(at + Vector3.UP * 0.25), _paint(Color(0.5, 0.49, 0.46)))
		for i in 5:
			_box(Vector3(1.03, 0.34, 1.43), _place(at + Vector3.UP * (1.0 + i * 1.3)), _paint(DARK, 0.7), false)
		_block(at, Vector2(0.75, 1.1))
	_box(Vector3(12.8, 1.0, 1.7), _place(CRUSHER + Vector3.UP * 7.6), _paint(HAZARD.darkened(0.1), 0.7))


## Where they come from.
func _build_crate(which: int) -> void:
	var gate := gates[which]
	var ends := LANE_ENDS.y if which == 0 else LANE_ENDS.x
	var here := _place(Vector3(gate.out.x, 0, gate.out.y) * ends, atan2(gate.out.x, gate.out.y))
	var steel := _paint(Color(0.16, 0.17, 0.2), 0.7)
	var black := _paint(Color(0.012, 0.012, 0.016), 1.0)
	var half := CRATE.x / 2.0
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.3, CRATE.y + 0.3, CRATE.z), here.translated_local(Vector3(side * (half + 0.15), (CRATE.y + 0.3) / 2.0, CRATE.z / 2.0)), steel)
		_box(Vector3(0.02, CRATE.y, CRATE.z - 0.5), here.translated_local(Vector3(side * (half - 0.01), CRATE.y / 2.0, CRATE.z / 2.0 + 0.2)), black, false)
		for i in 6:
			_box(Vector3(0.1, CRATE.y + 0.2, 0.2), here.translated_local(Vector3(side * (half + 0.34), CRATE.y / 2.0 + 0.1, 0.6 + i * 1.55)), steel, false)
		# The doors stand open.
		var turn := Basis(Vector3.UP, side * -0.5)
		_box(Vector3(0.14, CRATE.y, 3.1), here * Transform3D(turn, Vector3(side * (half + 0.15), CRATE.y / 2.0, 0.0) + turn * Vector3(0, 0, -1.55)), steel)
		_box(Vector3(0.06, CRATE.y - 0.3, 0.1), here * Transform3D(turn, Vector3(side * (half + 0.15), CRATE.y / 2.0, 0.0) + turn * Vector3(-side * 0.09, 0, -2.7)), _paint(Color(0.6, 0.6, 0.58), 0.5), false)
		# Nobody gets past it.
		var yaw := here.basis.get_euler().y
		_pillar(here * Vector3(side * (half + 1.72), 0, 1.35), yaw, COLORS[(which * 2 + int(side > 0.0) * 3 + 1) % COLORS.size()])
		_stack(here * Vector3(side * 8.2, 0, 3.0), yaw, 8)
		_block(here * Vector3(side * 7.5, 0, 3.0), Vector2(2.6, 1.0), yaw)
		var door := here * (Vector3(side * (half + 0.15), 0, 0) + turn * Vector3(0, 0, -1.55))
		_block(door, Vector2(0.1, 1.6), (here.basis * turn).get_euler().y)
		_block(here * Vector3(side * (half + 0.15), 0, CRATE.z / 2.0), Vector2(0.15, CRATE.z / 2.0), here.basis.get_euler().y)
	_box(Vector3(CRATE.x + 0.6, CRATE.y + 0.3, 0.3), here.translated_local(Vector3(0, (CRATE.y + 0.3) / 2.0, CRATE.z + 0.15)), steel)
	_box(Vector3(CRATE.x - 0.04, CRATE.y, 0.02), here.translated_local(Vector3(0, CRATE.y / 2.0, CRATE.z - 0.02)), black, false)
	_box(Vector3(CRATE.x + 0.6, 0.3, CRATE.z), here.translated_local(Vector3(0, CRATE.y + 0.15, CRATE.z / 2.0)), steel)
	_box(Vector3(CRATE.x - 0.02, 0.02, CRATE.z - 0.5), here.translated_local(Vector3(0, CRATE.y - 0.01, CRATE.z / 2.0 + 0.2)), black, false)
	_box(Vector3(CRATE.x - 0.02, 0.02, CRATE.z - 0.5), here.translated_local(Vector3(0, 0.01, CRATE.z / 2.0 + 0.2)), black, false)
	_block(here * Vector3(0, 0, CRATE.z + 0.15), Vector2(half, 0.2), here.basis.get_euler().y)
	# What it says on the box.
	_box(Vector3(CRATE.x + 0.6, 1.1, 0.2), here.translated_local(Vector3(0, CRATE.y + 0.85, 0.1)), steel, false)
	var label := Label3D.new()
	label.text = "REPLACEMENTS"
	label.font = LILITA
	label.font_size = 128
	label.pixel_size = 0.0072
	label.outline_size = 0
	label.modulate = Color(0.95, 0.92, 0.85)
	label.transform = here.translated_local(Vector3(0, CRATE.y + 0.85, -0.015)) * Transform3D(Basis(Vector3.UP, PI))
	add_child(label)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.6, 0.16, 0.08)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.3, 0.2, 0.3), here.translated_local(Vector3(side * (half - 0.1), CRATE.y + 1.5, 0.15)), glow, false)


## Hills of junk all around, so that nobody can see where the yard ends.
func _build_heaps() -> void:
	var heaps := [
		[Vector3(-22, 0, 46), 11.5, 8.0], [Vector3(22, 0, 46), 11.5, 9.0], [Vector3(-46, 0, 24), 12.5, 9.5], [Vector3(46, 0, 24), 12.5, 8.0],
		[Vector3(-24, 0, 66), 11.0, 10.0], [Vector3(24, 0, 67), 11.0, 8.5], [Vector3(-68, 0, 24), 11.0, 8.0], [Vector3(68, 0, 25), 11.0, 10.0],
		[Vector3(-46, 0, -24), 12.0, 9.0], [Vector3(46, 0, -24), 12.0, 10.0], [Vector3(-68, 0, -24), 11.0, 10.0], [Vector3(68, 0, -23), 11.0, 8.0],
		[Vector3(-20, 0, -32), 12.0, 8.5], [Vector3(-2, 0, -38), 11.0, 7.0], [Vector3(30, 0, -38), 11.5, 9.0],
		[Vector3(0, 0, 84), 10.0, 9.0], [Vector3(-87, 0, 0), 10.0, 9.0], [Vector3(87, 0, 0), 10.0, 9.0],
		[Vector3(-42, 0, 50), 12.0, 12.0], [Vector3(42, 0, 50), 12.0, 12.0],
	]
	for i in heaps.size():
		_heap(heaps[i][0], heaps[i][1], heaps[i][2], i)


func _heap(at: Vector3, radius: float, high: float, which: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 70 + which
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 18
	var rings := 6
	var spots: Array = []
	for ring in rings + 1:
		var line := []
		for side in sides:
			var share := float(ring) / rings
			var turn := TAU * (side + 0.5 * (ring % 2)) / sides
			var out := radius * share * (1.0 + luck.randf_range(-0.07, 0.07))
			var up := high * pow(1.0 - share, 0.85) + luck.randf_range(-0.5, 0.5) * (1.0 - share * 0.4)
			line.append(Vector3(cos(turn) * out, -0.3 if ring == rings else maxf(up, 0.1), sin(turn) * out) if ring else Vector3(0, high, 0))
		spots.append(line)
	var patches: Array[Color] = [Color(0.3, 0.22, 0.17), Color(0.38, 0.2, 0.11), Color(0.24, 0.23, 0.23), Color(0.33, 0.29, 0.24), Color(0.2, 0.25, 0.26)]
	for ring in rings:
		for side in sides:
			var a: Vector3 = spots[ring][side]
			var b: Vector3 = spots[ring][(side + 1) % sides]
			var c: Vector3 = spots[ring + 1][(side + 1) % sides]
			var d: Vector3 = spots[ring + 1][side]
			for corners: Array in [[a, b, c], [a, c, d]]:
				var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
				if normal.length() < 0.5:
					continue
				if normal.y < 0.0:
					normal = -normal
					corners.reverse()
				tool.set_normal(normal)
				tool.set_color(patches[luck.randi() % patches.size()].lightened(luck.randf_range(0.0, 0.08)) if luck.randf() < 0.9 else CAR_COLORS[luck.randi() % CAR_COLORS.size()].darkened(0.2))
				for corner: Vector3 in corners:
					tool.add_vertex(corner)
	_show(tool.commit(), _place(at), _speckled())
	# Things that stick out of it.
	for i in 11:
		var ring := luck.randi_range(1, rings - 2)
		var spot: Vector3 = spots[ring][luck.randi() % sides]
		var turn := Basis.from_euler(Vector3(luck.randf_range(-0.7, 0.7), luck.randf() * TAU, luck.randf_range(-0.7, 0.7)))
		if i < 4:
			_show(_car_mesh(luck.randi() % 16), Transform3D(turn.scaled(Vector3(1.0, 1.5, 1.0)), at + spot - Vector3.UP * 0.5), _speckled())
		elif i < 8:
			_box(Vector3(0.22, luck.randf_range(2.5, 4.5), 0.3), Transform3D(turn, at + spot), _paint(RUST if i % 2 else STEEL), false)
		else:
			_box(Vector3(1.0, 1.9, 0.95), Transform3D(turn, at + spot), _paint([Color(0.8, 0.8, 0.77), Color(0.3, 0.5, 0.5), Color(0.75, 0.55, 0.2)][i - 8], 0.5), false)


## A tower crane with a magnet, and a car that was never let go of.
func _build_crane(at: Vector3) -> void:
	var yellow := _paint(HAZARD.darkened(0.15), 0.7)
	var high := 19.0
	_box(Vector3(4.0, 1.0, 4.0), _place(at + Vector3.UP * 0.5), _paint(Color(0.45, 0.44, 0.42)), false)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			_box(Vector3(0.22, high, 0.22), _place(at + Vector3(x, high / 2.0 + 0.9, z)), yellow, false)
	for i in 9:
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			var y := 1.2 + i * 2.05
			_box(Vector3(1.8, 0.14, 0.14), Transform3D(turn, at + turn * Vector3(0, y, 0.9)), yellow, false)
			_box(Vector3(2.68, 0.11, 0.11), Transform3D(turn * Basis(Vector3.BACK, 0.84 if i % 2 else -0.84), at + turn * Vector3(0, y + 1.02, 0.9)), yellow, false)
	var top := at + Vector3.UP * (high + 1.5)
	_box(Vector3(2.4, 1.3, 2.4), _place(top), yellow, false)
	_box(Vector3(1.5, 1.7, 1.5), _place(top + Vector3(-1.9, -0.2, 0.4)), _paint(Color(0.5, 0.6, 0.65), 0.3), false)
	# The long arm reaches out over the junk, with a weight at the other end.
	var yaw := 2.5
	var turn := Basis(Vector3.UP, yaw)
	_box(Vector3(0.9, 0.9, 24.0), Transform3D(turn, top + turn * Vector3(0, 1.0, 6.5)), yellow, false)
	_box(Vector3(1.9, 1.9, 2.2), Transform3D(turn, top + turn * Vector3(0, 0.6, -5.2)), _paint(Color(0.4, 0.39, 0.38)), false)
	_box(Vector3(0.3, 3.6, 0.3), Transform3D(turn, top + Vector3.UP * 2.2), yellow, false)
	for reach: float in [14.0, -5.0]:
		var end := top + turn * Vector3(0, 1.4, reach)
		var peak := top + Vector3.UP * 3.9
		var gap := end - peak
		_tube(0.05, gap.length(), Transform3D(Basis(Quaternion(Vector3.UP, gap.normalized())), (end + peak) / 2.0), _paint(DARK), -1.0, 5)
	var hangs := top + turn * Vector3(0, 0.6, 15.5)
	_tube(0.05, 9.0, _place(hangs - Vector3.UP * 4.5), _paint(DARK), -1.0, 5)
	_tube(1.0, 0.5, _place(hangs - Vector3.UP * 9.2), _paint(STEEL, 0.5), -1.0, 16)
	_show(_car_mesh(3), Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.0, 1.6, 1.0)), hangs - Vector3.UP * (9.4 + CAR.y * 1.6)), _speckled())

#endregion
