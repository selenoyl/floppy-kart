class_name SnowShell
extends IslandShell
## Builds everything that stands on Cold Snap: a fishing village with a
## lighthouse, a logging camp, a ship that is stuck in the lake, a hill with
## radars, an inn next to a train that is stuck as well, and a ski jump.

const SNOW := Color(0.94, 0.97, 1.0)
const LOG := Color(0.52, 0.35, 0.21)
const CUT_WOOD := Color(0.86, 0.68, 0.44)
const RED := Color(0.78, 0.17, 0.14)
const PINE := Color(0.13, 0.36, 0.25)
const INN := Vector3(10.0, 3.0, 7.0)
const LOG_RADIUS := 0.17
## The boards inside the cabins.
const BOARDS := Color(0.86, 0.6, 0.36)
const PILE_RADIUS := 0.42
const PINES := 430
const YOUNG_PINES := 210
const SAPLINGS := 90
const STONES := 30
## The line of the ski jump, as how far down the map and how high, and half its
## width. Its start is in the ground.
const JUMP: Array[Vector2] = [Vector2(-7.0, 2.7), Vector2(-10.0, 1.85), Vector2(-13.0, 1.3), Vector2(-16.5, 1.2), Vector2(-20.0, 1.9), Vector2(-23.5, 3.1)]
const JUMP_HALF := 4.0
const BERGS: Array = [[Vector2(-210.0, 290.0), 26.0], [Vector2(60.0, 330.0), 34.0], [Vector2(260.0, 250.0), 20.0], [Vector2(-320.0, -330.0), 30.0], [Vector2(-60.0, -430.0), 38.0], [Vector2(240.0, -360.0), 24.0], [Vector2(430.0, -40.0), 30.0], [Vector2(-440.0, 60.0), 28.0]]

var _walls := 0


func _init() -> void:
	thatch = SNOW
	cane = WOOD
	super()


func _build_site(which: int, here: Transform3D) -> void:
	[_build_harbor, _build_camp, _build_lake, _build_radars, _build_inn][which].call(here)
	if which == 0:
		_build_mountain()
		_build_bergs()
		for i in [1, 2]:
			var at: Vector3 = IslandGround.land.level_spots[i][0]
			var size := IslandDefenses.PILLBOX
			_box(Vector3(size.x + 0.4, 0.12, size.z + 0.4), _place(at + Vector3.UP * (size.y + 0.54), IslandGround.land.looks_out(at)), _paint(SNOW), false)


#region Pieces

## There is snow on top.
func _bag_paint(i: int, under: int, row: int) -> Material:
	return _paint(SNOW.darkened(0.03 * (i % 2))) if under == 0 else super(i, under, row)


## Every other one is made of snow instead.
func _bags(at: Vector3, yaw: float, length: float, rows := 3) -> void:
	_walls += 1 if rows == 3 else 0
	if rows == 3 and _walls % 2:
		_snow_wall(at, yaw, length)
	else:
		super(at, yaw, length, rows)


## Blocks of snow like a wall of bricks, one end lower than the other.
func _snow_wall(at: Vector3, yaw: float, length: float) -> void:
	var size := Vector3(0.86, 0.42, 0.56)
	var count := roundi(length / size.x)
	for row in 3:
		for i in count - (row if row < 2 else 2):
			var along := (i - (count - 1) / 2.0 + 0.5 * (row % 2) + 0.0) * size.x
			var ground := IslandGround.on(at.x + cos(yaw) * along, at.z - sin(yaw) * along)
			var tall := size.y + (0.5 if row == 0 else 0.0)
			var place := _place(ground + Vector3.UP * (row * size.y + size.y - tall / 2.0), yaw + _luck.randf_range(-0.05, 0.05))
			_box(Vector3(size.x - 0.03, tall - 0.03, size.z + _luck.randf_range(-0.03, 0.03)), place, _paint(SNOW.darkened(0.035 * ((i + row) % 3))), false)
	for i in count:
		var along := (i - (count - 1) / 2.0) * size.x
		var tall := size.y * minf(count - i, 3.0)
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x, tall + 0.5, size.z)
		_solid(shape, _place(IslandGround.on(at.x + cos(yaw) * along, at.z - sin(yaw) * along, tall / 2.0 - 0.25), yaw))
	_block(at, Vector2(length / 2.0, 0.35), yaw)


## Round logs along the walls, with a lot of snow on the roof. The door is
## towards its own -z, as with the huts on the other island.
func _cabin(at: Vector3, yaw: float, size := HUT) -> void:
	var here := _place(at, yaw)
	var wall := _wood(BOARDS)
	var logs := _wood(LOG, 9.0)
	_box(Vector3(size.x + 0.9, 0.6, size.z + 0.9), here.translated_local(Vector3(0, -0.18, 0)), _wood(DARK_WOOD, 1.1))
	var floor_at := 0.12
	var middle := floor_at + size.y / 2.0
	var width := (size.x - DOOR) / 2.0
	# As boxes, for what it looks like inside, and a bit thicker to run into.
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			parts.append([Vector3(width, size.y, WALL), Vector3(side * (DOOR + width) / 2.0, middle, end * size.z / 2.0), Vector3(0, 0, end)])
		parts.append([Vector3(WALL, size.y - 0.04, size.z), Vector3(side * size.x / 2.0, middle - 0.02, 0), Vector3(side, 0, 0)])
		parts.append([Vector3(DOOR + 0.06, size.y - 2.26, WALL - 0.02), Vector3(0, floor_at + 2.26 + (size.y - 2.26) / 2.0, side * size.z / 2.0), Vector3(0, 0, side)])
	parts.append([Vector3(DOOR, 1.05, WALL), Vector3(0, floor_at + 0.52, size.z / 2.0), Vector3(0, 0, 1)])
	for part: Array in parts:
		_box(part[0], here.translated_local(part[1]), wall, false)
		var shape := BoxShape3D.new()
		shape.size = part[0] + (part[2] as Vector3).abs() * LOG_RADIUS
		_solid(shape, here.translated_local(part[1] + part[2] * LOG_RADIUS / 2.0))
	var lying := Basis(Vector3.BACK, PI / 2.0)
	for row in int(size.y / (LOG_RADIUS * 2.0)):
		var y := floor_at + LOG_RADIUS + row * LOG_RADIUS * 2.0
		for end: float in [-1.0, 1.0]:
			var is_open := y < floor_at + 2.26 if end < 0.0 else y > floor_at + 1.05 and y < floor_at + 2.26
			var z := end * (size.z / 2.0 + 0.08)
			if is_open:
				for side: float in [-1.0, 1.0]:
					_log(here * Transform3D(lying, Vector3(side * ((DOOR + width + 0.42) / 2.0 + 0.015), y, z)), width + 0.39, logs)
			else:
				_log(here * Transform3D(lying, Vector3(0, y, z)), size.x + 0.84, logs)
		if y + LOG_RADIUS * 2.0 > floor_at + size.y:
			continue
		for side: float in [-1.0, 1.0]:
			_log(here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * (size.x / 2.0 + 0.08), y + LOG_RADIUS, 0)), size.z + 0.84, logs)
	var rise := size.x * 0.33
	var roof := PrismMesh.new()
	roof.size = Vector3(size.x + 1.7, rise, size.z + 1.7)
	var base := floor_at + size.y - 0.05
	_show(roof, here.translated_local(Vector3(0, base + rise / 2.0, 0)), _wood(DARK_WOOD))
	_solid(roof.create_convex_shape(), here.translated_local(Vector3(0, base + rise / 2.0, 0)))
	var snow := PrismMesh.new()
	snow.size = Vector3(roof.size.x - 0.4, rise + 0.2, roof.size.z - 0.14)
	var lift := rise * 0.4 / roof.size.x * 0.8
	_show(snow, here.translated_local(Vector3(0, base + lift + snow.size.y / 2.0, 0)), _paint(SNOW))
	# The chimney goes down into the roof.
	var stone := here.translated_local(Vector3(size.x * 0.25, base + rise * 0.75, size.z * 0.22))
	_box(Vector3(0.8, rise * 1.1, 0.8), stone, _paint(ROCK))
	_box(Vector3(0.94, 0.16, 0.94), stone.translated_local(Vector3.UP * (rise * 0.55 + 0.02)), _paint(SNOW), false)
	_furnish(here, size, floor_at)
	_block(at, Vector2(size.x, size.z) / 2.0 + Vector2.ONE * 0.55, yaw)
	var inside := here * Vector3(0, 0, -size.z / 2.0 + 1.0)
	var outside := here * Vector3(0, 0, -size.z / 2.0 - 1.9)
	rooms.append([Vector2(at.x, at.z), Vector2(size.x, size.z) / 2.0, yaw, Vector2(inside.x, inside.z), Vector2(outside.x, outside.z)])


