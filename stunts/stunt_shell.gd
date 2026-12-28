class_name StuntShell
extends ArenaShell
## Builds the Stunt Bowl: walls to drive up with a deck on top, stands around
## it, and inside it loops, a corkscrew, a tower with a big drop, a jump over
## buses and everything else worth breaking a kart on.

## One thing to drive over or through.
class Stunt:
	var name := ""
	## The middle of its road, from one end to the other.
	var frames: Array[Transform3D] = []
	var width := 5.0

const BOWL := Vector2(62.0, 95.0)
const BEND := 30.0
const BEND_STEPS := 12
const SIDE_STEPS := 8
## Of the curve that the walls are, and how far round it they go.
const WALL_RADIUS := 9.0
const WALL_TURN := deg_to_rad(80.0)
const WALL_STEPS := 9
const DECK_WIDTH := 8.0
const FENCE := 1.1
const FENCE_GLASS := 5.0
const SKY := 45.0
const TIERS := 5

const MESA_TOP := 7.0
const MESA_FOOT := 19.0
const MESA_HEIGHT := 3.5

const LEAD := 8.0
const CORKSCREW_LIFT := 1.3
const TOWER_ROAD := 5.4
const FLARE := 1.6
const RIM_WIDTH := 0.3
const THICKNESS := 0.4
const PLATE := 1.2

const CREAM := Color(1.0, 0.95, 0.86)
const RED := Color(0.9, 0.2, 0.17)
const BLUE := Color(0.14, 0.42, 0.9)
const YELLOW := Color(1.0, 0.74, 0.1)
const PURPLE := Color(0.55, 0.28, 0.82)
const GREEN := Color(0.2, 0.68, 0.32)
const ORANGE := Color(1.0, 0.46, 0.1)

const LILITA := preload("res://menu/fonts/lilita_one.woff2")

var stunts: Array[Stunt] = []
## To jump through: where, which way it faces, and how wide.
var hoops: Array[Transform3D] = []
var screens: Array[Label3D] = []

## The rest is for whoever builds something else out of the same parts.
var bowl := BOWL
var bend := BEND
var sky := SKY
var tiers := TIERS
var shirts: Array[Color] = [ORANGE, Color(0.1, 0.6, 0.65)]
var fence_color := RED
var fence_glass := FENCE_GLASS
var mesa_top := MESA_TOP
var mesa_foot := MESA_FOOT
var mesa_height := MESA_HEIGHT
var mesa_colors: Array[Color] = [Color(0.14, 0.66, 0.68), Color(0.1, 0.55, 0.6), RED, CREAM]
var wall_paint := ShaderMaterial.new()
var deck_paint: Material

var _steel: StandardMaterial3D


func _init() -> void:
	wall_paint.shader = preload("res://stunts/wall.gdshader")
	deck_paint = _plain(Color(0.86, 0.8, 0.7))


static func deck_height() -> float:
	return WALL_RADIUS * (1.0 - cos(WALL_TURN))


## How far outside the top of the walls. Less than nothing is inside the bowl.
func outside_by(place: Vector3) -> float:
	var over := Vector2(absf(place.x), absf(place.z)) - bowl + Vector2.ONE * bend
	return Vector2(maxf(over.x, 0.0), maxf(over.y, 0.0)).length() + minf(maxf(over.x, over.y), 0.0) - bend


## The closest place that is at least this far inside the top of the walls.
func keep_in_bowl(place: Vector3, room: float) -> Vector3:
	var core := bowl - Vector2.ONE * bend
	var middle := Vector2(clampf(place.x, -core.x, core.x), clampf(place.z, -core.y, core.y))
	var out := (Vector2(place.x, place.z) - middle).limit_length(bend - room)
	return Vector3(middle.x + out.x, place.y, middle.y + out.y)


func _ready() -> void:
	_steel = _plain(STEEL)
	_build_ground()
	_build_bowl()
	_build_seats()
	_build_lamps()
	_build_loops()
	_build_tower()
	_build_bus_jump()
	_build_humps()
	_build_mesa()


