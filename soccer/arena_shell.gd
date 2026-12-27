class_name ArenaShell
extends Node3D
## Builds the Dummy Dome: a pitch with rounded corners, walls that curve up out
## of the floor, two goals with nets, and stands full of dummies.
## The first team defends the goal at positive z.

const HALF_LENGTH := 46.0
const HALF_WIDTH := 30.0
const HEIGHT := 24.0
## Up to here you can't see through the walls.
const PAINTED_TO := 10.0
## Of the corners, and of the curve at the foot of the walls.
const CORNER := 13.0
const CURVE := 5.0
const GOAL_HALF := 8.0
const GOAL_HEIGHT := 6.4
const GOAL_DEPTH := 6.0
const CORNER_STEPS := 8
const CURVE_STEPS := 7
const WALL := 0.6

const ROWS := 6
## The lowest row looks over the painted part of the walls.
const STANDS_UP := 9.0
const ROW_RISE := 1.35
const ROW_DEPTH := 1.9
const STANDS_FROM := 5.0
const SEAT_GAP := 2.1
const SEATS_TAKEN := 0.72
const ADS_AT: Array[float] = [-24.0, 0.0, 24.0]

const PITCH := preload("res://soccer/pitch.gdshader")
const GLASS := preload("res://soccer/glass.gdshader")
const FAN := preload("res://soccer/fan.gdshader")
const CONCRETE := Color(0.42, 0.44, 0.5)
const STEEL := Color(0.2, 0.22, 0.27)

var _fans: Array[ShaderMaterial] = []
var _cheer: Array[float] = [0.0, 0.0]


## Which end a team defends: 1 or -1 along z.
static func goal_side(team: int) -> float:
	return 1.0 if team == 0 else -1.0


## In the middle of the goal a team defends.
static func goal_of(team: int) -> Vector3:
	return Vector3(0.0, 0.0, HALF_LENGTH * goal_side(team))


## The closest place to this that keeps this far from the walls. Inside a goal
## is fine too.
static func keep_inside(place: Vector3, room: float) -> Vector3:
	var found := place
	found.y = clampf(place.y, room * 0.5, HEIGHT - room)
	if absf(place.x) < GOAL_HALF - room * 0.5 and place.y < GOAL_HEIGHT and absf(place.z) > HALF_LENGTH - CORNER:
		found.z = clampf(place.z, -HALF_LENGTH - GOAL_DEPTH + room, HALF_LENGTH + GOAL_DEPTH - room)
		return found
	# From the rectangle that the rounded corners go around.
	var core := Vector3(clampf(place.x, CORNER - HALF_WIDTH, HALF_WIDTH - CORNER), place.y, clampf(place.z, CORNER - HALF_LENGTH, HALF_LENGTH - CORNER))
	var out := Vector2(place.x - core.x, place.z - core.z)
	if absf(place.z) > HALF_LENGTH and absf(place.x) < GOAL_HALF:
		# In a goal, touching the side.
		found.x = clampf(place.x, -GOAL_HALF + room, GOAL_HALF - room)
		found.z = clampf(place.z, -HALF_LENGTH - GOAL_DEPTH + room, HALF_LENGTH + GOAL_DEPTH - room)
		found.y = minf(found.y, GOAL_HEIGHT - room)
		return found
	if out.length() > CORNER - room:
		out = out.normalized() * (CORNER - room)
		found.x = core.x + out.x
		found.z = core.z + out.y
	return found


static func is_inside(place: Vector3) -> bool:
	return keep_inside(place, 0.0).distance_to(place) < 1.2


func _ready() -> void:
	_build_floor()
	_build_walls()
	for team in 2:
		_build_goal(team)
	_build_stands()
	_build_floodlights()


## Everyone behind that goal goes wild.
func cheer(team: int) -> void:
	_cheer[team] = 1.0


func _process(delta: float) -> void:
	for team in 2:
		_cheer[team] = move_toward(_cheer[team], 0.0, delta / 5.0)
		_fans[team].set_shader_parameter("cheer", smoothstep(0.0, 0.4, _cheer[team]))