## A rug, and a lantern in two of the corners. Nothing to trip over.
func _furnish(here: Transform3D, size: Vector3, floor_at: float) -> void:
	_box(Vector3(size.x * 0.5, 0.02, size.z * 0.44), here.translated_local(Vector3(0, floor_at + 0.01, 0.1)), _paint(RED.darkened(0.15)), false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(size.x * 0.05, 0.03, size.z * 0.44 + 0.01), here.translated_local(Vector3(side * size.x * 0.19, floor_at + 0.015, 0.1)), _paint(Color(0.95, 0.82, 0.55)), false)
		var hook := here.translated_local(Vector3(side * (size.x / 2.0 - 0.45), 0, side * (size.z / 2.0 - 0.45)))
		var top := floor_at + size.y
		_tube(0.015, 0.34, hook.translated_local(Vector3.UP * (top - 0.15)), _paint(STEEL), -1.0, 6)
		_tube(0.15, 0.1, hook.translated_local(Vector3.UP * (top - 0.35)), _paint(STEEL), 0.05, 10)
		_tube(0.1, 0.22, hook.translated_local(Vector3.UP * (top - 0.5)), _glow(), -1.0, 10)
		_tube(0.13, 0.06, hook.translated_local(Vector3.UP * (top - 0.63)), _paint(STEEL), -1.0, 10)


func _glow() -> StandardMaterial3D:
	var lamp := _paint(Color(1.0, 0.86, 0.5), 0.2)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.75, 0.35)
	lamp.emission_energy_multiplier = 1.6
	return lamp


## Only to look at.
func _log(place: Transform3D, length: float, paint: Material, radius := LOG_RADIUS, sides := 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	_show(mesh, place, paint)


## Something to bump into.
func _round(radius: float, tall: float, place: Transform3D) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	_solid(shape, place)


## Six big ones on top of each other.
func _log_pile(at: Vector3, yaw: float, length := 5.0) -> void:
	var here := _place(at, yaw)
	for row in 3:
		for i in 3 - row:
			var place := here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.06 * ((i + row) % 2), PILE_RADIUS * (1.0 + row * sqrt(3.0)) - 0.05, (i - (2 - row) / 2.0) * PILE_RADIUS * 2.0))
			_tube(PILE_RADIUS, length, place, _wood(LOG.darkened(0.08 * ((i + row) % 3)), 9.0), -1.0, 12)
			_log(place, length + 0.04, _paint(CUT_WOOD), PILE_RADIUS * 0.84, 12)
			if i == 0 or row == 2 or i == 2 - row:
				# Snow lies on those that see the sky.
				_log(place.translated(Vector3.UP * 0.08), length - 0.3, _paint(SNOW), PILE_RADIUS * 0.9, 12)
	_block(at, Vector2(length / 2.0 + 0.1, PILE_RADIUS * 3.0 + 0.1), yaw)


func _stump(at: Vector3) -> void:
	_tube(0.4, 0.8, _place(at + Vector3.UP * 0.1), _wood(LOG), 0.34, 10)
	_tube(0.3, 0.03, _place(at + Vector3.UP * 0.505), _paint(CUT_WOOD), -1.0, 10)
	_block(at, Vector2.ONE * 0.4)


func _ball(radius: float, at: Vector3, paint: Material, stretch := Vector3.ONE, turn := Basis.IDENTITY, sides := 12) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = sides / 2
	_show(mesh, Transform3D(turn.scaled_local(stretch), at), paint)


## Looks at whoever passes.
func _snowman(at: Vector3, yaw: float, bucket: Color) -> void:
	var here := _place(at, yaw)
	var white := _paint(SNOW)
	for part: Vector2 in [Vector2(0.62, 0.48), Vector2(0.45, 1.24), Vector2(0.32, 1.84)]:
		_ball(part.x, here * Vector3(0, part.y, 0), white)
	for side: float in [-1.0, 1.0]:
		_ball(0.045, here * Vector3(side * 0.12, 1.93, -0.285), _paint(Color(0.05, 0.05, 0.06), 0.3), Vector3.ONE, Basis.IDENTITY, 8)
		_tube(0.03, 0.8, here * Transform3D(Basis(Vector3.BACK, -side * 1.05), Vector3(side * 0.66, 1.42, 0)), _paint(DARK_WOOD), -1.0, 6)
	_tube(0.06, 0.36, here * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 1.84, -0.45)), _paint(Color(0.95, 0.45, 0.1)), 0.01, 8)
	_tube(0.26, 0.34, here * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 2.2, 0)), _paint(bucket, 0.5), 0.2, 12)
	for i in 3:
		_ball(0.04, here * Vector3(0, 1.05 + i * 0.17, -0.425 - 0.02 * (i % 2)), _paint(Color(0.05, 0.05, 0.06), 0.3), Vector3.ONE, Basis.IDENTITY, 6)
	_round(0.55, 2.2, here.translated_local(Vector3.UP * 1.1))
	_block(at, Vector2.ONE * 0.6)


## A mesh of flat faces, each a bit lighter or darker than the next.
static func _faceted(faces: PackedVector3Array, color: Color, middle: Vector3, varies := 0.05) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, faces.size(), 3):
		var corners := [faces[i], faces[i + 1], faces[i + 2]]
		var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		if normal.dot((corners[0] + corners[1] + corners[2]) / 3.0 - middle) < 0.0:
			normal = -normal
			corners.reverse()
		for corner: Vector3 in corners:
			tool.set_color(color.darkened(varies * (i / 3 % 3)))
			tool.set_normal(normal)
			tool.add_vertex(corner)
	return tool.commit()


func _painted_by_corner() -> StandardMaterial3D:
	if "corners" not in _paints:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.8
		_paints["corners"] = paint
	return _paints["corners"]

#endregion
#region Places

## Fish come in here. Most of them stay.
func _build_harbor(here: Transform3D) -> void:
	_build_pier(here, 5.0, -26.0)
	_build_lighthouse(_near(here, -14.0, -11.0), _yaw(here, PI / 2.0))
	_cabin(_near(here, 13.0, 4.0), _yaw(here, PI / 2.0))
	_cabin(_near(here, -14.5, 5.0), _yaw(here, -PI / 2.0))
	_cabin(_near(here, -7.8, 16.0), _yaw(here))
	for spot: Vector3 in [Vector3(-3.0, -14.0, 0.2), Vector3(-5.5, -18.5, 0.1), Vector3(10.5, -13.0, -0.5)]:
		_fish_rack(_near(here, spot.x, spot.y), _yaw(here, spot.z))
	for spot: Vector3 in [Vector3(11.0, -7.0, 0.7), Vector3(14.5, -9.0, 0.4)]:
		_dory(_near(here, spot.x, spot.y), _yaw(here, spot.z), RED if spot.x < 12.0 else Color(0.2, 0.42, 0.62))
	_bags(_near(here, 0.0, -7.5), _yaw(here), 4.2)
	_bags(_near(here, -6.5, -3.0), _yaw(here, 1.1), 4.2)
	_bags(_near(here, 6.0, 5.0), _yaw(here, 0.5), 4.2)
	_crate(_near(here, 2.8, -24.0), _yaw(here, 0.3))
	_crate(_near(here, 8.3, -19.0), _yaw(here, 0.8), 1.0)
	_crate(_near(here, -8.6, 2.2), _yaw(here, 0.2))
	for spot: Vector2 in [Vector2(-9.4, -8.0), Vector2(-9.9, -7.1), Vector2(7.6, -4.6)]:
		_barrel(_near(here, spot.x, spot.y, 0.02))
	_snowman(_near(here, 1.5, 6.5), _yaw(here, 0.3), RED)
	_park(here, 2.0, 10.8, -PI / 2.0, Level.MOTOR_POOL[0])
	_flak(here, 20.8, 3.0)


