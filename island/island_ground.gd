class_name IslandGround
extends Node3D
## The island itself, without anything on it: a horseshoe of sand, grass and
## hills around a lagoon that is open towards the ship, and the sea around it.
## Places along it are told by how far round they are, as an angle from the
## closed end, and how far out from the middle of the land.

const CENTER := Vector2(0.0, -60.0)
## Of the line down the middle of the land, where the road runs.
const RADIUS := 165.0
## The land goes this far round both ways.
const SPAN := 2.18
const STEP := 2.5
const REACH := Rect2(-232.0, -300.0, 464.0, 404.0)
## Drawn in pieces, so that what is behind you isn't.
const PIECE := 58
const LEVEL_HEIGHT := 2.1
const BOTTOM := -3.7
const ROAD_HALF := 3.4
## How far round the flags are, and how far out from the road.
const POSTS: Array[Vector2] = [Vector2(-1.95, 14.0), Vector2(-0.96, 8.0), Vector2(0.0, -13.0), Vector2(0.96, -14.0), Vector2(1.95, 14.0)]
const POST_ROOM := 27.0
const RUNWAY := Vector2(0.0, 19.0)
## Water goes right through the land this far round on both sides, and the road
## goes over it on a bridge. See IslandBridge.
const CUT := 1.46
const RUNWAY_HALF := Vector2(56.0, 7.5)
## Each hill as where it is, how high, how wide on top and at the foot.
const BUNKER_HILL := Vector2(-0.96, 20.0)
static var HILLS: Array = [
	[spot(BUNKER_HILL.x, BUNKER_HILL.y), 6.0, 15.0, 39.0],
	[spot(-1.62, 17.0), 3.6, 3.0, 15.0], [spot(-1.29, -17.0), 2.4, 2.0, 12.0], [spot(-0.5, -18.0), 3.2, 3.0, 16.0],
	[spot(0.5, 18.0), 3.6, 3.0, 16.0], [spot(0.47, -19.0), 2.4, 2.0, 13.0], [spot(1.29, 18.0), 3.4, 3.0, 15.0],
	[spot(1.63, -16.0), 2.4, 2.0, 12.0],
]


## Where the ground is level for what stands there, and from where to where that
## goes over into the rest: the bunker, and the small ones at the tips.
const LEVEL_SPOTS: Array = [[Vector3(-151.6, 7.9, -166.1), 6.8, 11.0], [Vector3(-138.7, LEVEL_HEIGHT, 29.5), 4.8, 8.0], [Vector3(138.7, LEVEL_HEIGHT, 29.5), 4.8, 8.0]]
## How deep trenches are, half as wide as they are, and how long the way in is.
const TRENCH_DEPTH := 1.05
const TRENCH_HALF := 0.95
const TRENCH_RAMP := 3.6
## How far wheels go down into one.
const DITCH := 0.18
## Dug into the ground, each as the line down its middle: above the beaches where
## boats land, and in front of the bunker.
static var TRENCHES: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-186.0, -37.0), Vector2(-183.6, -29.0), Vector2(-186.4, -21.0), Vector2(-184.4, -13.0)]),
	PackedVector2Array([Vector2(-164.9, -164.4), Vector2(-164.1, -171.2), Vector2(-159.9, -176.2), Vector2(-153.9, -179.3)]),
	PackedVector2Array([Vector2(-14.0, -263.5), Vector2(-5.5, -260.8), Vector2(3.0, -263.5), Vector2(12.0, -261.0)]),
	PackedVector2Array([Vector2(166.0, -167.0), Vector2(169.0, -159.0), Vector2(166.0, -151.0), Vector2(168.4, -143.0)]),
	PackedVector2Array([Vector2(186.0, -36.0), Vector2(183.6, -28.0), Vector2(186.4, -20.0), Vector2(184.4, -12.0)]),
]


## A place on the map by how far round and how far out from the road it is.
static func spot(round_by: float, out_by: float) -> Vector2:
	return CENTER + Vector2(sin(round_by), -cos(round_by)) * (RADIUS + out_by)


## The other way around: x is how far round, y how far out.
static func round_of(x: float, z: float) -> Vector2:
	var gap := Vector2(x, z) - CENTER
	return Vector2(atan2(gap.x, -gap.y), gap.length() - RADIUS)


## Half the width of the land there. Wider at the flags. The sea knows the same,
## see sea.gdshader.
static func half_width(round_by: float) -> float:
	return 40.0 + 7.0 * cos(round_by * 6.5) + 9.0 * exp(-round_by * round_by * 9.0) + 1.6 * sin(round_by * 23.0) + 1.1 * sin(round_by * 41.0 + 1.0)


