class_name RinkShell
extends StuntShell
## Builds the roller rink: a hall with a mirror ball, ice to slide on, and
## ramps, a loop and a skate the size of a bus in the way.

const PINK := Color(1.0, 0.2, 0.62)
const CYAN := Color(0.1, 0.78, 0.95)
const VIOLET := Color(0.48, 0.26, 0.9)
const GOLD := Color(1.0, 0.75, 0.15)
const NIGHT := Color(0.09, 0.05, 0.18)
const PALE := Color(0.95, 0.93, 1.0)

const CEILING := 24.0
## From the top of the walls that karts drive up to the walls of the hall.
const HALL := 12.7
const HALL_FROM := 11.0
## The line people skate on, this far inside the top of the walls.
const LANE := 13.0
const SKATE_AT := Vector3(23, 0, 2)
const BOOTH_FRONT := 5.4
const BOOTH_HALF := 8.0

## Say who is winning, at both ends of the hall.
var boards: Array[Label3D] = []


func _init() -> void:
	super()
	bowl = Vector2(46, 70)
	bend = 24.0
	sky = CEILING
	tiers = 2
	shirts = [PINK, CYAN]
	fence_color = VIOLET
	fence_glass = 2.6
	mesa_top = 5.5
	mesa_foot = 14.0
	mesa_height = 3.0
	mesa_colors = [Color(0.24, 0.12, 0.5), Color(0.32, 0.16, 0.64), PINK, Color(0.12, 0.08, 0.25)]
	wall_paint.shader = preload("res://rink/wall.gdshader")
	deck_paint = ShaderMaterial.new()
	deck_paint.shader = preload("res://rink/carpet.gdshader")


func _ready() -> void:
	_steel = _plain(Color(0.2, 0.18, 0.28))
	_build_ground()
	_build_bowl()
	_build_seats()
	_build_hall()
	_build_mesa()
	_build_roads()
	_build_skate()
	_build_booths()
	for at in RollerRink.SPRINGS_AT:
		_hang_hoop(at + Vector3.UP * 9.5, 3.3)


#region The lane

## How long one time round is, this far inside the top of the walls.
func lane_length(inside := LANE) -> float:
	var core := bowl - Vector2.ONE * bend
	return 4.0 * (core.x + core.y) + TAU * (bend - inside)


## Somewhere along it. Everybody goes round to the left, as in any rink.
func lane_place(along: float, inside := LANE) -> Transform3D:
	var core := bowl - Vector2.ONE * bend
	var radius := bend - inside
	along = fposmod(along, lane_length(inside))
	for leg in 4:
		var out := Vector2.RIGHT.rotated(-leg * PI / 2.0)
		var way := out.rotated(-PI / 2.0)
		var from: Vector2 = core * [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)][leg]
		var straight := 2.0 * (core.x if leg % 2 else core.y)
		var at := from + out * radius + way * along
		if along > straight:
			var turn := (along - straight) / radius
			if turn > PI / 2.0:
				along -= straight + radius * PI / 2.0
				continue
			at = from + way * straight + (out * radius).rotated(-turn)
			way = way.rotated(-turn)
		return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(at.x, 0.0, at.y))
	return Transform3D.IDENTITY


## Where along it someone is.
func along_lane(place: Vector3) -> float:
	var best := 0.0
	var nearest := INF
	var length := lane_length()
	for i in 48:
		var gap := lane_place(length * i / 48.0).origin.distance_squared_to(Vector3(place.x, 0.0, place.z))
		if gap < nearest:
			nearest = gap
			best = length * i / 48.0
	return best

#endregion
#region The hall

func _build_ground() -> void:
	_add_box("Floor", Vector3(bowl.x * 2.0 + 60.0, 2.0, bowl.y * 2.0 + 60.0), Vector3(0, -1, 0), null)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://rink/ice.gdshader")
	paint.set_shader_parameter("noise", preload("res://levels/noise.png"))
	paint.set_shader_parameter("bowl", bowl)
	paint.set_shader_parameter("bend", bend)
	var ice := PlaneMesh.new()
	ice.size = bowl * 2.0
	_show(ice, paint, "Ice", false)