## Red and white rings, with a way up to where the lamp is.
func _build_lighthouse(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	var high := 9.0
	var radius := 1.9
	_tube(2.5, 1.0, here.translated_local(Vector3.UP * 0.1), _paint(CONCRETE), -1.0, 20)
	for i in 5:
		_tube(radius, high / 5.0, here.translated_local(Vector3.UP * (i + 0.5) * high / 5.0), _paint(SNOW if i % 2 else RED, 0.6), -1.0, 20)
	for part: Array in [[2.5, 1.0, 0.1], [radius, high, high / 2.0], [2.7, 0.24, high + 0.12], [1.0, 2.0, high + 1.2]]:
		_round(part[0], part[1], here.translated_local(Vector3.UP * part[2]))
	_tube(2.7, 0.24, here.translated_local(Vector3.UP * (high + 0.12)), _paint(STEEL.lightened(0.2)), -1.0, 24)
	_tube(1.0, 0.5, here.translated_local(Vector3.UP * (high + 0.45)), _paint(RED, 0.6), -1.0, 16)
	_tube(0.92, 1.3, here.translated_local(Vector3.UP * (high + 1.3)), _glow(), -1.0, 16)
	for i in 8:
		var turn := Basis(Vector3.UP, i * PI / 4.0)
		_box(Vector3(0.09, 1.34, 0.09), here * Transform3D(turn, turn * Vector3(0, 0, 0.94) + Vector3.UP * (high + 1.3)), _paint(STEEL), false)
	var cap := high + 1.95
	_tube(1.3, 0.9, here.translated_local(Vector3.UP * (cap + 0.45)), _paint(RED, 0.6), 0.12, 16)
	_tube(0.72, 0.5, here.translated_local(Vector3.UP * (cap + 0.72)), _paint(SNOW), 0.0, 16)
	_round(1.0, 0.9, here.translated_local(Vector3.UP * (cap + 0.45)))
	# A rail around the top, open where the ladder comes up, which is at its +z.
	for i in 16:
		var turn := Basis(Vector3.UP, (i + 0.5) * TAU / 16.0)
		if i in [0, 15]:
			continue
		var side := here * Transform3D(turn, turn * Vector3(0, 0, 2.58) + Vector3.UP * (high + 0.24))
		for y: float in [0.5, 0.95]:
			_box(Vector3(1.04, 0.07, 0.07), side.translated_local(Vector3.UP * y), _paint(STEEL), false)
		var fence := BoxShape3D.new()
		fence.size = Vector3(1.04, 1.0, 0.1)
		_solid(fence, side.translated_local(Vector3.UP * 0.5))
	for i in range(1, 16):
		var turn := Basis(Vector3.UP, i * TAU / 16.0)
		_box(Vector3(0.08, 1.0, 0.08), here * Transform3D(turn, turn * Vector3(0, 0, 2.62) + Vector3.UP * (high + 0.72)), _paint(STEEL), false)
	_build_ladder(here.translated_local(Vector3(0, 0, 2.78)), high + 0.45, _paint(STEEL))
	for y: float in [2.4, 4.8, 7.2]:
		for side: float in [-0.28, 0.28]:
			_box(Vector3(0.06, 0.06, 0.95), here.translated_local(Vector3(side, y, 2.32)), _paint(STEEL), false)
	_block(at, Vector2.ONE * 2.5, yaw)


## Codfish that hang by the tail.
func _fish_rack(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	for end: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			_tube(0.07, 2.5, here * Transform3D(Basis(Vector3.RIGHT, side * 0.3), Vector3(end * 1.7, 1.02, side * 0.34)), _wood(DARK_WOOD), -1.0, 8)
	_tube(0.06, 3.9, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 2.08, 0)), _wood(WOOD), -1.0, 8)
	for i in 7:
		var x := (i - 3) * 0.42
		var silver := _paint(Color(0.62, 0.7, 0.74).darkened(0.07 * (i % 3)), 0.35)
		_ball(0.13, here * Vector3(x, 1.72, 0), silver, Vector3(0.5, 2.4, 1.0), Basis(Vector3.UP, yaw + 0.3 * (i % 2)), 8)
		_box(Vector3(0.03, 0.14, 0.2), here.translated_local(Vector3(x, 2.03, 0)), silver, false)
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, 2.1, 0.3)
	_solid(shape, here.translated_local(Vector3.UP * 1.05))
	_block(at, Vector2(1.95, 0.8), yaw)


## Keel up, for the winter.
func _dory(at: Vector3, yaw: float, color: Color) -> void:
	var here := _place(at, yaw)
	_ball(1.0, here * Vector3(0, 0.02, 0), _paint(color, 0.6), Vector3(0.85, 0.8, 2.1), here.basis, 12)
	_box(Vector3(0.1, 0.16, 3.0), here.translated_local(Vector3(0, 0.78, 0)), _paint(color.darkened(0.3), 0.6), false)
	_ball(1.0, here * Vector3(0, 0.1, 0.1), _paint(SNOW), Vector3(0.66, 0.77, 1.5), here.basis, 12)
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for i in 10:
		var turn := i * TAU / 10.0
		points.append(Vector3(sin(turn) * 0.85, 0.0, cos(turn) * 2.1))
		points.append(Vector3(sin(turn) * 0.55, 0.62, cos(turn) * 1.4))
	shape.points = points
	_solid(shape, here)
	_block(at, Vector2(0.95, 2.15), yaw)


func _build_camp(here: Transform3D) -> void:
	_build_saw(_near(here, -8.0, 9.0), _yaw(here, 0.1))
	for spot: Vector3 in [Vector3(7.5, -4.6, 0.1), Vector3(-9.0, -3.6, 0.25), Vector3(7.0, 7.5, 1.3), Vector3(-1.0, 7.8, -0.2), Vector3(-19.0, 8.0, 1.5), Vector3(18.0, 14.0, 0.6)]:
		_log_pile(_near(here, spot.x, spot.y), _yaw(here, spot.z))
	_cabin(_near(here, -17.0, -1.5), _yaw(here, -PI / 2.0))
	_cabin(_near(here, 13.5, 6.0), _yaw(here, PI / 2.0))
	_cabin(_near(here, 3.0, 16.0), _yaw(here))
	_build_tower(_near(here, 15.0, -4.5), _yaw(here))
	for spot: Vector2 in [Vector2(-3.5, -5.6), Vector2(-5.0, 3.5), Vector2(4.2, 2.8), Vector2(-12.5, 14.0), Vector2(-3.4, 18.0), Vector2(10.5, 18.0), Vector2(-14.0, 19.0)]:
		_stump(_near(here, spot.x, spot.y))
	_bags(_near(here, 1.5, -6.6), _yaw(here), 3.5)
	_bags(_near(here, -6.0, 1.0), _yaw(here, 1.2), 3.5)
	_crate(_near(here, 9.0, 1.8), _yaw(here, 0.3))
	_barrel(_near(here, -12.4, 4.2, 0.02))
	_weapon(Item.Kind.JETPACK, _near(here, -17.0, -1.5, 0.5), 45.0)
	_snowman(_near(here, 6.2, 11.6), _yaw(here, 0.2), Color(0.9, 0.7, 0.15))
	_park(here, 0.0, -20.5, PI / 2.0, Level.MOTOR_POOL[0])
	_park(here, 21.5, 1.0, 0.0, Level.MOTOR_POOL[1], 1.2)
	_flak(here, -19.0, 17.0)


