class_name MoonShell
extends BayShell
## Everything standing around on the moon: the base with its domes, landers, a
## rocket, dishes, solar panels, lamps and loose rocks. Nothing in here moves.

const SUIT := Color(0.9, 0.91, 0.94)
const PANEL := Color(0.66, 0.7, 0.78)
const STEEL := Color(0.4, 0.43, 0.5)
const DIM := Color(0.2, 0.21, 0.25)
const ORANGE := Color(0.98, 0.5, 0.12)
const FOIL := Color(0.95, 0.68, 0.2)
const SOLAR := Color(0.09, 0.17, 0.42)
const RED := Color(0.86, 0.17, 0.13)
const LIT := Color(2.0, 1.55, 0.7)
const COLD := Color(1.3, 1.6, 2.0)
const BOULDERS := 170
const LAMPS_EVERY := 33.0
const LAMP_SIDE := 11.9
## Further out, where nobody races.
const FAR_BOULDERS := 170
const FAR_ROOM := 210.0

## Middle and size of each dome.
const DOMES: Array[Vector3] = [Vector3(20, 13, 209), Vector3(-3, 7.5, 205), Vector3(41, 6.5, 203)]

var _glows := {}


func _ready() -> void:
	_luck.seed = SEED
	_solid.name = "Solid"
	_solid.physics_material_override = PhysicsMaterial.new()
	_solid.physics_material_override.friction = 0.2
	add_child(_solid)
	_build_base()
	_build_pad(Vector2(-45, 208), 13.0)
	_build_lander(Vector2(-45, 208), 1.5, 0.3)
	_build_lander(Vector2(-20, 128), 0.8)
	_build_flag(Vector2(-12, 131))
	_build_dish(Vector2(-88, 199), 6.0, 40.0)
	_build_dish(Vector2(-106, 192), 4.0, 75.0)
	_build_panels()
	_build_buggy(Vector2(112, 190), 35.0)
	_build_buggy(Vector2(-25, 187), -70.0)
	_build_buggy(Vector2(4, 128), 200.0)
	_build_rocket(Vector2(72, -38))
	_build_far_things()
	_build_lamps()
	_taken.append(Vector3(70, 13, 20))
	_grow()


func _process(_delta: float) -> void:
	pass


func _glow(color: Color) -> StandardMaterial3D:
	if color not in _glows:
		_glows[color] = StandardMaterial3D.new()
		_glows[color].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glows[color].albedo_color = color
	return _glows[color]


## Merged, with its front at +z.
func _put(called: String, parts: Array, place: Transform3D, paint: Material = BayShapes.paint()) -> void:
	var made := _show(BayShapes.together(parts), place, paint)
	made.name = called


func _standing(at: Vector2, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), ground.on(at.x, at.y))


#region Base

