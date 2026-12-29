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
const RUNWAY_HALF := Vector2(56.0, 7.5)
## Each hill as where it is, how high, how wide on top and at the foot.
const BUNKER_HILL := Vector2(-0.96, 20.0)
static var HILLS: Array = [
	[spot(BUNKER_HILL.x, BUNKER_HILL.y), 6.0, 15.0, 39.0],
	[spot(-1.5, 17.0), 3.6, 3.0, 15.0], [spot(-1.42, -17.0), 2.4, 2.0, 12.0], [spot(-0.5, -18.0), 3.2, 3.0, 16.0],
	[spot(0.5, 18.0), 3.6, 3.0, 16.0], [spot(0.47, -19.0), 2.4, 2.0, 13.0], [spot(1.42, 18.0), 3.4, 3.0, 15.0],
	[spot(1.5, -16.0), 2.4, 2.0, 12.0],
]


## A place on the map by how far round and how far out from the road it is.
## Where the bunker stands.
const LEVEL_SPOT := Vector3(-151.6, 7.9, -166.1)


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


## 1 where the land ends, less inland and more out at sea.
static func shore(x: float, z: float) -> float:
	var gap := Vector2(x, z) - CENTER
	var round_by := clampf(atan2(gap.x, -gap.y), -SPAN, SPAN)
	return (gap - Vector2(sin(round_by), -cos(round_by)) * RADIUS).length() / half_width(round_by)


## Straight to the closest water.
static func way_to_water(x: float, z: float) -> Vector3:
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
	var is_wild := 1.0
	for i in POSTS.size():
		if i != 1:
			is_wild *= smoothstep(POST_ROOM, POST_ROOM + 9.0, here.distance_to(spot(POSTS[i].x, POSTS[i].y)))
	is_wild *= smoothstep(0.0, 9.0, runway_gap(x, z))
	found += inland * is_wild * (0.45 * sin(x * 0.11 + 0.5) * cos(z * 0.09) + 0.25 * sin(x * 0.23 + z * 0.17))
	for hill: Array in HILLS:
		var far := here.distance_to(hill[0])
		if far < hill[3]:
			found += is_wild * inland * hill[1] * (1.0 - smoothstep(hill[2], hill[3], far))
	# Level under the bunker, or the hill would come through its floor.
	return lerpf(LEVEL_SPOT.y, found, smoothstep(6.8, 11.0, here.distance_to(Vector2(LEVEL_SPOT.x, LEVEL_SPOT.z))))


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


func _ready() -> void:
	_build_land()
	_build_sea()


func _build_land() -> void:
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
		var road := 1.0 - smoothstep(ROAD_HALF - 1.2, ROAD_HALF + 1.2, road_gap(x, z))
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
			order.append_array([a, b, c, b, d, c])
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