## Everybody in the stands.
func cheer_all() -> void:
	cheer(0)
	cheer(1)


#region The bowl

## Round the top of the walls: where, which way is out, and how far along.
func _rim() -> Array:
	var found := []
	var core := bowl - Vector2.ONE * bend
	var signs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for corner in 4:
		var middle: Vector2 = core * signs[corner]
		for i in BEND_STEPS + 1:
			var way := Vector2.from_angle((corner + i / float(BEND_STEPS)) * PI / 2.0)
			found.append([middle + way * bend, way, 0.0])
		var next: Vector2 = core * signs[(corner + 1) % 4]
		var out := Vector2.from_angle((corner + 1) * PI / 2.0)
		for i in range(1, SIDE_STEPS):
			found.append([middle.lerp(next, i / float(SIDE_STEPS)) + out * bend, out, 0.0])
	for i in range(1, found.size()):
		found[i][2] = found[i - 1][2] + found[i][0].distance_to(found[i - 1][0])
	return found


func _build_ground() -> void:
	_add_box("Floor", Vector3(BOWL.x * 2.0 + 60.0, 2.0, BOWL.y * 2.0 + 60.0), Vector3(0, -1, 0), null)
	var dirt := MeshInstance3D.new()
	dirt.name = "Dirt"
	dirt.mesh = PlaneMesh.new()
	dirt.mesh.size = BOWL * 2.0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://stunts/dirt.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	dirt.material_override = paint
	dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dirt)
	var around := MeshInstance3D.new()
	around.name = "Around"
	around.mesh = PlaneMesh.new()
	around.mesh.size = Vector2(420, 480)
	around.position.y = -0.08
	around.material_override = _plain(Color(0.36, 0.5, 0.3))
	around.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(around)


## Rows of [how far out, how high, normal out, normal up] become one surface all
## the way round. A step in the normals needs its row twice.
func _go_round(rim: Array, rows: Array, called: String, paint: Material, faces: PackedVector3Array, has_shadow := false) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rim.size():
		var here: Array = rim[i]
		var next: Array = rim[(i + 1) % rim.size()]
		var along: float = here[2] + here[0].distance_to(next[0])
		for j in range(0, rows.size() - 1):
			var corners := []
			for spot: Array in [[here, rows[j], here[2]], [next, rows[j], along], [next, rows[j + 1], along], [here, rows[j + 1], here[2]]]:
				var out: Vector2 = spot[0][1]
				var row: Array = spot[1]
				var at: Vector2 = spot[0][0] + out * row[0]
				corners.append([Vector3(at.x, row[1], at.y), Vector3(out.x * row[2], row[3], out.y * row[2]), Vector2(spot[2], row[1])])
			if corners[0][0].is_equal_approx(corners[3][0]):
				continue
			_add_quad(tool, corners, faces)
	if paint:
		_show(tool.commit(), paint, called, has_shadow)


func _build_bowl() -> void:
	var rim := _rim()
	var top := deck_height()
	var foot := WALL_RADIUS * sin(WALL_TURN)
	var rows := []
	for i in WALL_STEPS + 1:
		var turn := WALL_TURN * i / WALL_STEPS
		rows.append([WALL_RADIUS * sin(turn) - foot, WALL_RADIUS * (1.0 - cos(turn)), -sin(turn), cos(turn)])
	var faces := PackedVector3Array()
	wall_paint.set_shader_parameter("top", top)
	_go_round(rim, rows, "Wall", wall_paint, faces)
	_add_solid("Walls", faces, true)
	faces = PackedVector3Array()
	_go_round(rim, [[0.0, top, 0.0, 1.0], [DECK_WIDTH, top, 0.0, 1.0]], "Deck", deck_paint, faces)
	_go_round(rim, [[DECK_WIDTH, top, -1.0, 0.0], [DECK_WIDTH, sky, -1.0, 0.0]], "", null, faces)
	_add_solid("Decks", faces, false)
	var fence := top + FENCE
	_go_round(rim, [[DECK_WIDTH, top, -1.0, 0.0], [DECK_WIDTH, fence, -1.0, 0.0]], "Fence", _plain(fence_color), PackedVector3Array())
	_go_round(rim, [[DECK_WIDTH, fence, 0.0, 1.0], [DECK_WIDTH + 0.5, fence, 0.0, 1.0]], "FenceTop", _plain(CREAM), PackedVector3Array())
	_go_round(rim, [[DECK_WIDTH + 0.2, fence, -1.0, 0.0], [DECK_WIDTH + 0.2, fence + fence_glass, -1.0, 0.0]], "Glass", _glass_paint(0.03, 2.5), PackedVector3Array())
	_add_box("Sky", Vector3(bowl.x * 2.0 + 40.0, 1.0, bowl.y * 2.0 + 40.0), Vector3(0, sky + 0.5, 0), null)