func _build_base() -> void:
	for i in DOMES.size():
		var size := DOMES[i].y
		# The road is on the -z side.
		var place := _standing(Vector2(DOMES[i].x, DOMES[i].z), 180.0)
		var parts: Array = [
			[BayShapes.ball(size, 40), Transform3D.IDENTITY, SUIT],
			[BayShapes.tube(size + 0.35, size + 0.6, 2.4, 40), BayShapes.at(0, -0.2, 0), PANEL],
			[BayShapes.tube(size * 0.2, size * 0.24, 0.7, 16), BayShapes.at(0, size + 0.05, 0), STEEL],
			# The way in.
			[BayShapes.box(Vector3(4.0, 4.4, 5.0)), BayShapes.at(0, 1.4, size + 0.2), PANEL],
			[BayShapes.box(Vector3(4.5, 0.5, 5.4)), BayShapes.at(0, 3.75, size + 0.2), ORANGE],
			[BayShapes.box(Vector3(2.7, 2.9, 0.2)), BayShapes.at(0, 1.3, size + 2.75), DIM],
			[BayShapes.box(Vector3(0.12, 2.9, 0.1)), BayShapes.at(0, 1.3, size + 2.86), STEEL],
			BayShapes.stick(Vector3(0, size, 0), Vector3(0, size + 3.4, 0), 0.09, STEEL),
		]
		# Hoops over the top, which follow its curve.
		for k in 4:
			var turn := k * 45.0 + 22.5
			for part in 12:
				var from := deg_to_rad(part * 15.0)
				var to := deg_to_rad((part + 1) * 15.0)
				var way := Vector3(cos(deg_to_rad(turn)), 0, sin(deg_to_rad(turn)))
				parts.append(BayShapes.stick((way * cos(from) + Vector3.UP * sin(from)) * size, (way * cos(to) + Vector3.UP * sin(to)) * size, 0.13, PANEL))
		_put("Dome%d" % i, parts, place)
		var lights: Array = [[BayShapes.ball(0.28, 8), BayShapes.at(0, size + 3.5, 0), Color.WHITE]]
		for k in 16:
			if k == 4:
				continue
			var way := Vector3(cos(k * TAU / 16.0), 0.0, sin(k * TAU / 16.0))
			var high := deg_to_rad(24.0)
			var out := way * cos(high) + Vector3.UP * sin(high)
			lights.append([BayShapes.ball(1.0, 14), Transform3D(Basis.looking_at(out) * Basis.from_scale(Vector3(size * 0.1, size * 0.07, 0.16)), out * size), Color.WHITE])
		_put("Windows%d" % i, lights, place, _glow(LIT))
		var round_ := SphereShape3D.new()
		round_.radius = size
		_hold(round_, place)
		_block(Vector3(4.0, 5.0, 5.0), place.translated_local(Vector3(0, 1.4, size + 0.2)))
		_taken.append(Vector3(DOMES[i].x, size + 4.0, DOMES[i].z))
	var big := ground.on(DOMES[0].x, DOMES[0].z, 1.3)
	for i in [1, 2]:
		var end := ground.on(DOMES[i].x, DOMES[i].z, 1.3)
		var tunnel := BayShapes.stick(big, end, 1.9, PANEL, 18)
		_put("Tunnel%d" % i, [tunnel], Transform3D.IDENTITY)
		var shape := CylinderShape3D.new()
		shape.radius = 1.9
		shape.height = big.distance_to(end)
		_hold(shape, tunnel[1])


func _build_pad(at: Vector2, size: float) -> void:
	var place := _standing(at)
	_put("LandingPad", [
		[BayShapes.tube(size, size + 0.6, 1.4, 36), BayShapes.at(0, -0.45, 0), STEEL],
		[BayShapes.tube(size * 0.8, size * 0.8, 0.06, 36), BayShapes.at(0, 0.27, 0), ORANGE],
		[BayShapes.tube(size * 0.72, size * 0.72, 0.06, 36), BayShapes.at(0, 0.3, 0), PANEL],
	], place)
	var lights: Array = []
	for i in 14:
		var way := Vector2.from_angle(i * TAU / 14.0) * (size - 0.7)
		lights.append([BayShapes.ball(0.22, 8), BayShapes.at(way.x, 0.32, way.y), Color.WHITE])
	_put("PadLights", lights, place, _glow(COLD))
	var shape := CylinderShape3D.new()
	shape.radius = size
	shape.height = 1.4
	_hold(shape, place.translated_local(Vector3(0, -0.45, 0)))
	_taken.append(Vector3(at.x, size + 2.0, at.y))