## Round the pitch: where, which way is out, and whether the wall from here to
## the next has the goal in it.
func _outline() -> Array:
	var found := []
	var middle := Vector2(HALF_WIDTH - CORNER, HALF_LENGTH - CORNER)
	var signs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for corner in 4:
		var around: Vector2 = middle * signs[corner]
		for i in CORNER_STEPS + 1:
			var way := Vector2.from_angle((corner + i / float(CORNER_STEPS)) * PI / 2.0)
			found.append([around + way * CORNER, way, false])
		if corner % 2 == 0:
			# Along the end, past both posts.
			var side: float = signs[corner].y
			var way := Vector2(0, side)
			found.append([Vector2(GOAL_HALF * side, HALF_LENGTH * side), way, true])
			found.append([Vector2(-GOAL_HALF * side, HALF_LENGTH * side), way, false])
		else:
			var side: float = signs[corner].x
			for i in range(1, 6):
				found.append([Vector2(HALF_WIDTH * side, lerpf(middle.y, -middle.y, i / 6.0) * -side), Vector2(side, 0), false])
	return found


## Up the wall: how far in from it, how high, and how much it faces up.
func _profile() -> Array:
	var found := []
	for i in CURVE_STEPS + 1:
		var turn := i / float(CURVE_STEPS) * PI / 2.0
		found.append([CURVE * (1.0 - sin(turn)), CURVE * (1.0 - cos(turn)), cos(turn)])
	found.append([0.0, GOAL_HEIGHT, 0.0])
	found.append([0.0, PAINTED_TO, 0.0])
	found.append([0.0, HEIGHT, 0.0])
	return found


func _build_floor() -> void:
	var size := Vector3(HALF_WIDTH * 2.0 + 60.0, 2.0, HALF_LENGTH * 2.0 + 60.0)
	_add_box("Floor", size, Vector3(0, -1, 0), null)
	var grass := MeshInstance3D.new()
	grass.name = "Grass"
	grass.mesh = PlaneMesh.new()
	grass.mesh.size = Vector2(HALF_WIDTH * 2.0, (HALF_LENGTH + GOAL_DEPTH) * 2.0)
	var paint := ShaderMaterial.new()
	paint.shader = PITCH
	paint.set_shader_parameter("half_size", Vector2(HALF_WIDTH, HALF_LENGTH))
	paint.set_shader_parameter("goal_half", GOAL_HALF)
	paint.set_shader_parameter("first", SoccerMatch.COLORS[0])
	paint.set_shader_parameter("second", SoccerMatch.COLORS[1])
	grass.material_override = paint
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
	var around := MeshInstance3D.new()
	around.name = "Around"
	around.mesh = PlaneMesh.new()
	around.mesh.size = Vector2(320, 340)
	around.position.y = -0.06
	around.material_override = _plain(Color(0.3, 0.33, 0.4))
	around.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(around)


func _build_walls() -> void:
	var outline := _outline()
	var profile := _profile()
	var solid := SurfaceTool.new()
	var glass := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var along := 0.0
	for i in outline.size():
		var here: Array = outline[i]
		var next: Array = outline[(i + 1) % outline.size()]
		var step: float = (next[0] - here[0]).length()
		for j in profile.size() - 1:
			if here[2] and profile[j + 1][1] <= GOAL_HEIGHT:
				continue
			var tool := solid if profile[j + 1][1] <= PAINTED_TO else glass
			var corners := []
			for spot: Array in [[here, j, along], [next, j, along + step], [next, j + 1, along + step], [here, j + 1, along]]:
				var out: Vector2 = spot[0][1]
				var rung: Array = profile[spot[1]]
				var at: Vector2 = spot[0][0] - out * rung[0]
				var normal := Vector3(-out.x * sqrt(1.0 - rung[2] * rung[2]), rung[2], -out.y * sqrt(1.0 - rung[2] * rung[2]))
				corners.append([Vector3(at.x, rung[1], at.y), normal, Vector2(spot[2], rung[1])])
			_add_quad(tool, corners, faces)
		along += step
	# Beside each goal the curve stops, and shows its end.
	for end: float in [1.0, -1.0]:
		for side: float in [1.0, -1.0]:
			var corner := Vector3(GOAL_HALF * side, 0.0, HALF_LENGTH * end)
			for j in CURVE_STEPS:
				var from := corner + Vector3(0, profile[j][1], -end * profile[j][0])
				var to := corner + Vector3(0, profile[j + 1][1], -end * profile[j + 1][0])
				var normal := Vector3(-side, 0, 0)
				var points := [corner, from, to]
				if (to - corner).cross(from - corner).dot(normal) < 0.0:
					points = [corner, to, from]
				for point: Vector3 in points:
					solid.set_normal(normal)
					solid.set_uv(Vector2(0, 0.6))
					solid.add_vertex(point)
					faces.append(point)
	var body := StaticBody3D.new()
	body.name = "Walls"
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.backface_collision = true
	shape.shape.set_faces(faces)
	body.add_child(shape)
	add_child(body)
	_show(solid.commit(), _curve_paint(), "Curve")
	_show(glass.commit(), _glass_paint(0.05, 2.0), "Glass", false)
	_add_box("Roof", Vector3(HALF_WIDTH * 2.0 + 4.0, 1.0, HALF_LENGTH * 2.0 + 4.0), Vector3(0, HEIGHT + 0.5, 0), null)
	# In case anything gets squeezed through.
	for side: float in [1.0, -1.0]:
		_add_box("Guard", Vector3(2.0, HEIGHT, HALF_LENGTH * 2.0), Vector3(side * (HALF_WIDTH + 1.05), HEIGHT / 2.0, 0), null)
	# A steel rim on top of the glass.
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var here: Array = outline[i]
		var next: Array = outline[(i + 1) % outline.size()]
		_add_beam(rim, here, next, HEIGHT, 0.32)
	_show(rim.commit(), _plain(Color(0.92, 0.93, 0.96)), "Rim")