func _build_seats() -> void:
	var rim := _rim()
	var from := DECK_WIDTH + 0.5
	var low := deck_height() + 0.6
	var rows := []
	for tier in tiers:
		var out := from + tier * ROW_DEPTH
		var high := low + tier * ROW_RISE
		rows.append([out, high - (ROW_RISE if tier else 0.0), -1.0, 0.0])
		rows.append([out, high, -1.0, 0.0])
		rows.append([out, high, 0.0, 1.0])
		rows.append([out + ROW_DEPTH, high, 0.0, 1.0])
	var back := from + tiers * ROW_DEPTH
	var high_up := low + (tiers - 1) * ROW_RISE
	rows.append_array([[back, high_up, -1.0, 0.0], [back, high_up + 2.4, -1.0, 0.0], [back, high_up + 2.4, 0.0, 1.0], [back + 0.5, high_up + 2.4, 0.0, 1.0],
			[back + 0.5, high_up + 2.4, 1.0, 0.0], [back + 0.5, -0.1, 1.0, 0.0]])
	_go_round(rim, rows, "Stands", _plain(CONCRETE), PackedVector3Array())
	var luck := RandomNumberGenerator.new()
	luck.seed = 12
	var seats: Array[Array] = [[], []]
	for tier in tiers:
		var out := from + (tier + 0.5) * ROW_DEPTH
		var until := luck.randf_range(0.0, SEAT_GAP)
		for i in rim.size():
			var here: Array = rim[i]
			var next: Array = rim[(i + 1) % rim.size()]
			var one: Vector2 = here[0] + here[1] * out
			var two: Vector2 = next[0] + next[1] * out
			var length := one.distance_to(two)
			while until < length:
				var at := one.lerp(two, until / length)
				until += SEAT_GAP * luck.randf_range(1.0, 2.2)
				if _is_covered(at, tier == tiers - 1):
					continue
				var way: Vector2 = here[1]
				seats[luck.randi() % 2].append(Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), Vector3(at.x, low + tier * ROW_RISE, at.y)))
			until -= length
	var body := _fan_mesh()
	for team in 2:
		var paint := ShaderMaterial.new()
		paint.shader = FAN
		paint.set_shader_parameter("shirt", shirts[team])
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


## Nobody sits where they couldn't be seen.
func _is_covered(place: Vector2, is_top_row: bool) -> bool:
	return is_top_row and absf(place.x) > bowl.x and StuntBowl.ADS_AT.any(func(at: float) -> bool: return absf(place.y - at) < 8.0)