## Four legs, a lot of gold foil, and a face that didn't mean to be one.
func _build_lander(at: Vector2, size: float, raised := 0.0) -> void:
	var place := _standing(at, 180.0 if at.y > 167.0 else 0.0)
	place.origin.y += raised
	place.basis = place.basis.scaled(Vector3.ONE * size)
	var parts: Array = [
		[BayShapes.tube(2.6, 2.6, 1.9, 8), BayShapes.at(0, 2.7, 0, Vector3(0, 22.5, 0)), FOIL],
		[BayShapes.tube(2.7, 2.7, 0.16, 8), BayShapes.at(0, 3.7, 0, Vector3(0, 22.5, 0)), DIM],
		[BayShapes.tube(0.5, 1.1, 1.2, 14), BayShapes.at(0, 1.25, 0), DIM],
		[BayShapes.box(Vector3(3.2, 2.3, 2.8)), BayShapes.at(0, 4.9, 0), SUIT],
		[BayShapes.box(Vector3(2.2, 0.9, 2.2)), BayShapes.at(0, 6.4, 0), PANEL],
		[BayShapes.box(Vector3(1.0, 1.2, 0.3)), BayShapes.at(0, 4.45, 1.4), STEEL],
		[BayShapes.tube(0.75, 0.1, 0.45, 16), BayShapes.at(1.2, 7.5, 0, Vector3(35, 0, -25)), SUIT],
		BayShapes.stick(Vector3(0.7, 6.6, 0), Vector3(1.15, 7.4, 0), 0.07, STEEL),
		BayShapes.stick(Vector3(-0.8, 6.6, -0.4), Vector3(-0.8, 8.6, -0.4), 0.05, STEEL),
	]
	for side: float in [-1.0, 1.0]:
		parts.append([BayShapes.box(Vector3(0.8, 0.65, 0.2)), BayShapes.at(side * 0.95, 5.35, 1.36, Vector3(0, 0, side * 18)), DIM])
		parts.append([BayShapes.box(Vector3(0.5, 0.9, 0.9)), BayShapes.at(side * 1.75, 4.9, 0), STEEL])
	for i in 4:
		var way := Vector3(cos(i * PI / 2.0 + PI / 4.0), 0, sin(i * PI / 2.0 + PI / 4.0))
		var foot := way * 4.4 + Vector3.UP * 0.1
		parts.append(BayShapes.stick(way * 2.3 + Vector3.UP * 3.2, foot, 0.15, SUIT))
		parts.append(BayShapes.stick(way * 2.3 + Vector3.UP * 1.95, foot + (way * -1.0 + Vector3.UP) * 0.9, 0.09, STEEL))
		parts.append([BayShapes.tube(0.55, 0.7, 0.24, 14), Transform3D(Basis.IDENTITY, foot), FOIL])
	for i in 6:
		parts.append(BayShapes.stick(Vector3(-0.35, 3.5 - i * 0.5, 2.55 + i * 0.12), Vector3(0.35, 3.5 - i * 0.5, 2.55 + i * 0.12), 0.05, SUIT))
	for side: float in [-1.0, 1.0]:
		parts.append(BayShapes.stick(Vector3(side * 0.38, 3.7, 2.5), Vector3(side * 0.38, 0.0, 3.36), 0.05, SUIT))
	_put("Lander%d" % int(at.x), parts, place)
	_block(Vector3(5.0, 7.0, 5.0) * size, place.translated_local(Vector3(0, 3.6, 0)))
	_taken.append(Vector3(at.x, 6.5 * size, at.y))


## Nothing here to blow it, so there is a stick along the top.
func _build_flag(at: Vector2) -> void:
	var parts: Array = [BayShapes.stick(Vector3(0, -0.6, 0), Vector3(0, 6.2, 0), 0.08, SUIT, 10), BayShapes.stick(Vector3(0, 6.05, 0), Vector3(3.7, 6.05, 0), 0.05, SUIT)]
	for x in 6:
		for y in 4:
			parts.append([BayShapes.box(Vector3(0.6, 0.55, 0.05)), BayShapes.at(0.38 + x * 0.6, 5.75 - y * 0.55, 0), DIM if (x + y) % 2 else FOIL])
	_put("Flag", parts, _standing(at, 20.0))
	_taken.append(Vector3(at.x, 3.0, at.y))


func _build_dish(at: Vector2, size: float, turn: float) -> void:
	var place := _standing(at, 180.0 + turn)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(48.0))
	var top := Vector3(0, size * 1.1, 0)
	var parts: Array = [
		[BayShapes.box(Vector3(size * 0.9, 1.6, size * 0.9)), BayShapes.at(0, 0.4, 0), PANEL],
		[BayShapes.tube(size * 0.12, size * 0.2, size * 1.1, 14), BayShapes.at(0, size * 0.55, 0), STEEL],
		[BayShapes.ball(size * 0.19, 14), Transform3D(Basis.IDENTITY, top), STEEL],
	]
	# A bowl in rings, with an inside and an outside.
	var rings: Array = [[0.14, 0.02], [0.45, 0.1], [0.75, 0.27], [1.0, 0.5]]
	for i in rings.size() - 1:
		var low: Array = rings[i]
		var high: Array = rings[i + 1]
		var tall: float = (high[1] - low[1]) * size
		var middle: float = (high[1] + low[1]) / 2.0 * size + size * 0.16
		parts.append([_shell_of(high[0] * size, low[0] * size, tall), Transform3D(tilt, top + tilt * Vector3(0, middle, 0)), SUIT if i % 2 == 0 else PANEL])
	parts.append([BayShapes.tube(size * 0.15, size * 0.15, size * 0.12, 20), Transform3D(tilt, top + tilt * Vector3(0, size * 0.14, 0)), STEEL])
	var tip := top + tilt * Vector3(0, size * 0.95, 0)
	parts.append([BayShapes.ball(size * 0.08, 10), Transform3D(Basis.IDENTITY, tip), ORANGE])
	for i in 3:
		var way := Vector3(cos(i * TAU / 3.0), 0, sin(i * TAU / 3.0)) * size * 0.75
		parts.append(BayShapes.stick(top + tilt * (way + Vector3.UP * size * 0.42), tip, 0.07, STEEL))
	_put("Dish%d" % int(size), parts, place)
	_block(Vector3(size * 0.9, size * 2.0, size * 0.9), place.translated_local(Vector3(0, size, 0)))
	_taken.append(Vector3(at.x, size + 1.5, at.y))


