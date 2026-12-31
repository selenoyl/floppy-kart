class_name BayGround
extends Node3D
## The island, the sea around it and the lava down its side.
## tools/levels/gen_bay.py works out how high the ground is everywhere, so that
## it meets the road.

const PIECE := 32
const BOTTOM := -5.0
const SEA_SIZE := 2400.0
const LAVA_STEP := 4.0

@export var heights := PackedFloat32Array()
@export var columns := 0
@export var step := 3.0
## Its corner.
@export var from := Vector2.ZERO
@export var peak := Vector2.ZERO
@export var crater_level := 0.0
@export var crater_radius := 10.0
@export var paint: Material
## Points down the middle of the lava.
@export var lava_line := PackedVector3Array()
@export var lava_half := 10.0

## No ground is drawn where it is lower than this.
var deepest := -4.0
var rows := 0
var lava := ShaderMaterial.new()


func _enter_tree() -> void:
	@warning_ignore("integer_division")
	rows = heights.size() / columns
	lava.shader = preload("res://tropics/lava.gdshader")
	lava.set_shader_parameter("noise", preload("res://levels/noise.png"))


func _ready() -> void:
	_build_land()
	_build_sea()
	_build_lava()


## How high the ground is, exactly as it is drawn.
func height(x: float, z: float) -> float:
	var across := clampf((x - from.x) / step, 0.0, columns - 1.001)
	var down := clampf((z - from.y) / step, 0.0, rows - 1.001)
	var column := int(across)
	var row := int(down)
	var u := across - column
	var v := down - row
	var i := row * columns + column
	var a := heights[i]
	var b := heights[i + 1]
	var c := heights[i + columns]
	var d := heights[i + columns + 1]
	return a + (b - a) * u + (c - a) * v if u + v <= 1.0 else d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


func on(x: float, z: float, above := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + above, z)


## Whether anything growing there would burn.
func is_near_lava(x: float, z: float) -> bool:
	for point in lava_line:
		if Vector2(point.x - x, point.z - z).length() < lava_half + 3.5:
			return true
	return Vector2(x, z).distance_to(peak) < crater_radius + 12.0


## Which way is up for something lying there.
func up_at(x: float, z: float) -> Vector3:
	return Vector3(height(x - 1.0, z) - height(x + 1.0, z), 2.0, height(x, z - 1.0) - height(x, z + 1.0)).normalized()


func _build_land() -> void:
	var body := StaticBody3D.new()
	body.name = "LandBody"
	add_child(body)
	for first_row in range(0, rows - 1, PIECE):
		for first_column in range(0, columns - 1, PIECE):
			var mesh := _piece(first_column, first_row)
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


func _piece(first_column: int, first_row: int) -> ArrayMesh:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	var last_column := mini(first_column + PIECE, columns - 1)
	var last_row := mini(first_row + PIECE, rows - 1)
	var wide := last_column - first_column + 1
	for row in range(first_row, last_row + 1):
		for column in range(first_column, last_column + 1):
			var i := row * columns + column
			spots.append(Vector3(column * step + from.x, heights[i], row * step + from.y))
			var left := heights[i - 1] if column > 0 else _beyond(column - 1, row, heights[i])
			var right := heights[i + 1] if column < columns - 1 else _beyond(column + 1, row, heights[i])
			var up := heights[i - columns] if row > 0 else _beyond(column, row - 1, heights[i])
			var down := heights[i + columns] if row < rows - 1 else _beyond(column, row + 1, heights[i])
			normals.append(Vector3(left - right, step * 2.0, up - down).normalized())
	for row in last_row - first_row:
		for column in last_column - first_column:
			var a := row * wide + column
			if maxf(maxf(spots[a].y, spots[a + 1].y), maxf(spots[a + wide].y, spots[a + wide + 1].y)) < deepest or _is_left_out(spots[a]):
				continue
			order.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])
	if order.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## How high whatever is next to the edge is there.
func _beyond(_column: int, _row: int, edge: float) -> float:
	return edge


## Whether the square with this first corner isn't there.
func _is_left_out(_corner: Vector3) -> bool:
	return false


func _build_sea() -> void:
	var depths := Image.create(columns, rows, false, Image.FORMAT_L8)
	for i in heights.size():
		@warning_ignore("integer_division")
		depths.set_pixel(i % columns, i / columns, Color.WHITE * clampf((heights[i] + 5.0) / 6.0, 0.0, 1.0))
	var water := ShaderMaterial.new()
	water.shader = preload("res://tropics/sea.gdshader")
	water.set_shader_parameter("noise", preload("res://levels/noise.png"))
	water.set_shader_parameter("depths", ImageTexture.create_from_image(depths))
	# To the middles of the outer dots of the picture.
	water.set_shader_parameter("from", from - Vector2.ONE * step / 2.0)
	water.set_shader_parameter("size", Vector2(columns, rows) * step)
	_plane("Sea", 0.0, water)
	# So nothing shows through the sea where the ground ends.
	var bottom := StandardMaterial3D.new()
	bottom.albedo_color = Color(0.1, 0.45, 0.55)
	_plane("SeaBottom", deepest - 0.35, bottom)


func _plane(called: String, at_height: float, material: Material) -> void:
	var made := MeshInstance3D.new()
	made.name = called
	made.mesh = PlaneMesh.new()
	made.mesh.size = Vector2.ONE * SEA_SIZE
	made.position.y = at_height
	made.material_override = material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


func _build_lava() -> void:
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = CylinderMesh.new()
	lake.mesh.top_radius = crater_radius
	lake.mesh.bottom_radius = crater_radius
	lake.mesh.height = 0.1
	lake.mesh.radial_segments = 28
	lake.position = Vector3(peak.x, crater_level, peak.y)
	lake.material_override = lava
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)


## The lava as one long mesh, for whatever throws people back out of it.
func lava_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	for i in lava_line.size():
		var way := (lava_line[mini(i + 1, lava_line.size() - 1)] - lava_line[maxi(i - 1, 0)]).slide(Vector3.UP).normalized()
		# It runs out into the sea in a rounded tongue.
		var left := lava_line[i].distance_to(lava_line[-1])
		var aside := Vector3(-way.z, 0.0, way.x) * lava_half * sqrt(clampf(left / 20.0 + 0.02, 0.0, 1.0))
		if i:
			along += lava_line[i].distance_to(lava_line[i - 1])
		for share: float in [-1.0, 0.0, 1.0]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(share, along))
			tool.add_vertex(lava_line[i] + aside * share)
	for i in lava_line.size() - 1:
		for column in 2:
			var a := i * 3 + column
			for corner: int in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				tool.add_index(corner)
	return tool.commit()