## Across the closest channel, where 0 is the middle of it and more is further
## round, and how far out from the road.
static func cut_gap(x: float, z: float) -> Vector2:
	var by := CUT if x > 0.0 else -CUT
	var gap := Vector2(x, z) - CENTER
	return Vector2(gap.dot(Vector2(cos(by), sin(by))), gap.dot(Vector2(sin(by), -cos(by))) - RADIUS)


## The other way around, on the side of `x`.
static func beside_cut(x: float, there: Vector2) -> Vector2:
	var by := CUT if x > 0.0 else -CUT
	return CENTER + Vector2(cos(by), sin(by)) * there.x + Vector2(sin(by), -cos(by)) * (RADIUS + there.y)


## The same as shore, for the closest channel alone.
static func channel(x: float, z: float) -> float:
	return 1.18 - 0.034 * absf(cut_gap(x, z).x)


## 1 where the land ends, less inland and more out at sea. Knows the channels.
static func shore(x: float, z: float) -> float:
	var out := coast(x, z)
	var into := channel(x, z)
	# With rounded corners where one meets the other.
	var share := clampf(0.5 + (into - out) / 0.24, 0.0, 1.0)
	return lerpf(out, into, share) + 0.12 * share * (1.0 - share)


## The same without the channels.
static func coast(x: float, z: float) -> float:
	var gap := Vector2(x, z) - CENTER
	var round_by := clampf(atan2(gap.x, -gap.y), -SPAN, SPAN)
	return (gap - Vector2(sin(round_by), -cos(round_by)) * RADIUS).length() / half_width(round_by)


## Straight to the closest water.
static func way_to_water(x: float, z: float) -> Vector3:
	if channel(x, z) > coast(x, z):
		var into := beside_cut(x, Vector2(0.0, cut_gap(x, z).y)) - Vector2(x, z)
		return Vector3(into.x, 0.0, into.y).normalized() if into.length() > 0.5 else Vector3.ZERO
	var gap := Vector2(x, z) - CENTER
	var round_by := clampf(atan2(gap.x, -gap.y), -SPAN, SPAN)
	var way := (gap - Vector2(sin(round_by), -cos(round_by)) * RADIUS).normalized()
	return Vector3(way.x, 0.0, way.y)


## How high the ground is. The sea is at 0.
static func height(x: float, z: float) -> float:
	var out := shore(x, z)
	if out > 1.3:
		return -3.6
	var found := LEVEL_HEIGHT * (1.0 - smoothstep(0.8, 0.97, out)) - 3.6 * smoothstep(0.93, 1.22, out)
	var inland := 1.0 - smoothstep(0.74, 0.92, out)
	if inland <= 0.0:
		return found
	var here := Vector2(x, z)
	# The tips are all sand.
	var sand := smoothstep(-1.0, 9.0, past_tip(x, z))
	found -= inland * sand * 0.92
	var is_wild := 1.0 - 0.7 * sand
	for i in POSTS.size():
		if i != 1:
			is_wild *= smoothstep(POST_ROOM, POST_ROOM + 9.0, here.distance_to(spot(POSTS[i].x, POSTS[i].y)))
	is_wild *= smoothstep(0.0, 9.0, runway_gap(x, z)) * smoothstep(15.0, 27.0, absf(cut_gap(x, z).x))
	found += inland * is_wild * (0.45 * sin(x * 0.11 + 0.5) * cos(z * 0.09) + 0.25 * sin(x * 0.23 + z * 0.17))
	for hill: Array in HILLS:
		var far := here.distance_to(hill[0])
		if far < hill[3]:
			found += is_wild * inland * hill[1] * (1.0 - smoothstep(hill[2], hill[3], far))
	# Or the hill would come through the floor.
	for level: Array in LEVEL_SPOTS:
		found = lerpf(level[0].y, found, smoothstep(level[1], level[2], here.distance_to(Vector2(level[0].x, level[0].z))))
	return found


## The same as it is drawn, which is straight from one corner of the grid to the
## next.
static func ground_at(x: float, z: float) -> float:
	var at := (Vector2(x, z) - REACH.position) / STEP
	var low := at.floor()
	var part := at - low
	var corner := func(right: float, down: float) -> float: return height((low.x + right) * STEP + REACH.position.x, (low.y + down) * STEP + REACH.position.y)
	var b: float = corner.call(1.0, 0.0)
	var c: float = corner.call(0.0, 1.0)
	if part.x + part.y <= 1.0:
		var a: float = corner.call(0.0, 0.0)
		return a + (b - a) * part.x + (c - a) * part.y
	var d: float = corner.call(1.0, 1.0)
	return d + (c - d) * (1.0 - part.x) + (b - d) * (1.0 - part.y)


