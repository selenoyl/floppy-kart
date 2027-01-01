class_name IslandGround
extends Node3D
## The land of a battle map, without anything on it, and the sea around it. Its
## shape is that of `land`.

## Of the map that is being played. Each battle sets its own, see IslandBattle.
static var land := IslandLand.new()

const STEP := 2.5
## Drawn in pieces, so that what is behind you isn't.
const PIECE := 58
const LEVEL_HEIGHT := IslandLand.LEVEL_HEIGHT
const BOTTOM := -3.7
const ROAD_HALF := 3.4
## How deep trenches are, half as wide as they are, and how long the way in is.
const TRENCH_DEPTH := 1.05
const TRENCH_HALF := 0.95
const TRENCH_RAMP := 3.6
## How far wheels go down into one.
const DITCH := 0.18


#region The land, see IslandLand

static func spot(round_by: float, out_by: float) -> Vector2:
	return land.spot(round_by, out_by)


static func round_of(x: float, z: float) -> Vector2:
	return land.round_of(x, z)


static func half_width(round_by: float) -> float:
	return land.half_width(round_by)


static func cut_gap(x: float, z: float) -> Vector2:
	return land.cut_gap(x, z)


static func beside_cut(x: float, there: Vector2) -> Vector2:
	return land.beside_cut(x, there)


static func channel(x: float, z: float) -> float:
	return land.channel(x, z)


static func shore(x: float, z: float) -> float:
	return land.shore(x, z)


static func coast(x: float, z: float) -> float:
	return land.coast(x, z)


static func height(x: float, z: float) -> float:
	return land.height(x, z)


static func past_tip(x: float, z: float) -> float:
	return land.past_tip(x, z)


static func road_gap(x: float, z: float) -> float:
	return land.road_gap(x, z)


static func runway_gap(x: float, z: float) -> float:
	return land.runway_gap(x, z)

#endregion


## The same as it is drawn, which is straight from one corner of the grid to the
## next.
static func ground_at(x: float, z: float) -> float:
	var at := (Vector2(x, z) - land.reach.position) / STEP
	var low := at.floor()
	var part := at - low
	var corner := func(right: float, down: float) -> float: return height((low.x + right) * STEP + land.reach.position.x, (low.y + down) * STEP + land.reach.position.y)
	var b: float = corner.call(1.0, 0.0)
	var c: float = corner.call(0.0, 1.0)
	if part.x + part.y <= 1.0:
		var a: float = corner.call(0.0, 0.0)
		return a + (b - a) * part.x + (c - a) * part.y
	var d: float = corner.call(1.0, 1.0)
	return d + (c - d) * (1.0 - part.x) + (b - d) * (1.0 - part.y)


static func on(x: float, z: float, above := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + above, z)


## The same by how far round and how far out from the road.
static func on_round(round_by: float, out_by: float, above := 0.0) -> Vector3:
	var at := spot(round_by, out_by)
	return on(at.x, at.y, above)


## Turned so that -z points further round, to the right as seen from the lagoon.
static func along(round_by: float) -> float:
	return -round_by - PI / 2.0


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
	for i in land.trenches.size():
		if Vector2(x, z).distance_to(land.trenches[i][1]) < 40.0 and Geometry2D.is_point_in_polygon(Vector2(x, z), trench_outline(land.trenches[i])):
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
	for line in land.trenches:
		var outline := trench_outline(line)
		var around := Rect2(outline[0], Vector2.ZERO)
		for at in outline:
			around = around.expand(at)
		_outlines.append(outline)
		_around.append(around)
	var columns := int(land.reach.size.x / STEP) + 1
	var rows := int(land.reach.size.y / STEP) + 1
	var heights := PackedFloat32Array()
	heights.resize(columns * rows)
	for row in rows:
		for column in columns:
			heights[row * columns + column] = height(column * STEP + land.reach.position.x, row * STEP + land.reach.position.y)
	var paint := land.ground_paint()
	var body := StaticBody3D.new()
	body.name = "LandBody"
	add_child(body)
	for first_row in range(0, rows - 1, PIECE):
		for first_column in range(0, columns - 1, PIECE):
			var mesh := _piece(heights, columns, rows, first_column, first_row)
			if mesh == null:
				continue
			var part := MeshInstance3D.new()
			part.name = "Land%d" % body.get_child_count()
			part.mesh = mesh
			part.material_override = paint
			add_child(part)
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
	for line in land.trenches:
		var dip := CollisionShape3D.new()
		dip.shape = _ditch(line)
		ditches.add_child(dip)
	for i in land.trenches.size():
		var bottom := MeshInstance3D.new()
		bottom.name = "Trench%d" % i
		bottom.mesh = _trench_mesh(land.trenches[i])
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
		var x := column * STEP + land.reach.position.x
		var z := row * STEP + land.reach.position.y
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
		for post in land.posts:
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
			for trench in land.trenches.size():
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
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1800, 1800)
	sea.material_override = land.sea_paint()
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# So nothing shows through the sea where the ground ends.
	var bottom := MeshInstance3D.new()
	bottom.name = "SeaBottom"
	bottom.mesh = PlaneMesh.new()
	bottom.mesh.size = Vector2(1800, 1800)
	bottom.position.y = BOTTOM + 0.22
	bottom.material_override = StandardMaterial3D.new()
	bottom.material_override.albedo_color = land.sea_bottom()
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