func _build_hall() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://rink/hall.gdshader")
	_go_round(_rim(), [[HALL, HALL_FROM, -1.0, 0.0], [HALL, CEILING, -1.0, 0.0]], "Hall", paint, PackedVector3Array())
	var size := (bowl + Vector2.ONE * (HALL + 0.4)) * 2.0
	_add_bar(Vector3(size.x, 0.6, size.y), Vector3(0, CEILING + 0.3, 0), _plain(Color(0.05, 0.03, 0.1)))
	# Beams with colored lamps under them.
	var colors: Array[Color] = [PINK, CYAN, GOLD, VIOLET]
	for i in 5:
		var z := (i - 2) * 26.0
		var wide := (bowl.x + HALL) * 2.0 if absf(z) < 40.0 else (bowl.x + HALL) * 2.0 - 13.0
		for low: float in [CEILING - 0.5, CEILING - 1.8]:
			for side: float in [-0.5, 0.5]:
				_add_bar(Vector3(wide, 0.16, 0.16), Vector3(0, low, z + side), _steel)
		for k in 25:
			var x := (k - 12) * (wide - 2.0) / 24.0
			_add_bar(Vector3(0.12, 1.46, 1.16), Vector3(x, CEILING - 1.15, z), _steel)
		for k in 6:
			_add_lamp(Vector3((k - 2.5) * 17.0, CEILING - 1.88, z), colors[(k + i) % 4])
	for part: Array in [[Vector3(0, 19.5, -1), "", PINK, 0.0], [Vector3(0, 19.5, 1), "", CYAN, PI], [Vector3(-1, 17.4, -0.42), "SLIDE", CYAN, PI / 2.0], [Vector3(-1, 17.4, 0.42), "SMASH", GOLD, PI / 2.0],
			[Vector3(1, 17.4, 0.42), "SPIN", PINK, -PI / 2.0], [Vector3(1, 17.4, -0.42), "SPLAT", VIOLET.lightened(0.3), -PI / 2.0]]:
		var way: Vector3 = part[0]
		var at := Vector3(way.x * (bowl.x + HALL - 0.12), way.y, way.z * (bowl.y + (HALL - 0.12 if way.x == 0.0 else 0.0)))
		if way.x == 0.0:
			_add_board(at, part[3])
		else:
			_add_neon(part[1], at, part[3], part[2])


func _add_lamp(at: Vector3, color: Color) -> void:
	var can := CylinderMesh.new()
	can.top_radius = 0.3
	can.bottom_radius = 0.5
	can.height = 0.9
	can.radial_segments = 14
	can.rings = 0
	var shown := MeshInstance3D.new()
	shown.mesh = can
	shown.material_override = _steel
	shown.position = at + Vector3.DOWN * 0.45
	add_child(shown)
	var glass := CylinderMesh.new()
	glass.top_radius = 0.44
	glass.bottom_radius = 0.44
	glass.height = 0.06
	glass.radial_segments = 14
	glass.rings = 0
	var lit := MeshInstance3D.new()
	lit.mesh = glass
	lit.material_override = _glow(color, 2.2)
	lit.position = at + Vector3.DOWN * 0.92
	add_child(lit)


func _glow(color: Color, strength := 1.3) -> StandardMaterial3D:
	var paint := _plain(color)
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = strength
	return paint


func _add_neon(text: String, at: Vector3, yaw: float, color: Color) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.font = LILITA
	sign.font_size = 160
	sign.pixel_size = 0.03
	sign.modulate = color.lightened(0.12)
	sign.outline_size = 22
	sign.outline_modulate = Color(color.darkened(0.75), 1.0)
	sign.position = at
	sign.rotation.y = yaw
	add_child(sign)


## Says who is winning.
func _add_board(at: Vector3, yaw: float) -> void:
	var board := Node3D.new()
	board.position = at
	board.rotation.y = yaw
	add_child(board)
	for part: Array in [[Vector3(24.0, 7.6, 0.4), 0.18, _glow(PINK, 0.9)], [Vector3(23.4, 7.0, 0.4), 0.24, _plain(Color(0.03, 0.02, 0.06))]]:
		var box := MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		box.mesh.size = part[0]
		box.material_override = part[2]
		box.position.z = part[1]
		board.add_child(box)
	var text := Label3D.new()
	text.font = LILITA
	text.font_size = 110
	text.pixel_size = 0.02
	text.outline_size = 0
	text.modulate = Color(1.0, 0.85, 0.35)
	text.line_spacing = -14.0
	text.position.z = 0.48
	text.text = "ROLLER RINK"
	board.add_child(text)
	boards.append(text)