## A square bar from one place on the outline to the next.
func _add_beam(tool: SurfaceTool, here: Array, next: Array, height: float, half: float) -> void:
	var ring := [Vector2(-half, -half), Vector2(-half, half), Vector2(half, half), Vector2(half, -half)]
	for k in 4:
		var one: Vector2 = ring[k]
		var two: Vector2 = ring[(k + 1) % 4]
		var middle := (one + two) / (2.0 * half)
		var corners := []
		for spot: Array in [[here, one], [next, one], [next, two], [here, two]]:
			var out: Vector2 = spot[0][1]
			var at: Vector2 = spot[0][0] + out * spot[1].x
			corners.append([Vector3(at.x, height + spot[1].y, at.y), Vector3(out.x * middle.x, middle.y, out.y * middle.x), Vector2.ZERO])
		_add_quad(tool, corners, PackedVector3Array())


## Four corners in order. Turns them round if they would face away from their
## normals.
func _add_quad(tool: SurfaceTool, corners: Array, faces: PackedVector3Array) -> void:
	var facing: Vector3 = (corners[2][0] - corners[0][0]).cross(corners[1][0] - corners[0][0])
	if facing.dot(corners[0][1] + corners[2][1]) < 0.0:
		corners.reverse()
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(corners[i][1])
		tool.set_uv(corners[i][2])
		tool.add_vertex(corners[i][0])
		faces.append(corners[i][0])