## A roof on posts, with a log that is halfway through the saw.
func _build_saw(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	for x: float in [-3.4, 3.4]:
		for z: float in [-2.0, 2.0]:
			_tube(0.15, 3.3, here.translated_local(Vector3(x, 1.45, z)), _wood(DARK_WOOD), -1.0, 8)
	var roof := PrismMesh.new()
	roof.size = Vector3(5.2, 1.3, 8.2)
	var turn := Basis(Vector3.UP, PI / 2.0)
	_show(roof, here * Transform3D(turn, Vector3(0, 3.7, 0)), _wood(DARK_WOOD))
	_solid(roof.create_convex_shape(), here * Transform3D(turn, Vector3(0, 3.7, 0)))
	var snow := PrismMesh.new()
	snow.size = Vector3(4.8, 1.5, 8.06)
	_show(snow, here * Transform3D(turn, Vector3(0, 3.05 + 0.08 + 0.75, 0)), _paint(SNOW))
	_box(Vector3(5.6, 0.16, 1.1), here.translated_local(Vector3(0, 0.86, 0)), _wood())
	for x: float in [-2.5, 0.0, 2.5]:
		_box(Vector3(0.2, 1.0, 0.9), here.translated_local(Vector3(x, 0.3, 0)), _wood(DARK_WOOD))
	_tube(0.8, 0.05, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.5, 1.05, 0)), _paint(STEEL.lightened(0.45), 0.25), -1.0, 24)
	_tube(0.14, 0.12, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.5, 1.05, 0)), _paint(RED), -1.0, 12)
	# Cut in two lengthwise on the other side of the blade.
	_tube(0.34, 2.6, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-1.05, 1.27, 0)), _wood(LOG, 9.0), -1.0, 12)
	_log(here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-1.05, 1.27, 0)), 2.64, _paint(CUT_WOOD), 0.28, 12)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.9, 0.5, 0.24), here.translated_local(Vector3(1.75, 1.18, side * 0.17)), _paint(CUT_WOOD.darkened(0.05 if side > 0.0 else 0.0)))
	# What comes out of it.
	_ball(0.9, here * Vector3(0.9, 0.0, 1.35), _paint(CUT_WOOD), Vector3(1.0, 0.5, 0.75), here.basis, 10)
	_block(at, Vector2(3.7, 2.3), yaw)


func _build_lake(here: Transform3D) -> void:
	_build_trawler(_near(here, 16.0, -9.0), _yaw(here, 0.5))
	for spot: Array in [[-11.0, -8.0, 2.6, RED], [-15.5, 6.0, -1.9, Color(0.2, 0.42, 0.62)], [13.0, 9.0, 0.8, Color(0.92, 0.7, 0.18)], [-9.5, 16.5, -0.3, Color(0.25, 0.5, 0.33)]]:
		_shack(_near(here, spot[0], spot[1]), _yaw(here, spot[2]), spot[3])
	# Whoever comes off the ski jump has nothing but the flag ahead.
	for spot: Vector3 in [Vector3(7.5, -16.0, -0.3), Vector3(-7.5, 2.5, 1.3), Vector3(9.5, 6.0, -0.6), Vector3(-23.0, -5.0, 1.3), Vector3(27.0, 5.0, 1.5), Vector3(12.5, 20.5, 0.1), Vector3(-25.0, 13.0, 0.5), Vector3(37.0, -8.0, 1.2), Vector3(-38.0, 2.0, 1.7)]:
		_snow_wall(_near(here, spot.x, spot.y), _yaw(here, spot.z), 4.3)
	for spot: Vector3 in [Vector3(6.6, -3.6, 0.2), Vector3(-6.8, -4.4, 0.6), Vector3(21.0, 14.5, 0.9), Vector3(-29.0, 1.0, 0.1), Vector3(9.0, 15.0, 0.4)]:
		_ice_blocks(_near(here, spot.x, spot.y), _yaw(here, spot.z))
	_crate(_near(here, 9.4, -1.4), _yaw(here, 0.4))
	_barrel(_near(here, -8.4, -11.4, 0.02))
	_snowman(_near(here, -6.5, 9.0), _yaw(here, 2.9), Color(0.2, 0.42, 0.62))
	var runway := IslandGround.land.runway
	for side: float in [-1.0, 1.0]:
		parking.append([_place(IslandGround.on(runway.x + side * 47.0, runway.y + side * 3.2, 1.6), side * PI / 2.0), Level.MOTOR_POOL[4]])
	_flak(here, -21.0, -19.0)
	# On the shore, by the way up to the road.
	var shed: Vector3 = IslandGround.land.level_spots[3][0]
	_hangar(shed, -PI / 2.0)
	_snow_on_hangar(_place(shed, -PI / 2.0))
	parking.append([_place(shed + Vector3.UP * 1.25, -PI / 2.0), Level.MOTOR_POOL[1]])
	_park(here, 7.0, -58.0, PI, Level.MOTOR_POOL[0])


## Blocks that were sawn out of the lake.
func _ice_blocks(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	var ice := _paint(Color(0.62, 0.84, 0.94), 0.15)
	for part: Array in [[Vector3(-0.5, 0.42, 0), 0.05], [Vector3(0.52, 0.42, 0.05), -0.08], [Vector3(0.02, 1.3, 0.02), 0.25]]:
		_box(Vector3(0.95, 0.9, 0.95), here * Transform3D(Basis(Vector3.UP, part[1]), part[0]), ice)
	_block(at, Vector2(1.1, 0.6), yaw)


## Three walls and a roof around a hole in the ice.
func _shack(at: Vector3, yaw: float, color: Color) -> void:
	var here := _place(at, yaw)
	var size := Vector3(2.6, 2.1, 2.2)
	var wall := _wood(color, 9.0)
	_box(Vector3(size.x, size.y, 0.14), here.translated_local(Vector3(0, size.y / 2.0 - 0.05, size.z / 2.0)), wall)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.14, size.y - 0.02, size.z - 0.14), here.translated_local(Vector3(side * (size.x / 2.0 - 0.07), size.y / 2.0 - 0.06, 0)), wall)
	_box(Vector3(size.x + 0.5, 0.14, size.z + 0.6), here.translated_local(Vector3(0, size.y, 0)), _wood(DARK_WOOD))
	_box(Vector3(size.x + 0.3, 0.2, size.z + 0.4), here.translated_local(Vector3(0, size.y + 0.16, 0)), _paint(SNOW))
	_tube(0.48, 0.1, here.translated_local(Vector3(0, 0.0, -0.1)), _paint(SNOW), -1.0, 14)
	_tube(0.36, 0.12, here.translated_local(Vector3(0, 0.0, -0.1)), _paint(Color(0.03, 0.12, 0.2), 0.1), -1.0, 14)
	_tube(0.2, 0.42, here.translated_local(Vector3(0.75, 0.2, 0.55)), _paint(RED, 0.5), 0.24, 10)
	_round(0.24, 0.42, here.translated_local(Vector3(0.75, 0.2, 0.55)))
	_block(here * Vector3(0, 0, size.z / 2.0), Vector2(size.x / 2.0, 0.15), yaw)
	for side: float in [-1.0, 1.0]:
		_block(here * Vector3(side * size.x / 2.0, 0, 0), Vector2(0.15, size.z / 2.0), yaw)