func _build_lamps() -> void:
	var lit := _plain(Color.WHITE)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.97, 0.88)
	lit.emission_energy_multiplier = 1.6
	for x: float in [1.0, -1.0]:
		for z: float in [1.0, -1.0]:
			var foot := Vector3(x * (BOWL.x + 14.0), 0.0, z * (BOWL.y + 14.0))
			_add_bar(Vector3(1.1, 40.0, 1.1), foot + Vector3.UP * 20.0, _steel)
			var turn := Basis.looking_at(Vector3(x, 0.45, z).normalized())
			var frame := MeshInstance3D.new()
			frame.mesh = BoxMesh.new()
			frame.mesh.size = Vector3(10.0, 6.0, 0.6)
			frame.mesh.material = _steel
			frame.transform = Transform3D(turn, foot + Vector3.UP * 41.0)
			add_child(frame)
			for i in 12:
				var lamp := MeshInstance3D.new()
				lamp.mesh = BoxMesh.new()
				lamp.mesh.size = Vector3(1.8, 1.4, 0.3)
				lamp.mesh.material = lit
				lamp.transform = Transform3D(turn, frame.transform * Vector3((i % 4 - 1.5) * 2.3, (i / 4 - 1.0) * 1.85, 0.25))
				add_child(lamp)
	# A screen above each end.
	for end: float in [1.0, -1.0]:
		var board := Node3D.new()
		board.position = Vector3(0.0, 25.0, end * (BOWL.y + 19.5))
		board.rotation.y = PI if end > 0.0 else 0.0
		add_child(board)
		for part: Array in [[Vector3(26.0, 8.0, 0.8), Vector3.ZERO, Color(0.05, 0.06, 0.08)], [Vector3(0.9, 25.0, 0.9), Vector3(-9.0, -12.5, -0.6), STEEL], [Vector3(0.9, 25.0, 0.9), Vector3(9.0, -12.5, -0.6), STEEL]]:
			var bar := MeshInstance3D.new()
			bar.mesh = BoxMesh.new()
			bar.mesh.size = part[0]
			bar.mesh.material = _plain(part[2])
			bar.position = part[1]
			board.add_child(bar)
		var text := Label3D.new()
		text.font = LILITA
		text.font_size = 130
		text.pixel_size = 0.022
		text.outline_size = 0
		text.modulate = Color(1.0, 0.85, 0.35)
		text.line_spacing = -10.0
		text.position.z = 0.46
		board.add_child(text)
		screens.append(text)

#endregion
#region Roads

## A road that starts and ends along the floor, wider there. With a wish for
## walls it gets a low rim on both sides, and a solid one goes down to the floor.
func _pave(called: String, frames: Array[Transform3D], width: float, color: Color, has_rims: bool, is_solid: bool, is_sticky: bool, rim_height := 0.55) -> void:
	var stunt := Stunt.new()
	stunt.name = called
	stunt.frames = frames
	stunt.width = width
	stunts.append(stunt)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var total := 0.0
	var gone := PackedFloat32Array([0.0])
	for i in range(1, frames.size()):
		total += frames[i].origin.distance_to(frames[i - 1].origin)
		gone.append(total)
	var rings := []
	for i in frames.size():
		var to_end := minf(gone[i], total - gone[i])
		var half := width / 2.0 + (FLARE * pow(clampf(1.0 - to_end / LEAD, 0.0, 1.0), 2.0) if has_rims else 0.0)
		var rim := rim_height * smoothstep(0.0, 4.0, to_end) if has_rims else 0.0
		var ring: Array[Vector3] = []
		for spot: Vector2 in [Vector2(-half - RIM_WIDTH, -THICKNESS), Vector2(-half - RIM_WIDTH, rim), Vector2(-half, rim), Vector2(-half, 0.0),
				Vector2(half, 0.0), Vector2(half, rim), Vector2(half + RIM_WIDTH, rim), Vector2(half + RIM_WIDTH, -THICKNESS)]:
			var point := frames[i] * Vector3(spot.x, spot.y, 0.0)
			if is_solid and spot.y < 0.0:
				point.y = -0.3
			ring.append(point)
		rings.append(ring)
	var under := color.darkened(0.45)
	var colors: Array[Color] = [color, CREAM, CREAM, color, CREAM, CREAM, color, under]
	for i in rings.size() - 1:
		var here: Array[Vector3] = rings[i]
		var next: Array[Vector3] = rings[i + 1]
		var is_pale := floori(gone[i] / PLATE) % 2 == 0
		for k in 8:
			var last := (k + 1) % 8
			var corners: Array[Vector3] = [here[k], next[k], next[last], here[last]]
			var normal := (corners[2] - corners[0]).cross(corners[1] - corners[3])
			if normal.length() < 0.0001:
				continue
			normal = normal.normalized()
			var away: Vector3 = [-frames[i].basis.x, frames[i].basis.y, frames[i].basis.x, frames[i].basis.y, -frames[i].basis.x, frames[i].basis.y, frames[i].basis.x, -frames[i].basis.y][k]
			if normal.dot(away) < 0.0:
				normal = -normal
			var normals: Array[Vector3] = [normal, normal, normal, normal]
			if k == 3:
				normals = [frames[i].basis.y, frames[i + 1].basis.y, frames[i + 1].basis.y, frames[i].basis.y]
			var paint := colors[k]
			if k == 3 and is_pale:
				paint = color.lerp(CREAM, 0.28)
			_add_face(tool, corners, normals, paint, faces)
	# Both ends.
	for i: int in [0, rings.size() - 1]:
		var way := frames[i].basis.z * (1.0 if i == 0 else -1.0)
		var ring: Array[Vector3] = rings[i]
		var normals: Array[Vector3] = [way, way, way, way]
		for part: Array in [[0, 1, 2, 3], [0, 3, 4, 7], [7, 4, 5, 6]]:
			var corners: Array[Vector3] = []
			corners.assign(part.map(func(k: int) -> Vector3: return ring[k]))
			_add_face(tool, corners, normals, color, faces)
	_show(tool.commit(), _painted(), called.replace(" ", ""))
	_add_solid(called.replace(" ", "") + "Road", faces, is_sticky)


