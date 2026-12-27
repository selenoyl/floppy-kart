class_name IslandGround
extends Node3D
## The island itself, without anything on it: sand, grass and hills, and the sea
## around it. The same on both sides of the middle, so neither team has it
## easier.

const HALF_WIDTH := 62.0
const HALF_LENGTH := 106.0
## How square it is. 2 would be an oval.
const SQUARENESS := 2.6
const STEP := 2.5
const REACH := Vector2(90.0, 132.5)
## Of the two bases, from the middle.
const BASE_AT := 78.0
const BASE_ROOM := 20.0
const VILLAGE := Vector2(-43.0, 0.0)
const VILLAGE_ROOM := 14.0
const LEVEL_HEIGHT := 2.1
## Each hill as where it is, how high, how wide on top and at the foot.
const HILLS: Array = [
	[Vector2(0, 0), 6.5, 8.0, 28.0], [Vector2(0, 43), 3.4, 2.5, 14.0],
	[Vector2(42, 42), 2.6, 2.0, 13.0], [Vector2(-42, 45), 2.4, 2.0, 12.0],
]
const ROAD_BOW := 27.0
const ROAD_HALF := 3.2


## 1 where the land ends, less inland and more out at sea.
static func shore(x: float, z: float) -> float:
	z = absf(z)
	var out := pow(pow(absf(x) / HALF_WIDTH, SQUARENESS) + pow(z / HALF_LENGTH, SQUARENESS), 1.0 / SQUARENESS)
	var angle := atan2(z / HALF_LENGTH, x / HALF_WIDTH)
	return out + 0.03 * sin(angle * 5.0 + 1.3) + 0.018 * sin(angle * 11.0)


## How high the ground is. The sea is at 0.
static func height(x: float, z: float) -> float:
	z = absf(z)
	var out := shore(x, z)
	var found := LEVEL_HEIGHT * (1.0 - smoothstep(0.8, 0.97, out)) - 3.6 * smoothstep(0.93, 1.22, out)
	var inland := 1.0 - smoothstep(0.72, 0.9, out)
	if inland <= 0.0:
		return found
	var here := Vector2(x, z)
	var is_wild := smoothstep(BASE_ROOM, BASE_ROOM + 8.0, here.distance_to(Vector2(0, BASE_AT)))
	is_wild *= smoothstep(VILLAGE_ROOM, VILLAGE_ROOM + 7.0, here.distance_to(VILLAGE))
	found += inland * is_wild * (0.45 * sin(x * 0.11 + 0.5) * cos(z * 0.09) + 0.25 * sin(x * 0.23 + z * 0.17))
	for hill: Array in HILLS:
		found += is_wild * inland * hill[1] * (1.0 - smoothstep(hill[2], hill[3], here.distance_to(hill[0])))
	return found


static func on(x: float, z: float, above := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + above, z)


## How far from the middle of the closest of the two roads between the bases.
static func road_gap(x: float, z: float) -> float:
	z = absf(z)
	if z > BASE_AT:
		return INF
	var bow := ROAD_BOW * cos(z / BASE_AT * PI / 2.0)
	var slope := ROAD_BOW * PI / 2.0 / BASE_AT * sin(z / BASE_AT * PI / 2.0)
	return absf(absf(x) - bow) / sqrt(1.0 + slope * slope)


func _ready() -> void:
	_build_land()
	_build_sea()


func _build_land() -> void:
	var columns := int(REACH.x * 2.0 / STEP) + 1
	var rows := int(REACH.y * 2.0 / STEP) + 1
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	for row in rows:
		for column in columns:
			var x := column * STEP - REACH.x
			var z := row * STEP - REACH.y
			spots.append(Vector3(x, height(x, z), z))
	for row in rows:
		for column in columns:
			var i := row * columns + column
			var left := spots[i - 1] if column > 0 else spots[i]
			var right := spots[i + 1] if column < columns - 1 else spots[i]
			var up := spots[i - columns] if row > 0 else spots[i]
			var down := spots[i + columns] if row < rows - 1 else spots[i]
			normals.append((down - up).cross(right - left).normalized())
			# Red is road, green is how trodden the middle of a base is.
			var road := 1.0 - smoothstep(ROAD_HALF - 1.2, ROAD_HALF + 1.2, road_gap(spots[i].x, spots[i].z))
			var trodden := 1.0 - smoothstep(9.0, 19.0, Vector2(spots[i].x, absf(spots[i].z)).distance_to(Vector2(0, BASE_AT)))
			trodden = maxf(trodden, 1.0 - smoothstep(4.0, 13.0, Vector2(spots[i].x, spots[i].z).distance_to(VILLAGE)))
			colors.append(Color(road, trodden, 0.0))
			if row < rows - 1 and column < columns - 1:
				order.append_array([i, i + 1, i + columns, i + 1, i + columns + 1, i + columns])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/ground.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = mesh
	land.material_override = paint
	add_child(land)
	var body := StaticBody3D.new()
	body.name = "LandBody"
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


func _build_sea() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://island/sea.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("half_size", Vector2(HALF_WIDTH, HALF_LENGTH))
	paint.set_shader_parameter("squareness", SQUARENESS)
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(1400, 1400)
	sea.material_override = paint
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# So nothing shows through the sea where the ground ends.
	var bottom := MeshInstance3D.new()
	bottom.name = "SeaBottom"
	bottom.mesh = PlaneMesh.new()
	bottom.mesh.size = Vector2(1400, 1400)
	bottom.position.y = -3.7
	bottom.material_override = StandardMaterial3D.new()
	bottom.material_override.albedo_color = Color(0.1, 0.42, 0.5)
	bottom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bottom)