## Three counters and a disc jockey, dug into the stands.
func _build_booths() -> void:
	_add_booth(Vector3.FORWARD, "SNACK BAR", GOLD, 0)
	_add_booth(Vector3.BACK, "DJ WHIPLASH", PINK, 1)
	_add_booth(Vector3.LEFT, "SKATE RENTAL", CYAN, 2)
	_add_booth(Vector3.RIGHT, "LOST TEETH", VIOLET, 3)


func _is_covered(place: Vector2, _is_top_row: bool) -> bool:
	return absf(place.x) < BOOTH_HALF + 0.8 and absf(place.y) > bowl.y or absf(place.y) < BOOTH_HALF + 0.8 and absf(place.x) > bowl.x


func _add_booth(way: Vector3, called: String, color: Color, goods: int) -> void:
	var far := bowl.y if way.x == 0.0 else bowl.x
	var low := deck_height()
	var booth := Node3D.new()
	booth.name = "Booth%d" % goods
	booth.transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), way * far + Vector3.UP * low)
	add_child(booth)
	var dark := _plain(NIGHT.lightened(0.08))
	var bright := _plain(color.darkened(0.25))
	var pale := _plain(PALE)
	var wide := BOOTH_HALF * 2.0
	# Out is -z here.
	var part := func(size: Vector3, at: Vector3, paint: Material) -> void:
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		bar.mesh.size = size
		bar.material_override = paint
		bar.position = at
		booth.add_child(bar)
	part.call(Vector3(wide, 4.62, 4.6), Vector3(0, 2.31, -10.2), dark)
	part.call(Vector3(wide, 1.25, 0.9), Vector3(0, 0.625, -BOOTH_FRONT - 0.45), bright)
	part.call(Vector3(wide + 0.3, 0.12, 1.2), Vector3(0, 1.31, -BOOTH_FRONT - 0.4), pale)
	part.call(Vector3(wide + 0.3, 0.4, 2.9), Vector3(0, 4.5, -BOOTH_FRONT - 1.35), bright)
	for side: float in [-1.0, 1.0]:
		part.call(Vector3(0.3, 4.36, 2.4), Vector3(side * (BOOTH_HALF - 0.2), 2.17, -BOOTH_FRONT - 1.35), dark)
	part.call(Vector3(wide - 1.0, 0.1, 0.08), Vector3(0, 4.33, -BOOTH_FRONT + 0.14), _glow(color, 1.8))
	var sign := Label3D.new()
	sign.text = called
	sign.font = LILITA
	sign.font_size = 120
	sign.pixel_size = 0.0125
	sign.modulate = color.lightened(0.35)
	sign.outline_size = 0
	sign.position = Vector3(0, 5.5, -BOOTH_FRONT - 0.36)
	booth.add_child(sign)
	part.call(Vector3(9.0, 1.6, 0.3), Vector3(0, 5.5, -BOOTH_FRONT - 0.55), _plain(Color(0.04, 0.03, 0.08)))
	match goods:
		0:
			for i in 9:
				var x := (i - 4) * 1.6
				if i % 3 == 1:
					part.call(Vector3(0.5, 0.7, 0.4), Vector3(x, 1.72, -BOOTH_FRONT - 0.4), _plain(Color(0.9, 0.15, 0.15)))
					part.call(Vector3(0.44, 0.22, 0.34), Vector3(x, 2.16, -BOOTH_FRONT - 0.4), _plain(Color(1.0, 0.9, 0.55)))
				else:
					part.call(Vector3(0.26, 0.5, 0.26), Vector3(x, 1.62, -BOOTH_FRONT - 0.4), pale if i % 2 else _plain(CYAN))
					part.call(Vector3(0.05, 0.32, 0.05), Vector3(x + 0.04, 1.98, -BOOTH_FRONT - 0.4), _plain(PINK))
			for i in 4:
				part.call(Vector3(2.6, 1.5, 0.08), Vector3((i - 1.5) * 3.2, 2.9, -7.87), _glow([GOLD, PINK, CYAN, GOLD][i], 0.5))
		1:
			for side: float in [-1.0, 1.0]:
				part.call(Vector3(1.7, 0.16, 0.9), Vector3(side * 1.3, 1.45, -BOOTH_FRONT - 0.4), _plain(Color(0.08, 0.08, 0.1)))
				var record := MeshInstance3D.new()
				record.mesh = CylinderMesh.new()
				record.mesh.top_radius = 0.38
				record.mesh.bottom_radius = 0.38
				record.mesh.height = 0.04
				record.material_override = _plain(CYAN if side < 0.0 else PINK)
				record.position = Vector3(side * 1.3, 1.55, -BOOTH_FRONT - 0.4)
				booth.add_child(record)
				for k in 2:
					part.call(Vector3(1.9, 1.4, 1.2), Vector3(side * 5.6, 0.7 + 1.4 * k + 1.37, -BOOTH_FRONT - 0.8), _plain(Color(0.1, 0.09, 0.13)))
					var cone := MeshInstance3D.new()
					cone.mesh = CylinderMesh.new()
					cone.mesh.top_radius = 0.52
					cone.mesh.bottom_radius = 0.52
					cone.mesh.height = 0.1
					cone.material_override = _plain(Color(0.3, 0.29, 0.36))
					cone.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 5.6, 0.7 + 1.4 * k + 1.37, -BOOTH_FRONT - 0.18))
					booth.add_child(cone)
			for i in 12:
				var tall := 0.5 + 1.5 * absf(sin(i * 2.3))
				part.call(Vector3(0.45, tall, 0.08), Vector3((i - 5.5) * 0.62, 1.5 + tall / 2.0, -7.87), _glow([CYAN, PINK, GOLD][i % 3], 1.0))
		2:
			for shelf in 2:
				part.call(Vector3(14.0, 0.1, 0.8), Vector3(0, 2.0 + 1.1 * shelf, -7.5), pale)
				for i in 11:
					var x := (i - 5) * 1.25
					var shoe := _plain([PALE, PINK, CYAN, GOLD][(i + shelf) % 4])
					part.call(Vector3(0.26, 0.24, 0.62), Vector3(x, 2.27 + 1.1 * shelf, -7.4), shoe)
					part.call(Vector3(0.26, 0.4, 0.28), Vector3(x, 2.5 + 1.1 * shelf, -7.57), shoe)
					part.call(Vector3(0.3, 0.1, 0.5), Vector3(x, 2.1 + 1.1 * shelf, -7.4), dark)
		3:
			for i in 9:
				var x := (i - 4) * 1.6
				part.call(Vector3(0.9, 0.7, 0.55), Vector3(x, 1.72, -BOOTH_FRONT - 0.4), _plain([VIOLET, CYAN, GOLD][i % 3].darkened(0.3)))
				for k in 4:
					part.call(Vector3(0.12, 0.16, 0.1), Vector3(x - 0.27 + k * 0.18, 2.12, -BOOTH_FRONT - 0.3 - 0.12 * (k % 2)), pale)
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(wide + 0.3, 4.7, 7.0)
	shape.position = Vector3(0, 2.35, -BOOTH_FRONT - 3.5)
	solid.add_child(shape)
	booth.add_child(solid)