## Came too late in the year, and leans a bit.
func _build_trawler(at: Vector3, yaw: float) -> void:
	var here := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.1), at)
	# From the stern to the bow: how far along, half as wide, and how high the deck is.
	var ribs: Array[Vector3] = [Vector3(7.6, 2.0, 2.3), Vector3(5.0, 2.7, 2.2), Vector3(0.0, 2.9, 2.2), Vector3(-4.5, 2.3, 2.5), Vector3(-7.2, 1.1, 3.0), Vector3(-8.6, 0.06, 3.4)]
	var hull := SurfaceTool.new()
	var deck := SurfaceTool.new()
	var points := PackedVector3Array()
	for tool: SurfaceTool in [hull, deck]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(tool: SurfaceTool, corners: Array, out: Vector3) -> void:
		var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		if normal.dot(out) < 0.0:
			normal = -normal
			corners.reverse()
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(normal)
			tool.set_color(Color(0.16, 0.3, 0.45) if corners[i].y > 0.95 else RED.darkened(0.25))
			tool.add_vertex(corners[i])
	for i in ribs.size():
		var rib := ribs[i]
		for side: float in [-1.0, 1.0]:
			points.append_array([Vector3(side * rib.y, rib.z, rib.x), Vector3(side * rib.y * 0.6, -1.2, rib.x * 0.92)])
		if i == ribs.size() - 1:
			continue
		var next := ribs[i + 1]
		for side: float in [-1.0, 1.0]:
			# In two bands, the lower one in another color.
			var ring := func(there: Vector3, share: float) -> Vector3: return Vector3(side * there.y * lerpf(0.6, 1.0, share), lerpf(-1.2, there.z, share), there.x * lerpf(0.92, 1.0, share))
			var low := [[ring.call(rib, 0.0), ring.call(next, 0.0), ring.call(next, 0.6), ring.call(rib, 0.6)], [ring.call(rib, 0.6), ring.call(next, 0.6), ring.call(next, 1.0), ring.call(rib, 1.0)]]
			for band: Array in low:
				add.call(hull, band, Vector3(side, 0, 0.0))
		add.call(hull, [Vector3(-rib.y * 0.6, -1.2, rib.x * 0.92), Vector3(-next.y * 0.6, -1.2, next.x * 0.92), Vector3(next.y * 0.6, -1.2, next.x * 0.92), Vector3(rib.y * 0.6, -1.2, rib.x * 0.92)], Vector3.DOWN)
		add.call(deck, [Vector3(-rib.y, rib.z - 0.02, rib.x), Vector3(-next.y, next.z - 0.02, next.x), Vector3(next.y, next.z - 0.02, next.x), Vector3(rib.y, rib.z - 0.02, rib.x)], Vector3.UP)
	for end: Vector3 in [ribs[0], ribs[-1]]:
		for band: Vector2 in [Vector2(0.0, 0.6), Vector2(0.6, 1.0)]:
			var corners := []
			for corner: Vector2 in [Vector2(-1, band.y), Vector2(1, band.y), Vector2(1, band.x), Vector2(-1, band.x)]:
				corners.append(Vector3(corner.x * end.y * lerpf(0.6, 1.0, corner.y), lerpf(-1.2, end.z, corner.y), end.x * lerpf(0.92, 1.0, corner.y)))
			add.call(hull, corners, Vector3.BACK * signf(end.x))
	_show(hull.commit(), here, _painted_by_corner())
	_show(deck.commit(), here, _wood())
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_solid(shape, here)
	# The rail, in pieces from one rib to the next.
	for i in ribs.size() - 1:
		for side: float in [-1.0, 1.0]:
			if i == 1 and side > 0.0:
				continue # Where the plank is.
			var from := Vector3(side * (ribs[i].y - 0.06), ribs[i].z + 0.3, ribs[i].x)
			var to := Vector3(side * maxf(ribs[i + 1].y - 0.06, 0.0), ribs[i + 1].z + 0.3, ribs[i + 1].x)
			_box(Vector3(0.12, 0.66, from.distance_to(to) + 0.08), here * Transform3D(Basis.looking_at(to - from), (from + to) / 2.0), _paint(SNOW.darkened(0.1), 0.6))
	_box(Vector3(4.0, 0.66, 0.12), here.translated_local(Vector3(0, 2.6, 7.52)), _paint(SNOW.darkened(0.1), 0.6))
	# The wheelhouse, a mast and a winch.
	_box(Vector3(3.2, 2.3, 2.6), here.translated_local(Vector3(0, 3.3, -2.6)), _paint(SNOW.darkened(0.06), 0.6))
	_box(Vector3(3.6, 0.2, 3.0), here.translated_local(Vector3(0, 4.5, -2.6)), _paint(RED, 0.6))
	_box(Vector3(3.3, 0.16, 2.7), here.translated_local(Vector3(0, 4.66, -2.6)), _paint(SNOW), false)
	var glass := _paint(Color(0.12, 0.2, 0.26), 0.2)
	for x: float in [-1.0, 0.0, 1.0]:
		_box(Vector3(0.8, 0.7, 0.06), here.translated_local(Vector3(x, 3.75, -3.91)), glass, false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.06, 0.7, 1.4), here.translated_local(Vector3(side * 1.61, 3.75, -2.7)), glass, false)
	_tube(0.14, 7.0, here.translated_local(Vector3(0, 5.5, 0.4)), _wood(DARK_WOOD), 0.09, 8)
	_tube(0.09, 4.6, here * Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(0, 5.1, 2.4)), _wood(DARK_WOOD), 0.06, 8)
	_tube(0.5, 1.5, here * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 2.75, 4.6)), _paint(STEEL), -1.0, 14)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.14, 0.9, 0.9), here.translated_local(Vector3(side * 0.8, 2.6, 4.6)), _paint(RED, 0.6))
	# A plank to walk up, on the side it leans to.
	var top := here * Vector3(2.75, 2.2, 2.5)
	var foot := here * Vector3(8.6, 0, 2.5)
	foot.y = at.y - 0.02
	var turn := Basis.looking_at(foot - top)
	_box(Vector3(1.5, 0.14, top.distance_to(foot)), Transform3D(turn, (top + foot) / 2.0 - turn.y * 0.06), _wood())
	_block(here * Vector3(5.6, 0, 2.5), Vector2(3.0, 0.9), yaw)
	_block(at, Vector2(3.0, 8.6), yaw)
	# The ice has given way a bit around it.
	for i in 16:
		var by := i * TAU / 16.0 + 0.2
		var near := Vector3(sin(by) * 3.6, 0, cos(by) * 8.6)
		if near.x > 2.0 and absf(near.z - 2.5) < 1.6:
			continue
		var broken := _place(at, yaw) * Transform3D(Basis(Vector3.UP, by + _luck.randf()) * Basis(Vector3.RIGHT, _luck.randf_range(0.15, 0.5)), near)
		_box(Vector3(_luck.randf_range(1.0, 1.7), 0.5, _luck.randf_range(0.7, 1.2)), broken, _paint(Color(0.72, 0.89, 0.96), 0.2))


func _build_radars(here: Transform3D) -> void:
	var at: Vector3 = IslandGround.land.level_spots[0][0]
	_build_bunker(at, _yaw(here))
	_box(Vector3(BUNKER.x + 0.3, 0.08, BUNKER.z + 0.3), _place(at + Vector3.UP * (BUNKER.y + 0.54), _yaw(here)), _paint(SNOW), false)
	_radome(_near(here, -14.0, -12.5), 3.1)
	_radome(_near(here, 14.0, -21.0), 2.2)
	_dish(_near(here, -9.5, -22.5), _yaw(here, 0.4))
	_bags(_near(here, -8.0, 1.5), _yaw(here, 0.9), 4.2)
	_bags(_near(here, 8.5, 2.0), _yaw(here, -0.9), 4.2)
	_bags(_near(here, 8.0, -7.5), _yaw(here, 0.3), 3.5)
	_crate(_near(here, -6.4, -5.0), _yaw(here, 0.2))
	_barrel(_near(here, 5.4, -4.6, 0.02))
	_snowman(_near(here, -5.0, -25.5), _yaw(here), OLIVE)
	_park(here, -14.0, 3.0, PI / 2.0, Level.MOTOR_POOL[0])
	_park(here, 15.0, 3.5, -PI / 2.0, null, 0.6)
	_flak(here, 15.5, -7.0)


## A white ball of flat panels on a round foot.
func _radome(at: Vector3, radius: float) -> void:
	var foot := radius * 0.74
	_tube(foot, 2.0, _place(at + Vector3.UP * 0.2), _paint(CONCRETE), -1.0, 16)
	var middle := 1.2 + sqrt(radius * radius - foot * foot)
	var faces := PackedVector3Array()
	var sides := 12
	var rings := 7
	var corner := func(ring: int, side: int) -> Vector3:
		var tilt := PI * ring / rings
		var turn := (side + 0.5 * (ring % 2)) * TAU / sides
		return Vector3(sin(tilt) * cos(turn), cos(tilt), sin(tilt) * sin(turn)) * radius
	for ring in rings:
		for side in sides:
			var a: Vector3 = corner.call(ring, side)
			var b: Vector3 = corner.call(ring, side + 1)
			var c: Vector3 = corner.call(ring + 1, side)
			var d: Vector3 = corner.call(ring + 1, side + 1)
			if ring % 2:
				if ring > 0: faces.append_array([a, b, d])
				if ring < rings - 1: faces.append_array([a, d, c])
			else:
				if ring > 0: faces.append_array([a, b, c])
				if ring < rings - 1: faces.append_array([b, d, c])
				else: faces.append_array([])
			if ring == 0:
				faces.append_array([a, d, c])
	_show(_faceted(faces, SNOW, Vector3.ZERO, 0.06), _place(at + Vector3.UP * middle), _painted_by_corner())
	var ball := SphereShape3D.new()
	ball.radius = radius * 0.98
	_solid(ball, _place(at + Vector3.UP * middle))
	_round(foot, 2.0, _place(at + Vector3.UP * 0.2))
	_block(at, Vector2.ONE * (radius + 0.1))