func _painted() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.6
	return paint


func _add_face(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3], color: Color, faces: PackedVector3Array) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	if (corners[2] - corners[0]).cross(corners[1] - corners[3]).dot(normals[0]) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		tool.set_normal(normals[i])
		tool.set_color(color)
		tool.add_vertex(corners[i])
		faces.append(corners[i])


func _add_solid(called: String, faces: PackedVector3Array, is_sticky: bool) -> void:
	var body := StaticBody3D.new()
	body.name = called
	if is_sticky:
		body.add_to_group(TrackRoad.STICKY)
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.backface_collision = true
	shape.shape.set_faces(faces)
	body.add_child(shape)
	add_child(body, true)


## From places and which way is up at each. The road runs along them.
func _frames(places: Array) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for i in places.size():
		var ahead: Vector3 = places[mini(i + 1, places.size() - 1)][0] - places[maxi(i - 1, 0)][0]
		var right := ahead.cross(places[i][1]).normalized()
		found.append(Transform3D(Basis(right, right.cross(ahead).normalized(), -ahead.normalized()), places[i][0]))
	return found


func _straight(from: Vector3, to: Vector3) -> Array:
	var found := []
	var count := ceili(from.distance_to(to) / 1.0)
	for i in count:
		found.append([from.lerp(to, i / float(count)), Vector3.UP])
	return found


## Goes round, and comes down beside where it went up.
func _loop(at: Vector3, ahead: Vector3, radius: float, aside: Vector3) -> Array:
	var found := []
	var count := 48
	for i in count:
		var turn := TAU * i / count
		var place := at + ahead * radius * sin(turn) + Vector3.UP * radius * (1.0 - cos(turn)) + aside * smoothstep(0.0, 1.0, i / float(count))
		found.append([place, Vector3.UP * cos(turn) - ahead * sin(turn)])
	return found