func _build_goal(team: int) -> void:
	var end := goal_side(team)
	var color := SoccerMatch.COLORS[team]
	var middle := HALF_LENGTH + GOAL_DEPTH / 2.0
	var net := _glass_paint(0.0, 0.55)
	net.set_shader_parameter("line", 0.09)
	net.set_shader_parameter("line_alpha", 0.75)
	for side: float in [1.0, -1.0]:
		_add_box("GoalSide", Vector3(WALL, GOAL_HEIGHT, GOAL_DEPTH), Vector3(side * (GOAL_HALF + WALL / 2.0), GOAL_HEIGHT / 2.0, middle * end), null)
	_add_box("GoalTop", Vector3(GOAL_HALF * 2.0 + WALL * 2.0, WALL, GOAL_DEPTH), Vector3(0, GOAL_HEIGHT + WALL / 2.0, middle * end), null)
	_add_box("GoalBack", Vector3(GOAL_HALF * 2.0 + WALL * 2.0, GOAL_HEIGHT + WALL, WALL), Vector3(0, GOAL_HEIGHT / 2.0, (HALF_LENGTH + GOAL_DEPTH + WALL / 2.0) * end), null)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := (HALF_LENGTH + GOAL_DEPTH) * end
	var front := HALF_LENGTH * end
	var w := GOAL_HALF
	var h := GOAL_HEIGHT
	var sheets := [
		[Vector3(-w, 0, back), Vector3(w, 0, back), Vector3(w, h, back), Vector3(-w, h, back), Vector3(0, 0, -end), Vector2(w * 2.0, h)],
		[Vector3(-w, 0, front), Vector3(-w, 0, back), Vector3(-w, h, back), Vector3(-w, h, front), Vector3(1, 0, 0), Vector2(GOAL_DEPTH, h)],
		[Vector3(w, 0, front), Vector3(w, 0, back), Vector3(w, h, back), Vector3(w, h, front), Vector3(-1, 0, 0), Vector2(GOAL_DEPTH, h)],
		[Vector3(-w, h, front), Vector3(w, h, front), Vector3(w, h, back), Vector3(-w, h, back), Vector3(0, -1, 0), Vector2(w * 2.0, GOAL_DEPTH)],
	]
	for sheet: Array in sheets:
		var size: Vector2 = sheet[5]
		var uvs := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
		var corners := []
		for i in 4:
			corners.append([sheet[i], sheet[4], uvs[i]])
		_add_quad(tool, corners, PackedVector3Array())
	_show(tool.commit(), net, "Net", false)
	# The frame, thick enough to see from the other end.
	var paint := _plain(color.lightened(0.1))
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = 0.7
	for side: float in [1.0, -1.0]:
		_add_bar(Vector3(0.54, h + 0.5, 0.5), Vector3(side * (w + 0.23), (h + 0.5) / 2.0, front), paint)
		_add_bar(Vector3(0.24, h, 0.24), Vector3(side * (w + 0.12), h / 2.0, back), paint)
		_add_bar(Vector3(0.24, 0.24, GOAL_DEPTH), Vector3(side * (w + 0.12), h + 0.12, middle * end), paint)
	_add_bar(Vector3(w * 2.0 + 0.02, 0.5, 0.5), Vector3(0, h + 0.25, front), paint)
	_add_bar(Vector3(w * 2.0, 0.24, 0.24), Vector3(0, h + 0.12, back), paint)


func _add_bar(size: Vector3, at: Vector3, paint: Material) -> void:
	var bar := MeshInstance3D.new()
	bar.mesh = BoxMesh.new()
	bar.mesh.size = size
	bar.mesh.material = paint
	bar.position = at
	add_child(bar)


## Rows of steps on all four sides, with someone in most of the seats.
func _build_stands() -> void:
	var seats: Array[Array] = [[], []]
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var step_paint := _plain(CONCRETE)
	for side: float in [1.0, -1.0]:
		for row in ROWS:
			var out := STANDS_FROM + (row + 0.5) * ROW_DEPTH
			var top := STANDS_UP + row * ROW_RISE
			# Along the sides, then behind the goals.
			_add_bar(Vector3(ROW_DEPTH, top, HALF_LENGTH * 2.0 + 4.0), Vector3(side * (HALF_WIDTH + out), top / 2.0, 0), step_paint)
			_add_bar(Vector3(HALF_WIDTH * 2.0 + 4.0, top, ROW_DEPTH), Vector3(0, top / 2.0, side * (HALF_LENGTH + GOAL_DEPTH + out - 2.0)), step_paint)
			var place := -HALF_LENGTH + 1.0
			while place < HALF_LENGTH:
				if luck.randf() < SEATS_TAKEN and absf(place) > 1.2 and not (row == ROWS - 1 and _is_behind_ad(place)):
					var at := Vector3(side * (HALF_WIDTH + out), top, place + luck.randf_range(-0.4, 0.4))
					seats[0 if place > 0.0 else 1].append(Transform3D(Basis(Vector3.UP, side * PI / 2.0), at))
				place += SEAT_GAP
			place = -HALF_WIDTH + 1.0
			while place < HALF_WIDTH:
				if luck.randf() < SEATS_TAKEN:
					var at := Vector3(place + luck.randf_range(-0.4, 0.4), top, side * (HALF_LENGTH + GOAL_DEPTH + out - 2.0))
					seats[0 if side > 0.0 else 1].append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), at))
				place += SEAT_GAP
	var body := _fan_mesh()
	for team in 2:
		var paint := ShaderMaterial.new()
		paint.shader = FAN
		paint.set_shader_parameter("shirt", SoccerMatch.COLORS[team])
		_fans.append(paint)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = body
		many.instance_count = seats[team].size()
		for i in many.instance_count:
			many.set_instance_transform(i, seats[team][i])
			many.set_instance_custom_data(i, Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
		var fans := MultiMeshInstance3D.new()
		fans.name = "Fans%d" % team
		fans.multimesh = many
		fans.material_override = paint
		fans.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fans)