## Listens to the sky. Nothing so far.
func _dish(at: Vector3, yaw: float) -> void:
	var here := _place(at, yaw)
	_tube(0.9, 0.7, here.translated_local(Vector3.UP * 0.1), _paint(CONCRETE), -1.0, 14)
	_round(0.9, 0.7, here.translated_local(Vector3.UP * 0.1))
	_tube(0.22, 3.2, here.translated_local(Vector3.UP * 1.8), _paint(STEEL.lightened(0.2)), -1.0, 10)
	var head := here * Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 3.5, -0.25))
	_tube(0.35, 0.7, head, _paint(SNOW.darkened(0.12), 0.5), 2.0, 20)
	_round(1.6, 0.5, head.translated_local(Vector3.UP * 0.1))
	_tube(1.75, 0.04, head.translated_local(Vector3.UP * 0.35), _paint(SNOW.darkened(0.28), 0.5), -1.0, 20)
	_tube(0.05, 1.3, head.translated_local(Vector3.UP * 0.95), _paint(STEEL), -1.0, 8)
	_ball(0.16, head * Vector3(0, 1.6, 0), _paint(RED), Vector3.ONE, Basis.IDENTITY, 10)
	_block(at, Vector2.ONE * 0.9)


## Guests came for one night, in November.
func _build_inn(here: Transform3D) -> void:
	var inn := _near(here, 9.6, 15.0)
	_cabin(inn, _yaw(here), INN)
	var board := _place(inn, _yaw(here)).translated_local(Vector3(0, INN.y + 0.62, -(INN.z + 1.7) / 2.0 - 0.05))
	_box(Vector3(5.4, 0.86, 0.12), board, _paint(RED, 0.6), false)
	_sign(board.translated_local(Vector3(0, 0, -0.07)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), "THE SNOWED INN", 0.0072)
	_cabin(_near(here, -15.0, 4.0), _yaw(here, -PI / 2.0))
	_cabin(_near(here, 15.0, 3.5), _yaw(here, PI / 2.0))
	_build_train(here)
	_bags(_near(here, 0.0, -5.0), _yaw(here), 4.2)
	_bags(_near(here, -7.0, 2.0), _yaw(here, 1.3), 4.2)
	_bags(_near(here, 7.5, 5.0), _yaw(here, 0.7), 4.2)
	_crate(_near(here, 5.0, -2.8), _yaw(here, 0.2))
	_crate(_near(here, -9.0, 10.5), _yaw(here, 0.6), 1.0)
	_barrel(_near(here, 3.0, 9.6, 0.02))
	_barrel(_near(here, 2.3, 8.9, 0.02))
	_weapon(Item.Kind.JETPACK, _near(here, 9.6, 15.0, 0.5), 45.0)
	_snowman(_near(here, -3.4, 6.6), _yaw(here, 0.1), Color(0.25, 0.5, 0.33))
	_park(here, -7.0, -4.8, PI / 2.0, Level.MOTOR_POOL[0])
	_park(here, 19.5, -3.4, -PI / 2.0, null, 0.6)
	_flak(here, 21.0, 12.0)


func _sign(place: Transform3D, text: String, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = LILITA
	label.font_size = 96
	label.pixel_size = size
	label.outline_size = 0
	label.modulate = Color(0.97, 0.95, 0.88)
	label.shaded = true
	label.double_sided = false
	label.transform = place
	add_child(label)


## Along the road behind the flag, with its nose in a heap of snow.
func _build_train(here: Transform3D) -> void:
	var line := _near(here, 0.0, -12.0)
	var track := _place(line, _yaw(here))
	for side: float in [-0.75, 0.75]:
		_box(Vector3(41.0, 0.14, 0.1), track.translated_local(Vector3(0, 0.14, side)), _paint(STEEL), false)
	for i in 55:
		_box(Vector3(0.26, 0.14, 2.1), track.translated_local(Vector3((i - 27) * 0.75, 0.02, 0)), _wood(DARK_WOOD), false)
	_build_engine(track.translated_local(Vector3(12.6, 0.2, 0)))
	_build_wagon(track.translated_local(Vector3(4.9, 0.2, 0)), Color(0.55, 0.2, 0.15))
	_build_wagon(track.translated_local(Vector3(-2.3, 0.2, 0)), Color(0.24, 0.38, 0.3))
	# One with logs, as there is a camp on the other side.
	var flat := track.translated_local(Vector3(-9.5, 0.2, 0))
	_bogie(flat, 6.4)
	_box(Vector3(6.6, 0.26, 2.5), flat.translated_local(Vector3(0, 0.95, 0)), _wood())
	for row in 2:
		for i in 3 - row:
			var place := flat * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 1.08 + 0.36 + row * 0.62, (i - (2 - row) / 2.0) * 0.72))
			_tube(0.36, 6.0, place, _wood(LOG.darkened(0.08 * i), 9.0), -1.0, 12)
			_log(place, 6.04, _paint(CUT_WOOD), 0.3, 12)
	for x: float in [-2.4, 2.4]:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.14, 1.5, 0.12), flat.translated_local(Vector3(x, 1.7, side * 1.18)), _paint(STEEL))
	_block(track * Vector3(2.0, 0, 0), Vector2(15.4, 1.6), _yaw(here))
	# The snow it got stuck in, and a stop at the other end.
	_ball(1.0, track * Vector3(18.6, 0.0, 0.3), _paint(SNOW), Vector3(3.0, 1.9, 3.0), track.basis, 14)
	_ball(1.0, track * Vector3(17.2, 0.0, -1.6), _paint(SNOW), Vector3(2.2, 1.2, 2.0), track.basis, 12)
	var heap := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for i in 12:
		var way := Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0))
		points.append_array([way * 3.0, way * 2.2 + Vector3.UP * 1.25, way * 1.0 + Vector3.UP * 1.75])
	heap.points = points
	_solid(heap, track.translated_local(Vector3(18.6, 0.0, 0.3)))
	_block(track * Vector3(18.6, 0, 0), Vector2(3.0, 3.1), _yaw(here))
	_box(Vector3(0.4, 1.3, 2.2), track.translated_local(Vector3(-20.2, 0.5, 0)), _paint(RED, 0.6))
	_block(track * Vector3(-20.2, 0, 0), Vector2(0.4, 1.2), _yaw(here))


func _bogie(here: Transform3D, long: float) -> void:
	for x: float in [-long / 2.0 + 0.9, long / 2.0 - 0.9]:
		_tube(0.07, 1.45, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.45, 0)), _paint(STEEL), -1.0, 8)
		_box(Vector3(0.9, 0.46, 1.1), here.translated_local(Vector3(x, 0.65, 0)), _paint(STEEL.darkened(0.2)), false)
		for side: float in [-1.0, 1.0]:
			_tube(0.44, 0.13, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.45, side * 0.75)), _paint(STEEL.darkened(0.3), 0.5), -1.0, 16)
			_tube(0.16, 0.14, here * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.45, side * 0.79)), _paint(RED), -1.0, 10)
	# What holds it to the next one.
	_box(Vector3(long + 1.1, 0.16, 0.24), here.translated_local(Vector3(0, 0.72, 0)), _paint(STEEL.darkened(0.2)), false)


## Open on both sides, with a plank up to each door.
func _build_wagon(here: Transform3D, color: Color) -> void:
	var size := Vector3(6.4, 2.3, 2.7)
	var wide := 2.2
	var wall := _wood(color, 9.0)
	_bogie(here, size.x)
	_box(Vector3(size.x, 0.26, size.z), here.translated_local(Vector3(0, 0.95, 0)), _wood())
	var middle := 1.08 + size.y / 2.0
	for end: float in [-1.0, 1.0]:
		_box(Vector3(0.14, size.y, size.z), here.translated_local(Vector3(end * (size.x / 2.0 - 0.07), middle, 0)), wall)
		var part := (size.x - wide) / 2.0
		for side: float in [-1.0, 1.0]:
			_box(Vector3(part - 0.14, size.y - 0.01, 0.14), here.translated_local(Vector3(end * (wide + part - 0.14) / 2.0, middle, side * (size.z / 2.0 - 0.07))), wall)
			_box(Vector3(0.1, size.y + 0.02, 0.2), here.translated_local(Vector3(end * wide / 2.0, middle, side * (size.z / 2.0 - 0.07))), _wood(DARK_WOOD))
	var top := 1.08 + size.y
	_box(Vector3(size.x + 0.3, 0.16, size.z + 0.3), here.translated_local(Vector3(0, top + 0.07, 0)), _paint(color.darkened(0.4), 0.6))
	_box(Vector3(size.x + 0.1, 0.2, size.z + 0.1), here.translated_local(Vector3(0, top + 0.24, 0)), _paint(SNOW))
	for side: float in [-1.0, 1.0]:
		var high := here * Vector3(0, 1.07, side * (size.z / 2.0 - 0.05))
		var low := here * Vector3(0, -0.24, side * (size.z / 2.0 + 2.9))
		var turn := Basis.looking_at(low - high)
		_box(Vector3(1.7, 0.12, high.distance_to(low)), Transform3D(turn, (high + low) / 2.0 - turn.y * 0.05), _wood(WOOD, 1.7))
	_block(here.origin, Vector2(1.0, 4.4), here.basis.get_euler().y)