func _build_loops() -> void:
	var y := Vector3.UP * 0.03
	var ahead := Vector3.FORWARD
	var at := Vector3(-43, 0, 42) + y
	var aside := Vector3.RIGHT * 7.0
	var places := _straight(at - ahead * LEAD, at) + _loop(at, ahead, 8.0, aside) + _straight(at + aside, at + aside + ahead * LEAD)
	places.append([at + aside + ahead * LEAD, Vector3.UP])
	_pave("Big loop", _frames(places), 5.0, RED, true, false, true)
	at = Vector3(-20, 0, -44) + y
	aside = Vector3.LEFT * 6.2
	places = _straight(at - ahead * LEAD, at) + _loop(at, ahead, 5.5, aside) + _straight(at + aside, at + aside + ahead * 3.0)
	at += aside + ahead * 3.0
	places += _loop(at, ahead, 5.5, aside) + _straight(at + aside, at + aside + ahead * LEAD)
	places.append([at + aside + ahead * LEAD, Vector3.UP])
	_pave("Double loop", _frames(places), 4.6, GREEN, true, false, true)
	# Once round a line above the road. Whoever comes in along it needs no
	# steering at all. It climbs a bit first, or its low edge would go through the
	# ground as it starts to roll over.
	at = Vector3(-41, 0, 14) + y
	var length := 52.0
	var radius := 4.2
	var way := (ahead * length + Vector3.LEFT * TAU * radius).normalized()
	var climb := LEAD + 3.0
	places = _ease(at - way * climb, way, climb, 0.0, CORKSCREW_LIFT)
	at.y += CORKSCREW_LIFT
	for i in 60:
		var turn := TAU * i / 60.0
		places.append([at + ahead * length * i / 60.0 + Vector3.LEFT * radius * sin(turn) + Vector3.UP * radius * (1.0 - cos(turn)), Vector3.UP * cos(turn) - Vector3.LEFT * sin(turn)])
	at += ahead * length
	at.y -= CORKSCREW_LIFT
	places += _ease(at, way, climb, CORKSCREW_LIFT, 0.0)
	places.append([at + way * climb, Vector3.UP])
	_pave("Corkscrew", _frames(places), 4.6, BLUE, true, false, true)


## Gently from one height to another.
func _ease(from: Vector3, way: Vector3, length: float, low: float, high: float) -> Array:
	var found := []
	for i in roundi(length):
		var share := i / float(roundi(length))
		found.append([from + way * length * share + Vector3.UP * lerpf(low, high, smoothstep(0.0, 1.0, share)), Vector3.UP])
	return found


## Up and round to the top, then straight down and off the end.
func _build_tower() -> void:
	var middle := Vector3(11, 0, -64)
	var radius := 11.0
	var height := 12.5
	var start := middle + Vector3(radius, 0.03, 0)
	var places := _straight(start + Vector3.BACK * 14.0, start)
	var count := 100
	for i in count:
		var part := i / float(count)
		var turn := part * TAU * 1.5
		var out := Vector3(cos(turn), 0.0, -sin(turn))
		var rise := lerpf(part, smoothstep(0.0, 1.0, part), 0.45)
		var lean := 0.95 * smoothstep(0.0, 0.13, part) * smoothstep(1.0, 0.88, part)
		# Leans over its inner edge, which would go into the ground otherwise.
		var lift := (TOWER_ROAD / 2.0 + RIM_WIDTH) * sin(atan(lean))
		places.append([middle + out * radius + Vector3.UP * (0.03 + height * rise + lift), (Vector3.UP - out * lean).normalized()])
	var at := middle + Vector3(-radius, height + 0.03, 0)
	var tilt := 0.0
	# How far, and how much it turns up or down on the way.
	for piece: Array in [[17.0, -35.0], [6.0, 0.0], [15.0, 58.0], [1.0, 0.0]]:
		var steps := roundi(piece[0])
		for i in steps:
			var turned := deg_to_rad(piece[1]) / steps
			places.append([at, Vector3(0, cos(tilt), -sin(tilt))])
			at += Vector3(0, sin(tilt + turned / 2.0), cos(tilt + turned / 2.0)) * piece[0] / steps
			tilt += turned
	places.append([at, Vector3(0, cos(tilt), -sin(tilt))])
	_pave("The Drop", _frames(places), TOWER_ROAD, YELLOW, true, false, true, 0.9)
	# A mast up the middle with an arm under the road at every eighth of a turn.
	_add_bar(Vector3(2.0, height, 2.0), middle + Vector3.UP * height / 2.0, _steel)
	_add_box("Mast", Vector3(2.0, height, 2.0), middle + Vector3.UP * height / 2.0, null)
	var frames: Array[Transform3D] = stunts[-1].frames
	for i in range(14, 14 + count, 8):
		# To the inner edge, which is the lowest where the road leans.
		var inner := signf((frames[i].affine_inverse() * middle).x)
		var under := frames[i] * Vector3(inner * (stunts[-1].width / 2.0 + RIM_WIDTH / 2.0), -THICKNESS - 0.15, 0)
		if under.y < 0.6:
			continue
		var way := (under - middle).slide(Vector3.UP)
		var arm := MeshInstance3D.new()
		arm.mesh = BoxMesh.new()
		arm.mesh.size = Vector3(0.4, 0.4, way.length() + 0.4)
		arm.mesh.material = _steel
		arm.transform = Transform3D(Basis.looking_at(way), Vector3(middle.x, under.y, middle.z) + way / 2.0)
		add_child(arm)
	for i in range(14 + count + 5, frames.size() - 8, 8):
		var top := frames[i].origin.y - THICKNESS / frames[i].basis.y.y
		for side: float in [1.0, -1.0]:
			var post := Vector3(side * 1.9, 0, frames[i].origin.z)
			if _goes_through_road(post, top - 0.5, frames):
				continue
			_add_box("Post", Vector3(0.45, top, 0.45), post + Vector3.UP * top / 2.0, _steel)
	_add_hoop(Vector3(0, 7.0, -13.0), PI, 3.4, 1.2)