#endregion
#region Things to jump off

func _build_roads() -> void:
	var y := Vector3.UP * 0.03
	var at := Vector3(-25.0, 0, 8) + y
	var ahead := Vector3.FORWARD
	var aside := Vector3.RIGHT * 6.0
	var places := _straight(at - ahead * LEAD, at) + _loop(at, ahead, 6.0, aside) + _straight(at + aside, at + aside + ahead * LEAD)
	places.append([at + aside + ahead * LEAD, Vector3.UP])
	_pave("Neon loop", _frames(places), 4.8, PINK, true, false, true)
	_light_edges(stunts[-1])
	_pave("Skate jump", _frames(_ramp(Vector3(SKATE_AT.x, 0.02, 28), Vector3.FORWARD, 16.0, deg_to_rad(25.0))), 8.0, CYAN, false, true, false)
	_pave("Skate jump", _frames(_ramp(Vector3(SKATE_AT.x, 0.02, -24), Vector3.BACK, 16.0, deg_to_rad(25.0))), 8.0, CYAN, false, true, false)
	_add_hoop(SKATE_AT + Vector3(0, 7.9, 0), 0.0, 3.4, 0.0)
	# Two curves back to back: up one side, down the other.
	places = []
	var up := _ramp(Vector3(12, 0.02, -36), Vector3.LEFT, 12.0, deg_to_rad(27.0))
	places.append_array(up.slice(0, up.size() - 1))
	places.append([up[-1][0], Vector3.UP])
	for i in range(up.size() - 2, -1, -1):
		var place: Vector3 = up[i][0]
		places.append([Vector3(-place.x, place.y, place.z), Vector3.UP])
	_pave("Spine", _frames(places), 10.0, VIOLET, false, true, false)
	places = []
	for i in 61:
		var gone := i * 0.5
		places.append([Vector3(-15.0 + gone, 0.02 + 0.8 * (1.0 - cos(TAU * gone / 10.0)), 36.0), Vector3.UP])
	_pave("Waves", _frames(places), 9.0, GOLD, false, true, false)