## How far beyond where the land starts to end at that side of the lagoon.
static func past_tip(x: float, z: float) -> float:
	var side := 1.0 if x > 0.0 else -1.0
	return (Vector2(x, z) - spot(SPAN * side, 0.0)).dot(Vector2(cos(SPAN) * side, sin(SPAN)))


static func on(x: float, z: float, above := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + above, z)


## The same by how far round and how far out from the road.
static func on_round(round_by: float, out_by: float, above := 0.0) -> Vector3:
	var at := spot(round_by, out_by)
	return on(at.x, at.y, above)


## Turned so that -z points further round, to the right as seen from the lagoon.
static func along(round_by: float) -> float:
	return -round_by - PI / 2.0


## How far from the middle of the road.
static func road_gap(x: float, z: float) -> float:
	var there := round_of(x, z)
	var beyond := maxf(absf(there.x) - POSTS[4].x, 0.0) * RADIUS
	return Vector2(there.y, beyond).length()


## How far outside of the runway, or 0 on it.
static func runway_gap(x: float, z: float) -> float:
	var middle := spot(RUNWAY.x, RUNWAY.y)
	return Vector2(maxf(absf(x - middle.x) - RUNWAY_HALF.x, 0.0), maxf(absf(z - middle.y) - RUNWAY_HALF.y, 0.0)).length()


## The edges of a trench on both sides of its line.
static func trench_sides(line: PackedVector2Array) -> Array[PackedVector2Array]:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in line.size():
		var before := (line[maxi(i, 1)] - line[maxi(i, 1) - 1]).normalized()
		var after := (line[mini(i, line.size() - 2) + 1] - line[mini(i, line.size() - 2)]).normalized()
		var side := (before + after).normalized().orthogonal()
		side *= TRENCH_HALF / side.dot(before.orthogonal())
		left.append(line[i] + side)
		right.append(line[i] - side)
	return [left, right]


static func trench_outline(line: PackedVector2Array) -> PackedVector2Array:
	var sides := trench_sides(line)
	var around := sides[0].duplicate()
	for i in line.size():
		around.append(sides[1][line.size() - 1 - i])
	return around


## Which one that is in, or -1.
static func trench_at(x: float, z: float) -> int:
	for i in TRENCHES.size():
		if Vector2(x, z).distance_to(TRENCHES[i][1]) < 40.0 and Geometry2D.is_point_in_polygon(Vector2(x, z), trench_outline(TRENCHES[i])):
			return i
	return -1


## Three points across the floor of a trench: the edges and the middle, this far
## along one of its pieces.
static func trench_floor(line: PackedVector2Array, sides: Array[PackedVector2Array], piece: int, share: float) -> PackedVector3Array:
	var from_start := 0.0
	var whole := 0.0
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		whole += long
		from_start += long if i < piece else (long * share if i == piece else 0.0)
	var ramp := clampf(minf(from_start, whole - from_start) / TRENCH_RAMP, 0.0, 1.0)
	var middle := line[piece].lerp(line[piece + 1], share)
	var deep := ground_at(middle.x, middle.y) - TRENCH_DEPTH * ramp
	var found := PackedVector3Array()
	for side: PackedVector2Array in [sides[0], line, sides[1]]:
		var at := side[piece].lerp(side[piece + 1], share)
		found.append(Vector3(at.x, lerpf(ground_at(at.x, at.y), deep, ramp), at.y))
	return found


func _ready() -> void:
	_build_land()
	_build_sea()


var _outlines: Array[PackedVector2Array] = []
var _around: Array[Rect2] = []


