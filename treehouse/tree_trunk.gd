class_name TreeTrunk
extends StaticBody3D
## The trunk, with a hollow that the road goes through from one side to the other.

const SIDES := 72
## Heights of the rings of corners. Two of them are the bottom and the top of
## both holes.
const HEIGHTS: Array[float] = [-30.0, -14.0, 0.0, 14.0, 28.0, 42.0, 55.0, 67.0, 78.0, 88.0, 0.0, 0.0, 122.0, 134.0, 148.0, 162.0, 178.0, 194.0, 212.0, 232.0]
const HOLE_BOTTOM_RING := 10
const HOLE_BELOW := 4.5
const HOLE_ABOVE := 12.0
## Sides of the trunk left out, on either side of the middle of a hole.
const HOLE_SIDES := 3
const LIP_SIDES := 20
const LIP_IN := Vector2(12.0, 11.0)
const LIP_OUT := Vector2(20.0, 17.0)
const LIP_BULGE := 3.2
## The way through: how wide it is on either side and how high, going in.
const HALL: Array[Vector3] = [Vector3(1.0, 12.0, 11.0), Vector3(0.8, 11.6, 10.5), Vector3(0.62, 13.0, 11.5), Vector3(0.5, 20.0, 16.0), Vector3(0.36, 27.0, 21.0), Vector3(0.18, 30.0, 24.0), Vector3(0.0, 31.0, 25.0)]
const HALL_SIDES := 14
const FLOOR_DROP := 0.55

@export var road: TrackRoad
## Where the road goes in and comes out, in metres along it.
@export var enters := 0.0
@export var leaves := 0.0
@export var bark: Material
@export var inside: Material


## How far out the bark is.
static func radius_at(height: float, angle: float) -> float:
	var thick := 54.0
	if height < 70.0:
		thick += pow((70.0 - height) / 90.0, 2.2) * 40.0
	elif height > 120.0:
		thick -= (height - 120.0) * 0.2
	var folds := sin(angle * 7.0 + height * 0.006) * 1.6 + sin(angle * 16.0 - height * 0.013) * 1.0 + sin(angle * 3.0 + 1.0) * 1.8
	var root := maxf(sin(angle * 6.0 + 0.5), 0.0) * clampf((45.0 - height) / 60.0, 0.0, 1.0) * 16.0
	return thick + folds + root


static func on_bark(height: float, angle: float, out := 0.0) -> Vector3:
	var radius := radius_at(height, angle) + out
	return Vector3(cos(angle) * radius, height, sin(angle) * radius)


func _ready() -> void:
	# The road goes in at the back, where z is lowest.
	var holes: Array[Transform3D] = [road.place_on(enters), road.place_on(leaves)]
	var low := (holes[0].origin.y + holes[1].origin.y) / 2.0
	var heights := HEIGHTS.duplicate()
	heights[HOLE_BOTTOM_RING] = low - HOLE_BELOW
	heights[HOLE_BOTTOM_RING + 1] = low + HOLE_ABOVE
	_add_bark(heights)
	for i in 2:
		_add_lip(holes[i].origin.y, -PI / 2.0 if i == 0 else PI / 2.0)
	_add_hall()


func _add_bark(heights: Array[float]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for height in heights:
		for j in SIDES + 1:
			var angle := TAU * j / SIDES
			tool.set_uv(Vector2(340.0 * j / SIDES, height))
			tool.add_vertex(on_bark(height, angle))
	var row := SIDES + 1
	for i in heights.size() - 1:
		for j in SIDES:
			# A quarter and three quarters of the way round.
			@warning_ignore("integer_division")
			var beside := mini(absi(j * 2 + 1 - SIDES / 2), absi(j * 2 + 1 - SIDES * 3 / 2))
			if i == HOLE_BOTTOM_RING and beside < HOLE_SIDES * 2:
				continue
			var a := i * row + j
			for corner: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				tool.add_index(corner)
	tool.generate_normals()
	_finish(tool, bark)


## The bark has grown thick around the holes.
func _add_lip(floor_height: float, middle: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 6
	for i in RINGS + 1:
		var share := float(i) / RINGS
		var size := LIP_IN.lerp(LIP_OUT, share)
		var bulge := sin(share * PI) * LIP_BULGE - (4.0 if i == 0 else 1.2 if i == RINGS else 0.0)
		for j in LIP_SIDES + 1:
			var turn := TAU * j / LIP_SIDES
			var lump := 1.0 + 0.05 * sin(turn * 5.0 + middle) * share
			var across := cos(turn) * size.x * lump
			var height := floor_height + 0.4 + sin(turn) * size.y * lump * (1.0 if sin(turn) > 0.0 else 0.62)
			# The underside of the hole is where the road is, so nothing sticks up there.
			if sin(turn) < 0.0 and absf(across) < 13.0:
				height = minf(height, floor_height - 1.2)
			var angle := middle + across / 54.0 * (-1.0 if middle < 0.0 else 1.0)
			tool.set_uv(Vector2(share * 14.0, j * 5.0))
			tool.add_vertex(on_bark(height, angle, bulge))
	var row := LIP_SIDES + 1
	for i in RINGS:
		for j in LIP_SIDES:
			var a := i * row + j
			var corners: Array[int] = [a, a + 1, a + row, a + 1, a + row + 1, a + row]
			if middle > 0.0:
				corners.reverse()
			for corner in corners:
				tool.add_index(corner)
	tool.generate_normals()
	_finish(tool, bark)


## The hollow itself: an arch that widens into a hall.
func _add_hall() -> void:
	var walls := SurfaceTool.new()
	var ground := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := HALL.size() * 2 - 1
	for i in parts:
		var step := HALL[i] if i < HALL.size() else HALL[parts - 1 - i]
		var share := 0.5 - step.x * 0.5 if i < HALL.size() else 0.5 + step.x * 0.5
		var along := lerpf(enters - 1.0, leaves + 1.0, share)
		var frame := road.place_on(along)
		for j in HALL_SIDES + 1:
			var turn := PI * j / HALL_SIDES
			var lump := 1.0 + 0.05 * sin(turn * 6.0 + along * 0.2) * (1.0 - step.x)
			var spot := Vector3(cos(turn) * step.y * lump, sin(turn) * step.z * lump - FLOOR_DROP, 0.0)
			walls.set_uv(Vector2(turn * 20.0, along))
			walls.add_vertex(frame * spot)
		for j in 5:
			ground.set_uv(Vector2((j - 2.0) * step.y / 2.0, along))
			ground.add_vertex(frame * Vector3((j - 2.0) * step.y / 2.0, -FLOOR_DROP, 0.0))
	for i in parts - 1:
		for j in HALL_SIDES:
			var a := i * (HALL_SIDES + 1) + j
			var row := HALL_SIDES + 1
			for corner: int in [a, a + row, a + 1, a + 1, a + row, a + row + 1]:
				walls.add_index(corner)
		for j in 4:
			var a := i * 5 + j
			for corner: int in [a, a + 5, a + 1, a + 1, a + 5, a + 6]:
				ground.add_index(corner)
	walls.generate_normals()
	ground.generate_normals()
	_finish(walls, inside)
	_finish(ground, inside)


func _finish(tool: SurfaceTool, look: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = look
	add_child(mesh)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	shape.shape.backface_collision = true
	add_child(shape)