## Bright tubes along both rims of a road.
func _light_edges(stunt: Stunt) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in range(6, stunt.frames.size() - 7):
			var here := stunt.frames[i]
			var next := stunt.frames[i + 1]
			var x := side * (stunt.width / 2.0 + RIM_WIDTH / 2.0)
			for k in 6:
				var one := TAU * k / 6.0
				var two := TAU * (k + 1) / 6.0
				var corners := []
				for spot: Array in [[here, one], [next, one], [next, two], [here, two]]:
					var out := Vector3(cos(spot[1]), sin(spot[1]), 0.0)
					corners.append([spot[0] * (Vector3(x, 0.57, 0) + out * 0.13), spot[0].basis * out, Vector2.ZERO])
				_add_quad(tool, corners, PackedVector3Array())
	_show(tool.commit(), _glow(CYAN, 1.6), "Tubes", false)


## Lies flat above a spring, on three wires.
func _hang_hoop(at: Vector3, radius: float) -> void:
	hoops.append(Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * radius), at))
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = radius
	ring.mesh.outer_radius = radius + 0.45
	ring.mesh.rings = 36
	ring.mesh.ring_segments = 10
	ring.material_override = _glow(GOLD, 1.2)
	ring.position = at
	add_child(ring)
	for i in 3:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.0) * (radius + 0.22)
		var tall := CEILING - at.y
		_add_bar(Vector3(0.07, tall, 0.07), at + out + Vector3.UP * tall / 2.0, _steel)


