class_name IslandDefenses
## What keeps people from just walking in: trenches, steel tank traps on the
## beaches, rows of concrete teeth that people call toblerones, and a small
## bunker at either tip of the island.

const BOARD := 0.28
const PILLBOX := Vector3(5.6, 2.3, 4.6)
const PILLBOX_WALL := 0.45
## Tank traps are three steel beams, this long and this thick.
const BEAM := 2.1
const THICK := 0.2
const TOOTH := Vector3(1.2, 1.05, 0.32)
const TEETH_APART := 1.95
## Rows of teeth that run out into the water, as how far round and on which side.
const JETTIES: Array[Vector2] = [Vector2(-1.27, -1.0), Vector2(0.8, -1.0), Vector2(1.27, -1.0), Vector2(-0.52, 1.0), Vector2(0.78, 1.0)]
## How far beyond the beach those go. Boats keep further out.
const JETTY_REACH := 13.0
## Boats come ashore here, and what comes out of them walks on inland.
const LANE := 8.0

static var _tooth: ArrayMesh
static var _fenders: StaticBody3D


static func build(shell: IslandShell) -> void:
	_fenders = StaticBody3D.new()
	_fenders.name = "Fenders"
	_fenders.collision_layer = Dummy.HULLS
	_fenders.collision_mask = 0
	shell.add_child(_fenders)
	for line in IslandGround.TRENCHES:
		_trench(shell, line)
	for i in [1, 2]:
		_pillbox(shell, IslandGround.LEVEL_SPOTS[i][0])
	for jetty in JETTIES:
		_jetty(shell, jetty.x, jetty.y)


## After everything that has a place of its own.
static func scatter(shell: IslandShell) -> void:
	# On top of the hill, on the side of the sea.
	var hill := IslandShell.site(1)
	_teeth(shell, [hill * Vector3(-13.5, 0, -11.0), hill * Vector3(-12.0, 0, -4.5), hill * Vector3(-7.0, 0, -1.2)], 1)
	for i in [1, 2]:
		var here := _pillbox_place(IslandGround.LEVEL_SPOTS[i][0])
		_teeth(shell, [here * Vector3(-9.5, 0, -4.0), here * Vector3(-4.5, 0, -7.5), here * Vector3(4.5, 0, -7.5), here * Vector3(9.5, 0, -4.0)], 2)
	shell._scatter(36, 1.3, Vector2(0.0, 1.02), func(at: Vector3) -> void: _trap(shell, at), Vector2(5.0, 90.0))
	shell._scatter(46, 1.3, Vector2(0.86, 1.01), func(at: Vector3) -> void: _trap(shell, at), Vector2(-INF, 5.0))


## Where boats with robots come ashore, and where they go through the island.
static func is_lane(place: Vector2) -> bool:
	if IslandGround.channel(place.x, place.y) > 0.76:
		return true
	var there := IslandGround.round_of(place.x, place.y)
	for i in IslandGround.POSTS.size():
		for side: float in [-1.0, 1.0]:
			var end := move_toward(IslandGround.POSTS[i].x, side * IslandMap.SHIPS_AT, IslandMap.LANDS_BESIDE)
			if absf(there.x - end) * IslandGround.RADIUS < LANE:
				return true
	return false


## So that a boat stops there, and doesn't end up on top.
static func _fend(at: Vector3, yaw: float, size: Vector2) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = BoxShape3D.new()
	holder.shape.size = Vector3(size.x, 5.0, size.y)
	holder.position = at
	holder.rotation.y = yaw
	_fenders.add_child(holder)


#region Trenches