## The side of a cone, seen from both sides.
static func _shell_of(top: float, bottom: float, tall: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const AROUND := 28
	for i in AROUND:
		var a := Vector3(cos(i * TAU / AROUND), 0, sin(i * TAU / AROUND))
		var b := Vector3(cos((i + 1) * TAU / AROUND), 0, sin((i + 1) * TAU / AROUND))
		var low := Vector3.DOWN * tall / 2.0
		var corners: Array[Vector3] = [a * bottom + low, b * bottom + low, b * top - low, a * top - low]
		var out := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		for order: Array in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:
			tool.set_normal(-out if order[1] == 1 else out)
			for corner: int in order:
				tool.add_vertex(corners[corner])
	tool.index()
	return tool.commit()


func _build_panels() -> void:
	for row in 3:
		for i in 3:
			var at := Vector2(76.0 + i * 12.0, 191.0 + row * 9.0)
			var place := _standing(at)
			var tilt := BayShapes.at(0, 2.4, 0, Vector3(-32, 0, 0))
			var parts: Array = [
				BayShapes.stick(Vector3(0, -0.6, 0), Vector3(0, 2.35, 0), 0.14, STEEL, 10),
				[BayShapes.box(Vector3(9.4, 0.12, 4.4)), tilt, PANEL],
			]
			for x in 6:
				for z in 3:
					parts.append([BayShapes.box(Vector3(1.42, 0.04, 1.32)), tilt * BayShapes.at(-3.87 + x * 1.55, 0.075, (z - 1) * 1.43), SOLAR])
			_put("Panels%d%d" % [row, i], parts, place)
			_block(Vector3(9.0, 3.0, 3.6), place.translated_local(Vector3(0, 1.9, 0)))
	_taken.append(Vector3(88, 24, 200))


func _build_buggy(at: Vector2, turn: float) -> void:
	var place := _standing(at, turn)
	place.basis = Basis(Quaternion(Vector3.UP, ground.up_at(at.x, at.y))) * place.basis
	var parts: Array = [
		[BayShapes.box(Vector3(1.7, 0.2, 3.4)), BayShapes.at(0, 0.75, 0), STEEL],
		[BayShapes.box(Vector3(1.6, 0.9, 0.2)), BayShapes.at(0, 1.4, 0.55, Vector3(12, 0, 0)), ORANGE],
		[BayShapes.box(Vector3(1.6, 0.25, 0.8)), BayShapes.at(0, 0.97, 0.2), ORANGE],
		[BayShapes.box(Vector3(1.5, 0.7, 0.9)), BayShapes.at(0, 1.2, 1.2), FOIL],
		[BayShapes.box(Vector3(1.2, 0.45, 0.5)), BayShapes.at(0, 1.05, -1.3), SUIT],
		BayShapes.stick(Vector3(0.6, 0.85, -1.4), Vector3(0.6, 2.7, -1.4), 0.04, STEEL),
		[BayShapes.tube(0.5, 0.08, 0.3, 14), BayShapes.at(0.6, 2.8, -1.4, Vector3(-30, 0, 0)), SUIT],
	]
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.25, 1.25]:
			parts.append([BayShapes.tube(0.52, 0.52, 0.42, 16), BayShapes.at(x * 1.08, 0.5, z, Vector3(0, 0, 90)), DIM])
			parts.append([BayShapes.tube(0.24, 0.24, 0.46, 12), BayShapes.at(x * 1.08, 0.5, z, Vector3(0, 0, 90)), PANEL])
		parts.append([BayShapes.box(Vector3(0.5, 0.08, 1.2)), BayShapes.at(x * 1.05, 1.1, -1.25), ORANGE])
		parts.append(BayShapes.stick(Vector3(x * 0.8, 0.8, -1.25), Vector3(x * 1.02, 1.08, -1.25), 0.05, STEEL))
	for z: float in [-1.25, 1.25]:
		parts.append(BayShapes.stick(Vector3(-1.0, 0.5, z), Vector3(1.0, 0.5, z), 0.07, STEEL))
		parts.append([BayShapes.box(Vector3(0.3, 0.35, 0.3)), BayShapes.at(0, 0.6, z), STEEL])
	_put("Buggy%d" % int(at.x), parts, place)
	_block(Vector3(2.5, 1.7, 3.8), place.translated_local(Vector3(0, 0.95, 0)))
	_taken.append(Vector3(at.x, 3.0, at.y))