## Whether something this tall would stand in the way further down the road.
func _goes_through_road(foot: Vector3, top: float, frames: Array[Transform3D]) -> bool:
	for frame in frames:
		if frame.origin.y < top:
			var gap := frame.affine_inverse() * Vector3(foot.x, frame.origin.y, foot.z)
			if absf(gap.z) < 1.2 and absf(gap.x) < TOWER_ROAD / 2.0 + RIM_WIDTH + 0.4:
				return true
	return false


## A ramp that bends upwards.
func _ramp(from: Vector3, ahead: Vector3, length: float, steepest: float) -> Array:
	var found := []
	var radius := length / sin(steepest)
	for i in 25:
		var turn := steepest * i / 24.0
		found.append([from + ahead * radius * sin(turn) + Vector3.UP * radius * (1.0 - cos(turn)), Vector3.UP * cos(turn) - ahead * sin(turn)])
	return found


func _build_bus_jump() -> void:
	var x := 42.0
	_pave("Bus jump", _frames(_ramp(Vector3(x, 0.02, 52), Vector3.FORWARD, 24.0, deg_to_rad(24.0))), 9.0, ORANGE, false, true, false)
	_pave("Bus jump", _frames(_ramp(Vector3(x, 0.02, -26), Vector3.BACK, 24.0, deg_to_rad(24.0))), 9.0, ORANGE, false, true, false)
	# So close together that nothing gets stuck in between.
	var colors: Array[Color] = [YELLOW, RED, YELLOW, BLUE, YELLOW, GREEN, YELLOW, PURPLE, YELLOW]
	for i in colors.size():
		_add_bus(Vector3(x, 0, 25.6 - i * 3.15), colors[i])
	_add_hoop(Vector3(x, 9.2, 13.0), 0.0, 3.6, 0.0)