func _build_land() -> void:
	for line in TRENCHES:
		var outline := trench_outline(line)
		var around := Rect2(outline[0], Vector2.ZERO)
		for at in outline:
			around = around.expand(at)
		_outlines.append(outline)
		_around.append(around)
	var columns := int(REACH.size.x / STEP) + 1
	var rows := int(REACH.size.y / STEP) + 1
	var heights := PackedFloat32Array()
	heights.resize(columns * rows)
	for row in rows:
		for column in columns:
			heights[row * columns + column] = height(column * STEP + REACH.position.x, row * STEP + REACH.position.y)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/ground.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("runway", spot(RUNWAY.x, RUNWAY.y))
	var body := StaticBody3D.new()
	body.name = "LandBody"
	add_child(body)
	for first_row in range(0, rows - 1, PIECE):
		for first_column in range(0, columns - 1, PIECE):
			var mesh := _piece(heights, columns, rows, first_column, first_row)
			if mesh == null:
				continue
			var land := MeshInstance3D.new()
			land.name = "Land%d" % body.get_child_count()
			land.mesh = mesh
			land.material_override = paint
			add_child(land)
			var shape := CollisionShape3D.new()
			shape.shape = mesh.create_trimesh_shape()
			body.add_child(shape)
	# Wheels go down into a trench a bit and out again. All the way down, nothing
	# that drives would ever get out.
	var ditches := StaticBody3D.new()
	ditches.name = "Ditches"
	ditches.collision_layer = Dummy.DITCHES
	ditches.collision_mask = 0
	add_child(ditches)
	for line in TRENCHES:
		var dip := CollisionShape3D.new()
		dip.shape = _ditch(line)
		ditches.add_child(dip)
	for i in TRENCHES.size():
		var bottom := MeshInstance3D.new()
		bottom.name = "Trench%d" % i
		bottom.mesh = _trench_mesh(TRENCHES[i])
		bottom.material_override = paint
		add_child(bottom)
		var shape := CollisionShape3D.new()
		shape.shape = bottom.mesh.create_trimesh_shape()
		body.add_child(shape)


func _ditch(line: PackedVector2Array) -> ConcavePolygonShape3D:
	var sides := trench_sides(line)
	var faces := PackedVector3Array()
	for piece in line.size() - 1:
		var steps := ceili(line[piece].distance_to(line[piece + 1]) / 1.5)
		var before := PackedVector3Array()
		for i in steps + 1:
			var share := float(i) / steps
			var deep := trench_floor(line, sides, piece, share)[1].y
			var row := PackedVector3Array()
			for across: float in [-1.15, -0.45, 0.45, 1.15]:
				var side := sides[0 if across < 0.0 else 1]
				var at := line[piece].lerp(line[piece + 1], share)
				at += (side[piece].lerp(side[piece + 1], share) - at) * absf(across)
				var ground := ground_at(at.x, at.y)
				row.append(Vector3(at.x, ground - 0.02 if absf(across) > 1.0 else maxf(ground - DITCH, deep), at.y))
			if before.size():
				for k in 3:
					faces.append_array([before[k], row[k], before[k + 1], before[k + 1], row[k], row[k + 1]])
			before = row
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


func _trench_mesh(line: PackedVector2Array) -> ArrayMesh:
	var sides := trench_sides(line)
	var rows: Array[PackedVector3Array] = []
	for piece in line.size() - 1:
		var steps := ceili(line[piece].distance_to(line[piece + 1]) / 0.5)
		for i in steps + (1 if piece == line.size() - 2 else 0):
			var row := trench_floor(line, sides, piece, float(i) / steps)
			# Its edges are inside the boards.
			for side: int in [0, 2]:
				row[side] = row[side].lerp(row[1], 0.05)
			rows.append(row)
	# Goes on a bit below the ground at both ends, so that there is no crack.
	for end in 2:
		var last := rows[-1] if end else rows[0]
		var on_by := (last[1] - (rows[-2] if end else rows[1])[1]).slide(Vector3.UP).normalized() * 0.35 + Vector3.DOWN * 0.12
		var under := PackedVector3Array([last[0] + on_by, last[1] + on_by, last[2] + on_by])
		if end:
			rows.append(under)
		else:
			rows.push_front(under)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	tool.set_color(Color(0.0, 1.0, 0.0))
	for i in rows.size() - 1:
		for half in 2:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				tool.add_vertex(rows[i + corner.x][half + corner.y])
	tool.index()
	tool.generate_normals()
	return tool.commit()