## For whoever goes for a drive. Each has flat ground under it: see moonshape.py.
func _build_far_things() -> void:
	_build_lander(Vector2(50, 306), 1.1)
	_build_flag(Vector2(57, 299))
	_build_buggy(Vector2(391, 40), 60.0)
	_build_flag(Vector2(396, 45))
	_build_dish(Vector2(-300, 365), 8.0, 160.0)
	_build_lander(Vector2(-351, -271), 1.3)
	_build_buggy(Vector2(-342, -262), -30.0)
	_build_dish(Vector2(243, -352), 7.0, -20.0)

#endregion
#region Rocket

## High enough to be seen from everywhere.
func _build_rocket(at: Vector2) -> void:
	_build_pad(at, 12.0)
	var place := _standing(at, 90.0)
	var wide := 3.4
	var parts: Array = [
		[BayShapes.tube(wide, wide, 20.0, 28), BayShapes.at(0, 15.0, 0), SUIT],
		[BayShapes.tube(wide * 0.62, wide, 5.0, 28), BayShapes.at(0, 27.5, 0), RED],
		[BayShapes.tube(0.25, wide * 0.62, 5.0, 28), BayShapes.at(0, 32.5, 0), RED],
		[BayShapes.ball(0.28, 12), BayShapes.at(0, 35.0, 0), RED],
		[BayShapes.tube(wide + 0.06, wide + 0.06, 1.3, 28), BayShapes.at(0, 23.0, 0), RED],
		[BayShapes.tube(wide + 0.06, wide + 0.06, 0.6, 28), BayShapes.at(0, 9.0, 0), DIM],
		[BayShapes.tube(wide, 2.4, 1.2, 28), BayShapes.at(0, 4.4, 0), STEEL],
		[BayShapes.tube(1.2, 2.1, 2.2, 20), BayShapes.at(0, 2.8, 0), DIM],
	]
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2.0 + PI / 4.0)
		parts.append([BayShapes.box(Vector3(0.35, 6.5, 2.6)), Transform3D(turn * Basis(Vector3.RIGHT, -0.42), turn * Vector3(0, 5.6, wide + 0.9)), RED])
		parts.append([BayShapes.box(Vector3(0.5, 2.6, 1.6)), Transform3D(turn, turn * Vector3(0, 1.55, wide + 2.3)), RED.darkened(0.2)])
	# The tower next to it.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.append(BayShapes.stick(Vector3(-8.0 + x * 1.4, 0, z * 1.4), Vector3(-8.0 + x * 1.4, 27.0, z * 1.4), 0.16, ORANGE))
	for i in 9:
		var y := 1.5 + i * 3.0
		for side: float in [-1.0, 1.0]:
			parts.append(BayShapes.stick(Vector3(-9.4, y, side * 1.4), Vector3(-6.6, y, side * 1.4), 0.1, ORANGE))
			parts.append(BayShapes.stick(Vector3(-8.0 + side * 1.4, y, -1.4), Vector3(-8.0 + side * 1.4, y, 1.4), 0.1, ORANGE))
			if i < 8:
				parts.append(BayShapes.stick(Vector3(-9.4 if i % 2 else -6.6, y, side * 1.4), Vector3(-6.6 if i % 2 else -9.4, y + 3.0, side * 1.4), 0.07, ORANGE))
	parts.append([BayShapes.box(Vector3(3.4, 0.3, 3.4)), BayShapes.at(-8.0, 27.1, 0), STEEL])
	for y: float in [12.0, 21.0]:
		parts.append([BayShapes.box(Vector3(4.2, 0.4, 1.3)), BayShapes.at(-5.0, y, 0), STEEL])
	_put("Rocket", parts, place)
	var lights: Array = [[BayShapes.ball(0.35, 10), BayShapes.at(-8.0, 27.5, 0), Color.WHITE]]
	for side: float in [-1.0, 1.0]:
		for y: float in [15.5, 19.0]:
			lights.append([BayShapes.ball(1.0, 16), BayShapes.at(0, y, side * wide, Vector3.ZERO, Vector3(0.75, 0.75, 0.14)), Color.WHITE])
	_put("RocketLights", lights, place, _glow(LIT))
	var body := CylinderShape3D.new()
	body.radius = wide
	body.height = 34.0
	_hold(body, place.translated_local(Vector3(0, 17, 0)))
	_block(Vector3(3.2, 27, 3.2), place.translated_local(Vector3(-8, 13.5, 0)))