## The billboards stand on the top row.
func _is_behind_ad(place: float) -> bool:
	return ADS_AT.any(func(at: float) -> bool: return absf(place - at) < 7.5)


## Lamps on tall poles behind the corners.
func _build_floodlights() -> void:
	var steel := _plain(STEEL)
	var lit := _plain(Color.WHITE)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.97, 0.88)
	lit.emission_energy_multiplier = 1.6
	for x: float in [1.0, -1.0]:
		for z: float in [1.0, -1.0]:
			var foot := Vector3(x * (HALF_WIDTH + 13.0), 0.0, z * (HALF_LENGTH + 13.0))
			_add_bar(Vector3(0.9, 37.0, 0.9), foot + Vector3.UP * 18.5, steel)
			var turn := Basis.looking_at(Vector3(x, 0.45, z).normalized())
			var frame := MeshInstance3D.new()
			frame.mesh = BoxMesh.new()
			frame.mesh.size = Vector3(8.0, 5.0, 0.5)
			frame.mesh.material = steel
			frame.transform = Transform3D(turn, foot + Vector3.UP * 38.0)
			add_child(frame)
			for i in 12:
				var lamp := MeshInstance3D.new()
				lamp.mesh = BoxMesh.new()
				lamp.mesh.size = Vector3(1.5, 1.2, 0.3)
				lamp.mesh.material = lit
				lamp.transform = Transform3D(turn, frame.transform * Vector3((i % 4 - 1.5) * 1.85, (i / 4 - 1.0) * 1.55, 0.2))
				add_child(lamp)


## One dummy in few triangles. Vertex color: red for skin, green for black
## parts, blue for the arms, which wave.
func _fan_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lump(tool, Vector3(0, 0.5, 0), Vector3(0.34, 0.5, 0.26), Color(0, 0, 0))
	_add_lump(tool, Vector3(0, 1.28, 0), Vector3(0.29, 0.33, 0.29), Color(1, 0, 0))
	for side: float in [1.0, -1.0]:
		_add_lump(tool, Vector3(side * 0.44, 1.05, -0.05), Vector3(0.1, 0.36, 0.1), Color(0, 0, 1))
		_add_lump(tool, Vector3(side * 0.11, 1.33, -0.27), Vector3(0.055, 0.07, 0.03), Color(0, 1, 0))
	return tool.commit()


## A ball of a few sides, stretched.
func _add_lump(tool: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var sides := 7
	var rings := 4
	for ring in rings:
		for i in sides:
			var corners: Array[Vector3] = []
			for spot: Vector2i in [Vector2i(i, ring), Vector2i(i + 1, ring), Vector2i(i + 1, ring + 1), Vector2i(i, ring + 1)]:
				var around := TAU * spot.x / sides
				var down := PI * spot.y / rings
				corners.append(Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around)))
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal((corners[k] / size).normalized())
				tool.set_color(color)
				tool.add_vertex(at + corners[k] * size)


func _add_box(called: String, size: Vector3, at: Vector3, paint: Material) -> void:
	var body := StaticBody3D.new()
	body.name = called
	body.position = at
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	add_child(body, true)
	if paint:
		_add_bar(size, at, paint)


func _show(mesh: Mesh, paint: Material, called: String, has_shadow := true) -> void:
	var shown := MeshInstance3D.new()
	shown.name = called
	shown.mesh = mesh
	shown.material_override = paint
	if not has_shadow:
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown, true)


func _plain(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.8
	return paint


func _curve_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://soccer/curve.gdshader")
	paint.set_shader_parameter("first", SoccerMatch.COLORS[0])
	paint.set_shader_parameter("second", SoccerMatch.COLORS[1])
	paint.set_shader_parameter("top", PAINTED_TO)
	return paint


func _glass_paint(fill: float, gap: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GLASS
	paint.set_shader_parameter("fill", fill)
	paint.set_shader_parameter("gap", gap)
	return paint