## What is left of a triangle of the ground next to a trench.
func _cut(corners: Array[int], outline: PackedVector2Array, spots: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, order: PackedInt32Array) -> void:
	var flat := PackedVector2Array()
	for i in corners:
		flat.append(Vector2(spots[i].x, spots[i].z))
	var whole := (flat[1] - flat[0]).cross(flat[2] - flat[0])
	for left: PackedVector2Array in Geometry2D.clip_polygons(flat, outline):
		var first := spots.size()
		for at in left:
			var b := (at - flat[0]).cross(flat[2] - flat[0]) / whole
			var c := (flat[1] - flat[0]).cross(at - flat[0]) / whole
			var a := 1.0 - b - c
			spots.append(Vector3(at.x, spots[corners[0]].y * a + spots[corners[1]].y * b + spots[corners[2]].y * c, at.y))
			normals.append((normals[corners[0]] * a + normals[corners[1]] * b + normals[corners[2]] * c).normalized())
			colors.append(colors[corners[0]] * a + colors[corners[1]] * b + colors[corners[2]] * c)
		var parts := Geometry2D.triangulate_polygon(left)
		for i in range(0, parts.size(), 3):
			var turn := (left[parts[i + 1]] - left[parts[i]]).cross(left[parts[i + 2]] - left[parts[i]]) * signf(whole)
			if absf(turn) < 0.0002:
				continue
			order.append_array([first + parts[i], first + parts[i + (1 if turn > 0.0 else 2)], first + parts[i + (2 if turn > 0.0 else 1)]])


func _piece(heights: PackedFloat32Array, columns: int, rows: int, first_column: int, first_row: int) -> ArrayMesh:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	var numbers := {}
	var number := func(column: int, row: int) -> int:
		var i := row * columns + column
		if i in numbers:
			return numbers[i]
		var x := column * STEP + REACH.position.x
		var z := row * STEP + REACH.position.y
		spots.append(Vector3(x, heights[i], z))
		var left := heights[i - 1] if column > 0 else heights[i]
		var right := heights[i + 1] if column < columns - 1 else heights[i]
		var up := heights[i - columns] if row > 0 else heights[i]
		var down := heights[i + columns] if row < rows - 1 else heights[i]
		normals.append(Vector3(left - right, STEP * 2.0, up - down).normalized())
		# Red is road, green is how trodden the ground around a flag is, and blue
		# is what planes land on.
		var road := (1.0 - smoothstep(ROAD_HALF - 1.2, ROAD_HALF + 1.2, road_gap(x, z))) * smoothstep(10.5, 12.5, absf(cut_gap(x, z).x))
		var trodden := 0.0
		for post in POSTS:
			trodden = maxf(trodden, 1.0 - smoothstep(8.0, 17.0, Vector2(x, z).distance_to(spot(post.x, post.y))))
		colors.append(Color(road, trodden, 1.0 - smoothstep(0.0, 2.0, runway_gap(x, z))))
		numbers[i] = spots.size() - 1
		return numbers[i]
	for row in range(first_row, mini(first_row + PIECE, rows - 1)):
		for column in range(first_column, mini(first_column + PIECE, columns - 1)):
			var i := row * columns + column
			if maxf(maxf(heights[i], heights[i + 1]), maxf(heights[i + columns], heights[i + columns + 1])) < -3.55:
				continue
			var a: int = number.call(column, row)
			var b: int = number.call(column + 1, row)
			var c: int = number.call(column, row + 1)
			var d: int = number.call(column + 1, row + 1)
			var hole := PackedVector2Array()
			var cell := Rect2(spots[a].x, spots[a].z, STEP, STEP)
			for trench in TRENCHES.size():
				if cell.grow(1.0).intersects(_around[trench]):
					hole = _outlines[trench]
			if hole.is_empty():
				order.append_array([a, b, c, b, d, c])
			else:
				_cut([a, b, c], hole, spots, normals, colors, order)
				_cut([b, d, c], hole, spots, normals, colors, order)
	if order.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_sea() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/sea.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("center", CENTER)
	paint.set_shader_parameter("radius", RADIUS)
	paint.set_shader_parameter("span", SPAN)
	paint.set_shader_parameter("cut", CUT)
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1800, 1800)
	sea.material_override = paint
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# So nothing shows through the sea where the ground ends.
	var bottom := MeshInstance3D.new()
	bottom.name = "SeaBottom"
	bottom.mesh = PlaneMesh.new()
	bottom.mesh.size = Vector2(1800, 1800)
	bottom.position.y = BOTTOM + 0.22
	bottom.material_override = StandardMaterial3D.new()
	bottom.material_override.albedo_color = Color(0.1, 0.42, 0.5)
	bottom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bottom)
	# Only boats notice it. Everyone else falls in. Their hulls are half a meter
	# above what holds them up, see tools/make_boat.gd.
	var surface := StaticBody3D.new()
	surface.name = "Surface"
	surface.collision_layer = Dummy.WATER
	surface.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(900, 4, 900)
	shape.position.y = -2.5
	surface.add_child(shape)
	add_child(surface)