#endregion
#region Along the road

## Where the road has a wall, on the outside of it.
func _build_lamps() -> void:
	var posts: Array = []
	var bulbs: Array = []
	var side := 1.0
	var along := 14.0
	while along < road.length - 10.0:
		if not road.is_open(along, side) and not road.is_near_jump(along, 8.0) and not _is_in_mine(along, 8.0):
			var foot := road.place_on(along, side * LAMP_SIDE).origin
			var place := Transform3D(road.place_on(along).basis.orthonormalized(), foot)
			var top := place * Vector3(0, 5.6, 0)
			var tip := place * Vector3(-side * 1.5, 5.9, 0)
			posts.append(BayShapes.stick(place * Vector3(0, -2.2, 0), top, 0.11, SUIT, 8))
			posts.append(BayShapes.stick(top, tip, 0.09, SUIT, 8))
			posts.append([BayShapes.tube(0.14, 0.5, 0.35, 14), Transform3D(Basis.IDENTITY, tip + Vector3.DOWN * 0.05), ORANGE])
			bulbs.append([BayShapes.ball(0.34, 10), Transform3D(Basis.IDENTITY, tip + Vector3.DOWN * 0.24), Color.WHITE])
		side = -side
		along += LAMPS_EVERY
		if posts.size() > 30 or along >= road.length - 10.0 and posts:
			_put("Lamps%d" % int(along), posts, Transform3D.IDENTITY)
			_put("Bulbs%d" % int(along), bulbs, Transform3D.IDENTITY, _glow(COLD))
			posts = []
			bulbs = []


func _is_in_mine(along: float, spare: float) -> bool:
	var mine: CheeseMine = owner_mine()
	return along > mine.from - spare and along < mine.to + spare


func owner_mine() -> CheeseMine:
	return get_parent().get_node("Mine")


func _grow() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://moon/ground.gdshader")
	stone.set_shader_parameter("noise", preload("res://levels/noise.png"))
	var stones := [BayShapes.ball(1.0, 7), BayShapes.ball(1.0, 6)]
	_plant("Boulders", stones, stone, _spots(BOULDERS, 1.7, Vector2(-14.0, 60.0), 95.0), 0.95, 0.0, 1.2)
	_plant("FarBoulders", stones, stone, _far_spots(), 0.95, 0.0, 2.2)


func _far_spots() -> Array[Vector3]:
	var land := Rect2(ground.from, Vector2(ground.columns - 1, ground.rows - 1) * ground.step)
	var found: Array[Vector3] = []
	while found.size() < FAR_BOULDERS:
		var at := Vector2(_luck.randf_range(-1.0, 1.0), _luck.randf_range(-1.0, 1.0)) * (land.size / 2.0 + Vector2.ONE * FAR_ROOM) + land.get_center()
		if land.grow(4.0).has_point(at) or ground.up_at(at.x, at.y).y < FLATTEST:
			continue
		if not _taken.any(func(taken: Vector3) -> bool: return Vector2(taken.x, taken.z).distance_to(at) < taken.y + 4.0):
			_taken.append(Vector3(at.x, 4.0, at.y))
			found.append(ground.on(at.x, at.y))
	return found


func _is_in_the_way(along: float, middle: Vector3, at: Vector2) -> bool:
	if ground.is_near_lava(at.x, at.y):
		return true
	if _is_in_mine(along, 12.0) and middle.distance_to(Vector3(at.x, middle.y, at.y)) < 30.0:
		return true
	# The way down between the last bends.
	return at.x > 30.0 and at.x < 150.0 and at.y > 40.0 and at.y < 125.0

#endregion