static func _trench(shell: IslandShell, line: PackedVector2Array) -> void:
	var sides := IslandGround.trench_sides(line)
	var woods: Array[Material] = [shell._wood(IslandShell.WOOD.darkened(0.12), 2.3), shell._wood(IslandShell.DARK_WOOD.lightened(0.08), 2.7)]
	for piece in line.size() - 1:
		var from := line[piece]
		var to := line[piece + 1]
		var long := from.distance_to(to)
		var way := (to - from) / long
		var yaw := atan2(-way.y, way.x)
		var middle := (from + to) / 2.0
		shell._block(Vector3(middle.x, 0, middle.y), Vector2(long / 2.0 + 0.3, IslandGround.TRENCH_HALF + 0.25), yaw)
		for half in 2:
			_boards(shell, line, sides, piece, half, yaw, woods)
		_duckboards(shell, line, sides, piece, yaw)
		# Bags along the edge on the side of the sea.
		var out := Vector2(-way.y, way.x)
		if IslandGround.shore(middle.x + out.x, middle.y + out.y) < IslandGround.shore(middle.x, middle.y):
			out = -out
		# With some on the other side as well, what drives in would be shut in.
		var at := middle + out * (IslandGround.TRENCH_HALF + 0.45) + way * (0.9 * (piece - 1))
		shell._bags(Vector3(at.x, 0, at.y), yaw, 4.2, 1)
	for i in line.size():
		for side in sides:
			# Part of the wall. On its own, it would catch what drives over it.
			var at := side[i].lerp(line[i], 0.1)
			var deep := IslandGround.trench_floor(line, sides, mini(i, line.size() - 2), 1.0 if i == line.size() - 1 else 0.0)[1].y - 0.25
			var top := IslandGround.ground_at(side[i].x, side[i].y) + 0.17
			var post := CylinderMesh.new()
			post.top_radius = 0.12
			post.bottom_radius = 0.12
			post.height = top - deep
			post.radial_segments = 8
			post.rings = 1
			shell._show(post, shell._place(Vector3(at.x, (top + deep) / 2.0, at.y)), woods[1])


## The wall on one side of one piece.
static func _boards(shell: IslandShell, line: PackedVector2Array, sides: Array[PackedVector2Array], piece: int, half: int, yaw: float, woods: Array[Material]) -> void:
	var from := sides[half][piece]
	var to := sides[half][piece + 1]
	var long := from.distance_to(to)
	var inward := ((line[piece] + line[piece + 1] - from - to) / 2.0).normalized()
	var count := roundi(long / BOARD)
	for i in count:
		var share := (i + 0.5) / count
		var at := from.lerp(to, share)
		var low := IslandGround.trench_floor(line, sides, piece, share)[half * 2].y - 0.2
		var high := IslandGround.ground_at(at.x, at.y) + 0.05 + 0.03 * ((i * 5 + piece * 3) % 4)
		var thick := 0.1 if i % 2 else 0.13
		var middle := at + inward * thick / 2.0
		shell._box(Vector3(long / count, high - low, thick), shell._place(Vector3(middle.x, (high + low) / 2.0, middle.y), yaw), woods[i % 2], false)
	# One long wall to run into for a few boards at a time.
	var parts := ceili(long / 1.3)
	for i in parts:
		var share := (i + 0.5) / parts
		var at := from.lerp(to, share)
		var low := IslandGround.trench_floor(line, sides, piece, share)[half * 2].y - 0.4
		var high := IslandGround.ground_at(at.x, at.y) - 0.02
		var middle := at + inward * (0.12 - 0.25)
		var shape := BoxShape3D.new()
		shape.size = Vector3(long / parts, high - low, 0.5)
		shell._solid(shape, shell._place(Vector3(middle.x, (high + low) / 2.0, middle.y), yaw))


## To keep the feet dry.
static func _duckboards(shell: IslandShell, line: PackedVector2Array, sides: Array[PackedVector2Array], piece: int, yaw: float) -> void:
	var long := line[piece].distance_to(line[piece + 1])
	var skipped := Vector2(IslandGround.TRENCH_RAMP if piece == 0 else 0.45, IslandGround.TRENCH_RAMP if piece == line.size() - 2 else 0.45)
	var count := floori((long - skipped.x - skipped.y) / 0.42)
	for i in count:
		var at := skipped.x + (i + 0.5) * 0.42
		var before := IslandGround.trench_floor(line, sides, piece, (at - 0.15) / long)[1]
		var after := IslandGround.trench_floor(line, sides, piece, (at + 0.15) / long)[1]
		var tilt := atan2(after.y - before.y, 0.3)
		var place := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), (before + after) / 2.0 + Vector3.UP * 0.005)
		shell._box(Vector3(0.3, 0.06, 1.35), place, shell._wood(IslandShell.WOOD, 1.35), false)

#endregion
#region Concrete and steel

static func _pillbox_place(at: Vector3) -> Transform3D:
	# Looks out over the sand, which is its own -z.
	var side := signf(at.x)
	return Transform3D(Basis(Vector3.UP, atan2(-cos(IslandGround.SPAN) * side, -sin(IslandGround.SPAN))), at + Vector3.UP * 0.1)