## Its front is towards +x.
func _build_engine(here: Transform3D) -> void:
	var green := _paint(Color(0.1, 0.27, 0.2), 0.5)
	var black := _paint(Color(0.1, 0.1, 0.11), 0.5)
	var red := _paint(RED, 0.5)
	var brass := _paint(Color(0.85, 0.65, 0.25), 0.3)
	var along := Basis(Vector3.BACK, PI / 2.0)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	_box(Vector3(7.8, 0.3, 1.9), here.translated_local(Vector3(-0.1, 1.05, 0)), red)
	_tube(0.95, 4.4, here * Transform3D(along, Vector3(1.0, 2.1, 0)), green, -1.0, 18)
	for x: float in [-0.4, 1.0, 2.2]:
		_tube(0.97, 0.1, here * Transform3D(along, Vector3(x, 2.1, 0)), brass, -1.0, 18)
	_tube(0.98, 0.5, here * Transform3D(along, Vector3(3.3, 2.1, 0)), black, -1.0, 18)
	_tube(0.7, 0.1, here * Transform3D(along, Vector3(3.58, 2.1, 0)), _paint(STEEL), -1.0, 18)
	_round(0.97, 4.8, here * Transform3D(along, Vector3(1.2, 2.1, 0)))
	_tube(0.3, 1.0, here.translated_local(Vector3(2.9, 3.4, 0)), black, 0.38, 14)
	_tube(0.46, 0.14, here.translated_local(Vector3(2.9, 3.94, 0)), black, -1.0, 14)
	_ball(0.42, here * Vector3(1.5, 2.98, 0), brass, Vector3.ONE, Basis.IDENTITY, 12)
	_tube(0.2, 0.3, here * Transform3D(along, Vector3(3.55, 3.15, 0)), brass, -1.0, 12)
	_box(Vector3(0.3, 0.3, 0.2), here.translated_local(Vector3(3.3, 3.1, 0)), black, false)
	_box(Vector3(2.5, 2.5, 2.5), here.translated_local(Vector3(-2.35, 2.4, 0)), green)
	_box(Vector3(2.9, 0.16, 2.9), here.translated_local(Vector3(-2.35, 3.7, 0)), black)
	_box(Vector3(2.7, 0.2, 2.7), here.translated_local(Vector3(-2.35, 3.87, 0)), _paint(SNOW))
	var glass := _paint(Color(0.12, 0.2, 0.26), 0.2)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.3, 0.8, 0.06), here.translated_local(Vector3(-2.35, 2.95, side * 1.25)), glass, false)
		_box(Vector3(0.06, 0.6, 0.5), here.translated_local(Vector3(-1.1, 3.15, side * 0.95)), glass, false)
		for x: float in [-2.6, -0.9, 0.8]:
			_tube(0.66, 0.14, here * Transform3D(across, Vector3(x, 0.66, side * 0.76)), red, -1.0, 20)
			_tube(0.5, 0.17, here * Transform3D(across, Vector3(x, 0.66, side * 0.76)), black, -1.0, 20)
			_tube(0.14, 0.24, here * Transform3D(across, Vector3(x, 0.66, side * 0.76)), brass, -1.0, 10)
		_tube(0.42, 0.13, here * Transform3D(across, Vector3(2.7, 0.44, side * 0.76)), black, -1.0, 16)
		_box(Vector3(3.9, 0.14, 0.08), here.translated_local(Vector3(-0.9, 0.56, side * 0.9)), _paint(STEEL.lightened(0.3), 0.3), false)
		# The plow.
		_box(Vector3(1.9, 1.5, 0.14), here * Transform3D(Basis(Vector3.UP, side * 0.72), Vector3(4.15, 0.82, side * 0.62)), _paint(STEEL.lightened(0.1), 0.5))
	for x: float in [-2.6, -0.9, 0.8, 2.7]:
		_tube(0.08, 1.5, here * Transform3D(across, Vector3(x, 0.66 if x < 2.0 else 0.44, 0)), _paint(STEEL), -1.0, 8)
	_box(Vector3(5.4, 0.9, 1.0), here.translated_local(Vector3(-0.1, 0.72, 0)), black)

#endregion
#region The mountain and the sea

func _build_mountain() -> void:
	var land: SnowLand = IslandGround.land
	_cabin(land.level_spots[4][0], PI / 2.0)
	_flak(_place(land.level_spots[5][0]), 0.0, 0.0)
	# The gate at the top of the slope.
	var gate := IslandGround.on(0.0, land.center.y + SnowLand.SLOPE.y - 2.0)
	for side: float in [-1.0, 1.0]:
		var foot := IslandGround.on(side * 6.4, gate.z)
		_tube(0.2, 5.6, _place(foot + Vector3.UP * 2.3), _wood(DARK_WOOD), -1.0, 10)
		_block(foot, Vector2.ONE * 0.3)
	var beam := gate + Vector3.UP * 4.6
	_box(Vector3(13.6, 0.3, 0.3), _place(beam), _wood(DARK_WOOD))
	_box(Vector3(7.0, 1.2, 0.14), _place(beam + Vector3(0, -0.6, 0.0)), _paint(RED, 0.6))
	for side: float in [-1.0, 1.0]:
		_sign(_place(beam + Vector3(0, -0.66, side * 0.08), 0.0 if side > 0.0 else PI), "THE BIG DROP", 0.0098)
	# Poles along both sides of it.
	for i in 6:
		for side: float in [-1.0, 1.0]:
			var at := IslandGround.on(side * (SnowLand.SLOPE_HALF + 1.2), gate.z - 8.0 - i * 8.4)
			_tube(0.07, 1.9, _place(at + Vector3.UP * 0.65), _paint(Color(0.95, 0.45, 0.1)), -1.0, 8)
			_box(Vector3(0.5, 0.3, 0.03), _place(at + Vector3(side * 0.28, 1.4, 0)), _paint(RED), false)
			_block(at, Vector2.ONE * 0.2)
	_build_jump()


## Up again at the end of the slope, closed all around.
func _build_jump() -> void:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bottom := SnowLand.ICE - 0.4
	var face := func(corners: Array, normal: Vector3) -> void:
		if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normal) < 0.0:
			corners.reverse()
		for i: int in [0, 1, 2, 0, 2, 3]:
			wood.set_normal(normal)
			wood.add_vertex(corners[i])
	for i in JUMP.size() - 1:
		var from := JUMP[i]
		var to := JUMP[i + 1]
		var corners: Array[Vector3] = []
		for side: float in [-JUMP_HALF, JUMP_HALF]:
			corners.append_array([Vector3(side, from.y, from.x), Vector3(side, to.y, to.x), Vector3(side, bottom, to.x), Vector3(side, bottom, from.x)])
		face.call([corners[0], corners[1], corners[5], corners[4]], Vector3(0, from.x - to.x, to.y - from.y).normalized())
		face.call([corners[0], corners[1], corners[2], corners[3]], Vector3.LEFT)
		face.call([corners[4], corners[5], corners[6], corners[7]], Vector3.RIGHT)
		if i == 0:
			face.call([corners[0], corners[4], corners[7], corners[3]], Vector3.BACK)
		if i == JUMP.size() - 2:
			face.call([corners[1], corners[5], corners[6], corners[2]], Vector3.FORWARD)
		var shape := ConvexPolygonShape3D.new()
		shape.points = PackedVector3Array(corners)
		_solid(shape, Transform3D.IDENTITY)
	_show(wood.commit(), Transform3D.IDENTITY, _wood(WOOD, 1.2))
	var last := JUMP[-1]
	_box(Vector3(JUMP_HALF * 2.0 - 0.1, 0.24, 0.12), _place(Vector3(0, last.y - 0.16, last.x)), _paint(RED), false)
	_block(Vector3(0, 0, (JUMP[0].x + last.x) / 2.0), Vector2(JUMP_HALF + 0.3, (JUMP[0].x - last.x) / 2.0))