## Parked across the jump. Long along x.
func _add_bus(at: Vector3, color: Color) -> void:
	var body := _plain(color)
	var dark := _plain(Color(0.08, 0.1, 0.14))
	var pale := _plain(CREAM)
	_add_box("Bus", Vector3(9.6, 2.6, 3.0), at + Vector3.UP * 1.85, body)
	_add_bar(Vector3(9.66, 0.95, 2.6), at + Vector3.UP * 2.25, dark)
	_add_bar(Vector3(9.4, 0.95, 3.04), at + Vector3.UP * 2.2, dark)
	for i in 6:
		_add_bar(Vector3(0.18, 0.99, 3.08), at + Vector3(-4.0 + i * 1.6, 2.2, 0), body)
	_add_bar(Vector3(9.4, 0.14, 2.8), at + Vector3.UP * 3.2, pale)
	_add_bar(Vector3(9.7, 0.22, 3.1), at + Vector3.UP * 0.75, pale)
	# Headlights at both ends, so it does not matter which way they face.
	var lit := _plain(Color(1.0, 0.95, 0.7))
	for x: float in [-4.82, 4.82]:
		for z: float in [-1.0, 1.0]:
			_add_bar(Vector3(0.1, 0.32, 0.45), at + Vector3(x, 1.25, z), lit)
		_add_bar(Vector3(0.1, 0.3, 1.1), at + Vector3(x, 1.25, 0), dark)
	for x: float in [-3.1, 3.1]:
		for z: float in [-1.2, 1.2]:
			var wheel := MeshInstance3D.new()
			wheel.mesh = CylinderMesh.new()
			wheel.mesh.top_radius = 0.62
			wheel.mesh.bottom_radius = 0.62
			wheel.mesh.height = 0.62
			wheel.mesh.radial_segments = 16
			wheel.mesh.material = dark
			wheel.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(x, 0.62, z))
			add_child(wheel)
			_add_bar(Vector3(0.5, 0.5, 0.66), at + Vector3(x, 0.62, z), pale)


func _build_humps() -> void:
	var places := []
	for i in 131:
		var gone := i * 0.5
		places.append([Vector3(27, 0.02 + 0.9 * (1.0 - cos(TAU * gone / 13.0)), 40.0 - gone), Vector3.UP])
	_pave("Camel humps", _frames(places), 8.0, PURPLE, false, true, false)


## A flat hill in the middle with a ramp up every side.
func _build_mesa() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var ways: Array[Vector3] = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	var ups: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	var bands := 6
	for k in 4:
		var way := ways[k]
		var side := way.cross(Vector3.UP)
		var normal := (way * mesa_height + Vector3.UP * (mesa_foot - mesa_top)).normalized()
		for band in bands:
			var corners: Array[Vector3] = []
			for spot: Vector2 in [Vector2(-1, band), Vector2(1, band), Vector2(1, band + 1), Vector2(-1, band + 1)]:
				var part := spot.y / bands
				var out := lerpf(mesa_foot, mesa_top, part)
				corners.append(way * out + side * spot.x * out + Vector3.UP * (0.01 + mesa_height * part))
			_add_face(tool, corners, [normal, normal, normal, normal] as Array[Vector3], mesa_colors[band % 2], faces)
	var rings := 4
	for ring in rings:
		var out := mesa_top * (rings - ring) / rings
		var within := mesa_top * (rings - ring - 1) / rings
		for k in 4:
			var way := ways[k]
			var side := way.cross(Vector3.UP)
			var high := Vector3.UP * (0.01 + mesa_height)
			_add_face(tool, [way * out - side * out + high, way * out + side * out + high, way * within + side * within + high, way * within - side * within + high] as Array[Vector3], ups, mesa_colors[2 + ring % 2], faces)
	_show(tool.commit(), _painted(), "Mesa")
	_add_solid("MesaHill", faces, false)


## A ring on two poles, to jump through.
func _add_hoop(at: Vector3, yaw: float, radius: float, ground: float) -> void:
	hoops.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * radius), at))
	var lit := _plain(ORANGE)
	lit.emission_enabled = true
	lit.emission = ORANGE
	lit.emission_energy_multiplier = 1.1
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = radius
	ring.mesh.outer_radius = radius + 0.5
	ring.mesh.rings = 36
	ring.mesh.ring_segments = 10
	ring.mesh.material = lit
	ring.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0), at)
	add_child(ring)
	for side: float in [1.0, -1.0]:
		var foot := at + Basis(Vector3.UP, yaw) * Vector3(side * (radius + 0.45), 0, 0)
		var tall := at.y - ground + 0.3
		_add_box("Pole", Vector3(0.4, tall, 0.4), Vector3(foot.x, ground + tall / 2.0, foot.z), _steel)

#endregion