## A roller skate about as long as a bus, to fly over.
func _build_skate() -> void:
	var skate := Node3D.new()
	skate.name = "Skate"
	skate.position = SKATE_AT
	add_child(skate)
	var points := PackedVector3Array()
	var part := func(mesh: Mesh, paint: Material, place: Transform3D) -> void:
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		shown.material_override = paint
		shown.transform = place
		skate.add_child(shown)
	var box := func(size: Vector3, at: Vector3, paint: Material) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		part.call(mesh, paint, Transform3D(Basis.IDENTITY, at))
	var tube := func(radius: float, tall: float, place: Transform3D, paint: Material) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = tall
		mesh.radial_segments = 24
		mesh.rings = 0
		part.call(mesh, paint, place)
	var lying := Basis(Vector3.BACK, PI / 2.0)
	for z: float in [-3.1, 3.1]:
		box.call(Vector3(1.4, 0.5, 1.6), Vector3(0, 1.35, z), _steel)
		tube.call(0.14, 3.3, Transform3D(lying, Vector3(0, 0.85, z)), _steel)
		for x: float in [-1.15, 1.15]:
			tube.call(0.85, 0.8, Transform3D(lying, Vector3(x, 0.85, z)), _plain(PINK))
			tube.call(0.45, 0.86, Transform3D(lying, Vector3(x, 0.85, z)), _plain(PALE))
	# The stopper under the toes.
	tube.call(0.42, 0.7, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 1.15, -4.9)), _plain(PINK))
	# Outlines from the heel to the toes: where, half as wide, and how high.
	var slices := [[4.75, 0.5, 0.9], [4.65, 1.0, 1.7], [4.3, 1.28, 2.1], [2.6, 1.4, 2.15], [1.6, 1.42, 2.0], [0.4, 1.46, 1.65], [-1.0, 1.52, 1.35], [-2.6, 1.55, 1.15], [-4.0, 1.42, 0.95], [-4.9, 1.05, 0.72], [-5.3, 0.6, 0.45], [-5.42, 0.2, 0.2]]
	for layer: Array in [[1.55, 0.36, _plain(Color(0.16, 0.12, 0.3)), 0.12, true], [1.9, 0.0, _plain(PALE), 0.0, false]]:
		part.call(_shoe(slices, layer[0], layer[1], layer[3], layer[4], points), layer[2], Transform3D.IDENTITY)
	# Where the foot would go.
	var collar := Transform3D(Basis.from_scale(Vector3(0.62, 0.7, 0.86)), Vector3(0, 3.98, 3.4))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.95
	rim.outer_radius = 1.45
	rim.rings = 28
	rim.ring_segments = 10
	part.call(rim, _plain(PINK), collar)
	tube.call(1.2, 0.1, Transform3D(collar.basis, collar.origin + Vector3.UP * 0.04), _plain(Color(0.06, 0.04, 0.1)))
	# Laces.
	for i in 5:
		var z := 1.45 - i * 0.72
		var high := 1.9
		for k in slices.size() - 1:
			if slices[k + 1][0] <= z and slices[k][0] >= z:
				high += lerpf(slices[k][2], slices[k + 1][2], (slices[k][0] - z) / (slices[k][0] - slices[k + 1][0]))
		box.call(Vector3(1.25, 0.16, 0.2), Vector3(0, high - 0.02, z), _plain(CYAN))
	var body := StaticBody3D.new()
	body.name = "Solid"
	for hull: PackedVector3Array in [points, PackedVector3Array([Vector3(-1.5, 0, -4), Vector3(1.5, 0, -4), Vector3(-1.5, 0, 4), Vector3(1.5, 0, 4), Vector3(-1.5, 2, -4), Vector3(1.5, 2, -4), Vector3(-1.5, 2, 4), Vector3(1.5, 2, 4)])]:
		var shape := CollisionShape3D.new()
		shape.shape = ConvexPolygonShape3D.new()
		shape.shape.points = hull
		body.add_child(shape)
	skate.add_child(body)


## Either the sole, flat, or the rest, round on top.
func _shoe(slices: Array, low: float, thick: float, more: float, is_flat: bool, points: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	var rings := []
	for slice: Array in slices:
		var ring := []
		var z: float = slice[0] + (more * signf(slice[0]) if absf(slice[0]) > 4.0 else 0.0)
		if is_flat:
			var x: float = slice[1] + more
			ring = [Vector3(x, low, z), Vector3(x, low + thick, z), Vector3(-x, low + thick, z), Vector3(-x, low, z)]
		else:
			for i in steps + 1:
				var angle := PI * i / steps
				# Between a half circle and a box.
				var at := Vector2(signf(cos(angle)) * pow(absf(cos(angle)), 0.6), pow(sin(angle), 0.6))
				ring.append(Vector3(at.x * slice[1], low + at.y * slice[2], z))
		rings.append(ring)
		points.append_array(ring)
	tool.set_smooth_group(-1 if is_flat else 0)
	var count: int = rings[0].size()
	for r in rings.size() - 1:
		for i in count:
			var j := (i + 1) % count
			for corner: Vector3 in [rings[r][i], rings[r][j], rings[r + 1][j], rings[r][i], rings[r + 1][j], rings[r + 1][i]]:
				tool.add_vertex(corner)
	tool.set_smooth_group(-1)
	for end: int in [0, rings.size() - 1]:
		for i in range(1, count - 1):
			var corners := [rings[end][0], rings[end][i + 1], rings[end][i]]
			if end > 0:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	return tool.commit()

#endregion