## Far out, where hardly anybody gets.
func _build_bergs() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for berg: Array in BERGS:
		var points := PackedVector3Array()
		var size: float = berg[1]
		for ring in 4:
			for i in 7:
				var turn := (i + 0.5 * (ring % 2)) * TAU / 7.0
				var wide: float = [1.05, 0.95, 0.6, 0.18][ring] * luck.randf_range(0.75, 1.1)
				points.append(Vector3(sin(turn) * wide * size, [-4.0, size * 0.14, size * luck.randf_range(0.34, 0.6), size * luck.randf_range(0.66, 0.9)][ring], cos(turn) * wide * size * 0.8))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var place := _place(Vector3(berg[0].x, 0, berg[0].y), luck.randf() * TAU)
		_solid(shape, place)
		_show(_faceted(_hull_faces(shape), Color(0.84, 0.93, 0.99), Vector3(0, size * 0.25, 0), 0.07), place, _painted_by_corner())


static func _hull_faces(shape: ConvexPolygonShape3D) -> PackedVector3Array:
	return shape.get_debug_mesh().get_faces()


## On ice, in the way of the ski jump or up in the clouds there is nothing.
func _grow_things() -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	_leaves = StaticBody3D.new()
	_leaves.name = "Leaves"
	_leaves.collision_layer = LEAVES
	_leaves.collision_mask = 0
	add_child(_leaves)
	_scatter(STONES, 1.5, Vector2(-INF, 0.93), _grow_rock)
	var pines: Array[Mesh] = [pine_mesh(6.0, 1.9, 1), pine_mesh(7.4, 2.1, 2), pine_mesh(8.6, 2.2, 3)]
	_scatter(PINES, 0.9, Vector2(-INF, 0.84), func(at: Vector3) -> void:
		var which := _luck.randi() % 3
		_show(pines[which], Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * _luck.randf_range(0.85, 1.15)), at + Vector3.DOWN * 0.2), paint)
		var trunk := CylinderShape3D.new()
		trunk.radius = 0.3
		trunk.height = 4.0
		_solid(trunk, _place(at + Vector3.UP * 1.9))
		_hide(1.35, at + Vector3.UP * 1.7)
		_hide(1.3, at + Vector3.UP * 3.6)
		_block(at, Vector2.ONE * 0.4))
	var young: Array[Mesh] = [young_mesh(4), young_mesh(5)]
	_scatter(YOUNG_PINES, 1.2, Vector2(-INF, 0.88), func(at: Vector3) -> void:
		var size := _luck.randf_range(0.85, 1.2)
		var turn := _luck.randf() * TAU
		var leaning := lean(at) * Basis(Vector3.UP, turn)
		_show(young[_luck.randi() % 2], Transform3D(leaning.scaled(Vector3.ONE * size), at + Vector3.DOWN * 0.1), paint)
		for x: float in [-0.95, 0.0, 0.95]:
			_hide(0.75 * size, at + leaning * Vector3(x, 0.75, 0) * size))
	var sapling := pine_mesh(1.1, 0.5, 6)
	_scatter(SAPLINGS, 0.5, Vector2(-INF, 0.88), func(at: Vector3) -> void:
		_show(sapling, Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * _luck.randf_range(0.8, 1.4)), at + Vector3.DOWN * 0.08), paint))


## Trees are wide here, so they stay out of the way of the big guns.
func _is_free(place: Vector2, room: float) -> bool:
	return super(place, room) and not parking.any(func(stand: Array) -> bool: return stand[1] and stand[1].is_fixed and place.distance_to(Vector2(stand[0].origin.x, stand[0].origin.z)) < 5.0 + room)


## With a cap of snow.
func _grow_rock(at: Vector3) -> void:
	var size := _luck.randf_range(0.9, 1.8)
	var turn := Basis(Vector3.UP, _luck.randf() * TAU)
	_ball(1.0, at + Vector3.UP * size * 0.25, _paint(Color(0.38, 0.4, 0.45)), Vector3(1.2, 1.0, 0.95) * size, turn, 8)
	_ball(1.0, at + Vector3.UP * size * 0.52, _paint(SNOW), Vector3(1.0, 0.8, 0.8) * size, turn, 8)
	var ball := SphereShape3D.new()
	ball.radius = size
	_solid(ball, _place(at + Vector3.UP * size * 0.28))
	_block(at, Vector2.ONE * size * 1.1)


## Cones on top of each other, with snow on each, around a trunk.
static func pine_mesh(tall: float, wide: float, number: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_pine(tool, Vector3.ZERO, tall, wide, number)
	tool.index()
	return tool.commit()


## Three small ones that have grown into one another.
static func young_mesh(number: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector3(0, 0, 0), 2.3, 0.95], [Vector3(-1.0, 0, 0.25), 1.8, 0.8], [Vector3(1.05, 0, -0.2), 1.9, 0.82]]:
		_add_pine(tool, part[0], part[1], part[2], number + int(part[1] * 10.0))
	tool.index()
	return tool.commit()


static func _add_pine(tool: SurfaceTool, at: Vector3, tall: float, wide: float, number: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var sides := 9
	var trunk := wide * 0.13
	for side in 6:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var turn := (side + corner.x) * TAU / 6.0
			var out := Vector3(cos(turn), 0, sin(turn))
			tool.set_color(DARK_WOOD)
			tool.set_normal(out)
			tool.add_vertex(at + out * trunk * (1.0 if corner.y == 0 else 0.7) + Vector3.UP * (tall * 0.35 * corner.y))
	var tiers := 4 if tall > 3.0 else 3
	for tier in tiers:
		var share := float(tier) / tiers
		var low := tall * (0.11 + share * 0.72)
		var high := low + tall * (0.36 if tier < tiers - 1 else 0.89 - share * 0.72)
		var out := wide * (1.0 - share * 0.72)
		var green := PINE.lightened(0.03 + 0.05 * tier).darkened(luck.randf_range(0.0, 0.12))
		var spin := luck.randf() * TAU
		for side in sides:
			var rim: Array[Vector3] = []
			for i in 2:
				var turn := spin + (side + i) * TAU / sides
				# Every other branch hangs lower and reaches further.
				var is_long := (side + i) % 2 == 0 and side + i < sides
				rim.append(Vector3(cos(turn), 0, sin(turn)) * out * (1.0 if is_long else 0.8) + Vector3.UP * (low - (0.06 * tall * (1.0 - share) if is_long else 0.0)))
			var top := Vector3.UP * high
			var edge: Array[Vector3] = [rim[0].lerp(top, 0.3), rim[1].lerp(top, 0.3)]
			var normal := (rim[0] + rim[1]).slide(Vector3.UP).normalized() * 0.75 + Vector3.UP * 0.65
			# Snow above, needles below, and their dark side from underneath.
			for part: Array in [[[edge[0], top, edge[1]], SNOW, normal], [[rim[0], edge[0], edge[1]], green, normal], [[rim[0], edge[1], rim[1]], green, normal], [[rim[1], Vector3.UP * (low + 0.08 * tall), rim[0]], green.darkened(0.45), Vector3.DOWN]]:
				for corner: Vector3 in part[0]:
					tool.set_color(part[1])
					tool.set_normal((part[2] as Vector3).normalized())
					tool.add_vertex(at + corner)

#endregion


## Lies on the upper boards of its round roof, a little over both ends.
func _snow_on_hangar(here: Transform3D) -> void:
	var radius := 5.55
	for i in range(3, 9):
		var angle := PI * (i + 0.5) / 12.0
		var thick := 0.16 if i in [3, 8] else 0.26
		var place := here * Transform3D(Basis(Vector3.BACK, angle - PI / 2.0), Vector3(cos(angle), sin(angle), 0) * (radius + thick / 2.0 - 0.06))
		_box(Vector3(2.0 * radius * tan(PI / 24.0) + (0.0 if i in [3, 8] else 0.14), thick, 11.3 - 0.2 * absf(i - 5.6)), place, _paint(SNOW.darkened(0.025 * (i % 2))))