static func _pillbox(shell: IslandShell, at: Vector3) -> void:
	var here := _pillbox_place(at)
	var yaw := here.basis.get_euler().y
	var paint := shell._paint(IslandShell.CONCRETE)
	var dark := shell._paint(IslandShell.CONCRETE.darkened(0.18))
	var size := PILLBOX
	var inner := size.z - PILLBOX_WALL * 2.0
	shell._box(Vector3(size.x + 0.8, 1.0, size.z + 0.8), here.translated_local(Vector3.DOWN * 0.5), dark)
	# The front, and both sides of it, with slits to shoot from.
	for wall: Array in [[Vector3(0, 0, -(size.z - PILLBOX_WALL) / 2.0), 0.0, size.x], [Vector3(-(size.x - PILLBOX_WALL) / 2.0, 0, 0), PI / 2.0, inner], [Vector3((size.x - PILLBOX_WALL) / 2.0, 0, 0), PI / 2.0, inner]]:
		var side := here * Transform3D(Basis(Vector3.UP, wall[1]), wall[0])
		var wide: float = wall[2]
		shell._box(Vector3(wide, 1.05, PILLBOX_WALL), side.translated_local(Vector3.UP * 0.525), paint)
		shell._box(Vector3(wide, 0.5, PILLBOX_WALL), side.translated_local(Vector3.UP * (size.y - 0.25)), paint)
		for end: float in [-1.0, 1.0]:
			shell._box(Vector3(0.8, size.y - 1.55, PILLBOX_WALL), side.translated_local(Vector3(end * (wide / 2.0 - 0.4), 1.05 + (size.y - 1.55) / 2.0, 0)), paint)
	var back := (size.z - PILLBOX_WALL) / 2.0
	for end: float in [-1.0, 1.0]:
		var wide := (size.x - IslandShell.DOOR) / 2.0
		shell._box(Vector3(wide, size.y, PILLBOX_WALL), here.translated_local(Vector3(end * (IslandShell.DOOR + wide) / 2.0, size.y / 2.0, back)), paint)
	shell._box(Vector3(IslandShell.DOOR, 0.28, PILLBOX_WALL), here.translated_local(Vector3(0, size.y - 0.14, back)), paint)
	shell._box(Vector3(size.x + 0.7, 0.4, size.z + 0.7), here.translated_local(Vector3.UP * (size.y + 0.2)), dark)
	shell._block(at, Vector2(size.x, size.z) / 2.0 + Vector2.ONE * 0.4, yaw)
	var inside := here * Vector3(0, 0, 0.6)
	var outside := here * Vector3(0, 0, size.z / 2.0 + 1.8)
	shell.rooms.append([Vector2(at.x, at.z), Vector2(size.x, size.z) / 2.0, yaw, Vector2(inside.x, inside.z), Vector2(outside.x, outside.z)])


## Three beams that touch in the middle and stand on three of their ends.
static func _trap(shell: IslandShell, at: Vector3) -> void:
	var paint := shell._paint(Color(0.33, 0.25, 0.21).lightened(0.07 * (shell._luck.randi() % 3)), 0.75)
	var turn := IslandShell.lean(at) * Basis(Vector3.UP, shell._luck.randf() * TAU) * Basis(Quaternion(Vector3.ONE.normalized(), Vector3.UP))
	var middle := Vector3(at.x, IslandGround.ground_at(at.x, at.z), at.z) + Vector3.UP * (BEAM / 2.0 / sqrt(3.0) - 0.05)
	var half := THICK / 2.0
	for beam: Array in [[Basis.IDENTITY, Vector3(0, half, -half)], [Basis(Vector3.BACK, PI / 2.0), Vector3(-half, 0, half)], [Basis(Vector3.UP, PI / 2.0), Vector3(half, -half, 0)]]:
		var here := Transform3D(turn * beam[0], middle + turn * beam[1])
		for edge: float in [-1.0, 1.0]:
			shell._box(Vector3(BEAM, 0.03, THICK), here.translated_local(Vector3.UP * edge * (half - 0.015)), paint, false)
		shell._box(Vector3(BEAM, THICK - 0.06, 0.03), here, paint, false)
		var shape := BoxShape3D.new()
		shape.size = Vector3(BEAM, THICK, THICK)
		shell._solid(shape, here)
	shell._block(at, Vector2.ONE * 0.8)
	_fend(at, 0.0, Vector2.ONE * 1.6)


## Rows of teeth from one point to the next, except where there is no room.
static func _teeth(shell: IslandShell, points: Array, rows: int) -> void:
	var places: Array = []
	for row in rows:
		for i in points.size() - 1:
			var from := Vector2(points[i].x, points[i].z)
			var to := Vector2(points[i + 1].x, points[i + 1].z)
			var long := from.distance_to(to)
			var way := (to - from) / long
			var count := floori(long / TEETH_APART)
			for tooth in count:
				var at := from + way * ((tooth + 0.5 * (row % 2) + 0.25) * long / count) + way.orthogonal() * row * 1.75
				if shell._is_free(at, 0.5) and places.all(func(other: Array) -> bool: return at.distance_to(other[0]) > 1.7):
					places.append([at, atan2(-way.y, way.x)])
	for place: Array in places:
		_put_tooth(shell, IslandGround.on(place[0].x, place[0].y), place[1])


static func _put_tooth(shell: IslandShell, at: Vector3, yaw: float) -> void:
	var here := shell._place(at, yaw + shell._luck.randf_range(-0.12, 0.12))
	# Its foot comes out of the ground on every side.
	for corner in 4:
		var there := here * (Vector3(0.75, 0, 0.75).rotated(Vector3.UP, corner * PI / 2.0))
		here.origin.y = maxf(here.origin.y, IslandGround.ground_at(there.x, there.z) - 0.06)
	shell._box(Vector3(TOOTH.x + 0.24, 0.8, TOOTH.x + 0.24), here.translated_local(Vector3.DOWN * 0.28), shell._paint(IslandShell.CONCRETE.darkened(0.18)))
	if _tooth == null:
		_tooth = _tooth_mesh()
	var place := here.translated_local(Vector3.UP * 0.12)
	shell._show(_tooth, place, shell._paint(IslandShell.CONCRETE.lightened(0.05 * (shell._luck.randi() % 2))))
	shell._solid(_tooth.create_convex_shape(), place)
	shell._block(at, Vector2.ONE * (TOOTH.x / 2.0 + 0.12), yaw)


static func _tooth_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		var low := TOOTH.x / 2.0
		var top := TOOTH.z / 2.0
		var corners: Array[Vector3] = [turn * Vector3(-low, 0, low), turn * Vector3(low, 0, low), turn * Vector3(-top, TOOTH.y, top), turn * Vector3(top, TOOTH.y, top)]
		for number: int in [0, 2, 1, 1, 2, 3]:
			tool.add_vertex(corners[number])
		for corner: Vector3 in [corners[2], Vector3(0, TOOTH.y, 0), corners[3]]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## A row of teeth on a wall that comes up from the bottom of the sea.
static func _jetty(shell: IslandShell, by: float, side: float) -> void:
	var out := IslandGround.half_width(by) * 0.97
	var end := IslandGround.half_width(by) + JETTY_REACH
	var yaw := IslandGround.along(by)
	# From where the beach is well below its top.
	var start := out
	while IslandGround.on_round(by, side * (start - 0.5)).y > -0.35:
		start += 0.25
	var from := IslandGround.on_round(by, side * start)
	var to := IslandGround.on_round(by, side * end)
	var middle := (from + to) / 2.0
	middle.y = (IslandGround.BOTTOM - 0.12) / 2.0
	shell._box(Vector3(from.slide(Vector3.UP).distance_to(to.slide(Vector3.UP)), -IslandGround.BOTTOM - 0.12, 1.9), shell._place(middle, yaw), shell._paint(IslandShell.CONCRETE.darkened(0.3)))
	shell._block(middle, Vector2(from.distance_to(to) / 2.0 + 0.3, 1.2), yaw)
	_fend(middle, yaw, Vector2(from.distance_to(to) + 0.2, 1.9))
	var count := floori((end - out + 2.0) / 1.8)
	for i in count:
		var at := IslandGround.on_round(by, side * (end - 0.95 - i * 1.8))
		at.y = maxf(at.y, -0.1)
		_put_tooth(shell, at, yaw)

#endregion
